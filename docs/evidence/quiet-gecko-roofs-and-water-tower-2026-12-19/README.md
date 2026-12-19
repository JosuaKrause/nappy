# The roofs of the bigger city and its water tower, modelled in full

Pictures for the entry `docs/todo/2026-12-14-quiet-gecko/` and step M3 of `docs/todo/2026-12-14-sandy-penguin/plan.md` (section 5).

**What the player is shown:** the roofs that belong over the new shops and houses, and everything that stands on them, each beside today's.
The whole of it at the game's size is in `street.png`, `street-later.png` and `street-tower.png`.

**What the player decided** (inbox #2439 in bouncy-llama): the roofs and the things on them go into the game. The small house
of one floor stays bare (**A** in `low-roofs.png`), since a chimney and a skylight would crowd it (**B**). We read that as every roof with only two
rows of tiles, about one roof in three; that reading is ours and open to the player. Most of them are on
houses of one floor, on lots four tiles deep beside an alley or a square. Most of the others are on houses of two floors, on lots six tiles deep;
a few are on houses of four floors, and on hers.

**What is no question:** a house throws one tile of shade on the street, at the player's word ("a one tile diagonal shadow from all
buildings", PLAYTEST-66). `house-shade.png` has the longer one beside it for comparison, as section 3.2 of the plan asks: half as long each
way as the house is high, which is how the people's and the cars' shadows fall.

**Claim.** Every roof, edge and thing here is a model seen by the game's camera, in the light of the new fronts, at the size the plan gives
it. Each shadow is worked out from its model at the size it is drawn.

**Limits.** Nothing here is in the game, in `art/` or on an atlas page. The pictures are put together and not captured from a run. It is
day in all of them.

## The list

What the game draws on roofs today, and what the plan's sizes make of it. A tile is 32 pixels, 25 pixels are a meter. Sizes are the width
and height of the picture in pixels, as the game draws it.

| On the roof | Today | Here | Parts here |
|---|---|---|---|
| The roof's surface | one tile, in the house's color | rolls of roofing felt, mended here and there, in the house's color; the pattern is 16 tiles wide and 8 deep, more than the roof of a house on one block | `surface` |
| Its edges | a light line on each side | stone caps on a low wall; at the front the ledge of the new fronts | `edge_north`, `_south`, `_west`, `_east` |
| Corners round a court | the same lines | the caps turn the corner | `inner_north_west` and three more |
| Joint between two houses | the two lines | each house's own cap, a dark gap between | the edges |
| Burnt roof | the surface blackened, a charred front edge in two pictures | charred felt and caps, and a hole one sees the beams through | `surface_burnt`, `edge_*_burnt`, `hole_burnt` |
| What stands on a burnt roof | the same pictures as on any roof | the chimneys, the skylights, the house over the stairs and the tower burnt; nothing of the rest | `chimney_burnt` and five more |
| Water tower | 40 by 72 | 60 by 118 with its lines, 113 from the feet to the top; a tank of two sections between three hoops | `water_tower` |
| Chimney | none; the plan's picture of four blocks has them | 44 by 48 with three pots, 32 by 44 with two | `chimney`, `chimney_small` |
| Skylight | 56 by 24 | 58 by 36 | `skylight_long` |
| Small skylight, a pyramid | 32 by 28 | 38 by 32 | `skylight_small` |
| House over the stairs | 64 by 69 | 68 by 85, its door as high as a house door | `stair_house` |
| Large cooler | 48 by 40 | 73 by 51 | `air_handler` |
| Cooler | 32 by 40 | 35 by 39 | `condenser` |
| Blower, which turns | 29 by 29, its wheel in two pictures | 38 by 43, the same | `blower_a`, `blower_b` |
| Hooded fan | 21 by 24 | 34 by 36 | `mushroom` |
| Flues | 27 by 32 | 34 by 43 | `flues` |
| Gas pipes | 35 by 27 | 50 by 35 | `pipe_run` |
| Ducts | one picture, cut up; 10 wide | a tile for each way a duct can go on, 13 wide | `duct_01` to `duct_15` |

Roofs that the plan's sizes leave: on a lot as deep as the block, ten tiles, six rows on a house of two floors, four on one of three, two on
one of four and on hers; on a lot of six rows two, over two floors; on one of four rows two, over one floor; on one of three rows, beside a
court inside a block, one. In the plan's 40 cities 1,567 lots have four rows and 468 have six (the plan, 3.3). Of all roofs
31 in 100 have six rows, 31 have four and 37 have two or one (the plan, 3.5). The water tower needs six rows, so it stands on houses of two
floors alone.

**Not here:** the power station's two chimneys and its front, one of a kind, are step M4. The table of the sizes (`CityKit`), the family
under `art/illustrated/` and the game's code follow the player's yes.

## The pictures

| Picture | What it shows |
|---|---|
| `street.png`, `street-later.png` | The two streets of `docs/evidence/azure-lynx-all-the-fronts-2026-12-19/` with these roofs, as large as on the screen |
| `street-tower.png` | A third street, with houses of two floors, since no house of the other two can carry the tower |
| `tower.png`, `tower-large.png` | The water tower on a house of two floors, beside today's |
| `roof.png`, `roof-large.png` | The roof alone: its surface, two houses side by side, one higher than the other, a block with a court in it and one row of roof north and south of that, burnt |
| `things.png`, `things-large.png` | Everything that stands on a roof, under today's |
| `coolers.png` | The two coolers before and after the second review of #2408, at the game's size and three times as large |
| `ducts.png` | Ducts on a workshop, beside today's |
| `burnt-things.png`, `burnt-things-large.png` | What stands on a burnt roof, under today's |
| `low-roofs.png` | A roof of two rows: bare (**A**), and with a chimney and a skylight (**B**) |
| `house-shade.png` | The shade of a house: the one tile it keeps, and the longer one for comparison |

The large ones are three times as large as on the screen.

A roof of four rows, which about a third of the houses have, is shown with what it carries on the left house of `street.png` and the two left ones
of `street-later.png`.

## The shadows

A shadow falls west and south by half the height of what throws it, as the people's and the cars' do here. The tower's reaches 51 pixels
each way. What passes the front edge of a roof falls on the street below, or on the next roof if that is lower, farther down by the height
of the wall. On its way it lies on the whole level top of the front's ledge, the third to the seventh row over the head of the wall.
`renders/parts.json` has each shadow as outlines around the middle of the thing's foot, with the gaps between the tower's legs. Where two shadows lie over each other it gets no darker. The low walls round a roof shade four pixels of it.

## On a burnt roof

Today the game blackens the roof of a burnt house and leaves what stands on it as it was. Here each thing is burnt or is left away:

- **The water tower**, burnt: black staves burnt down unevenly, the roof of sheets fallen into the tank, the hoops slid down.
- **The house over the stairs**, burnt: soot from the door up, the upper half of the door gone, black rafters with a few sheets left.
- **The two skylights**, burnt: the frames bent and sooty, the glass gone but for splinters, black under them.
- **The two chimneys**, burnt: brick stands through a fire, so they have soot on one side and a broken pot.
- **The coolers, the blower, the hooded fan, the flues, the gas pipes and the ducts** are left away.

## What the game has to do with them

- **Begin the felt's pattern at another place for each house**, by whole tiles both ways (`start()` in `sheets.py`), or the same patches come
  back along a street at the same height. No seam has to fit, since walls stand between two houses.
- **Lay what falls over a roof's near edge on the ledge of the front too.** The ledge is a part of the front and is drawn over the roof;
  today the shade ends with the roof's tiles.
- **Leave the things named above away on a burnt roof**, and take the burnt pictures of the others.

## What nobody asked for

- **The roof's color** is the house's, as today, drained by 42 parts in 100 toward the gray of old felt; pure, it shines beside the new walls.
- **Two chimneys**, of red brick on every house, and their number of pots.
- **What one sees through the skylights:** stairs under the long one, shelves of books under the small one, each with a lamp on.
- **The house over the stairs** is one door wide, with a lamp and a bucket; today's is broader than high, with a shutter beside its door.
- **The large cooler** has its two fans on top and a duct at its side. **The gas pipes** are yellow with a red wheel.
- **The hole** in the burnt roof, the **burnt versions** of six things, and that the others are left away there.
- **The hooded fan** is the kind on the roof of `docs/reference/firefighters-on-roof-01.jpg`: a wide flat hood, a dark slot with ribs under it,
  a low drum on top.
- **The coolers** follow the three at the right edge of `docs/reference/rooftop-vents-fire-escape-01.jpg`: a pale top round a dark well
  with a small pale hub in it, and sides darker than the top. Their slats with the dark between them, the line of shade under the lid and
  the blades that only just show are made up.
- **All but the tower at true size**, so a cooler stays as small as today's while the stair house grows.

## What looks weak

- The roof of one row has 15 rows of pixels between its walls: three where the felt turns up at the far one, four in that wall's shade, eight
  lit. Nothing stands on it, and from a distance it is mostly its walls.
- The burnt chimneys look dirty more than burnt.
- The bend in the burnt skylights' frames hardly shows at the game's size; the black under them and the splinters do.
- The small skylight looks more like a glass box than a pyramid.
- The blades in the coolers' fans hardly show at the game's size; what one sees is a dark round hole with a light dot in it.
- On a roof of two rows a chimney's pots reach the far wall, and its foot stands against the front one.

## Make them again

Made on the branch of pull request #2408 (`refs/pull/2408/head`), from main at 7d22f1bd896b13b290c66024de5a4f43a5fe1441, with Blender
5.2.5 LTS, with no window. The pages with house fronts on them are drawn with the fronts of pull request #2424
(`refs/pull/2424/head`), whose ground floor windows all have bars; `low-roofs.png` has the bars round its
cooling machine as they are after inbox #2437, and `street.png` the fire escape at the window sills with its ladder to the roof
(inbox #2448). From the root of the repository:

```bash
here=docs/evidence/quiet-gecko-roofs-and-water-tower-2026-12-19
tools/svg-preview.sh --scale 1 --scale 4 --out /tmp/today \
    art/buildings/*.svg art/props/industrial_vent*.svg art/events/posters/*.svg art/props/door.svg art/props/civic_portico.svg
blender --background --factory-startup --threads 8 --python-exit-code 1 --python $here/make.py -- --out $here/renders --card --samples 24
uv run python $here/sheets.py --today /tmp/today
mkdir /tmp/before && git archive 15c7e833bf35feb94e8b899d993a25eb596d12ae $here/renders | tar -x -C /tmp/before
uv run python $here/sheets.py --today /tmp/today --before /tmp/before/$here/renders
```

`--card` renders on an NVIDIA card through CUDA; without it the processor does. `--only NAME ...` makes some parts or pages alone.

- `make.py` is the list of the parts, `roof.py` has the surface and the edges, `things.py` what stands on them and `burnt.py` what a fire
  leaves of it.
- `bench.py` cuts a thing out of its roof and works out its shadow. The camera, the light and the lines are `drawing.py` of
  `docs/evidence/azure-lynx-one-shop-one-door-2026-12-15/`, unchanged.
- `sheets.py` puts the pictures together, with the fronts and the streets of `docs/evidence/azure-lynx-all-the-fronts-2026-12-19/`.
