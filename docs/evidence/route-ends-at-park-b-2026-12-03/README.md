# route-ends-at-park-b, the day's route tree before and after

**Claim:** with the route tree ending at the park's junction (R1), the day's route layer of seed 4242 changes on
every day shown while the city (streets, buildings, dead ends) stays as it was. The stills do not prove that a single
route ends on one cell touching the park: the probe numbers in the PR do (`tests/probes/route_ends_at_park.gd`, kept).

## What the pictures show

`day<N>-main.png` and `day<N>-branch.png`: seed 4242, days 1, 4 and 9, the whole city (`--overview`) with the
planned routes drawn (`--layers 5`, purple), 1600x900, 6 s after the start, with `--invincible`. Main is origin/main
ebf0a61fa (detached checkout), branch is this PR's head (the build line in each picture names the base commit and
`dirty` for the uncommitted tree it was taken from).

## What they do not show

- **A single route's end.** At this scale a route is a hairline and the end cell is two tiles. The numbers are
  in the PR body, from the probe.
- **The kerb tint.** It is on every day, but its colour at this zoom is not readable.
- **How many routes there are.** The route layer is faint at this zoom and the drawing is sparse in the day-9 branch still
  although the tree holds as many cells there as on main (seed 4242 day 9: 1140 cells in 12 routes on the branch, 1054 in
  12 on main); do not read the density of purple off these frames. The numbers in the PR are the measure.
