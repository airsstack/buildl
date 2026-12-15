# Plan 01: Lua gates

Tasks, in order, one commit each (`build(repo): …`):

1. `scripts/gates/`: the four Lua gates.
2. `build.lua`, `buildl.toml`, `.buildlignore`: the rewiring.
3. CI's `dod` job (airsl install), the book, the README.

Proof: §4 of the spec. No Rust code changes; CI proves the full run.
