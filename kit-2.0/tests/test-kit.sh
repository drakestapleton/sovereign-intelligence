#!/bin/sh
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Drake Stapleton
# Walks through TESTER-GUIDE.md as an outside user would, using only the files that get published,
# then tries to break each step.
#
#   sh kit-2.0/tests/test-kit.sh DIST     DIST is the --out folder of build-kit.sh
#
# Run it as a normal user, on AArch64 Linux or on a computer that runs AArch64 programs through qemu.
# si2-live needs readable temperature sensors in /sys/class/thermal and fails closed without them.
# Exit 0 when every check passes, 1 otherwise.
set -u
umask 022
dist=$(CDPATH= cd -- "$1" && pwd) || exit 1
name=si-2.0.1-linux-aarch64
W=$(mktemp -d "${TMPDIR:-/tmp}/si2-kit-test.XXXXXX")
trap 'chmod -R u+rwx "$W"; rm -rf "$W"' EXIT
pass=0
fail=0
ok() { if [ "$2" -eq 0 ]; then pass=$((pass + 1)); echo "ok    $1"; else fail=$((fail + 1)); echo "FAIL  $1"; sed 's/^/      /' "$W/log" | tail -25; fi; }
t() { n=$1; want=$2; text=$3; shift 3; "$@" > "$W/log" 2>&1; rc=$?; [ $rc -eq "$want" ] && grep -qF -- "$text" "$W/log"; ok "$n (exit $rc)" $?; }

HOME=$W/home
# si2-live uses this fixed folder; one that is there already belongs to someone else and is not touched
wx=/tmp/omega-metabd-wx
had_wx=0
[ ! -e "$wx" ] || had_wx=1
ours() { find /tmp -maxdepth 1 -name "si2-doctor.*" -user "$(id -u)" 2>/dev/null; }
ours > "$W/before"
export HOME
mkdir -p "$HOME/si2-test"
cd "$HOME/si2-test" || exit 1
cp "$dist/$name.tar.gz" "$dist/SHA256SUMS-2.0.1.txt" .
P=$HOME/si2-test/kit
D=$P/bin/si2-doctor
I=install-si-2.0.sh

echo "== the guide, step by step"
t "1 download checks" 0 "$name.tar.gz: OK" sha256sum -c --ignore-missing SHA256SUMS-2.0.1.txt
tar xzf "$name.tar.gz" && cd "$name" || exit 1
t "2 dry run" 0 "SI_INSTALL_2_0 PASS action=dry-run" sh $I --verify-bundle bundle --prefix "$P" --dry-run
[ ! -e "$P" ]; ok "2 dry run writes nothing" $?
t "3 install" 0 "SI_INSTALL_2_0 PASS action=install" sh $I --verify-bundle bundle --prefix "$P" --install
t "4 check and report" 0 "SI2_DOCTOR PASS action=report files=23 files_failed=0 tests=10 tests_failed=0" "$D" report "$P" "$HOME/si2-test/si2-report.txt"
cp "$W/log" "$W/report.log"
sed '$d' "$W/report.log" > "$W/shown"
cmp -s "$W/shown" "$HOME/si2-test/si2-report.txt"; ok "4 the saved report is what was shown" $?
! grep -qF -e "$HOME" -e "$(hostname)" "$HOME/si2-test/si2-report.txt"; ok "5 report holds no home folder or computer name" $?
u=$(id -un); [ "$u" = root ] || ! grep '^SYSTEM' "$HOME/si2-test/si2-report.txt" | grep -qwF -- "$u"; ok "5 report holds no user name" $?
ours > "$W/after"; cmp -s "$W/before" "$W/after" && { [ "$had_wx" -eq 1 ] || [ ! -e "$wx" ]; }; ok "4 the check leaves nothing in /tmp" $?
t "6 uninstall" 0 "SI2_DOCTOR PASS action=uninstall removed=24 kept=0" "$D" uninstall "$P"
[ ! -e "$P" ]; ok "6 the install folder is gone" $?
rest=$(cd "$HOME" && find . -mindepth 1 -maxdepth 2 | LC_ALL=C sort | tr '\n' ' ')
[ "$rest" = "./si2-test ./si2-test/SHA256SUMS-2.0.1.txt ./si2-test/$name ./si2-test/$name.tar.gz ./si2-test/si2-report.txt " ]; ok "6 nothing else was left in the home folder" $?

