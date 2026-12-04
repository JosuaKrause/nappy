# velvet-tapir — Named test runs in parallel checkouts share one user data directory · 2026-12-03

Inbox #1978 (a crash report with no matching Godot log) and the entry's own filing: every Godot run
on the machine wrote to one `user://` folder. Agents' headless test, rig, shot and probe runs rotated
the player's five log files away within minutes and could touch `save.json`, and two named runs of
`test_save_wiring` from two checkouts failed together (13 and 3 failures, pull request 1666's review).

**Built.** The entry's first way, a per-checkout `user://`, through the engine's own setting and for
every Godot launch at once, not only `tools/test.sh`. `tools/agent-setup.sh` writes a git-ignored
`override.cfg` into each worktree it makes (setup and `--detach`): `application/config/use_custom_user_dir=true`
and `custom_user_dir_name="Nappy-agent-<worktree name>"`. Measured with Godot 4.7.2 on macOS, headless
with `--path`: the file is read over `project.godot`, and the folder is made directly under
`~/Library/Application Support/` (`$XDG_DATA_HOME` or `~/.local/share/` on Linux), beside the default
`Godot/app_userdata/Nappy/`, with `logs/godot.log` in it. `tools/lib_user_dir.sh` holds the path
logic; `tools/telemetry.sh` and `tools/stats.sh` read the folder of their own checkout;
`--remove` and `tools/prune-merged.sh` delete the folder with the worktree, only when the name in
`override.cfg` is exactly `Nappy-agent-<the worktree's own name>`; `--user-dir <name>` adds the file to
a worktree made before it; `tools/measure-ground-frames.sh` copies the caller's file into its own tree.
`tools/lint.sh` fails a `project.godot` that sets either key, since the editor's project-settings save
copies an `override.cfg`'s keys into it (measured in the review) and a committed copy would send the
player's own game to an agent's folder.

**What is done of the entry.** Two named runs from two worktrees made by `agent-setup.sh` write to two
folders, by construction and as measured one at a time; the parallel run of `test_save_wiring.gd`
itself was not started, since one agent runs one Godot at a time. **What is left, and not built:** the
main checkout and a worktree not made by `agent-setup.sh` (the harness's own isolation) still share the
player's folder, and two named runs inside one checkout share its folder. The entry's second way, a
refusal for a named run touching `user://`, is not built either.

**What an agent's import still writes in the player's folder.** The editor creates
`.recovery_mode_lock` in `Godot/app_userdata/Nappy/` while a `--import` runs, and deletes it on exit
(measured in the review). `override.cfg` does not reach it. An agent's import can therefore delete the lock
of the player's open editor, and the player's editor started during an import may offer recovery mode.

**Rejected.** A `HOME` or `XDG_DATA_HOME` set per run (as `tests/test_route_building.gd` does) needs
every tool that launches Godot to set it, and fails for a run started by hand.

**A trap of the probe.** A scratch project with no `run/main_scene` shows "Can't run project: no main
scene defined" as a window on macOS even under `--headless`, on the player's screen. A scratch project
for a probe always has a main scene (a one-node `.tscn`), or the probe runs a script with `--script`.
