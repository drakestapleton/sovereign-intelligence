#!/bin/sh
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Drake Stapleton
# Builds the Sovereign Intelligence 2.0.1 kit for AArch64 Linux (DGX Spark).
#
#   sh kit-2.0/build-kit.sh --omega-mv DIR --aienux DIR --omega-gpu-vfio DIR --out DIR
#
# DIR are full clones of the three public repositories. Sources are read from the commits pinned in
# MANIFEST-2.0.tsv, never from the working trees. Every program is compiled by the pinned omc from
# omega-mv, twice, and must match kit-2.0/KIT.tsv. Nothing is downloaded and nothing is run except omc.
# On a computer that is not AArch64, install qemu-aarch64-static first; it is used when needed.
#
#   --record   write kit-2.0/KIT.tsv from this build instead of checking against it (maintainers only)
#
# Exit 0 when the kit is built and matches, 1 on any mismatch, 2 on wrong usage.
set -eu
umask 022
LC_ALL=C
export LC_ALL

OMEGA_MV_REV=45b2825ccaa9f10cd318af8d9564adedaea5e2a8
AIENUX_REV=5ae3aa73f4bb720e3b69f3330480ef96a4c496a8
VFIO_REV=fc6277332e071a6fd90672d7033c681002393eb2
OMC_SHA256=6ac2b1e7bd9b37f8800a0199960f9cb8170707d9fc58f51f3f00125a2d070173
NAME=si-2.0.1-linux-aarch64

here=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
root=$(CDPATH= cd -- "$here/.." && pwd)
mv_repo='' ax_repo='' vf_repo='' out='' record=0
usage() { echo "usage: build-kit.sh --omega-mv DIR --aienux DIR --omega-gpu-vfio DIR --out DIR [--record]" >&2; exit 2; }
while [ $# -gt 0 ]; do
    case $1 in
        --omega-mv) [ $# -ge 2 ] || usage; mv_repo=$2; shift 2 ;;
        --aienux) [ $# -ge 2 ] || usage; ax_repo=$2; shift 2 ;;
        --omega-gpu-vfio) [ $# -ge 2 ] || usage; vf_repo=$2; shift 2 ;;
        --out) [ $# -ge 2 ] || usage; out=$2; shift 2 ;;
        --record) record=1; shift ;;
        *) usage ;;
    esac
done
[ -n "$mv_repo" ] && [ -n "$ax_repo" ] && [ -n "$vf_repo" ] && [ -n "$out" ] || usage
[ ! -e "$out" ] || { echo "KIT_BUILD FAIL reason=output_exists:$out" >&2; exit 2; }

die() { echo "KIT_BUILD FAIL reason=$1" >&2; exit 1; }
sha() { sha256sum "$1" | cut -d' ' -f1; }
mkdir -p "$out"
out=$(CDPATH= cd -- "$out" && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/si2-kit.XXXXXX")
trap 'rm -rf "$work"' EXIT

git -C "$mv_repo" archive "$OMEGA_MV_REV" seed si/directives apps protocol LICENSE NOTICE | tar -x -C "$work" || die "omega-mv_commit_missing"
git -C "$ax_repo" show "$AIENUX_REV:native/si2/si2_runtime.om" > "$work/si2_runtime.om" || die "aienux_commit_missing"
git -C "$vf_repo" show "$VFIO_REV:src/omega_reflex_client.om" > "$work/omega_reflex_client.om" || die "omega-gpu-vfio_commit_missing"
omc="$work/seed/out/omc"
[ "$(sha "$omc")" = "$OMC_SHA256" ] || die "compiler_hash"

run=''
case $(uname -m) in aarch64|arm64) ;; *) run=qemu-aarch64-static ;; esac
top="$out/$NAME"
b="$top/bundle"
mkdir -p "$b"

# build NAME: standard input is the source; compile it twice and require the same bytes
build() {
    cat > "$work/unit"
    $run "$omc" < "$work/unit" > "$b/$1" || die "compile:$1"
    $run "$omc" < "$work/unit" > "$work/again" || die "compile:$1"
    cmp -s "$b/$1" "$work/again" || die "not_deterministic:$1"
    chmod 755 "$b/$1"
}
units() { awk '{print $2}' "$1" | while IFS= read -r u; do cat "$u"; done; }

cd "$work"
target="seed/ng/target/target_desc.om seed/ng/target/isel.om seed/ng/target/sm121_pe.om seed/ng/target/fabric.om"
spec="seed/ng/target/crystallize.om seed/ng/egraph/ir_egraph.om seed/ng/verify/egp3_checker.om seed/ng/live/arboris_spec.om"
sign="protocol/omnet/om/sha512/sha512.om protocol/omnet/om/ed25519/ed25519.om protocol/uor-gpu/ed_sign.om"
memo="seed/ng/pack/sem_pack.om seed/ng/memo/memo_policy.om seed/ng/memo/memo_store.om"
replay="seed/ng/replay/tok_journal.om seed/ng/replay/slab_ckpt.om seed/ng/replay/cf_fork.om seed/ng/replay/state_stream.om"
physics="seed/ng/physics/pareto_bank.om seed/ng/physics/phys_solver.om"
watt="si/directives/om2.om apps/omega-wattd/watt_sense.om apps/omega-wattd/watt_cbf.om"
meta="apps/omega-metabd/profile_ring.om apps/omega-metabd/general_pe.om"
mesh="apps/omega-mesh/mesh_verify.om apps/omega-mesh/mesh_route.om"
ir="seed/ng/src/ir.om"
hash="seed/ng/sha256.om"

