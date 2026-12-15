---
status: done
created: 2026-12-15
---

# Intent: the guards are Lua gates, not shell blobs

## Problem

The four guard targets in `build.lua` embed ~130 lines of shell in `[==[` blobs.
Shell was the expedient carrier when the scripts were copied verbatim from
`Makefile.toml`; that file is now deleted, so the verbatim property pins nothing
anymore. The build file of a Lua build system should not be half shell.

## Decision

Rewrite the four guards as Lua gate scripts under `scripts/gates/`, run with
`airsl run --policy confined` (the agentstacks shape), with identical checks and
messages. `airsl` joins the gate's tools: the ceiling, CI's `dod` job and the
README's build instructions. `scripts/` is un-ignored (four small files join the
cargo input sets). Confined, not trusted: every gate needs at most file reads plus,
for the two cargo gates, `--allow-exec cargo` with `HOME` and `PATH` — proven by
probe on 2026-12-15, `cargo tree` and `cargo clippy` both exit 0 under it.
