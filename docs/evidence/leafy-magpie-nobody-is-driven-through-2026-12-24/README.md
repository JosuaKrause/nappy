# Ten seconds at a corner, before and now

**What it shows (why).** Before, the crowd's cars and its people pass through each other at a crosswalk; now each looks at the
other. Ten seconds each, every picture 50 ms, the same corner and the same seconds after she came there. What the traffic does
differs between the two, since a car that waits is somewhere else a moment later.

- `side-street-before.webp`, `side-street-now.webp`: a junction with no light, (5, 4). Compare the man on the near crosswalk
  as the taxi comes, at 1.5 s of the first.
- `main-road-before.webp`, `main-road-now.webp`: a corner of the main road, (8, 2), the light changing.

**Their limits.** One city and one day each, ten seconds; how many are driven through is counted by
`tests/probes/leafy_magpie_who_meets_whom.gd`, not here.

**How.** `AT=5,4 SHOTS=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tests.tscn --
probes/leafy_magpie_ten_seconds.gd` (and `AT=8,2`): city 4242, day 2, twelve seconds after she came to the corner, every third
picture of a run at 60 a second; the part of the screen round the junction, at 0.8 of its size.

**Where.** Before: 794345715b5c007aa5d3947955eb353da19c83bd (refs/pull/2713/head), with the probe laid into it. Now:
2dd46163c34ec5197ea0c396bb6d51d07f8ce4d9, whose code under `src/` made the pictures; what came after
is for a car that turns or turns round, one put down at the edge, and the cost of the tick.
