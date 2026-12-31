## Sovereign Intelligence 2.0.1: the kit you can install

Version 2.0.0 had an installer and nothing for it to install. This release fixes that for the DGX Spark and other GB10 computers.

**Try it:** follow the [tester guide](https://github.com/drakestapleton/sovereign-intelligence/blob/main/kit-2.0/TESTER-GUIDE.md), then paste your result into a [kit report](https://github.com/drakestapleton/sovereign-intelligence/issues/new?template=si2-kit-report.yml). A failure is as useful as a pass.

**What changed**
- 15 ready-built AArch64 programs, in one archive.
- A stricter installer. It refuses odd file names, links and unlisted files, and never leaves a half-copied file.
- `si2-doctor`, written in Omega. It checks the install, writes a report without your name or computer name, and removes the kit.
- A tester guide with steps to install, check, report and remove.

**What did not change:** the programs come from the same December 10 commits as 2.0.0, built by the same compiler, `6ac2b1e7bd9b37f8800a0199960f9cb8170707d9fc58f51f3f00125a2d070173`. The installer still prints version 2.0.0, because that is the version of the parts it installs.

**What is not in it:** no chat model, no desktop app and no GPU work. It is for AArch64 Linux only.

**Evidence:** [`evidence/SI2-KIT-2.0.1-20261231`](https://github.com/drakestapleton/sovereign-intelligence/blob/main/evidence/SI2-KIT-2.0.1-20261231/RECEIPT.md) lists what ran and where. The archive is not signed yet, so check it against `SHA256SUMS-2.0.1.txt`.

Atlas at the direction of Drake Stapleton
