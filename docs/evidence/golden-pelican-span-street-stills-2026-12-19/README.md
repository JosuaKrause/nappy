# golden-pelican, what spans a street: the game's own streets are unchanged

**Claim and its limits.** On the game's streets (six tiles wide both ways) a checkpoint (huts and boom) and
a region wall's roadblock are drawn and stand exactly as before the change that places what spans a street
by its bands and gives it its street's width. The pictures are single frames of one day, seed 4242 day 10:
they show those two places, and the whole-day claim is carried by the body print and the route fingerprint
below. The frames differ outside the world only where something animated, none of it a body the change
touches: the debug readout's numbers and a walking pedestrian at the screen's edge (`diff_door.png`,
`diff_wall.png`), and the caption's fade (`diff_wall.png`). The barrier, the guards, the huts and the boom
are identical pixel for pixel.

**Where.** Before: commit `772757e4b64520b063c752d073571b05c7c6bf68` (the `main` the branch last merged
before the review's fixes). After: the source of commit `50af5399805c389cfe0003c20b231763400e568b` on branch
`feature-golden-pelican-what-spans-a-street` (later commits change tests, docs and this folder only). The
pull request's head is `refs/pull/2414/head`.

**How.** `tools/shot.sh <out>.png 4 --seed 4242 --day 10 --invincible` with `--spawn door:0` (checkpoint,
`*_door.png`) and `--spawn event:roadblock` (a wall's roadblock, `*_wall.png`), on a windowed capture
(`DISPLAY=:42`, `GALLIUM_DRIVER=d3d12`), once on each source. `diff_*.png` marks every pixel that differs.

**Also compared before and after, not kept here (too large):** a print of every body of 12 generated cities on
each of 14 days (where each stands, its body, its reach, its blocking radius, its role and facing; 65,672
lines of the day's standing and placed plans), whose two files have the same SHA-256
(`6c197ef865b96516bc62475e77257628fd7e4a5c2091fc5a1478fd5314bc33c3`), and `tests/probes/route_fingerprint.gd`
over the same 12 cities and 168 days (its `SEEDS` lowered from 48 to 12 in a scratch copy), whose 181 lines
are identical (`c5b3e0dabcc63a8625f5642ff080ba338e4e1f3dcf73039aeff74a252500ffba`).

**Retained:** the four frames and the two difference masks, 6 files. Everything else the runs wrote stays in
scratch.
