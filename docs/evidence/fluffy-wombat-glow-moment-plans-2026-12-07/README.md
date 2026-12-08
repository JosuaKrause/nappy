# fluffy-wombat: the glow line has no moment on a crossing walk (plans, probe numbers, captures)

Evidence of the build "a *not that way* thought has its own count" (record `docs/decisions/2026-12-07-fluffy-wombat.md`).
**It proves** the numbers below for the 450 game seeds named (1 to 150 and 1000 to 1299) walked bare by the probe
`tests/probes/dotted_hare_glow_cross.gd`, and the one in-game frame sequence of seed 63; **it does not prove** how
often a player meets any of it (a played day 2 has day 1's thoughts spent, this probe's has not; the probe walks with
physics off, no bodies, no crowd and fixed 0.1 s steps).

## Revisions

- Before: the probe commit `d30628acd` on main's code at `15a22b815` (the probe's two additions, nothing in `src/`).
- After: `9c8e56f59`, the one branch in `SeenThingWatcher.counted_as()` and its tests.
- The in-game captures ran at `9c8e56f59` with the branch's docs uncommitted (the run folder's version says `dirty`).

## What is kept, and why

- `plans/`: the joint plan the build follows (`plan.md`), both planners' own files (`design-fable.md`, `plan-opus.md`),
  their two critiques and the one discussion round. Kept because the plan states the picks and what was rejected.
- `probe-fable/`, `probe-opus/`: the planners' measurements the plan rests on, unchanged: the per-thing flips
  (`critique-opus-flips-per-thing.txt`, `probe-opus/flips-1-150.txt`), 29 seeds of the 450 have lesson (6)'s man shouting not placed (22 refused by the park rule, 7 by the free-line rule and the park rule); this file shows which rule refused his tiles on 28 of them (`slots-28-seeds-with-no-man-shouting-thought.txt`); the 29th is seed 84, where the park rule refuses all 16 of his tiles (`probe-fable/count-key-change-59-affected-seeds.txt`, lines 283 to 286), the scratch
  patches the measurements used (`*.patch.txt`), the count-key change measured as a scratch
  (`count-key-change-*.txt`), the in-game replays before the change (`s28-crossing.out`, `s63-line.out`,
  `s28-crossing-burst-1-sheet.png`, `s63-line-burst-2-sheet.png`: seed 63 on the route's line, the far man's
  "Let's not go that way" and then the lesson's man walked past, rim lit, with no cloud and no words) and
  `probe-opus/stills/`, `probe-opus/verbose-8-63.txt`, `probe-opus/runlog-excerpts.txt`. Left out: the 33-seed
  critique sweeps and the full verbose sweep, which the summaries above carry.
- `build/probe/{before,after}-day{1,2}.txt`: the probe's `SHOWS` (each walk's thoughts in turn), `SAID` (the glow
  line), `NOTTHATWAY`, `NTWSUMMARY`, `HELD`, `HELDNONE` and `TEXT` lines for both seed ranges, one file per day and
  side; the per-walk rim lines are left out. The numbers in the record are counted from these.
- `build/probe/merged-day1.txt`: day 1 on the branch merged with main after tall-otter (#2062) added `step_the_repeats()` to the probe's tick, both seed ranges: every walk's thoughts and every glow number equal the pre-merge "after" (900 of 900 walks' thought lists identical: 450 seeds, two walks each).
- `build/tests/`: the watchers' suite with the branch undone (three failures: the ids are equal) and the touched
  suites with it (436 checks, 0 failures).
- `build/in-game/`: seed 63 on the route's line with the branch, the dev rig's walk and `--player-view`, the burst that holds the change
  (`s63-line-pair-burst-sheet.png`, every third frame, with `s63-pair-burst.json` and `s63-pair-run-log-cues.txt`): the far man's cloud and "That's loud. Let's not go that way." are up from 0.01 to 0.50 s of the burst and fading at 0.76 s; nothing shows at 1.00 or 1.26 s; the lesson's man's cloud and "Loud in bursts. Let's pass between them.", his rim lit, show from 1.50 s. The gap is about half a second to three quarters (between 0.76 and 1.50 s on the sheet), and no frame holds two. The two earlier bursts (`s63-line-burst-{1,2}-sheet.png`, `s63-burst-*.json`, `s63-run-log-cues.txt`) each hold one thought and miss the change: the lesson's man's thought goes up between them. `s103-run-log-cues.txt` is seed 103's replay in the game, which did not reproduce the pair (below).

## Commands

```sh
GLOW_DAY=<1|2> GLOW_SEEDS=1:150    tools/test.sh probes/dotted_hare_glow_cross.gd   # about 12 minutes bare
GLOW_DAY=<1|2> GLOW_SEEDS=1000:1299 tools/test.sh probes/dotted_hare_glow_cross.gd  # about 24 minutes bare
tools/test.sh test_hint_watchers test_hint_watch test_seen_things
# in the game, seed 63 (the walk is the planners' s63 script, `probe-fable/commands.txt`):
tools/shot.sh s63-line.png 27 --seed 63 --day 1 --player-view --no-save --invincible --walk '<script>' \
  --press snapshot_burst 15.0   # the pair burst; the earlier two were 12.3 and 17.0
```

Day 2 is walked as `tests/probes/sunny_tapir_sight_two.gd` walks it: a fresh city state and a fresh ledger with day 1's
park settled. A played day 2 has day 1's thoughts spent and its park used, so the day-2 glow numbers are for a player
who has not yet heard anything.

## Limits

- **Seed 103 did not reproduce in the game.** The probe's route's-line walk of seed 103 has the two thoughts back to
  back at 16.6 s (probe), but the dev rig's walk of the same positions met a cafe-table "not that way" first
  (`s103-run-log-cues.txt`), a different row, so no pair. Seed 63, which the planners had replayed before the change,
  does show the pair, so the captured burst is seed 63's. The probe is bare and the game has its crowd and its
  timing; the two are not the same walk.
- A frame proves the one moment it shows. Each sheet is a selection of a 36-frame burst at a 12 fps target: the two earlier seed 63 sheets hold every fourth frame (nine frames), the pair sheet every third frame (twelve frames, 0.01 to 2.76 s); read
  the achieved timing from the `burst.json`.
