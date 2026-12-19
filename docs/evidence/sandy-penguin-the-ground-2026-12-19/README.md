# The bigger city's ground, modelled in full

Pictures for step M2, "the ground", of the plan `docs/todo/2026-12-14-sandy-penguin/plan.md`: the sidewalks, the curbs, the roads with their
lines and crossings, the alleys, the squares and a park's paths, each beside what the game draws today.

**What the player is asked:** is this the ground of the bigger city, and is anything on it too loud or too plain? Start with `crossing.png`,
one whole screen. Two things on it are new to the city and can go if they are not wanted: the lowered curbs with a pale pad at each
corner, and the white bar where a car waits before a crossing. The review item is `docs/review/2026-12-14-sandy-penguin.md`.

**Claim.** Every piece is a model rendered under the game's camera and light, and the pieces join into whole streets of both planned widths.
**Limits.** Nothing here is in the game, in `art/` or on an atlas page. The pictures are put together and not captured from a run: today's
ground is laid from the game's own layers by its own table (`assets/ground_layers.json`), by `lay.py` and not by the game. The light of an
act and of dusk is the game's tint laid over the whole picture. One half of one picture is from a run: today's side of `home.png`
(`home-today.png`, day 1 of the city 4242).

## The list

Every tile and layer the ground has today, and what is made of it. A tile is 32 pixels. A street running up the screen has a road of 3 tiles
and one running across of 2, where today both have 2; a sidewalk has 2 tiles everywhere.

| Today | Here | Pieces in `renders/` |
|---|---|---|
| Sidewalk: a bond of small bricks, one tile | cast slabs of one tile's width, in a picture of 8 by 8 tiles | `sidewalk` |
| Curbstone, one overlay turned four ways | a granite stone to a tile; its side shows where one looks at it, on the north sidewalk | `curb_n`, `_s`, `_e`, `_w` |
| Red edge of the main road | the same stone painted red, on the streets that run up, as the plan has the main road | `curb_main_e`, `_w` |
| A block's corner: no curb at all | a rounded curb with a lowered curb on both sides | `corner_nw`, `_ne`, `_sw`, `_se`; `ramp_*` for a corner with one crossing, where a street ends at another |
| Asphalt, one tile | 8 by 8 tiles, with darker dirt along the curbs | `asphalt`, `gutter_*` |
| Yellow dashes | a dash to two tiles; on 3 tiles of road it lies in the middle tile | `line_across`, `line_up` |
| Main road's three yellow lines | two lines, in the middle tile | `line_main` |
| Crossing: pale bars | four wider bars on either width of road, short of both curbs | `crossing_across`, `crossing_up` |
| Main road's crossing: two dotted lines | the same, on all four arms | `crossing_main_across`, `_up` |
| none | the bar where a car waits, on the driver's half, in the 8 pixels the cars leave free | `stop_north`, `_south`, `_east`, `_west` |
| none | manhole and valve covers, drains, patches and tar seams in the road, a steel plate in the sidewalk | `lid`, `valve`, `drain_*`, `patch_*`, `seam_*`, `plate` |
| Cracks in three degrees, six of each, the same on sidewalk, road and alley | the same degrees and count; the worst are holes with a dark bottom and a pale broken edge on the far side | `hairline_*`, `cracked_*`, `broken_*` |
| Alley | dark stone setts | `alley` |
| Square, quiet square, courtyard, precinct | a floor each, in today's colors | `square`, `quiet_square`, `courtyard`, `precinct` |
| Doorstep: sandstone steps with dark fronts, one tile four times | four brownstone steps with dark fronts, the lowest at the sidewalk, one picture for all four tiles | `doorstep` |
| Park: grass alone | a low stone round the lawn, a path of warm gravel in from each side with dark stones across its mouth, a round place in the middle | `path_up`, `_across`, `clearing`, `mouth_*`, `lawn_edge_*` |
| Grass and its tufts | unchanged; the pictures here have today's | |

**Not here, and next in the same step:** the sand, the spoiled calm area, the forest, and the land round the city (sea wall, fence,
mountain, scree). No other step of the plan has them. The pit of earth round a street tree comes with the trees.

## The pictures

| Picture | What it shows |
|---|---|
| `crossing.png`, `crossing-main-road.png` | Two streets crossing, one whole screen at the game's size, with the fronts of `azure-lynx-all-the-fronts-2026-12-19`; today's under it |
| `sidewalks.png` | Corner, curbs and the yellow curbs of her route, twice as large as on the screen |
| `roads.png` | Both widths of road, and the main road |
| `street-ends.png` | A street that ends at another, the four ways it can lie: the only place of a corner with one crossing |
| `marks.png` | Covers, patches, drains, and the cracks and holes from slight to bad, twice as large as on the screen |
| `days.png` | Cracks on road, sidewalk and alley on day 5 (the first with any), day 9 and day 14 (the last). All three degrees are there from the first; what grows is how many tiles have one |
| `last-days.png` | The crossing on the last day |
| `floors.png` | Alley, square, quiet square, courtyard, precinct, doorstep |
| `home.png` | Her door with the doorstep between her front yards, beside the same place in the game of today |
| `park.png` | A park's block with its paths, and its middle at dusk in the last act, the darkest light |
| `what-is-read.png` | Her route's curbs, the amber mark over two walkers and the dark red one over a car |
| `lights.png` | The light of each act, at noon and at dusk, on the main road's red curbs and her route's yellow ones |
| `wide.png` | Two screens wide and three high, at half the size, with the houses left out: whether the eye finds a pattern |

