---
status: done
created: 2026-12-15
built-on: 396eca2
---

# Spec: the gate as buildl test targets

## 1. `build.lua`: seven new test targets

Below the existing calls, a gate section mirroring `cargo make dod`. One shared env,
`{ HOME = "unkeyed", PATH = "unkeyed" }`; `fmt-check` reads the manifests and the
`crates/**/*.rs` files; `clippy` and `doc` read the same set the plugin's targets
read — `sources("**/*")` minus `target/` and `.git/`, filtered in Lua — because they
compile and run what the tests compile and run.

| Target | Runs |
|---|---|
| `fmt-check` | `cargo fmt --all -- --check`, cargo direct |
| `clippy` | `cargo clippy --workspace --all-targets --all-features -- -D warnings`, cargo direct |
| `doc` | `sh -c "RUSTDOCFLAGS='-D warnings' exec cargo doc --workspace --all-features --no-deps"` |
| `guard-crate-edges`, `guard-module-edges`, `guard-adapter-isolation`, `guard-core-purity` | the `Makefile.toml` scripts verbatim in `[==[`…`]==]` |

- `doc` inlines `RUSTDOCFLAGS` in the shell command instead of taking it as keyed env
  (the agentstacks shape): a gate step must fail closed, and an unset ambient
  variable would silently turn it into a report. The flag is still keyed — it sits in
  the `run` string.
- The guard scripts embed verbatim: they hold no `]==]` and no `$out`/`$in`/`$deps`
  placeholder (probed 2026-12-15). `[==[` is needed because `[[:space:]]` holds `]]`.
- `guard-module-edges` reads the `buildl-core/src/**/*.rs` files and its golden;
  `guard-adapter-isolation` the `buildl/src/**/*.rs` files with no env. The two guards
  that run cargo take every input: `cargo tree` and `cargo clippy` refuse a workspace
  whose member targets are missing, so manifests alone fail (seen 2026-12-15:
  `no targets specified in the manifest`).
- Ceiling `proc.run` gains `cargo`. Everything else stays.

## 2. Counts

`buildl test` runs nine tests: the two suites plus `fmt-check`, `clippy`, `doc` and
the four guards. A pass that changes
nothing ends `tests: 9 passed (9 cached)`; `buildl build` ends `4 built, 3 cached`.
Lesson, learned from CI's first red run on PR #39: cached discoveries are counted in
neither the build summary nor the plan totals, so the two discoveries stay silent in
both lines (a scratch probe reproduces it: cold `5 built`, second `2 built, 3 cached`,
plan `1 to run, 2 conditional, 0 clean`).

## 3. CI: `dod` runs buildl, `self-build` goes away

The `dod` job keeps its id and matrix and takes the old `self-build` body — pin
install, toolchain key, `.buildl` cache, `plugins fetch`, `buildl build`,
`buildl test`, the second-pass expects, the dist smoke, `gc` — with the new test
line and `timeout-minutes: 60`. The `self-build` job is deleted. Risk, flagged to
the author: if `self-build` is a required status check, protection must move to
`dod` (kept, so usually nothing changes).

## 4. `Makefile.toml`, book, README

- `Makefile.toml`'s header stops saying CI runs `cargo make dod`: CI runs the gate
  through buildl, this file stays the local runner and the source of the commands.
- `book/src/ch11-07-testing-layers.md`: the gate table, the guard-duplication note,
  the `dod` job section, the Mermaid lines. `README.md`: the gate sentence.
- Drift rule, stated in `build.lua`: the gate commands mirror `Makefile.toml`; change
  both together.

## 5. Proof

- `buildl check` → 19 declarations with the discoveries run.
- `buildl test //:fmt-check //:guard-crate-edges //:guard-module-edges //:guard-adapter-isolation`
  → 4 passed (observed; `guard-core-purity`, `clippy`, `doc` and the suites go to CI:
  each pays a full sandbox cargo compile).
- Full proof is CI's `dod` job on both operating systems.
