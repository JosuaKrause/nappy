# The bigger city's ground, modelled in full

Pictures for step M2, "the ground", of the plan `docs/todo/2026-12-14-sandy-penguin/plan.md`, at the street sizes the player chose
(inbox #2425 and #2427 in speckled-marmot, and "the cross looks good now", inbox #2434 in bouncy-llama): the sidewalks, the curbs, the roads with their lines and crossings, the alleys, the squares and a park's paths. Her home's front is here too,
made as one model, since the steps up to her door are ground she walks on (inbox #2451).

**The sizes, in pixels of the game.** A street running up the screen has sidewalks of 80 and a road of 128; a street running across has
sidewalks of 72 and a road of 96. A block between streets is 320 by 320. Today every sidewalk and every road is 64, and a block is 256.

**What the player is asked:** is this the ground of the bigger city, and is anything on it too loud or too plain? Start with
`four-blocks.webp`, then `screen-lower.png`, which is what the screen shows while she walks on the lower sidewalk of a street: there the
wide streets push the houses over the street out of view. Two things are new to the city and can go if they are not wanted: the lowered
curbs with a pale pad at each corner, and the white bar where a car waits before a crossing. The review item is
`docs/review/2026-12-14-sandy-penguin.md`. Three more are in pictures of their own: the two ways of the steps and the two of the garden
(`her-front-tries.png`), and what an alley is paved with (`alley-tries.png`).

**Claim.** Every piece is a model rendered under the game's camera and light, and the pieces join into whole streets of the chosen sizes.
**Limits.** Nothing here is in the game, in `art/` or on an atlas page. The pictures are put together and not captured from a run: where
a tree, a car or a person stands is picked by hand, the buttons and bars on the screen's edge are left out, and shadows are laid in one, so
none is darker where two meet, as they are in the game. Today's ground is laid from the game's own layers by its own table
(`assets/ground_layers.json`), by `lay.py` and not by the game. The light of an act and of dusk is the game's tint laid over the whole
picture. One part of one picture is from a run: the lowest of `home.png` (`home-today.png`, day 1 of the city 4242).

## The list

Every tile and layer the ground has today, and what is made of it. What lies along a street is cut into lengths of 32 pixels, `_a`, `_b` and
on, that go on into each other.

| Today | Here | Pieces in `renders/` |
|---|---|---|
| Sidewalk: a bond of small bricks, one tile | cast slabs of 32 by 20, in a picture of 256 by 320 | `sidewalk` |
| Curbstone, one overlay turned four ways | a granite stone to a length; its side shows where one looks at it, on the north sidewalk | `curb_n`, `_s`, `_e`, `_w` |
| Red edge of the main road | the same stone painted red, on the streets that run up, as the plan has the main road, and round its corners | `curb_main_e`, `_w` |
| A block's corner: no curb at all | a rounded curb with a lowered curb on both sides, one picture of 80 by 72 | `corner_*`, `corner_main_*`; `ramp_*`, `ramp_main_*` for a corner with one crossing, where a street ends at another |
| Asphalt, one tile | a picture of 256 by 256, with darker dirt along the curbs | `asphalt`, `gutter_*` |
| Yellow dashes | a dash of about 32 and a gap as long, in the middle of either road | `line_across`, `line_up` |
| Main road's three yellow lines | two lines, in the road's middle | `line_main` |
| Crossing: pale bars | wider bars at the same distances, six over a road of 96 and five over one of 128, worn in two ways | `crossing_across_*`, `crossing_up_*` |
| Main road's crossing: two dotted lines | the same, on all four arms | `crossing_main_across`, `_up` |
| none | the bar where a car waits, on the driver's half of the road | `stop_north`, `_south`, `_east`, `_west` |
| none | manhole and valve covers, drains, patches and tar seams in the road, a steel plate in the sidewalk | `lid`, `valve`, `drain_*`, `patch_*`, `seam_*`, `plate` |
| Cracks in three degrees, six of each, the same on sidewalk, road and alley | the same degrees and count; the worst are holes with a dark bottom and a pale broken edge on the far side | `hairline_*`, `cracked_*`, `broken_*` |
| Alley | pale worn cobbles with dark dirt between them, moss in places | `alley`; not taken: `alley_brick`, `alley_concrete`; what it was before: `alley_before` |
| Square, quiet square, courtyard, precinct | a floor each, in today's colors | `square`, `quiet_square`, `courtyard`, `precinct` |
| Doorstep: sandstone steps with dark fronts, one tile four times | six brownstone steps with noses and dark fronts, the lowest at the sidewalk, hollow in the middle, the last a landing; one picture of 64 by 64 | `her_steps` |
| Front yards: two low houses of one tile | a small garden on both sides of the steps, with the steps' stone sides and the foot of the house behind it | `her_garden_west`, `her_garden_east` |
| Her door: shut, open, sealed after the raid, sealed and open | the door of the fronts' folder, rendered again where it stands | `her_door_shut`, `_open`, `_sealed`, `_sealed_open` |
| Park: grass alone | a low stone round the lawn, a path of warm gravel in from each side with dark stones across its mouth, a round place in the middle | `path_up`, `_across`, `clearing`, `mouth_*`, `lawn_edge_*` |
| Grass and its tufts | unchanged; the pictures here have today's | |

**Not here, and next in the same step:** the sand, the spoiled calm area, the forest, and the land round the city (sea wall, fence,
mountain, scree). No other step of the plan has them. The pit of earth round a street tree comes with the trees.

## The pictures

| Picture | What it shows |
|---|---|
| `four-blocks.webp` | Four blocks round a crossing, as large as on the screen: houses, a park, the delivery van parked on a street each way, the mail truck, a taxi and cars, trees, lamps, a mailbox, a hydrant, and her |
| `screen-lower.png` | Exactly what the screen shows (640 by 360 pixels of the game, twice as large) while she walks to the right on the lower sidewalk. The view is 46 pixels ahead of her. The outer 24 of the upper sidewalk's 72 are off the top, with every front over it |
| `screen-upper.png` | The same street with her on the upper sidewalk. The van ahead leaves no way past it; the alley beside her is a way round |
| `crossing.png`, `crossing-main-road.png` | Two streets crossing, one whole screen, and the main road with its lights; today's under each |
| `sidewalks.png` | Corners, curbs and the yellow curbs of her route, three times as large as in the game; on the screen it is twice |
| `roads.png` | Both widths of road, and the main road |
| `street-ends.png` | A street that ends at another, the four ways it can lie: the only place of a corner with one crossing |
| `marks.png` | Covers, patches, drains, and the cracks and holes from slight to bad, twice as large as on the screen |
| `days.png` | Cracks on road, sidewalk and alley on day 5 (the first with any), day 9 and day 14 (the last). All three degrees are there from the first; what grows is how many tiles have one |
| `last-days.png` | The crossing on the last day |
| `floors.png` | Alley, square, quiet square, courtyard, precinct |
| `alley-tries.png` | An alley's mouth with the sidewalk and the road before it, in the middle of the city's fall (cracks, a hole, a chalk mark, a walker): the dark setts it had, pale cobbles, old brick, and concrete with a gutter; at noon, and at dusk in the last act |
| `home.png` | Her door with her steps and gardens, the same place before they were one model (`home-before.png`), and in the game of today |
| `her-front.png` | The one render her front is cut from, four times finer than the game, and its four pieces three times as large as in the game |
| `her-front-tries.png` | Two ways of the steps and two of the garden, as large as on the screen, with her on the steps and before them |
| `park.png` | A park's block with its paths, and its middle at dusk in the last act, the darkest light |
| `what-is-read.png` | Her route's curbs, the amber mark over two walkers and the dark red one over a car |
| `lights.png` | The light of each act, at noon and at dusk, on the main road's red curbs and her route's yellow ones |
| `wide.png` | Two screens wide and three high, at half the size, with the houses left out, beside today's: whether the eye finds a pattern |

## Her front, one model

`front.py` builds the wall's foot, the door, the steps, both gardens and the sidewalk before them in one scene. It is lit once, and the pieces
are cut out of that light, so a bush throws its shade on the wall behind it and on the steps' side. Laid back together they are the render
they were cut from: of the 46,000 pixels of the front and the wall over it, the three rows where the wall meets its foot left out, 12 are off by more than a
tenth of all light, the worst by 31 of 255.

- **The height is worked out, not picked.** The house stands back by 64 rows of the picture. Its floor is six steps of 18 cm over the
  garden, 1.08 m, and the rest of the 64 rows is ground, 2.7 m of it. So the steps are as high as the door's sill, and the wall over them
  is the one every house has.
- **The steps** follow the stoops of New York's brownstone houses, from what is commonly known of them and from no photograph: no picture
  under `docs/reference/` shows one. Treads of 32 cm, each with a nose that stands out over a dark front; a hollow where everyone walks; a
  landing of two flags before the door; stout sides with a coping that climbs with them, a square post with a ball at the foot and a block
  where the landing begins.
- **The western garden** has a gate in the fence beside the steps. Flat stones lead from it past a small dogwood to a bench under the window.
- **The eastern garden** is the one with the work in it: a gate in its side, flat stones to the sloped doors of the cellar, a barrel under
  the rain pipe with a watering can beside it, and a hydrangea at the steps.
- **What makes them one garden** is the same low stone and iron fence, the same bed of round box and small flowers behind it, the same ivy
  on the ground and the same foot of the house with a barred cellar window. The flowers are white, pink, lilac and blue, and none has the
  color of a mark.
- **No hedge.** The fence says where the sidewalk ends; a hedge behind it would say it again and hide the garden.

**Taken: stone sides, and the fence.** The stone sides say from afar that a way goes up between them; the iron rail (steps B) is two thin
upright lines from this camera, and reads as two poles. The fence says that nobody walks there, with the garden seen through it; the open
garden (garden B) is calmer, but its clipped edge is a hedge again and its stone has nearly the sidewalk's color.

## How it stays calm and without a pattern

- **A floor is a picture of 256 by 256 pixels** (the sidewalk's 256 by 320, the small places' 128 by 128) **and is laid by its place in
  the city, in pixels.** So it runs on over every tile's edge, whatever the tile's size, and no piece is ever turned or stretched.
- **The slabs are 20 pixels deep** because 560, a street across with its block, is 28 of them, and 608, a street up with its block, is 19
  times 32. So the joints lie at the same places of every street, and one falls just behind the curb of the upper sidewalk.
- **A thing the eye would find again is no part of a floor.** Covers, patches, seams, drains and plates are pieces of their own, at most a
  few to a block, at places drawn by lot.
- **Nothing on the ground has the colors or the shape of a mark.** The sidewalk's joints are paler than today's, its speckles fewer.
- **Her route's yellow is as faint as today's**, since it is to be a hint and no line (PLAYTEST-75): the same yellow in the same share, on
  3 pixels of the stone along the road, which is all of today's curbstone. The new stone is wider, 5 pixels and a joint on a street
  running up, and the rest of it stays as it is.
- **Covers lie at one junction in two**, on any tile of its box.

## Told apart

How far two colors are from each other (CIE Lab, the mean of each piece): about 2 is the least the eye sees, 10 is plain.

| | At noon | At dusk in the last act |
|---|---|---|
| A park's path and the sidewalk | 16.9 | 8.9 |
| Her steps and the precinct | 14.1, and their dark fronts | 6.6 |
| Her steps and the sidewalk | 11.5, and their dark fronts | 5.9 |
| **An alley and the road** | **18.0** | **8.4** |
| An alley and the sidewalk | 12.6 | 6.1 |
| An alley and the square, the quiet square | 10.6, 11.5 | 4.9, 5.8 |

The alley's way to the road and the sidewalk, for every paving tried. The lightness alone is in brackets, plus for lighter than the road or
the sidewalk:

| Paving | To the road, noon | To the road, dusk | To the sidewalk, noon | To the sidewalk, dusk |
|---|---|---|---|---|
| Today's, in the game | 3.0 (-3.0) | | 32.7 (-29.8) | |
| Dark setts, before | 2.5 (-2.3) | 1.1 (-1.1) | 32.0 (-28.4) | 15.0 (-14.2) |
| **A: pale cobbles** | **18.0 (+16.3)** | **8.4 (+8.2)** | 12.6 (-9.7) | 6.1 (-4.8) |
| B: old brick | 17.9 (+12.5) | 8.6 (+6.3) | 14.4 (-13.5) | 6.8 (-6.7) |
| C: concrete with a gutter | 15.6 (+14.3) | 7.3 (+7.2) | 15.1 (-11.7) | 7.2 (-5.9) |

**Taken: the cobbles.** They are the farthest from the road in lightness, and their small round stones with dark dirt between them are
nothing like the sidewalk's large slabs or a crossing's bars. The brick is as far in color, but between two houses it reads as a third
wall. The concrete has the sidewalk's large slabs, and its gutter has to be turned with the alley. Worn stones of this kind between sidewalk and
road are in `docs/reference/hydrant-missing-caps-bollards-cobbles-01.jpg`.

Pixels of a tile that a crack or a hole changes plainly (more than 8 apart), the mean of the six:

| | Hairline, new / today | Crack | Hole |
|---|---|---|---|
| Sidewalk | 22 / 24 | 60 / 69 | 153 / 191 |
| Road | 12 / 13 | 42 / 58 | 145 / 177 |
| Alley | 20 / 10 | 56 / 47 | 148 / 152 |

Each of them is darker than its ground in the mean, on all three grounds. Today some cracks on road and alley are lighter than it.

## What looks weak

- **From the lower sidewalk of a street running across she does not see the houses on the other side**, only half of a van parked there. What
  stands under its sidewalk is mostly roofs.
- The lowered curbs on the east and west sides of a corner read by their pale pad more than by their slope, which hardly shows from this
  camera. Both slopes have one shade, so that it is a dip and not a box.
- On a street running up, the row of slabs at the curb is a strip of 8 to 9 pixels, since 80 is two and a half slabs.
- On the sidewalk the pale edge of a hole has nearly the slabs' color, so there the dark alone tells that it is a hole.
- Her steps are a picture on level ground, as today's are: nobody is drawn higher on the upper ones.
- **The sides of her steps are two upright bands** from this camera, which looks along them; only the coping's joints, the post and the
  block at the landing tell that they climb.
- The house's shade lies over most of both gardens, so they are darker than the park's lawn, and the bench is dim.
- A street tree before her house hides the corner of a garden. Where it stands is picked by hand.
- The fence's shadow on the sidewalk is a row of fine strokes.
- The cobbles are the busiest floor: a stone is 8 by 6 pixels, and each has a shade of its own. The chalk mark of the resistance stands out
  less on them than on the dark setts: 45 lighter than its ground, where it was 64.
- The quiet square's six-sided stones look a little like scales.
- A dark edge of the curb shows its height on the north sidewalk alone; on the other three sides the curb is a pale band.

## Choices nobody asked for

- Slabs in place of small bricks; granite curbs; lowered curbs with pads; the waiting bars; longer dashes, half as many; five and six bars on a crossing, each worn in two ways; two lines in place
  of three on the main road; cobbles in the alleys; the six-sided stones.
- **The steps in brownstone**, redder than today's sandstone, so that no other floor has their color. The dark line at the bottom is
  the one the player asked for (PLAYTEST-65).
- **What grows and stands in the gardens**: the dogwood, the hydrangeas, the bench, the cellar's doors, the rain barrel; and a house on a
  foot of brownstone blocks behind them.
- **The gardens throw their own shadow** on the sidewalk, as a tree or a lamp does, and no longer a building's whole tile.
- Paths of gravel, the dark stones across their mouths, the dark stone round the lawn; a path in from each side and the round place, as the
  arranged block in the plan's pictures has them.
- **A path is 40 pixels wide. The plan sets no width**; 40 is also what the path with the benches has
  (`dappled-gecko-bench-from-the-side-2026-12-19`), and what is left of it beside a bench is worked out there. Any
  other width is as much a pick.
- Which covers and patches there are and how many; a drain at the south or east end of a block.
- **Vehicles in the pictures.** A parked one faces the way the lane beside it drives. On a street running up it is in the middle of the
  sidewalk, the van with 12 pixels free on either side and the mail truck with 13; on a street running across 27 are free behind it and 10
  before it. She needs 28, so nobody passes. `town.py` stops if one leaves more, or if a car is out of the middle of its half.
- **What stands on the sidewalk keeps off the ways in.** No parked vehicle, tree, lamp, bin, mailbox or hydrant stands before a door, an alley
  or a way into the park; `town.py` stops if one does. Street trees stand at the curb.
- A mark of one tile (a crack, a cover, a plate) lies on the middle of its tile, as large as it is, where the tile is deeper than 32.
- **Which tiles crack.** The tile with the curb does, and the crack ends under the stone; today a sidewalk's tile with a curb on it never
  cracks. The four tiles of a corner never do, since the lowered curbs fill them; today they crack like any sidewalk. On a road the
  tile with the line stays whole, as today, so the road of a street running up cracks in its two outer tiles, but for the first and the last
  of a block, and that of a street running across, which has the line between its two tiles, does not crack at all. Today no road cracks
  but in the middle of a junction, which cracks here too. Each crack lies off the middle of its tile.

## What putting it into the game needs

- A floor is laid by its place in pixels and no longer by its tile's number. The tiles of a street are 40, 44, 36 and 48 deep; where one
  runs over the edge of the floor's picture it is drawn in two parts, or four.
- What lies along a street has lengths of 32 and is laid on its band's line, not on a tile's edge: curbs 8 deep inside the sidewalk, dirt 8
  deep inside the road, the line 12 wide on the road's middle. The length is chosen by the tile's number along the block: in twos for curbs
  and lines, in fours for the dirt.
- Corners and crossings are one picture each: a corner 80 by 72, a crossing 80 by 96 or 128 by 72. Where a street ends, the curb goes on
  over its mouth in three lengths or four.
- The waiting bar is half as long as its road is wide: 64 on a street running up, 48 on one running across.
- The yellow goes on a strip of its own along the curb, 3 pixels on the side of the road; the game tints the whole curbstone layer today.
- **Her front**, all of it in the place it has today: the steps on two tiles by two, a garden of four by two on each side. `renders/front.json`
  has where each piece stands (`foot`, its ground point in its picture) and the shadow.
  - `her_steps`, 64 by 64: ground, one picture where today one tile lies four times. She stands on it, anywhere on its 64 pixels of width.
  - `her_garden_west` and `her_garden_east`, 132 by 120 each: one picture a side, standing on the sidewalk's edge (row 0 of the
    street) and sorted there. So each covers her where its stone side or its tree is before her on the steps, and she covers it from the
    sidewalk. The house's end of the steps' sides, the tree's crown and the bushes' shade go up to 52 pixels over the garden's lot; that shade is
    black of so much strength, and goes over a wall of any color.
  - The body stays as it is today: the garden's whole lot, 128 by 64, the stone side of the steps in it. The gates do not open, and nothing is walked on.
  - `her_door_*`, 64 by 94, on the wall's foot: the four states of the fronts' folder, in this light.
  - **The house's shade is in the steps and the gardens already**, so the game's own tile shade stays off these ten by two tiles; and a garden
    is no building, so it shades no tile of the sidewalk. Its shadow is `shadow` in `front.json`, outlines and their gaps in
    pixels from the house's south-west corner, falling west and south by half the height, with the part on the front itself left out.
  - The rain pipes at the house's ends go on down into the gardens, at 4 pixels from either end.
- A mark of one tile keeps its size on a deeper tile and is not stretched.
- `GroundTiles._cracked()` has to know the tiles that stay whole here: a corner's four, and on a road the tiles with the line or beside it.
  It also has to let the curb's tile crack. Under "Choices nobody asked for" is which do.

## How it is made

Her front, the alleys and the sheets come from the commit 5ac092021429bff0b0ce5194e67a94c770cf703f of `main`, the other pieces from its commit
a1ae1a77f34f730d997a63dcf8144785cd93f93a; with Blender 5.2.5 and no add-on. In this folder:

```sh
blender --background --factory-startup --threads 8 --python-exit-code 1 --python make.py -- --out renders [--card]
blender --background --factory-startup --threads 8 --python-exit-code 1 --python make_front.py -- --out renders
```

`--card` renders on the graphics card, as the files of `make.py` here were. Her front is made without it: on the card one pixel in some
millions came out a shade apart the second time. `ground.py` has the camera's measures and the floors, `pieces.py`
what lies on them, `front.py` her front. `alley_before.png` is kept from before and not made by them. The sheets, from the repository's root:

```sh
tools/svg-preview.sh --scale 1 --scale 4 --out DIR art/buildings/*.svg art/events/posters/*.svg art/props/door.svg \
  art/props/civic_portico.svg art/props/chalk_mark.svg
uv run python docs/evidence/sandy-penguin-the-ground-2026-12-19/sheets.py --today DIR
```

`home-today.png` is the middle of `tools/shot.sh home.png 2 --seed 4242 --day 1 --no-save --no-title --no-telemetry --player-view`, cut at
(400, 45) to (1050, 505). `home-before.png` is the upper half
of this folder's earlier `home.png`. Every piece and every sheet was made twice and came out the same to the byte.

`lay.py` lays both grounds, and `town.py` stands the four blocks on the new one, with the houses, vehicles, things and people of the
evidence folders it names. The leaves, the trunk and the limbs in her gardens are those of `trees.py` there. The slabs, the corner and the lowered curbs follow photographs under `docs/reference/`,
`intersection-crosswalks-01.jpg` and `street-corner-crosswalk-03.jpg` among them.
