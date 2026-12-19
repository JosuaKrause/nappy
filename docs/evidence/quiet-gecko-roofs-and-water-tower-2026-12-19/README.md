# The roofs of the bigger city and its water tower, modelled in full

Pictures for the entry `docs/todo/2026-12-14-quiet-gecko/` and step M3 of `docs/todo/2026-12-14-sandy-penguin/plan.md` (section 5).

**What the player is shown:** the roofs that belong over the new shops and houses, and everything that stands on them, each beside today's.
The whole of it at the game's size is in `street.png`, `street-later.png` and `street-tower.png`.

**What the player is asked:**

1. Do these roofs and the things on them go into the game? Any one of them can be turned down alone.
2. A roof with only two rows of tiles: **A** bare, or **B** with a chimney and a skylight? (`low-roofs.png`)
3. The shade a house throws on the street: **A** one tile, as in the game, or **B** as long as the house is high? (`house-shade.png`)

**Claim.** Every roof, edge and thing here is a model seen by the game's camera, in the light of the new fronts, at the size the plan gives
it. Each shadow is worked out from its model at the size it is drawn.

**Limits.** Nothing here is in the game, in `art/` or on an atlas page. The pictures are put together and not captured from a run. It is
day in all of them.

## The list

What the game draws on roofs today, and what the plan's sizes make of it. A tile is 32 pixels, 25 pixels are a meter. Sizes are the width
and height of the picture in pixels, as the game draws it.

| On the roof | Today | Here | Parts here |
|---|---|---|---|
| The roof's surface | one tile, in the house's color | rolls of roofing felt, mended here and there, that repeat every eight tiles, in the house's color | `surface` |
| Its edges | a light line on each side | stone caps on a low wall; at the front the ledge of the new fronts | `edge_north`, `_south`, `_west`, `_east` |
| Corners round a court | the same lines | the caps turn the corner | `inner_north_west` and three more |
| Joint between two houses | the two lines | each house's own cap, a dark gap between | the edges |
| Burnt roof | the surface blackened, a charred front edge in two pictures | charred felt and caps, and a hole one sees the beams through | `surface_burnt`, `edge_*_burnt`, `hole_burnt` |
| Water tower | 40 by 72 | 60 by 118 with its lines, 113 from the feet to the top; a tank of two sections between three hoops | `water_tower` |
| Chimney | none; the plan's picture of four blocks has them | 44 by 48 with three pots, 32 by 44 with two | `chimney`, `chimney_small` |
| Skylight | 56 by 24 | 58 by 36 | `skylight_long` |
| Small skylight, a pyramid | 32 by 28 | 38 by 32 | `skylight_small` |
| House over the stairs | 64 by 69 | 68 by 85, its door as high as a house door | `stair_house` |
| Large cooler | 48 by 40 | 73 by 51 | `air_handler` |
| Cooler | 32 by 40 | 35 by 39 | `condenser` |
| Blower, which turns | 29 by 29, its wheel in two pictures | 38 by 43, the same | `blower_a`, `blower_b` |
| Hooded fan | 21 by 24 | 30 by 35 | `mushroom` |
| Flues | 27 by 32 | 34 by 43 | `flues` |
| Gas pipes | 35 by 27 | 50 by 35 | `pipe_run` |
| Ducts | one picture, cut up; 10 wide | a tile for each way a duct can go on, 13 wide | `duct_01` to `duct_15` |

Roofs that the plan's sizes leave, on a block ten tiles deep: six rows on a house of two floors, four on one of three, two on one of four
and on hers, one on the low houses beside a court. The water tower needs six rows, so it stands on houses of two floors alone.

**Not here:** the power station's two chimneys and its front, one of a kind, are step M4. The table of the sizes (`CityKit`), the family
under `art/illustrated/` and the game's code follow the player's yes.

## The pictures

