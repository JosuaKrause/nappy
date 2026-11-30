# Playtest misty-bison — Check the machine's load before a measurement

2026-11-29.

Note #1829, captured into the inbox by the orchestrating session from the player's words in the session, with the player's further words added to it afterwards.

## #1829

1. **The note.**

   > maybe check the general cpu load ands memory pressure before doing a measurement

2. **Context** (the assistant's):

   Said while the orchestrator was relaying #1827's frame timings, measured windowed at a load average of 2.5–3.6 on 8 cores. At the moment of the note the load average was 6.0 (Chrome's renderer, two Godot runs of agents and the window server at the top) with 59% of memory free.

3. **Read as:** (the assistant's interpretation, not the player's words)

   Every frame-timing measurement first reads the machine's CPU load and memory pressure, waits or refuses while either is high, and records both with its numbers; a manual check done twice becomes a script (woolly-finch 23).

4. **The player's words.**

   > not sure if it should outright block a measurement, though

5. **Read as:** (the assistant's interpretation, not the player's words)

   The check reads and records the machine's load and memory pressure with every measurement and warns when either is high; it does not refuse or hold a measurement on its own. Waiting for a quiet machine is an opt-in flag, not the default.
