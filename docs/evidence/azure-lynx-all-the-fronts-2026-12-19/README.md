# All the fronts of the bigger city, modelled in full

Pictures for the record `docs/decisions/2026-12-15-azure-lynx.md`: the fronts the game draws, made the way of the one shop and the one
house door of `docs/evidence/azure-lynx-one-shop-one-door-2026-12-15/`, after the player's yes to those (inbox #2388 in jolly-otter). The
player's two rules for them are kept: every house window of a ground floor has bars (inbox #2412 in woolly-hedgehog), and a poster hangs on
a wall between windows, on a shop that is shut, or on an open shop's window, and on no house window (inbox #2412 in woolly-hedgehog).

**Claim.** Each front below is a model with a room behind its glass, real frames and panes, bars that are round, and its light from inside;
none is laid on as a flat drawing. Each is a part of its own, without its wall, that lies on a house of any color. A sheet is paper with a
print of the game's drawing, and a sign is paint on the modelled bricks, slats, boards or paper.

**Limits.** Nothing here is in the game, in `art/` or on an atlas page. The pictures are put together and not captured from a run. It is day
in all of them.

**What is still not a model** (the player asks for everything to be one, inbox #2426 in woolly-hedgehog; the entry `docs/todo/2026-12-19-mossy-toad/` has
the rest of the work):

- **The street in the glass:** the panes mirror a sidewalk and a road of plain strips, with no houses, people or cars. The slanting shine is
  sun let through gaps between houses, and the gaps are made up.
- **The panes' thickness:** the panes are built with one, but what is behind them is rendered with the panes taken away, so it does not show.
- **How strongly a pane mirrors:** one of four strengths set by hand, by how bright the thing in it is.
- **Plain colors:** wood and stone have no grain, and wallpaper has only its stripes.
- **Behind the doors at the back** of the rooms there is nothing.
- **The glow of the lamps:** a globe and a lamp's shade are drawn in set colors. Their light on the room is worked out.
- **The soot of a fire:** a flat shade on the wall, its edge cut by hand.
- **The prints:** a sheet's print and a sign's paint are the game's own flat drawings. What they lie on is modelled.
- **Not of this folder:** the roofs, the sidewalk, the road, the people and the van (the last lines of the group of the streets).

## The list

What the game draws today, and what the plan's sizes make of it (a tile is 32 pixels; a floor and a bay are 64 pixels, where today both are
one tile). Sizes are width by height in pixels.