cp "$omc" "$b/omc"
chmod 755 "$b/omc"
units seed/ng/ng.units | build ng
units seed/ng/ngcheck.units | build ngcheck
units seed/ng/ngrun.units | build ngrun
cat $ir $hash $target $spec $meta apps/omega-metabd/metabd_main.om | build omega-metabd
cat $watt $hash $sign seed/ng/target/target_desc.om $memo $mesh apps/omega-mesh/mesh_daemon.om | build omega-mesh
{ cat $watt; tail -n +2 $ir; cat $hash $sign $target $spec $memo $replay $physics $meta $mesh apps/si2-live/si2_live_main.om; } | build si2-live
cat $ir $hash seed/ng/target/target_desc.om seed/ng/pack/sem_pack.om seed/ng/infix/infix_front.om seed/ng/gate_ir_v2.om | build si2-gate-ir
cat $ir $hash seed/ng/target/target_desc.om $memo seed/ng/memo/gate_memo.om | build si2-gate-memo
cat $ir $hash $replay seed/ng/replay/gate_replay.om | build si2-gate-replay
cat $watt $target $physics seed/ng/physics/gate_physics.om | build si2-gate-physics
cat $watt $hash $sign seed/ng/target/target_desc.om $memo $mesh apps/omega-mesh/gate_mesh.om | build si2-gate-mesh
cat omega_reflex_client.om | build omega-reflex-client
cat si2_runtime.om | build aienux-si2
cat "$here/si2_doctor.om" | build si2-doctor

# Everything built from the pinned commits is Apache-2.0 WITH LLVM-exception; si2-doctor and the
# installer are MIT. Both texts and the notices of the pinned revision travel with the kit.
cp LICENSE "$b/LICENSE-APACHE-2.0-LLVM.txt"
cp NOTICE "$b/NOTICE-omega-mv.txt"
git -C "$ax_repo" show "$AIENUX_REV:NOTICE" > "$b/NOTICE-aienux.txt"
git -C "$vf_repo" show "$VFIO_REV:NOTICE" > "$b/NOTICE-omega-gpu-vfio.txt"
cp "$root/LICENSE" "$b/LICENSE-MIT.txt"
cp "$here/TESTER-GUIDE.md" "$b/TESTER-GUIDE.md"
cp "$root/MANIFEST-2.0.tsv" "$b/MANIFEST-2.0.tsv"
chmod 644 "$b"/*.txt "$b"/*.md "$b"/*.tsv

# source of each program, for KIT.tsv
source_of() {
    case $1 in
        omega-reflex-client) echo "omega-gpu-vfio $VFIO_REV" ;;
        aienux-si2) echo "aienux $AIENUX_REV" ;;
        si2-doctor) echo "sovereign-intelligence kit-2.0/si2_doctor.om" ;;
        *) echo "omega-mv $OMEGA_MV_REV" ;;
    esac
}
{
    printf '# Programs in the SI 2.0.1 kit (AArch64 Linux), built by omc %s\n' "$OMC_SHA256"
    printf 'file\tsha256\tbytes\tsource_repo\tsource\n'
    for f in $(cd "$b" && find . -type f -perm -u+x | sed 's|^\./||' | sort); do
        set -- $(source_of "$f")
        printf '%s\t%s\t%s\t%s\t%s\n' "$f" "$(sha "$b/$f")" "$(wc -c < "$b/$f" | tr -d ' ')" "$1" "$2"
    done
} > "$work/KIT.tsv"
if [ "$record" -eq 1 ]; then
    cp "$work/KIT.tsv" "$here/KIT.tsv"
else
    diff "$here/KIT.tsv" "$work/KIT.tsv" >&2 || die "does_not_match_KIT.tsv"
fi
cp "$here/KIT.tsv" "$b/KIT.tsv"
chmod 644 "$b/KIT.tsv"

(cd "$b" && find . -type f ! -name SHA256SUMS.txt | sed 's|^\./||' | sort | while IFS= read -r f; do sha256sum "$f"; done) > "$work/sums"
mv "$work/sums" "$b/SHA256SUMS.txt"
chmod 644 "$b/SHA256SUMS.txt"
cp "$root/install-si-2.0.sh" "$top/install-si-2.0.sh"
cp "$here/TESTER-GUIDE.md" "$top/TESTER-GUIDE.md"
chmod 755 "$top/install-si-2.0.sh"
chmod 644 "$top/TESTER-GUIDE.md"

# the same archive bytes every time: fixed order, owner, date and no gzip name
(cd "$out" && tar --sort=name --owner=0 --group=0 --numeric-owner --mtime='2026-12-31 00:00:00 UTC' --format=ustar -cf "$work/kit.tar" "$NAME")
gzip -n -9 < "$work/kit.tar" > "$out/$NAME.tar.gz"
cp "$root/MANIFEST-2.0.tsv" "$out/MANIFEST-2.0.tsv"
cp "$root/install-si-2.0.sh" "$out/install-si-2.0.sh"
cp "$here/TESTER-GUIDE.md" "$out/TESTER-GUIDE.md"
(cd "$out" && sha256sum MANIFEST-2.0.tsv TESTER-GUIDE.md install-si-2.0.sh "$NAME.tar.gz") > "$work/top"
mv "$work/top" "$out/SHA256SUMS-2.0.1.txt"
chmod 644 "$out"/*.txt "$out"/*.md "$out"/*.tsv "$out/$NAME.tar.gz"
chmod 755 "$out/install-si-2.0.sh"
printf 'KIT_BUILD PASS files=%s archive_sha256=%s\n' "$(grep -c . "$b/SHA256SUMS.txt")" "$(sha "$out/$NAME.tar.gz")"
