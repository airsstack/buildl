---
status: done
created: 2026-12-15
built-on: 396eca2
---

# Spec: four Lua gates under `scripts/gates/`

## 1. The gates

One self-contained file each (a dozen shared lines are duplicated, not required:
no module search under `confined` to lean on). Identical checks and messages to the
shell they replace, with two deliberate improvements:

| Gate | Runs under `confined` | Notes |
|---|---|---|
| `crate_edges.lua` | `--allow-read . --allow-exec cargo --allow-env HOME --allow-env PATH` | `cargo tree` per member; mismatch prints the first differing line with its expected and actual text instead of a unified diff |
| `module_edges.lua` | `--allow-read .` | edge listing per module in byte order, exactly the shell's `for` + `sort -u` shape |
| `adapter_isolation.lua` | `--allow-read .` | same listing plus the composition/support rule loop and the `OK (N edges)` line |
| `core_purity.lua` | the cargo grants | `cargo clippy -p buildl-core`; merged-stream scans become per-stream scans, which is equivalent for existence checks; a failed clippy run prints its output and names itself (the shell printed nothing extra) |

- Failure is `error("guard: …", 0)`: airsl exits 1 with the message.
- Sorting is Lua's byte-order `table.sort`, the shell's `LC_ALL=C sort`.
- `.rs` filtering replaces bare recursive grep: the guards analyse Rust sources,
  and only `.rs` files live under the two `src/` trees.

## 2. Wiring

- `build.lua`: each guard target becomes `run = {"airsl", "run", "--policy",
  "confined", <grants>, "scripts/gates/<name>.lua"}` with its old inputs plus its
  gate script (`all_inputs` already covers `scripts/` for the two cargo gates).
- `.buildlignore` gains `!/scripts/`; cargo input sets grow 530 → 534.
- Ceiling `proc.run` gains `airsl`. CI's `dod` job installs it
  (`cargo install --locked airsl-cli`, the shape the `skills` job uses); the
  README's build instructions grow the same line.

## 3. Docs

`book/src/ch11-07-testing-layers.md`: the gate table's guard row, the input count,
and a paragraph on the gates' shape (Lua under `confined`, first-party scripts,
first-difference reporting). Counts and CI lines are unchanged: same nine tests.

## 4. Proof

- `buildl test` on the three cheap gates, green (they prove byte-equivalence with
  the goldens and pattern-equivalence with the greps on this tree).
- `buildl test //:guard-core-purity` once, green (one bounded sandbox compile).
- `clippy`, `doc` and the suites are untouched; full proof stays CI's `dod` job.
