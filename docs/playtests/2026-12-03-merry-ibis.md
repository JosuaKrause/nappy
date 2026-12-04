# Playtest merry-ibis — A crash, and the test runs rotate the player’s Godot logs away

2026-12-03.

## #1978

1. **The note.**

   > crash

2. **Context** (the assistant's):

   Said in the chat on 2026-12-04 (21:49 local, 2026-12-03). The one Godot crash report on the machine (~/Library/Logs/DiagnosticReports/Godot-2026-12-03-214552.ips): a Godot 4.7.2 process from /Applications/Godot.app started 21:43:32 and crashed 21:45:52, EXC_BAD_ACCESS reading address 0x70 (a null pointer) on the main thread inside the engine, no symbols; no game telemetry folder starts at that time (the player's last run folder is run-213458, 21:34:58). The Godot logs under user://logs keep five files and the agents' headless test runs, which share the same user:// folder, had rotated the crashed process's log away within minutes.

3. **Read as:** (the assistant's interpretation, not the player's words)

   Something the player was running crashed; find what (the game or the editor), why, and fix it. And the agents' test runs must not share the player's user:// folder, which overwrote the crash's log.

4. **The player's words.**

   > I didn't start godot. maybe an agent did

5. **Context** (the assistant's):

   Said in the chat on 2026-12-03 (local), after the orchestrator asked how they started Godot when it said "no main scene defined in the project" (the player's earlier message: "no main scene defined in the project?"). The orchestrator traced the alert to an agent's scratch probe at 02:57 UTC (the user-dir fix, a248b417): a headless Godot run on a scratch project.godot with no main scene, which on macOS still shows an alert window. The crash at 02:43:32 UTC had no game telemetry; the tab-rewrite investigator (a6914dcb) is asked whether it was its run.

6. **Context** (the assistant's):

   The tab-rewrite investigator (PR #1975, record crisp-newt) reports: the crashed process was launched from Terminal (the app every agent's shell runs under) at 02:43:32 UTC; none of its own runs started after 02:35 UTC and none ran the editor; about twenty headless --import runs with the player's editor layout did not crash. The crash's launcher stays unidentified.
