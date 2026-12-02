# What is left of the lag after the lag work: desktop frame records of whole days, ranked and attributed

Evidence for the queue entry merry-walrus (the game is laggy again; speckled-elk #1811: the lag is on the laptop, in the
normal game run natively). It repeats polite-plover's measurement (`../polite-plover-slow-frames-2026-12-01/`, its
record `tools/decisions.sh polite-plover`) on a `main` that has the work done since: a unit's draw worked out ahead in
steps (#1891, #1898, #1904), the crowd's step (#1897), #1900 to #1903, #1906, the touch's hitches (#1907, #1909), the
catch tick and the crew's first siting at the walk's start (#1908) and the camera's per-tick place (#1905).

**Claim.** On this Mac, windowed, a whole route-rig day has 0.56 percent of its frames over 16.7 ms and 0.29 percent over
25 ms (polite-plover: 12.8 and 1.09 percent), and **98.7 percent of the frames over 25 ms and 97.2 percent of those over
16.7 ms are the renderer holding the frame** (the frame's work, its length less `render` and `wait`, is under one
refresh). The crowd is no longer the largest script cost in a slow frame. What the script still holds is 48 frames
over 16.7 ms whose work is over one refresh (0.015 percent), 12 of them over 25 ms, and 68 frames over 16.7 ms with 4 ms or more of
script excess, in 41 families that come back at the same tick in the other run of their day and seed (27 of the 41 are in both
runs, the rest in one run). They are named below by bucket and, where the headless laps reach them, by call: the mark's touch
(all 24 touches have 6.9 to 10.4 ms of `physics_tail`; `resistance` is 33 to 38 ms of day 10's neighbor start), the cyclist's
siting asked once a second (4 to 19 ms a frame, 28 ms at most), the poster crew's first siting (10 to 18 ms) and the park
cordon's ticks (6 to 12 ms).

**Limits.** One machine: a fanless MacBook Air (`Mac14,2`, Apple M2, 8 cores, 16 GiB, Godot 4.7.2-stable, OpenGL
compatibility renderer over Metal, a 1280x720 window, display 60 Hz), the same as polite-plover's. **The machine was
never quiet by `tools/machine-quiet.py`'s line (0.25 load per core)**: the load before a run was 0.26 to 0.69 (median
0.40), and 25 of the 42 runs had another agent's headless Godot beside them (named in each run's `other_engines_seen`);
17 had none. The renderer-held frames sit in those runs (below), so the 0.29 percent is this workspace's with other
engines running, not the player's laptop's, whose own load is not measured. The route is the dev route rig's walk
(`--route mark,task,calm,home`, `--invincible`), not a person's play, so a day has no catch (the catch tick is not
measured) and the day clock stands still. GPU time is not measured: `render` is the renderer's CPU side plus the buffer
swap's wait. The headless laps are of a throwaway-instrumented checkout (its timing laps cost something per call, not
measured apart), run beside the windowed ones and not in them: a lap names a call, and its tick says which windowed
frame it is; a windowed frame no lap reaches is listed as unattributed. Days 10 and 11 were not in polite-plover's runs,
and its seed 1234 runs had the machine's load 0.43 to 0.64 and a test run of eight engines beside two of them.

