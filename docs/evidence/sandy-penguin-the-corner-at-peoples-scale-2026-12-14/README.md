# One street corner at people's scale

Pictures for one decision: how wide the sidewalk is in a city drawn around people and vehicles at their real size. They
also show that city's scale, its door and the length of its block before any of it is built. Nothing in the game changes. They
belong to the queue entry `docs/todo/2026-12-14-sandy-penguin/`.

## The pictures

Each shows every pixel of the game twice as large. The vehicles have 1.9 times the size they have in the game, the people
the size they have there, and neither changes from one picture to the next.

| Picture | What it shows |
|---|---|
| `1b-today.png` | The corner with today's houses, doors, streets, tree and water tank, and the vehicles at their new size |
| `2-the-plan.png` | The same corner with floors, doors, shops, a tower and a tree that fit the people. The sidewalk is two tiles wide, as today, and the delivery van in its middle leaves the mother no room |
| `3-wider-sidewalks.png` | The same city with sidewalks three tiles wide: she walks past the van on the street running across, on the side of the houses. The van on the street running up still blocks |
| `4-whole-screens.png` | What the game's screen of 640 by 360 holds beside blocks of 10, 12 and 16 tiles, with the streets of `2-the-plan.png` |
| `5-whole-screen-wider-sidewalks.png` | The screen beside a block of 12: sidewalks of two tiles with today's camera, of three with today's camera, and of three with the camera moved to the middle of the street |
| `6-lower-sidewalk-and-thumbs.png` | Her on the upper and on the lower sidewalk of a street running across, beside blocks of 10 tiles with sidewalks of two, today's camera on her, and the two rings of the controls with a thumb on each. The thumbs are an estimate: about 19 mm wide on a phone whose screen is about 68 mm high. Today's look ahead of her along the street, 46 pixels, is left out |
| `7-whole-screens-wider-sidewalks.png` | `4-whole-screens.png` again with sidewalks of three tiles and nothing else changed: blocks of 10, 12 and 16 tiles, today's camera |
| `1-today.png` | The first attempt at `1b-today.png`, wrong in the house with the shops: it has three shops and a house door between them, where the game draws four shops from end to end and no house door. Its caption says that the people have a new size too, and they do not |

## What the sidewalk's width changes

- **Two tiles.** A delivery van in the middle of its sidewalk shuts it on both kinds of street. On a street running across, both
  sidewalks are on the screen with today's camera, which has her in the middle of its height.
- **Three tiles.** She can pass a van on a street running across. On a street running up it still blocks: it leaves 23 on each side
  and she needs 28. With today's camera 28 of the far sidewalk's 96 pixels are under the screen's edge. A camera that moves toward the middle
  of the street shows all of it, and then shows less of the houses on her side. The player has agreed to such a camera
  (inbox #2336 in amber-lemur; the queue entry leafy-moose). Three tiles need it and two do not.
- **The road of a street running across is two tiles in every picture**: room for two cars and the yellow line and no more, which the
  player asked for (inbox #2336 in amber-lemur) after a sketch in which the road had three tiles (inbox #2348 in woolly-elk).

## The other files

- `corner.py` models the parts of the planned city and renders them in Blender with no window, seen from 40 degrees above the ground.
- `parts/` has those renders at the game's size. `parts.json` has the canvas of each and the point of it that stands on the ground.
- `sheet.py` puts the pictures together, reads the sizes off the rendered pixels, prints them, and stops when one is more than a
  pixel from its plan.

## The sizes

The paving stones, the yellow line and the stripes of the crosswalks keep today's size, since they fit the people already: a model has 25
pixels to a meter, so a stone of 16 is 64 cm. The tower is 128, about half its real size; the next size up that fits the roofs is 160.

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

- They are composed stills. Nobody walks, the camera does not move, and nothing here says how long a block takes to walk.
- The parts are rough: right in size and color, plain in detail. They are not the drawings the game would get.
- The tower is about half its true size. Its flat cone of a roof is left out of its measured height; the far rim is higher in the
  picture.
- The tower's shadow passes the edge of its roof. What passes it lies on the sidewalk inside the shadow of the house, so it does not
  show.
- `1b-today.png` is put together from the game's drawings by the rules of `src/city/building.gd` and is no capture of the game. Which
  shops stand side by side is picked by hand, where the game draws lots. Its van on the street running up stands 16 pixels further west
  than in `2-the-plan.png`, at the same place beside its curb, since the house there begins 16 further west. The father stands before a
  shut door.
- The camera in the middle of the street is a place, not a movement: how it gets there as she walks is not shown.
- In `3-wider-sidewalks.png` the mother covers part of the van. She is in front of it: on the ground the two do not touch.

## Make them again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made from main at
28fcd14375f82b0926c2264de442231d9d3d7905. A second run gives the same bytes.
`1-today.png` is not made again by these; it is from `sheet.py` as it stands at 93af8c969f35490f0045a7817a07463c8b8ed240.

```bash
here=docs/evidence/sandy-penguin-the-corner-at-peoples-scale-2026-12-14
tools/svg-preview.sh --scale 1 --out DIR/houses art/props/door.svg art/events/yeller_side.svg \
  art/buildings/{wall,wall_base,wall_edge_w,wall_edge_e,roof,roof_edge_n,roof_edge_s,roof_edge_e,roof_edge_w}.svg \
  art/buildings/{window_tall_dark,window_tall_lit,storefront_a_awning,storefront_b_awning,storefront_c,storefront_d}.svg
blender --background --factory-startup --python-exit-code 1 --python $here/corner.py -- --out $here/parts
uv run python $here/sheet.py --houses DIR/houses --out $here
```
