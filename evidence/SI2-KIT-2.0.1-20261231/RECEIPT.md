# SI 2.0.1 kit: build and test receipt (2026-12-31)

## On an emulated Arm processor

**Evidence class: EXERCISED_EMULATED.** Everything in this section ran on an x86-64 Linux computer with AArch64 programs under `qemu-aarch64` 8.2.2.

| What ran | Result | Log |
|---|---|---|
| `seed/omega-from-seed.sh` at `omega-mv` `45b2825c` | The 408-byte seed grew the pinned compiler, `6ac2b1e7...` | [`seed-chain.log`](seed-chain.log) |
| `kit-2.0/build-kit.sh`, two full builds | The same archive both times, `ba4ba51d541306cb2bc935abc545c35e3e7293a86b125a98aaaad4e693e01046` | |
| Rebuilt programs against the hashes in `omega-mv` `evidence/SI2-RELEASE-2.0-20261210/RECEIPT.txt` | `ng`, `ngcheck`, `ngrun`, `si2-live`, `aienux-si2` and `omega-reflex-client` match | |
| `kit-2.0/tests/test-kit.sh`, as a normal user | KIT_TESTS PASS checks=42 user=30033 | [`kit-tests.log`](kit-tests.log) |
| `omega-mv` `installer_parity.sh` on `install-si-2.0.sh` and its Omega twin | INSTALLER_TESTS PASS cases=68 om=compared | [`installer-tests.log`](installer-tests.log) |
| `gate_si2_live` from the pinned commit | GATE_SI2_LIVE PASS checks=6 neg_controls=6 killed_mutants=3 | [`gate-si2-live.log`](gate-si2-live.log) |

- **Emulation details:** `si2-live` refuses to run without temperature sensors. The test computer has none, so seven made-up readings of 45 to 48 °C stood in for them. Without them the kit check reports `TEST FAIL si2-live`, as it should. The seed chain asks for an AArch64 computer, so `uname -m` was answered with `aarch64`.
- **No earlier published hash:** `omega-metabd`, `omega-mesh` and the five `si2-gate-*` programs. Each was compiled twice with the same bytes.

## On a physical DGX Spark

**Evidence class: QUALIFIED_HOST.** On 2026-12-31 the kit was built from the pinned commits, installed, checked and removed on one DGX Spark, the maintainer's own: KIT_TESTS PASS checks=42 user=1000. The archive built there is `ba4ba51d541306cb2bc935abc545c35e3e7293a86b125a98aaaad4e693e01046`. Log: [`spark-kit-tests.log`](spark-kit-tests.log).

No GPU work was run anywhere, and no outside install is on record yet.
