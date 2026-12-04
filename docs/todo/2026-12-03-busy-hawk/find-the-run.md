# Find the run that crashed

Match the crash's start time against every agent transcript of that session (the sub-agent logs under the Claude Code project folder, their Godot commands with timestamps), name the command that started a Godot at 02:43:32 UTC on 2026-12-04, and rerun it in a scratch copy to see whether it crashes again. A bug that does not reproduce here stays open with what was ruled out; if it reproduces, the engine crash is reported upstream with the reproduction, and the tool that ran it avoids the trigger.
