# feathery-sparrow: the walk rig's camera leads her as the windowed game's does

Evidence of the record `docs/decisions/2026-12-08-feathery-sparrow-brisk-stork.md`.

**It proves** that the walk rig's camera (`tests/tutorial_walk_rig.gd`'s `FollowCamera`) stands 28 px ahead of her at a steady walk where it stood 34, and what that moved: the gates of the entry (the gate probe) and the four probes that walk the rig, on one commit, before and after, with the rig the only difference between each pair of runs. **It does not prove** the windowed game's own timings (the change does not touch the game), the plan's gates at the wall place and at the 1.0, 1.25 and 2.0 s readers, the rig through a turn or a start (the lag is fitted on steady stretches only), or anything on today's `main`, whose `tests/probes/walk_thoughts_by_seed.gd` reads what the rows' thoughts say after olive-yak.

## Source revisions

The `before` rig is `tests/tutorial_walk_rig.gd` as it stands on `main` at `65ee55f3dbc8190ad6266dc9c2dfe8520d00eeb7` (the same file at `55ee5f8c61e8f9eda05466ea36b2cb65e7796010`); the `after` rig is that file at `d76e8dd04ee8d952c1d84b84458731dd6dc05831`, a commit of pull request 2097, reached by `git fetch origin refs/pull/2097/head` and checked out by its full id.

- **The gates** ran in a detached checkout of `55ee5f8c61e8f9eda05466ea36b2cb65e7796010`, the last commit with the gate probe `tests/probes/dotted_hare_glow_cross.gd` before it was retired with the glow line (it is back on `main` as `tests/probes/walk_thoughts_by_seed.gd`, reading thoughts that olive-yak changed, so these runs are not a baseline for it). The checkout's rig was swapped between the two states for each pair of runs; nothing else differs.
- **The probes** ran on `65ee55f3dbc8190ad6266dc9c2dfe8520d00eeb7` with the `after` rig put in place for the second run.

## How it was made

Godot 4.7.2, headless, one process at a time on one machine, each run `tools/test.sh probes/<probe>.gd` with its environment, a pair run before and then after on the same checkout:

- `instant`: `GLOW_DAY=1 GLOW_MODES=LINE,CROSSING,HIS`; `his1.5`: `GLOW_MODES=HIS GLOW_REACT=1.5`; `stand2.0`: `GLOW_MODES=HIS GLOW_STAND=1 GLOW_REACT=2.0` (gate 4b); `day2`: `GLOW_DAY=2 GLOW_MODES=LINE`. Each over `GLOW_SEEDS` 1:150, 1000:1149 and 1150:1299. The probe's own header says what each reader, mode and line is.
- The four probes: `tools/test.sh probes/curly_puffin_sight.gd`, `probes/grassy_beaver_dog_walkers.gd`, `probes/merry_lark_park_junction_sight.gd` and `probes/mossy_plover_day_two_walk.gd`, with no environment.
- **The windowed lead** (the suite's two numbers): `git apply tick-lead-print.patch` (a print of the camera's tick place minus the stroller's, one `TICKLEAD` line a tick, behind `TICK_LEAD=1`; revert it afterwards), then `TICK_LEAD=1 tools/shot.sh /tmp/lead.png 14 --seed 5152 --day 1 --walk 1.7w1.6s4.9w3.5s1.4w9.8s --player-view > lead-windowed.txt` and `python3 lead.py lead-windowed.txt`, which prints the steady stretches: -27.96 px west and 14.1 south in the first reading (the suite's numbers) and -27.80 and 13.99 in a second, since the drawn frames' deltas differ a little between windowed runs. It needs a display and 60 Hz. The same print under `Godot --headless` reads 0, the camera being no current camera there; the 39.2 px of a real stroller on headless frames was read once by a throwaway suite that is not kept, and is named in the record as such.
- `python3 tally.py > tally.md` rebuilds `tally.md` from the files here.

## What is kept, and why

- `tally.md` (made by `tally.py`): per run the walks, the walks with a bubble moved, the second the dog walker's and the stall's thought moved by, his noise over the walking decay among the landed walks, the walks whose order of bubbles changed, the thoughts that moved, and where the dog walker was created when a late send moved him (the DOGSENT lines). It is the record's evidence; the rest is what it was counted from.
- `gates/before/<run>-<seeds>.txt.gz` and `gates/after/`: each run's `SHOWS` (a walk's bubbles in turn, with the seconds they went up and came down), `DOGTHOUGHT`, `REACHPEAK`, `DOGSENT` (where and when he was created: the late sends' 70 px) and the summaries (`HELD`, `HELDNONE`, `NTWSUMMARY`, `BLOCKEDSUMMARY`, `FIRSTASKSUMMARY`, `DOGSENTSUMMARY`). The probe's other lines (`SAID`, `TEXT`, `PICTURES`, `RIM`, `REACH`, `HISCROSS`, `FIRSTASK`) stay in scratch space: nothing counted from them moves the conclusion.
- `probes/before/` and `probes/after/`: `grassy_beaver_dog_walkers`, `merry_lark_park_junction_sight` and `mossy_plover_day_two_walk` whole (timing lines left out), `curly_puffin_sight`'s `DOGWALKER` lines and its `SEEN` lines cut to seed, row, the second of the first sight (whole or partly), when it was wholly in view and the case (1714 of its 2001 `SEEN` lines; the rest have a longer form the cut did not read and are in neither side's file).
- `tick-lead-print.patch`, `lead.py` and `tally.py`: the measurement and the counting, to run again.

## Limits

- A step of the probe is 0.1 s; the camera's 6 px at a walk is about 0.07 s, so a sight moves by one step or by none, and an average is not a distance.
- The probes' walkers have no crowd and no neighbor and go through bodies; the headless run is not the windowed game.
- The 28 px is one display's (60 Hz) and a steady straight walk's; the drawn camera's smoothing runs on the frames' own deltas.
- A bubble is paired by its place in the walk's order when the order of the bubbles' ids is the same on both sides, and a walk whose order changed is listed as such.

Footprint: 37 files, 178,686 bytes.