| Front | Today | At the plan's sizes | Parts here |
|---|---|---|---|
| Shop, open: greengrocer, cafe, pharmacy, sign maker; some with an awning | 64 by 36 | two bays, 128 by 64 | `shop_<kind>`, `shop_<kind>_board` (no awning) |
| Bread shop | none: it is the planned corner's | the same | `shop_bread`, `shop_bread_board` |
| Shop, shut: a shutter with a scribble | 64 by 36 | the same, a scribble of its own on each | `shop_<kind>_shut` |
| Shop, boarded up | none: a boarded up block has shut shops and shut window shutters | the same | `shop_<kind>_boarded` |
| Shop, burnt | 64 by 36, one picture for all | the same, and soot up the wall | `shop_burnt` |
| House door | 32 by 36, one color | an opening 32 by 54 in a bay of its own, its leaves 48 high | `door_green`, `door_black`, `door_blue` |
| Workshop door | 32 by 36 | the same opening | `door_steel` |
| House door, burnt | 32 by 36 | the same | `door_burnt` |
| Her own door: shut, open, sealed after the raid, sealed and open | 26 by 34 | the same opening | `her_door_shut`, `_open`, `_sealed`, `_sealed_open` |
| Window, dark or lit | one tile | 26 by 33, its sill 20 over the floor | `window_dark_<room>`, `window_lit_<room>` |
| Window of a ground floor | at her house and on a front one floor high; every other ground floor is a bare wall | the same 26 by 33, and iron bars before every one, whatever is in it or on its sill | `window_dark_<room>_bars`, `window_lit_<room>_bars`, and so with `_flowers`, `_cooler`, `_shutters` |
| Tall window, dark or lit | one tile | 26 by 44, with a rail before it | `window_tall_dark`, `window_tall_lit` |
| Window behind shutters, dark or lit | one tile | 26 by 33 | `window_dark_shutters`, `window_lit_shutters` |
| Window with flowers or a cooling machine | none | 26 by 33 | `window_dark_flowers`, `window_lit_flowers`, `window_dark_cooler` |
| Window, burnt; tall window, burnt; a burnt ground floor's | one tile | the same, with soot; on a ground floor rusty bars, two of them bent | `window_burnt`, `window_tall_burnt`, `window_burnt_bars` |
| The neighbor's window, boarded up with a notice | one tile | 26 by 33 | `window_sealed` |
| Fire escape with its flight, without a plant or with one | 48 wide, a floor high | 92 wide, over two bays, a floor high, its floor right under the window sills | `escape_a`, `escape_b` |
| Its lowest landing, with no flight | 48 wide | the same 92, and west of it the ladder to the sidewalk, drawn up: 105 in all | `escape_landing_a`, `escape_landing_b` |
| Its ladder from the top landing to the roof | none | 18 wide at its hooks, from the top landing to 19 over the roof's ledge | `escape_roof` |
| Portico of a public building | 32 by 48 | 89 wide and 81 high, over two bays | `portico` |
| Front yards beside her doorstep | two low houses of one tile | a wall 32 high round a yard, two bays by two tiles each. The bigger city takes the gardens of `docs/evidence/sandy-penguin-the-ground-2026-12-19/` in their place | `yard_west`, `yard_east` |
| Wall, its foot, its edges | tiles | bricks that repeat every four bays and three floors; a foot of stone; a band of stone at each floor; a ledge at the roof; a rain pipe | `bricks`, `plinth`, `course`, `cornice`, `pipe`, `pipe_on` |
| Charred edge of a burnt building's roof, two pictures in turn | one tile each | a charred ledge, two in turn, with a charred band, foot and rain pipe; soot over a top window that runs out on the ledge | `cornice_burnt_a`, `_b`, `course_burnt_a`, `_b`, `plinth_burnt`, `pipe_burnt`, `pipe_on_burnt`, `window_burnt_top` |
| Posters | 20 by 22 | 20 by 22 | see the posters below |
| The resistance's signs: sprout, two birds, closed eye, in four pairs of colors | 26 to 30 wide, 28 high | the same: the game's own drawings in its own colors, as paint on the model | `sign_<which>_<pair>_wall`, `_shutter`, `_boards`, and over a sheet `_leader`, `_rules` |

**Not here**, and where each is made (the steps are those of `docs/todo/2026-12-14-sandy-penguin/plan.md`, section 5):

