# Plan 01: cargo-make goes away

Tasks, in order, one commit each (`build(repo): …`):

1. The three check scripts, verbatim-proofed, shellchecked.
2. CI jobs without cargo-make.
3. Delete `Makefile.toml`; the reference sweep (§3) with the README table.

Proof: §4 of the spec. No Rust code changes; CI proves the full run.