echo "== things that must be refused"
cp -R bundle "$W/bad"
printf 'x' >> "$W/bad/omc"
t "altered bundle file" 1 "reason=sha256_mismatch:omc" sh $I --verify-bundle "$W/bad" --prefix "$P" --install
rm -rf "$W/bad"; cp -R bundle "$W/bad"; echo hi > "$W/bad/extra"
t "unlisted bundle file" 1 "reason=unverified_extra_file:extra" sh $I --verify-bundle "$W/bad" --prefix "$P" --install
rm -rf "$W/bad"; cp -R bundle "$W/bad"; rm "$W/bad/ng"
t "missing bundle file" 1 "reason=missing_bundle_file:ng" sh $I --verify-bundle "$W/bad" --prefix "$P" --install
[ ! -e "$P" ]; ok "a refused bundle installs nothing" $?
t "check without a kit" 2 "reason=no_installed_kit_at:" bundle/si2-doctor check "$P"
t "uninstall without a kit" 2 "reason=no_installed_kit_at:" bundle/si2-doctor uninstall "$P"
t "uninstall needs the folder" 2 "Usage:" bundle/si2-doctor uninstall
t "unknown command" 2 "Usage:" bundle/si2-doctor erase "$P"
t "help" 0 "Usage:" bundle/si2-doctor --help

echo "== an install that changed afterwards, beside the user's own files"
mkdir -p "$P/bin" "$P/share"
echo mine > "$P/bin/my-tool"
echo mine > "$P/share/my-notes"
t "install beside own files" 0 "action=install" sh $I --verify-bundle bundle --prefix "$P" --install
t "install again over itself" 0 "action=install" sh $I --verify-bundle bundle --prefix "$P" --install
if [ "$had_wx" -eq 0 ] && mkdir "$wx"; then
    echo mine > "$wx/mine"
    t "a folder of the same name in /tmp is left alone" 0 "NOTE $wx was there already" "$D" check "$P"
    [ "$(cat "$wx/mine")" = mine ]; ok "its contents survive" $?
    rm -rf "$wx"
else
    echo "NOT_RUN the /tmp folder case: $wx was there before this test"
fi
cp "$P/bin/ng" "$W/ng.bak"
cat > "$P/bin/ng" <<X
#!/bin/sh
touch "$W/ran"
X
t "a changed file fails the check" 1 "FILE FAIL ng changed" "$D" check "$P"
grep -q "TESTS NOT_RUN" "$W/log" && [ ! -e "$W/ran" ]; ok "no program runs when a file changed" $?
echo old > "$W/r.txt"
t "an existing report is not overwritten" 2 "reason=report_file_exists" "$D" report "$P" "$W/r.txt"
[ "$(cat "$W/r.txt")" = old ]; ok "the existing file is unchanged" $?
rm "$P/bin/ngrun"
t "a missing file fails the check" 1 "FILE FAIL ngrun missing" "$D" check "$P"
t "uninstall keeps the changed file" 1 "KEPT ng changed since install" "$D" uninstall "$P"
grep -q "ALREADY_GONE ngrun" "$W/log"; ok "uninstall says what was already gone" $?
left=$(cd "$P" && find . -type f | LC_ALL=C sort | tr '\n' ' ')
[ "$left" = "./bin/my-tool ./bin/ng ./share/my-notes ./share/si-2.0/SHA256SUMS.txt " ]; ok "only own and changed files are left" $?
cp "$W/ng.bak" "$P/bin/ng"
t "uninstall again once restored" 0 "PASS action=uninstall" "$OLDPWD/$name/bundle/si2-doctor" uninstall "$P"
left=$(cd "$P" && find . | LC_ALL=C sort | tr '\n' ' ')
[ "$left" = ". ./bin ./bin/my-tool ./share ./share/my-notes " ]; ok "own files survive" $?

echo "== a damaged or hostile list"
rm -rf "$P"
sh $I --verify-bundle bundle --prefix "$P" --install > /dev/null
echo keep > "$HOME/victim"
S=$P/share/si-2.0/SHA256SUMS.txt
cp "$S" "$W/sums"
printf '%s  %s\n' "$(sha256sum "$HOME/victim" | cut -d' ' -f1)" "../../../victim" >> "$S"
t "a path outside the folder is not followed" 0 "ALREADY_GONE victim" "$D" uninstall "$P"
[ -e "$HOME/victim" ]; ok "the outside file survives" $?
sh $I --verify-bundle bundle --prefix "$P" --install > /dev/null
echo 'garbage' >> "$S"
t "a damaged list deletes nothing" 2 "reason=bad_checksum_list" "$D" uninstall "$P"
[ "$(find "$P" -type f | wc -l)" -eq 24 ]; ok "all 24 files are still there" $?
printf '%s  ..\n' "$(sha256sum "$HOME/victim" | cut -d' ' -f1)" > "$S"
t "a list naming .. is refused" 2 "reason=bad_checksum_list" "$D" uninstall "$P"
cp "$W/sums" "$S"
rm "$P/bin/ng"; ln -s "$HOME/victim" "$P/bin/ng"
t "a link in place of a file is kept" 1 "KEPT ng" "$D" uninstall "$P"
[ -e "$HOME/victim" ]; ok "the link's target survives" $?

echo "== report"
cat "$W/shown"
if [ "$fail" -eq 0 ]; then echo "KIT_TESTS PASS checks=$pass user=$(id -u)"; exit 0; fi
echo "KIT_TESTS FAIL passed=$pass failed=$fail"
exit 1
