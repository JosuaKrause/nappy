# sandy-hawk — Day 2 is a tutorial day: the remembered way, the park spoiled, and one street on to a new park · 2026-12-04 · not from an entry

The design as it stood when merry-lark closed, kept whole: the records of the entry cite its sections and its picks by number.

Design only (Fable). Code: Sonnet. Review: Opus. Nothing new is drawn, so there is no drawing work.
Written 2026-12-03 for inbox #1954, and reconciled the same day with the route rules: a route to a
park ends at the park's junction on one end cell, the park's own streets are not on it, and no route
crosses or runs beside another open park (inbox #1950 in lilac-koala; the records quiet-hedgehog and
tiny-toad on main, and spry-tapir in pull request #1968), and the yellow kerb tint is drawn on every
day (inbox #1953 in misty-panda; the record feathery-otter). Section 13 lists every point where this
design and those rules touch and how each is settled. Read with CLAUDE.md and the skills city,
events, cues, balance, designing-classes, writing-tests, playtest-feedback, and, before the
telemetry part is built, telemetry.

## 0. What blocks, and what does not

**No question blocks the first pull request.** Every pick in section 11 is built on and is the
player's to overturn by playing (inbox #1831 in dotted-raven).

**One choice is costly to undo, and it is named here so the orchestrating session can decide whether
it goes on the board before the first pull request merges: where the second park stands.** The
generator lays it, which moves every generated city. `GameSave.FORMAT_VERSION` (the number a build
compares before it reads a save; a save names the blocks, tiles and arcs of its seed's city) goes to
3, so a run saved before it starts over, and every suite, golden walk and run-log baseline that pins
a seed's city is re-picked. Moving the park later moves every city again at the same price.

- **The pick:** the second park is the block diagonal to the far junction of the one street on from
  day 1's park junction, with a street of its own straight on (section 4): 22 marked streets and 14
  plain blocks against day 1's 16 and 11.
- **Why this design does not ask first:** the player's words already ask for a laid park. "build a
  park that can always be the tutorial" (merry-wombat #1838), "let's have one park relatively close
  ... that also teaches day two to go somewhere else" (curly-moose #819), "day 2 should also still be
  tutorialized" (#1954). Day 1's park moved every city the same way (the record golden-sparrow).
- **What keeps it to one move:** the first pull request starts with the generator probe (section
  12), which reads what the second ground costs before any fixture is re-pinned, and that pull
  request holds the generator's final acceptance test for the ground, so no later pull request of
  this design changes which cities a seed gives.
- **When it becomes a question:** if the probe's gate fails for the pick and for its one alternative
  (section 12, step 2), the place of the second park goes on the board with the numbers.

**Names this design invents**, each said once here. **The remembered streets**: day 1's four lesson
streets (`TutorialRoute.lesson_streets()` of day 1's route). **The park junction**: the junction on
the corner of day 1's park where day 1's route ends (the last of its `junctions()`). **The spur**:
the street that goes on from the park junction along day 1's park, which is day 1's park street
(`TutorialGround.park_street_key()`), and its far junction. **The leg**: the one street on from the
park junction, away from day 1's park. **The second park**: the park day 2's route ends at. **The
second park's street**: the street that goes on from the leg's far junction along the second park,
as day 1's park street goes on along day 1's park. **The end cell** is the route rules' own name:
the first sidewalk cell beside a route's last junction box that touches its park, where she steps
off toward the grass.

## 1. What was asked

**The player, inbox #1954 (chat, 2026-12-03, while playing main):**

> I think day 2 should also still be tutorialized -- there are more lessons to place. also placing a
> lesson to show the previous day's park is now spoiled

**The player, appended to #1954 the same day**, answering the orchestrator's two ways to show day 1's
park spoiled (the walk passes it in sight before the route turns to another park, or a day-2 opening
shot of it):

> yeah, no opening shots after day 1 -- the player will remember the park and try to go the same
> route again

**Read as:** day 2 gets authored lessons on a guaranteed route, as day 1 has. The spoiled-park lesson
is met by walking the way she remembers: yesterday's route still leads to day 1's park, shows it
spoiled and still walkable, and the day teaches going somewhere else from there. No opening shot on
day 2 or later; that option is closed by the player's words, not parked.

**The words this builds on, all already recorded:**

- The lesson list (curly-moose #819): "a) they should go to a park to get the baby sleeping b) they
  should avoid objects that cause noise c) they should turn around when there is a deadend / both
  sidewalks are blocked d) they should cross the street when one sidewalk is blocked e) they should
  time their approach for moving obstacles f) they cannot go the same way every day".
- "2) also, let's have one park relatively close 3) that also teaches day two to go somewhere else
  (player can just retry the same path again and will find the park blocked)" and "9) dead end in
  day 2 sounds good as well" (curly-moose #819).
- "spoiled actually teaches the lesson. there should be a path that touches the first day's park so
  the player learns this lesson (since they are free to go to it again)" (minty-dolphin #834).
