# Playtest coral-beaver — A sub-agent may start helper agents, in a structured manner

2026-12-11.

One note, said in the orchestrating session after PR #2127 merged the rule that an agent starts no Workflow and spawns no agent of its own unless its brief names it (record tawny-ibis): the player's question about it and their answer to the orchestrator's explanation.

## #2128

1. **The note.**

   > what is the issue with a subagent running subagents?

2. **Context** (the assistant's):

   Asked after PR #2127 merged the rule (record tawny-ibis) that an agent starts no Workflow and spawns no agent of its own unless its brief names it. The orchestrator answered that only the Workflow opt-in is the harness's rule, and that the ban on an agent's own agents was its own proposal, resting on the engine limit, the model table, the agent stats and worktree isolation; it offered to narrow the rule to read-only helpers that run no game.

3. **The player's words.**

   > we can allow it in a structured manner

4. **Read as:** (the assistant's interpretation, not the player's words)

   A sub-agent may start agents of its own under a fixed structure that keeps them in the orchestrator's plan (the engine limit, the model table, the grading and the worktrees); a Workflow keeps needing the player's opt-in. The rule merged in #2127 is changed to say so.
