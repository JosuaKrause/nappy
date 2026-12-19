# All the fronts of the bigger city, modelled in full

Pictures for the record `docs/decisions/2026-12-15-azure-lynx.md`: the fronts the game draws, made the way of the one shop and the one
house door of `docs/evidence/azure-lynx-one-shop-one-door-2026-12-15/`, after the player's yes to those (inbox #2388 in jolly-otter). The
posters show the choice the entry `docs/todo/2026-12-19-polite-moose/` leaves open.

**Claim.** Each front below is a model with a room behind its glass, real frames and panes, and its light from inside; none is laid on as a
flat drawing. Each is a part of its own, without its wall, that lies on a house of any color.

**Limits.** Nothing here is in the game, in `art/` or on an atlas page. The pictures are put together and not captured from a run. It is day
in all of them. What the panes mirror, how the glow of a lamp is drawn and what else is not modelled is as that folder's README says it.

## The list

What the game draws today, and what the plan's sizes make of it (a tile is 32 pixels; a floor and a bay are 64 pixels, where today both are
one tile). Sizes are width by height in pixels.

| Front | Today | At the plan's sizes | Parts here |
|---|---|---|---|
| Shop, open: greengrocer, cafe, pharmacy, sign maker; some with an awning | 64 by 36 | two bays, 128 by 64 | `shop_<kind>`, `shop_<kind>_board` (no awning) |
| Bread shop | none: it is the planned corner's | the same | `shop_bread`, `shop_bread_board` |
| Shop, shut: a shutter with a scrawl | 64 by 36 | the same, a scrawl of its own on each | `shop_<kind>_shut` |
| Shop, boarded up | none: a boarded up block has shut shops and shut window shutters | the same | `shop_<kind>_boarded` |
| Shop, burnt | 64 by 36, one picture for all | the same, and soot up the wall | `shop_burnt` |
| House door | 32 by 36, one color | an opening 32 by 54 in a bay of its own, its leaves 48 high | `door_green`, `door_black`, `door_blue` |
| Workshop door | 32 by 36 | the same opening | `door_steel` |
| House door, burnt | 32 by 36 | the same | `door_burnt` |
| Her own door: shut, open, sealed after the raid, sealed and open | 26 by 34 | the same opening | `her_door_shut`, `_open`, `_sealed`, `_sealed_open` |
| Window, dark or lit | one tile | 26 by 33, its sill 20 over the floor | `window_dark_<room>`, `window_lit_<room>` |
| Window of a ground floor | at her house and on a front one floor high; every other ground floor is a bare wall | the same, some with a grille, flowers or a cooling machine | `window_dark_bars`, `window_lit_flowers` and so on |
| Tall window, dark or lit | one tile | 26 by 44, with a rail before it | `window_tall_dark`, `window_tall_lit` |
| Window behind shutters, dark or lit | one tile | 26 by 33 | `window_dark_shutters`, `window_lit_shutters` |
| Window, burnt; tall window, burnt | one tile | the same, with soot | `window_burnt`, `window_tall_burnt` |
| The neighbor's window, boarded up with a notice | one tile | 26 by 33 | `window_sealed` |
| Fire escape with its flight, with or without a plant | 48 wide, a floor high | 92 wide, a floor high | `escape_a`, `escape_b` |
| The same, a landing with no flight | 48 wide | 92 wide | `escape_landing_a`, `escape_landing_b` |
| Portico of a public building | 32 by 48 | 89 wide and 81 high, over two bays | `portico` |
| Front yards beside her doorstep | two low houses of one tile | a wall 32 high round a yard, two bays by two tiles each | `yard_west`, `yard_east` |
| Wall, its foot, its edges | tiles | bricks that repeat every four bays and three floors; a foot of stone; a band of stone at each floor; a ledge at the roof; a rain pipe | `bricks`, `plinth`, `course`, `cornice`, `pipe`, `pipe_on` |
| Charred edge of a burnt building's roof, two pictures in turn | one tile each | a charred ledge, two in turn, with a charred band, foot and rain pipe; soot over a top window that runs out on the ledge | `cornice_burnt_a`, `_b`, `course_burnt_a`, `_b`, `plinth_burnt`, `pipe_burnt`, `pipe_on_burnt`, `window_burnt_top` |
| Posters on a wall | 20 by 22 | 20 by 22 | see the group of the posters |

**Not here**, and where each is made (the steps are those of `docs/todo/2026-12-14-sandy-penguin/plan.md`, section 5):

