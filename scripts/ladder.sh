#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# The transcription's gate: every kept change passes all of it. In order, and
# stopping at the first step that fails:
#   cargo fmt --check;
#   cargo clippy --release --all-targets -D warnings;
#   cargo test --release (rung 5 and the other tests);
#   rung1.sh to rung5.sh (README, "Certification").
# --faults then runs scripts/seeded_faults.py, which must catch every fault.
#
# Everything is built with the rustup stable toolchain (as CI's
# dtolnay/rust-toolchain@stable), put first on PATH so the rung scripts' own
# cargo calls use it too.
#
# Where things are (defaults: this checkout's external/, filled by
# scripts/fetch_6502python.sh and the reference's fetch scripts; the corpus
# and the Dormann binaries fall back to a sibling ../6502-python checkout's,
# which are pinned by revision and SHA-256 the same way):
#   REFERENCE  a 6502-python checkout at the pin, with a .venv
#   VECTORS    SingleStepTests' 65x02 corpus (6502/v1, nes6502/v1)
#   DORMANN    the Dormann binaries' directory (bin_files/6502_functional_test.bin,
#              6502_decimal_test.bin)
# JOBS (default 4) is passed to the rungs; everything runs under nice.
# Usage: scripts/ladder.sh [--faults]
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
FAULTS=0
for arg in "$@"; do
    case $arg in
        --faults) FAULTS=1 ;;
        *) echo "usage: scripts/ladder.sh [--faults]" >&2; exit 2 ;;
    esac
done

STABLE_BIN="$(rustup run stable rustc --print sysroot)/bin"
export PATH="$STABLE_BIN:$PATH"
UP=$(dirname "$ROOT")
first() { for d in "$@"; do [ -e "$d" ] && { echo "$d"; return; }; done; echo "$1"; }
REFERENCE=${REFERENCE:-"$ROOT/external/6502-python"}
VECTORS=${VECTORS:-$(first "$REFERENCE/tests/6502_test_vectors" "$UP/6502-python/tests/6502_test_vectors")}
DORMANN=${DORMANN:-$(first "$REFERENCE/tests/dormann/bin_files" "$UP/6502-python/tests/dormann/bin_files")}
DORMANN=${DORMANN%/bin_files}
PYTHON=$REFERENCE/.venv/bin/python
export JOBS=${JOBS:-4}

began=$SECONDS
current=""
step() { current=$1; echo "== $1 ($((SECONDS - began)) s)"; }
trap 'status=$?; if [ "$status" != 0 ]; then echo "LADDER RED: $current failed (exit $status)"; fi' EXIT

echo "commit $(git -C "$ROOT" rev-parse --short HEAD)$(git -C "$ROOT" diff --quiet HEAD -- src tests scripts Cargo.toml || echo ' (dirty)')," \
    "reference $(git -C "$REFERENCE" rev-parse --short HEAD 2>/dev/null || echo none)," \
    "vectors $VECTORS, dormann $DORMANN," \
    "$(rustc --version)"

step "cargo fmt --check"
nice cargo fmt --manifest-path "$ROOT/Cargo.toml" --check

step "cargo clippy -D warnings"
nice cargo clippy -q --release --all-targets --manifest-path "$ROOT/Cargo.toml" -- -D warnings

step "cargo test --release"
nice cargo test -q --release --manifest-path "$ROOT/Cargo.toml"

step "rung 1: Dormann in lockstep with 6502-python"
nice "$ROOT/scripts/rung1.sh" "$DORMANN" "$PYTHON"

step "rung 2: SingleStepTests"
nice "$ROOT/scripts/rung2.sh" "$VECTORS"

step "rung 3: Dormann natively"
nice "$ROOT/scripts/rung3.sh" "$DORMANN"

step "rung 4: interrupts, resets, JAM and DMA in lockstep with 6502-python"
nice "$ROOT/scripts/rung4.sh" "$PYTHON"

step "rung 5: the frame carries another part"
nice "$ROOT/scripts/rung5.sh"

if [ "$FAULTS" = 1 ]; then
    step "seeded faults"
    nice python3 "$ROOT/scripts/seeded_faults.py" --vectors "$VECTORS" --dormann "$DORMANN"
fi

step "done"
echo "LADDER GREEN"
