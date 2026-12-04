# tall-llama — the task line once a task is done, and day 8's mark line in the narrowest window

Source: main at 48a94bd2e with this branch's comment-only change to `src/ui/hud.gd`, windowed, macOS,
`tools/shot.sh`. A capture is dated runtime evidence of one build and one scene, never an approved
reference.

**What they show.** fluffy-alpaca: the bottom-left task line goes once the task is done
(`Hud._on_resistance_step_completed()`). rosy-raven: day 8's mark line, "Take what's in the stroller
to the burnt building.", fits on one line wherever it is shown.

- `task-line-standing.png`: day 7's scene (`scene-recipes/task-07-package.json`, played scripted),
  the mark read and the van still waiting 95px away: the HUD's bottom-left reads "resistance .....
  out there: a van, waiting".
- `task-line-gone.png`: the same scene, the van reached: the line is gone, the resistance dots show
  the first task done ("resistance *...."), and the robber the done task sends is coming in from the
  right. The scene's own walk ends 95px short of the van, so this run plays a copy of the recipe with
  three playback values changed and nothing else: `walk` is the recipe's
  `1.74@85@0.45n0.45s5.91w0.9s` followed by `1.2@219@`, `duration` is 12.0 and `capture_at` is 11.0.
  `tools/shot.sh <out>.png 11 --recipe <the copy> --recipe-mode scripted --invincible --no-title
  --no-save`. The copy is not committed; the recipe in `scene-recipes/` is unchanged. A windowed run's
  clock is not the headless run's tick count, so the walk's length was found by running it.
- `day-8-line-narrow-window.png`: day 8's scene (`scene-recipes/task-08-burnt-shell.json`, scripted),
  2.6s in, the mark just read: `RESOLUTION=720x1280 tools/shot.sh <out>.png 2.6 --recipe
  scene-recipes/task-08-burnt-shell.json --recipe-mode scripted --touch --invincible --no-title
  --no-save`. The picture is turned a quarter, as a portrait touch window presents the game
  (`ScreenOrientation`), so the line reads top to bottom. It is one line, from "Take" to "building.".

**Limits.** The game declares no minimum window size: every window shows the 1280x720 design box,
scaled with its aspect kept, and the teaching line's box is 1040px wide inside it. The 720x1280
portrait touch window is the narrowest presentation the game has a layout for, and is the orchestrator's
pick for "the narrowest window the game supports", open to the player's overturn. A smaller desktop
window shows the same box scaled down. One seed and one day each; the line's wrap at other sizes is
`SentenceLines.break_for_help()` against the same 1040px box.

**Run artifacts retained, and why.** Only the three stills above, one per claim: the standing and gone
task line are a before and an after of the same scene, and the day 8 still is the one picture of its
line. Left in scratch space and not committed: the earlier attempts of the same captures (a scripted
run that stopped before the van was reached, and a standalone day 7 walk on a different map, which
never completed the task), the lengthened copy of the recipe (its three changed values are listed
above), the runs' `run.log` files and telemetry folders (nothing here claims behaviour a log would
prove) and the automatic screenshots the runs wrote.
