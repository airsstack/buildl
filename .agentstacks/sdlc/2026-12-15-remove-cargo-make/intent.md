---
status: done
created: 2026-12-15
---

# Intent: cargo-make goes, buildl stays

## Problem

The repository is built by two systems: `build.lua` owns the gate since the last
chain, while `Makefile.toml` still owns the examples, plugins and skills checks, the
book tasks and a dozen development helpers, and CI still installs cargo-make for
four jobs. Two runners, two places for every command.

## Decision

Delete `Makefile.toml` and stop installing cargo-make anywhere. What can live in
`build.lua` already does (the gate, the binaries, the dist archive). The rest cannot
be buildl targets: the `rust` plugin declares every non-ignored file as an input of
every cargo target, so un-ignoring `examples/`, `plugins/`, `skills/` or `book/`
would make a docs or example edit rebuild all of cargo — the property the book
documents, broken. Those checks become plain shell scripts beside what they check
(`examples/check-all.sh`, `plugins/check.sh`, `skills/check.sh`, bodies verbatim
from the Makefile tasks), run by CI and developers alike; one-command helpers become
raw commands in the README. If the plugin ever scopes its inputs to the cargo tree,
the scripts can move into `build.lua` as targets.
