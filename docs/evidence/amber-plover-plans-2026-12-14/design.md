# The resistance's graffiti: the Fable planner's design

A design for the queue entry amber-plover, graffiti on buildings and posters that grows with the
resistance's tasks, and for the third item of quiet-bunny, the delivery truck that is clean or
sprayed by the same rule. What a tag looks like is the entry pebbly-squirrel's, the three signs in
four color pairs, and is taken as its evidence folder holds it
(`docs/evidence/resistance-graffiti-2026-12-14/`). Nothing here is code and nothing here is built.

Every number below marked *measured* comes from three headless probes run once on `origin/main`
at `7ec245eda`, over ten generated cities (the seeds the poster density probe reads). The scripts
and their printed lines are in `probes-fable/` beside this file. A probe walks every route of each
day's route tree cell by cell with the screen box (`Tuning.VIEW_HALF_EXTENT`, 320 by 180 pixels
round her) at each cell's middle; it is not a played walk.

## In one paragraph

Each resistance task she completes on a day she wins adds three sprayed tags from the next
morning on, up to twenty-four. A tag stands on one blank ground-floor wall cell of a building's
street front, on the bare wall or over whatever poster is pasted there, never more than one to a
front, the fronts nearest her door first. Which cells, in which order and in which of the twelve
looks is a pure function of the run's seed and the city, fixed for the run; how many of them stand
is a pure function of the tasks counted at dawn. So nothing is stored, a tag stays where it is for
the rest of the run, a new task only adds, a lost day takes nothing and gives nothing, and a
player who never helps sees clean walls on every day. A parked delivery truck is sprayed with the
sprout by the same count: none before two tasks, then every second truck, then three in four.

## 1. The numbers

**The count is read from the tasks counted at dawn, never from the live count.** The resistance's
run part (`ResistanceRunState`, the part of the run's state that holds the steps completed and the
progress they earned) keeps the progress as it stood when the day began (`_dawn_progress`, written
by `photograph()` at every dawn and after every won day, restored by `give_back()` on a lost one).
It gets one new reader, `progress_at_dawn()`, and the graffiti reads only that. Three things follow
from this one choice: nothing changes on a wall or a truck while she is out (a task done at noon
shows the next morning, sprayed in the night); a lost day and its retry show the same walls; and a
task counts only on a day she wins, which is the rule the tasks already have (the record M181).

