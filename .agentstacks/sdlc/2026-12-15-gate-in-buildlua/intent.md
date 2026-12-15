---
status: done
created: 2026-12-15
---

# Intent: `buildl test` is the Definition of Done

## Problem

The repository has two gates that disagree about who is canonical: `cargo make dod`
runs the five gate steps plus the guards, while `build.lua` covers only the two test
steps. CI runs both. Every other job builds its binaries with cargo directly. buildl
is a sidecar in its own repository instead of the entrypoint.

## Decision

The agentstacks shape (option C there): `buildl test` becomes the Definition of Done.
`build.lua` gains the missing gate steps as test targets — `fmt-check`, `clippy`,
`doc` and the four guards, with the guard scripts copied verbatim from `Makefile.toml`
— and CI's `dod` job runs the pinned buildl (`buildl build`, `buildl test`) instead of
`cargo make dod`. `Makefile.toml` stays the local runner and the source of the
commands; the two are changed together. Out of scope, as decided: the release
workflow (dist-owned), `deny`, `book`, `msrv`, `reapi-codegen`, `pages`, `smoke`, and
the binary-producing steps of the `examples`, `skills` and remote jobs.