| Picture | What it shows |
|---|---|
| `street.png`, `street-later.png` | The two streets of `docs/evidence/azure-lynx-all-the-fronts-2026-12-19/` with these roofs, as large as on the screen |
| `street-tower.png` | A third street, with houses of two floors, since no house of the other two can carry the tower |
| `tower.png`, `tower-large.png` | The water tower on a house of two floors, beside today's |
| `roof.png`, `roof-large.png` | The roof alone: its surface, two houses side by side, one higher than the other, one row, round a court, burnt |
| `things.png`, `things-large.png` | Everything that stands on a roof, under today's |
| `ducts.png` | Ducts on a workshop, beside today's |
| `burnt-things.png` | What can stand on a burnt roof |
| `low-roofs.png` | Question 2 |
| `house-shade.png` | Question 3 |

The large ones are three times as large as on the screen.

A roof of four rows, which is what most houses have, is shown with what it carries on the left house of `street.png` and the two left ones
of `street-later.png`.

## The shadows

A shadow falls west and south by half the height of what throws it, as the people's and the cars' do here. The tower's reaches 51 pixels
each way. What passes the front edge of a roof falls on the street below, or on the next roof if that is lower, farther down by the height
of the wall. `renders/parts.json` has each shadow as outlines around the middle of the thing's foot, with the gaps between the tower's
legs. Where two shadows lie over each other it gets no darker. The low walls round a roof shade four pixels of it.

## What nobody asked for

- **The roof's color** is the house's, as today, drained by 42 parts in 100 toward the gray of old felt; pure, it shines beside the new walls.
- **Two chimneys**, of red brick on every house, and their number of pots.
- **What one sees through the skylights:** stairs under the long one, shelves of books under the small one, each with a lamp on.
- **The house over the stairs** is one door wide, with a lamp and a bucket; today's is broader than high, with a shutter beside its door.
- **The large cooler** has its two fans on top and a duct at its side. **The gas pipes** are yellow with a red wheel.
- **The hole** in the burnt roof, and **burnt versions** of six things.
- **All but the tower at true size**, so a cooler stays as small as today's while the stair house grows.

## What looks weak

- The fans of the two coolers are dark spots on gray: one reads a fan at the game's size, not its blades.
- The hooded fan reads as a gray ball or a lamp.
- On a burnt roof the tower, the stair house and the glass frames look dirty and not burnt.
- The felt's patches are faint squares, and since the surface repeats every eight tiles, the same ones return on a long row of roofs.
- The roof of one row is a strip of 10 pixels between its walls, most of it in shade.
- On a roof of two rows a chimney's pots reach the far wall, and its foot stands against the front one.

## Make them again

Made on the branch of pull request #PRNUM (`refs/pull/PRNUM/head`), from main at 7d22f1bd896b13b290c66024de5a4f43a5fe1441, with Blender
5.2.5 LTS, with no window. From the root of the repository:

```bash
here=docs/evidence/quiet-gecko-roofs-and-water-tower-2026-12-19
tools/svg-preview.sh --scale 1 --scale 4 --out /tmp/today \
    art/buildings/*.svg art/props/industrial_vent*.svg art/events/posters/*.svg art/props/door.svg art/props/civic_portico.svg
blender --background --factory-startup --threads 8 --python-exit-code 1 --python $here/make.py -- --out $here/renders --card --samples 24
uv run python $here/sheets.py --today /tmp/today
```

`--card` renders on an NVIDIA card through CUDA; without it the processor does. `--only NAME ...` makes some parts or pages alone.

- `make.py` is the list of the parts, `roof.py` has the surface and the edges, `things.py` what stands on them.
- `bench.py` cuts a thing out of its roof and works out its shadow. The camera, the light and the lines are `drawing.py` of
  `docs/evidence/azure-lynx-one-shop-one-door-2026-12-15/`, unchanged.
- `sheets.py` puts the pictures together, with the fronts and the streets of `docs/evidence/azure-lynx-all-the-fronts-2026-12-19/`.
