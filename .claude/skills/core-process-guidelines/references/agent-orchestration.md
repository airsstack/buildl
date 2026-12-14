# Agent Orchestration

How delegated agents chain together and where the human gate sits. This reference states the
**principles**; the operational driver that runs the flow is the `/core-orchestrate` skill — invoke that to
execute, read this to understand the rules it enforces.

## Why this matters

Delegation without a fixed flow drifts: a coder's diff reaches a commit unreviewed, a reviewer starts
editing instead of reporting, or an agent spawns another agent and the human gate disappears. These rules
fix the flow so every delegated change passes through review and through the user before it lands.

## The agents

| Agent | Model | Role |
|-------|-------|------|
| `core-explorer` | haiku | Read-only locator; finds and maps code. Refuses judgment. |
| `core-coder` | sonnet | Executes one scoped task with strict TDD, runs the DoD, leaves changes in the tree. Never commits. |
| `core-reviewer` | opus | Re-runs the DoD, reviews the diff for correctness + style, AND reviews against the spec/plan intent. Report-only. |

## Agents are leaves

- A spawned agent does NOT spawn another agent — none of them can spawn.
- All chaining lives in the orchestrator: the main thread, or a one-level workflow script.
- A reviewer never calls a coder. The orchestrator takes the reviewer's findings and spawns a *fresh*
  coder. Every result passes through the orchestrator, so the gate is never bypassed.

## The flow

1. **Locate (optional).** Spawn `core-explorer` when the task needs code found or a directory mapped first.
2. **Implement.** Spawn `core-coder` per scoped task. Independent tasks → parallel coder spawns.
3. **Review.** On the coder's receipt, spawn `core-reviewer` over the diff — one report covering the DoD,
   code correctness/style, and spec/plan compliance.
4. **Fix loop.** Findings route back through the orchestrator to a fresh coder. Repeat 3–4 until clean.
5. **Commit gate.** The orchestrator shows the USER the diff + the reviewer's report and waits for
   explicit approval. No agent commits.

## Selective delegation

Delegation trades total token spend for main-context longevity — each spawn re-pays a fixed overhead.

- Delegate genuinely heavy work: multi-file writes, full-diff reviews, broad locating.
- Keep trivia inline on the main thread (a one-line edit costs more delegated than done directly).
- Don't blanket-delegate to "keep context clean" — it raises total cost for no gain.

## Reach for explorer by default when locating

Locating is not only a pre-coder step — it is the default for any broad or
multi-file search, standalone or not. Before reading widely yourself, ask: am I
*finding/mapping* (→ explorer) or *understanding/judging* (→ inline)?

- **Delegate to explorer:** "where is X defined", "what calls Y", "every use of
  Z", "map this directory", locating across an unfamiliar tree. It returns
  `file:line` tables — the main context never absorbs the file bodies it sifted.
- **Keep inline:** a single read at a known path; any task needing synthesis or
  judgment (explorer HARD-REFUSES that and will bounce it back); docs that need
  interpreting rather than locating.

The win is token-shaped: explorer (haiku) burns its own cheap context grepping
and reading, and hands back a compact table. Reading the same breadth on the
main thread pulls every scanned line into the expensive context for the rest of
the session.

## Validate before trust

Before a new or changed agent gates real work, dry-run it on known-good material (e.g. an
already-reviewed diff) and confirm its output and judgment. A custom agent becomes spawnable only in a
session that started with its file present — author it, then validate in a fresh session before relying
on it.

## Anti-patterns

- An agent spawning another agent (recursion hides steps, bypasses the gate). Forbidden — agents
  cannot spawn.
- A coder diff going straight to commit without a review pass.
- A reviewer that edits files or proposes large refactors instead of reporting.
- Any agent running `git commit`. The user is the commit gate.
- Treating the coder's "DoD green" as the check. The reviewer re-runs the DoD itself; that independent
  run is what the commit gate rests on.
