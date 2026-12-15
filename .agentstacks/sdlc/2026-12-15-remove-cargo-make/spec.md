---
status: done
created: 2026-12-15
built-on: 396eca2
---

# Spec: every Makefile task has a new home

## 1. Mapping

| Makefile task | New home |
|---|---|
| `dod`, `fmt-check`, `clippy`, `doc`, `test`, `test-doc`, the four guards | `build.lua` (previous chain) |
| `examples` | `examples/check-all.sh`: shebang, root-anchoring `cd`, the task body verbatim |
| `plugins` | `plugins/check.sh`: same shape |
| `skills` | `skills/check.sh`: same shape; its `shellcheck` line also covers the three new scripts and `examples/check.sh` |
| `reapi-codegen` | the raw `cargo run --locked --manifest-path tools/reapi-codegen/Cargo.toml`, in CI and in the tool's own comments |
| `deny` | the raw `cargo deny check -D unused-wrapper` (CI already runs it); `deny.toml`'s comment |
| `book`, `book-build`, `book-mdbook`, `book-mermaid` | raw `mdbook` commands (CI already runs them); README table |
| `install`, `fmt`, `clippy-fix`, `publish-dry-run`, `dod-crate`, `skills-claude` | raw commands in a README Development section |

The scripts' bodies are proved verbatim by extracting them back out and diffing
against the Makefile bodies before it is deleted. The root-anchoring `cd` is the
only addition: `cd "$(dirname "$0")/.."` so the scripts run from anywhere.

## 2. CI

- `examples`: `sh examples/check-all.sh`; drop the cargo-make install step.
- `skills`: `sh skills/check.sh` and `sh plugins/check.sh`; drop the install step.
- `reapi-codegen`: the raw `cargo run` line; drop the install step.
- Comments stop naming cargo-make (`dod` header, `deny`'s "both places", `msrv`'s
  "no cargo-make task"). No job installs cargo-make afterwards.

## 3. Reference sweep

`Makefile.toml` is deleted. Every live `cargo make` / `cargo-make` reference moves:
`AGENTS.md` (status, book, skills, adapter isolation, gates), `README.md` (install
table, gate sentence, new Development section), `examples/README.md`,
`build.lua`'s gate comments, `book/src/ch01-01-installation.md`,
`ch11-03-four-crates.md`, `ch11-05-determinism-rules.md`,
`ch11-06-decision-records.md` (a live "Checked by" pointer, not history),
`ch11-07-testing-layers.md`, `deny.toml`, `crates/buildl-core/clippy.toml`,
`crates/buildl-core/src/json/canonical.rs`, `tools/reapi-codegen`,
`skills/tests` comments. Kept deliberately: `ch11-08` (cargo-make as the theory's
example of a task runner), historical `.agentstacks` chains, and the managed
`.agents/`, `.claude/`, `.muse/` trees, which are never hand-edited.

## 4. Proof

- The three scripts diff verbatim against the deleted bodies (saved output).
- `shellcheck` passes on all four example/skill/plugin scripts; `sh -n` on each.
- `sh plugins/check.sh` passes locally (airsl is installed).
- `ci.yml` parses; `buildl check` still 19 declarations.
- `grep -rn "cargo make\|cargo-make"` shows only the §3 keep-list.
- Full proof is CI: the `examples`, `skills` and `reapi-codegen` jobs on their
  runners (`skills/check.sh` and `examples/check-all.sh` never run here: cargo
  builds plus full-matrix checks).