## How it stays calm and without a pattern

- **A floor is a picture of 8 by 8 tiles** (4 by 4 for the small places) **and a tile takes the cell of its place in the city.** So no joint
  between two tiles can fail to meet, and no piece is ever turned. The slabs' joints come back every tile across and every two tiles down,
  which fits both planned streets.
- **A thing the eye would find again is no part of a floor.** Covers, patches, seams, drains and plates are pieces of their own, at most a
  few to a block, at places drawn by lot.
- **Nothing on the ground has the colors or the shape of a mark.** The sidewalk's joints are paler than today's, its speckles fewer.
- **Her route's yellow is as faint as today's**, since it is to be a hint and no line (PLAYTEST-75): the same yellow in the same share, on
  3 pixels of the stone along the road, which is all of today's curbstone. The new stone is wider, 5 pixels and a joint on a street
  running up, and the rest of it stays as it is.
- **Covers lie at one junction in two**, anywhere in its box.

## Told apart

How far two colors are from each other (CIE Lab, the mean of each piece): about 2 is the least the eye sees, 10 is plain.

| | At noon | At dusk in the last act |
|---|---|---|
| A park's path and the sidewalk | 16.9 | 8.9 |
| The doorstep and the precinct | 11.4, and its dark fronts | 5.3 |
| The doorstep and the sidewalk | 10.4, and its dark fronts | 5.5 |

Pixels of a tile that a crack or a hole changes plainly (more than 8 apart), the mean of the six:

| | Hairline, new / today | Crack | Hole |
|---|---|---|---|
| Sidewalk | 22 / 24 | 60 / 69 | 153 / 191 |
| Road | 12 / 13 | 42 / 58 | 145 / 177 |
| Alley | 11 / 10 | 41 / 47 | 145 / 152 |

Each of them is darker than its ground in the mean, on all three grounds. Today some cracks on road and alley are lighter than it.

## What looks weak

- The lowered curbs on the east and west sides of a corner read by their pale pad more than by their slope, which hardly shows from this
  camera. Both slopes have one shade, so that it is a dip and not a box.
- On the sidewalk the pale edge of a hole has nearly the slabs' color, so there the dark alone tells that it is a hole.
- The doorstep's steps are a picture on level ground, as today's are: nobody is drawn higher on the upper ones.
- The quiet square's six-sided stones look a little like scales.
- A dark edge of the curb shows its height on the north sidewalk alone; on the other three sides the curb is a pale band.
- The wear of the crossings' bars is the same on every crossing of a kind. One sees it only when looking for it.

## Choices nobody asked for

- Slabs in place of small bricks; granite curbs; lowered curbs with pads; the waiting bars; longer dashes, half as many; two lines in place
  of three on the main road; setts in the alleys; the six-sided stones.
- **The doorstep in brownstone**, redder than today's sandstone, so that no other floor has its color, and four steps where today's has
  six. The dark line at the bottom is the one the player asked for (PLAYTEST-65).
- Paths of gravel, the dark stones across their mouths, the dark stone round the lawn; a path in from each side and the round place, as the
  arranged block in the plan's pictures has them.
- **A path is 40 pixels wide. The plan sets no width**; 40 is also what the path with the benches has
  (`dappled-gecko-bench-from-the-side-2026-12-19`), and what is left of it beside a bench is worked out there. Any
  other width is as much a pick.
- Which covers and patches there are and how many; a drain at the south or east end of a block.
- Cracks on the curb's tile too, which end under the stone (today a tile with a curb is never cracked), each crack off the middle of its
  tile.

## What putting it into the game needs

- The yellow goes on a strip of its own along the curb; the game tints the whole curbstone layer today.
- The doorstep is one picture of two by two tiles, and a floor takes its cell by its place in the city; today each is one tile.
- Curbs, corners, street ends, gutters, covers and paths are pieces laid over floors by the layout of the streets.

## How it is made

From the commit 00f5cd91d2f466e40ee59b88cca76e8cdcae51ac of `main`, with Blender 5.2.5 and no add-on. In this folder:

```sh
blender --background --factory-startup --threads 8 --python-exit-code 1 --python make.py -- --out renders [--card]
```

`--card` renders on the graphics card, as the files here were. `ground.py` has the camera's measures and the floors, `pieces.py` the rest.
The sheets, from the repository's root:

```sh
tools/svg-preview.sh --scale 1 --scale 4 --out DIR art/buildings/*.svg art/events/posters/*.svg art/props/door.svg art/props/civic_portico.svg
uv run python docs/evidence/sandy-penguin-the-ground-2026-12-19/sheets.py --today DIR
```

`home-today.png` is the middle of `tools/shot.sh home.png 2 --seed 4242 --day 1 --no-save --no-title --no-telemetry --player-view`, cut at
(400, 45) to (1050, 505). Every piece and every sheet was made twice and came out the same to the pixel.

`lay.py` lays both grounds. The people, cars and houses come from the evidence folders `sheets.py` names. The slabs, the corner and the
lowered curbs follow photographs under `docs/reference/`, `intersection-crosswalks-01.jpg` and `street-corner-crosswalk-03.jpg` among them.