- **The power station's front**, one of a kind: M4. **The roofs:** M3.
- **The half bay of blank wall** that a front of odd width takes (the plan's section 3.3): what is left of M1, with the table of the
  sizes (`CityKit`) and the family under `art/illustrated/`. This folder is M1's models and pictures alone.
- **The flames of the burning building** (`art/illustrated/burning-building/`), cut to the windows, the door and the shop of today, which
  fit none of the openings here: N, which moves the fire to the bigger front.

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
  a scribble sprayed over the slats, another on each shop. The paint and the board over the shop are bleached by the sun. **The scribbles are
  ordinary ones and not the resistance's** (inbox #2412 in woolly-hedgehog): they belong to a shut shop's shutter, and the resistance's signs are
  others, which grow with the tasks she does.
- **Boarded up:** planks nailed over the window, two of them broken off, so that one sees the empty shop behind cracked glass; boards with
  a brace over the door. The lamps are dead.
- **Burnt:** the wood is charred, the awning hangs in rags from a bent bar, teeth of glass stand in the frames, beams lie in the room,
  two planks are nailed over the door, and soot goes up the wall. One picture does for every kind, as today.

| Picture | What it shows |
|---|---|
| `burnt-house.png`, `burnt-house-large.png` | A burnt house whole, beside two of today's as the game paints them: one with shops, one with a house door, since no front has both today |

- **The burnt house:** the ledge, the bands between the floors and the foot of the wall are black, each stone in a shade of its own, with
  pieces broken out of the ledge and teeth gone under it; the rain pipe is bent and rusty. The soot over a top window runs out on the
  ledge. Its ground floor window kept its bars, rusty, two of them bent. Its wall is the sand colored house's, drained
  by the game's own rule (`Palette.burnt_wall()`). The one tall window is there to
  show that part.

**What looks weak:** every boarded up door is the same but for its wood, and the soot over the burnt shop stands in four points, like
flames.

## The houses

| Picture | What it shows |
|---|---|
| `doors.png`, `doors-large.png` | The house doors, the workshop's, the burnt one, and hers in its four states |
| `windows.png`, `windows-large.png` | The windows of upper floors, the same behind the bars of a ground floor, tall ones, burnt ones and the neighbor's |
| `window-machine.png` | The cooling machine in a window: the first model, the one that stands, and that one behind a ground floor's bars, as large as on the screen and three times as large |
| `cage-seam.png` | The box of bars round that machine without a bar where it meets the flat grille, and with it |
| `escape-portico-yards.png`, `escape-portico-yards-large.png` | A fire escape on its house, the portico, her two front yards |
| `escape-at-the-sill.png` | The fire escape as it was first modelled, with its landings at the floors of the house, and as it stands, on the same house as large as on the screen and three times as large; over a shop; and a real one, cut out of `docs/reference/street-fire-escape-yellow-cab-01.jpg`, which is seen from above as the game sees its houses |

- **House doors:** the first one's model in three colors, none of them the brown red of hers. **The workshop's:** a steel leaf with a bar to push and a small pane with wire in
  it, behind which are racks of crates; its sill is striped yellow and black, as today. **Burnt:** one leaf gone, three planks across.
- **Her door:** one sees the same hall through its glass as when it stands open. Sealed, it has the notice on one leaf and two strips of
  paper from the other leaf to the frame; open again, the strips are cut.
- **Windows:** four rooms with a lamp on (an armchair, a kitchen table, shelves of books, a blind half down) and three without (a plant, a
  cat under a blind, drawn curtains). Where a lamp is on behind shutters, its light comes out between the slats.
- **The bars of a ground floor** (inbox #2412 in woolly-hedgehog): five round bars and three or four rails before every window there, dark or
  lit, shuttered or burnt, hers and the public building's too. A bar is two pixels wide, one in the sun and one in its own shade, and its shade
  falls on the wall to the west and on the frame and the shutters behind it. Through glass it falls into the room, so on a pane one sees
  hardly any. For this the sun of these windows stands to the east, where that of every other part stands straight ahead. With flowers the
  bars stand straight behind the box. Upper floors, tall windows, shop windows and doors have none.
- **Round a cooling machine the bars are a box** (inbox #2426 in woolly-hedgehog) that stands 40 cm out of the wall: a front, a top, a floor and two
  sides, with the flat grille over it. **At the seam lies a round bar** (inbox #2437), as wide as the box and as thick and of the same iron
  as the grille's bars: they end in it, and the box's top hangs from it. Without it they ended in the air before a thin dark bar at the wall.
  One sees the front, a step lighter, the top, a step darker, and the box's shade on the wall, which is
  what tells its depth. Its corners are two pixels wide like every other bar; the bars between them are one, for the machine to be seen, and so
  one even color each. `docs/reference/` has no photograph of one; its fire escape and its brick fronts show machines without a cage, and one
  front bars that lie flat.
- **The cooling machine in a window** (inbox #2415 in woolly-hedgehog): the sash is pushed up and rests on it, a folding panel closes the gap on each
  side, and two struts carry it. The camera looks down 40 degrees, so a level top as deep as the front is high shows nearly as large as the
  front: the first model stood far out and had a lighter top than front, and read as a box seen from above. This one stands out less, its
  top is dark and its front light, with slats and a small panel, so the front is what one sees.
- **Fire escape:** balconies with floors of bars one sees the house through, brackets, flights with treads and rails, a pot or none, a ladder
  to the sidewalk and one to the roof. Each landing hangs right under the window sills, so that one steps out of the window onto it (inbox #2448).
  What the photographs show, and how one is laid on a house, is the next section.
- **Portico:** two columns in front of a porch, with steps, a pediment, and a pair of wooden doors at the back.
- **Her front yards:** a brick wall with a stone cap, a hedge behind it, grass with flat stones, a bed with flowers along the house; a bench
  in one, two cans for the rubbish in the other. Each is two bays wide to the pixel, its posts and their caps included.
- **The ledge at the roof** stands six rows over the wall's head, where it covers the front of the roof, and two under it, so the stone
  over a top window ends below it and stands in its shade. On a house one floor high the roof of a shop or of a door stands out farther
  and covers the ledge's lowest rows. **A rain pipe** ends on the roof of a shop that stands in its bay.

**What looks weak:** the fanlight and the rings of the portico's doors do not show under its beam. The bars of the balconies' floors run into
each other at the game's size, and only a little of the wall shows between them. Of the hooks at the head of the ladder to the roof one sees
two bars that spread, since they bend straight away from the camera. The cat and the plant are small spots.

### The fire escape beside its references

| Photograph in `docs/reference/` | The landing and the sill | The rail before the glass | Flights | Under the lowest landing | To the roof |
|---|---|---|---|---|---|
| `fire-escape-brick-facade-01.jpg` | at the lower edge of the sills | the lower half of the window, seen from the street | steep, all the same way, the foot between two windows | over the band above the ground floor; no ladder to see | none |
| `fire-escapes-street-row-01.jpg` | right under the sills, on both houses | the lower third to half | steep, all the same way | slanting brackets at both ends; on the left house the ladder is drawn up at one end, on the right one awnings of shops are under it | a ladder on the left house, its sides bent over the roof's edge; a flight on the right one |
| `fire-escape-switchback-exterior-01.jpg` (a drawing, not a photograph) | at the sills' lower edge | the lower half | all the same way | brackets at the ends; a ladder beside the lowest landing, let down | not seen |
| `street-fire-escape-yellow-cab-01.jpg`, from above | right under the sills | the lowest quarter at most | steep, all the same way | just over a shop's sign, the ladder drawn up at the west end | none |
| `rooftop-vents-fire-escape-01.jpg`, the same house from higher up | right under the sills | the lowest quarter at most | the same way | not seen | none there; a short ladder between two roofs beside it |

In all of them the head of the window below is free or nearly so. None of the windows that open onto a landing has a cooling machine in it; the
windows beside have.

What the model takes from them:

- **The landing** is 16 rows over the house's floor line, where the sill ends, 19 deep (76 cm). Its front edge and brackets end just over the
  stone over the window below and cover none of it.
- **The rail** is 1.2 m high. The game's camera looks down, so it stands before the lowest 8 of the window's 33 rows, as in the two photographs from
  above; from the street it would be half the window. The window shows between its bars.
- **The flights** go the same way on every floor, and as steep as theirs, 62 degrees; so they stand before the wall between the windows and
  leave the glass of both free. Their feet stand behind the rail of the landing below.
- **The ladder to the sidewalk** stands drawn up beside the lowest landing's west end. Three meters long, let down from the
  landing it ends 1.2 m over the ground.
- **The ladder to the roof** stands between the two top windows, clear of the roof's ledge, and its sides bend over it.

**Laying one**, for the table of the sizes:

- **The ground point is the same as before**: the west end of the first of its two bays, on the line of the floor the landing belongs to. The lift of
  16 rows is in the pictures.
- **From the lowest landing up**: a flight's picture has the landing below cut out of it, and the ladder to the roof the top one, so each is laid
  after that landing. The ladder to the roof goes over the roof's ledge, so after that too.
- **The windows in its two bays, on the floors with a landing, are plain, shuttered, or have a cat or a plant inside.** No cooling machine and no box of flowers, which would stand on the
  landing in one's way, and no tall window, whose sill is 9 rows lower, under the landing. The house at the right of `street.png` has its machine
  and its tall windows in the other three bays.
- **A pot on the landing** stands before the sill and hides no glass. **The cat** sits behind the rail's upper bar and is seen over it.
- **Over a door, a ground floor window or a shop** it fits: nothing of it comes lower than 3 rows under the floor line, where the brackets' feet
  touch the top of a door's or a shop's ledge. The ladder stays drawn up there, over the ledge. Not over the portico, which is 17 rows higher than a floor.
- **Sheets and signs** hang on the ground floor, all of them lower than it.
- **Not in the first bay beside a rain pipe at the west end of a house**: the ladder to the sidewalk is 10 wide, and only 8 are free there between the
  pipe and the stone of the window. From the second bay on it stands free, and it keeps within its two bays.

## The posters

| Picture | What it shows |
|---|---|
| `posters-where.png`, `posters-where-large.png` | The places a poster hangs: A on the wall between the windows, B on shut and boarded up shops, C on the windows of open shops; and D, on the windows of houses, which is not taken |
| `posters.png` | The six sheets, and three torn, beside today's |

**Decided by the player** (inbox #2412 in woolly-hedgehog): A, B and C, and never D, on any floor. On a house window a sheet covers the glass nearly
whole, and the house looks blind.

A sheet is 20 by 22 as today, printed from the game's own drawing on paper that waves a little, with a corner come off. On a wall it hangs
only where 5 pixels stay free on each side of it, 30 with the sheet.

## The signs of the resistance

| Picture | What it shows |
|---|---|
| `signs-where.png`, `signs-where-large.png` | Signs and sheets together: on the wall between barred windows, on shut and boarded up shops, and on open shops |
| `signs.png` | The three signs in their four pairs of colors between barred windows, under today's |
| `late-street.png` | Two blocks of a street on day 13 with all seven tasks done: today's as the game paints it, and the new fronts with the same two signs |

The signs are the game's own drawings (`art/graffiti/`) in its own colors (`Palette.GRAFFITI_PAIRS`) and at its own size, over a whole sheet and
under a torn one, as the game does both. `signs.py` throws each on the model from where the camera stands and lights it there: the paint is
darker in the joints of the bricks and between the slats of a shutter, lies in the shade of what hangs over it, and goes on over the paper
of a sheet. The shade of a window beside it does not fall on it.
Nothing about them is new, so none is a danger cue or a task's mark here that is not one today.

**A sign fits between two windows at today's size.** Its paint is 30 wide (the sprout's 26) and 38 pixels are free between the
bars, 36 between two windows with shutters. At the tightest 3 stay free on a side: the heads of the sprout and of the two birds reach up beside
the stone over the window. Beside a cooling machine's box of bars it is 2. The game shifts a sign by up to 6 to a side; here it can be 2.

| Beside each other | Free for a sheet, stones counted | A sheet, 20 and its margins | Free at a sign's height | A sign, 30 |
|---|---|---|---|---|
| Two windows in bays side by side | 31 | fits | 38 | fits |
| A window and a portico | 35 | fits | 45 | fits |
| A window and the stones of a house door | 26 | none | 29 | none |
| The bells of a house door and a window | 19 | none | 22 | none |
| A shop, which fills its bays to the edge, and a window | 16 | none | 19 | none |
| The last window and the end of the house | 16, and 9 to a rain pipe | none | 19, and 12 to a rain pipe | none |
| The last window and the half bay of blank wall that the plan gives a house of odd width (its section 3.3, a kit part not made yet), 32 px wide, at the end | 48, and 41 to a rain pipe | fits | 51, and 44 to a rain pipe | fits |

So a house with two shops and a door, as the plan has it along a block (its section 3.3; five whole bays, so no half bay), offers no place on
its wall at all, and what hangs there hangs on its shops.

**On a shop**, the picks here, open to the player's overturn:

- **Shut:** a sign goes on the shutter of the door, 31 wide, where no scribble is. The window's shutter has the scribble in its middle; a
  sign there would lie across it.
- **Boarded up:** a sign goes on the boards over the door, which are close together. Over the window there are gaps between the planks, and
  paint on them is a sign in pieces.
- **Open:** a sign goes only over a sheet that hangs on the window, never on bare glass. The large signs hide the sheet and much of the
  window, so it is the small sprout of the game's delivery truck (`sprout_truck`, 23 by 18), which stays on the sheet.

**What a rule for the game has to answer.** Today a sign stands in a blank column one tile wide whose two neighbors are blank as well
(`PosterWalls.cells_for_tags()`), and none stands on a shop. Here a window, a door, a portico or the house's end is beside every place, so
today's rule finds none, and step N of the plan writes a new one.

**How many.** On day 13 with all seven tasks, over ten cities, the game has on average 526 sheets and 28 signs on 909 tiles of front:
about nine sheets and half a sign on two blocks. Today's two blocks in `late-street.png` are the ones with the most of one city, 13 sheets
and 2 signs. The two new blocks have the same 2 signs and 6 sheets, nearly all that fit, two of
them on an open shop's window. `today_street.gd` counts them.

**What looks weak:** through the box of bars the machine's slats and its small panel are harder to make out than without it.
With a sign in it, a wall between two windows is full, and a row of them is busy. The purple pair is dark on the brown
wall, and the eye in orange under a torn sheet is hard to read; both are so today.

## The street

| Picture | What it shows |
|---|---|
| `street.png` | As large as on the screen: three houses with shops, her house between them with its yards, her with the stroller, the father at the door, three people, a van |
| `street-later.png` | The same street's length once the regime has it: a shop shut and one boarded up, posters, a public building, a burnt house. One sheet hangs between two windows, two between a window and the portico, one on the door of the shut shop |

The sidewalk, the road, the roofs, the van and the people are not of this folder: they are the planned corner's and the game's. The roofs
are all one color there, but for the burnt house's, which is blackened by the game's own rule (`Palette.burnt()`), and the house's shadow is
the planned corner's. The people of `late-street.png` are left out but for her, so that the walls are seen.
The neighbor's boarded up window is in neither street: it belongs over her own door, and `windows.png` shows it.

## Make them again

Made on the branch of pull request #2399 (`refs/pull/2399/head`), from main at d586c93e78726caffbbcc49373672cbf30deb0d9; the bars, the cooling
machine, the signs and the late street on the branch of pull request #2424 (`refs/pull/2424/head`), from main at
772757e4b64520b063c752d073571b05c7c6bf68; the bar at the seam on a branch from main at dd6fd7e2e67f80d94262a1d4ec363d4a04306c13; the fire
escape at the sill on a branch from main at 0c9da89d39c13fa85fde4b8dc93fd28fdda1789b. With Blender 5.2.5 LTS, with no window. From the
root of the repository:

```bash
here=docs/evidence/azure-lynx-all-the-fronts-2026-12-19
tools/svg-preview.sh --scale 1 --scale 4 --out /tmp/today \
    art/buildings/*.svg art/events/posters/*.svg art/props/door.svg art/props/civic_portico.svg \
    art/graffiti/*_wall_*.svg art/graffiti/sprout_truck_*.svg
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

`renders/today_street.json` is the same for two blocks of today's city on day 13, with their sheets and signs, and `today_street.gd` writes it
and prints the counts above:

```bash
cp $here/today_street.gd tests/test_zz_today_street.gd
TODAY_STREET=$PWD/$here/renders/today_street.json tools/test.sh test_zz_today_street.gd
rm tests/test_zz_today_street.gd*
```

`make.py --only NAME ...` renders some parts alone. The shops were rendered on the
processor with `--samples 96`; the rest with 24, on the processor (the doors but the black one, and the windows without bars but `window_burnt_top`) or with `--card` on an
NVIDIA card through CUDA. Three parts rendered both ways differ by 1 in 255 at most at the game's size. The 13
windows with bars and the 20 signs were rendered twice with `--card`, and the files are the same, but that `window_dark_flowers_bars` comes out in one of two
that differ by 1 in 255 in one pixel; so are all sheets, drawn twice. `window_dark_cooler_first.png` is
the machine's first model, kept for `window-machine.png`; the scripts at 03a99bcf5be5d49051a1a698aa59f75fcd37010e make it.
`window_dark_cooler_bars_loose.png` is the box of bars without the bar at the seam, kept for `cage-seam.png`; the scripts at
dd6fd7e2e67f80d94262a1d4ec363d4a04306c13 make it. The one with the bar was rendered three times with `--card`, the same file each time.
`escape_a_low.png`, `escape_b_low.png` and `escape_landing_a_low.png` are the first fire escape, kept for `escape-at-the-sill.png`; the scripts at
0c9da89d39c13fa85fde4b8dc93fd28fdda1789b make them, as `escape_a`, `escape_b` and `escape_landing_a`. The five pictures of the fire escape that stands
were rendered twice with `--card`, the same files each time.

- `make.py` is the list of the parts and how each is cut out of its wall; `kit.py` has the wall, the cutting and the shapes the fronts share.
- `shops.py` has the kinds of shop, `shut.py` their shutters, boards and fire, `houses.py` the doors, windows and the rest of a house.
- `graffiti.py` names the resistance's signs and their colors, and `signs.py` sprays them on the models.
- `sheets.py` puts the pictures together from `renders/`.
- `drawing.py` and `fronts.py`, which they build on, are run from the folder of the one shop and the one door, unchanged.
