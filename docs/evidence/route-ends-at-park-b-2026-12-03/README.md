# route-ends-at-park-b, the day's route tree before and after

**Claim:** with the route tree ending at the park's junction (R1), a route to a park stops at the park's corner instead
of running along the park's street or across its ground, on every day shown, while the city (streets, buildings, dead
ends) stays as it was; the park's streets are off the walk and carry seals. The stills do not prove that every route
ends on one cell touching its park: the probe numbers in the PR do (`tests/probes/route_ends_at_park.gd`, kept).

## The close stills

`close-day<N>-main.png` and `close-day<N>-branch.png`: seed 4242, days 1, 4 and 9, the camera on the pram at the NW corner
of the first park of the city (`--spawn park`; on this seed it is also day 1's tutorial park), zoomed to 0.55, with the
planned routes drawn (`--layers 5`, purple), the release frame (`--player-view`), 1280x720, 4 s after the start, with
`--invincible`. Main is origin/main e7c926402 (a detached checkout), branch is this PR's head.

- **Day 4:** on main a purple route runs along the park's whole north street and both kerbs of that street carry
  the route's yellow tint along the park's whole side; on the branch the route ends at the park's north-east corner
  (the stub at the right of the park), that stretch of the street is plain (the tint resumes past the next junction,
  enlarge the strip above the park), and the street carries a burst water main (the blue spray) between two barriers,
  standing off the corner. The tint is what she sees; the purple route layer is a developer's.
- **Day 9:** on main the routes cross the park's ground and run along its streets; on the branch one stub ends at a
  junction midway along the park's north edge and the north street carries two market stalls, a soft seal.
- **Day 1:** the tutorial route ends at the park's corner on main as well (part A did that), so the pair differs only in
  the routes beyond it.

## What they do not show

- **The hint.** `--player-view` shows the release frame, whose day-1 hint ("Tap to walk, double tap to run") is the one
  in the pictures; nothing was switched off.
- **A single route's end** beyond what the corner shows; the numbers in the PR are the measure.

## The overview stills

`day<N>-main.png` and `day<N>-branch.png`: seed 4242, the whole city (`--overview`), days 1, 4 and 9, the planned
routes drawn, 1600x900; they show the route layer's change on the city's scale and nothing of the corners.
