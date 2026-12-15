---
status: done
created: 2026-12-15
---

# Intent: the root build is a build graph, not a test list

## Problem

The 2026-11-11 chain (`2026-11-11-buildl-builds-buildl`) scoped the dogfood to four
plugin calls: two binaries, two test targets. It works, but it shows buildl as a task
runner: no target depends on another target's output, nothing is named by discovery,
no archive is packed. The flagship mechanisms — artifact flow through `deps`,
discovery targets with a second declaration pass, caching across a graph — run nowhere
in the authors' own workspace.

## Decision

Keep the four calls, build the binaries at `release`, and add one real artifact on top:
a `buildl-<version>-<platform>.tar.gz` dist archive whose name comes from two discovery
targets (`.buildl-version` via `cat`, the platform via `rust.platform()`), whose inputs
are the two binaries' outputs via `deps`, with `dist` as its alias. CI asserts the new
second-pass counts and smoke-tests the archive. Non-goals, as before: the gate steps
(`fmt`, `clippy`, `doc`, guards), `examples`, `plugins`, `skills` and the book under
buildl — the book cannot join until the plugin stops globbing the whole tree into every
cargo target's inputs.
