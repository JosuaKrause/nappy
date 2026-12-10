# feathery-sparrow: the walk rig's camera leads her as the windowed game's does

Evidence of the record `docs/decisions/2026-12-08-feathery-sparrow-brisk-stork.md`.

**It proves** that the walk rig's camera (`tests/tutorial_walk_rig.gd`'s `FollowCamera`) stands 28 px ahead of her at a steady walk where it stood 34, and what that moved: the gates of the entry (the probe `tests/probes/dotted_hare_glow_cross.gd`) and the four probes that walk the rig, on one commit, before and after, with the rig the only difference between each pair of runs. **It does not prove** the windowed game's own timings (the game's twelve windowed runs are not repeated), the plan's gates at the wall and curb places, or anything on today's `main`: the gate probe reads the glow line, which `main` no longer has.

## How it was made

- **The windowed lead** (28 px) is the windowed game's, read with a diagnostic print in `CameraTickPlace.hold_now()` (the camera's tick place minus her place, reverted, not in the tree) on `tools/shot.sh out.png 14 --seed 5152 --day 1 --walk 1.7w1.6s4.9w3.5s1.4w9.8s --player-view`: -27.96 px walking west and 14.1 px walking south (steady stretches, about 300 ticks). The headless real stroller leads 39.2 px (a throwaway suite, deleted).
- **Source revisions.** The probes: the branch `tests-feathery-sparrow-probe-camera` from `origin/main` at `65ee55f3d`; the gates: a detached checkout of `55ee5f8c6` (the parent of the commit that retired the gate probe), with `tests/tutorial_walk_rig.gd` swapped between the two states for each pair of runs: `before` is `55ee5f8c6`'s and `65ee55f3d`'s own rig (the two are the same file), `after` is this change's.
- **Engine and order.** Godot 4.7.2, headless, one process at a time on one machine, each run `tools/test.sh probes/<probe>.gd` with its environment. A pair is run before, then after, on the same checkout.
- **The gate runs** (`GLOW_SEEDS` 1:150, 1000:1149 and 1150:1299, day 1 unless `GLOW_DAY=2`): `instant` is `GLOW_MODES=LINE,CROSSING,HIS`; `his1.5` is `GLOW_MODES=HIS GLOW_REACT=1.5`; `stand2.0` is `GLOW_MODES=HIS GLOW_STAND=1 GLOW_REACT=2.0` (gate 4b); `day2` is `GLOW_DAY=2 GLOW_MODES=LINE`. The probe's own header says what each reader and line is.
- **The probes**: `tools/test.sh probes/curly_puffin_sight.gd`, `grassy_beaver_dog_walkers.gd`, `merry_lark_park_junction_sight.gd` and `mossy_plover_day_two_walk.gd`, with no environment, on this branch's tree.

## What is kept, and why

- `tally.md`: the pairing of before and after per run, the walks where his thought moved, the walks whose order of thoughts changed, and `curly_puffin_sight.gd`'s sight counts. It is the conclusion's evidence; the rest is what it was counted from.
- `gates/before/<run>-<seeds>.txt` and `gates/after/`: each run's `SHOWS` (the thoughts of a walk in turn with the seconds they went up and came down), `DOGTHOUGHT` (his thought's case and second), `REACHPEAK` (his loudest on her from the thought to the landing) and its summary lines (`HELD`, `HELDNONE`, `NTWSUMMARY`, `BLOCKEDSUMMARY`, `FIRSTASKSUMMARY`, `DOGSENTSUMMARY`). The probe's other lines (`SAID`, `TEXT`, `PICTURES`, `RIM`, `REACH`, `HISCROSS`, `DOGSENT`, `FIRSTASK`) are not kept: nothing counted from them moves the conclusion.
- `probes/before/` and `probes/after/`: `grassy_beaver_dog_walkers.gd`, `merry_lark_park_junction_sight.gd` and `mossy_plover_day_two_walk.gd` whole (their timing lines left out); `curly_puffin_sight.gd`'s `DOGWALKER` lines and its `SEEN` lines cut to seed, row, the second of the first sight (whole or partly), when it was wholly in view and the case (1714 of its 2001 `SEEN` lines; the others have a longer form the cut did not read and are in neither side's file).

## Limits

- A step of the probe is 0.1 s; the camera's 6 px at a walk is about 0.07 s, so a sight moves by one step or by none, and an average is not a distance.
- The probes' walkers have no crowd and no neighbor and go through bodies; the headless run is not the windowed game (the record says why the rig is held to the windowed numbers).
- The 28 px is one display's (60 Hz); the drawn camera's smoothing runs on the frames' own deltas.
- The pairing in `tally.md` pairs a seed's thoughts by place when the order of their ids is the same on both sides and lists the walk otherwise.

Footprint: 34 files, about 2.7 MB (the largest the instant runs' gate files, about 0.2 MB each).
