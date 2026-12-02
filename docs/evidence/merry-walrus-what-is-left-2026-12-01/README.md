# What is left of the lag after the lag work: desktop frame records of whole days, ranked and attributed

Evidence for the queue entry merry-walrus (the game is laggy again; speckled-elk #1811: the lag is on the laptop, in the
normal game run natively). It repeats polite-plover's measurement (`../polite-plover-slow-frames-2026-12-01/`, its
record `tools/decisions.sh polite-plover`) on a `main` that has the work done since: a unit's draw worked out ahead in
steps (#1891, #1898, #1904), the crowd's step (#1897), #1900 to #1903, #1906, the touch's hitches (#1907, #1909), the
catch tick and the crew's first siting at the walk's start (#1908) and the camera's per-tick place (#1905).

**Claim.** On this Mac, windowed, the named calls got smaller, and what is left over the lines is mostly a buffer swap
that waited a refresh, not script work.
- **The calls that polite-plover named are smaller**: the poster crew's first siting 29 to 48 ms headless then, 10 to 18 now
  (a windowed frame of 41 to 88 ms then, 18.5 to 25 now); the unit draw's 22 to 28 ms frame is gone (the largest `unit_draw`
  after the day's first second is 4.6 ms); the median crowd bucket of a tick frame is 4.0 to 4.3 ms on days 1 and 3 (polite-plover's
  figure for day 3 at a load under 0.65 is 5.2).
- **Frames bound by script work are rare**: 48 frames over 16.7 ms whose work is over a refresh in 312701 (0.015 percent), 12 of
  them over 25 ms.
- **The frames over the lines are mostly a swap wait.** Of the 1743 frames over 16.7 ms (0.56 percent of the seven days' frames)
  1278 (73 percent) have work under a refresh and a `render - render_cpu` of a refresh or more, and so do 890 of the 909 over
  25 ms (0.29 percent; 98 percent); 417 of the 1743 have work under a refresh and a swap under one (short work: a long frame of ordinary parts). `render_cpu_usec` is the engine's measured CPU time for the render: in those frames over 25 ms
  its median is 1.1 ms (an ordinary frame's is about 1.0), and the rest of `render` is 17.0 to 17.6 ms at the 10th to 90th
  percentile, one 60 Hz refresh. So the buffer swap or present waited one refresh; screen pacing, the compositor and GPU back-pressure
  cannot be told apart in these records. This is not shown to be the game's.
- **It does not show that the share of frames over the lines fell at a matched load** (below): on seed 1234 at a load under 0.65,
  over the same five days, 1.17 percent of the frames were over 16.7 ms then and 1.42 now, and 0.31 over 25 ms then and 0.78 now.
- **Every frame the script still holds is named** below by its bucket and, where the headless laps reach it, its call: the mark's
  touch (all 24 touches carry 6.9 to 10.4 ms of `physics_tail`; `resistance` is 33 to 38 ms of day 10's neighbor start), the
  cyclist's siting refused and asked again once a second (4 to 19 ms an ask, a frame of 28 ms at most), the poster crew's first siting
  and the park cordon's ticks (6 to 12 ms).

**Limits.** One machine: a fanless MacBook Air (`Mac14,2`, Apple M2, 8 cores, 16 GiB, Godot 4.7.2-stable, OpenGL
compatibility renderer over Metal, a 1280x720 window, display 60 Hz), the same as polite-plover's. **The machine was
never quiet by `tools/machine-quiet.py`'s line (0.25 load per core)**: the load before a run was 0.26 to 0.69 (median
0.40), and runs 18 to 42 had another agent's headless Godot beside them (named in each run's `other_engines_seen`), runs 1 to 17
none. **That is confounded with run order**: every run with an engine came after every run without one (19:53 to 20:22 against
19:33 to 19:53), continuously, on a fanless laptop, so another engine cannot be told apart from run order, heat or round 1 against
round 2. The loads are this workspace's, not the player's laptop's, whose own load is not measured. The route is the dev route rig's
walk (`--route mark,task,calm,home`, `--invincible`), not a person's play, so a day has no catch (the catch tick is not measured)
and the day clock stands still. `render` is the renderer's CPU side plus the buffer swap's wait, and the record splits the two
(`render_cpu_usec`); no GPU time is measured. The headless laps are of a throwaway-instrumented checkout (its timing laps cost something
per call, not measured apart), run beside the windowed ones and not in them: a lap names a call, and its tick says which windowed frame
it is; a windowed frame no lap reaches is listed as unattributed. Days 10 and 11 were not in polite-plover's runs. The 16.7 ms line is
16 700 us in `rank.py` and 16 667 us in `lines.py`, so a count at "16.7 ms" differs by a few frames between their files.

**Source revision.** `origin/main` 0643b9d167f0014def51df5df683273441274ccb (#1909), tracked changes none for the
windowed runs. The headless laps are of the same commit with `lap-patches/` applied to a disposable checkout (the patches are
committed here as evidence; the instrumented source is never committed).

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

The same scripts (`analyze.py`, `lines.py`; `rank.py` is new and is run on both). **Only like for like is compared**: the same five
days (1, 3, 8, 12 and 14; polite-plover had no day 10 or 11), the same seed and a similar load. Polite-plover's loads were higher
(28 of its 40 runs at 0.65 to 1.5, with four to eight engines beside them) and its runs at a load under 0.65 are 45202 of 52569
frames on seed 1234, so a pooled figure at a load under 0.65 is a seed mix, not a result. `rank-windowed-five-days.md` and
`rank-polite-plover-five-days.md` hold the whole of it by seed and load.

| seed 1234, load under 0.65, days 1, 3, 8, 12, 14 | polite-plover (7 runs, 45202 frames) | now (8 runs, 50349 frames) |
|---|---:|---:|
| over 16.7 ms | 530 (1.17 %) | 716 (1.42 %) |
| of those, with work over a refresh | 9 | 5 |
| of those, a swap wait (work under a refresh, `render - render_cpu` a refresh or more) | 414 | 495 |
| over 25 ms | 139 (0.31 %) | 391 (0.78 %) |
| of those, with work over a refresh | 5 | 0 |
| of those, a swap wait | 134 | 387 |

Seeds 4242 and 67 have one run each at a load under 0.65 in polite-plover (3366 and 4001 frames, 11.2 and 9.6 percent over 16.7 ms,
both the first runs of its batches), and ten and nine runs now (0.28 and 0.14 percent); one run is not a comparison. The pooled
figures of the two sets (polite-plover 12.8 percent over 16.7 ms and 1.09 over 25 ms; now 0.74 and 0.41 on the five days) are in the
two five-day files and are not a result, since the loads and the seed mix differ. What polite-plover's frames over the lines held was
mostly script work (9868 of its 26234 over 16.7 ms had work over a refresh, and the crowd was the largest excess of 12631); now
48 of 1743 do. At matched seed and load the swap waits did not get rarer.

## Where the swap waits are, and what would tell whether they are the game's

`rank-windowed.md` ("By whether another engine was seen") on the base of the 909 (the day's first second and the rig's frames
and the three after one left out):

| runs | run order | frames | over 16.7 ms | over 25 ms |
|---|---|---:|---:|---:|
| no other engine seen | 1 to 17 | 128073 | 132 (0.10 %), 21 with work over a refresh | 12 (0.009 %), 4 |
| another engine seen | 18 to 42 | 184628 | 1611 (0.87 %), 27 | 897 (0.49 %), 8 |

Four runs (day 12 seed 67 round 2, days 1, 3 and 12 of seed 1234 round 2, load 0.53 to 0.68 before the run) hold 741 of the 909. Because the runs
without an engine are exactly the first 17, the table cannot say whether the engine, the heat of a fanless laptop or the round did it.
**The next measurement for the swap waits is a controlled A/B before any Metal frame capture**: runs with and without a background
headless engine interleaved, after a cool-down, reading `render - render_cpu`. If the waits vanish on a quiet, cool machine they are not
the game's to cut; if they stay, the frame-pacing view of the OS (or a Metal capture) is the next.


## What is left in the script, ranked by the frames over 16.7 ms

`rank-windowed.md` (`rank.py`): the frames over 16.7 ms that hold 4 ms or more of script excess in one bucket, whether the
other run of the day and seed has one at the same tick, and the calls the headless laps name at that tick: 41 families,
68 frames, 27 families in both runs of their day and seed.

| call | where | size (headless lap; the windowed frame) | families | frames over 16.7 ms | over 25 ms |
|---|---|---|---:|---:|---:|
| the mark's touch, `resistance` bucket: `ResistanceDirector._begin_step()` of the task | day 10 (the neighbor's start) seeds 4242, 1234, 67; day 11 seed 1234 | 33 to 38, 33 to 37 and 15 to 23 ms on day 10 (frames 49 to 55 and 29 to 32 ms: the four largest of the 42 runs); 8 ms on day 11 | 4 | 8 | 7 |
| the same touch's `physics_tail` (the deferred calls and the physics server's step after the last physics callback) | **every mark touch, 24 of 24**: days 8, 10, 11 and 12, seeds 4242, 67, 1234, two runs each; 8 families are over the line | 6.9 to 10.4 ms in the touch's tick, 0.2 to 2.0 ms at those ticks in the headless records (`headless-touch-rows.md`); the touch's whole frame 15.6 to 29 ms where `resistance` is small (day 8 `_begin_step()` 2 to 3 ms, day 11 5 to 9, day 12 4) | 8 | 14 | 2 |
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

- **The cause of a swap wait is not known**: one refresh of waiting in the buffer swap, with the render's CPU time ordinary, is screen
  pacing, the compositor or GPU back-pressure, and these records cannot tell them apart. The A/B above comes first.
- **`physics_tail` at the touch is not attributed to a call.** It is 0.2 to 2.0 ms at the touch ticks in the headless records
  (`headless-touch-rows.md`, from the first lap run's records, which are not kept) and 6.9 to 10.4 ms in the windowed ones, so it is not
  the physics server's pairing alone. The records' `draws_other` is 5 in every touch frame against a median of 2, and `physics_tail`
  includes the `_draw()` callbacks the physics step queued: the next lap is windowed, a count of the nodes the touch adds and frees and
  the time of each deferred call and each `_draw()` of the tick.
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
python3 <this folder>/rank.py <new dir> --laps <lap dirs>         # rank-windowed.md
python3 <this folder>/rank.py <new dir> --days 1,3,8,12,14 --no-frames   # rank-windowed-five-days.md
```

The laps run in a second disposable checkout at the same commit, never committed, with the patches applied in order
(`python3 lap-patches/patch_lapsN.py <instrumented checkout>`) and `measure.py --mode headless --repeats 1`:

| folder | patches applied | plan (`DAY:SEED`) |
|---|---|---|
| `headless-laps-1` | `patch_laps.py` | `1:4242 3:4242 8:4242 10:4242 11:4242 12:4242 14:4242 1:67 3:67 8:67 10:67 11:67 12:67 14:67 1:1234 3:1234 8:1234 10:1234 11:1234 12:1234 14:1234` |
| `headless-laps-2` | `patch_laps.py`, `patch_laps2.py` | `10:4242 10:67 10:1234 11:4242 11:67 12:4242 12:1234 14:4242 8:67 10:4242` |
| `headless-laps-3` | `patch_laps.py`, `patch_laps2.py`, `patch_laps3.py` | `14:4242 10:67` |

SHA-256 of the committed files: `patch_laps.py` 1286e8e0f61fce10a8ed7cdd4dbfafa96adc60cc193c9945856c013388d4ebc5, `patch_laps2.py`
fb438bbe833af8db9eaa4ee97fa87a940b3dd42ec34f750896f160548c620448, `patch_laps3.py`
5eae9ae50438e24e5231bf3f1b15135626e240af0af27bdd23c905004750cca2 (the copies are path-redacted, which is all they differ by from the files that ran);
`measure.py` 7e27f9901c7eaa14ca2e85221cf09c7195852a38a0b8f9c77a7e1b1343b4f741 and `analyze.py` a3a2227202861fd31be50baf8867954e8708b99dfe4dcff8bb96c70b6c7b4083
(polite-plover's, differing from it only in the redacted Godot path). The windowed runs' tracked changes are none; `provenance.json` of each
lap folder lists the instrumented files without hashes, and the instrumented checkout is not kept.

`rank-polite-plover.md` and `lines-polite-plover.md` are `rank.py --no-frames` and `lines.py` over polite-plover's three `batch*` folders;
`rank-windowed.md` holds the whole output (its per-frame list and the attribution too), the `--no-frames` files the summary tables only.

## Retained

The 42 accepted windowed frame records (gzipped, the record's own file) with their machine readings, logs and `results.json`
and `provenance.json`; the 33 headless lap logs (gzipped) with their results (the headless runs' own frame records are not kept,
an instrumented run's record is not a game frame's; `headless-touch-rows.md` keeps the rows at the touch ticks, made by `touch_rows.py`
from the first lap run's records) and the three `lap-patches/` scripts; `measure.py`, `analyze.py`, `lines.py`
(polite-plover's) and `rank.py`; the analyses. All 42 records are kept for the reason polite-plover's were: the lines, the load strata and the
same-tick claim read per-frame rows. Checkout paths and the home directory are replaced by `<checkout>`, `<instrumented-checkout>`,
`<godot>`, `<user-data>`, `<scratch>` and `~` in the copies. The warmup's record is not kept.

Footprint: about 300 files, about 10.7 MB, of which the 42 windowed records are about 9 MB.
