# Playtest feathery-pelican — Lower the context numbers for the 400k autocompact

2026-12-01.

## #1917

1. **The note.**

   > autocompact default settings now have changed to 400k. can we update the warning scripts etc to account for that? I guess we need to lower things

2. **Read as:** (the assistant's interpretation, not the player's words)

   The harness now compacts an agent's context at 400k tokens by default, so the three context numbers (a task scoped to about 300k, a resume refused past 400k, an agent reassessed at 500k) sit at or past the point where the agent's context is summarized: the reassessment can never fire and the resume refusal lands on compaction. Lower all three, keeping their order under 400k. Proposed, open to overturn: a task scoped to about 250k, a resume refused past 300k, an agent reassessed at 350k.

3. **Context** (the assistant's):

   Said in reply to the orchestrator's proposal on this note: a task scoped to about 250k, a resume refused past 300k, an agent reassessed at 350k, all under the 400k autocompact.

4. **The player's words.**

   > sounds good
