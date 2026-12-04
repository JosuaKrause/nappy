priority: now

# busy-hawk — Find the agent run behind the Godot crash of 2026-12-03 · filed 2026-12-03

The player, 2026-12-03 ([merry-ibis](../../playtests/2026-12-03-merry-ibis.md), inbox #1978):

> crash

> I didn't start godot. maybe an agent did

**Read as:** a Godot process crashed on the machine while the player was not running Godot, and probably one of the agents' runs did it (the player's "maybe"); find which run and what it did, or rule the agents' runs out, and say whether the engine crash can recur in the tools.

**Context** (the filer's): macOS's crash report (Godot 4.7.2, started 21:43:32 local and crashed 21:45:52, launched from Terminal, the app every agent's shell runs under) shows an EXC_BAD_ACCESS reading address 0x70, a null pointer on the main thread inside the engine, with no symbols. No game telemetry folder starts then, so it was not a game run of the player's. The tab-rewrite investigator (record crisp-newt) ran no Godot after 02:35 UTC and about twenty headless imports with the player's editor layout did not crash. An agent worktree made by `tools/agent-setup.sh` logs to its own folder (record velvet-tapir); a checkout made any other way still logs to the player's.
