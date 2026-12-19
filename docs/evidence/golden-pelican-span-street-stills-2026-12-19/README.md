# golden-pelican, what spans a street: the game's own streets are unchanged

**Claim and its limits.** On the game's streets (six tiles wide both ways) a checkpoint (huts and boom) and
a region wall's roadblock are drawn and stand exactly as before the change that places what spans a street
by its bands and gives it its street's width. The pictures are single frames of two seeds' days: they show
those two places, and the whole-day claim is carried by the body print and the route fingerprint below. The
frames differ outside the world only where something animated, none of it a body the change touches: the
debug readout's numbers, a walking pedestrian (`diff_door.png`), the thought bubble, the caption's fade and the
chalk mark's pulse (`diff_wall.png`). The barrier, the guards, the huts and the boom are identical pixel for pixel.

**Where.** Before: commit `20e8d7ee2a0121db722c3cd2342053ced783cb4e` (main when the branch was cut), after: the
source of commit `684ab18f89a52d6ed5f61c13eb98c92e31815c8b` on branch
`feature-golden-pelican-what-spans-a-street` (later commits change tests and docs only). `refs/pull/N/head` is
the pull request's head once it is open.

**How.** `tools/shot.sh <out>.png 4 --seed 4242 --day 10 --invincible` with `--spawn door:0` (checkpoint,
`*_door.png`) and `--spawn event:roadblock` (a wall's roadblock, `*_wall.png`), on a windowed capture
(`DISPLAY=:42`, `GALLIUM_DRIVER=d3d12`), once on each source. `diff_*.png` marks every pixel that differs.

**Also compared before and after, not kept here (too large):** a print of every body of 12 generated cities on
each of 14 days (where each stands, its body, its reach, its role and facing; 67,842 lines of the
standing, door, wall and placed plans), whose two files have the same SHA-256
(`f626911b20baf8da85e0431b655d0e5d2fd87a264270f9dda6cd570bac0f61ba`), and `tests/probes/route_fingerprint.gd`
over the same 12 cities and 168 days, whose 181 lines are identical.

**Retained:** the four frames and the two difference masks, 6 files. Everything else the runs wrote stays in
scratch.