- The loud car accident: "yes, let's keep things light on day 1. move it to day 2" (minty-dolphin #834).
- "we can teach multiple things in a day if we make things progressively harder" (minty-dolphin #834).
- Day 1's shape, which day 2 copies: lessons are "static placement of obstacles at dawn to the park
  we want the player to go ... the player can at any time walk a different route and placement will
  happen normally for non-tutorial paths"; the route is sealed past its first block, "just both
  sidewalks need to be blocked -- no valid route goes off of the tutorial route past the first
  block" (gentle-owl #1253).
- "before placing any other parks etc. build a park that can always be the tutorial ... mark the
  streets on its route so no hard barriers (eg buildings) that exist throughout can be placed
  later" (merry-wombat #1838).
- "what we want to teach is how the player can figure out how to get to a park ... making the
  player rely on things that won't exist after the tutorial doesn't teach anything" (merry-wombat #1841).
- The route rules (inbox #1950 in lilac-koala): "route calculations should stop when they touch a
  park. a street adjacent to a park is not on a route."
- The tint (inbox #1953 in misty-panda): "we can keep the tint for now and as the tutorial improves
  through playtests maybe we will reach a point where we can remove it" and "but for now let's keep
  it on all days". So the route's yellow kerb tint is drawn on day 1 and day 2.

## 2. What day 2 is on main

Day 2 is an ordinary act-I day with three leftovers of the day-one work (the record
grassy-beaver-rosy-trout, "Day two's open walk and dead end"):

- **Day 1's walk is left open, only if she settled in the tutorial park.** The spec setting
  `DaySpec.leaves_the_tutorial_walk_open()` (true on day 2 alone) makes `City` ask the run's calendar
  whether she settled in the tutorial park and, if so, hand day 1's route on as
  `DayStreets.tutorial_walk_left_open()`. Its four lesson streets then carry no seal and no closure,
  and the day's rows keep one sidewalk of each open (`OneSidewalkOpenRule`). The street along the
  park is a street like any other beside a used park and may carry a seal. It is "a path, not a
  route": nothing is authored on it, ordinary rows stand on it, the tint marks a street of it only
  where one of day 2's branches happens to run along it, and there is no bubble and no hold of the
  event director.
- **The park is spoiled and off day 2's tree** like any used calm area (`DawnSpoilers`, the dawn
  phase that stands noisy rows on a grid over a calm area she settled in this act;
  `ClosurePlanner.calm_to_shut()`, which takes such an area off the day's route tree).
- **The loud car accident may seal a street from day 2** (`car_accident`, two cars locked across the
  carriageway, intensity 50 inside its band with a 72px shoulder), on any street off the tree the
  ordinary seal pass rolls it for. Nothing places it where she meets it.
- **A dead end at the doorstep exists by chance**: a side street at her own street's junctions with
  both sidewalks shut, in most cities, built by nothing.

Day 2 hands no tutorial route to anything: no wrong-way bubble, no way-to-park bubble, the event
director runs its ordinary bag from the door (the cyclist, the first thing that can end the day, is
in it from day 2), she is put down facing south, cars drive from the first frame.

**The player's lessons, and where each is taught by placement today:**

| Lesson (curly-moose #819) | Taught by placement |
|---|---|
| (a) a park puts the baby to sleep | day 1, the route and its park |
| (b) avoid noise | day 1, the market stall across the street, then the dog walker on her sidewalk |
| (d) cross when her sidewalk is blocked | day 1, the delivery van (no cars), then a crosswalk with cars |
| (e) time a moving obstacle | day 1, the yeller pacing her sidewalk |
| (c) turn around at a dead end | **nowhere**: day 1's side streets are shut at their mouths, which teaches reading a shut mouth, not walking into a street and back out |
| (f) not the same way every day; day 1's park spoiled | **nowhere on purpose**: only a player who retries the old path unprompted finds it |
| the loud car accident (moved to day 2) | **nowhere**: it is rolled as a seal somewhere off the tree |

## 3. The design in one page

**Day 2 walks a tutorial route of its own, laid by the generator with day 1's.** It is day 1's route
as far as day 1's park, and then one street on to a second park:

- **The remembered streets**: the one lesson street along her own street's corridor, the bend, and
  the long run of three to the junction on the corner of day 1's park. Same streets as yesterday,
  with day 2's things on them; her own street leads to them as it did.
- **The park junction**: where day 1's route ends. She arrives, the park is beside her, spoiled, a
  noisy thing standing in the corner she looks into. Day 2's route crosses this junction box and
  takes nothing else of that park: no street of day 1's park is on it.
- **The leg**: one street straight on from the park junction, away from day 1's park, between two
  plain blocks, to a junction whose far corner touches **the second park** (laid by the generator, a
  one-block park with a playground, two blocks from day 1's park). The route ends at that junction,
  as every route to a park ends at the park's junction: its end cell is the first sidewalk cell of
  the second park's street beside the box, and the grass is one step off it. The tint runs along
  the leg and stops at that box, so the way to another park is open from the spoiled one and marked
  the way every day's way is.
- **The second park's street**: straight on from the leg along the park, open and empty, not on the
  route and not tinted, exactly as day 1's park street is on day 1. She can step onto the grass
  anywhere along it. Its far junction is shut three ways.
- **The spur**: day 1's park street. On day 2 it stays what it is on day 1, open and empty, ending
  at its far junction where the three ways on have both sidewalks blocked. A player who goes on
  along the spoiled park, or through it, meets the dead end there and turns around.

Example, the shape where the first run leaves east and the long run goes north; the other three
shapes are its mirror images. Junctions are (column, row), blocks (x, y), the home's block (5, 5):

~~~
           col 5       col 6       col 7       col 8       col 9       col 10
row 2                  +-----N-----J5----E-----+-----------+
                       |           |           |           |
                       X     A     S5  plain   Y     B     Z   plain*
                       |           |           |           |
row 3                  +-----W-----P#####S6####J6....S7....J7----------+
                       |           #           |           |
                       |   plain   S4  plain   |  plain*   |   plain*
                       |           #           |           |
row 4                  +-----------J3----------+-----------+
                                   #
                                   S3
                                   #
row 5      +-----------+-----------J2
           |  home's   |           #
           |  block    |   plain   S2
           |           |           #
row 6      W0###door###J0####S1####J1--(crash)-+
~~~

`#` is the way she walks: her own street from her door to J0 (never tinted, it is on no tree), then
day 2's route, tinted: the remembered streets S1 to S4 and the leg S6. P is the park junction,
(7, 3). A is day 1's park, block (6, 2); B the second park, block (8, 2). S5 is the spur, J5 its
dead end. `.` is S7, the second park's street, and J7 its far junction: open, empty, not route. N,
W and X are the other streets of day 1's park; Y and Z the second park's west and east streets. The
three blocks marked `plain*`, (8, 3), (9, 3) and (9, 2), are the ones newly kept plain residential.
"(crash)" is the loud car accident in the mouth of the street straight on past the bend. In the
code's terms S1 to S4 are day 1's `lesson_streets()` 0 to 3, J0 to P its `junctions()` 0 to 4, S5 its
park street and J5 that street's far junction.

**Day 2's progression, in the order she meets it:**

| # | Where | What she meets | What it teaches | Whose |
|---|---|---|---|---|
| 1 | her door, her own street | she is put down facing the way she remembers; the tint starts at the first junction, as yesterday | the same way starts the same | the player's (#1954 addition) |
| 2 | the bend (J1) | the loud car accident in the street straight on, where yesterday a silent pair of obstacles stood | a blockage can be loud: keep off it, do not go and look | the player's (minty-dolphin #834) |
| 3 | the second street (S2) | a food cart at the curb of her sidewalk | a thing on her sidewalk is not always a wall: squeeze past on the building side | proposed |
| 4 | the third street (S3) | a repair crew's van and coned manhole across her sidewalk | cross when her sidewalk is blocked, now with cars | proposed (repeats (d) with traffic) |
| 5 | the park junction (P) | day 1's park, spoiled, a noisy thing in sight at its corner | yesterday's park is spoiled | the player's (#1954) |
| 6 | the spur (S5, J5) | the street along the park ends with both sidewalks blocked every way on | (c) turn around at a dead end | the player's (curly-moose #819) |
| 7 | the leg (S6) and the second park | the tint goes one street on and stops at the park's corner; the park tree bubble when the new park comes into view | (f) go somewhere else | the player's (curly-moose #819) |

Lesson 6 is met by a player who goes on past or through the spoiled park. A player who turns with
the tint at the park junction does not meet it there; section 6 says why this is the pick and what
the alternative costs.

**What is never shown on day 2** (#1841, #1954): no opening shot, no sign, no arrow at the start, no
aid that exists only on day 2. Everything she reads is what later days show: the tint, obstacles
closing a mouth, things standing in a park, the meter, the caret and the halo, and the thought
bubbles that already exist.

## 4. The second day's ground: what the generator guarantees

**`TutorialGround`** (`src/city/tutorial_ground.gd`, model: a pure function of the main road's
corridor, the city's seed and the home's block, which works out day 1's five junctions, its park,
the park street and its far junction, eleven blocks kept plain residential and sixteen marked
streets) lays the second day's ground with the first:

- **The leg's far junction** (J6): one step from the park junction in the first run's direction
  ("across", away from the home's column), same row. The leg itself is already marked: it is a side
  street of day 1's route at the park junction.
- **The second park's street** (S7) and its far junction (J7): one more step in the same direction,
  the street straight on, as day 1's park street is the street straight on from day 1's last lesson
  street.
- **The second park** (B): the block beside S7 on the side away from the home in the long run's
  direction. Its near corner touches J6's box diagonally, it lies in day 1's park's row with one
  plain block between them, and the leg runs along neither park.
- **Marked streets**: the three other arms of J6 (S7 among them) and the three other arms of J7, as
  the side streets of day 1's route and the arms at its park street's far junction are marked, so no
  lasting hard barrier is built on them and a seal closes each at its mouth. Twenty-two marked
  streets against day 1's sixteen.
- **Claimed blocks**: by the existing rule (both blocks along every marked street, the parks
  excepted), three more plain residential blocks, the one diagonal to B across J6 and the two past
  J7, and B itself as a park. Fourteen plain blocks and two parks against eleven and one.

By hand from `TutorialGround._init()` and its marking and claiming rules, the home at (5, 5):

| Shape | A | P | J6 | J7 | B | newly plain |
|---|---|---|---|---|---|---|
| east, north | (6, 2) | (7, 3) | (8, 3) | (9, 3) | (8, 2) | (8, 3), (9, 3), (9, 2) |
| east, south | (6, 9) | (7, 9) | (8, 9) | (9, 9) | (8, 9) | (8, 8), (9, 9), (9, 8) |
| west, north | (4, 2) | (4, 3) | (3, 3) | (2, 3) | (2, 2) | (2, 3), (1, 3), (1, 2) |
| west, south | (4, 9) | (4, 9) | (3, 9) | (2, 9) | (2, 9) | (2, 8), (1, 9), (1, 8) |

**Why B may stand there**, to be checked by the generator's second opinion and not assumed: it is two
blocks from A, outside A's eight-block ring; in columns 8 or 2 and rows 2 or 9, inside the ring
where calm ground may sit (`CityGenerator._calm_may_sit_here()`: blocks 1 to 9 on both axes, clear of
the two columns beside the main road, far enough from the home); never beside the main road (the
first run leaves away from it); farther from the home than A. None of the newly claimed blocks is in
the map's outermost ring.

**Why the second park has a street of its own.** A route ends on an end cell, and the end cell stands
on one of its park's streets beside the last box. That street can carry no mouth seal: the body on
its park-side sidewalk would stand on the cell she steps off on (day 1's own reasoning, the record
quiet-hedgehog, its second pick). So day 2's route treats S7 as day 1's treats its park street: open
and empty, its far junction's three other arms sealed at their mouths, and Y, the second park's
other street at J6, sealed at its mouth as W is at the park junction on day 1. That is what the three
marks at J7 and two of the three newly plain blocks are for.

**`TutorialGround` answers by walk** (new; a mode is a configuration of the shared code, so one
reader builds both days' routes from the same answers). `TutorialGround.Walk` is a small value the
ground builds and nothing else constructs:

- `junctions()`, `lesson_street_keys()`, `park_block()`, `park_street_key()`,
  `park_street_far_junction()`: what the ground answers for day 1, per walk;
- `walked_before() -> TutorialGround.Walk`: the walk whose streets this one starts with, null for
  the first. The second walk's is the first.

`TutorialGround.first_walk()`, `second_walk()` and `walks()` hand them out; the second walk's
junctions are the first's and then J6, its lesson streets the first's and then the leg, its park B,
its park street S7. `park_blocks()` answers both parks. `claims()`, `plain_blocks()`, `marks()`,
`marked_streets()` and `paving_kept_off()` answer for the whole ground. The five day-1 answers on
`TutorialGround` itself are deleted, not kept as forwarders; their readers ask the first walk.

**`CityGenerator`** claims B as a park exactly as it claims A (where it claims the tutorial's blocks
right after the home's; a `PARK` block is always carved a playground), counts both laid parks toward
the city's five to seven calm areas, and `_tutorial_ground_problem()` (the generator's second
opinion on the laid ground, which refuses a city so `generate()` rolls the next seed) asks of both
walks what it asks of the first today:

- every marked street is a standing, ordinary street along the whole of it; every junction box of
  both walks, and both park streets' far boxes, is unpaved;
- every claimed block is a single plain residential block; each park stands where calm ground may
  go and is a one-block park with a playground;
- each walk's route is read off the map (`TutorialRoute.on(map, walk)`, section 5);
- **from the doorstep's street a calm area is reached that is neither park, with day 2's kept ground
  and day 1's park out** (`TutorialRoute.reaches_a_second_area()` of the second walk's route, which
  takes the park of the walk walked before as closed and does not count it). On day 2 A is spoiled
  and off the tree and B is the tutorial's, and the city rule needs two distinct calm areas
  reachable, so this is what keeps day 2's other branches real. Day 1's own check is unchanged.

So **every generated city has day 2's route**, as it has day 1's: five lesson streets and a park, no
search, no redraw. A recipe city, made from exact pins, lays no tutorial ground and is tile for tile
what it is today.

**The generator's dead ends are untouched by the route rules.** They are placed against the witness
tree (`RouteTree.for_the_run()`), which keeps the growth it had before a route ended at its park's
junction (the record tiny-toad, its seventh pick), and a dead end is never made of a marked street
or of a street beside calm ground, so none of B's four streets and none of the six new marks is one.

**What the second ground costs is measured before anything else is built on it** (section 12, the
first pull request's first two steps): two laid parks and fourteen plain blocks in one corner of an
11 by 11 lattice may cost the generator retries, squeeze the 2x2 calm zone a city must have, or thin
the courtyards further (day 1's ground took 8.5% of them, the record golden-sparrow).

## 5. Day 2 walks its route

### The spec

`DaySpec` (`src/day/day_spec.gd`, data layer, so it names no model class) has `walks_the_tutorial()`
(day 1) and `leaves_the_tutorial_walk_open()` (day 2). It becomes:

- **`tutorial_walk() -> DaySpec.TutorialWalk`**, an enum `NONE`, `FIRST`, `SECOND`: which of the run's
  laid walks the day walks. `for_day()` sets `FIRST` on day 1 and `SECOND` on day 2.
  `walks_the_tutorial()` stays and answers `tutorial_walk() != NONE`, so every reader that only
  needs "is a route handed today" is unchanged.
- **`starts_car_free()`**: day 1 alone. Read by `DayDirector._start_the_car_free_start()`, which
  reads `walks_the_tutorial()` today. Day 2 has cars from its first frame: the player's words on the
  car-free start are about learning the controls (minty-dolphin #867), which day 1 did.
- **`opens_on_a_shot()`**: day 1 alone. Read by `Main._the_opening_shot_route()`, which reads
  `walks_the_tutorial()` today. The player's words: "no opening shots after day 1".
- **`leaves_the_tutorial_walk_open()` is deleted**, with `DayStreets.tutorial_walk_left_open()`,
  `City._walk_left_open_for()`, `DawnContext.use_the_walk_left_open()`, the `left_open` parameters of
  `SealPlanner.plan_day()`, `ClosurePlanner.plan_day()` and `SitingMaker`, and the `kept` streets of
  `StreetInvalidation` and `OneSidewalkOpenRule` (the streets off the routes that keep one sidewalk
  open, which that walk alone hands). The remembered streets
  are on day 2's tree, which already keeps a route's streets unsealed, unclosed and one sidewalk
  open, and the spur is the route's own (below). A legacy path is replaced, not kept beside the new
  one (designing-classes). `TutorialRoute.has_its_park_among()` (whether one of the blocks she
  settled in lies in the route's park) is **kept**: `City` reads it the other way round, below.

The kerb tint is no setting of the spec: it is drawn wherever the day's tree walks, on every day
(section 8).

### The routes

**`TutorialWalks`** (new, `src/routes/tutorial_walks.gd`, model): the run's laid walks, derived once.
`TutorialWalks.on(map)` reads the map's ground and holds one `TutorialRoute` per walk
(`TutorialRoute.on(map, walk)` for each of `TutorialGround.walks()`); `route_for(walk:
DaySpec.TutorialWalk) -> TutorialRoute` answers one or null. `main` builds it once where it builds
day 1's route today (`main._build_the_city()`), hands it to `City` (`use_tutorial_walks()`,
replacing `use_tutorial_route()`), and reads it for the opening shot and her facing. Nothing derives
a route a second time.

**`City._tutorial_for(spec)` hands the day's route only while its park is one she has not settled in
this act**: `route_for(spec.tutorial_walk())`, or null where
`route.has_its_park_among(calendar.settled_this_act())`. On day 1 the list is empty. On day 2 it
matters once: a player who left day 1's route and settled in the second park finds it spoiled and
off day 2's tree, so no branch could be grown along the route while the seals still closed its
mouths. That day 2 is an ordinary day, with nothing left open: the park she remembers is the second
park, and the ordinary day already shows it spoiled.

**`TutorialRoute`** (`src/routes/tutorial_route.gd`, model) stays what every reader is handed: the
doorstep's street, lesson streets in walking order, junctions, a park, the end cell. One reader
builds both days' (`on(map, walk)`), and a route is constructed with three facts day 1's has in their
plainest form:

- **the streets it leaves open**: streets off the line that carry no seal and no row, each with its
  far junction's other arms sealed at their mouths. Day 1's: its park street. Day 2's: its own park
  street (S7) and the park street of the walk walked before (the spur). `leaves_open(segment)`
  replaces `is_the_park_street()` (what the seal pass asks before it skips a street) and
  `left_open_units()` replaces `park_street_units()` (the units `DawnTutorial` records empty).
  `kept_ground()`, `side_street_mouths()` and `alley_mouths()` treat every one of them as they treat
  day 1's park street today, so the spur's dead end and S7's far junction are sealed by the same
  pass that seals J5 on day 1. The end cell stays on the route's own park street.
- **the remembered park** (`remembered_park() -> Rect2i`, empty for none): the calm ground of the
  park of the walk walked before. Day 2's: day 1's park. Read by the generator's second opinion
  (section 4), by the line (section 6) and by the spoilers' sight (section 6).
- **`is_walked_again() -> bool`**: whether she has walked its first streets before. Day 2's: true.
  Read by the way-to-park bubble (section 6).

and two existing answers change their reach:

- `runs_over()`, `steps_along()`, `way_on()` and `ground()` stay the front step, the doorstep's
  street, the lesson streets, their boxes and the end cell. **The spur is not the route**: on it the
  wrong-way bubble is armed and the director's hold is off. Neither is S7, but S7 touches the
  route's park, where the bubble is silent and the hold reaches (`is_beside_its_park()`,
  `touches_its_park()`, both about the route's own park, which on day 2 is B).
- **The lesson layout becomes data the route is built with** (section 7). `_index_of()` counts day
  1's lessons back from the last lesson street, which on a route of five would put day 1's lessons
  on day 2's streets one street on. A route answers a lesson's street only for a lesson its layout
  has, and `_lay_the_line()` takes its side constraints from the layout and the route's facts
  (section 6) and never from day 1's lesson numbers.

### What reads the route on day 2, with no day check anywhere

| Reader | On day 1 | On day 2 |
|---|---|---|
| `RouteTree.for_day()` | adopts the route as the tutorial park's branch: the shortest way along the route's line from the end cell to the doorstep's street, searched first and without the open-park rule, the kept ground then out of every other branch's graph | the same code, for day 2's route and B; no change to `RouteTree` |
| the kerb tint | where the tree walks | the same: section 8 lists the streets |
| `SealPlanner.plan_day()` | seals each side street at its mouth with a whole soft pair, never thinned; skips the park street; walls alley mouths | the same, with both left-open streets skipped and one mouth's picture named (section 7) |
| `ClosurePlanner.plan_day()` | refuses the tree's streets and every calm area's own streets | the same; the spur and S7 are streets of calm areas |
| `DawnTutorial` | stands day 1's three rows, records the route's other locations and the park street's empty | stands day 2's rows from the lesson table (section 7), records the rest, the spur's and S7's empty |
| `EventDirector` | holds its bag on the route and on ground touching the park until she stands in the park, but for the two rigged dog walkers | holds its bag on the route and on ground touching B until she stands in B; sends nothing while held; ordinary pace from then on |
| `HintWatch.begin_walk()` | hands the route to the watchers | the same |
| `DayDirector._facing_as_she_is_put_down()` (puts her down facing along the day's route, read once from what the dawn decided) | faces her along her street toward the route | the same on day 2 |

The director's day-one rig (`_rig_day_one()`, two dog walkers) is keyed on what the day sends, not on
the route, and stays day 1's. `_holds_the_tutorial_route()` ends its homeward clause when no homeward
dog walker is owed, which the builder states as "nothing rigged is still owed" and not as a day test.

## 6. The park junction: what she sees, how she knows, where she goes

### What she sees on arriving

She walks the long run toward the park junction along the sidewalk **away from** day 1's park, and
leaves it along the leg on the sidewalk **on the second park's side**. In the example: north along
S4's east sidewalk, across the leg's mouth on its crosswalk, then east along S6's north sidewalk.
`_lay_the_line()` (which picks the sidewalk of each lesson street among every choice of sides) takes
two things for this: for a route with a remembered park, the street arriving at the junction beside
that park keeps the far side; and at the last junction the cost it already counts, the fewest
carriageways crossed from the last street's sidewalk to the end cell's corner, which puts the leg's
line on B's side with one crosswalk, over Y's mouth, to the end cell. The reasons for the far side:

- **Cost**: her line crosses the park junction's box on its two columns farthest from day 1's park,
  five to six tiles from the park's corner. A busker's field reaches 190px, about six tiles, so
  whether a spoiler at that corner charges the line is not settled by geometry: it is held by the
  fairness test below and measured by the sight probe (section 9).
- **Sight**: the view is about 20 tiles wide and 11 tall, and her camera leads her facing by up to
  46px. Walking up the box's far column she comes level with the park's edge, so its corner strip is
  beside her on the wide axis of the screen, six to eight tiles away.

**One spoiler stands in sight.** `DawnSpoilers` lays its grid over a used park from what each row
denies; in a one-block park that is one to four things, the nearest of which can stand four tiles
in, out of her view from the far side of the box. So for a park handed to it as one **to be seen
from** given tiles, the phase stands one spoiler more than the grid asks, on the open calm tile of
that park nearest those tiles that the day's rules allow (`DawnContext.keeps_the_routes()`, the
check that keeps a spoiler's body off route ground), unless a grid spoiler already stands within
`DawnSpoilers.SIGHT_STRIP` (new constant, two tiles) of the park's edge on that side. It is rolled
from the same pool on the same stream after the grid's rolls, so the grid is unchanged: nothing
lethal, nothing that moves, no body wider than a park can hold. The grid is kept whole because one
thing moved to a corner no longer denies the far half of the lawn.

The seam: `DawnContext.seen_from(block: Vector2i) -> Array[Vector2i]`, empty for every park but the
day's tutorial route's `remembered_park()`, for which `DayPlanner` hands the park junction's box.
`DawnSpoilers` asks the context and never the day.

So on arriving she sees: the park she settled in yesterday, with a busker or a leaf blower standing
in the corner nearest her and usually more behind it; no squirrels on its lawn (the squirrels are an
ambient row that stands only in parks she has not settled in this act, "a tell that a park is still
clean"); the tint running on across the junction along the leg.

### Which cues tell her it is spoiled: existing ones only

| Cue | Exists as | When |
|---|---|---|
| the things standing in the park | the spoilers' own pictures, the rows of any day | in view from the box, by the rule above |
| no squirrels | `DawnAmbient`'s group in unused parks only | whenever the lawn is in view |
| the meter rising, the halo on the thing charging her, the amber caret over it | the vocabulary's own (cues) | when she walks toward or into the park |
| the walk-wide bubble: the thing under the amber caret with three amber sound lines | `WalkWideWatcher`, every day | when she heads at a marked spoiler within eight tiles, while the lesson has shows left |
| the wrong-way bubble: the park tree with the U-turn arrow, its head pointing the first step of the shortest walk back to the route | `BackToRouteWatcher`, each time she goes wrong on a tutorial route before she has reached its park | after 0.6 s off the route's ground: on the spur, on a sidewalk along day 1's park, in day 1's park. Silent beside the second park |
| the tint | the kerb tint of the day's tree | it does not turn into the park or along it; it goes on along the leg |

Nothing new is drawn and no bubble is added. The wrong-way bubble shows every time she goes wrong
(gentle-owl #1253), so on day 2 it speaks in the spoiled park and on the spur with no change to it:
the park the route is handed for is the second one. The walk-wide bubble is bounded by the run's
ledger (`HintLedger`, three shows of each lesson's bubble a run, `Tuning.HINT_SHOWS_PER_LESSON`; a
lost attempt gives its shows back), and day 1's noise lessons can have spent it before day 2. **This
design does not rest on a bubble for the spoiled park**: the player's words are that "spoiled
actually teaches the lesson". The run log says at day 2's dawn how many shows each hint has left
(section 10), so play answers whether that is enough.

### Fairness

- **The park stays walkable calm ground** (docs/CITY.md, "Shutting a spent park"): nothing is taken
  away, no barrier stands at it, and she is "free to go to it again". The spur beside it carries no
  row and no seal.
- **Nothing in it can end the day or closes ground** (`DawnSpoilers._things_to_put_in_a_park()`), the
  sight spoiler included, and its body stands on no route tile.
- **The route's line through the park junction nets nothing from the park.** This is a relationship
  to hold in a test, not a number: with every spoiler of the remembered park standing, a walk along
  the day's line through the park junction at `Tuning.WALK_SPEED`, awake, ends with the meter no
  higher than it started. If the probe finds it broken for a row in the pool, the lever is the
  sight spoiler's tile (the nearest tile that keeps it), never a balance number.
- **The day is winnable by the route alone**: B is unused, so nothing may reach its calm ground
  (`UnusedCalmRule`), the tree's branch to it keeps one sidewalk past every body, no row may cut
  the last box from the end cell (`RouteLineRule`), and no seal's body covers a tile of the end cell.
- **Where she settled somewhere else on day 1**, day 1's park is clean on day 2 and the route is the
  same. She passes a clean park with squirrels and may settle there or go on to B; the park she did
  use is spoiled wherever it is, as today. The lesson is then not on the route, because the park she
  remembers is not. Where the park she settled in is B itself, day 2 hands no route (section 5).

### The dead end

Past the park junction the spur stays open and empty, as it is on day 1: day 2's route names it a
street it leaves open, so the seal pass skips it and `DawnTutorial` records its units empty. At its
far junction the three other arms are the ones day 1 seals at their mouths, and day 2 seals them the
same way, each with a whole soft pair, never thinned. A mouth seal is a soft pair only, so none of
the three is the car accident, whose gaps can be walked and which is therefore no dead end by the
player's words. She stands in a box with both sidewalks blocked every way on; pressing a barrier
puts up the turn-back bubble that exists on every day, its U-turn arrow pointing back along the
street she came by (`TurnBackWatcher`, `WayBack`). One street back is the park junction and the tint.

Day 1's side streets teach reading a shut mouth from the junction: a mouth seal stands at the mouth
"so a step into a side street meets the seal at once rather than a dead end a few seconds later,
which is day 2's lesson" (`SealPlanner._seal_a_mouth()`'s own comment). The spur is that lesson: a
street that is open where she turns into it and ends further on.

### The way on

From the park junction the tint runs one street to J6 and stops at its box. Her line crosses Y's
mouth on the box's crosswalk to the end cell, the first sidewalk cell of S7 on the park's side, and
the grass is one step off it. S7 goes on along the park, open and empty, so she can step in anywhere
along it. As B comes into view the way-to-park bubble (the park tree, no arrow, `WayToParkWatcher`)
goes up if the lesson has a show left. On a walked-again route the watcher does not spend a show at
the start (`is_walked_again()`): she is heading for a park she remembers, and the one show a clean
day 1 leaves belongs to the new park.

## 7. The lessons on the route

**`DawnTutorial`** (`src/events/model/dawn_phases/dawn_tutorial.gd`, the dawn phase that stands day
1's rows and records the route's other locations empty) stops naming day 1's three rows in constants
and reads a table: **`TutorialLessons`** (new, `src/events/data/tutorial_lessons.gd`, data), which
for a `DaySpec.TutorialWalk` answers an ordered list of slots, each a row id, which lesson street by
index, which sidewalk (the line's or the far one) and where along it the offers start (the box she
arrives by, the middle, the far box). `TutorialRoute` turns a slot into tiles (`tiles_for(slot)`,
replacing `DawnTutorial._lesson_slots()` and the count-back in `TutorialRoute._index_of()`). Day 1's
three slots move into the table unchanged in meaning: on its four lesson streets the market stall is
on street 0, the dog walker's street is 1, the delivery van stands at the start of street 2 and the
yeller is on street 3, the last before the park.

Each row is offered tile by tile through the dawn's own path and judged by the day's rules, as
today. A row no tile of its slot takes is not placed and the run log says so.

**Day 2's slots**, on the remembered streets (index 0 is the street along her own):

| # | Row | Street | Sidewalk | From | Note |
|---|---|---|---|---|---|
| 3 | `food_cart` (a cart at the curb, days 2 to 7, "a pinch, not a wall") | 1 (S2) | the line's | the middle | she squeezes past on the building side |
| 4 | `repair_van` (a utility crew's van and coned manhole at the curb, from day 2) | 2 (S3) | the far one: the sidewalk she arrives toward, the line changing side at this street's first box, as day 1's line does for the delivery van | the box she arrives by | she crosses with cars driving |

The line's rule for day 2 therefore has three parts: a change of side at the repair van's box, the
sidewalk away from day 1's park on the street arriving at the park junction, and the second park's
side on the leg, which the end cell's corner gives (section 6). The food cart stands on the sidewalk
the tree walks, which the day's rules keep free of bodies that take it (`RouteSidewalkRule`); the
row was built as a pinch that leaves her a lane, and the lessons probe shows whether the rules let
it stand there. If they do not, that is the new pick to report, not a rule to bend.

Streets 0, 3 (the one arriving at the park junction) and 4 (the leg) carry no row: the first is
watched for the crash ahead, the fourth is kept quiet so the park is what she looks at, and the leg
ends at B's corner, whose calm ground no field may reach.

**The crash is a seal, not a row of the table.** `SealPlanner._seal_a_mouth()` seals each mouth of
the route with a rolled soft pair, and a soft pair is all it offers a mouth. For day 2 the route
names one mouth and its picture: `TutorialRoute.named_mouths() -> Dictionary` (mouth -> seal candidate
id; day 2's: the arm straight on at the bend -> `car_accident_seal`, the hard picture of the loud car
accident), which `_seal_a_mouth()` reads before it rolls. Where it stands, by hand from the row
(its field is priced from the band's spine and ends 96px from it; its two bodies are 14px points
within 23px of the centre): **the fourth tile in from the bend's box**, whose centre is 112px from
the box. There the field reaches no tile of the box, so the box and her line are free and she is
charged only if she walks into the mouth toward it (the row's own comment asks for exactly this,
"the crash is felt walking up to it rather than from down the street"); the bodies cover no cell
the walk carries, which is what every seal owes the walk; and the tile is the last of the mouth's
half of the street, the route's kept ground, so no other branch runs there. Both are checked when
it is placed, not assumed: **where a street tree or either check refuses that tile, the mouth takes
a rolled soft pair like every other and the run log says so.** It is never swapped for a narrower
hard picture, since the picture is the lesson. Her first street runs across the screen, so the
wreck and its smoke are in view from about ten tiles before the bend. No other mouth of the route
takes the crash on day 2.

**The crash closes its mouth by its field, not by bodies on both sidewalks**: its sidewalks are
gaps she can push through at the crash's price, as on any street it seals. It is the one mouth of
day 2's route that is not shut by a whole pair (section 11, pick 13).

**Proposed, not asked for:** the two rows of the table, the streets they take, the crash's junction,
the route's other locations drawn empty and the director's hold are this design's. The player's
words name the dead end, the spoiled park, the car accident and "more lessons to place". A row found
not to stand often enough (the lessons probe counts each) is a new pick, reported, as on day 1.

## 8. Which streets the tint lands on

The tint is no setting of the day: `City` hands every day's tree to the ground, and a kerb tile is
tinted where the walk runs (`RouteSource.marks_the_kerb_at()`: both kerbs of every street a route
runs along, junction to junction, and a junction box's kerb by its own cells). A street that holds
only a route's end cell is not on the walk, and the street her door opens onto is on no tree, so
neither is tinted on any day.

- **Day 1**: the four remembered streets and the boxes from the first junction to the park junction.
  The yellow stops at the box on the park's corner; the spur is plain. Also the streets of the day's
  other branches, which leave the two ends of her own street toward other parks.
- **Day 2**: the four remembered streets, the leg, and the boxes from the first junction to the leg's
  far junction. The yellow stops at the box on the second park's corner. **Not** the second park's
  street, not the spur, not her own street. The day's other branches leave the two ends of her own
  street; none runs along a street of an open park, the second park's included, and one may run
  along a street of the spoiled park where the route's kept ground leaves it free, which is that
  park's far side.

So at the park junction the difference between the two days is on the ground: yesterday the tint
ended here at a park, today it crosses the junction and goes on.

## 9. Tests and measurements

The first pull request's tests and its probe are in section 12, with the rest of its specification.
What follows is what the later pull requests owe.

### Tests (writing-tests: each suite tests the module it is named for and mocks the rest)

- **`test_tutorial_route`** (hand-laid maps, the four shapes): the side constraints of day 2's line:
  it arrives at the park junction on the sidewalk away from the first park, changes side where its
  layout says, and reaches the end cell's corner with the fewest crosswalks; a route answers no
  lesson its layout does not have; `tiles_for()` for each of both days' slots; `named_mouths()`.
- **`test_seals`** (a combined suite already, for its stated reason): day 2 handed its route: every
  mouth carries a whole pair, never thinned; the spur and the second park's street carry nothing;
  each arm at both their far junctions is sealed; the named mouth carries the crash on its fourth
  tile and no other mouth of the route does; no tile of the bend's box is inside the crash's field;
  a named mouth whose tile is refused carries a soft pair; no seal's body, with hers beside it,
  covers a cell the walk carries, the end cell included. The flood guarantee, day 2's form: with
  every carriageway between boxes closed, a street a hard seal holds taken as closed and the first
  park's ground taken as closed, a flood from the lesson streets reaches only the route's kept
  ground, the two left-open streets and the second park; each mouth seal taken away in turn shows
  the leak. The case that holds day 1's walk left open on day 2 goes with the code it holds.
- **`test_dawn_tutorial`**: handed a fake context and a hand-laid route, the phase stands each slot
  of a table on the first allowed tile in slot order, notes a refused slot, and records every other
  location of the route's units and of its left-open streets' units empty. The suite hands in
  tables of its own; it does not restate which rows day 2 has (a test never asserts what a setting
  is).
- **The spoilers' suite** (where `DawnSpoilers` is held today; a new `test_dawn_spoilers` if none is
  its own): on a hand-drawn map with a one-block park at a junction's corner: handed tiles to be
  seen from, one spoiler stands within the strip and none on route ground; where a grid spoiler
  already stands in the strip, none is added; handed no tiles, the plan is the same list as without
  the change.
- **The line's fairness** (the scheduler's or the spoilers' suite, on the city suites' seeds, with
  its reason in the header: the relationship spans the route, the spoilers and the real meter):
  day 2 planned after she settled in the first park; a walk along the line through the park
  junction ends with the meter no higher than it began.
- **`test_hint_watchers`**: `WayToParkWatcher` handed a walked-again route asks nothing at the start
  and asks when the park comes into view; `BackToRouteWatcher` handed a fake route asks on tiles
  the route does not run over and that are not beside its park, whatever other park they touch.
- **The director's suite** (`test_tutorial_dog_walkers` or the director's own): handed a route with
  nothing rigged, it hands out nothing while she is on the route before the park and runs its bag
  from the park on.
- **`test_routes_kerb_tint`**: day 2 drawn with its route handed to the city: every kerb tile of the
  remembered streets and of the leg is the tinted twin, and none of the spur or of the second park's
  street is.
- **`test_city_world`** (a real city, for its stated reason): day 2 started after she settled in the
  first park hands a route whose park is the second park; started after she settled in the second
  park it hands none.
- **`test_visit_counter`**: day 2's milestones, each once per attempt (section 10).
- No suite asserts which day has which spec setting.
- **Pinned fixtures.** Day 2's tree, seals and placements move on every seed once day 2 walks its
  route, and day 2's alone. A suite, golden walk or baseline that pins a day-2 case is re-picked
  the way the records tiny-toad and spry-tapir did it: the case is first shown to hold on main, then
  moved to the first seed that holds it, nothing loosened, each move listed in the pull request.
  The three full-run suites are expected to pass without edits, and a failure is a finding, not a
  seed to swap.

### Measurements, each a probe under `tests/probes/`, run on main and on the branch

1. **The ground**: section 12, the first pull request's first two steps.
2. **Day 2 planned** (`grassy_beaver_day_two.gd`, rewritten for the route): after she settled in the
   first park, over the city suites' seeds: the first park off the tree; the tree's branch to the
   second park is the route's line, with exactly one cell touching the park; lesson streets shut by
   bodies (must be none); seals or closures on the route or on either left-open street (none); each
   slot's row standing, and the rule that refused it where not; the crash standing at the bend, or
   the pair that stands in for it and why; every arm at both far junctions sealed.
3. **Sight and cost at the park junction**: she is walked along the day's line with the camera as
   in play (`tests/tutorial_walk_rig.gd`'s walk): the tile at which a spoiler's picture is first
   wholly in view, the cities where one is in view from each corner square of the box, the points
   netted on the line through the junction for each row of the spoilers' pool, and the points
   netted walking into the park's corner.
4. **The density** (balance: measure four things): `placement_cells.gd` and `placement_rows.gd` on
   day 2, main against the branch: placed per day, live inside the stream radius, on screen at
   once, met on the route. The route's streets go from ordinary draws to two rows and a crash, and
   the park gains one spoiler; the rest of the city should not move.
5. **The walk**: day 2's line walked out to B, into it and home at walking speed with the real
   `Baby`, over the seeds: reaches B, asleep, home asleep. It is the rig's version of a win and says
   only that the authored day can be won by walking it.
6. **The route rules, on day 2**: `route_ends_at_park.gd` and `seal_end_cells.gd` (the probes of the
   records tiny-toad and spry-tapir) on day 2 with its route handed in: one cell of its own park's
   edge per route, no route on another open park's streets or ground, no seal body on an end-cell
   tile. They are read, not re-derived.

No balance number moves, so `docs/COSTS.md` is unchanged; `tools/cost-table.sh --check` confirms it.
`DawnSpoilers.SIGHT_STRIP` is a named constant in the one file that reads it.

## 10. Telemetry

**Win rates are GoatCounter's.** `nappy-day-2-won` and `nappy-day-2-lost-*` exist; the question
"does a tutorial day 2 lose fewer players" is read with `tools/goatcounter.sh` across the release.

**Day 2's milestones, in GoatCounter** (`VisitCounter`, which sends day 1's four,
`nappy-day-1-first-obstacle`, `-first-crossing`, `-park-reached`, `-asleep`, once per attempt): the
same shape for day 2, so the funnel shows where a player stops:

- `nappy-day-2-old-park-reached`: she stands in the park junction's box.
- `nappy-day-2-old-park-entered`: she stands on the first park's ground.
- `nappy-day-2-dead-end`: she stands in the box at the spur's end.
- `nappy-day-2-park-reached`: she stands in the second park.
- `nappy-day-2-asleep`.

Each is raised as day 1's are, from where the day already knows it; none is a per-frame check in
`VisitCounter`. *Proposed, not asked for*: the player agreed to "the goat measuring" for day 1
(curly-moose #819, its eleventh point); extending it to day 2 is this design's.

**What the run log can show, for one run:** which lessons stood and where (`plan`: "day 2's
tutorial: food_cart at ..." or "has no tile of its slot the day's rules allow", `DawnTutorial`'s
line with the day's number); what spoiled the park (`roll`: the existing "... in the park she used
yesterday" line, with the sight spoiler named and its tile); how many shows each hint had left at
dawn (a new `plan` line from `HintWatch.begin_walk()`); every bubble shown (`cue`, existing); where
she fell asleep and what woke her (`asleep` / `woke`); her trail on the day's map picture. It cannot
show a rate across players.

## 11. Picks where the player's words leave it open, each open to overturn

Every pick here is still open: none has been put to the player, and each is built on and judged by
playing.

1. **The route passes the spoiled park and goes on from its junction.** The alternative: the tint
   turns one street before the park and the street to the park is an untinted dead end, so a player
   who goes by memory meets the spoiled park and the dead end in one place and must turn around, and
   a player who follows the tint meets neither. Picked because the player asked for the lesson to
   be placed, which means on the way everyone walks, and because the way to another park is then
   open from the spoiled one. Read from: "placing a lesson to show the previous day's park is now
   spoiled" (#1954), and the #1954 addition, which answers the orchestrator's sketch in which "the
   walk passes it in sight before the route turns to another park".
2. **The second park is laid by the generator, one street on.** The alternatives: search each city
   for the nearest other calm area (no guarantee without redrawing cities, which the player replaced
   with laying, merry-wombat #1838); or lay it further off with more lesson streets (a longer day 2
   and more blocks kept plain). Read from: "build a park that can always be the tutorial". This is
   the pick of section 0: costly to undo, since it decides every city.
3. **The dead end is past the spoiled park, not at her door.** The orchestrator's sketch the player
   answered was "day 2 starts with a dead end"; the player's words are "dead end in day 2 sounds
   good as well". At her door every street belongs to the day's other routes, so a dead end there
   cannot be authored without closing a route. Past the park it is where the remembered way
   overshoots, and it is day 1's own ground, already laid. The cost: a player who turns with the
   tint does not meet it on day 2.
4. **Day 2's route is closed at its mouths like day 1's**, the first block excepted. The alternative
   is ordinary sealing, each side street shut somewhere along it. Read from: "day 2 should also
   still be tutorialized".
5. **Day 2's route is the same wherever she settled on day 1, unless she settled in the second
   park**, in which case day 2 is an ordinary day. The alternative keys the route on where she
   settled, which needs a second laid layout for a case the tutorial did not produce.
6. **One spoiler more, in sight of the park junction, for this park on this day.** The alternatives:
   none (the nearest spoiler can be out of view from the route's side of the box), or the same rule
   for every spoiled park a route passes on every day, which changes the whole game and is a
   question for the player before it is built.
7. **Existing cues only, and the bubbles' counts stay three a run.** The alternatives, neither built:
   a bubble of its own for a spoiled park made of two symbols that exist (the park tree and the
   amber sound lines), which adds a ninth hint to the bubble's row; or giving day 2 shows back at
   its dawn. Read from: #1841, and "it only shows a few times for each new lesson" (curly-moose
   #819). The wrong-way bubble speaks in the spoiled park and on the spur because she is off the
   route there, as it does off day 1's route; silencing it beside a remembered park is the
   alternative.
8. **Two proposed lessons (the pinch, the crossing with cars), the route otherwise empty, and the
   director's bag held on the way out.** The alternative is ordinary placement between the player's
   three lessons, with the cyclist among what the director may send on the route.
9. **She faces along her street toward the route on day 2**, and no park bubble at the start.
10. **Cars from the first frame on day 2.**
11. **Day 2's five milestone counters.**
12. **The second park's street is the street straight on from the leg**, the mirror of day 1, which
    keeps the newly claimed blocks off the map's outermost ring. The alternative turns it the long
    run's way at the leg's far junction: one marked street and one plain block fewer, a far
    junction beside the spur's dead end, and, on the southern shapes, a plain block in the
    outermost ring. The first pull request's probe decides between them where the pick costs the
    generator too much (section 12).
13. **The crash closes its mouth by its field**, as on every street it seals, so that one mouth can
    be pushed through at its price. The alternative stands a whole soft pair behind it, on the far
    half of the street.
14. **The second park counts toward the city's five to seven calm areas**, as day 1's does, so a city
    rolls one calm block fewer elsewhere. The alternative leaves it uncounted and gives every city
    one calm area more. Like day 1's park it may be requisitioned from act III and may be day 12's
    swing park.

**Set aside, to be kept in a record of their own by the pull request that files this**
(playtest-feedback, "A parked option comes back as a question"): a rigged first cyclist as a day-2
lesson (this design's idea; set aside because it puts the first thing that can end the day on a
tutorial street without the player's word; worth discussing if day 2's losses to the cyclist stay
high once the bag is held on the route); the spoiled-park bubble of pick 7; the general sight rule
of pick 6; the alternative of pick 1. The day-2 opening shot is not set aside: the player closed it.

## 12. How it splits into pull requests

Each is code by Sonnet and review by Opus, answers the architecture questions, and updates the docs
named. The filing pull request (the playtest file for #1954 with its addition, the queue entry, the
set-aside record) comes before all of them and is the orchestrating session's.

### 1. The second day's ground. First, and specified in full

**What the player gets from it:** nothing to see yet but one more park, two blocks from day 1's,
in every city. Day 2 plays as it does on main.

**Waits on:** pull request #1968 (the record spry-tapir) being on main, since both re-pick pinned
fixtures; and on no other pull request that moves generated cities being open.

**Step 1, the probe on main, before a line of code.** Run and keep the output of
`tools/test.sh probes/tutorial_ground_cities.gd` with `SWEEP_LONG` true (seeds 1 to 400 and 166299)
and with it false (the 144 seeds of the city suites), and of `probes/tutorial_ground_laid.gd` and
`probes/tutorial_ground_blocks.gd`. They print attempts walked past the first and the reason for
each, calm areas by kind, cities with the square zone, hard-blocked streets, big buildings, the
generation time, how often the inland precinct's span is refused, and the hash of a few recipe
cities' tiles. That is the baseline every figure below is read against.

**Step 2, the ground alone, and the gate.** Build only the generator's side (the model changes
below), re-pin nothing, extend the three probes and run them again:

- `tutorial_ground_cities.gd` also prints, per sweep: calm areas and courtyards a city (least and
  median), in how many cities each laid park is day 12's swing park
  (`CityGenerator.swing_park()`), and the refusal reasons with the walk they name.
- `tutorial_ground_laid.gd` counts the ground holding and the route found for each walk.
- `tutorial_ground_blocks.gd` prints the second park with a letter of its own and both walks'
  junctions.

**The gate, this design's proposal, open to the orchestrating session's correction.** Over the long
sweep the pick stands when no seed is left without a valid city, the recipe cities' hashes are the
ones main prints, and the attempts walked past the first are at most 20 in the 401 (one city in
twenty rolls again; main's figure is the baseline, a handful). From 21 to 60, the alternative of
pick 12 (the second park's street turned the long run's way, a two-line change in
`TutorialGround._init()`) is measured the same way and the lower of the two is built. Above 60 for
both, stop and report: the second park's place is then a question for the board (section 0). The
other figures are reported, not gated: courtyards and calm areas a city are what a player can feel
of the claim, and the pull request's description and its record say what they are.

**The model changes** (all model layer; nothing fetched from an autoload, a group or a static):

- `TutorialGround` (`src/city/tutorial_ground.gd`): the second walk's ground and the `Walk` value
  of section 4. Six more marked streets, three more plain blocks, the second park. The five day-1
  answers move onto `first_walk()` and are deleted from the ground; `park_blocks()` replaces
  `park_block()`. The class comment says what the layout is for both walks. The seed's hash still
  picks the bend and nothing else.
- `CityGenerator` (`src/city/city_generator.gd`): claims both parks and the fourteen plain blocks
  where it claims the tutorial's blocks today, counts two laid parks, and
  `_tutorial_ground_problem()` asks what section 4 lists, its messages naming the walk. Its other
  readers of the ground (the precinct's paving, the dead ends, the big buildings) ask the whole
  ground and need no change beyond what they read.
- `TutorialRoute` (`src/routes/tutorial_route.gd`): `on(map, walk)` builds either walk's route, null
  for no walk or a ground that does not stand. The constructor takes the streets the route leaves
  open besides its own park street and the remembered park's rect, both empty by default, so a
  hand-laid route is built as today. `leaves_open()` and `left_open_units()` replace
  `is_the_park_street()` and `park_street_units()`; `kept_ground()`, `side_street_mouths()` and
  `alley_mouths()` reach every left-open street and its far junction;
  `reaches_a_second_area()` takes a remembered park as closed and does not count it. **This is in
  the first pull request because the generator's acceptance test reads it**: built later, a
  stricter kept ground would change which cities are accepted and move every city a second time.
  The second walk's route is read by the generator and the tests only; nothing in play is handed it.
- `SealPlanner.plan_day()` and `DawnTutorial.run()`: the two renamed questions, no other change.
  `main._build_the_city()` builds day 1's route from the first walk.
- `GameSave.FORMAT_VERSION` is 3: every seed's city changes.

**Tests:**

- `test_tutorial_ground` (three numbers, no map): for the four shapes, the table of section 4: each
  walk's junctions, lesson streets, park, park street and far junction; the second walk starts
  with the first's streets and adds the leg, which is a marked side street of the first; the leg
  runs beside neither park and the second park's street beside the second; the two parks are two
  blocks apart; every marked street has claimed ground beside it; the western shapes mirror the
  eastern; the seed picks the bend and nothing else; the paving kept off is the marked streets and
  both walks' boxes and far boxes. The existing cases ask the first walk.
- `test_generator` (the direct test of the city): in every city both parks are one-block parks with
  a playground where calm ground may go, neither in the other's ring; every marked street stands
  and is ordinary; every plain block is a single plain residential block; no precinct paves what
  the ground keeps; the second opinion names a street of the second walk taken out of the lattice.
  Its existing guarantees (five calm areas, the square zone, no building one tile high, the home's
  distance from calm) run unchanged.
- `test_tutorial_route` (hand-laid maps, `CityMap.lay_tutorial()`, the four shapes): the second
  walk's route has the first's four lesson streets and the leg; its last junction is a junction of
  the second park and none of its lesson streets is a street of either park (`CalmEdge`); its end
  cell touches the second park and lies on the second park's street beside the last box; it leaves
  open exactly the second park's street and the first walk's park street, whose units are apart
  from the route's; its side-street mouths are every other street at its junctions past the first
  and at both far junctions; its kept ground holds the second park and not the first; with only
  the first park left to reach it reaches no second area, and with a third it does. Every existing
  case holds for the first walk's route as on main.
- `test_seals`, `test_dawn_tutorial`, `test_opening_shot`, `test_routes_kerb_tint`, `test_city_world`:
  day 1 as on main; they change only where they name a renamed question.

**The fixtures every city's move touches** (the record tiny-toad names the gap: its design lists
none of them):

- Suites that pin a seed for a case in its city. Each failing case is first decided against main
  (the case holds on a share of seeds there; the pinned seed's city no longer has it), then moved to
  the first seed that holds it. Nothing is loosened, and the description lists each old and new
  seed with its case, as the record golden-sparrow did.
- The route rig's golden walks (`tests/test_route_rig.gd`), re-recorded from the rig's own
  printout, on run seeds whose walk neither idles nor meets a body of the crowd on a turn (the trap
  the records tiny-toad and spry-tapir name: such a walk differs between machines).
- The run-log baseline (`tests/fixtures/observed_run_log.txt`), re-recorded from `test_observers`'
  own comparison.
- The scene recipes are made from exact pins and lay no tutorial ground: `tools/scene-recipes.sh`
  passes unchanged and the probe's recipe hashes match main's. A recipe that moves is a finding to
  report, not a recipe to redraft.
- The three full-run suites are expected to pass; a failure is a finding with its cause, as the
  record tiny-toad's was.

**Measured and reported, beside the gate:** `placement_cells.gd` and `placement_rows.gd` on days 1,
2, 4, 9 and 14, main against the branch, the four measures the balance skill names. No rule and no
number moves, so the expectation is the same distributions on different cities; a shift is a
finding.

**Docs:** docs/CITY.md, "The tutorial's ground" (two walks, the counts, the second park and its
street), "Guarantees" (every generated city has both days' ground) and "Calm zones" where it counts
the laid parks; docs/MECHANICS.md needs no change (it says what bumps the save's format, not the
number). The decision record holds the probe's three tables, the gate's outcome, the picks (12 and
14 of section 11, and where the builder chose anything this section leaves open) and the fixtures
moved.

**Not in it:** `DaySpec`, `City`, `DayStreets`, the seal pass's and the dawn's behaviour, the hints,
the director. Day 2 keeps day 1's walk left open as on main until the second pull request.

**Architecture:** model layer (`src/city/`, `src/routes/`) with one call changed in the composition
root, no new dependency upward;
`TutorialGround` is still handed three numbers and `TutorialRoute` a map and a walk, so each test
builds its own; the docs that say where they live are docs/CITY.md's two sections.

### 2. Day 2 walks its route

`DaySpec` (the walk kind, `starts_car_free()`, `opens_on_a_shot()`, the walk-left-open setting and
its chain deleted), `TutorialWalks`, `TutorialRoute` (`remembered_park()`, `is_walked_again()`, the
lesson layout as data with day 1's slots moved into `TutorialLessons` unchanged and day 2's list
empty, the line's side constraints), `City` (the route handed only while its park is unused),
`DayStreets`, `SealPlanner` and `ClosurePlanner` (the `left_open` parameters gone), `DawnTutorial`
reading the table, `EventDirector`'s hold, `WayToParkWatcher`, `Main`'s facing and shot checks. Tests
as section 9 lists; probes 2 and 6. Docs: docs/CITY.md ("Shutting a spent park", "Sealing the
tree", "How the corridor is built", "The streets point the way on day 1" retitled for both days),
docs/MECHANICS.md ("The car-free start", "The opening shot", the day-1 paragraph under "A beat
rather than a journey"), docs/EVENTS.md (the thought bubbles' rows, "Day 1's lessons on the tutorial
route"). Each deleted field or setting shows its search (designing-classes). Layers: data, model,
world, simulation, root.

### 3. The remembered park in sight

`DawnContext.seen_from()`, `DayPlanner`'s hand-in, `DawnSpoilers`; the spoilers' tests and the line's
fairness test; probe 3, with stills of the park junction on two seeds copied under `docs/evidence/`
(verify and session-captures before copying). Docs: docs/EVENTS.md, "The city remembers where she
went". Layers: model.

### 4. Day 2's lessons

Day 2's slots in `TutorialLessons`, `TutorialRoute.named_mouths()`, `SealPlanner._seal_a_mouth()`
reading it; tests; probes 2, 4 and 5. Docs: docs/EVENTS.md, "Day 1's lessons on the tutorial route"
becomes the two days' lessons; docs/CITY.md, "Sealing the tree" (the named mouth, and "A closure is
silent" for the crash at a mouth). Layers: data, model.

### 5. Day 2's milestones and the run log's lines

`VisitCounter`, the `plan` line of the hints; `test_visit_counter`. Docs: docs/TELEMETRY.md. The
telemetry skill is read first. Layers: observers, and the simulation for the one log line.

Pull requests 3, 4 and 5 are independent of each other once 2 is in. The player judges day 2 once
all five are in (a playtest is not asked for on a half-built day).

## 13. Reconciled with the route rules

The rules, in one line each. **R1**: a route to a park ends at the first of the park's junctions it
reaches, on one end cell; the park's own streets and ground are not on it (the records
quiet-hedgehog and tiny-toad). **R2**: no route crosses an open park or runs along a street of one;
a park she has used this act is not open; a branch with no other way is grown without the rule; the
tutorial route's own search runs without it; the generator's witness tree follows neither rule (the
record spry-tapir). **Seals**: no seal's body covers a tile of an end cell, and on days 1 to 3 a
pedestrian street beside one may carry no seal (tiny-toad). **The tint**: drawn wherever the day's
tree walks, on every day (feathery-otter). Each point where this design touches them:

| # | Where they touch | Settled how | Which rule bends |
|---|---|---|---|
| 1 | "Yesterday's streets" and the park junction, against day 1's route ending at its park's corner | The remembered streets are day 1's four lesson streets and the park junction is its last junction. Day 2's route crosses that box only, and a box touches no park. | None |
| 2 | "One street on to a second park", against a route ending at its park's junction with the park's streets off it | By geometry: the leg runs between two plain blocks, so its far junction is the first junction of the second park the route reaches and the route ends there on one end cell. | None |
| 3 | The end cell needs a street with no seal on it | The second park gets a park street of its own, straight on from the leg, treated as day 1's is: open, empty, its far junction shut three ways, the park's other street at the last box sealed at its mouth. Cost: 22 marked streets and 14 plain blocks, where one more plain block would do without it. | None; the ground grows (section 4, pick 12) |
| 4 | "Dead end along the old park", against the spur being, on day 2, a street beside a used park that the ordinary pass may seal mid-street | The spur is day 1's park street and its dead end is the far junction day 1 already shuts three ways. Day 2's route names the spur a street it leaves open, the exemption day 1's route gives the same street. | The seal pass's rule that a park street other than day 1's is sealed like any street off the tree (tiny-toad, its fifth pick) bends for this one street on the day its route is walked. Leaving a street unsealed only adds ground she can reach. |
| 5 | The spur and the open-park rule, by what she did on day 1 | Settled in day 1's park: it is shut, so not open; R2 says nothing of its streets, its ground is off the tree's graph, and the spur with its far box is the route's kept ground, which no branch takes. Settled elsewhere: the park is open, R2 keeps every other branch off its four streets, and its own branch ends at one of its two junctions the kept ground leaves free. Either way the route passes the park's corner box, which R2 allows. | None |
| 6 | Whether day 2's laid route is searched as day 1's is | Yes, by the same code: `RouteTree.for_day()` adopts the handed route along its line first, with R2 off, and takes its kept ground out of every other branch's graph. No change to `RouteTree`. | None |
| 7 | The second park's own status: she can have settled in it on day 1, and a used park is not grown to | `City` hands the day's route only while its park is unused this act; otherwise day 2 is an ordinary day. Without it the seals would close the mouths of a route the tree had no branch along. | None; pick 5 narrows |
| 8 | The crash at the bend, against mouth seals being soft pairs and every seal keeping clear of the walk | A named mouth takes its named hard picture on the fourth tile in: the field ends short of the box, the bodies cover no walk cell, the tile is kept ground. Checked at placement; refused, the mouth takes a soft pair. No end cell can stand on that arm: both its blocks are plain and its mouth half is kept ground. | The mouth rule "a soft pair only" bends for one named mouth (section 7, pick 13) |
| 9 | Day 2's end cell against the seals | The second park's other street at the last box is sealed at its mouth as W is on day 1, the pair's bodies out of the box and off the end cell; the every-day test that no seal body covers an end-cell tile runs on day 2 handed its route. The days-1-to-3 fallback of no seal concerns pedestrian streets in the ordinary pass, and every marked street is ordinary, so no mouth of the route is left open by it. | None |
| 10 | The kerb tint on day 2 | No switch is left to read. The tint follows the tree: the remembered streets and the leg, stopping at the box on the second park's corner; not the second park's street, not the spur, not her own street (section 8). | None |
| 11 | The wrong-way bubble and the director's hold, both silent or held on ground "beside its park" | "Its park" is the route's own, the second park on day 2. So the bubble speaks on the spur and in the spoiled park, and the hold reaches the second park's street. | None |
| 12 | The lessons counted back from the last lesson street | Day 2's route has five lesson streets, so day 1's count would land its lessons one street on. The layout is data per walk, and a route answers only the lessons its layout has (sections 5 and 7). | None; `_index_of()`'s count-back goes |
| 13 | The generator: the witness tree, the dead ends, and every city moving | The witness keeps the old growth, so R1 and R2 change nothing the generator places. Laying the second park moves every city once; the first pull request holds the final acceptance test and lists the fixtures that move (section 12). | None |
| 14 | The generator's second opinion for day 2 | The flood takes day 2's kept ground and day 1's park as closed and counts neither park, so the area it finds is one day 2's other branches can be grown to. | None |

**What keeps the player's words through all of it:** going the remembered way still reaches
yesterday's park, on the same four streets, and shows it spoiled from the junction at its corner;
the day then teaches going somewhere else by one tinted street to a park she has not used; there is
no opening shot on day 2.
