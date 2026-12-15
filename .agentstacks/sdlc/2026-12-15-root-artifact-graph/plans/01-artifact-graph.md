# Plan 01: root artifact graph

Tasks, in order, one commit each (`build(repo): …`):

1. `build.lua`: release binaries, version discovery, dist archive + alias.
2. `buildl.toml` (`cat`, `tar`) and `.buildlignore` (`!/.buildl-version`).
3. `.github/workflows/ci.yml`: new second-pass line, archive smoke step.
4. Docs: `book/src/ch11-07-testing-layers.md` and `README.md`.

Proof after each task: `buildl check`, then the §5 sequence once all four land.
No Rust code changes, so `cargo make dod` is unaffected; CI proves the full run.
