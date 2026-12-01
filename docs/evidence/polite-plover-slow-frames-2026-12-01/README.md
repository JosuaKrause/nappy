# What is inside the slow frames now: desktop frame records of whole days, attributed to calls

Evidence for the queue entry polite-plover (attribute the remaining slow frames before another
optimization; tiny-lark #931, speckled-elk #1811: the lag on the laptop is in the normal game, measured
natively).

**Claim.** On this Mac, playing whole days 1, 3, 8, 12 and 14 on three seeds, what a slow frame (over the
record's own 25 ms line, one and a half refreshes at 60 Hz) holds depends on what else the machine is doing:
with it at about half a core's load the script's buckets are not slow and the renderer holds the frame for one
refresh, and at the 25 ms line no script bucket moves; at 0.65 to 1.5 (this workspace's state with other agents'
engines running, not the player's laptop's) the crowd's tick leads the script's share, and a fifth off it removes
53 percent of the frames over 25 ms, which sit a median 0.9 ms over that line and none of which is over 33 ms. At the
60 Hz refresh's 16.7 ms line the crowd matters on days 1 and 3 at every load. Three one-tick spans of 20 to 90 ms are
attributed to a call that comes back at the same game tick on every run.

**Limits.** One machine: a fanless MacBook Air (`Mac14,2`, Apple M2, 8 cores, 16 GiB, macOS 27.2.1, Godot
4.7.2-stable, OpenGL compatibility renderer over Metal, a 1280x720 window at device pixel ratio 2, display
60 Hz). The machine was never quiet by `tools/machine-quiet.py`'s line (0.25 load per core): the best runs read
0.43 to 0.64, most 0.65 to 1.0 and three 2.6 to 11 (other agents' engines, named in every run's
`other_engines_seen`, up to eight beside it), so the numbers are read by load and no run is a quiet one. **The
load strata are this workspace's, with other agents' engines running; the player's laptop's own load is not
measured** (the note says "the laptop", and this is a laptop), so "0.65 to 1.5" is not the player's usual state.
The crowd's cost grows with the load (the day-3 crowd tick is 5.2 ms at under 0.65 and 9.3 at 0.65 to 1.5), so part of
its lead in the middle stratum is contention. The route is the
dev route rig's walk of the day (`--route mark,task,calm,home`) with `--invincible`, not a person's play: it
ends when she is home, 45 to 140 s of day time, so an "active-play window" here is the whole of that walk. GPU
time is not measured: `render` is the renderer's CPU side plus the buffer swap's wait. No comparison with another
revision is made (all runs are `main`), so nothing here is a before and after.

**Source revision.** `origin/main` d2351433d18b320f4bea75eae76ee317d9aa7b42, which has #1220, #1878, #1879,
#1886 and #1877; the cheaper route rig (#1885) is not on it, so the rig's own planning still shows in the
`rig` bucket and is left out of every ranking. A frame record taken after #1885 gives the frame
percentiles again without the rig (`frame_without_rig_*` in its summary); `analyze.py` computes that for these
older records itself, and a rerun on a newer `main` reads a frame's length from the same column.

## What was run

`measure.py` launches one engine at a time, windowed, with no `--always-on-top` and no raised window, and waits
only for another windowed Godot to end (none ran beside a run). It runs `--seed S --day D --route
mark,task,calm,home --invincible --no-title --no-focus-pause --no-save --frame-record --player-view`: the
project's own VSync setting (frames ran at 55 to 118 a second, so the display did not pace them), the release
build's HUD, telemetry on as a player has it. Before and after every run `tools/machine-quiet.py --record`
reads the machine; both readings sit beside each record.

| folder | runs | seeds | days | load per core before the run | what it is |
|---|---:|---|---|---|---|
| `batch1-windowed-seeds-4242-and-67` | 20 (and a discarded warmup) | 4242, 67 | 1, 3, 8, 12, 14 | 0.73 to 0.99 | two rounds, rotated |
| `batch2-windowed-seed-1234` | 10 | 1234 | 1, 3, 8, 12, 14 | 0.43 to 0.64; the last two 2.6 and 5.9 | two rounds; a test run of eight engines began during its tenth and ninth |
| `batch3-windowed-seeds-4242-and-67` | 10 | 4242, 67 | 1, 3, 8, 12, 14 | 0.57 to 0.77 | one round, after a wait of about seven minutes for 0.6 |
| `headless-spike-laps`, `headless-siting-laps` | 10 and 5 | 4242, 67 and 4242, 67, 1234 | 1, 3, 8, 12, 14 and 8, 12, 14 | 0.43 to 0.67 | the same days headless on a **throwaway-instrumented** checkout (`instrument.py`, never committed): a timing lap per call, printed when over its floor |
| `instrumented-means-windowed`, `-headless` | 4 and 1 | 4242 | 1, 3, 8, 14 and 3 | 0.46 to 0.70 | the same laps, their means over a whole day |

No capture was rejected (the acceptance line is a drawn frame in at least 99.5 percent of rows, and an exit of
0 with no script error). The game is deterministic in the record's tick: a headless and a windowed run of one
seed and day put the same events at the same tick (day 8, seed 4242: a 51 ms events frame at tick 736 in the
headless record and 58 to 77 ms in the windowed ones), which lets a lap printed by a headless run name a span seen in a
windowed record; the lap's tick is the record's tick plus 10. `instrument.py` applies the union of the laps the
three instrumented folders needed (the siting laps came last), so the earlier folders ran a subset of it.

**Two readings of the records.** The route rig plans for 76 to 210 ms in one frame now and then (its `rig`
bucket, zero in play), and the engine then runs the physics ticks that frame owed in the frames after it (up to
seven crowd ticks in one frame), so the crowd's cost in those frames is the rig's. A frame in which the rig took 30
ms or more and the three after it are left out of every ranking (`analyze.py`'s `rigged`: 1548 of 208426
frames, 323 of them over the line); a frame's length leaves out its `rig`. The exclusion has three groups
(`analysis-two-lines.md`, last table): the rig's own 387 frames (33 over the line), the 360 catch-up frames of two or
more physics steps in the three after one (230 over), and 801 frames of one step or none in those three (60 over, 2.6
percent of the 2240 slow frames: real slow frames with no catch-up in them, crowd 2.4 to 12 ms, left out with the
rest because the three frames after a long one are not told apart one by one). The day's first second (30 ticks) is
ranked on its own.

## What is inside the slow frames

Over the line: 2240 of 204902 frames (1.1 percent; the day's first second and the rig's frames left out), 96
percent of them frames that ran a physics tick (the game steps at 30 Hz, so every other frame carries the crowd,
the events and the resistance). The excess is a bucket's time in a slow frame over the median of an ordinary frame
of the same day and kind. The full tables are `analysis-all-runs.md`, `analysis-load-under-0.65.md` and
`analysis-load-0.65-to-1.5.md` (commands at the end).

| the machine's load per core (the larger of before and after) | runs | slow frames | what holds the excess |
|---|---:|---:|---|
| under 0.65 | 9 | 238 of 52569 (0.5 percent) | **render, 92 percent** (17.9 ms in a slow frame against 2.0 in an ordinary tick frame); the script's buckets do not move: crowd +0.25 ms, events +0.41, cues -0.03 |
| 0.65 to 1.5 (this workspace's busy state) | 28 | 1419 of 138736 (1.0 percent) | render 43 percent, **crowd 16 percent** (the largest excess in 741 of the 1419), events 13, cues 9, scenery 4, unit_draw 3, draw 3, resistance 2 |
| over 1.5 | 3 | 583 of 13597 (4.3 percent) | crowd, render, events (the machine was shared with eight engines) |

**With the machine at about half a core's load a slow frame, by the 25 ms line, is the renderer holding the frame.** Of the 238, 97
percent had less than one refresh of work in them (9.9 ms of script and draw preparation) and a `render` of 17.6
to 18.6 ms in nine of ten (median 18.2: an ordinary tick frame's 2.0 plus one 60 Hz refresh), alone between
ordinary frames (all 238). That is a swap that waited one more refresh, or a stall in the driver or the
compositor, and no bucket here can name it: the record has no GPU time and no trace of the compositor was taken.
Nothing in the game's script is slow in them.

**With the machine at 0.65 to 1.5 (this workspace's busy state) the crowd is the largest script cost in a slow frame**,
because a tick frame's work is then at the line. A tick frame on a day with 234 agents (days 1 and 3) is 18.2 and 19.6 ms at the median,
the crowd's tick 7.7 and 9.3 ms of it (43 and 47 percent), and 3.2 and 11.7 percent of those tick frames are over
25 ms; on days 8, 12 and 14 (50 and 86 agents) a tick frame is 13.7 to 14.8 ms, the crowd's 2.3 to 4.2, and 0.6 to
2.0 percent are over. Taking one bucket a fifth cheaper in every frame (plain arithmetic on the records,
`counterfactual()`): crowd removes 53 percent of this stratum's frames over 25 ms (68 percent on day 1, 76 on day 3, 2 to
7 on the others), cues 25, events 22, render 38 (a bucket the game cannot take a fifth off), process_rest 10,
physics_rest 8, draw 5, scenery 3, unit_draw 1, resistance 0.

**What the 53 percent counts** (`lines.py`, `analysis-two-lines.md`). It counts frames just over the 25 ms line: the
frames the cut removes sit a median 0.88 ms over it, a tenth off the crowd removes 32 percent and a twentieth 17, and
**none of the 54 frames over 33.3 ms (two refreshes at 60 Hz) is removed**, so the hitches a player sees as hitches are
untouched; a frame of 17 to 33 ms shows as two refreshes whatever its length, so fewer frames over 25 ms is not
fewer dropped frames. **Both lines, then.** Over the 25 ms line the crowd's fifth removes 74 percent on days 1 and 3
together at 0.65 to 1.5 and 5 percent on days 8, 12 and 14, and nothing on days 1 and 3 under 0.65 (215 slow frames,
the renderer's held refresh). Over the 16.7 ms refresh line, at 0.65 to 1.5 36.1 percent of the frames of days 1 and 3
are over and the fifth removes 26 percent of them (days 8, 12 and 14: 9.5 percent over, 24 removed); **at under 0.65
days 1 and 3 have 5.0 percent over it and the fifth removes 50 percent** (days 8, 12 and 14: 0.4 percent, 3 removed).
So "no script bucket moves at low load" is a statement about the 25 ms line only: by the 16.7 ms line the crowd is the
largest script cost on days 1 and 3 at every load, which supports the step the next section names more broadly than
the 25 ms line alone does, on different evidence.

Where a whole frame goes at that load, mean ms a frame (days 1 and 3, then days 8, 12 and 14): crowd 3.4 and 4.2
(24 and 28 percent), then 0.8 to 1.6 (7 to 13); cues 2.1 and 2.3, then 1.1 to 1.3; events 1.2 and 1.3, then 1.3;
render 5.5 and 5.2, then 5.3 to 5.7 (mostly the swap's wait in the frames with no tick); process_rest about 1.0;
draw 0.2 to 0.5; scenery 0.1 to 0.4; unit_draw and resistance 0.04 or less.

## The steady cost, by call: the crowd's tick on the full-crowd days

`means-windowed-summary.md` and `means-headless-summary.md` (day 3, seed 4242, 234 agents, 1200 ticks, load 0.48
windowed and 0.65 headless): the crowd's tick is 6.5 ms windowed (7.7 headless), **86 percent of it the agents' own
steps** (5.6 ms: 198 walkers at 19.8 us and 34 cars at 40.5 us), and the rest the traffic's queues (0.5 ms), the
map's gather (0.16), her contact (0.13) and the pockets (0.06). Inside a walker's 19.8 us (one agent in sixteen is
timed): `_look_ahead()` 5.3, `end_the_frame()` 4.5, commit and `after_the_step()` 2.8, `give_way_on_the_step()`
2.1, the left-the-field and recycle checks 1.9, `_propose_the_step()` 1.4, `_keep_out_of_a_body()` 1.1,
`begin_frame()` 0.7, `divert()` 0.5, the stretch test 0.4. Inside a car's 40 us: `begin_frame()` 11.1,
`end_the_frame()` 8.7, `divert()` 7.3, `look_ahead()` 6.6, `give_way_on_the_step()` 2.9, the recycle checks 2.8.
**The profile is flat**: no call is more than 27 percent of a walker's step, so a cut is several of these and not
one, and removing the two largest walker calls outright would save about 2 ms of the 6.5. Day 8 (50 agents, 26 us a
walker) reads alike. The events' tick is 1.3 ms and as flat (the encounters' step 0.49, what is ahead 0.40, the
warnings 0.10). The crowd's tick has been cut before (`docs/evidence/m159-crowd-tick-2026-10-11/`
and `m159-cheaper-tick-2026-10-04/`; `tools/decisions.sh M159`), measured on a bare crowd with no agent step in the
tick; its numbers are not comparable with these.

## Spans attributed to a call, each at the same tick on every run

Laps in `headless-spike-laps` and `headless-siting-laps` (a lap prints at 2 ms and over; `spikes-summary.md` and
`spikes-siting-summary.md` list every one of 20 ms and over).

| span | the call | size | where it comes back |
|---|---|---|---|
| a poster crew sited on her way, first time | `WalkSiting.lay_ahead()` for the `poster_crew` row, inside `EventDirector.site_what_is_on_her_way()`, run by `EventsAhead.site_what_is_on_her_way()` from `EventManager.step_what_is_ahead()` | 29 to 48 ms headless, 5 of 5 runs, the day's other calls averaging 6 to 230 us; the events bucket of the windowed records is 35 to 77 ms and the frame 41 to 88 | day 8 seed 4242 tick 736 (frames of 88, 84 and 68 ms in three runs), day 8 seed 67 tick 773 (81, 64, 55), day 8 seed 1234 tick 706 (54, 41), day 12 seed 4242 tick 1169 (86, 79, 62), day 14 seed 4242 tick 967 (66, 53, 44): once a day on day 8 on all three seeds and on days 12 and 14 on seed 4242, the largest frames of play on a machine at half a core's load |
| one street unit drawn as she comes near | `UnitDraw._draw_alone()` (`EventsAhead.draw_what_comes_near()`) | 22 to 28 ms headless; 21 to 41 ms in the unit_draw bucket | day 1 seed 4242 tick 468 (60, 53, 45 ms), day 12 seed 67 tick 842 (52, 32, 36) |
| the touch of the mark places its task | `ResistanceDirector._on_contact_completed()`, whose `_begin_step()` runs `_place_contact()` and then `_rig_her_route_for()` (day 8 headless: 13.8 ms, 12.9 of it in `_place_contact()`) | 11 to 51 ms in the resistance bucket | day 8 seed 4242 tick 158 (55, 52, 32 ms), day 12 seed 4242 tick 614 (57, 57), day 12 seed 67 tick 858 (73, 44, 48): after #1886 it is still this size |
| the first frame of the day (not a span of a call) | 8 physics ticks owed in one frame, from a long frame before it | 45 to 188 ms, median 90, in all 40 runs, the crowd's 8 ticks 14 to 133 ms of it | tick 8 of every run; whether a person's start, with the brief, has it is not shown: the rig starts with none |
| the day's load (not frames of play) | `CrowdPockets.refresh()` at the crowd's first tick, 24 to 88 unit draws and `ResistanceDirector._start_the_day()` (`_place_contact()` 31 to 187 ms of it) | 58 to 89 ms; 0.19 to 0.92 s; 16 to 248 ms | the day's start, before the record keeps a frame: it lengthens the "day N started in 1.5 to 2.6 s" line and is no frame of play |

A frame of 50 ms or more comes back at the same tick in both repeats of its seed and day for 32 of 50 such frames
(`analysis-all-runs.md`; the others are in one repeat). The slow frames of 25 to 33 ms (96 percent of them) come
back in the same second of game time in two repeats about one and two thirds as often as chance gives (86 slow
seconds shared against 52): they are the tail of an ordinary frame, not a span.

## The next optimization the numbers point at

**By what the slow frames hold:** at 0.65 to 1.5 on this workspace (the player's laptop's load is not measured, and
part of the crowd's lead is contention) the crowd's tick on the 234-agent days, the largest script cost and the only
one whose fifth moves more than half of the frames over 25 ms (53 percent, frames a median 0.9 ms over the line; 68
and 76 percent on days 1 and 3), and by the 16.7 ms refresh line the crowd is the largest script cost on days 1 and
3 at every load. At half a core's load and the 25 ms line none of the script's buckets: the renderer holds the frame,
which needs a GPU or compositor trace on the laptop that the record cannot give. **By the frames of play that stand out**
the three one-tick spans, the poster crew's siting first. This is the filer's reading and open to overturn: the
note names "laggy on the laptop" and no bucket, and both the contended and the half-loaded readings are this
laptop's.

The entry's item is rewritten to the crowd's step; the three spans are not a new entry: merry-walrus's items hold
them (`name-the-events-spikes.md` the poster crew's siting, now named `WalkSiting.lay_ahead()`;
`place-the-task-in-pieces.md` the mark's touch, with these sizes). The street unit's draw
(`UnitDraw._draw_alone()`, the second row above) is measured here and is not filed: the open pull request that
spreads one unit's draw over ticks (merry-walrus, #1891) covers it, and its day 1 seed 4242 frame is this
table's tick 468. What a build owes is an identical-behavior check: the crowd probe
`tests/probes/m159_crowd_tick_cost.gd` chains a SHA-256 over every agent's position and speed each tick, so a
cheaper step is shown to move nobody by the chain being equal on both revisions; the placement probes
(`tests/probes/director_placement_fingerprint.gd`) do the same for what the siting places.

## Not done, and what the record cannot see

- **No GPU time and no compositor trace**: render is 41 percent of the all-runs excess and 92 percent of the
  half-loaded runs'; its size (one refresh) is all that is known of it. The next measurement for it is a Metal frame
  capture or the OS's own frame-pacing view on the laptop.
- **A quiet machine (under 0.25) was not reached** in these hours; the nearest is 0.43 (batch 2).
- **`--invincible` and the rig are not a player's day**: the day's clock stands still, she walks the nearest route,
  and the rig's own frames are removed; a player's day has more standing, more chasing and a brief before the start.
- **The instrumented checkout is not the game**: its laps cost something per call (not measured apart), so the means
  are read as proportions. Headless laps name a call, not a frame cost: the same days headless are slower (crowd 7.7
  against 6.5 ms) and have no renderer.
- **The siting's lap stops one level down**: `lay_ahead()` is the call; what inside it takes the 30 to 48 ms is for
  the build's own lap.

## Rerun

```sh
git fetch origin main
tools/agent-setup.sh --detach d2351433d18b320f4bea75eae76ee317d9aa7b42 slow-frames-rerun
GODOT=<godot> .claude/worktrees/slow-frames-rerun/tools/check.sh        # imports the checkout
uv run python <this folder>/measure.py --root .claude/worktrees/slow-frames-rerun --output <new scratch dir> \
    --mode windowed --plan 1:4242 3:4242 8:4242 12:4242 14:4242 1:67 3:67 8:67 12:67 14:67 --repeats 1 --godot <godot>
python3 <this folder>/analyze.py <result dirs> [--min-load L] [--max-load L]
# laps: in a second disposable checkout, never committed
python3 <this folder>/instrument.py <instrumented checkout>
uv run python <this folder>/measure.py --root <instrumented checkout> --output <new dir> --mode headless \
    --plan 8:4242 --repeats 1 --godot <godot>
python3 <this folder>/summarize_spikes.py <that dir> [--means]
```

The analyses here are `analyze.py` over the three `batch*` folders, with no filter (`analysis-all-runs.md`), with
`--max-load 0.65` and with `--min-load 0.65 --max-load 1.5`; `analysis-two-lines.md` is `python3 lines.py` over the
same three folders.

## Retained

All 40 accepted windowed records (the frame record's own file, gzipped) with their machine readings, logs and
`results.json` (the command, the load before and after, the other engines seen, the run log's route lines) and
`provenance.json`; the 15 headless lap logs and the 5 instrumented-means logs (gzipped); `measure.py`,
`analyze.py`, `lines.py`, `instrument.py`, `summarize_spikes.py`; the three analyses, `analysis-two-lines.md` and
the four summaries they print. **Why all 40 records are kept and no subset:** the load strata, the counterfactual
(which of the frames each cut takes under a line), the same-tick-on-every-run claim and the two lines all read
per-frame rows, so a subset plus the tables would not let the line or the strata be changed; the 71 KB of machine
readings and 31 KB of per-run logs are provenance (the load beside every run, the engines seen).
Checkout paths and the home directory are replaced by `<checkout>`, `<instrumented-checkout>`, `<godot>`,
`<user-data>` and `~` in the copies. The warmup's record and the instrumented runs' own records are not kept (an
instrumented run's record is not a game frame's). Footprint: 251 files, about 7.97 MB (7,970,176 bytes), of which the 40 windowed records are 7.1 MB.
