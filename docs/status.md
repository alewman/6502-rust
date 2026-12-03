<!-- SPDX-License-Identifier: MIT -->
# Status

Every rung, its command, its count, and the commit and date it was measured (charter
methodology, "Documents"). Tier: `x-rust`, the transcription of 6502-python (built from
`741419a`; the reference is now pinned as `828b619`, the same tree after that repository's
history rewrite of 2026-11-21). The numbers are taken from the README ("Certification") as it
stands; this file re-measures nothing except `cargo test --release` (the "today" row). Every count
is fidelity (this core against the reference); the hardware evidence is the reference's, and
"matches the Python" is not "matches the hardware".

## Rungs

| Rung | Command | Count | Commit, date |
| --- | --- | --- | --- |
| `cargo test --release`, today | `cargo test --release` | 10 passed, 0 failed (the corpus-driven rungs are the scripts below) | `17a4c92`, 2026-12-02 |
| fmt, clippy (rustup stable 1.99.1) | `cargo fmt --check`; `cargo clippy -- -D warnings` | clean | `c1d07d6`, 2026-12-02 |
| 1. Dormann's functional and decimal tests in lockstep, first 300,000 boundaries of each, both parts | `scripts/rung1.sh` | 4 of 4 scenarios, traces identical | `c1d07d6`, 2026-12-02 |
| 2. SingleStepTests `6502` on `Mos6502` and `nes6502` on the RP2A03 | `scripts/rung2.sh` | 2,560,000 passed on each part, 0 failed | `c1d07d6`, 2026-12-02 |
| 3. Dormann natively | `scripts/rung3.sh` | functional: trap at `$3469` after 30,646,177 instructions (the reference's count); decimal: trap at `$044B`, ERROR = 0 | `c1d07d6`, 2026-12-02 |
| 4. Interrupts, resets, JAM and DMA stalls in lockstep | `scripts/rung4.sh` | 11 of 11 scenarios, traces identical | `c1d07d6`, 2026-12-02 |
| 5. The frame carries a part that is not the NMOS 6502 | `scripts/rung5.sh` | 9 tests pass | `c1d07d6`, 2026-12-02 |
| Seeded faults | `scripts/seeded_faults.py` | 10 caught of 10 | `c1d07d6`, 2026-12-02 |
| The whole gate | `scripts/ladder.sh --faults` | green (rustc 1.99.1, PyPy 7.3.20, `JOBS=3`, 47 min on three shared CPUs) | `c1d07d6`, 2026-12-02 (`17a4c92` adds only the script and README lines) |
