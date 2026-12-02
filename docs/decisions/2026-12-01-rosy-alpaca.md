# rosy-alpaca — The three context numbers sit under the harness's 400k autocompact: 250k, 300k, 350k · 2026-12-01 · not from an entry

**The ask.** The harness now compacts a sub-agent's context at 400k tokens by default; the player
asked for the warning scripts and rules to account for it and lower the numbers (inbox #1917 in
feathery-pelican).

## What changed

Three numbers of context moved, keeping their order (limit, then resume refusal, then reassessment)
and all under the compaction:

| Number | Was | Now | Where it lives |
|---|---|---|---|
| A task is scoped to finish under | about 300k | about 250k | `references/writing-a-brief.md`, "Sizing the task"; read by `tools/agents-to-reassess.py` for its `past-guide` note |
| A resume is refused once past | 400k | 300k | the same file; `.claude/hooks/resume-guard.py` reads it from the sentence |
| An agent is reassessed at | 500k | 350k | `.claude/skills/orchestrating/SKILL.md`; `REASSESS_CONTEXT` in `tools/agents-to-reassess.py` and its help text |

`tools/usage-report.py` `LONG_CONTEXT` (the count of agents whose largest context passed it, shown as
`>300kctx`) was written as the old scoping limit, 300k, beside `LONG_TURNS = 150`, the old turn limit;
it follows the scoping limit and is 250k.

**Why they moved.** At 400k the harness summarizes the context itself. A resume refused past 400k
landed on compaction, so the refusal and the hook's refusal of an automatically compacted agent were
the same event. A reassessment at 500k could never fire, because an agent was compacted before it
reached it. A task scoped to 300k left only 100k between its end and the compaction.

**The values are the orchestrator's pick, open to overturn**: the player's words say to lower the
numbers (inbox #1917 in feathery-pelican), not to what. 250k, 300k and 350k keep each 50k apart and
the largest 50k under the compaction, so a reassessment can fire before the summary replaces what
the agent knew.

The resume guard's existing refusal of an automatically compacted agent stays. Codex's adapter
(`tools/codex-hooks.py`) is frozen and carries none of these numbers.

## Tried and not done

- **Leaving 300k and 400k**: the resume refusal would sit on the compaction and the reassessment
  would lie past it.
- **Reading the harness's compaction number from a setting**: the hook and the script read the
  number out of the skill's sentence on purpose (one owner), and the harness's value is not in the
  repository.
