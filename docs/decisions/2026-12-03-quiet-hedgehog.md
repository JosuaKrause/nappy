# quiet-hedgehog — a route ends where it touches the park: day 1's tutorial ends at the park's corner, part A · 2026-12-03 · not from an entry

Inbox #1950 (part A of three): route calculations stop when they touch a park; a street adjacent to a
park is not on a route; including it made a day 1 tutorial whose camera moved away from home first and
then along the park. This record is what part A built and measured. Parts B (every day's tree ends at
the park's junction) and C (no route crosses or runs beside another open park) are not built.

## What was built

- **Day 1's route is the doorstep's street, four lesson streets and five junctions**, ending at the
  junction on the park's near corner. The street that goes on along the park (the park street) is
  laid, marked and kept plain exactly as before, so the generator lays the same ground for every seed
  and throws away no city it kept (`TutorialGround` keeps six junctions internally: five answered by
  `junctions()`, the sixth as `park_street_far_junction()`). Sixteen streets are still marked, eleven
  blocks still plain.
- **The route's end is one cell**, the first sidewalk cell of the park street beside the last box (the
  end cell), found by the new `CalmEdge` (the cells outside a calm area that touch it).
  `TutorialRoute.line_ground()` and `runs_over()` carry it; the park street's other cells are not route.
- **The lessons keep their streets**: they count back from the last lesson street, so the yeller is on
  the last street before the park, as before. `lesson_streets()` answers four streets instead of five;
  `CarFreeStart` reads them, so its "a full block from the route" is now measured from the last box
  (the release at the crossing lesson is unchanged and comes first on every way onto the park street).
- **The opening shot** (`OpeningShot.line_for()`, untouched) goes park centre, junction on the park's
  corner, the lesson junctions, her door. Seed 4242: 87.3 tiles at about 559 px/s before, 73.3 tiles at
  about 469 px/s after; the first leg crosses the park's corner instead of running 7 tiles away from
  home to the park's far corner (`docs/evidence/route-ends-at-park-a-2026-12-03/`).
- **The back-to-the-route bubble** is silent, and comes down, on ground that touches the park (either
  lane of a sidewalk along it); **the director's hold** reaches the same ground before she has stood in
  the park, so no cat or loose dog is sent on her last steps.
- **`DawnTutorial`** empties the park street's units and its far box as it empties the route's.
- The tree is unchanged: it still counts the park street as walked through its one end cell. With the
  yellow kerb tint on every day (inbox #1953), the park street stays tinted on day 1 until part B.

## Measured

- `tests/probes/placement_fingerprint.gd` on main and on the branch: identical on days 1, 4, 8, 9, 10,
  12 and 14 (every placement line). Day 2 is not in the probe; it may move on a run that settled in the
  tutorial park, since the walk left open is now four streets and the park street joins the seal pass.
- The suites for the tutorial route, ground, opening shot, hints, director, dawn, seals, route tree,
  generator and the lattice pass green.
- The line she walks is the one main chose: the old rule forced the last street's sidewalk to the
  park's side, the new cost is the carriageways crossed from the last lesson street's sidewalk to the
  end cell's corner, the same function on the same corner.

## Picks open to the player's overturn

1. The laid ground stays and the fifth street stops being route (rather than trimming the ground to
   four streets, which changes every city for no gain asked for).
2. Day 1's seals stay where they stand: the park street stays open and empty, the park's other street
   at the corner keeps its mouth seal.
3. The end cell is on the park street, not on the park's other street.
4. The camera still rests on the park's centre.
5. The back-to-route bubble is silent on all ground that touches the park, not only the end cell.
6. The director's hold reaches all ground that touches the park before she has stood in it, not only the end cell.

## Rejected

A public `touches_the_park_at()`: only its own file and tests would read it, so it is internal and
tested through `runs_over()` and `line_ground()`. The edge's street and junction lists wait for part
B, which reads them.
