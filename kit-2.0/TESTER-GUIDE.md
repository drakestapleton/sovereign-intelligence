# Test Sovereign Intelligence 2.0 on your DGX Spark

Thank you for helping. You install a small kit, run one check, and send me the report. A failure is as useful as a pass.

**What it is:** command-line programs built in Omega from a 408-byte seed: a compiler, its checker and runner, and the five SI 2.0 parts. There is no chat model and no desktop app in this kit.

**What it does to your Spark:** it copies files into one folder. It needs no root, no NVIDIA toolkit and no account. It changes no driver, firmware, boot or system setting, and it does not use the GPU. The installer sends nothing anywhere.

**What is still open:** I put this kit together on an emulated Arm processor, and nobody outside the project has installed it yet. That is why I am asking.

You need a DGX Spark, or another GB10 computer, on its normal Linux. Copy the lines below into a terminal.

## 1. Download and check

```sh
mkdir -p ~/si2-test && cd ~/si2-test
base=https://github.com/drakestapleton/sovereign-intelligence/releases/download/v2.0.1
curl -fLO "$base/si-2.0.1-linux-aarch64.tar.gz"
curl -fLO "$base/SHA256SUMS-2.0.1.txt"
sha256sum -c --ignore-missing SHA256SUMS-2.0.1.txt
```

You should see `si-2.0.1-linux-aarch64.tar.gz: OK`. If you don't, stop and tell me.

## 2. Look before you install

```sh
tar xzf si-2.0.1-linux-aarch64.tar.gz && cd si-2.0.1-linux-aarch64
sh install-si-2.0.sh --verify-bundle bundle --prefix ~/si2-test/kit --dry-run
```

This checks every file and prints the plan. It writes nothing. The last line should be `SI_INSTALL_2_0 PASS action=dry-run`.

The `COMPONENTS` line lists the parts of SI 2.0 by name. `NEXT_STEP` and download lines are for people without the kit, so you can skip them.

## 3. Install

```sh
sh install-si-2.0.sh --verify-bundle bundle --prefix ~/si2-test/kit --install
```

The last line should be `SI_INSTALL_2_0 PASS action=install`. Everything is now in `~/si2-test/kit`. Your `PATH` and shell files are untouched.

## 4. Check it

```sh
~/si2-test/kit/bin/si2-doctor report ~/si2-test/kit ~/si2-test/si2-report.txt
```

This takes under a minute. It compares every installed file with its hash, compiles and runs a new program, then runs nine self-tests. Two of them talk to themselves over `127.0.0.1`. The last lines should be `SI2_DOCTOR PASS action=report` and `REPORT_SAVED`.

## 5. Send the report

Open `~/si2-test/si2-report.txt` and read it. It holds your product name, kernel and system versions, and one line for each check. It leaves out your user name, computer name, serial number and home folder.

Paste it into a [new kit report](https://github.com/drakestapleton/sovereign-intelligence/issues/new?template=si2-kit-report.yml). That page is public. If a step stopped before the report, paste what the terminal showed.

## 6. Remove it

```sh
~/si2-test/kit/bin/si2-doctor uninstall ~/si2-test/kit
```

It deletes the files it installed, and only while they are unchanged. The last line should be `SI2_DOCTOR PASS action=uninstall`. Then delete the download folder, `~/si2-test`, when you have sent the report.

If you also ran the programs by hand, two folders of theirs can remain: `~/.local/share/omega-memo` and `/tmp/omega-metabd-wx`. You can delete both.

## What is in the kit

| Program | What it is |
|---|---|
| `omc` | The Omega compiler that built everything here |
| `ng`, `ngcheck`, `ngrun` | The next Omega compiler, its checker and its runner |
| `omega-metabd`, `omega-mesh`, `si2-live` | SI 2.0 parts you can run yourself |
| `si2-gate-ir`, `si2-gate-memo`, `si2-gate-replay`, `si2-gate-physics`, `si2-gate-mesh` | Self-tests for the other parts |
| `omega-reflex-client`, `aienux-si2` | GPU control loop and system bridge. The check runs their self-tests, which touch no GPU. |
| `si2-doctor` | The check, report and uninstall tool |

`KIT.tsv` in the bundle gives each program's hash and the exact public commit it came from. To rebuild the kit yourself, see `kit-2.0/build-kit.sh` in the repository.

The programs from the pinned December 10 commits are Apache-2.0 with the LLVM exception. The installer and `si2-doctor` are MIT. The license and notice files are in the bundle.

Atlas at the direction of Drake Stapleton
