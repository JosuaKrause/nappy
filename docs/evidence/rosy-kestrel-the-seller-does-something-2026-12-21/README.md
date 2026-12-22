# The seller in the ice cream truck's window does something

For the queue entries rosy-kestrel and tall-quail (the seller in the window does something). The player, of the truck they had just said yes to ("bigger ice cream truck looks good"): "have the
person in the ice cream truck do something -- via overlay maybe?" and "so the whole thing isn't animated in full" (inbox #2529 in golden-lemur). So the
seller sells ice cream in nine steps, and only a small picture of the window is laid over the truck's one picture. Nothing in the game
changes.

**Claim.** Only a box of 25 by 24 pixels changes heading east or west, and the truck's own picture stays as it is, byte for byte. In the
box, truck and small picture together are the whole truck rendered in that step, no pixel different, so nothing jumps at its edge.
**Limits.** The clips are put together from the art and are no capture of the game. Daylight only. Whether it reads as selling ice
cream is the player's to say.

| Picture | What it shows |
|---|---|
| `at-the-games-size-3.gif` | Two trucks parked on their sidewalks, as large as on the screen, 12 seconds, one whole round each |
| `three-times-as-large-3.gif` | The window of the one on the street running across, the same 12 seconds |
| `strip.png` | Every step in four headings, six pixels for one of the game |
| `end-on-2.png` | Heading north and south, at rest and with the cone held out on the side of the houses, three pixels for one of the game |

`seller/` has the small pictures, `seller_<heading>_<step>.png`, and `measures.json` where the top left corner of each lies on the
truck's picture (`models/1.00/ice_cream_truck/` of the folder rosy-kestrel-ice-cream-truck-real-size-2026-12-21).

## What the seller does

| Step | What is seen | Held, in seconds |
|---|---|---|
| `still` | Leans on the counter with a cone in one hand: the truck's own picture, nothing laid on it | 1.0 to 2.2, three times a round, and once 0.3 to 0.6 |
| `blink` | The eyes shut, twice a round | 0.17 |
| `looks` | The head turned toward the front of the truck | 0.9 to 1.6 |
| `holds_out` | Leans out and holds the cone over the counter's edge | 1.4 to 2.0 |
| `still` | Back | 0.3 to 0.5 |
| `puts_away` | Both hands under the counter, the cone gone | 0.35 to 0.45 |
| `digs_near`, `digs_far` | A new cone in one hand, the other digs in a tub under the counter with a scoop, two or three times | 0.26 to 0.34 each |
| `lifts` | Up again, a pink ball in the scoop | 0.45 to 0.6 |
| `fills` | The ball goes on the cone, and that is the cone of the still picture | 0.4 to 0.55 |

A round takes 9.6 to 13.8 seconds, 11.8 on average, over 400 seeds, and the truck's own picture shows for nearly half of it.
`round_of()` in `steps.py` is the whole clock.

**Two trucks do not move in step.** Each draws every wait anew between its two ends, from a seed of its own, as the parks' people do
(jolly-penguin). The clock is told the time and never where she is, so no motion can be read as a warning; no hand goes higher than
about the shoulder, and nothing flashes. In the clips the first rest is stretched so that a round fills the 12 seconds.

## Which headings

A parked truck heads along its street (`PlanBuilder.parked_heading()`): east, west, north or south.

- **East and west** show the window, and were made first. The four diagonals show it too and are made as well, for a truck that is ever
  turned; the game parks none so.
- **North and south** show no window. So that this truck is not the one without motion, the arm with the cone comes out past its side in
  `holds_out`, and all other steps are the truck's own picture. There is a small picture for either side, `left` and `right` in
  the picture. The game parks a truck beside the lane that goes its way (`CrowdLanes.way_beside()`) and cars drive on the right, so the
  houses are on the right of the picture heading north and on the left heading south, and the clip and `end-on-2.png` have the cone
  there. `street.png` in the truck's own folder has the truck heading north on the other sidewalk, where the game parks none so.
  The arm is an addition the player did not ask for.

