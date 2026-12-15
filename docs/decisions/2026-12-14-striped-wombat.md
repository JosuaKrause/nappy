# striped-wombat — How big the vehicles are: three sizes beside people, and what rests on a vehicle's size · 2026-12-14 · not from an entry

The player on the sizes: "the manhole man size is wrong" (inbox #2330), "maybe we should scale cars up to
sizes where people fit?" (#2331), that the ice cream truck "looks good but has the same size issue" (#2332),
and on those at the curb: "we can scale them up to be properly sized *and* block the whole sidewalk", "or half
sidewalk", "not sure what makes more sense" (#2335). Nothing in the game changes here: the modelled vehicles
are rendered at three sizes and stood beside people on the game's street. The pictures, the models at their
sizes, the scripts and the numbers are in `docs/evidence/how-big-the-vehicles-are-2026-12-14/`.

## The sizes

**Today**: the car's roof is at a passer-by's waist, so nobody fits. **A quarter larger** is the most a car's
32-pixel lane holds. **True size, 1.9 times**, is the one at which somebody of the crowd fits in by the seat
and the door. In pixels of the ground:

| | today | a quarter larger | true size |
|---|---|---|---|
| car: wide, long | 25, 47 | 31, 58 | 47, 89 |
| left in its lane, and between two that meet | 7 | 1 | 15 too wide |
| delivery van or truck: wide, long | 26, 45 | 33, 57 | 50, 86 |
| from it to the house, where she needs 28 | 36 | 29 | 12 |
| ice cream truck: wide, long | 26, 45 | 33, 56 | 49, 85 |
| from it to the house | 36 | 30 | 13 |
| repair van with its site: wide, long | 43, 47 | 54, 59 | 81, 89 |
| from it to the house | 19 | 9 | 19 over the sidewalk's edge |
| fire truck: wide, long | 28, 59 | 35, 73 | 53, 111 |
| left in its lane | 4 | 3 too wide | 21 too wide |

- **The most a 32-pixel lane holds** is 1.30 for the car and the police car, 1.21 for the delivery van and
  1.14 for the fire truck. Between a driving car and one at the curb, 2 pixels from it, are 6 pixels today and
  3 a quarter larger.
- **Today's bodies already shut the sidewalk, and the pictures do not.** The game blocks 44 across for the
  delivery van and 48 for the ice cream truck and the repair van, which leaves 26 and 24 of the 28 she needs,
  while the van is drawn 26 wide and looks as if she could pass. The true size makes the picture as wide as
  what is blocked. Half the sidewalk means the smaller body, and so a sidewalk that is open where it is shut
  now.
- **The way the street runs matters.** Seen from above at an angle, a true-size truck covers 32 of the 64
  pixels on a street from west to east and 50 on one from south to north. On the first its height hides what
  is left of the sidewalk, and some 23 pixels of the house front with a doorway in it; today and a quarter
  larger it ends below the front.
- **Along the curb** a true-size truck takes 86 pixels, under three tiles. Its middle can be 16 pixels from a
  junction, so it would reach 27 pixels onto the corner where she waits to cross, today 7, a quarter larger
  12. It stands on no crosswalk, as those are on the road.
- **The repair van's site does not fit beside its van at the true size**: hole, barrier and van together are
  81 wide. The hole goes behind the van, or onto the road.
- **The worker looks wrong because his head is as big as a passer-by's beside a van built for somebody half as
  tall, under a hat wider than the head, with nothing of him but the head to see.** In both ways here he
  stands with head and shoulders out and the hat is no wider than a head with a hat is. Beside today's van
  only the small one looks right, and he is half as big as the man who walks by.
- **A true-size truck beside today's cars makes the cars toys**; beside cars a quarter larger it reads as a
  truck beside small cars.

## What in the game rests on a vehicle's size

- `CAR_STRIKE_HALF_LENGTH` 26 and `CAR_STRIKE_HALF_WIDTH` 14, the body a car hits with: to cover the picture
  it needs at least 29 and 15.4 a quarter larger, 44 and 23 at the true size. `FIGURE_WIDEST` in
  `car_strategy.gd` follows it.
- `TURN_ROOM_MARGIN`, 32 less the body's width, 4 today: 1 a quarter larger, and nothing at the true size
  without a wider lane.
- `CAR_TURN_RADIUS_MIN` 16, which has to stay above half the width: the true size needs wider arcs, and with
  them a wider junction.
- `CAR_GAP_MIN` 66, a car and a nose, and `SHOT_CAR_ROOM`, three of them: about 72 and 102. Fewer cars stand
  in a block, and a queue is longer.
- `CAR_STOP_LINE_SETBACK` 34, from a car's middle to the line: about 37 and 52, and with it what braking
  before a crosswalk takes (`CAR_ZEBRA_SIGHT` and `CAR_JUNCTION_SIGHT`, 200 each).
- `BRIDGE_RUN` and the junction boxes, which a car enters only with room for its length behind them.
- `SIGNAL_AMBER_SECONDS` 2: a car too close to stop is out of the 192-pixel junction in it. A quarter larger
  still is; a wider road is measured again. `SIGNAL_SIDE_GREEN_SECONDS` 5 and `CAR_HORN_TIME` 1.6 rest on the
  road's width, `carriageway_width()`, and only move if the lanes do.
- The rows' bodies in `event_catalogue.gd`: `VEHICLE_BODY` 22 for the delivery van, 24 for the ice cream
  truck, the repair van and the burnt-out car (four across a 192-pixel street), 28 for the moving van, 16 by
  13 for the fire truck, 12 by 9 for the police patrol, 13 by 10 for the unmarked van.
- `EventScheduler.role_for()`, which makes a wall of what leaves under 28 pixels: at half the sidewalk the
  three at the curb are none any more, and the ground they may be given changes with it. At the true size they
  stay the walls they are.
- The seals' `_hard_positions` in `seal_planner.gd`, spaced by the rows' bodies, and the pair of delivery vans
  that shuts a street on both sidewalks.
- The dawn's checks of what is reachable and the guarantee of more than one route, which run over those bodies
  and need no change of their own.
- The atlas pages: a picture's area is 1.6 times today's a quarter larger and 3.6 times at the true size.
- `car_look.gd`'s canvases, margins and ground lines, written for today's pictures.

## What rendering them again costs

One number and minutes of rendering for the car, the police car, the delivery van and truck, the fire truck,
the ice cream truck and the repair van: `render.sh` with `SIZES`. The model grows; the light and the line's
width stay. The taxi, the crashed and burnt-out cars and the unmarked van have models of their own on main and
are not in the script. Drawn by hand, and so drawn again: the moving van, the riot van, the army truck, the
reversing lorry, and the repair van's cable and power crews, as far as their models are not merged.

## What the records say

Nothing sets the vehicles' size against people's as a decision. The delivery truck's record
(brisk-toad-calm-puffin) has "The mother's model is 46 pixels high and every modelled vehicle is lower, B at
36 the highest", and on the sidewalk: "The outline in place of the circle would open the sidewalk the van
shuts today". The delivery van's evidence says "Beside a passer-by, who is 42, it stays low, as every car in
the game is." The repair van's record (cozy-raven-crisp-trout) keeps it "a wall by fit alone".

## The pick, the agent's proposal

The player answered it: vehicles take their true size, and a van at the curb shuts the whole sidewalk (inbox #2336 in amber-lemur); the entry golden-pelican carries the build.

**Vehicles at the curb in their true size with the whole sidewalk shut, and what drives a quarter larger; the
repair van's worker as big as the crowd.** At the curb the true size costs the route nothing, since those
sidewalks are shut already, and it is the only one where the customer, the worker and the driver fit what they
stand at. In the lanes a quarter is what the street holds, and a fire truck needs either 1.14 or a wider road.
Half the sidewalk would open every one of these sidewalks to her, so it is a change to the route and not to a
picture.

Open with it: whether the lanes and the sidewalks get wider, which is what would let cars and fire trucks be
true as well (inbox #2336); `compose.py` takes both widths as numbers.
