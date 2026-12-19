# The bigger city's ground, modelled in full

Pictures for step M2, "the ground", of the plan `docs/todo/2026-12-14-sandy-penguin/plan.md`: the sidewalks, the curbs, the roads with their
lines and crossings, the alleys, the squares and a park's paths, each beside what the game draws today.

**What the player is asked:** is this the ground of the bigger city, and is anything on it too loud or too plain? Start with `crossing.png`,
one whole screen. Two things on it are new to the city and can go if they are not wanted: the lowered curbs with a pale pad at each
corner, and the white bar where a car waits before a crossing.

**Claim.** Every piece is a model rendered under the game's camera and light, and the pieces join into whole streets of both planned widths.
**Limits.** Nothing here is in the game, in `art/` or on an atlas page. The pictures are put together and not captured from a run: today's
ground is laid from the game's own layers by its own table (`assets/ground_layers.json`), by `lay.py` and not by the game. The light of an
act and of dusk is the game's tint laid over the whole picture.

## The list

Every tile and layer the ground has today, and what is made of it. A tile is 32 pixels. A street running up the screen has a road of 3 tiles
and one running across of 2, where today both have 2; a sidewalk has 2 tiles everywhere.

| Today | Here | Pieces in `renders/` |
|---|---|---|
| Sidewalk: a bond of small bricks, one tile | cast slabs of one tile's width, in a picture of 8 by 8 tiles | `sidewalk` |
| Curbstone, one overlay turned four ways | a granite stone to a tile; its side shows where one looks at it, on the north sidewalk | `curb_n`, `_s`, `_e`, `_w` |
| Red edge of the main road | the same stone painted red, on the streets that run up, as the plan has the main road | `curb_main_e`, `_w` |
| A block's corner: no curb at all | a rounded curb with a lowered curb on both sides | `corner_nw`, `_ne`, `_sw`, `_se`; `ramp_*` for a corner with one crossing |
| Asphalt, one tile | 8 by 8 tiles, with darker dirt along the curbs | `asphalt`, `gutter_*` |
| Yellow dashes | a dash to two tiles; on 3 tiles of road it lies in the middle tile | `line_across`, `line_up` |
| Main road's three yellow lines | two lines, in the middle tile | `line_main` |
| Crossing: pale bars | four wider bars on either width of road, short of both curbs | `crossing_across`, `crossing_up` |
| Main road's crossing: two dotted lines | the same, on all four arms | `crossing_main_across`, `_up` |
| none | the bar where a car waits, on the driver's half, in the 8 pixels the cars leave free | `stop_north`, `_south`, `_east`, `_west` |
| none | manhole and valve covers, drains, patches and tar seams in the road, a steel plate in the sidewalk | `lid`, `valve`, `drain_*`, `patch_*`, `seam_*`, `plate` |
| Cracks in three degrees, six of each, the same on sidewalk, road and alley | the same degrees and count | `hairline_*`, `cracked_*`, `broken_*` |
| Alley | dark stone setts | `alley` |
| Square, quiet square, courtyard, precinct, doorstep | a floor each, in today's colors | `square`, `quiet_square`, `courtyard`, `precinct`, `doorstep` |
| Park: grass alone | a low stone round the lawn, a gravel path in from each side, a round place in the middle | `path_up`, `_across`, `clearing`, `lawn_edge_*` |
| Grass and its tufts | unchanged; the pictures here have today's | |

**Not here**, since the plan's step does not give them to this family: the sand, the spoiled calm area, the forest, and the land round the
city (sea wall, fence, mountain, scree). The pit of earth round a street tree comes with the trees.

## The pictures

| Picture | What it shows |
|---|---|
| `crossing.png`, `crossing-main-road.png` | Two streets crossing, one whole screen at the game's size, with the fronts of `azure-lynx-all-the-fronts-2026-12-19`; today's under it |
| `sidewalks.png` | Corner, curbs and the yellow curbs of her route, twice as large as on the screen |
| `roads.png` | Both widths of road, and the main road |
| `marks.png` | Covers, patches, drains and cracks, twice as large as on the screen |
| `last-days.png` | The crossing when the city has come down all the way |
| `floors.png` | Alley, square, quiet square, courtyard, precinct, doorstep |
| `park.png` | A park's block with its paths |
| `what-is-read.png` | Her route's curbs, the amber mark over two walkers and the dark red one over a car |
| `lights.png` | The light of each act, at noon and at dusk |
| `wide.png` | Two screens wide and three high, at half the size, with the houses left out: whether the eye finds a pattern |

## How it stays calm and without a pattern

- **A floor is a picture of 8 by 8 tiles** (4 by 4 for the small places) **and a tile takes the cell of its place in the city.** So no joint
  between two tiles can fail to meet, and no piece is ever turned. The slabs' joints come back every tile across and every two tiles down,
  which fits both planned streets.
- **A thing the eye would find again is no part of a floor.** Covers, patches, seams, drains and plates are pieces of their own, at most a
  few to a block, at places drawn by lot.
- **Nothing on the ground has the colors or the shape of a mark.** The sidewalk's joints are paler than today's, its speckles fewer.
- **The curb is one piece with nothing but the stone and its joints in it**, so that the yellow of her route can be mixed into it as today.

## What looks weak

- The gravel of the paths has nearly the sidewalk's color. Between lawns it reads; where a path meets the sidewalk the two run together.
- A path is 48 pixels wide between its rims, where the one drawn with the benches (`dappled-gecko-bench-from-the-side-2026-12-19`) is 40, a
  stand-in of the same color. The benches stand beside either.
- The quiet square's six-sided stones look a little like scales.
- A dark edge of the curb shows its height on the north sidewalk alone; on the other three sides the curb is a pale band.
- The wear of the crossings' bars is the same on every crossing of a kind. One sees it only when looking for it.
- The doorstep is a plain floor of sandstone, where today's has dark steps: the steps of a house are part of the new fronts' doors.

## Choices nobody asked for

Slabs in place of small bricks; granite curbs; lowered curbs with pads; the waiting bars; longer dashes, half as many; two lines in place of
three on the main road; setts in the alleys; the six-sided stones; gravel paths, a path in from each side and the round place, as the
arranged block in the plan's pictures has them; which covers and patches there are and how many; a drain at the south or east end of a
block; cracks on the curb's tile too, which end under the stone (today a tile with a curb is never cracked), each crack off the middle of
its tile. The holes of the last days are browner and have less green in them than today's.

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

`lay.py` lays both grounds. The people, cars and houses come from the evidence folders `sheets.py` names. The slabs, the corner and the
lowered curbs follow photographs under `docs/reference/`, `intersection-crosswalks-01.jpg` and `street-corner-crosswalk-03.jpg` among them.