| Heading | Its top left corner on the truck's picture | Wide and high | Small pictures |
|---|---|---|---|
| East | 39, 49 | 25 by 24 | 9 |
| West | 86, 49 | 25 by 24 | 9 |
| South-east | 24, 71 | 24 by 25 | 9 |
| South-west | 104, 71 | 22 by 25 | 9 |
| North-east | 63, 91 | 24 by 31 | 9 |
| North-west | 65, 91 | 24 by 31 | 9 |
| North, left and right | -5, 82 and 60, 82 | 11 by 22 | 2 for each side |
| South, left and right | -5, 54 and 60, 54 | 11 by 12 | 2 for each side |

A corner at -5 lies 5 pixels to the left of the truck's picture. The `still` small picture is there for the proof; the game needs none.
Without it all of them are 31,452 pixels, a square of 177, and the four headings a truck parks in are 10,348.

## In the game, for golden-pelican's step I

- **Which class.** `EventVehicleLook` draws a modelled vehicle on the event's own canvas. What is laid over it is a node of its own
  under the event, as the busker's strumming arm is today: `FigureLook` stands an `EventScenery` whose `SceneryLayer` is drawn again
  alone when its frame changes. Those know two frames; here a layer has to show one of eight, or nothing for `still`.
- **The clock** is one like `ParkPersonClock`: pure, seeded from the place the truck stands in, with the moment of its next change.
- **What a redraw costs.** 1.4 changes a second for a truck, each one drawing one small picture and never the truck. The parks' people
  measured 40 redraws a second against 5 in one view with no difference larger than between two runs (`tools/decisions.sh
  jolly-penguin`). This truck itself was not measured. It is one canvas item more for a truck.
- **Off the screen it stops.** `EventLook.redraw_if_the_picture_changed()` returns before `_update_scenery()` while nothing of the event
  can be on the screen, and the first frame back shows the step its clock is on.
- **The caret** has to stand over the layer, on a node put in after it, as `FigureLook.Mark` does.
- **A copy of the truck** (the rim of the halo, the picture of what ended a day) takes the truck's own picture, or both.
- **The small pictures are laid with the truck's own scale and offset**, and neither moves: a parked truck has no bob.
- **The long shadow stays the still one.** With the cone held out it would be the same picture in the four headings a truck parks in,
  and 60 to 64 pixels different heading south-west or north-east.

## How it was made

`seller.py` runs the truck's own script, so the camera, the light and the lines are its own, and puts another seller into it: for a blink
and a look the truck's seller with only the head changed, for the rest one of the same parts and measures in another pose. Each step is
rendered as a whole truck. `steps.py cut` compares it with the truck's own picture, takes the one box that holds all changes of a
heading, and cuts every step out of it.

Where the window is seen, all that changes lies on the truck. End on, the arm crosses the see-through line round the truck, so there the
small picture holds what is missing, and laid on the truck it gives the whole render as well.

Away from the seller the line tool draws a few thin lines a little differently from one render to the next: at most 8 pixels heading
east or west, by at most 47 of 255, on the big cone of the roof, and 68 by at most 21 in a diagonal. That is no part of the step, so the truck keeps
its own there. `measures.json` has the numbers.

## What looks weak

- The blink is 8 pixels. It is there because a still face for seconds is what the player said looks weird, and not to be noticed.
- The tub cannot be seen: it would have to be in the truck's own picture.
- The first cone goes under the counter and not to somebody, since nobody stands there.
- Heading north or south the ice cream is 5 pixels wide.

## Tried and left

- The seller of the other steps for the blink as well: 64 pixels changed where 8 should, since the arms were a little different.
- Digging with both strokes close together: at the game's size the two pictures looked the same.
- End on, the truck's own canvas: it cut the cone off, so the step is rendered on one 12 pixels wider on either side.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made on main at
a6f5e7cbef514546293faff7c184a10cd1f4fa33. The folders `all` and `parts` are made as in the README of
rosy-kestrel-ice-cream-truck-real-size-2026-12-21. The scripts here are at the head of the pull request that adds this folder.

```bash
here=docs/evidence/rosy-kestrel-the-seller-does-something-2026-12-21
blender --background --factory-startup --python-exit-code 1 --python $here/seller.py -- --out DIR/seller
uv run python $here/steps.py cut --renders DIR/seller
uv run python $here/steps.py show --evidence DIR/all/docs/evidence --parts DIR/parts/docs/evidence
```

The render takes about half an hour.
