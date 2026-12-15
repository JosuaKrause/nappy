# One street corner at people's scale

Pictures for two decisions in a city drawn around people and vehicles at their real size: how wide the sidewalk is and
how long the block. They also show that city's scale and its door, and what the hands on the controls cover, before any
of it is built. Nothing in the game changes. They belong to the queue entry `docs/todo/2026-12-14-sandy-penguin/`.

## What the player decided from them

"okay, let's do 2 tiles both directions, 10 tiles long. make sure the van is in the _middle_ of the sidewalk otherwise it looks odd",
and of the middle: "middle based on the bounding box / footprint, not overall sprite" and "middle of the sidewalk as in middle of two
tiles, not the center of 10 tiles in the block. just to clarify" (inbox #2369).

- Sidewalks are two tiles wide on both kinds of street and blocks are 10 tiles long. Sidewalks of three tiles and blocks of 12 and 16
  were looked at and not taken.
- A parked van stands with the middle of the ground under its tires on the middle of the sidewalk, on both kinds of street. In
  `2-the-plan.png` and `3-wider-sidewalks.png` that is so on the street running across; on the one running up it is so in the second
  alone, and in the first the van stands at the curb.
- The water tower has one section of its tank less: "take one segment out of the water tower" (inbox #2368). `8-four-blocks.png` shows
  it so; the other pictures show the taller one.

## The pictures

Each shows every pixel of the game twice as large. The vehicles have 1.9 times the size they have in the game, the people
the size they have there, and neither changes from one picture to the next.

| Picture | What it shows |
|---|---|
| `8-four-blocks.png` | Four blocks of 10 tiles round one junction, with everything above in it: sidewalks of two tiles, vans and trucks parked in the middle of them on both kinds of street, and the shorter tower |
| `1b-today.png` | The corner with today's houses, doors, streets, tree and water tank, and the vehicles at their new size |
| `2-the-plan.png` | The same corner with floors, doors, shops, a tower and a tree that fit the people. The sidewalk is two tiles wide, as today, and the delivery van in its middle leaves the mother no room |
| `3-wider-sidewalks.png` | The same city with sidewalks three tiles wide: she walks past the van on the street running across, on the side of the houses. The van on the street running up still blocks |
| `4-whole-screens.png` | What the game's screen of 640 by 360 holds beside blocks of 10, 12 and 16 tiles, with the streets of `2-the-plan.png` |
| `5-whole-screen-wider-sidewalks.png` | The screen beside a block of 12: sidewalks of two tiles with today's camera, of three with today's camera, and of three with the camera moved to the middle of the street |
| `6-lower-sidewalk-and-thumbs.png` | Her on the upper and on the lower sidewalk of a street running across, beside blocks of 10 tiles with sidewalks of two, today's camera on her, and the two rings of the controls with a thumb on each |
| `7-whole-screens-wider-sidewalks.png` | `4-whole-screens.png` again with sidewalks of three tiles and nothing else changed: blocks of 10, 12 and 16 tiles, today's camera |
| `1-today.png` | The first attempt at `1b-today.png`, wrong in the house with the shops: it has three shops and a house door between them, where the game draws four shops from end to end and no house door. Its caption says that the people have a new size too, and they do not |

## The four blocks

"can you show me four adjacent (in a square) blocks with various things notably vans parking horizontal and vertical" (the player,
2026-12-15). A shop with the tower on its roof and a taller house with an alley between them; her house with its front yards; three lower
houses round a court; a small park.

- **It is put together by hand.** The city's generator did not make it: the lots, what stands on the roofs, and where each vehicle, tree
  and person is are picked. Every lot is at least four tiles deep, and a floor is two tiles, as the plan has it.
- **The fronts are the rough ones of the other pictures**, laid out for a block of 10, since this picture is about the layout. The park,
  its benches and what stands on the roofs are as rough.
- **Every parked vehicle is in the middle across its sidewalk**, by the ground under its tires; along the block they stand anywhere. Room
  left on the two sides, worked out from the width over the tires, where she needs 28. On a street running across, the lower side is the
  row the near tires end on in the picture:

| Parked | Street | Free on its two sides |
|---|---|---|
| Delivery van, facing west, before the bread shop | across | 16.1 above; 15.6 below |
| Ice cream truck, facing east, before the park | across | 16.0 above; 16.3 below |
| Delivery truck, facing west, before the fruit shop | across | 16.1 above; 15.6 below |
| Delivery truck, facing north, beside her house | up | 6.9; 6.9 |
| Unmarked van, facing south, beside the court | up | 7.3; 7.3 |
| Delivery van, facing south, beside the park | up | 6.9; 6.9 |

- Parked vehicles face the way the lane beside them drives.
- Driving: a taxi, the police car and three cars, each on the right in the middle of its lane.
- The tower's tank has three hoops and two sections between them, where the taller one has four and three. It is 113 high, and 54 wide as
  before. Its shadow comes from the shorter model.

## What the sidewalk's width changes

- **Two tiles.** A delivery van in the middle of its sidewalk shuts it on both kinds of street. On a street running across, both
  sidewalks are on the screen with today's camera, which has her in the middle of its height.
- **Three tiles.** She can pass a van on a street running across. On a street running up it still blocks: it leaves 23 on each side
  and she needs 28. With today's camera 28 of the far sidewalk's 96 pixels are off the screen.
- **A camera on the middle of the street** brings the far sidewalk back when she walks on the upper sidewalk, and shows less of the
  houses on her side. When she walks on the lower one it puts her own sidewalk under the rings of the controls. The player has agreed
  to a camera that moves (inbox #2336 in amber-lemur; the queue entry leafy-moose). Three tiles need one to show both sidewalks whole,
  and two do not.
- **The road of a street running across is two tiles in every picture**: room for two cars and the yellow line and no more, which the
  player asked for (inbox #2336 in amber-lemur) after a sketch in which the road had three tiles (inbox #2348 in woolly-elk).

## What the hands cover

`6-lower-sidewalk-and-thumbs.png` answers the player's question what happens on the lower sidewalk: "their thumbs are surely gonna block
most of the important screen" (inbox #2367). Rows of each sidewalk that are lost, counted at the rings, 200 to each side of the screen's
middle; between the two thumbs nothing is covered, and neither sidewalk is off the screen.

| She walks on | Upper sidewalk: under a ring; under a thumb | Lower sidewalk: under a ring; under a thumb |
|---|---|---|
| The upper sidewalk | 0; 8 of 64 | 0; 45 of 64 |
| The lower sidewalk | 0; 0 of 64 | 0; 8 of 64 |

- When she walks on the lower sidewalk, the rings and the thumbs lie below it: on the streets running up beside the block, on their
  sidewalks and on the edges of the block's roof. When she walks on the upper one, they lie on the road, its crosswalks and the far
  sidewalk.
- The rings have the game's size and place: radius 24, 200 to each side of the middle and 60 under it. The left one steers and the right
  one is Run; a player can have them the other way round.
- A thumb is drawn 100 wide, its tip 12 over the top of its ring, from there to the near lower corner. That is an estimate: a thumb of
  about 19 mm on a phone whose screen is about 68 mm high. It is half see-through in the picture alone.
- Today's camera looks 46 ahead of her along the street. That is left out, so that both hands are as far from her.

## The other files

- `blocks.py` puts `8-four-blocks.png` together, with the tools of `sheet.py`, and stops when a parked vehicle is not in the middle.
- `models/` has the taxi and the unmarked van at real size, as `docs/evidence/art-real-size-moving-vehicles-2026-12-15/` renders them.
- `corner.py` models the parts of the planned city and renders them in Blender with no window, seen from 40 degrees above the ground.
- `parts/` has those renders at the game's size. `parts.json` has the canvas of each and the point of it that stands on the ground.
- `sheet.py` puts the pictures together, reads the sizes off the rendered pixels, prints them, and stops when one is more than a
  pixel from its plan.

## The sizes

The paving stones, the yellow line and the stripes of the crosswalks keep today's size, since they fit the people already: a model has 25
pixels to a meter, so a stone of 16 is 64 cm. The tower is 128, about half its real size; its tank has four hoops and three sections
between them. That is the tower of every picture but `8-four-blocks.png`.

Pixels of the game, read off the parts by `sheet.py`. The father is 43 high, the policeman 39.

| What | Measured | Planned |
|---|---|---|
| Floor; bay | 64; 64 | 64; 64 |
| Door in both houses: its opening; the head of its leaf; its width | 54; 48; 32 | 54; 48; 32 |
| Shop | 128 | 128 |
| Window, its width and height; its sill over the floor | 26 by 33; 20 | 26 by 33; 20 |
| Wall of a front yard, the face toward the sidewalk | 31 | 32 |
| Paving slab; yellow line | 16; 4 | 16; 4 |
| Water tower, from the front of its foot to the far rim of its top; its tank | 128; 54 | 128; 54 |
| The middle of the tower's top in its shadow, west and south of the foot | 62; 61 | 61; 61 |
| Tree, its top; its crown; its trunk clear to | 72; 44; 46 | 72; 44; 46 |
| Both houses: the roof's first row and the front's last row | on the lot's two edges | the same |

Worked out from the ground the tires stand on, and from each figure's picture:

| What | Pixels |
|---|---|
| Free on each side of the van on the street running across, sidewalk of two tiles; of three | 15.9; 31.9 |
| Free beside the van at the curb of the street running up, sidewalk of two tiles | 13.8 |
| Free on each side of the van in the middle of that sidewalk, three tiles: still shut | 22.9 |
| What the mother needs to pass | 28 |
| Far sidewalk of a street running across under the screen's edge: two tiles; three; three with the camera in the street's middle | 0; 28; 0 |
| Free on each side of a car in its lane | 1.0 |
| Clear over the father's head, and the policeman's, under the bar over the leaf of the door | 7; 11 |

## What they cannot show

- In `8-four-blocks.png` a shadow on a roof ends at the roof's edge. The people are the ones there are, so several share a face and hair.
  The repair van is left out, since there is no picture of it at real size without its hole in the ground.
- They are composed stills, without the game's bars and words. Nobody walks, the camera does not move, and nothing here says how long
  a block takes to walk.
- The parts are rough: right in size and color, plain in detail. They are not the drawings the game would get.
- The tower is about half its true size. Its flat cone of a roof is left out of its measured height; the far rim is higher in the
  picture.
- The tower's shadow passes the edge of its roof. What passes it lies on the sidewalk inside the shadow of the house, so it does not
  show.
- `1b-today.png` is put together from the game's drawings by the rules of `src/city/building.gd` and is no capture of the game. Which
  shops stand side by side is picked by hand, where the game draws lots. Its van on the street running up stands 16 pixels further west
  than in `2-the-plan.png`, at the same place beside its curb, since the house there begins 16 further west. The father stands before a
  shut door.
- The camera in the middle of the street is a place, not a movement: how it gets there as she walks is not shown. In that screen of
  `5-whole-screen-wider-sidewalks.png` the houses below cast no shade on the sidewalk west of them, where a strip of it should be.
- In `3-wider-sidewalks.png` the mother covers part of the van. She is in front of it: on the ground the two do not touch.

## Make them again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made from main at
28fcd14375f82b0926c2264de442231d9d3d7905. A second run gives the same bytes.
All but `1-today.png` are made again by these; that one is from `sheet.py` as it stands at 93af8c969f35490f0045a7817a07463c8b8ed240.

```bash
here=docs/evidence/sandy-penguin-the-corner-at-peoples-scale-2026-12-14
tools/svg-preview.sh --scale 1 --out DIR/houses art/props/door.svg art/events/yeller_side.svg art/ui/run.svg \
  art/buildings/{wall,wall_base,wall_edge_w,wall_edge_e,roof,roof_edge_n,roof_edge_s,roof_edge_e,roof_edge_w}.svg \
  art/buildings/{window_tall_dark,window_tall_lit,storefront_a_awning,storefront_b_awning,storefront_c,storefront_d}.svg
blender --background --factory-startup --python-exit-code 1 --python $here/corner.py -- --out $here/parts
uv run python $here/sheet.py --houses DIR/houses --out $here
uv run python $here/blocks.py --houses DIR/houses --out $here
```