**Source revision.** `origin/main` 0643b9d167f0014def51df5df683273441274ccb (#1909), tracked changes none for the
windowed runs. The headless laps are of the same commit with `lap-patches/` applied (never committed).

## What was run

`measure.py` (polite-plover's, unchanged) launches one engine at a time, windowed, with no `--always-on-top` and no
raised window, and waits for another windowed Godot to end (`ps` showed none before the first run and none beside any run:
every run's `other_windowed_seen` is false). `--seed S --day D --route mark,task,calm,home --invincible --no-title
--no-focus-pause --no-save --frame-record --player-view`, the project's own VSync setting (frames ran at 55 to 120 a
second), the release build's HUD, telemetry on. `tools/machine-quiet.py --record` reads the machine before and after each
run and the reading sits beside it.

| folder | runs | what it is |
|---|---:|---|
| `windowed/` | 42 (and a discarded warmup, its record not kept) | days 1, 3, 8, 10, 11, 12 and 14 on seeds 4242, 67 and 1234, two rounds rotated; none rejected (an exit of 0, no script error, a drawn frame in at least 99.5 percent of rows) |
| `headless-laps-1/` | 21 | the same days and seeds once, headless, on the instrumented checkout: laps at the events' tick (its pieces, each plan's siting, each instance's step), the touch (`_complete_the_contact()`, `_begin_step()`, `_rig_her_route_for()`) and the park cordon's tick; a lap prints at 1 to 4 ms and over |
| `headless-laps-2/` | 10 | days 10, 11, 12, 14 and 8 again, with laps inside `EventDirector.due()` and `EventsAhead.site_what_is_on_her_way()` |
| `headless-laps-3/` | 2 | days 14 and 10 on seeds 4242 and 67 with laps on `_next_on_the_route()` and `_hand_out()` (both under 1 ms; they stay in the patch) |

The game is deterministic in the record's tick: a lap's tick less 10 is the record's tick, and the two windowed runs of a
day and seed put the same frame at the same tick (below). **The first lap run's logs hide some laps inside another lap's
detail text** (two `print`s on one line), so `rank.py --laps` reads every `[SPIKE]` on a line.

## Against polite-plover

The same scripts (`analyze.py`, `lines.py`; `rank.py` is new and is run on both). Days 1, 3, 8, 12 and 14 only for the
first two rows, since polite-plover had no day 10 or 11.

| | polite-plover (204902 frames, 40 runs) | now (212817 frames, the 30 runs of days 1, 3, 8, 12 and 14) |
|---|---:|---:|
| over 25 ms | 2240 (1.09 %) | 873 (0.41 %) |
| over 16.7 ms | 26234 (12.8 %) | 1572 (0.74 %) |
| of those over 25 ms, the renderer holding the frame | 667 of 2240 (30 %) | 871 of 873 |
| of those over 16.7 ms, the renderer holding the frame | 16366 of 26234 (62 %) | 1547 of 1572 |
| the largest excess of the frames over 25 ms | crowd 1278, render 721, scenery 72, events 61, unit_draw 53 | render 871, physics_tail 2 |
| the largest excess of the frames over 16.7 ms | crowd 12631, render 5892, scenery 3569, events 2519 | render 1508, events 20, unit_draw 19, physics_tail 13 |

The loads are not alike (polite-plover: 28 of 40 runs at 0.65 to 1.5), so the row that compares like with like is **the
frames at a load under 0.65** (`analysis-two-lines.md` against `lines-polite-plover.md`): over 25 ms 0.5 percent
(238 of 52569) now 0.27 (489 of 183418); over 16.7 ms 2.6 percent (1378) now 0.6 (1110), and on days 1 and 3 (234 agents)
5.0 percent now 1.4, on days 8, 12 and 14 0.4 percent now 0.1. A fifth off the crowd's tick removes 21 percent of the days-1
and 3 frames over 16.7 ms (polite-plover 50 percent) and 1 percent of those over 25 ms; none of the frames over 33.3 ms
(none now; polite-plover 6 at that load) is touched. **Where the renderer holds the frame, the runs differ by who else was
on the machine**: the 17 runs with no other engine seen have 35 frames over 25 ms in 129480 (0.027 percent), the 25 runs
with one have 952 in 186612 (0.51 percent), and four runs (day 12 seed 67 round 2, day 1 and day 3 and day 12 of seed 1234
round 2, loads 0.53 to 0.69) hold 757 of the 909 (`analysis-windowed.md`, per run). The crowd's tick frame is 4.0 to 4.3
ms on the 234-agent days (the median of a tick frame's `crowd`; polite-plover 5.2 at under 0.65) and 1.2 to 2.4 on days 8 to 14.

## What is left in the script, ranked by the frames over 16.7 ms

`rank-windowed.md` (`rank.py`): the frames over 16.7 ms that hold 4 ms or more of script excess in one bucket, whether the
other run of the day and seed has one at the same tick, and the calls the headless laps name at that tick: 41 families,
68 frames, 27 families in both runs of their day and seed.

| call | where | size (headless lap; the windowed frame) | families | frames over 16.7 ms | over 25 ms |
|---|---|---|---:|---:|---:|
| the mark's touch, `resistance` bucket: `ResistanceDirector._begin_step()` of the task | day 10 (the neighbor's start) seeds 4242, 1234, 67; day 11 seed 1234 | 33 to 38, 33 to 37 and 15 to 23 ms on day 10 (frames 49 to 55 and 29 to 32 ms: the four largest of the 42 runs); 8 ms on day 11 | 4 | 8 | 7 |
| the same touch's `physics_tail` (the deferred calls and the physics server's step after the last physics callback) | **every mark touch, 24 of 24**: days 8, 10, 11 and 12, seeds 4242, 67, 1234, two runs each; 8 families are over the line | 6.9 to 10.4 ms in the touch's tick, in no headless record; the touch's whole frame 15.6 to 29 ms where `resistance` is small (day 8 `_begin_step()` 2 to 3 ms, day 11 5 to 9, day 12 4) | 8 | 14 | 2 |
| the cyclist's siting, `EventDirector._sited()` of the sent `cyclist` row, asked once a second (`SENT_RETRY`) | day 10 (seeds 4242, 67), day 11 (67), day 12 (4242, late), day 14 (4242) | 4 to 19 ms an ask (19 on seed 67 ticks 888 and 968); frames 17 to 28 ms | 11 | 17 | 3 |
| the poster crew's first siting, `WalkSiting.lay_ahead()` | day 8 (seeds 4242, 1234), 10 (4242, 67), 12 (4242, 1234), 14 (4242) | 10 to 18 ms; frames 18.5 to 25 ms | 7 | 14 | 0 |
| the park cordon's ticks, `ResistanceHappenings.tick()` | day 12: seed 4242 tick 614 (the tick after the swing's touch, 12.4 and 11.9 ms; frames 20.1 and 18.5), 410 (windowed only); seed 67 ticks 2286 and 2412 (9.4 and 9.8 ms); seed 1234 tick 1204 (6.1 ms) | 6 to 12.4 ms | 5 | 6 | 0 |
| no lap names it | day 3 seed 67 tick 1741 (events, 18.5 and 19.5 ms), day 11 seed 4242 tick 1082 (events, 18.9 and 17.4), day 8 seed 67 tick 773 (events, 21.2 and 20.2; the headless walk of that seed sites its crew at tick 990, so the lap is not at 773), day 3 seed 1234 tick 319 (`physics_tail`, one run), day 12 seed 1234 ticks 1917 and 2014 (`scenery`, 4 to 5 ms, one run) | | 6 | 9 | 0 |

A `unit_draw` frame is not a family any more: the largest in the 42 runs, after the day's first second, is 4.6 ms (day 8
seed 4242, tick 259) and the day-1 draw of 21 to 22 ms is not there; in the first second a day 12 frame has 8.1 ms (seed 1234).
The headless laps of `draw_what_comes_near()` are 2.0 to 2.5 ms at a few ticks of days 10 to 14 and 6.2 ms once.

## The first frame of a day

The first second (30 ticks) is ranked on its own in `analysis-windowed.md`: 72 frames over 25 ms, 36 of them the crowd's, 56
to 85 ms at tick 8 on every run of days 1 and 3 (the eight physics ticks a long frame before it owed, run in one frame; the
readout's first frame is the long one) and 51 to 80 ms at tick 8 on days 10 and 12 of seed 1234. It is the rig's day start, not
a span of play, and it is as polite-plover left it.

## Not done, and what the record cannot see

- **No GPU time and no compositor trace**: 94.6 percent of the frames over 16.7 ms are the renderer's. The next measurement for
  them is a Metal frame capture or the OS's frame-pacing view on the laptop, and a run on a quiet machine (under 0.25 per core,
  not reached here).
- **`physics_tail` at the touch is not attributed to a call.** It is absent from every headless record, so it is not the physics
  server's pairing alone; what is left is what a windowed run adds to a deferred call. The next lap is windowed: a count of the
  nodes the touch adds and frees, and the time of each deferred call in the tick of the touch.
- **The pieces inside `lay_ahead()`, `_begin_step()` and the cyclist's `_sited()` are not lapped again**; the items hold
  the pieces last measured.
- **`--invincible` and the rig are not a player's day**, as in polite-plover.

## Rerun

```sh
git fetch origin main
tools/agent-setup.sh --detach 0643b9d167f0014def51df5df683273441274ccb merry-walrus-rerun
GODOT=<godot> .claude/worktrees/merry-walrus-rerun/tools/check.sh
uv run python <this folder>/measure.py --root .claude/worktrees/merry-walrus-rerun --output <new scratch dir> --mode windowed \
    --plan 1:4242 3:4242 8:4242 10:4242 11:4242 12:4242 14:4242 1:67 3:67 8:67 10:67 11:67 12:67 14:67 \
           1:1234 3:1234 8:1234 10:1234 11:1234 12:1234 14:1234 --repeats 2 --warmup --godot <godot>
python3 <this folder>/analyze.py <new dir> --mode windowed       # analysis-windowed.md
python3 <this folder>/lines.py <new dir>                          # analysis-two-lines.md
# the laps, in a second disposable checkout, never committed
for p in lap-patches/patch_laps*.py; do python3 $p <instrumented checkout>; done
uv run python <this folder>/measure.py --root <instrumented checkout> --output <laps dir> --mode headless --plan 10:67 14:4242 --repeats 1 --godot <godot>
python3 <this folder>/rank.py <new dir> --laps <laps dir> ...     # rank-windowed.md
```

`rank-polite-plover.md` and `lines-polite-plover.md` are `rank.py` and `lines.py` over polite-plover's three `batch*` folders.

## Retained

The 42 accepted windowed frame records (gzipped, the record's own file) with their machine readings, logs and `results.json`
and `provenance.json`; the 33 headless lap logs (gzipped) with their results (the headless runs' own frame records are not kept,
an instrumented run's record is not a game frame's) and the three `lap-patches/` scripts that make the instrumented checkout;
`measure.py`, `analyze.py`, `lines.py` (polite-plover's, unchanged) and `rank.py`; the five analyses. All 42 records are kept
for the reason polite-plover's were: the lines, the load strata and the same-tick claim read per-frame rows. Checkout paths and
the home directory are replaced by `<checkout>`, `<instrumented-checkout>`, `<godot>`, `<user-data>`, `<scratch>` and `~` in
the copies. The warmup's record is not kept.

Footprint: 291 files, about 10.6 MB (10,606,027 bytes), of which the 42 windowed records are about 9 MB.
