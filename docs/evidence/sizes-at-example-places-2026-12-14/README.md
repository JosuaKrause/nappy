# Vehicles and streets at several sizes, at example places

The same places in the city with the vehicles at three sizes and the streets at three widths, so that the player can pick a size
by how it looks. Pictures and a script; nothing in the game changes. The words asked for: inbox #2336, #2335, #2331 and #2330.

## What a letter is

| | Vehicles as today | 25% larger | Real size beside people (1.9 times) |
|---|---|---|---|
| Street as today: sidewalk 64 px, lane 32 | A | B | C |
| Road twice as wide, sidewalk as today: 64, lane 64 | D | E | F |
| Road twice as wide, sidewalk for five people: 96, lane 64 | G | H | I |

**J** is between B and F: vehicles one and a half times as large as today on a road one and a half times as wide, the
sidewalk as today: 64, lane 48.

A letter is the same choice on every page. Somebody of the crowd is 18 to 20 pixels wide, so a sidewalk of 64 takes three side by
side and one of 96 five. Real size is the size at which somebody fits in by the door and the seat.

**N, K and L** are the three left to choose from, after the player took real-size vehicles on a road that holds the ground of two cars
and the yellow line and no more (inbox #2336): a car's 46.7 twice and the line's 4 are 97.4, and the road is 96, three whole tiles. The
sidewalk is 64 in N as today, 80 in K and 96 in L. A vehicle is placed by the ground it stands on, between its near and its far tires.

**Q** is the candidate that follows from the player's rule, that a sidewalk is as wide as a van's footprint and a margin too small to walk
past (inbox #2336): real-size vehicles and sidewalks of 64 everywhere; a road of 64 on a street running across, so that street is today's
192, and of 96 on one running up. K and L, the wider sidewalks, are out by that rule, and N, 96 both ways, stays beside Q.

## What is here

- `footprints-across.png`: the delivery truck, the parent and two passing cars at A, N and Q, and under each the ground they stand on as
  outlines, with the width left beside the truck; `footprints-up.png`: the same on a street running up at A and at N and Q, which are
  the same there. Both made by `outlines.py`.
- `whole-screen-q.png`: the whole screen at Q with the camera on her as today, she on either sidewalk, and N with the camera on her and
  moved; made by `screens.py`.
- `places-at-q.png`: the ice cream truck, a police car at a door and the repair van at Q. On a street running up the repair van's hole is
  behind it along the street, since the van and the hole beside it stand on 81 and the sidewalk is 64. That van is rendered by
  `hole_behind.py` into `models/`, the same model with its site moved.
- `sidewalks-across.png` and `sidewalks-up.png`: the delivery truck and two cars on a street running across, and two cars at a crosswalk
  on one running up, at A, N, K and L.
- `whole-screen.png`: the game's whole screen while she walks along a street running across, at A and at N, K and L with the camera on
  her as today and moved to the middle of the street; made by `screens.py`.
- `footprint.py` measures that ground, for the car, the delivery truck and the fire truck.
- `one-place-every-size.png`: the delivery truck at the curb with the parent coming along, at all nine choices.
- `one-place-four-sizes.png`: the same place at A, B, J and F.
- `crosswalk.png`: two cars that pass each other at a crosswalk where people wait, on a street running up, at A, B, J and F.
- `ice-cream-truck.png`, `repair-van.png` (on a street running up, the worker in the size that fits the van) and
  `police-car-at-a-door.png`, each at A, B, J and F.
- `places.py` puts the pages together. It runs the composer of `how-big-the-vehicles-are-2026-12-14` from its folder.
- `people/`: the modelled mother and the stroller, from `art/illustrated/` at 2e7ec12adc1c9bb1a60d3a363003bbcb598a1c7a (pull
  request #2311, `refs/pull/2311/head`).

## Make them again

From the root of the repository. The vehicles at their sizes are in `how-big-the-vehicles-are-2026-12-14/models/`, made by the scripts
there at d9c883c7bc3cf34c782a50af68561f2fd5e5299b (pull request #2339), J's with `SIZES=1.50`. `DIR` is a folder outside the repository.

```bash
tools/svg-preview.sh --scale 1 --out DIR/houses art/buildings/{wall,wall_base,roof,roof_edge_n,roof_edge_e,roof_edge_w,entrance_door}.svg
uv run python docs/evidence/sizes-at-example-places-2026-12-14/places.py --houses DIR/houses --out docs/evidence/sizes-at-example-places-2026-12-14
uv run python docs/evidence/sizes-at-example-places-2026-12-14/outlines.py --houses DIR/houses --out docs/evidence/sizes-at-example-places-2026-12-14
uv run python docs/evidence/sizes-at-example-places-2026-12-14/screens.py --houses DIR/houses --out docs/evidence/sizes-at-example-places-2026-12-14
```

Two runs give the same bytes. The repair van with its hole behind it is rendered by Blender, with the repair van's folder of pull request
#2316 fetched first:

```bash
git archive e335d214ff29deeabb490158e5990558630d72f7 docs/evidence/quiet-bunny-sewer-repair-van-2026-12-14 | tar -x
blender --background --factory-startup --python docs/evidence/sizes-at-example-places-2026-12-14/hole_behind.py -- --out DIR/behind
docs/evidence/how-big-the-vehicles-are-2026-12-14/keep.sh DIR/behind docs/evidence/sizes-at-example-places-2026-12-14/models/1.90/repair_van_behind
```

The ice cream truck and the repair van are modelled on other branches, and the README of the vehicles' folder says how to fetch them.

## The whole screen, in pixels of the game (the view is 640 by 360)

| | A | N | K | L |
|---|---|---|---|---|
| A street running across, house to house | 192 | 224 | 256 | 288 |
| Of the other sidewalk off the screen, she in the middle of hers, the camera on her | 0 | 12 of 64 | 36 of 80 | 60 of 96 |
| The same, she as close to the house as she can walk (14) | 0 | 30 | 62 | 94 |
| From the middle of her sidewalk to the middle of the street: how far the camera moves | 64 | 80 | 88 | 96 |
| Left above and below the street with the camera on its middle | 84 | 68 | 52 | 36 |

It is the same from the lower sidewalk. With the camera on the middle of the street she is seen that much closer to the top or the bottom
of the screen, and so sees that much less on her own side of the street. The day's bars cover a corner of the lower sidewalk at K and L
and not at N, and the two rings of a phone lie over the lower sidewalk. The bars cover it today as well.

## The ground a vehicle stands on, at real size

| | Wide, on a street running up | The strip it covers on a street running across |
|---|---|---|
| Car | 46.7 | 30 |
| Delivery truck | 50.2 (54 with the mirrors) | 32 |
| Fire truck | 53.2 (58 with the mirrors) | 34 |

The camera looks down at 40 degrees, so ground that runs away from it is seen at 0.643 of its length. The tires alone reach within half
a pixel as far.

- **The road** for two cars and the yellow line is 97.4 on a street running up and 64 on one running across, which is today's road. The
  city has one width for all streets, and is drawn here with 96 for both.
- **The fire truck** reaches over its lane of 48 by 2.6 on each side, with the mirrors by 5.
- **The game's own body** for a car is 52 long and 28 wide whichever way it drives, and its picture stands with the near tires on the
  near edge of that box. So on a street running across today's car covers the near 16 of the 28 with its tires, and the rest of the box
  is the road behind it that its body is drawn over. The real-size car's strip of 30 is about as deep as that box.

## What the truck leaves of a sidewalk of 64, at real size (she needs 28)

| | It stands on | Left to the house | Shut |
|---|---|---|---|
| A street running across, the truck 4 from the curb | 32 | 28 | barely, by 0.3 |
| A street running across, 8 from the curb (N and Q in `footprints-across.png`) | 32 | 24 | yes |
| A street running up, 4 from the curb | 50 | 10 | yes |

Today's truck stands on 17 on a street running across and leaves 43 by its picture. The game shuts that sidewalk all the same, since its
body there is 44 deep.

## Left out, and why

- C, the largest vehicles on today's road: a car is 47 wide in a lane of 32, so it hangs over the line and the curb.
- D, E, G and H: the road is empty round vehicles that today's road holds.
- I, and any wider sidewalk: the truck leaves 42 between itself and the house. The parent needs 28, so a sidewalk that is shut would
  look open.
- The real size on J's road: a car has less than a pixel to either side of it.
- 15 % larger: it lies between A and B, two choices that already differ little, and was not drawn here.

## Measured, in pixels of the ground

| | A | B | J | F | I |
|---|---|---|---|---|---|
| A car, long by wide | 47 x 25 | 58 x 31 | 70 x 37 | 89 x 47 | 89 x 47 |
| The lane | 32 | 32 | 48 | 64 | 64 |
| Left on each side of a car in its lane | 4 | 1 | 6 | 9 | 9 |
| The fire truck, the widest that drives, with its mirrors | 31 | 38 | 46 | 58 | 58 |
| Left on each side of the fire truck in its lane | 1 | 3 too wide | 1 | 3 | 3 |
| The delivery truck, wide | 26 | 33 | 40 | 50 | 50 |
| Left between the truck and the house (she needs 28) | 34 | 27 | 20 | 10 | 42 |
| The repair van with its site, on a sidewalk of 64 (I: 96) | 43 | 54 | 64 | 81 | 81 |

The truck stands with its side 4 from the curb on every page here.

- **The truck**: the game shuts the sidewalk beside it at every size, since its body is 44 wide whatever is drawn (`VEHICLE_BODY`, 22 to
  either side). In A the picture leaves room that the body does not. In B it leaves about what she needs, one side of it or the other
  by how far from the curb the truck stands. In J and F the picture shows what the body does.
- **The fire truck** fits its lane in J and in F, and in B it does not. Without the mirrors it has 3 to either side in J and 5 in F.
- **The repair van's hole** fits beside the van in J: the hole at the curb, the van at the house, and nothing left between or beside
  them. In F it does not: the picture shows the hole's rail 17 out over the road, so there the hole goes behind the van along the curb,
  or the site takes a piece of the lane. That F is not drawn.

## What a wider street means for the game

Facts for whoever plans it, read from the code at d351fdd9656a1ef94388831f99d3aeb624256c55 and not built. They argue for and
against nothing. Where
things are placed and which paths they block stay as they are (inbox #2336).

| | Today (A, B) | J | F | I |
|---|---|---|---|---|
| A street, in tiles (`STREET_WIDTH`) | 6 | 7 | 8 | 10 |
| The map's side, in tiles, with the same 11 by 11 blocks of 8 | 160 | 172 | 184 | 208 |
| Walking one block and its street, in seconds | 4.9 | 5.2 | 5.6 | 6.3 |
| Crossing the road, in seconds (`WALK_SPEED` 92) | 0.7 | 1.0 | 1.4 | 1.4 |
| The shortest horn that is fair (`required_horn_time()`), in seconds; it is 1.6 today | 1.4 | 2.1 | 2.8 | 2.8 |
| How much of the screen's height (360) a street running across takes | 53 % | 62 % | 71 % | 89 % |

- **The map**: either it grows as above, or the blocks shrink by as much. The seed of a run then gives another city, so a saved run is
  dropped (`GameSave.FORMAT_VERSION`).
- **The traffic**: the horn and how far off it sounds (`CAR_HORN_TIME`, `CAR_HORN_SIGHT`) grow with the road. The lights' cycle follows
  the block's length by itself. The lanes are written down as tiles (`ROAD_OFFSETS` 2 and 3, `SIDEWALK_OFFSETS` 0, 1, 4 and 5), and the
  arcs of the turns rest on a lane of 32.
- **An odd number of tiles, J alone**: a lane is one and a half tiles, so the middle of the road falls into the middle of a tile. The
  search for routes counts in cells of two tiles (`ReachabilityGrid.CELL`), which divide a street of 6, 8 or 10 and not one of 7.
- **What shuts a street**: the roadblock and the roadworks take their width from the constants. The crash is a band of 192 with its cars
  at fixed places, and the pictures of both are made to the width of today's street.
- **The sidewalk** stays at 64 in J and F, so what stands on it and what it shuts need no new measure.
- **The art on tiles**: sidewalk, road and crosswalk repeat and fill any whole number of tiles. J needs a new tile for the line down the
  middle.
- **The vehicles' own bodies** (the car that strikes is 52 by 28, the gap between cars 66) grow with the size of the vehicles, whatever
  the street.
- **How far noise reaches** against a wider street is settled after the sizes (inbox #2336).

## Q: a road wider only on streets running up, what that asks of the city

Facts read from the code at d351fdd9656a1ef94388831f99d3aeb624256c55, against today. Q's street running across is today's, so all of
this is about the streets running up and where they meet the others.

- **One width becomes two.** The city has one `STREET_WIDTH` (6 tiles) and lays itself out as a modulo of a block and a street (14
  tiles) on both axes. At Q a street running up is 7 tiles, so the step is 15 tiles across and 14 down.
- **The map** is 172 tiles wide and 160 high, with the same 11 by 11 blocks of 8; N's is 172 by 172. The seed of a run then gives
  another city, so a saved run is dropped (`GameSave.FORMAT_VERSION`).
- **A junction** is 7 tiles wide and 6 high (224 by 192 px), its road 96 by 64. The amber of the lights, 2 seconds, takes the slowest
  car (130 px a second) 260 px on, so it is still out the far side.
- **Crossing the road** takes her 0.7 seconds on a street running across and 1.0 on one running up (`WALK_SPEED` 92). The shortest
  horn that is fair (`required_horn_time()`), from the one width of road (`carriageway_width()`), becomes one for each direction:
  1.4 and 2.1 seconds.
- **The turns.** A lane's middle is 16 from the yellow line on a street running across and 24 on one running up, so a car that turns
  goes from one to the other: the arcs of the turns, which rest on a lane of 32, are no longer quarters of a circle, and a turn to the
  left and one to the right differ.
- **An odd number of tiles.** A lane of a street running up is one and a half tiles, so its yellow line runs down the middle of a tile.
  The search for routes counts in cells of two tiles (`ReachabilityGrid.CELL`), which divide 6 and not 7.
- **What shuts a street**: the roadblock, the roadworks and the crash take their width from one street width, and the crash's band of
  192 and the pictures of all three are made to today's street; at Q they are made for two.
- **Walking**: a block and its street take 4.9 seconds going up, as today, and 5.2 going across.
- **The screen**: a street running across takes 192 of the screen's 360, as today, and one running up 224 of its 640.

## The pick

The player chose Q: "I like the plan. let's see it" (inbox #2336 in amber-lemur), said of this plan. A van stands in the middle of
the sidewalk, unless at the curb it already leaves her no gap, and then it stays at the curb; either way it shuts all of it
(statements 38 and 41), which replaces the truck 8
in from the curb. The design and the build are the entry golden-pelican's, real-size vehicles on footprint-sized streets; whether a
road of 64 under real-size cars on a street running across looks as roomy as it is gets judged in the game there. The costs of Q:
both sidewalks of a street running across stay on the screen without moving the camera, the street running across, its junctions'
height and the art of its tiles stay as they are, and the street running up takes an odd number of tiles. N is the same with one
width, a city larger both ways and a camera that has to move.
