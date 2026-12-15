# Plan 01: the gate in build.lua

Tasks, in order, one commit each (`build(repo): …`):

1. `build.lua`: the gate section (seven test targets); `buildl.toml` gains `cargo`.
2. `.github/workflows/ci.yml`: `dod` runs buildl, `self-build` deleted.
3. Docs: `Makefile.toml` header, `book/src/ch11-07-testing-layers.md`, `README.md`.

Proof: §5 of the spec. No Rust code changes, so `cargo make dod` is unaffected; CI
proves the full run.
