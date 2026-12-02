# What the physics_tail of a mark's touch is: the first draw of the words the touch puts on screen

Evidence for the queue entry merry-walrus (the game is laggy again; speckled-elk #1811), item `place-the-task-in-pieces.md`: every mark's
touch is followed by 6.9 to 10.4 ms of `physics_tail` in a windowed run and 0.2 to 2.0 ms headless
(`../merry-walrus-what-is-left-2026-12-01/headless-touch-rows.md`). This folder names the call.

**Claim.** The windowed tail of a mark's touch is the draw of two lines of text that the touch changes, each drawn for the first time in the
process: the mark's long message on the `Teach` label (`HelpText`, a `RichTextLabel`, font size 38, outline 12; set by
`Hud._on_resistance_step_completed()`) takes 4.6 to 5.8 ms, and the task's line ("out there: ...") in the resistance label (`Label`, size 12,
outline 5; set by `Hud._refresh_resistance()` when `_begin_step()` offers the task) takes 2.0 to 2.9 ms: 91 to 97 percent of a tail of 7.5 to 8.8 ms, in
all six mark touches (days 8, 10 and 11, seeds 4242 and 67). Everything else the touch queues, the nodes it adds (on day 8 the task's event instance, its
ground shadow and the new contact point), their draws and the physics server's step after the last draw, is 0.2 to 0.7 ms. **It is a first-time cost**: drawing
the same two strings once at the dawn, through the fallback font into a throwaway canvas item, takes the tail of the same touches to 0.4 to 1.0 ms (6.4 to 8.4 ms
less in the frame record's own `physics_tail`) and costs the dawn 7.8 to 9.3 ms once, in `start_day()` before the clock runs. No node, resource load,
shader or deferred call of the game is in it. The cut is in the decision record (`tools/decisions.sh merry-walrus-amber-hawk`) and in the item `place-the-task-in-pieces.md`.

**Limits.**
- One machine: the fanless MacBook Air (`Mac14,2`, Apple M2, 8 cores), Godot 4.7.2-stable, OpenGL compatibility renderer over Metal, a 1280x720 window, 60 Hz display, the project's own VSync setting.
- **No run started quiet by `tools/machine-quiet.py`'s line** (0.25 load per core): 0.39 to 0.67 a core, with other agents' headless Godot processes beside every run (`runs.md`). The 12 runs are not interleaved: the 6 plain runs came first and the 6 warm runs after, and the load rose through the batch, which works against the warm runs. The two draws are 20 to 60 times as long plain as warm in every pair, which a load of this size does not move.
- **The walk boots at the day**, so the font cache holds none of the day's glyphs when the mark is touched. A player who reaches day 8 through days 1 to 7 has some of them cached (day 1's two lessons at the `Teach` label's size, the earlier marks' words and task lines), so the touch there costs less than here by the share of the day's glyphs seen before. That share is not measured, and neither is a touch with a warmed cache from a played campaign.
- **Days 6, 7, 9, 12 and 13 were not lapped.** Every mark's touch goes through the same `Hud._on_resistance_step_completed()` and `_refresh_resistance()`; the earlier evidence counts the tails on days 8, 10, 11 and 12 alike. Seed 1234 and the day-12 mark were not run.
- **A draw's time is the gap before its `draw` signal fires**, measured by a lap that connects a one-shot callable on every canvas item at the touch (in the touch's physics callback, not in the tail) and timestamps node adds, node removals, five chained deferred probes and the signals against the end of the last physics callback. Anything between two signals is charged to the later one; the probes after the last draw run within 0.03 ms of it and the physics server's step ends 0.06 ms after them, so nothing else is long. The lap's tail and the frame record's `physics_tail` of the same frame agree to 0.2 to 0.3 ms. Both the plain and the warm runs carry the lap.
- **Why a window adds it and headless does not was not read in the engine.** Headless draws the same two lines in 0.7 and 0.15 ms (`tail-blocks-headless-day8-seed4242.txt`), the glyph pages a window rasterizes and uploads being what differs; whether the cost is the rasterization or the page's upload is not separated, and the experiment (draw once, early) moves both.
- The routes are the dev rig's walk (`--route mark,task,calm,home`, `--invincible`), not a person's play. The frame record's whole touch frame also holds the touch's `resistance` bucket (5 to 41 ms by day), which the warm patch does not touch, so the frame time falls by less than the tail does in the rows where that bucket varies between the two runs.

**Source revision.** `origin/main` 9c50c70c099492196fdab1221f05a7284c39b885 (#1913), in a detached scratch checkout (`tools/agent-setup.sh --detach 9c50c70c0 touch-tail-lap`),
with `tools/check.sh` run in it to bake the atlases and import, and the patches below applied and never committed. Tracked changes: the patches' own.

## What was run

```sh
python3 lap-patch/patch_tail.py CHECKOUT      # the lap
python3 ../merry-walrus-what-is-left-2026-12-01/measure.py --root CHECKOUT --output NEW_DIR --mode windowed \
    --plan 8:4242 10:4242 11:4242 8:67 10:67 11:67 --repeats 1 --godot /Applications/Godot.app/Contents/MacOS/Godot
python3 lap-patch/patch_warm.py CHECKOUT      # the cut as an experiment, on top of the lap; the same measure.py line into another NEW_DIR
```

`measure.py` (the earlier folder's, unchanged) runs `--seed S --day D --route mark,task,calm,home --invincible --no-title --no-focus-pause --no-save --frame-record
--player-view --after 300` windowed, one engine at a time, never raising a window, and reads the machine before and after each run. The lap prints a `[TAIL]` block per armed
tick to the run's log: every mark's and task's touch (`_complete_the_contact()`) and a control tick 120 physics ticks after each, an ordinary tick whose tail is 0.1 to 0.2 ms.

## What is kept

| file | what it holds |
|---|---|
| `tail-blocks-plain.txt`, `tail-blocks-warm.txt` | every `[TAIL]` and `[WARM]` line of the 6 plain and the 6 warm runs: the touch blocks (mark and task) and their control ticks, each event timestamped against the end of the last physics callback |
| `tail-blocks-headless-day8-seed4242.txt` | the same blocks from a headless run of day 8, seed 4242, for the headless side of the claim |
| `touch-frames.md` | one row per run: the lap's tail, the two draws, the frame record's own row for the touch frame, plain and warm |
| `runs.md` | the machine's load before and after each run, the run order, the other engines beside it |
| `lap-patch/patch_tail.py`, `lap-patch/patch_warm.py` | the throwaway instrumentation and the cut as an experiment, as source patches; the instrumented tree is never committed |

The frame records (214 to 426 KB each, 12 of them) are not kept: `touch-frames.md` holds the rows of them the claim reads, and the run lines are in the logs' blocks. Nothing was rejected or discarded: 12 windowed runs were made and all 12 are read.