- **The power station's front**, one of a kind: M4. **The roofs:** M3.
- **The half bay of blank wall** that a front of odd width takes (the plan's section 3.3): what is left of M1, with the table of the
  sizes (`CityKit`) and the family under `art/illustrated/`. This folder is M1's models and pictures alone.
- **The flames of the burning building** (`art/illustrated/burning-building/`), cut to the windows, the door and the shop of today, which
  fit none of the openings here: N, which moves the fire to the bigger front.
- **The resistance's tags**, three signs sprayed on the bare wall of a ground floor, over and under the posters (`art/graffiti/`): no step
  of the plan yet. They want the same wall as the posters.

## The shops

| Picture | What it shows |
|---|---|
| `shops.png` | Every open shop as large as on the screen, with its awning and without, under today's four |
| `shops-large.png` | Three times as large, beside today's |

Each tells what it sells through its window; no word is on one, as on no shop of the game.

- **Greengrocer:** crates of oranges, apples, lemons, pears and plums tipped to the street, cabbages, a garland of garlic, scales, jars.
- **Cafe:** small round tables with cups, chairs, two cakes on stands, an urn, cups on a shelf; a cup and saucer hang over the door.
- **Pharmacy:** three round bottles with colored water, a cross on a stand, a mortar, packages and small bottles.
- **Sign maker:** a board, an arrow, a round sign and a triangle in the making, pots of paint, brushes.
- **Bread:** the first shop's, unchanged.

A shop without an awning has a board over its window, carved with what it sells, with two lamps reaching over it.

**What is busy at the game's size:** the shelves at the back of the greengrocer, the cafe and the pharmacy are spots of color; the wares in
front, the lamps and the tills read. The cafe is the weakest: its tables read as brown with white spots, and the cup over the door tells it.

## Shut, boarded up, burnt

| Picture | What it shows |
|---|---|
| `shops-shut.png` | Every shop shut and boarded up and the burnt one, as large as on the screen, under today's |
| `shops-shut-large.png` | Three times as large |

- **Shut:** a shutter of steel slats in its rails before the door and another before the window, each with its box, two handles and a lock;
  a scrawl sprayed over the slats, another on each shop. The paint and the sign are bleached by the sun.
- **Boarded up:** planks nailed over the window, two of them broken off, so that one sees the empty shop behind cracked glass; boards with
  a brace over the door. The lamps are dead.
- **Burnt:** the wood is charred, the awning hangs in rags from a bent bar, teeth of glass stand in the frames, beams lie in the room,
  two planks are nailed over the door, and soot goes up the wall. One picture does for every kind, as today.

| Picture | What it shows |
|---|---|
| `burnt-house.png`, `burnt-house-large.png` | A burnt house whole, beside two of today's as the game paints them: one with shops, one with a house door, since no front has both today |

- **The burnt house:** the ledge, the bands between the floors and the foot of the wall are black, each stone in a shade of its own, with
  pieces broken out of the ledge and teeth gone under it; the rain pipe is bent and rusty. The soot over a top window runs out on the
  ledge. Its wall is the sand colored house's, drained by the game's own rule (`Palette.burnt_wall()`). The one tall window is there to
  show that part.

**What looks weak:** every boarded up door is the same but for its wood, and the soot over the burnt shop stands in four points, like
flames.

## The houses

| Picture | What it shows |
|---|---|
| `doors.png`, `doors-large.png` | The house doors, the workshop's, the burnt one, and hers in its four states |
| `windows.png`, `windows-large.png` | The windows, upper floors, ground floors, tall ones, burnt ones and the neighbor's |
| `escape-portico-yards.png`, `escape-portico-yards-large.png` | A fire escape on its house, the portico, her two front yards |

- **House doors:** the first one's model in three colors, none of them the brown red of hers. **The workshop's:** a steel leaf with a bar to push and a small pane with wire in
  it, behind which are racks of crates; its sill is striped yellow and black, as today. **Burnt:** one leaf gone, three planks across.
- **Her door:** one sees the same hall through its glass as when it stands open. Sealed, it has the notice on one leaf and two strips of
  paper from the other leaf to the frame; open again, the strips are cut.
- **Windows:** four rooms with a lamp on (an armchair, a kitchen table, shelves of books, a blind half down) and three without (a plant, a
  cat under a blind, drawn curtains). A ground floor has the same windows, some behind a grille, with flowers or with a cooling machine.
  Where a lamp is on behind shutters, its light comes out between the slats.
- **Fire escape:** balconies with floors of bars one sees the house through, brackets, flights with treads and rails, a pot or none.
- **Portico:** two columns in front of a porch, with steps, a pediment, and a pair of wooden doors at the back.
- **Her front yards:** a brick wall with a stone cap, a hedge behind it, grass with flat stones, a bed with flowers along the house; a bench
  in one, two cans for the rubbish in the other. Each is two bays wide to the pixel, its posts and their caps included.
- **The ledge at the roof** stands six rows over the wall's head, where it covers the front of the roof, and two under it, so the stone
  over a top window ends below it and stands in its shade. On a house one floor high the roof of a shop or of a door stands out farther
  and covers the ledge's lowest rows. **A rain pipe** ends on the roof of a shop that stands in its bay.

**What looks weak:** the fanlight and the rings of the portico's doors do not show under its beam. The balconies' floors are nearly black at
the game's size, and the lowest covers the head of what is under it, so an escape goes over house windows and not over a shop. The cat and
the plant are small spots.

## The posters

| Picture | What it shows |
|---|---|
| `posters-where.png`, `posters-where-large.png` | The four places a poster can hang: A on the wall between the windows, B on shut shops, C on the windows of open shops, D on the windows of houses |
| `posters.png` | The six sheets, and three torn, beside today's |

A sheet is 20 by 22 as today, printed from the game's own drawing on paper that waves a little, with a corner come off. Between two
windows there are 31 pixels of bare wall, so it fits with 5 free on each side, and it hangs only where it has those 5.

**What A costs: few places.** A sheet and its margins take 30 pixels. Where they are free on a ground floor, and where not:

| Beside each other | Pixels free | A sheet |
|---|---|---|
| Two windows in bays side by side | 31 | fits |
| A window and a portico | 35 | fits |
| A window and the stones of a house door | 26 | none |
| The bells of a house door and a window | 19 | none |
| A shop, which fills its bays to the edge, and a window | 16 | none |
| The last window and the end of the house | 16, and 9 to a rain pipe | none |
| The last window and the half bay of blank wall that the plan gives a house of odd width (its section 3.3, a kit part not made yet), 32 px wide, at the end | 48, and 41 to a rain pipe | fits |

So a house with two shops and a door, as the plan has it along a block (its section 3.3; five whole bays, so no half bay), offers no place on its wall at all, and the sheets
there need its shops shut (B).

**What the pictures say:** A and B read at once. On an open shop (C) two sheets hide half of what the window is for, and on a house
window (D) a sheet covers the glass nearly whole, so the house looks blind. They speak for A and B together, since A
alone has no place on many houses. Which it is, is the player's to say.

## The street

| Picture | What it shows |
|---|---|
| `street.png` | As large as on the screen: three houses with shops, her house between them with its yards, her with the stroller, the father at the door, three people, a van |
| `street-later.png` | The same street's length once the regime has it: a shop shut and one boarded up, posters, a public building, a burnt house. One sheet hangs between two windows, two between a window and the portico, one on the door of the shut shop |

The sidewalk, the road, the roofs, the van and the people are not of this folder: they are the planned corner's and the game's. The roofs
are all one color there, but for the burnt house's, which is blackened by the game's own rule (`Palette.burnt()`), and the house's shadow is
the planned corner's. The neighbor's boarded up window is in neither street: it belongs over her own door, and `windows.png` shows it.

## Make them again

Made on the branch of pull request #2399 (`refs/pull/2399/head`), from main at d586c93e78726caffbbcc49373672cbf30deb0d9, with Blender 5.2.5 LTS, with no window. From the root of the repository:

```bash
here=docs/evidence/azure-lynx-all-the-fronts-2026-12-19
tools/svg-preview.sh --scale 1 --scale 4 --out /tmp/today \
    art/buildings/*.svg art/events/posters/*.svg art/props/door.svg art/props/civic_portico.svg
blender --background --factory-startup --threads 8 --python-exit-code 1 --python $here/make.py -- --out $here/renders --today /tmp/today
uv run python $here/sheets.py --today /tmp/today
```

`renders/today_burnt.json` is what the game paints for the two burnt houses of today: every picture, its place and its color, as `Building`
hands them to its drawer. `today_burnt.gd` writes it, on the code of this branch:

```bash
cp $here/today_burnt.gd tests/test_zz_today_burnt.gd
TODAY_BURNT=$PWD/$here/renders/today_burnt.json tools/test.sh test_zz_today_burnt.gd
rm tests/test_zz_today_burnt.gd*
```

`make.py --only NAME ...` renders some parts alone. The shops were rendered on the
processor with `--samples 96`; the rest with 24, on the processor (the doors but the black one, and the windows but `window_burnt_top`) or with `--card` on an
NVIDIA card through CUDA. Three parts rendered both ways differ by 1 in 255 at most at the game's size.

- `make.py` is the list of the parts and how each is cut out of its wall; `kit.py` has the wall, the cutting and the shapes the fronts share.
- `shops.py` has the kinds of shop, `shut.py` their shutters, boards and fire, `houses.py` the doors, windows and the rest of a house.
- `sheets.py` puts the pictures together from `renders/`.
- `drawing.py` and `fronts.py`, which they build on, are run from the folder of the one shop and the one door, unchanged.
