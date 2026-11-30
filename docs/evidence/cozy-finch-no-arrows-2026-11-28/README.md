# The thought bubbles with no arrow, in play, all eight (cozy-finch)

**Claim.** Each of the eight thought bubbles goes up over her in the game on a real walk and holds
its icon alone in the cloud, with no arrow beside it: the way to the park (the park tree), back to the
tutorial route (the park tree again), the crosswalk when she stands on the carriageway (the
crosswalk), turning back against a sealed street (the closure barrier), crossing the street when a
body closes her sidewalk (the crosswalk again), a noise to walk wide of (the loudspeaker), the chalk
mark coming into view (day 6) and a checkpoint hut she may walk through (day 9). A ninth folder
shows the way to the park going up a second time, when the tutorial park comes into her view. Two frames of each
burst and its `burst.json` are kept; the frames named below have the bubble up.

**Limits.** These are a rig's walks under `--invincible`, so the run log's clock reads 0.0 and timing
is read from each `burst.json`. The pictures are the icons of the simple set as they are
(`art/ui/hint_<name>_simple.svg`): the tree is a green disc on a post, not the painted tree of the
street, and that is the next pull request's change (pictures from the street's own source). Leaving
the route and the way to the park show the same tree, and the crosswalk and crossing the street the
same crosswalk, as picks of the design open to the player's overturn. A bubble that is up gives way
to a higher one: the way to the park is replaced by the crosswalk bubble the moment she steps into the
road. `turn_back/` frames 28 and 36 are the first half-second of the burst that has the bubble up
(she is stopped against the skip-and-scaffolding pair from about second 2 of the burst); the first
frames of that burst, kept out, have none. The walk-wide bubble is the noise of a pigeon flock a
forced construction row sets off at the start of day 3; `cross_street/` is the same run's walk past a
delivery van, whose frame 1 (not kept) is the walk-wide bubble. `chalk_mark/`'s burst is cut short
(23 frames) by `--quit-when-still 2`, which fires two seconds after her short walk ends. Each walk was
first run headless (`--frame-trace`, which carries a walk without a window) to read that she never
wedges: the run log of each shows her moving to the place named and, for the ones that end against
something, the `still` line at the barrier.

**Source.** Branch `feature-cozy-finch-no-arrows` at 0761cc43e (`origin/main` at 717bbf27f plus the
branch's changes), windowed, seed 4242, `--invincible`, one run at a time, 1280x720, each ended by
`--quit-when-still 2` with an `--after` longer than its walk.

**Commands** (`tools/shot.sh out.png <seconds> ...`; the burst folder is copied from the run's
`asked/` folder under `user://telemetry/`, the run folder named in each excerpt's first line):

- `way_to_park/` (day 1): `10 --seed 4242 --invincible --walk 4@90@ --press snapshot_burst 1 --quit-when-still 2`; frame 1 at 0.0 s, frame 24 at 1.9 s (36 frames, 3.0 s)
- `back_to_route/` (day 1, east, then north off the route): `16 --seed 4242 --invincible --walk 3@90@6@0@ --press snapshot_burst 4 --quit-when-still 2`; frame 1 at 0.0 s, frame 18 at 1.4 s (36 frames, 3.0 s)
- `use_zebra/` (day 1, south into the carriageway, then west along it): `10 --seed 4242 --invincible --walk 1@180@4@270@ --press snapshot_burst 0.5 --quit-when-still 2`; frame 10 at 0.8 s, frame 30 at 2.4 s (36 frames, 3.0 s)
- `turn_back/` (day 1, east into the sealed mouth): `16 --seed 4242 --invincible --walk 1.5@160@12@90@ --press snapshot_burst 8 --quit-when-still 2`; frame 28 at 2.3 s, frame 36 at 2.9 s (36 frames, 3.0 s)
- `cross_street/` (day 3, west past the delivery van): `16 --seed 4242 --day 3 --invincible --force construction 1 --walk 12@270@ --press snapshot_burst 3 --quit-when-still 2`; frame 10 at 0.8 s, frame 30 at 2.5 s (36 frames, 3.0 s)
- `walk_wide/` (day 3, west): `16 --seed 4242 --day 3 --invincible --force construction 1 --walk 12@270@ --press snapshot_burst 0.3 --quit-when-still 2`; frame 8 at 0.7 s, frame 24 at 2.0 s (34 frames, 2.9 s)
- `chalk_mark/` (day 6, the mark in the alley south of her): `12 --seed 4242 --day 6 --invincible --walk 0.4@180@8p --press snapshot_burst 0.2 --quit-when-still 2`; frame 8 at 1.0 s, frame 22 at 2.0 s (23 frames, 2.1 s)
- `way_to_park_park_in_view/` (day 1, the tutorial route from her door to the last junction before the park; the script was run headless first and she reached it without wedging): `40 --seed 4242 --invincible --walk 1.5@160@6.5@90@4.5@180@5@270@5@180@5@270@3p --press snapshot_burst 12 --press snapshot_burst 16 --press snapshot_burst 20 --press snapshot_burst 24 --quit-when-still 2`; the fourth burst is kept: frame 1 at the burst's start has the park in view and no bubble, frames 12 and 24 (1.0 s and 2.0 s) have the park tree bubble up. The run log's `way_to_park (show 2)` line comes after her step onto the route at (85,115), where the park comes into view; the earlier shows are the start and the crosswalk bubble three times. The first three bursts of that run (the crosswalk bubble on the way) are not kept. Source: 1e9c4c94a plus the comment and docstring fixes of the review, which change no behavior.
- `walk_through_hut/` (day 9, east): `14 --seed 4242 --day 9 --invincible --walk 10@90@ --press snapshot_burst 3 --quit-when-still 2`; frame 1 at 0.0 s, frame 30 at 2.4 s (36 frames, 3.0 s)

**Kept.** Two frames of each burst, each burst's `burst.json`, and the `day`, `cue`, `start`, `path`,
`cross` and `still` lines of its run log (`run-log-excerpt.txt`). Thirty-seven files, about 5 MB.