#!/bin/sh
# Checks every example but `remote`: builds the binaries, then runs check.sh on each.
# `remote` is left out: it needs a remote execution server.
# Runs from anywhere; the work happens at the repository root.
cd "$(dirname "$0")/.." || exit 1

set -e
cargo build -p buildl-cli -p buildl-cargo
BUILDL="${CARGO_TARGET_DIR:-$(pwd)/target}/debug/buildl"
export BUILDL

for example in examples/*/; do
    example="${example%/}"
    [ -f "${example}/assert.sh" ] || continue
    [ "${example}" = "examples/remote" ] && continue
    sh examples/check.sh "${example}"
done
