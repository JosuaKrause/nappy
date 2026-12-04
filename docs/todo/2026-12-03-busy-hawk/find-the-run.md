# Find the run that crashed

Match the crash's start time against every agent transcript of that session (the sub-agent logs under the Claude Code project folder, their Godot commands with timestamps), name the command that started a Godot at 02:43:32 UTC on 2026-12-04, and rerun it in a scratch copy to see whether it crashes again. A bug that does not reproduce here stays open with what was ruled out. If no agent's command matches 02:43:32 UTC, say so: the agents' runs are ruled out, and the launcher stays unidentified.

Proposed, not asked for: if it reproduces, the engine crash is reported upstream with the reproduction, and the tool that ran it avoids the trigger. The plainer alternative is to file what the run shows and stop there.
