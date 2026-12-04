# sandy-finch — An agent's Godot runs keep their own user:// folder · 2026-12-03 · not from an entry

Inbox #1978 (crash report with no matching Godot log). Every Godot run on the machine wrote to
the same `user://` folder, so agents' headless test, rig, shot and probe runs rotated the player's
five log files away within minutes and could touch `save.json`.

**Built.** `tools/agent-setup.sh` writes a git-ignored `override.cfg` into each worktree it makes
(setup and `--detach`): `application/config/use_custom_user_dir=true` and
`custom_user_dir_name="Nappy-agent-<worktree name>"`. Measured with Godot 4.7.2 on macOS, headless
with `--path`: the file is read over `project.godot`, and the folder is made directly under
`~/Library/Application Support/` (`$XDG_DATA_HOME` or `~/.local/share/` on Linux), beside the
default `Godot/app_userdata/Nappy/`, with `logs/godot.log` in it. `tools/lib_user_dir.sh` holds the
path logic; `tools/telemetry.sh` and `tools/stats.sh` read the folder of their own checkout;
`--remove` and `tools/prune-merged.sh` delete the folder with the worktree, only when it is named
`Nappy-agent-<words>`; `--user-dir <name>` adds the file to a worktree made before it.

**Rejected.** A `HOME` or `XDG_DATA_HOME` set per run (as `tests/test_route_building.gd` does) needs
every tool that launches Godot to set it, and fails for a run started by hand; the file reaches
every launch of the project at once.

**A trap of the probe.** The first probe ran a scratch project with no `run/main_scene`: Godot
shows "Can't run project: no main scene defined" as a window on macOS even under `--headless`,
on the player's screen. A scratch project for a probe always has a main scene (a one-node
`.tscn`), or the probe runs a script with `--script`.