A task here is a step that earns progress: the eight tasks of days 6 to 13. Reading a chalk mark
(the pickup that tells her where the day's task is) earns none and adds no tag. The first task is
on day 6, so the first tags can stand on the morning of day 7; the last morning, day 14, counts at
most eight. There is no day gate besides this: "in the later days" (inbox #2259 in fluffy-finch) is
met by the tasks' own calendar. The escape after the last night can read nine; the count is held at
eight.

**Tags on the walls, for every number of tasks counted:**

| tasks counted at dawn | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|---|
| tags standing in the city | 0 | 3 | 6 | 9 | 12 | 15 | 18 | 21 | 24 |
| share of parked delivery trucks sprayed | none | none | 1 in 2 | 1 in 2 | 1 in 2 | 3 in 4 | 3 in 4 | 3 in 4 | 3 in 4 |

Three a task is the reading of "a few tags more for each task" (inbox #2268 in fluffy-finch).
Twenty-four is a third of the fronts that can take one (*measured*: 67 to 76 fronts a city pass
the placement rules of section 2, out of 92 to 101 fronts with any blank cell). Both rows are
declared tables on the one object that derives the count (section 4), one cell a number of tasks,
so a cell moves by declaration and nothing else has to follow.

**The trucks start one task later on purpose.** Day 7's task is the package at a delivery truck's
drop, and at day 7's dawn at most one task is counted. With no truck sprayed at one task, no truck
is sprayed on the day a truck holds the task, so a sprayed truck can never be read as "that is the
one", and the rule needs no look at the task itself. From the morning after, a sprayed truck reads
as what the package was for. The share stops at three in four so that the clean truck, which the
player asked for beside the sprayed one (inbox #2258 in fluffy-finch), is still met late in a run.

**What a player sees on an ordinary route** (*measured*, ten cities, every route of every day's
tree):

| | tags on a route | routes that pass none | a tag in view along | most on the screen at once |
|---|---|---|---|---|
| no task done, any day | 0 | all | none of the way | 0 |
| one task done (3 tags), days 7 to 14 | 0.8 to 1.0 | 18% to 30% | 7% to 10% of the way | 2 |
| every task done, day 7 (3 tags) | 1.0 | 18% | 8% | 2 |
| every task done, day 8 (6) | 1.4 | 10% | 13% | 2 |
| every task done, day 9 (9) | 2.3 | 6% | 17% | 2 |
| every task done, day 10 (12) | 2.7 | 9% | 21% | 2 |
| every task done, day 11 (15) | 3.0 | 10% | 23% | 2 |
| every task done, day 12 (18) | 3.4 | 2% | 25% | 2 |
| every task done, day 13 (21) | 3.7 | 3% | 27% | 2 |
| every task done, day 14 (24) | 4.2 | 3% | 31% | 2 |
| five tasks done and no more (15), days 11 to 14 | 3.0 to 3.2 | 3% to 10% | 22% to 23% | 2 |

For scale: a route has 8 to 10 fronts that could take a tag in view along it, and the posters'
own floor is a sheet in view along at least 45% of the way on their first day. So after one task a
player meets about one tag on a walk, most walks; after all eight about four, with a tag somewhere
on the screen for under a third of the walk and never three at once. That is the reading of
"sparingly" (inbox #2259 in fluffy-finch), and "each task done shows a little more" holds for the
sum, not for every single walk: on the morning after a new task a third to three quarters of the
routes pass one of its three new tags, fewer as the tags spread out from her door (*measured* in
the first probe, under its block-ring ordering: 0.35 to 1.0 new tags seen a route).

Two tags a task was measured too (0.7 tags a route after one task, a third of the routes passing
none, 3.3 a route at the end): the first task shows too rarely. Four a task ends at 32, close to
half of all the fronts that can take one.

**Most tags stand over a poster, and from day 12 nearly all do** (*measured*, with no sheet torn):
70% of the standing tags are over an intact sheet on day 7, 82% to 93% on days 8 to 11, 99% from
day 12, because by then the regime's sheets cover nearly every blank wall. A sign is 26 to 30
pixels broad and a sheet 20, so a sign always lies on the wall on both sides of its sheet. This is
the one outcome of the numbers that the player's words may not cover; it is the first point under
"For the player".

**The trucks are few whatever the share** (*measured*, the dawn's own trucks, as today's one body):
3 to 7 parked delivery trucks stand in the whole city on a day of days 7 to 14, a route has 0.3 to
0.7 of them in view, and half to three quarters of the routes pass none. At one in two, 17% to 34%
of the routes pass a sprayed truck; at three in four, 20% to 43%; with every truck sprayed, 26% to
50%. The trucks the events' director sends ahead of her on her walk are not in this count, so it
is a floor. A sprayed truck is a rare sight, and a second sign beside the walls, not the main one.

## 2. Placement

**The ground is the posters' ground.** A tag can stand only on a blank ground-floor wall cell of a
building's street front: the cells `Building.blank_ground_floor_cells()` hands out (one 32 by 32
pixel cell per column that shows nothing but plain wall and its plinth), kept only where the
sidewalk tile in front of the cell is the frontage lane of an east-west street's north sidewalk
with the building's lot just north of it (the test `PosterWalls._is_a_front()` makes today). That
list already leaves out, by construction: every window (a ground floor is blank wall or shops, the
record M185), every storefront and so every shuttered shop, the entrance door's column, the civic
portico's columns, every column a fire escape stands against, a covered column, one-row facades,
the power station, every building on her home block, and every lot whose south face looks on an
alley, a park or a courtyard instead of a street. The list is the same on every day of a run (the
buildings are fixed for the run; what a day changes is a front's condition, never its columns).

**Three checks accept a cell, made once when the city is stood, before any tag exists.** A cell
that fails is not a site; nothing is moved, repaired or re-picked later, on any day.

1. **Blank wall on both sides.** The cell's two neighbor columns on the same front are blank cells
   too. So a tag is never the first or last cell of a wall stretch: never beside a door, a shop
   window, a shuttered shop (whose shutter carries a small red scribble of its own), the portico,
   a fire escape's column (whose platform brackets reach 8 pixels into the columns beside it) or
   the building's corner. It also leaves room for the sign's canvas, 32 pixels broad, to be shifted
   up to 6 pixels left or right without reaching anything that is not plain wall.
2. **Three tiles clear of an alley.** No alley tile (`GameEnums.TileType.ALLEY`, a through-alley
   or a block's passage) lies in the 7 by 7 tiles round the cell's own tile. The chalk mark (the
   resistance's sign on an alley's ground, which is where a day's task is told) stays the only
   thing of the resistance at an alley's mouth. *Measured*: this refuses at most two cells in a
   city, since the first check already keeps a tag off a building's corner; it is kept because it
   is the guarantee, and costs nothing.
3. **One tag to a front.** Of the cells of one building front that pass the two checks, one is the
   front's site, picked by a hash of the run's seed and the front. A long wall never fills up.

**What placement does not read, on purpose.** It reads no task, no chalk mark and no red arrow:
neither toward one nor away from one, so a tag can tell nobody where a task is or was, and a
clean wall can tell nobody either (PLAYTEST-02 14). It reads no poster: a tag whose cell holds a
sheet is a sprayed poster, a tag whose cell is bare is a tag on the wall, and which of the two it
is can change from one morning to the next as the regime's crews paste. It reads no day and no
route: where the tags are is not a statement about today.

**The order is the run's, nearest her door first.** Every site has a place in one ordered list,
fixed for the run. The key of a site is its distance from her door in tiles (the east-west steps
plus the north-south steps from her home tile, `CityMap.home_tile()`, to the site's sidewalk
tile) plus up to one block of seeded spread (a number from 0 to 14, the length of a block and its
street, `CityMap.period()`, from a hash of the run's seed and the site's tile). The list is sorted
by that key, ties by the tile's row then column. The tags that stand are the first of the list:
the first three after one task, the first six after two.

Why nearest first: a route starts at her door, so the first three tags stand where the most routes
pass (*measured*: after one task four routes in five pass a tag on day 7; in an order that ignores
her door, three in ten do). The reading in the world is that the resistance she helps is her own
neighborhood's, and it spreads out from there. Why the block of spread: without it the tags fill
the city in exact rings and two cities with the same streets near her door look alike.

Three ways of ordering were measured against it and are in the probes' output: by block rings
round her home block (as good after two tasks, worse after one: 27% of routes pass none on day 7
against 18%); a stored list that each dawn adds tags on the fronts along that day's routes (worse
after one task, 60% of routes pass none, because the day's routes fan out over a dozen fronts and
one walk takes one of them; and it needs a saved part); and the whole city at random (after one
task seven routes in ten pass none).

**A tag stays, and a new one comes next in the order.** Since the standing tags are always the
first of one fixed list, a tag that stands on day 8 stands on every later day in the same cell, in
the same look, and a task done adds the next three. Nothing is ever taken away by the count, since
the count never falls across a won day. What can hide a tag for a time is section 3's: a burnt
front, and a sheet pasted or torn in her view.

**The look of each tag is fixed by its place in the order.** There are twelve looks: three signs
(the sprout, the two birds, the closed eye) in four color pairs. The site at place *r* of the list
wears sign *(r + s) mod 3* and pair *(r + p) mod 4*, where *s* and *p* are two numbers hashed from
the run's seed. Three and four share no factor, so any twelve tags in a row of the order are the
twelve different looks, and two tags next to each other in the order, which are near each other on
the street, share neither sign nor colors. A sign is never turned and never mirrored on a wall
(the closed eye upside down and the two birds turned a quarter read as other things, as the
evidence folder's README says).

**Where on the cell.** The sign's canvas (32 by 30 pixels, the three wall signs share it) is drawn
with its corner 4 pixels above the cell's top-left corner (`ON_WALL = (0, -4)` in the evidence's
`sheets.py`), shifted left or right by a whole number of pixels from -6 to 6 that is hashed from
the seed and the site's tile, so tags do not sit on the wall's grid.

**The same for the same seed, and no existing draw moves.** The site list, the order, the looks
and the shifts are functions of the run's seed (a number), the map and the buildings' columns.
They are computed with `hash()` on a string, as the tear of a poster picks its picture
(`PosterWalls._tear()`), and are handed no random number generator, no run and no calendar. So
they cannot take a value from the day's `closures` or `posters` streams or any other stream, and
every roll the seed makes today is the same roll with the graffiti in. The buildings' own front
rolls are hash-seeded per front and are not asked again.

**The truck.** Whether a parked delivery truck is sprayed is asked once, when the truck is set up
on its tile, and kept for as long as it stands: a number from 0 to 3 hashed from the run's seed,
the day and the truck's tile is below the day's share counted in quarters (section 1's second
row: 0, 2 or 3) or it is not. The share only rises with the tasks and the number is the same at
every count, so a truck that would be sprayed at two tasks is sprayed at five. It reads no task: the truck that holds day 7's package
is asked like any other, and on that day the share is zero for all of them. Which of the four
pairs its sprout wears is a second hash of the same three things. A truck is set up out of her
view (the events' own rule that nothing appears in her view), and the answer never changes while
it stands, so it cannot turn in front of her (the entry quiet-bunny's condition). Only the boxy
truck has a sprayed side drawn; the plain van of the entry busy-marten, both delivery bodies, is
always clean (the second point under "For the player").

## 3. Told at a glance, the sprayed poster and the policeman

**A tag is scenery.** It has no field, no body, no sound, no event row and no node of its own. It
is paint in a building's own drawing, as a poster is. Nothing in the game asks where one is, so
nothing can warn about one, point at one or count one.

**From the chalk mark** (the resistance's sign that marks where a day's task is told; the entry
olive-elk, the chalk mark becomes the paper boat, redraws it):

| | the chalk mark | a tag |
|---|---|---|
| where | on an alley's ground | on a street front's wall, never within three tiles of an alley |
| colors | one pale color, no outline | a fill inside an outline of another hue, with drips |
| does it move | its light pulses | never; it is as still as the wall |
| what answers it | a thought bubble with a question mark the first time it is in view; the day's task has a red arrow | nothing: no bubble, no arrow, no badge, no line of text |
| how many | one a day | more with every task |

**From the shuttered shop's tag** (the small red scribble a boarded shop carries on its shutter,
part of the shop's own picture, a sign of a shop gone and not of the resistance): that one is red,
one color, small, and always on a shutter. A piece is never red, has two colors and drips, is
larger, and is never on a storefront nor on the cell beside one (check 1 of section 2).
The scribble stays as it is.

**From every danger cue.** The danger vocabulary is a filled caret over a thing (amber, red when
doubled), a thin rim round a thing in pale yellow, orange or red, the exclamation mark over her
and the badge at the screen's edge. Each of them is on or over a thing that moves or stands on the
ground, and appears and goes. A tag is on a wall face, where no cue is ever drawn, and never
appears or goes while she looks. No pair holds amber, red or
the arrows' blue: the four pairs are pink in pale green (`c4708f` in `9fcab0`), violet in sand
(`5a4580` in `d2a684`), peach in dark teal (`e89f80` in `1f474a`) and dark green in rose (`2f6b50`
in `e8a9c0`), all four the player's yes (inbox #2301 in jolly-newt), and the evidence folder's
`among-the-marks.png` and `numbers.json` hold how far each is from the rim's, the carets', the
arrows' and the chalk mark's colors.

**Not a hint and not a task.** Placement reads no task (section 2), the count is a count and no
list (PLAYTEST-02 14), and the HUD, the day's brief, the thought bubbles and the red arrow say
nothing about a tag. The delivery truck's thought and its picture in the thought bubble stay the
clean truck's.

**A sprayed poster is a poster.** It is pasted, pasted over and torn exactly like any other: the
same push against the wall, the same three tear pictures, the same marble bag that makes one tear
in ten bring a pursuer on foot after her (a policeman, a guardsman from day 9), the first tear of
a run never. The tag changes nothing
the poster's state holds and draws no marble.

- **Torn in her view**, the tag goes with the paper: from that moment the tag on that cell is not
  drawn for the rest of the day.
- **Pasted over in her view** by a poster crew (the regime's pasters she meets working a wall, a
  sheet at a time while she watches), the new sheet covers the tag the same way.
- **At the next dawn the tag is there again**, over whatever the cell then holds: the torn sheet,
  the fresh one, or the bare wall. It was sprayed again in the night. A dawn's own pasting never
  hides a tag, for the same reason.

Covered tags are a day's memory in the node that dresses the walls (section 4) and are not saved:
a save resumes at dawn, and at dawn every tag of the count stands.

**The policeman does not mind a tag.** Standing by one, walking past one or pushing against a bare
sprayed wall does nothing, to her or to anybody; no patrol looks at one and no pursuer is sent for
one. What a policeman minds is a tear, as today, sprayed sheet or not. The reason is the game's
one verb: a tag that drew a policeman would be a danger with no cue of its own, and the entry
judges that none of it reads as a danger.

**A burnt front shows no tag**, as it shows no poster: its paint is gone. Its site keeps its place
in the order, so the count shows one fewer for as long as the front is burnt and no other tag
moves.

## 4. The classes

The layers are the ones `tools/layer_map.py` maps (data, model, world, simulation, view, root; a
piece may name only its own layer or one below). Every new piece is handed what it reads; none
looks anything up in a group, an autoload or the scene tree. `motif` is the code's word for a sign
(sprout, two birds, closed eye), because `sign` is a built-in function's name in GDScript and a
parameter called `sign` shadows it, which this project's warnings refuse.

### The contract between the run and the drawing, in one line each

- The run says one number: **the tasks counted at dawn** (`ResistanceRunState.progress_at_dawn()`).
- One object turns it into **how many tags stand** and **which trucks are sprayed**
  (`GraffitiSpread`). Nothing else holds a count, a share or a table.
- One object holds **the run's ordered sites** (`GraffitiSites`), from the seed and the city, with
  no count in it.
- One node **hands each building the tags it draws** (`GraffitiWalls`): the first so many sites.
- A building **draws what it is handed** (`Building.hand_over_tags()`), and knows no count, no
  seed and no run.

### `ResistanceRunState.progress_at_dawn() -> int` (model, `src/run/resistance_run_state.gd`)

A new reader beside `progress()`. It returns `_dawn_progress`, the progress as the last dawn
photographed it (the field exists and is saved under the key `_dawn_progress`). Its comment says
what it is for: what the world shows of the resistance is read here, so that it is the same all
day and on a retry. No new field, no change to the save.

### `GraffitiSpread` (model, new file `src/run/graffiti_spread.gd`, `extends RefCounted`)

The one place that derives how much graffiti there is. It holds the resistance's run part and the
run's header (`RunHeader`, which answers `run_seed()` and `day()`) and asks them when it is asked,
so it is right at any moment of a day without being told that a day began.

```gdscript
## Tags standing in the city once so many tasks are counted at dawn; the index is the tasks.
const TAGS_AFTER_TASKS: Array[int] = [0, 3, 6, 9, 12, 15, 18, 21, 24]
## Quarters of the parked delivery trucks that are sprayed, by the same index. (Step 6.)
const TRUCK_QUARTERS: Array[int] = [0, 0, 2, 2, 2, 3, 3, 3, 3]

static func of(resistance: ResistanceRunState, header: RunHeader) -> GraffitiSpread
static func none() -> GraffitiSpread            # no run behind it: no tag, no truck
func tags_standing() -> int                     # TAGS_AFTER_TASKS[tasks counted, held at the last index]
func sprays_the_truck_at(tile: Vector2i) -> bool    # step 6
func truck_pair_at(tile: Vector2i) -> int           # step 6: 0 to 3, an index into the pairs
```

`sprays_the_truck_at(tile)` is `posmod(hash("%d:%d:%d:%d:graffiti-truck" % [seed, day, tile.x,
tile.y]), 4) < TRUCK_QUARTERS[tasks]`; `truck_pair_at(tile)` is the same string ending
`graffiti-truck-pair`, modulo the number of pairs. The numbers live on this class, as the posters'
shares live on `PosterWalls`, and not in `Tuning`: they are read by nothing else. Whoever changes a
cell reads the **balance** skill first, since it is a number a player can feel.

### `BlankWalls` (world, new file `src/city/blank_walls.gd`, `extends RefCounted`)

The blank street walls of the city, found once: one entry per building front that has a blank
ground-floor cell facing a street, with the building, the cells' columns and the sidewalk tile in
front of each, west to east. This is what `PosterWalls.setup()` works out for itself today (its
loop over `building.blank_ground_floor_cells()` and its private test `_is_a_front()`); it moves
here unchanged so that the posters and the graffiti are handed the same list and the front rule
exists once.

```gdscript
static func of(buildings: Array[Building], map: CityMap) -> BlankWalls
static func is_a_front(map: CityMap, tile: Vector2i) -> bool   # PosterWalls' test, moved; its push still asks it
func add(building: Building, cols: Array[int], tiles: Array[Vector2i]) -> void   # what of() fills it with
func size() -> int
func building(wall: int) -> Building
func cols(wall: int) -> Array[int]
func tiles(wall: int) -> Array[Vector2i]
```

`PosterWalls.setup(buildings, map, run, streets)` becomes `setup(walls: BlankWalls, map, run,
streets)` and fills its own `_walls` and `_by_tile` from it; nothing else in `PosterWalls` changes.

### `GraffitiLook` (data, new file `src/city/graffiti_look.gd`) and `Palette.GRAFFITI_PAIRS`

What a tag is painted with. `Palette.GRAFFITI_PAIRS` (data, `src/palette.gd`) is the four pairs,
each a fill and an outline color, in the order of section 3. `GraffitiLook` is an immutable value
for one motif in one pair:

```gdscript
enum Motif { SPROUT, TWO_BIRDS, CLOSED_EYE }
const ON_WALL := Vector2(0.0, -4.0)     # the wall canvas's corner from the cell's top-left corner
const ON_TRUCK := Vector2(3.0, 20.0)    # the truck canvas's corner from the boxy truck's east picture's corner
static func on_a_wall(motif: Motif, pair: int) -> GraffitiLook
static func on_the_truck(pair: int) -> GraffitiLook          # the sprout alone (inbox #2291 in teal-magpie)
func outline_picture() -> StringName    # e.g. &"buildings/graffiti/sprout_wall_outline"
func fill_picture() -> StringName
func outline_color() -> Color
func fill_color() -> Color
```

It is in the data layer because a building (world) and a truck's look (simulation) both read it,
and it needs a line in `tools/layer_map.py` (`"src/city/graffiti_look.gd": "data"`, as
`tree_pictures.gd` has), since the folder's own layer is the world.

### `GraffitiSites` (world, new file `src/city/graffiti_sites.gd`, `extends RefCounted`)

The run's ordered sites: section 2 as code. Built once when a city is stood.

```gdscript
const ALLEY_CLEARANCE := 3      # tiles, each way, round the cell's own tile
const MOST_SHIFT := 6           # pixels, left or right
static func of(walls: BlankWalls, map: CityMap, run_seed: int) -> GraffitiSites
func count() -> int
func site(place: int) -> Site   # place 0 is the first tag of the run

class Site extends RefCounted:
	func wall() -> int          # the index of its front in the BlankWalls it was made from
	func col() -> int           # the building's column
	func tile() -> Vector2i     # the sidewalk tile in front of the cell
	func shift() -> float       # pixels along the wall
	func look() -> GraffitiLook
```

How `of()` works, in order:

1. For each wall `w` of `walls`, in order: the accepted cells are the indexes `i` where
   `cols(w)` holds both `cols(w)[i] - 1` and `cols(w)[i] + 1`, and no tile `t` with
   `map.tile_at(t) == GameEnums.TileType.ALLEY` lies within `ALLEY_CLEARANCE` tiles, each way, of
   `tiles(w)[i] + Vector2i.UP` (the cell's own tile, the building tile north of the sidewalk).
2. A wall with no accepted cell has no site. Otherwise its site is the accepted cell at index
   `posmod(hash("%d:%d:%d:graffiti-cell" % [run_seed, first.x, first.y]), accepted.size())`,
   where `first` is the tile of the wall's westmost accepted cell.
3. The site's key is `abs(tile.x - home.x) + abs(tile.y - home.y) + posmod(hash("%d:%d:%d:
   graffiti-order" % [run_seed, tile.x, tile.y]), CityMap.period() + 1)`, with `home` being
   `map.home_tile()`. Sites are sorted by key, then `tile.y`, then `tile.x`.
4. The site at place `r` gets `GraffitiLook.on_a_wall((r + s) % 3, (r + p) % 4)` with
   `s = posmod(hash("%d:graffiti-motif" % run_seed), 3)` and `p = posmod(hash("%d:graffiti-pair" %
   run_seed), 4)` (three and four read off `Motif.size()` and `Palette.GRAFFITI_PAIRS.size()`),
   and the shift `posmod(hash("%d:%d:%d:graffiti-shift" % [run_seed, tile.x, tile.y]),
   2 * MOST_SHIFT + 1) - MOST_SHIFT`.

It is in the world layer because it reads the fronts (`BlankWalls`, world) and the map (model),
and decides nothing over time.

### `GraffitiWalls` (simulation, new file `src/city/graffiti_walls.gd`, `extends Node`)

The one piece that knows both the sites and the count, and hands each front its tags. A node only
so that it lives and dies with the day's simulation and can be connected to the city's signal; it
has no `_process()` and draws nothing. `tools/layer_map.py` gets `"src/city/graffiti_walls.gd":
"simulation"` beside `poster_walls.gd`.

```gdscript
func setup(walls: BlankWalls, sites: GraffitiSites, spread: GraffitiSpread) -> void
func dress_for(_day: int, _spec: DaySpec) -> void    # CityDressing.day_dressed, as PosterWalls.dress_for is
func cover_at(tile: Vector2i) -> void                # step 5: PosterWalls.sheet_changed
```

`dress_for()` forgets the day's covered tiles and hands every front that has a site either its
tag, when the site's place is below `spread.tags_standing()`, or none: `walls.building(site.
wall()).hand_over_tags(...)`. It runs on every `day_dressed`, the walk's and the escape's alike,
after the posters' own `dress_for()` (connected after it), by which time the calendar has
photographed the dawn. `cover_at(tile)` does nothing unless `tile` is a standing tag's tile; then
it remembers the tile and hands that one front its tags without it. It listens to nothing else: not
to the resistance's progress changing, which is how a task done today changes no wall today.

### `Building` (world, `src/city/building.gd`): three small additions

```gdscript
## The tags sprayed on this front's blank ground-floor cells, handed whole by GraffitiWalls,
## which owns which tag stands where; this only draws them.
var _tags: Array[GraffitiSites.Site] = []

func hand_over_tags(tags: Array[GraffitiSites.Site]) -> void:
	# nothing when both the old and the new list are empty; else keep them and queue_redraw()

func _draw_tags() -> void:
	# nothing on an empty list or a burnt front (Condition.BURNT), as _draw_posters() does;
	# for each tag: at = _cell(tag.col(), 0) + GraffitiLook.ON_WALL + Vector2(tag.shift(), 0.0)
	#   _front_drawer.paint(self, tag.look().outline_picture(), at, tag.look().outline_color())
	#   _front_drawer.paint(self, tag.look().fill_picture(), at, tag.look().fill_color())
```

and one line in `_draw()`: `_draw_tags()` between `_draw_posters()` and `_draw_front_overlay()`.
So a tag is over the wall, its plinth and any sheet, outline first and fill over it (the fill's
drips run down over the outline), and under the door, the portico and the fire escapes, as a sheet
is. It is painted through the front drawer (`FrontDrawer.paint()`, which lays a picture of the
`buildings` page at a corner, tinted by a color), the seam a test hands a recording drawer
through. A building's `_draw()` is retained: it runs again only after `queue_redraw()`.

**The day's light and the worn days.** A tag is part of the front's own drawing, under the city's
one light (`City._daylight`, a `CanvasModulate` that runs from the midday light to dusk and takes
each act's cast), so it darkens toward dusk and takes the late acts' cast exactly as its wall and
its poster do, with no code of its own; the evidence's `grounds-day-and-dusk.png` shows the four
pairs at both ends. The wear of the later days (`Tuning.degradation_for(day)`, which cracks the
ground, litters it and shutters more shops) does not change a tag: it does not fade, crack or
drip further. What grows with the run is the count. The power going off does not change it either.

### How the pictures reach the atlas

Eight flat-white SVG layers, copied as they are from the evidence folder's `layers/`: six for the
walls to `art/buildings/graffiti/` (`sprout_wall_outline`, `sprout_wall_fill`, `two_birds_wall_
outline`, `two_birds_wall_fill`, `closed_eye_wall_outline`, `closed_eye_wall_fill`) and two for
the truck to `art/events/graffiti/` (`sprout_truck_outline`, `sprout_truck_fill`). Each is listed
in `assets/atlases/membership.json`: the six under the group `buildings` (the page a front and
its posters are drawn from, which is what `FrontDrawer.paint()` reads), the two under `events`
(the page the delivery truck is drawn from). A region's name is its path under `art/` without the
ending. `tools/bake-atlases.sh` bakes the pages, which are not checked in. The **svg-art** skill
governs the files and the membership list. Being white, a layer times a color is that color: the
tint is the `colour` argument of `FrontDrawer.paint()` on a wall and of the event drawer's
`paint()` on a truck, as a crowd car's near-white body takes its paint. No shader, no new page.

### Who builds what and hands it on

`SimulationBuilder.in_the_city()` (root, `src/simulation_builder.gd`, where the poster walls, the
events, the crowd and the blackout of a city are stood) does all of it:

```gdscript
var blank := BlankWalls.of(buildings, map)
posters.setup(blank, map, run, streets)                      # was (buildings, map, run, streets)
world.day_dressed.connect(posters.dress_for)                 # as today
var spread := GraffitiSpread.of(run.resistance(), run.header())
var graffiti := GraffitiWalls.new()
graffiti.name = "Graffiti"
simulation.add_child(graffiti)
graffiti.setup(blank, GraffitiSites.of(blank, map, run.header().run_seed()), spread)
world.day_dressed.connect(graffiti.dress_for)                # after the posters' connection
posters.sheet_changed.connect(graffiti.cover_at)             # step 5
# step 6: the events' surroundings are chained with .sprayed_by(spread)
```

Nothing asks the simulation for the graffiti node afterwards, so `WorldSimulation` (the holder of
a world's simulation parts) gets no new reader.

### The truck's side (step 6, after the delivery bodies are in the game)

- **The look says whether it takes spray.** `LookSpec` (data, the immutable value that says what a
  row is drawn as) gets a chained `taking_spray()` and the reader `takes_spray()`, set on the row
  or picture that is the boxy truck when the entry busy-marten, both delivery bodies, has built
  it. No line of code asks for the row's id or its picture's name.
- **The surroundings carry the spread.** `EventSurroundings` (simulation, the one value every live
  event of a world is set up in) gets `sprayed_by(spread: GraffitiSpread) -> EventSurroundings` and
  the reader `graffiti() -> GraffitiSpread`, whose default is `GraffitiSpread.none()`.
- **The event keeps its answer.** `EventInstance` (simulation) gets a field set where its picture
  variant is set today, in `setup()` and in `move_to()`: the pair's index when
  `definition.look().takes_spray()` and `surroundings.graffiti().sprays_the_truck_at(tile)`, else
  -1; read by `spray_pair() -> int`. It is asked of the spread once per placing, never per frame.
- **The vehicle's look draws it.** After the truck's body, when `spray_pair()` is not -1 and the
  picture drawn is the side view: the outline layer and then the fill layer of
  `GraffitiLook.on_the_truck(pair)` through the event drawer's `paint()` (which lays a picture of
  the `events` page in a rectangle, tinted), at the body picture's corner plus `ON_TRUCK`,
  mirrored with the body when the body is mirrored. The badge at the screen's edge and the
  thought bubble keep the clean picture.

What the truck's picture and its placing look like after busy-marten is not known here; the four
points are the contract, and the builder of step 6 reads that entry's code first.

### The dev flag `--tasks N` (data and root)

A run started on a later day with `--day` has no task done, so its walls are clean and nobody can
look at the graffiti. `--tasks N` (0 to 8, refused with a warning otherwise, as `--nerves` is)
starts the run with N tasks counted: `DevFlags.tasks_done()` (data, `src/dev/dev_flags.gd`),
carried by `RunConfig` (`src/run_config.gd`) and applied in `main.gd` where `--day` is applied,
by `run.resistance().set_progress(N)` before the first dawn is photographed. Its help line says
that five or more also offers the last night's sabotage, since that reads the same progress. The
**cli-tools** skill governs it.

### The seven architecture questions, answered once for the walls

1. Layers: as headed above; each piece sits in the lowest layer that holds everything it reads.
2. Dependencies point down: simulation (`GraffitiWalls`) reads world (`BlankWalls`,
   `GraffitiSites`, `Building`) and model (`GraffitiSpread`); world reads model (`CityMap`) and
   data (`GraffitiLook`, `Palette`); model reads model.
3. Everything is handed in by `SimulationBuilder`; nothing is fetched. No group lookup, no
   autoload read, no stateful static.
4. Reuse: the blank-wall list and the front test are the posters' own, moved to `BlankWalls` and
   shared; the drawing goes through the existing `FrontDrawer.paint()`; the tint is the cars' way;
   the dawn count is the resistance part's existing field.
5. No branch on a row's id or a picture's name: a front draws what it is handed, a look says
   whether it takes spray.
6. Each piece is built in a test with plain values: `GraffitiSpread` over a resistance part and a
   header, `GraffitiSites` over a hand-filled `BlankWalls` and a drawn map, `GraffitiWalls` over
   fronts that record what they are handed, a `Building` with the recording front drawer. No
   scene tree is needed for the first two.
7. `docs/ARCHITECTURE.md`'s listing gets the five new files; `docs/CITY.md` the rule beside the
   posters' paragraph; `docs/GRAPHICS.md` the pictures beside "Posters".

## 5. What it costs, and how each cost is measured

**To store: nothing.** No run part, no key in the save, no save version. The one number read
(`_dawn_progress`) is saved today. Measured by the save's own suite: a run saved and loaded shows
the same count (section 6), and a save written on the branch holds the same keys as one written
on main for the same run.

**To stand a city: one pass over the blank walls, once per city scene.** Reading every building's
blank cells, the front test, the two checks, the hash picks and the sort of about seventy sites
took 9 to 18 milliseconds in the third probe (*measured*: three cities, five passes each, with
other Godot processes running beside it; `probes-fable/graffiti_plan_cost.out.txt`). The posters
pay for the reading of the cells and the front test today, and with `BlankWalls` shared they are
paid once for both, so the graffiti's own share is the alley check (about 230 cells by 49 tile
reads) and the sort. It happens at dawn, behind the day's opening, never in a frame of a walk.
Measured by the builder with the same probe pattern, `Time.get_ticks_usec()` round
`GraffitiSites.of()`, on main and on the branch.

**To draw: two tinted pictures a tag, in a drawing that is already there.** A tag adds two
`draw_texture` calls to its building's retained `_draw()`, from the `buildings` page that the
front's walls, windows and posters are drawn from, on the same canvas item: no new texture, no
new node, no new canvas item, no shader, nothing per frame. With every task done that is 48 draw
commands in the whole city on 24 buildings, and at most 4 on the screen (*measured*: never more
than two tags in view at once). A front is drawn again only when it is handed a change: once at
dawn for each front with a tag, and once for one front when a sheet over a tag is pasted or torn.
Measured by counting through the recording front drawer (`tests/recording_front_drawer.gd`, which
records every picture a front is told to paint): the paints of a front with a tag minus the same
front without are two, and a second `dress_for()` with the same count asks no front to draw
again. A sprayed truck adds two pictures from the `events` page to its look's drawing, which is
the page its body comes from; the pattern of `tests/probes/brisk_koala_idle_redraws.gd` (which
counts the `_draw()` calls and pictures of an event standing idle) shows that a sprayed truck
standing still asks for no more redraws than a clean one.

**On the pages: eight small pictures.** The evidence's README counts 19 KiB of pixels trimmed for
all eight, six on `buildings` and two on `events`. Measured by baking before and after
(`tools/bake-atlases.sh`) and reading the two pages' sizes in pixels and bytes from
`assets/atlases/baked/bake_manifest.json` and the two PNG files; the builder of step 1 states
both in the pull request, and whether either page grew a row or a column.

**A further pair of colors costs two colors and no picture.**

## 6. The tests

Each suite tests the one module it is named for and hands it fakes or plain values for the rest
(the **writing-tests** skill). Drawn walls are a hand-laid street map and fronts that answer a
fixed list of blank cells, as `tests/test_posters.gd` builds them (`FakeStreetMap`, its `_Front`
that overrides `blank_ground_floor_cells()`). Run state is set through the game's own writers:
`ResistanceRunState.complete()`, `photograph()` and `give_back()`. No test states a table's cell;
each holds a relation the table must keep. What a route shows is a measurement and stays a probe.

**`tests/test_graffiti_spread.gd`** (`GraffitiSpread` over a real resistance part and header)

| test | what it holds | what breaks it |
|---|---|---|
| no task, no tag | with nothing counted, `tags_standing()` is zero | a table whose first cell is not zero |
| each task adds tags | for every count from one to the table's end, more tags stand than at the count before; past the end the count stays | a flat step; an index past the table (the escape's nine) |
| a task counts from the next dawn | a task completed and not yet photographed changes nothing; after `photograph()` it does | reading the live `progress()`, which would spray a wall in her view |
| a lost day gives the tags back | completed, then `give_back()`, then the dawn: the count is as before | counting a task of a day she lost |
| reading a mark adds nothing | a step completed without progress (a pickup) leaves the count | counting completed steps in place of progress |
| step 6: no task, no sprayed truck | with nothing counted no tile of several hundred is sprayed | a share that does not read the count |
| step 6: a truck sprayed stays sprayed with more tasks | every tile sprayed at a count is sprayed at every higher count, same day | a roll keyed on the count |
| step 6: no truck is sprayed on the truck task's day | on day 7 with day 6's task counted, no tile is sprayed | a share that starts at one task, which marks or mismarks the package's truck |
| step 6: the same run sprays the same trucks | same seed, day and tile answer the same twice; another seed differs on some tile | an unseeded roll |

**`tests/test_blank_walls.gd`** (`BlankWalls` on a drawn map; step 2). The front rule moves here
with its decoys from the posters' suite: a lot facing the south sidewalk, one facing the
sidewalk's inner lane, one facing a park and one in a junction give no wall; a front's cells come
west to east with the tile in front of each. Broken by a front test that accepts a lot facing
anything but a street's north sidewalk.

**`tests/test_graffiti_sites.gd`** (`GraffitiSites` over a hand-filled `BlankWalls` and a drawn map)

| test | what it holds | what breaks it |
|---|---|---|
| blank wall on both sides | walls of one and two cells give no site; a three-cell wall's site is its middle; in a wall with a gap only a cell with both neighbors is taken | dropping check 1: a tag beside a door, a shop or a fire escape |
| clear of an alley | an alley tile one, two or three tiles from a cell refuses it; four away does not | dropping or shrinking check 2 |
| one tag to a front | a ten-cell wall gives one site | a wall filling up |
| nearest her door first | a site more than a block and a street nearer her door than another comes before it | a random or far-first order |
| the same seed, the same sites | built twice from one seed: the same tiles, columns, looks and shifts in the same order; another seed gives another order | a random number generator in place of the hashes; an order read off a dictionary |
| twelve in a row are twelve looks | any twelve neighbors in the order are twelve different looks, and two neighbors share neither motif nor pair | independent random looks |
| the shift keeps to plain wall | every site's canvas, shifted, stays clear of the far 8 pixels of the neighbor cell on either side, which a fire escape's bracket can take | a larger shift |

**`tests/test_graffiti_walls.gd`** (`GraffitiWalls` over fronts that record `hand_over_tags()`)

| test | what it holds | what breaks it |
|---|---|---|
| clean walls with no task | dressed with nothing counted, no front is handed a tag | a tag for a player who never helps |
| the first of the order stand | with a count of *k*, exactly the fronts of the first *k* sites hold a tag | an off-by-one; a count applied per wall |
| a tag stays and a task only adds | dressed at one count and then the next: every tag of the first is handed again with the same column, look and shift, and three more | an order or a look keyed on the day |
| a task done today changes no wall today | progress earned after `dress_for()` hands no front anything | listening to the progress signal |
| more tags than sites | a count above the number of sites tags every site once and fails nothing | an index past the list in a small or authored city |
| step 5: covered until the next dawn | `cover_at()` on a standing tag's tile hands its front its tags without it, on any other tile hands nothing; the next `dress_for()` brings it back | a tag floating over a sheet she just tore; a cover that outlives the day |

**`tests/test_building_graffiti.gd`** (a `Building` set up by hand, with the recording front drawer)

| test | what it holds | what breaks it |
|---|---|---|
| outline, then fill, in the pair's colors | a handed tag is two paints, the outline picture and then the fill picture, at the cell's corner plus `ON_WALL` plus the shift, each in its color | the layers swapped; a lost tint; a wrong corner |
| under the door and the fire escapes | the two paints come before every standing overlay of the front | a tag drawn over a fire escape's platform |
| a burnt front shows none | `show_condition(BURNT)` leaves no tag picture; lived-in again, it is back | a tag on a burnt shell |
| a tag moves nothing else | the front's other pictures, in order, are the same with a tag and without | a tag that takes a front roll or a ground-floor substitution |

**`tests/test_posters.gd`**: the drawn walls rig hands `PosterWalls` a `BlankWalls` (step 2, no
rule changes). Step 5 adds: a crew's sheet and a tear each say which cell changed
(`sheet_changed` with the tile), and a dawn's pasting says nothing. Broken by a dawn that covers
every tag it pastes under.

**`tests/test_simulation_builder.gd`** (the suite that stands a whole city's simulation)

| test | what it holds | what breaks it |
|---|---|---|
| the city's fronts carry the run's count | a city stood for a run with tasks counted paints tag pictures on as many fronts as `tags_standing()`, and on none with no task | the node not stood, not connected, or connected before the dawn is photographed |
| graffiti changes no sheet | the same seed dressed through the same dawns with no task and with eight: `run.posters().to_data()` is equal | graffiti drawing from the posters' stream or writing the posters' state |

**`tests/test_save.gd`**: a run with tasks counted, saved and loaded, answers the same
`progress_at_dawn()`. Broken by a reader of something the save does not hold.

**`tests/test_run_config.gd`** (and the dev flags' own checks): `--tasks` is carried, held to 0
to 8, and a word that is not a number is refused with a warning and changes nothing.

**Step 6**: `tests/test_look_spec.gd` (`taking_spray()` keeps every other answer of the look and
returns a copy), `tests/test_event_views.gd` (a sprayed truck's side view paints the two layers
after its body in the pair's colors, mirrored with it; a clean one and a row that takes no spray
paint none; the answer is the same after the event is streamed out and in again).

**What no test sees**, and a picture in the pull request shows instead (the **verify** skill): that
a tag reads over each of the five kinds of sheet; that it sits right on the plinth line of each
wall color; that a tag is over its sheet and not under it, since sheets are not painted through
the front drawer; the truck's sprout at the size on screen in play. For these: `--seed S --day 10
--tasks 4` with a screenshot of a front near her door, at midday and at dusk.

**The probe that goes with it.** `tests/probes/` gets one probe made from `probes-fable/
graffiti_plan_view.gd`, reading the real `GraffitiSites` and `GraffitiSpread` in place of its own
copy of the rules, and its printed table goes into a folder under `docs/evidence/` with the pull
request of step 4. Its header says what makes its figures stale: the tables, the checks, the
order, the city generator, the route tree, the view box.

## 7. The steps

One mechanism a pull request. Each says what it touches, what it needs first, and where it stands
against the builders at work now: the fire in the game (changing the windows in
`src/city/building.gd`), the crowd's wheels, the parents in the game, and the delivery bodies (the
entry busy-marten, both delivery bodies), which come after the police car.

**Step 1. The eight pictures are on the pages.** Art only; no code draws them yet.
- Touches: `art/buildings/graffiti/` (six new SVGs), `art/events/graffiti/` (two new SVGs),
  `assets/atlases/membership.json`, `docs/GRAPHICS.md` (beside "Posters": what the layers are, that
  they are white and tinted, the sizes).
- Skills: **svg-art**, and **illustrated-png**, which the hook names for the membership file.
- Needs nothing. Starts now, before or beside every one of the four builders: its only shared file
  is the membership list, in two groups' own lines.
- States in the pull request: the two pages' sizes before and after the bake.
- If a check refuses a region nothing draws, the six wall pictures go into step 4 and the two
  truck pictures into step 6, and this step is dropped.

**Step 2. The blank street walls are found once.** A move with no change in play.
- Touches: `src/city/blank_walls.gd` (new), `src/city/poster_walls.gd` (its `setup()` takes the
  walls; `_is_a_front()` moves), `src/simulation_builder.gd`, `tests/test_blank_walls.gd` (new),
  `tests/test_posters.gd` (its rig hands the walls; the decoys move), `docs/ARCHITECTURE.md`.
- Needs nothing. Starts now; shares no file with the fire's `building.gd`, the wheels or the
  parents. If another open pull request also edits `simulation_builder.gd`, the second to merge
  merges main.
- Shows no change: the posters' suite passes with its checks as they are, and the poster density
  probe (`tests/probes/merry_elk_poster_density.gd`) prints the same lines on main and the branch.

**Step 3. `--tasks N` starts a run with tasks counted.**
- Touches: `src/dev/dev_flags.gd`, `src/run_config.gd`, `src/main.gd`, `tests/test_run_config.gd`
  and the dev flags' checks, `docs/ARCHITECTURE.md` ("Dev flags and release builds").
- Skills: **cli-tools**.
- Needs nothing. Starts now. `main.gd` is a file the parents' builder may also have open: a merge
  of main, two lines beside `--day`'s.

**Step 4. Tags stand on the walls by the tasks counted at dawn.** The mechanism itself.
- Touches: `src/run/resistance_run_state.gd` (`progress_at_dawn()`), `src/run/graffiti_spread.gd`
  (new, with `tags_standing()` only), `src/palette.gd` (`GRAFFITI_PAIRS`),
  `src/city/graffiti_look.gd` (new, the wall half), `src/city/graffiti_sites.gd` (new),
  `src/city/graffiti_walls.gd` (new, without `cover_at()`), `src/city/building.gd` (the field,
  `hand_over_tags()`, `_draw_tags()`, one line in `_draw()`), `src/simulation_builder.gd`,
  `tools/layer_map.py` (two lines); the suites of section 6 for the spread, the sites, the walls,
  the building, the simulation builder and the save; one probe and its evidence folder;
  `docs/CITY.md` (a paragraph after the posters'), `docs/ARCHITECTURE.md`; the entry amber-plover
  leaves the queue and its record is written (the **committing** skill).
- Skills: **city**, **cues** (for `palette.gd`), **designing-classes**, **godot**, **balance**,
  **writing-tests**, **verify**.
- Needs steps 1 and 2, and step 3 for its pictures.
- **Starts after the fire in the game has merged.** Both change `building.gd`: the fire is in the
  windows, this adds three hunks beside the posters' (near `hand_over_posters()`, near
  `_draw_posters()`, and the line after `_draw_posters()` in `_draw()`). The hunks are apart, but a
  two-thousand-line file under two builders at once is a merge nobody needs. Nothing here waits for
  the wheels, the parents, the police car or the delivery bodies.
- The truck's methods and the truck's half of `GraffitiLook` are left out of this step, so that no
  member is on main that only a test calls (`tools/check_test_only_members.py`).

**Step 5. A sheet pasted or torn in her view covers its tag until the next dawn.**
- Touches: `src/city/poster_walls.gd` (the signal `sheet_changed(tile)`, emitted where a crew
  pastes a sheet and where a sheet is torn, not at dawn), `src/city/graffiti_walls.gd`
  (`cover_at()`), `src/simulation_builder.gd` (one connection), `tests/test_posters.gd`,
  `tests/test_graffiti_walls.gd`, `docs/CITY.md`, `docs/MECHANICS.md` ("Tearing a poster down": a
  sprayed sheet tears like any other, and its tag goes with it for the day).
- Needs step 4. Waits for none of the four builders.
- Until it merges, a tag stays in sight over a sheet torn or pasted in her view. That is the one
  wrong picture step 4 can show, so step 5 follows it closely.

**Step 6. The parked delivery truck is sprayed by the same count.**
- Touches: `src/run/graffiti_spread.gd` (`TRUCK_QUARTERS`, `sprays_the_truck_at()`,
  `truck_pair_at()`, `none()`), `src/city/graffiti_look.gd` (`on_the_truck()`, `ON_TRUCK`),
  `src/events/data/parts/look_spec.gd`, `src/events/data/event_catalogue.gd` (the row's look),
  `src/events/simulation/event_surroundings.gd`, `src/events/simulation/event_instance.gd`, the
  file that draws the boxy truck once busy-marten has built it (today
  `src/events/simulation/views/event_vehicle_look.gd`), `src/simulation_builder.gd`,
  `tests/test_graffiti_spread.gd`, `tests/test_look_spec.gd`, `tests/test_event_views.gd`,
  `docs/EVENTS.md` (the delivery truck's row in the catalogue), `docs/GRAPHICS.md`; the third item
  of the entry quiet-bunny and the truck item of the entry pebbly-squirrel leave the queue.
- Skills: **events**, **cues**, **designing-classes**, **godot**, **balance**, **writing-tests**,
  **verify**.
- Needs step 4 (the spread) and step 1 (the two pictures).
- **Starts after the delivery bodies are in the game**, which is after the police car: the boxy
  truck's picture, its corner and which trucks are boxy are that work's, and `ON_TRUCK` is
  measured from its east picture. Its probe is `probes-fable/graffiti_plan_trucks.gd`, run again
  on the trucks as they then are, since the count of today's one body is not the count of boxy
  trucks.

Order: 1, 2 and 3 in any order and at once; 4 after 1, 2 and the fire; 5 after 4; 6 after 4 and
the delivery bodies. Steps 5 and 6 do not touch the same lines and can be open together.

## 8. For the player

Two points that the player's recorded words do not answer and that are theirs. Neither holds up a
step.

1. **Late in a run a tag is almost always over a poster, and almost never on bare wall.** By day
   12 the regime's sheets cover nearly every blank wall, and a tag stands on the same blank walls,
   so 99% of the tags are sprayed over a sheet from then on (70% on day 7). The player's words name
   both the buildings and the posters (inbox #2259 in fluffy-finch). **My pick: leave it so.** A
   sign is broader than a sheet and lies on the wall on both sides of it; a sprayed sheet is the
   stronger picture of a resistance; and a tag returns to bare wall wherever she or nobody has left
   the wall bare. The other ways cost more than they give: keeping some cells free of sheets
   changes what the posters paste for a seed, and a second kind of site off the posters' ground (a
   wall that faces a park or a square) is a new rule, a new look at those faces, and tags in the
   places she goes to rest.
2. **Only the boxy delivery truck is ever sprayed; the plain van is always clean.** The sprout on
   the truck is drawn for the boxy truck's side, the pictures the player has seen show it there,
   and the two bodies came after the player's words on the clean and the sprayed truck (inbox #2258
   in fluffy-finch). **My pick: the boxy truck only**, until a sprayed plain van has been drawn
   and shown.

What the entry pebbly-squirrel, the three signs in four color pairs, still has open (the two
birds on the truck, whether the smaller size on the walls is right, the redrawn sprout) stays that
entry's: each changes a picture and no rule here.

**Proposed, not asked for**, and open to overturn by a playtest: three tags a task and twenty-four
at most; nearest her door first; no truck before two tasks, then one in two, then three in four
from five; a tag covered for the day by a sheet pasted or torn in her view and back at dawn; a
policeman who minds no tag.

## What this design did not look at, and where it is least sure

- **No tag has been seen in a run.** The pictures the player said yes to are put together from the
  art, and the probes count boxes in view. How a sign reads over each of the five kinds of sheet
  (the evidence's README finds the birds tangle with the leader's face, and never tried the pale
  notices), at dusk and in the last act's light, is seen first in step 4's screenshots.
- **The mix of wall and poster** (the first point above) follows from the posters' rates, not from
  a choice made here, and moves if those rates move.
- **The truck is the thinnest part.** The trucks are few (*measured* 0.3 to 0.7 in view a route),
  the two bodies are not in the game, the director's trucks sent ahead of her are not in the
  count, and the shares are picks. Step 6 measures again before it settles them.
- **The probes walk every route of the day's tree, not a played day**, with her at each cell's
  middle and no sheet torn; the order key in the probe hashes a wall's first cell where the design
  hashes the site's own tile. The figures are of the right size and not exact.
- **Burnt fronts with a site were not measured**: the probes' runs carry no scars, so no front was
  burnt. A burnt front hides its tag and shifts nothing.
- **Authored scenes** (the scene recipes' stretches of city) stand their graffiti by the same
  call; whether a stretch's home tile gives a sensible order there was not looked at, and the
  count is zero in every recipe that sets no progress.
