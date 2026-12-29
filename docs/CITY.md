# Nappy — The City

## Fixed-for-the-run, different-between-runs

The city is generated once, deterministically, from the **run seed**. Every day of a run
uses the identical layout. Start a new run → new seed → new city.

This is the roguelike contract: the *map* is knowledge you earn and keep for the whole run;
the *events* are the run-to-run and day-to-day variance.

```
run_seed ──▶ CityGenerator ──▶ CityMap (blocks, streets, parks, alleys, home)
                                   │
day_index + run_seed ──▶ EventScheduler ──▶ this day's event set
```

## Grid model

The city is a grid of **blocks** separated by **streets**.

- A block is 10 tiles wide and 12 deep (`BLOCK_TILES_WIDE`, `BLOCK_TILES_DEEP`), every tile of it 32 × 32 px
- A street has a sidewalk of 2 tiles (`SIDEWALK_WIDTH`) on each side of its road. The road's width is a
  number per direction, `ROAD_TILES_ACROSS` (2) for a street running across the screen and
  `ROAD_TILES_UP` (3) for one running up it, so a street running across is 6 tiles and one running up 7
- How wide a sidewalk and a road are in px is a number per direction too: a street running across has
  sidewalks of 72 px and a road of 96 (`SIDEWALK_PX_ACROSS`, `ROAD_PX_ACROSS`), 240 px in all, one running up
  sidewalks of 80 px and a road of 128 (`SIDEWALK_PX_UP`, `ROAD_PX_UP`), 288 px. Each band shares its px out
  among its tiles (36 36 | 48 48 | 36 36 across, 40 40 | 44 40 44 | 40 40 up), and every tile is 32 px long
  along its street: the road is two cars' footprints and the yellow line between them, and the sidewalk a
  van stands in the middle of with no way past it (the player's widths, inbox #2427 in speckled-marmot and
  inbox #2434 in bouncy-llama)
- `CITY_BLOCKS` = 11 × 11 blocks
- Total: 194 × 204 tiles, or 6976 × 7104 px; a junction's box is 7 × 6 tiles, 288 × 240 px
- Plus a border of land **outside** the map, painted for as far as any view asks — water, forest or mountainside depending on the
  side — which is art rather than ground. See "The edge of the world"

**These are the sizes the game is played on, and a run can be started on others** ("The sizes are settings", below).
The numbers in this document are the game's.

**One object owns that arithmetic**: `StreetLattice` is built from the city's sizes (`CitySizes`), and everything
that asks where a street starts, how wide it is, what a tile is across it or where a block or a
junction's box lies asks the lattice it is handed (`CityMap::lattice()` for whoever has a map). It
hands out a `StreetSection` for each direction, the cut across one street, so a reader names the
street it means: `up()` for the streets running up the screen, `across()` for the ones running across
it, `cross_streets()` for the ones that cross a street. A number that has to hold on any street takes
the street that binds, the widest for a lead or a look-ahead and the narrowest for a bound a reach
stays under. A block's width is asked of the streets running up and its depth of the ones running across
(`StreetSection::block()`), or both at once (`block_size()`). `CitySizes` is the one reader of these numbers,
and the root (`game/crates/the-game/src/city.rs`) makes the run's lattice; `tools/game.sh check` fails a lattice or
sizes made, and a place turned into a tile or back by a tile's size, anywhere but in the few files its table names,
each with its reason (`RULES`, `tools/lib_game_crates.py`).

**A width, a middle, a curb and a lane's line across a street are the section's answers in px**, since the tiles of a
sidewalk or a road share its width out: alike on both sides of its middle, each a multiple of 4 px and what that leaves
over on the two outer ones (`StreetSection`), so half a street's tile is not 16 px wherever the widths are not 32 a tile.
**A width is refused where one of its tiles would be under 32 px**, which a search that steps 32 px
passes over, **or 56 px and over**, where she fits beside a body in one tile and "this tile is shut" no longer says there
is no way past (`StreetSection::refusal_of()`). A tile along a street is as long as the blocks' tiles beside it.

**Where a tile lies in px is one object's too, `TileGrid`**: two `TileAxis`, the columns along x and the rows along y,
each a repeating pattern of integer tile sizes, which the lattice joins from its two sections' (`StreetLattice::grid()`)
and a map hands out (`WorldMap::grid()`). A street's tiles need not be as wide as a block's, so no reader divides a
place by `tuning::TILE_SIZE` or multiplies a tile's number by it: it asks the map (`world_to_tile()`, `tile_to_world()`,
`tile_rect_to_world()`) or the grid (`tile_at()`, `span_from()`, `size_beyond()`).

### The sizes are settings

**The sizes that give the city its proportions are given when the game starts, so that they can be tried by
playing** (inbox #2514 in olive-hawk): words in the page's address behind `?debug=1`
(`?debug=1&block=10x13&streets-up=80,128`), and the same words as flags of `tools/game.sh serve` and `shot`, which put them in the page's address. They combine
freely, and one left out is the game's own.

| Flag | What it sets | The game's | What it takes |
|---|---|---|---|
| `--block 10x13` | a block, wide x deep, in tiles | `10x12` | 10 to 14 each way |
| `--tile 32x40` | a tile inside a block, wide x high, in px | `32x32` | an even number each way, 28 to 48 |
| `--streets-up 80,128` | a sidewalk and the road of a street running up the screen, in px | `80,128` | a sidewalk of 64 to 96, a road of 64 to 208 |
| `--streets-across 72,96` | the same of a street running across | `72,96` | the same |
| `--house-rows 4` | the fewest rows of tiles a building is deep | `4` | 2, 4 or 6 |
| `--archways 2` | the ways into a courtyard | `1` | 1 or 2 |
| `--roof-reach 24` | how far a roof is drawn over the sidewalk behind its building, in px | `16` | 0 to 32 |

Three to try, on one seed so that only the sizes differ (`?debug=1&seed=7` is that city on the game's):

```text
?debug=1&seed=7&block=10x10&house-rows=2     # 10 wide and 10 deep, houses down to 2 rows
?debug=1&seed=7&block=12x12                  # square blocks, 12 by 12
?debug=1&seed=7&block=10x13                  # 10 wide and 13 deep
```

- **A choice no city can be laid out on is refused in one line**, before a city is made (`CitySizes::refusal()`): a
  number outside its range, a sidewalk so wide
  that a parked van no longer shuts it, a road whose px its tiles cannot share out alike, buildings too deep for the
  block. The game then plays its own sizes and says why in the developer readout; a run of the comparer
  (`game/crates/runner-and-comparer`) is refused.
- **What is set is shown** in the developer readout, a line each, and in the second line of the run log, where it is not the game's own. A run with any
  of them neither reads nor writes the player's save.
- **A scene recipe is written for the game's sizes** and is refused with others.
- **A road's tiles follow its width**: as many as the game's where they can share the px out, else the fewest that can.
  A sidewalk has two at any width.
- **An archway is one tile wide, and two where a tile is under 32 px that way**, since her body is 28 px across.
- **Buildings four or six rows deep leave her doorstep's two neighbors too shallow to be one** (a front yard, below),
  so a low building stands on them, as on the game's sizes, until a yard has a picture of its own.
- A picture keeps its size whatever the tile's: a building is drawn in 32 px cells to its lot's edges, and the ground's
  floors go on repeating at their own size.

One object holds them, **`CitySizes`** (`game/crates/base/src/city_sizes.rs`): `RunConfig::city_sizes()` answers the run's
own, the root makes the run's one `StreetLattice` of them and hands it on, and a reader asks the lattice or, for what is
no street's, its `sizes()`. A new size of the city is one more part of it: its default in `tuning`, its name in
`city_sizes::SETTINGS`, its range in `refusal()` and its lines in `DevFlags`' two tables. The command line and the page are read by
those names, and a page that names any of them is kept from the player's save by them, together with the one setting that is no
size, `--up-the-screen` (`docs/ARCHITECTURE.md`, "A setting a run is started on").

**The city's fixtures are one object's, `CityFixtures`**: the map lays it once, when the city is
finished (`CityDraft::lay_fixtures()`), and hands it out (`WorldMap::fixtures()`, which answers one that holds nothing on a map
that is no city). It holds a `Fixture` for each, the street trees, the lamps at the crossings, and the main road's traffic lights
(which stand where `TrafficSignals::heads()` says) and lights for people on foot (a precinct's posts are in the map's own record), and answers the ones of a kind, the tiles
the day is refused for them, whether a body reaches over a lamp's foot, whether a piece of ground may stand beside them, what a picture hides, the tiles the walkers go round, how far a figure steps aside, the streets that have one and the one nearest a place. Where a thing stands is decided by its
placer (`trees.rs`, `fixtures.rs` and `spots.rs` of `game/crates/city-dressing`), which only `fixtures_for()` there asks; the city's drawing, the closures, the seals, the
masts' sites and the ground a row is offered all ask the map's fixtures. **A lamp stands in a junction's box, which is no
street's ground**: its `Fixture` says it is on no street (`Fixture::is_on_a_street()`), so no street is counted as having one.

**Every other street fixture has its place too, and the game lays none of them** (`fixture_kinds::laid()`, in
`game/crates/rows`, names the kinds it lays): a lamp on each sidewalk of each block of the main road, the lamps along the sides and
the **spots**, where hydrants, mailboxes, newspaper boxes, bicycle stands and bins stand. A side, one sidewalk of a street
between two crossings (`StreetSide`), has one spot at most, its third and fourth tile from one end; none is on her own
street, the main road, a precinct, a lesson's street of the first two days, a side with a tree or within a tile of an alley or
an archway. Sites are settled before kinds, so a kind the game starts to lay moves nothing. The rules are
`docs/todo/2026-12-19-spotted-moose/plan.md`, section 1.1.

**Odd on both axes, and that is a constraint.** An odd lattice has a middle block, and the home goes
in it — see "The home" below. Everything downstream is stated over `CITY_BLOCKS` rather than over a
literal (the event locations per street, the crowd population per corridor, the arterial index), so a
resize moves the city and nothing else. It is still a density change: re-measure rather than assume.

**A 1-tile sidewalk does not work**: the rig's collision circle is 28 px across, so a sidewalk of one
36 or 40 px tile leaves 4 or 6 px of clearance a side and walking a street is threading a needle. Two tiles of sidewalk
is the number the whole layout is sized around.

### Three kinds of street

Every corridor is the same shape and they are not the same street. All of it is fixed for the run
and decided before a tile is laid — see `street_kinds::assign()` (`game/crates/city-making/src/street_kinds.rs`).

| Kind | How many | What it is |
| --- | --- | --- |
| `Ordinary` | everything else | Two lanes, a zebra at every junction with a carriageway on the far side, and traffic that gives way to somebody who wants to cross there (docs/MECHANICS.md, "The zebra is a negotiation"). Where the far side is a precinct there is no carriageway to zebra: the street ends at the precinct's edge instead, a T rather than a crossroads. |
| `Main` | **one**, north to south | The spine. Five times the traffic, signalled at every junction, and **what drives along it does not give way**: what stops it is the light (what turns onto it does, `docs/MECHANICS.md`). Every crossing at one of its junctions — the side street's two arms as well as its own — is two dotted lines rather than a zebra, because one light governs all four and a zebra on any of them is a promise the traffic there does not make. `CityMap::main_road_corridor()`. |
| `Pedestrian` | **two stretches of three blocks** | A retail precinct: paving frontage to frontage, no kerb, no cars, the busiest pavement in the city, and the best ground outside a park to bring a meter down on. `CityMap::precinct_stretches()`. |

**With one kind of street the only route question is *which way*; with three it is also *which
kind*, and that is the trade the whole game is made of.** A main road is quick to cross at a light,
lethal anywhere else along it, and bad ground to recover on; a precinct cannot kill you and is full
of people to walk into; an ordinary street is the middle of both.

**Two of the three are places, not classes.** A main road on each axis and a precinct corridor in
each gives a city with three kinds of street and no hierarchy among them: a spine that crosses
itself is two spines, and a precinct you meet on every third street is what a street is. There is
one main road because there is nowhere else it could be,
and a precinct is three blocks with an end you can see — one along the southern shore, one inland.
**Neither lies across the main road**: paved over one of its junctions from side to side, the main
road is a dead end for cars there, and they turn round on the spot into a full lane and stand on one
another. A precinct may end at the main road, since the junction keeps the main road's carriageway.
An inland span across it is rolled again; a shore span rolled across it moves along the shore, to the
nearer side, until it ends at it (the orchestrating session's pick, open to the player's overturn).
A span covers its blocks and the junctions between them, and its paving reaches the road edge of
the crossroads at either end: the box's own carriageway still crosses a real street, so a car
reaching the precinct has an ordinary T to turn at, but the box's precinct-side sidewalk band is
paving too, which is what keeps the crossing street from painting a zebra over a road that stops a
pavement's width later. That is where the bollards stand: a line of posts across the carriageway
at the paving's edge, so the street reads as closed on purpose rather than as the road running out.
The pavements either side of the posts run straight past them onto the precinct's own paving — a
pram walks past on the pavement, and nothing gets through the carriageway band between them, a car
or her. **Each post is a body** (a circle of the post's shadow radius,
4.8px, so the body is the drawn ground contact), and the posts stand `CityMap::BOLLARD_SPACING` (14px)
apart. Her collision shape is her 28px-wide body plus the pram's 8px circle, 14px out along her
facing, so a gap has to be narrower than her body to shut; 14px less two posts' radii leaves a
4.4px slit, and the row (seven posts 6px in from either edge of a 96px road, ten 1px in from a 128px
one) is a wall to her at every facing. *(2026-10-10, the player: "it will make the middle of the road impassable when going
from street to pedestrian road. that's okay. this is intended".)* The way from the street into the
precinct is the pavement either side, so the row is a detour inside the junction box, never a cut. Every
reader that asks where she or a pursuer can stand or step, and every flood that guarantees the
city stays walkable, sees a post's tile as blocked (`CityMap::post_tiles()`, which holds a quiet
square's statue or fountain footing too, "Block purposes"; folded into
`is_walkable()`, `is_open()`, `walk_field()`, `ReachabilityGrid` and the red arrow's ground), so a
pursuer goes round by the pavement as she does and a winnability check counts the row as shut.
The tile's type stays paving, so the ground and the crowd read it as before. The one exception is
the day's route tree (`RouteTree`), which grows on the lattice as the tile types lay it
(`ReachabilityGrid::build()` over `Mover::ground()`): a route that crosses a mouth's row is a detour by the pavement
inside the same junction box, which the street it runs along keeps open for every closure, and
growing it posts-blind keeps the corridor, and so the doors and masts and authored scenes placed
against it, where they were. The route line is drawn from that tree, so it can cross a row's cell;
the route rig (`game/crates/rigs`) keeps every plan a body's width off a post and goes round.
Crowd walkers have no bodies and walk through the posts; that is left as it is unless the player
finds it reads wrong. **Nothing drives on the span itself, on either axis.** A
street crossing it internally meets paving rather than a carriageway and gets no zebra — the box is
brick from edge to edge — so what would be a crossroads elsewhere is a T at a precinct's edge, the
precinct's own pavement continuing past it as the third arm.

The lattice itself does not move. Every corridor is still `sidewalk | road | sidewalk` and the
layout arithmetic is still a modulo, which is why a kind can never disconnect the city or shift a
block. **A wider main road was the obvious alternative and was rejected**: the corridor
cross-section is uniform by construction, a 1-tile pavement is too narrow to push a pram along, and
doubling a carriageway restates the traffic fairness contract for every street at once. What the
main road gets instead is everything that is actually a route decision — the signals, the
priority, the density, the recovery rate — and a drawing that says so.

### What the ground does to the meter

The ground is not calm-or-not; it is a rate, and choosing a route is choosing a recovery rate.
`GroundForTheBaby::of_the_city()` (`game/crates/ports/src/her.rs`) answers it from the tile she is
standing on.

| Ground | × decay | Walking decay |
| --- | ---: | ---: |
| Calm (park, forest, quiet square, courtyard, playground) | 2.0 | 12.0/s |
| Precinct | 1.5 | 9.0/s |
| Ordinary street | 1.0 | 6.0/s |
| Alley | 0.58 | 3.5/s |
| Main road | 0.02 | 0.12/s |

A rate rather than a state is what makes a precinct worth walking to although it is loud.
`CityNow::is_calm_zone()` stays a threshold beside it, because the *sleepiness* half genuinely is
one: only calm ground puts a baby to sleep.

**The multipliers are ratios; the absolute rates on the right are the design.** A change to the
walking decay moves all five to keep each ground's own rate where it was put — which is why the
main road gives back 0.12/s and an alley 3.5/s at a walking rate of 6.0.
An alley is worse ground than the street it cuts between and better than the spine, so the
shortcut is pressured ground rather than a way of recovering faster than the streets either side
of it; the `+3.0/s` of constant dread it adds sits just under its own 3.5, so an empty alley is
very nearly flat.

Tile types:

| Tile | Walkable | Effect |
| --- | --- | --- |
| `Building` | no | Collision. Drawn as an extruded 2.5D box. |
| `Sidewalk` | yes | Neutral. The default walking surface. |
| `Road` | yes | Neutral, but traffic events path along roads. |
| `Crossing` | yes | Marked road tile; traffic events yield here (mostly). |
| `Park` | yes | **Calm zone.** The sleepiness and decay multipliers above; the sleepiness one is a curve over the lot's size. |
| `Square` | yes | Open plaza. Neutral, high visibility, gathering events spawn here. |
| `Alley` | yes | +3.0/s excitement. Shortcut between blocks. Resistance contact point. |
| `Playground` | yes | Calm ground, same as `Park`. Sits inside parks; the `playground` ambient row that stands there (see EVENTS) is free. |
| `Home` | yes | Start and goal tile. |

## Generation algorithm

1. **Seed** a `Random` (`game/crates/base/src/random.rs`) with the run's seed.
2. **Lay the street grid** — a regular lattice of blocks and streets, the main road first, then
   **the tutorial's ground** (below), then the two precincts, neither across the main road, the
   inland one also refusing any span whose paving touches the tutorial's streets.
3. **Assign districts** — the home's block and the tutorial's blocks are claimed first (below);
   each other block gets a district tag that biases its contents:
   - `Residential` (most common) — plain buildings
   - `Park` — the whole block becomes a calm zone with trees and paths
   - `Commercial` — buildings + a `Square` carved out of the block
   - `Industrial` — larger buildings, more alleys, no parks
   - `Civic` — one big building; later becomes regime infrastructure
4. **Carve alleys** — each non-park block has a seeded chance of a through-alley bisecting
   it. Commercial blocks are exempt: they already have a plaza carved out, and a second
   hole through the same lot leaves slivers and an alley opening onto a square. **The middle
   block is exempt too**, unconditionally rather than through its own `Residential` chance: an
   alley there is a second, unguarded way onto ground nothing on it may ever threaten. See
   "The home" below.
5. **Lay out the parks** — every `Park` district is laid out from its paths (`ParkLayout`): a way in on each side (a park
   of one block leaves out its west or its east side), an open place near the middle, a path between the two, and one
   playground that lies along a path with one whole side, inset from the lot's edge: 8 by 6 tiles with swings, a slide, a seesaw
   and a sandbox where the park is two blocks wide (`LARGE` in `game/crates/facts/src/map/park_layout.rs`), 3 by 3 with the swings alone elsewhere. It is worked out once from the
   lot and the seed, and `CityMap::park_layout()` hands the same object to whoever asks where a park's things are. What stands
   in its middle is drawn from the seed too and moves no path and no playground, so it changes no tile of a city.
6. **Place home** — a 2×2 notch centred on the south edge of the **middle block**. The middle
   block is claimed as `Residential` before step 3, so nothing calm can be rolled into it and no
   zone can absorb it; exempted from step 4, every tile of its lot is still `Building` when the
   notch is carved, so it is never slid to clear an alley the roll no longer creates. See "The
   home" below.
7. **Validate** — see below. On failure, retry with `seed + 1`, up to 64 attempts.

### The tutorial's ground

**The tutorial's two walks, day 1's and day 2's, with their parks, are laid before anything else of
the city that lasts**, so every later placement refuses their ground (`TutorialGround`, inbox #1838 in
merry-wombat; inbox #1954 in cozy-squirrel). The ground is a pure function of the main road's corridor, the city's
seed and the home's block, worked out once after the main road is rolled and held by the map
(`CityMap::tutorial_ground()`); a recipe city, made from exact pins, lays none. Each walk is a value of
the ground (`TutorialGround::walks()`, day 1's first): its junctions, lesson streets, park, park
street and that street's far junction. **Day 1 walks the first walk's route**, which
`lesson_route()` (`game/crates/routes/src/lesson_walk.rs`) reads off the map: nothing searches a city for one, and no city is drawn again
for want of one. The second walk's route is read by the generator's second opinion and the tests;
nothing in play is handed it, and day 2 plays as an ordinary act-I day.

- **The first walk's route** is one lesson street along the doorstep's corridor, away from the main road, one
  bend at its far end, and three more north or south as the seed's hash picks, five junctions in
  all, the last on the park's near corner (the park junction). **A route ends where it touches a park**: the street that
  goes on from that junction along the park (the park street, `park_street_key()` of the walk) is
  laid, marked and kept plain like the rest of the ground, but it is no lesson street and no part of
  the route; the opening shot runs along half of it, from beside the
  park's middle to the park junction. The
  route's end is the first sidewalk cell of the park street beside the last junction's box, the end
  cell, where she steps off toward the grass. The step out of the door onto the doorstep's street is not counted as the bend, so the bend is one
  street from her door and the long run after it teaches the lessons in turn. The first run
  leaves east when the main road is on corridor 3, 4 or 5 and west when it is on 6, 7 or 8, so no
  lesson street runs along the main road. Four shapes exist, mirror images of each other.
- **The first park** is one block, a `Park` with a playground, inside the elbow on the park street's home
  side, the route's last junction at its near corner, three blocks from the home when the run goes north, which is as near as calm ground may be,
  and four when it goes south. It is an ordinary calm area
  after day 1: it counts as one of the city's five to seven (so a city rolls one calm block fewer
  elsewhere), it may be requisitioned from act III, and it may be day 12's swing park. It is calm on
  day 1 because every block starts at the first step of its arc.
- **The second walk's route** is the first's four lesson streets and one street more, the leg,
  straight on from the park junction away from the home's column, between two plain blocks, to the
  leg's far junction: six junctions, the last on the second park's near corner. Its park street goes
  on straight from the leg along the second park, as the first's goes on straight from its last
  lesson street, so the second walk's end cell stands on a street of its own that no seal touches.
  The leg runs along neither park, so the route reaches the second park at the leg's far junction
  first, and no street of the first park is on it.
- **The second park** is one block, a `Park` with a playground, beside the second park street on the
  side the long run went: in the first park's row, two blocks from it with a plain block between
  them, its near corner diagonal to the leg's far junction box, farther from the home than the first
  park, and never beside the main road. It is laid and counted as the first park is: one of the
  city's five to seven calm areas, it may be requisitioned from act III, and it may be day 12's swing
  park. *Proposed, not asked for:* its place and its street (the alternative turns its street the
  long run's way at the leg's far junction, one marked street and one plain block fewer, a far
  junction beside the first park street's dead end, and on the southern shapes a plain block in the
  map's outermost ring), and that it counts toward the five to seven, each open to the player's
  overturn.
- **Fourteen blocks are claimed plain residential**, as the home's block is: both sides of every
  marked street but the two parks, which for the first walk are both sides of every lesson street,
  the block outside the bend and the two blocks past the far end, and for the second the block
  diagonal to the second park across the leg's far junction and the two blocks past the second park
  street's far junction. None of them is in the map's outermost ring. A claimed block cannot be
  taken by a calm zone or the apartment complex, cannot be rolled calm, is handed no built kind and
  gets no courtyard, so no square's corner, courtyard archway or open ground opens onto the route.
  A plain block may still roll a through-alley, whose mouth the day-1 seals wall.
- **Twenty-two streets are marked**: the five lesson streets of the two walks, the two park streets
  and the fifteen side streets that meet a walk at a junction past the first or a park street at its
  far junction. No lasting hard barrier is placed on a marked street: a dead
  end is never made of one, a big building or the power station never covers one (each has a claimed
  block beside it), the inland precinct's paving never touches one or a junction box of either walk
  (a rolled span that does is refused and the roll tries again), and the apartment complex and the
  calm zones never absorb one. **Barriers placed at dawn are not kept off** (inbox #1838 in merry-wombat): seals, the
  day's closures, the region wall, the masts and every catalogue row stand there as anywhere.

The ground's second opinion is `validation_problems()` (`game/crates/city-making/src/validation.rs`): every marked street is a
standing, ordinary street, every junction box of both walks and both park streets' far boxes are
unpaved, every claimed block is a single plain residential block, and of each walk, its park is a
one-block park with a playground where calm ground may go, its route is read off the map, and a calm
area other than its park is reached from the doorstep's street with its route's ground taken out
(`TutorialRoute::reaches_a_second_area()`). For the second walk the first park is taken as closed and
not counted as well, since on day 2 it is spoiled and off the tree, so the area found is one day 2's
other branches can be grown to. A city that fails is refused and `generate()` rolls the next seed.

### Carving is rect subtraction

Every hole — alley, plaza, home notch — is applied to the block's list of building rects by
the same `subtract()` operation (`game/crates/city-making/src/pieces.rs`), which returns the up-to-four rects that
remain. Holes compose without special cases, and the building rects are exact by construction.

**No building is one tile high: every piece is at least its lot's least rows deep, which is the one
number `tuning::MIN_BUILDING_ROWS` (4: one floor of two rows and two rows of roof) unless the city's sizes say
another (`CitySizes::house_rows()`; at 2, one row of wall and one of roof), courtyards and every other cut
included**
(the player's rule, noted 2026-12-03 as inbox #1957 in minty-gecko). A roof with no wall, or a wall with no
roof, is a strip and not a building. Width is free (a reading of the rule, open to overturn): a piece one tile wide and four deep is a
narrow building. **A roof keeps at least three rows** (`LEAST_ROOF_ROWS`, `game/crates/houses/src/put_up.rs`), 5.5 m, whatever height a district rolls, so that a room and a
hallway fit behind the front, and the wall gives way to it but never its one floor (`wall_of()` there), so a house of
four rows has two of each (the player: "the block sizes need to be bigger to fit some reasonable house size", inbox
#2506 in olive-hawk; the three rows are a proposal). **A piece is never dropped to get there**, because dropping one leaves `Building`
tiles with no house over them — invisible walls the player walks straight through — so a cut
that would leave a shallow piece is laid differently:

- **An alley across a block** is cut on a multiple of half the least rows, at least that many rows
  from the lot's north and south edges (`BlockLayout::alley_rect()`).
- **The court's north and south bands.** A courtyard's court is rolled inside its lot, then moved
  if it leaves fewer rows of building along the lot's north or south edge than the lot leaves
  (`court_rect()`, `game/crates/city-making/src/blocks.rs`): what the lot leaves, `(rows - court) / 2`, and never more than the
  least rows. Those bands span the whole lot with the court on one side and a street on the other, so
  nothing could take them over. On the single-block lot, twelve rows deep with a court four deep, the
  court therefore always sits with four rows of building north of it and four south; at a least of 4 on
  a block of 10 it keeps its four by four and sits with three and three, and the pieces beside it, as
  deep as the block leaves, are the least rows of that lot (`least_rows_in()`,
  `game/crates/city-making/src/pieces.rs`). The court of
  an apartment complex keeps the least rows north and south of it, on a multiple of half of them.
- **A courtyard's archways, `CitySizes::archways()` of them (one in the game's cities).**
  Each is one tile wide, from the court to the nearest point on one of the lot's four edges. The first
  is on the side the block's roll gives; a second is on the side opposite it, so each opens onto a street
  of its own and a court with two is walked in by one street and out by the one across it. The opposite
  side always has room, so no other side is tried (`archway_sides()`): the court keeps
  the least rows north and south of it, and the strips west and east of it are as deep as the court, so an
  archway through one can leave a piece shallower than the lot's least, which the next bullet joins to
  its neighbor as it does beside any archway.
  The number is asked of the lattice the city is laid out on, with the least rows; a court's own ways in are its layout's (`BlockLayout::passage_rects()`), a list in the order
  they were cut.
- **A shallow piece beside an archway, or any other hole.** After a block's cuts, every piece shallower
  than its lot's least is joined to its neighbor above or below (`without_shallow_pieces()`): a
  neighbor of the same columns is merged whole, and one that spans the row's columns and shares an
  edge with them gives it that strip of its own rows, so the corner is one taller piece and the
  neighbor is the narrower for it. The tiles are the same; only the pieces move.

The wall across a dead end is that deep too, on a street running up the screen.
`game/crates/city-making/src/tests.rs` asserts that no piece of any seed is shallower than its lot's least and that the building rects
and the front yards cover every `Building` tile exactly once.

**Every building casts a one-tile shadow to its south and west**, from a light standing to the
north-east: a full tile where its own footprint sits at that tile's north-east corner, and a
triangle cut on the 45° diagonal from a corner's north-east to its south-west, the building's own
side filled, where only its north neighbour does. `game/crates/shadows` (`ground.rs`) works out the tile union
of every building's own footprint at once rather than one building at a time, so two buildings that
share an edge shade as one and nothing is drawn on the seam between them — an alley beside a
building therefore carries that building's own shadow band down its length, which is part of what
makes an alley read as one. Drawn flat on the ground layer, under everything that stands on the
ground.

**What stands on a roof casts its shadow there too, and the part that passes the roof's edge is moved
down the screen by the height of the building** *(inbox #2215 in woolly-lemur: "shadows *on* the roof need to be drawn
and if they go over the side of the roof that part of the image needs to be moved vertically by the
height of the building")*. `HousesShade` (`game/crates/shadows`) works out where each shadow lies, for
every roof and for the street:

- **A thing's shadow is its own picture's outline, pressed flat along the same light**
  (`RoofSilhouettes`, `game/crates/houses/src/roof_outlines.rs`): for every px a point stands up the picture it falls 0.65 px west and 0.65 px
  south, as long as the modelled people's long shadow. A section of duct, a low box along the roof,
  casts the ground it covers.
- **Past the edge it falls straight down**, by the wall's drawn height onto the street and by the
  difference of the two walls onto a lower roof, and no further along the light, as a building's own
  shadow is one tile whatever its height. A taller building standing in its way stops it, and one
  behind the thing, to its east or north, does not. Where the next roof south covers all of this
  building's front no wall is drawn between the two, so the shadow runs on across that roof where it is; where
  upper floors show over a lower roof, it falls by them.
- **A taller building casts on a lower roof beside it the one tile it casts on the street**, by the same
  rule of full tiles and corner triangles, the two low roofs beside the home's steps among them, which
  stand at the foot of the home's front. The pieces of a courtyard are one roof and cast none on each
  other.
- **A roof's reach over the sidewalk is roof like the rest of it**: a shadow that crosses it lies on it, and the
  tile a taller building casts on a lower roof beside it starts as much farther up the screen as the taller
  roof's edge does. The buildings' shadows on the ground know nothing of the reach.
- **No spot is darker than one shadow makes it**: every patch of shade is made of polygons that never
  overlap (`Shade`, `game/crates/paint/src/shade.rs`), and the street's is drawn only where no building's own shadow lies already.
  **So what falls from an ordinary roof is mostly not seen**: equipment stands a column in from the
  roof's sides, and what passes the edge lands inside the tile the building itself shades. The power
  station's two chimneys are tall enough for the far ends of their shadows to show on the street.

Nothing on a roof moves, so each roof's shade is worked out once, when the roof is prepared or when a
neighbor or the street beside it asks, and drawn by the building over its roof and under what stands on
it. A roof furnished anew by a scene recipe has it all worked out again (`Houses::furnish_a_roof()`). No rule of the
game asks about a shadow, and the chalk she reads, the halo, the people and the cars are all drawn over it.

### Guarantees

Checked by `validation_problems()` and by the sweep of cities in `game/crates/city-making/src/tests.rs`:

- Every walkable tile is reachable from the home.
- Every calm area is somewhere calm ground may go: clear of the home, clear of the map's outer
  ring of blocks, and clear of the two block columns beside the spine. See "Where calm ground may
  go".
- At least **5 calm areas**, no two adjacent (so the calm is spread out). An area is one
  block or one multi-block zone; see below. Both tutorial parks are among them.
- **The tutorial's ground holds** ("The tutorial's ground" above): both walks' streets stand, the
  blocks round them are plain, each park is a one-block park with a playground, and from the doorstep
  each walk's route leaves a calm area other than its park within reach, the second's with the first
  park closed too. So **every generated city has both days' tutorial routes** (`lesson_route()`):
  day 1's, the doorstep's street, four lesson streets and a park at the corner of the junction the
  last one ends at, and day 2's, the same four and the leg to the second park's corner; and the seals
  can close day 1's: no lesson street runs along or ends at the main road, none is a precinct, none borders the home
  block or open ground other than the park, no side street's stub opens onto open ground, and no
  junction box opens past the pavement left of a street the city does not have. A route is the
  guarantee, not every lesson standing (a lesson can still miss for other reasons).
- At least `MIN_CALM_ZONES` (1) of them is a **zone**, and at least one zone is the **2×2
  square** — the shape the lap argument is stated over.
- The home is in the **middle block**, and is at least `least_walk_to_calm()` (30 on
  the game's lattice) *walking* tiles from the nearest park. Both, together — see "The home".
- Building rects tile the `Building` tiles exactly, with no overlaps and no gaps.
- Exactly one big building is the **power station**, its front door on a real street at least
  `POWER_STATION_MIN_BLOCKS_FROM_HOME` blocks from the home and outside the home's region.
  See "The power station".
- One **park with a playground is day 12's**, the park that day's task sends her to the swing of
  (`plan_the_swing_park()`, `BlockPlan::forced_open_day()`). A park whose arc already
  requisitions it is preferred; in a city whose arcs take no park, the chosen one gets a
  `Requisitioned` step of its own on `BlockCause::Taken`, and the calm that lasts to the end is
  counted without it. Drawn from the seed's hash rather than the generator's stream, so no other
  draw moves. A city with no park is refused. See "Block purposes".

**The city a run plays is a function of the run's seed alone**: `generate()` (`game/crates/city-making`) walks to the
next valid seed deterministically, so a run resumed from a save is built on the city it played, and
the facts beside the snapshot (the fenced park, the alley tiles) are blocks and tiles of that city.

**Each day adds its own, planned with the day rather than checked of the city.** At least two calm
areas stay reachable through the day's closures ("The invariant"), and some calm stays reachable
through the day's events, since every body the day places is judged by the rules that keep its
routes open (`game/crates/street-judge`; the routes reach the calm). And on the three
days the resistance sends her to one narrow place — **day 9's region door, day 12's swing and the
power station's front door on the last night** (`resistance_steps::narrow_target_on()`) — **a route
from home to that place is kept open by construction**, so the day's own closures, seals and
bodies never seal it off:

- **The place is tree ground.** The station's front door is joined to the day's corridor by a spur
  on the last day (`grow_a_spur_to()`, `game/crates/routes/src/growing.rs`; see "The power station"); a region door is a boundary
  crossing the tree already uses, or a crossing of the main road, a door on every day whether or
  not the tree uses it ("The main road is never walled"), so the day's task can name a main-road
  guardhouse; a swing stands in a park, a calm area the tree already reaches.
  So no seal stands on the way to it, no closure is placed on it and no catalogue wall is sited on
  it, by the rules each already follows for the rest of the tree.
- **The closure planner (`plan_closures()`, `game/crates/closures-and-regions`) asks for it before accepting each closure**, beside the calm: a closure that
  would cut off every tile of it is refused. The second opinion, as it is for the calm.
- **The catalogue's own bodies keep the tree open as they are placed**, since friction stands on the
  corridor: every body a day judges, at dawn or on her walk, is judged by the rules that keep her
  line through its junctions, a way across the street at each, its walked sidewalk and a pacing
  beat's opening open (`RouteLine`, `WayAcross`, `RouteSidewalk`, `PacingOpening`, in `game/crates/street-judge/src/rules`) and by the one that keeps its ground off the streets
  free (`RouteGround`: no obstructing body's disc, no deadly row's catch round where it
  holds its place and no counted row's line reach covers a tile a route runs along on a
  square or a courtyard's archway), asked against everything already down, the seals and the region wall's own
  bodies included. The run's scars and the park spoilers are asked `RouteGround`, with
  a street's route tiles and the street she starts on counted too, and the two line questions
  (`RouteLine`, `WayAcross`) among what is placed and stands so far, since they stand where
  they stand rather than where a draw put them; the spacing is not asked of them. So no body
  closes the tree, and nothing floods the city to see whether one has. A soft seal stands only off
  the tree, so its bands never cut the tree's way to the place.

**What it promises is one tile of the place, not every tile of it and not a tile chosen ahead.** The
pool is the tiles the contact may stand on (`narrow_target_tiles()`, `game/crates/facts/src/plan/placing.rs`) that pass the
director's own refusals of the tile — walkable, not closed, not held (a door excepted), not on the
home block, not in a walled-off alley — and the director draws among them asking reachability of
every draw, so the tile it picks is one the day kept. The contact itself stands on the thing the
tile belongs to and is reached from that tile: on day 9 one of the door's gatehouses, a solid body,
which she crosses the door beside; on the last night the station's door on its facade, touched from
the pavement tile the day kept. Planned on the day number alone, never on
the run, so the day is the same whether or not this run will be offered the step. **One thing it
does not cover:** a moving event, which has no body to seal anything with (a hard-fail mover counts
where it starts).

**Nothing placed during the walk closes a route, so nothing is checked live** (inbox #1173). The
day's routes are fixed at dawn, and everything drawn or sited while she walks — each unit's draw as
she comes near it, day 3's fire, the poster crews, her route's bag, day 11's added mast — is what
the day's own placement rules accept, none of it a body across her way. Day 13's task roadblock is one dawn already stood beside her routes, on a
street no route runs along (`game/crates/dawn-phases/src/roadblocks.rs`), or one put across the
nearest such section out of her sight in place of what it held
(`section_to_swap()`, `game/crates/resistance/src/tasks/roadblock.rs`); either stands off the routes and closes none of them. Where the resistance may send her is worked out as the walk starts, from the dawn's plan, and
learns each unit's draw as it is drawn (`DayReach`, `game/crates/ports/src/placing.rs`). **Every place it fixes for her to walk to is
asked one question wherever a contact is stood or moved, by where the place stands**
(`lead_to()` in `game/crates/resistance/src/tasks/way.rs`, `WayConfirmation`). A place inside the ground already
drawn round her stands as it is: her own paths reach it without coming within
`clear_by()` (`game/crates/dawn-phases/src/way_confirmation.rs`) of an undrawn unit. That ground is the stream radius the walk keeps drawn
round her, and, where she reads a mark, what a task looked for near her draws first, as far as it
is looked for and `draw_ahead()` of the unit draw beyond. A place beyond that ground has a way from home
confirmed, the units along the way and round the place drawn first, so nothing drawn later can
shut the way or stand on the place. A place that is refused is no place: a search takes its next,
a move is not made, and a step left with none has nowhere to go that day. Day 8's burnt building
stands where the run's fire burned, also on a day none of its frontage can be reached. Where
several places answer a task (any man shouting, any roadblock, any live mast), the red arrow
points at the closest on foot, chosen again twice a second over the ground as it has drawn: a
choice, not a place fixed. A man shouting or a roadblock it points at is in the world, which the
streaming keeps to the ground drawn round her, and the contact stays where it was stood; a mast it
moves day 11's contact to is asked the same question. Day 10's neighbor is given a walk
home the units along which have drawn, laid again where one of them stood a body across it
(`where_the_walk_begins()`, `game/crates/resistance/src/tasks/neighbor_walks_home.rs`).

**Day 12's place is a park that is open whatever its state, and the day owes her a second one.**
*(PLAYTEST-119: "we can just force open the park she needs to go to that day"; PLAYTEST-122: the
day "guarantees a second open park she can reach from the swing".)* The swing's pool is the swing
of the one park the city chose for the day — no other park's — and that park is a park on day 12
whatever its arc has reached (`CityState::purpose_of()`), so everything above plans around it as the
calm area it is that day. Once she has reached the swing it is taken, so the calm she settles the
baby in has to be somewhere else, and the day plans for that too:

- **The closure planner already keeps two calm areas reachable**, so one of them is not the swing's.
- **One other area is clean.** Day 12 is the first day of act IV, so every area is unused and the
  calm rule has kept them clean (`CalmAreas::unused_ground()`); where she has used every area there
  is, the one the spoilers pass over is kept clean the same way (`keep_one_calm_area_clean()`,
  never the swing's park).
- **A route to it is kept** by the day's route rules, which keep the tree open, and the tree reaches
  the calm. Reached from home, it is reached from the swing: the swing is kept reachable from home,
  and walking is the same both ways.

Which areas count as calm on day 12 is any calm purpose, not only a park: a forest or a quiet
square settles the baby as well as a park does.

## The home

**It is the middle block, and that is not a preference.** Half the directions out of a boundary
block are a wall, and a city you can only leave two ways is smaller than the one that was generated.

**Two rules compete for the same thing** — *the walk out has to be long enough to matter*: the home
in the middle, and `least_walk_to_calm()` (`game/crates/city-making/src/calm_ground.rs`) between the doorstep and the nearest park. Settling that
by walking the home **outward** from the centre until it is far enough from calm ground is what puts
the front door against the boundary, one or two blocks off centre on most seeds.

So the competition is settled somewhere else. The middle block is claimed before any purpose is
assigned, and **calm ground is kept a clearance of blocks away from it**
(`is_too_near_the_home()`) — so the distance guarantee holds where the home *is*, rather
than deciding where it goes. The clearance is derived from `least_walk_to_calm()` rather than
authored beside it: a block `d` away starts `d × period()` tiles out, of which a block is the
home's own lot, so the clearance is the smallest `d` clearing the guarantee. It is a floor, not the
guarantee — walking is not straight-line — and `validation_problems()` still checks
the real thing.

**And that is what the lattice size is for.** Both rules can only hold on a city whose centre is
`least_walk_to_calm()` of walking from every park — a 7×7 lattice is not, and 11×11 is, with the
home central on every seed and the guarantee satisfied with room to spare.

**One consequence of a central doorstep is a difficulty change hiding inside a layout change, and it
is not measured.** The crowd is a *field* of fixed population in a fixed-size box around the player,
and `CrowdField::corridors_in_the_box()` clamps that box to the city — so a doorstep near the boundary has
the box hanging over the wall and the same agents spread across fewer streets, while one in the
middle has the full set of corridors in range and the same population covering more of them. Day 1
at the front door should therefore be *thinner* per street than a boundary doorstep, which is the
opposite direction from the open crowd difficulty question. It wants measurements — contacts in a
forty-second walk down a lane centre against the midline, and the mean wait at an arterial kerb —
rather than an assumption.

**Her home block's own three lots — the door's own and the two flanking the notch — are the same
rects on every seed**, where each holds the least rows of a building: a flanking piece that cannot
is a **front yard** (`CityMap::front_yard_lots()`), of which the game's own sizes have two, as buildings of six rows do, and
buildings of two rows none. Its tiles are `Building` on the map, not walkable, and it is in no `building_lots()` entry. What stops
her is a body (she slides along solids, `game/crates/slide`), and the only body over a lot is a house's, so
`put_up()` (`game/crates/houses/src/put_up.rs`) stands a low one on each yard as on each building lot, drawn as the front
garden on that side of her steps, whose picture has its own shade: she walks through neither piece beside her door. The notch is centred on the south edge of a fixed-size lot
(`HOME_SIZE_TILES`) inside a block whose own size (`StreetLattice::block_size()`) never rolls, so
nothing about where the home sits or how big its lots are depends on the seed to begin with —
only what a seed's own lattice puts around it does. `put_up()` reaches past every per-seed roll on
these three buildings as a result: a fixed wall/roof colour and window pattern
(`variant_for()`, a hash of the lot's own position rather than of the city's seed) and a
fixed height (`height_for()`): `HER_FLOORS` (3) for the one lot the
door's own world-space span stands in front of and one floor for the others, a yard two rows deep standing one row high,
so the block reads the same however a run's own dice landed elsewhere. Her own building has three
floors: she lives on the top one, the third as the street counts them (floor index 2, the ground floor is 0), where the
escape begins (PLAYTEST-131). `House::neighbor_floor()` boards that same floor for the
neighbor too, down the hall from her own door. Her own building's roof carries roof furniture as any
other does, and the one row of each front yard's low building is under the three rows
`House::roof_interior()` needs to place anything, so a yard carries none. Everything else about a home-block front (a
window in every bay of the ground floor, no fire escape, no extra entrance door, no sheet) is as "A front is put
together from parts", below, says; this is only what decides its wall/roof color, its
window style and pattern and its
height. The block's *size and shape* still come from the seed's lattice — only how it is drawn
does not.

**Her own building has the escape's floors, and looks like an ordinary house** (inbox #1955 in the
player's chat of 2026-12-03, refined by inbox #1971 in merry-swan on 2026-12-04). It has three floors, as high as a house of
the city goes, and as many as the escape's building has from the street up: the lobby on the ground and the two hallways above
it (`HER_FLOORS`), a count held equal. Its windows are drawn so the outside looks
right on its own: a window in every bay of every floor, the ground floor included, except the bays
her street door stands in front of (`House::is_under_her_door()`), so a front as wide
as her block (five bays) shows five windows on each upper floor. The escape's
hallways are fifteen tiles whose north wall reads window and wall lamp three times, a window, the lift,
a window, wall lamp and window three times (in the pictures of the hallways, `Rooms` in
`game/crates/escape-building/src/rooms.rs`): eight windows
to the front's five: the inside
may differ for artistic reasons, the neighbor's boarded window being one that only the outside shows. The
wall, the windows and the ground floor are the kit's own parts, as any house's, its bricks always brown
(`palette::her_wall()`); none of
the escape's wall pieces is drawn on the outside of any building. `put_up()` works out once which lot the
door stands in front of (`is_her_lot()`, the lot whose world span overlaps the door's) and hands
it to that house with the door's span (`Whose::Hers`); the height and the
neighbor's window read that one answer. `game/crates/houses/src/put_up/tests.rs` holds the front to its three floors, and
`house/tests.rs` there that every bay but the door's draws a window.

## Calm zones

A calm **area** is one place to go, and it is either a single block or a **zone**: several blocks
with the streets between them absorbed, painted as one unbroken piece of ground. Every city has one
or two zones.

A zone's footprint is one of `tuning::CALM_ZONE_SHAPES` — **2×2**, **2×1** or **1×2** — and the
first one a city places is always the square, so the guarantee the shapes were added under survives
word for word: **every city has somewhere with a route through it rather than a lap round it.**

What a footprint costs the lattice is stated over the rect rather than over a side: a `w × h` zone
absorbs `w(h−1) + h(w−1)` streets — **four** for the square and **one** for a rectangle — has
`2(w + h)` streets round it, and contains `(w−1)(h−1)` junctions, which is **none** for a
rectangle. **Anything written as `2 · CALM_ZONE_BLOCKS · (CALM_ZONE_BLOCKS − 1)` is the square's
answer to the first of those**, and it agrees with the general one only while every zone is a
square.

| | one block | 2×1 zone | 1×2 zone | 2×2 zone |
| --- | --- | --- | --- | --- |
| ground | 10×12 tiles | 27×12 tiles | 10×30 tiles | 27×30 tiles |
| in px, a street's tiles being wider | 320×384 | 928×384 | 320×1008 | 928×1008 |
| one walk across it | 4.0 s | 7.5 s | 8.1 s | 11.0 s |
| a full meter of calm | 6.0 s | 8.4 s | 8.4 s | 11.9 s |
| walks across it to fill the meter | 1.5 | 1.1 | 1.04 | 1.08 |

The rate curve needed nothing adding for the new shape and that is the point of it being a curve:
`sleepiness_calm_multiplier` is `1 / sqrt(blocks)`, so a two-block lot lands between the other two
and pays for about one traverse of its long side, exactly as the square pays for one diagonal. A
rectangle is a *length* rather than a diagonal — you walk it end to end, and which end you come in
at is a route decision the square does not offer.

**The reason zones exist at all is the lap.** A player who reaches a single calm block spends the
sleep phase walking in a circle inside it, and that is not a bug and not a balance problem — it is
exactly what the rules ask for. Standing still *drains* sleepiness, so progress requires motion; a
calm block is ten tiles across and twelve up; and progress-requires-motion plus small-calm-area is jointly
sufficient for a lap. A shorter day changes how many laps there are and cannot remove the lap, and
no balance pass will.

The numbers are the table above, and they are held as relationships
rather than as values, on the px of the streets she walks: a traverse is worth a real share of a full meter and **not** the whole of
it — if arriving filled the meter, arriving would be the whole game — and the four shapes are
within half of each other in traverses-per-meter.

**The rate is a curve over the lot's width, which is what keeps the small ones worth going to**: a
single block is paid for its size, so *which* calm area to head for is a question about where it is
rather than about how big it is. The curve pays for the lap; it does not make the block bigger, and
the geometry is untouched — a block is a lap and a zone is a route.

**A lot is one lot to its rim** (`CityMap::lot_holding()`): the rate, and which park she settled in, are asked of
the lot whose ground she stands on. The lot with the nearest middle (`CityMap::block_at()`, which is for what
happens on a street) is a house block across the street along much of a zone's rim, so a zone's edge would fill
at a single block's rate, and a park she settled at the edge of would not be the one tomorrow spoils.

The rest of the calm stays single-block on purpose. Which calm area to head for is a real question
only when they are different from each other: a small quiet square two streets away against a big
park across the city is the decision that spoiling yesterday's park exists to make matter, and a
city of nothing but zones would flatten it again.

### Where calm ground may go

**One question, asked of a footprint**, so a single block, a zone and a courtyard obey one rule
rather than three that drift apart — `calm_may_lie_here()` (`game/crates/city-making/src/calm_ground.rs`). Three clauses:

- **Never near the home.** The oldest of the three: the walk out has to be worth walking, and with
  the home pinned to the middle block this is where that is settled. See "The home".
- **Never in the outer ring of blocks.** *"Another way to get density is to make a rule to not have
  a calm area at the edge of the map or next to the main road."* A calm area against the boundary
  has the ring of frontages behind it, so half its approaches are a wall and it is a destination
  you can only arrive at from one side. This clause is also almost all of the density argument:
  the ring is **40 of the lattice's 121 blocks**.
- **Never in either block column beside the main road.** Worth only **eight** blocks on top of the
  ring, because the spine runs down the middle where the home clearance has already taken a 5×5
  out — so this one is justified on design rather than on density. The main road gives back 0.02 of what an ordinary
  street does, so a park you can hear it from is not calm ground; and if calm never sits beside it, **crossing it
  always leads somewhere worth crossing for**, which is what makes it a soft block rather than a wall. It is the
  expendable clause by the player's own words — *"the not next to main road rule is not that important, you can
  remove it if it loses too much freedom"* — so if the field ever gets too tight, this comes out before
  `MIN_CALM_BLOCKS` or the non-adjacency rule are touched.

The tutorial's two parks are placed before the field is used (the 16 blocks of "The tutorial's
ground" are claimed first), and a city's other calm is rolled from what is left, the spread rule's
ring round each park included.

The eligible field, on the 11×11 lattice, for a single calm area:

| eligible blocks | count |
| --- | ---: |
| the lattice minus the 5×5 home clearance | 96 |
| + no calm in the outer ring | 56 |
| + no calm in the two columns beside the spine | **48** |

**Measured over 40 seeds, and the room is there.** Nothing lands at the edge or beside the spine,
against 4.42 areas per city touching the edge and 1.50 beside the spine with the clauses off, and
the count is unmoved — 8.85 areas of which 3.00 courtyards, against 8.43 of which 2.55, with open
calm inside its 5–7 band throughout. Generation retries per city are **0.00**, against 0.50 with the
home clearance stated as a distance instead: a courtyard cut beside the front door fails the
home-distance guarantee and rolls the whole map again, where the clearance refuses the block.

**The spine clause is stated over `CityMap::main_road_corridor()`** and nothing else. **Asking
`CrowdLanes::arterial_index()`, which only tests do, where the spine is is the trap**: it answers for both axes,
which is how a phantom east-west arterial gets into a busyness curve and a zone that would absorb the middle
east-west corridor gets refused. There is one main road, it runs north to south, and a guard on the other axis is a
guard on nothing.

### What a zone does to the lattice

This is the part that costs something. A zone absorbs the two horizontal streets between its
rows and the two vertical ones between its columns, so:

- The **junction in the middle of the zone is gone** — nothing reaches it.
- The four junctions on the zone's edges become **T-junctions**. The lattice is not a full grid and
  cannot be derived from a coordinate, which is the price of a zone and is most of what makes one
  worth having.
- **Route redundancy stops being true by construction** and has to be checked by search. See
  below.

Two rules keep a zone from taking something the city cannot spare, and both are the rules every
calm area obeys, asked of the whole footprint:

- **Somewhere calm ground may go at all** — see "Where calm ground may go". The clause that keeps
  calm out of the two columns beside the spine is also what stops a zone absorbing a stretch of it,
  so this needs no guard of its own.
- **Never beside other calm**, the same rule a single calm block obeys.

The streets it absorbed are absent from the map (`CityMap::has_street()` answers false for each), and
`Today::blocked_segments()` adds them to whatever a day has closed. Every route search takes that set, so the graph half of
`StreetNetwork` — route counting, the invariant, the doorway exemptions — needs no special case: a
street that is not there is a street that is permanently shut, as far as a search is concerned.
What is *not* true of a closure is true here and matters: **the ground is calm and
open**, and the player walks over it. A zone is a shortcut as well as a destination.

The crowd asks a different question. An agent travels the lattice, so it checks `is_street()`
and diverts at the T-junction rather than strolling across the grass — the same move a
barricade already produces, with the same good side effect: the street with nobody on it is the
street that does not go through. What stands *in* a street for the day is a second question, and the
two kinds are asked it at different distances: a car reads a held segment and any body on its own
lane from the last junction, because its turn needs a junction box, while a walker walks into a
street that is shut further along and turns where it meets the body itself — a soft seal's
sidewalks, or the tiles whose middle a stationary solid body covers (`WorldMap::obstructed_tiles()`) and the
sidewalk lanes beside it whose line lies in a strip it leaves narrower than she is wide.
See docs/MECHANICS.md, "The crowd goes round a seal".

The zebras on a zone's edge are the case that looks obvious and is not. A crossing sits where a
*pavement* lane meets a *carriageway*, so most of them still make sense — the pavement is there
and the road is there, and only the arm of the junction beyond has gone. What does not is the
**stub**: the quarter of each T-junction on the zone's side, which nothing drives down (a car
diverting turns on the junction's own road band, a tile earlier) and nothing has to cross. That
becomes pavement, so the road visibly ends at the junction instead of poking into the park.

**A dead end's plug and a big building's mass leave the same stub**, and `game/crates/city-making` seals it
the same way — over "ground that just stopped being a street" rather than three times, once for a
zone, once for a wall built right at a junction's mouth, and once for a mass that swallows a whole
street. `seal_the_stubs()` (`zones.rs`) is the one function every hard blocker calls after it takes its
street: no zebra leads to ground that is no longer a street, whatever took it.

### Route redundancy

The design **wants** at least two distinct routes from home to every calm area, so that a spoiled
or blocked route always has an alternative. On a full lattice that holds **by construction** rather
than by search: carving only ever happens *inside* blocks, so the street lattice is never cut, and a
full lattice cannot be disconnected by removing any single corridor.

**A calm zone puts holes in the lattice, so the construction argument does not survive it** and the
property is checked. `StreetNetwork::route_count()` is that check — the same one the day's closures
use — and a zone's absent streets simply join the closed set it is given.

**And what is checked is weaker than the wanted property, on purpose.** The second route is an
**offer** (see "How the corridor is built", and `RouteTree`, which manages it for 241 areas of 241
the map allows one to) rather than something placement is gated on. Three things hold instead, and
each is stated where its decision is taken:

| | |
|---|---|
| the generator | every calm area stays **reachable**, whatever hard blockers took |
| the day | at least `MIN_CALM_AREAS_REACHABLE` calm areas are still reachable after the closures |
| the city | **no single street cuts off all the calm** — the winnability sentence edge-disjointness stands in for, asserted directly |

The count of *areas* is two because one may be spoiled with events while its ground remains
walkable. A physically fenced area is removed from `calm_blocks_now()` before this count; it
cannot satisfy the guarantee. Routing exclusion alone also leaves an area's ground walkable.

The guarantee is that with any one street segment closed a park is still reachable — with one exemption. **The street outside the home is
a genuine single point of failure**: the home is a notch in a block with one exit, so
sealing that segment seals the player in, however well connected the rest of the city is.
That is a constraint on where Act IV may place a barricade, not a flaw in the layout.

## Shutting a spent park

A park that is always safe would collapse the game into one memorised loop, so a calm area she has
already settled in this act is **spoiled with events**, not by taking the ground away — the park is
still there, still calm ground, still walkable, and things are standing in it that she can see from
the street and decide about. *(PLAYTEST-140, statement 8: "a used park is shut by the events placed
in it, as before".)* `spoilers.rs` in `game/crates/dawn-phases` is the mechanism; its measurements
are in `docs/EVENTS.md`, "The city remembers where she went".

**And the day's route tree plans around every one of them.** `calm_to_shut()`, called
from `Today::repaint()` (`game/crates/facts/src/map/today.rs`) before the day's route tree is grown, decides which used areas the tree
neither grows a branch to nor routes through — `Today::shut_calm()` names which, `Today::is_shut()`
which tiles — so the tree, the region plan and the street closures all plan around them. *(PLAYTEST-
140, statement 8: "no route of the day goes through it".)* **A day's path ends in an available calm
area**, which is why the tree refuses a branch that ends at a used area as well as one that passes
through it. *(2026-09-26, brisk-heron statement 2: "a path should end in an available calm zone".)* This costs the area nothing physical: it
stays exactly as open as any other calm ground, in `Today::calm_blocks_now()`, reachable by anyone who
walks there without a route pointing the way.

- **It is the ones she used, not a roll over the map.** A calm area she has never settled in is
  left alone by a rule of its own: nothing is *placed* near unvisited calm in the first place, and
  nothing takes it off the tree either.
- **A spoiler is a crowd of ordinary events covering the ground**, not one event standing in it.
  Calm ground is denied by out-emitting the decay on it, which a single source does over a fraction
  of a lot. Outside what the spoilers deny, the lot keeps its calm multipliers.
- **Checked one area at a time before it is accepted, the way a street closure is** — never exclude
  everything and then reinclude until the day is legal. An area stays fully on the tree's table when
  excluding it would leave fewer than `MIN_CALM_AREAS_REACHABLE` calm areas on it, or would cut any
  tile off from the doorstep — so the park that is the only way between two parts of the city is
  never taken off. **A fence carried in from an earlier day is known first**: its area is already
  off the tree and not counted as open, and its ground is already closed, in the field every
  candidate is judged against, so the day keeps two calm areas the tree can still reach with the
  fence standing.
- **The day 12 swing is never taken off the tree or fenced on its day**, whatever she has settled in:
  the day's own task is in it, and `CityState::is_forced_open()` is what `Today::repaint()` reads to
  protect it.
- **One used area, at most once a run, is fenced instead of spoiled** — `Today::fenced_park_block()`, the
  first used area `calm_to_shut()` accepts on a day in act III or later, closed the way a street is
  for the rest of that act and never chosen again. *(PLAYTEST-140, statement 9: "doing it for one
  park, sure, more towards the later stages of the game once but not for regular".)* The closures' pictures
  (`game/crates/street-things/src/closures.rs`) stand amber-and-white barrier rails and a mounted `park_sign.svg` at every entrance to
  the fenced area's own ground; nothing is spoiled inside it, since its fence is the whole of what it
  shows. Both rails are drawn above one ground line: side runs show their narrow top
  surfaces mounted inward of visible upright poles, and corners share one pole with rail collars.
  Each run's `park_sign.svg` is mounted on a support at its exact midpoint. **The night escape
  needs no fence in a park**: its repaint comes with no handover and shuts nothing, so a fence
  chosen on day 13 or 14 is dropped there. *(2026-09-26, brisk-heron statement 3: "night escape
  doesn't need a fence in a park".)*
  The run retains the first fenced block and its act for the whole run, including saves;
  the day's map (`Today`) has a physical fence only during that act. An expired fence spends the run's
  allowance even when no barrier stands today.
- **At least one calm area is always usable.** On the day she has settled in every calm area there
  is, the one the spoilers pass over joins the ground nothing may reach
  (`keep_one_calm_area_clean()`). The player has to find out which.

**Day 2 walks its own tutorial route, to the second park** (`DaySpec::tutorial_walk()`, the second walk;
the day's route is handed on as `DayStreets`, to the tree, the seals, the dawn and
the director). The route is the remembered streets, day 1's four lesson streets, and the leg, one
street more to a junction at the second park's near corner, the tree's branch to that park and the
line she walks. **Where she settled in the first park on day 1** it is spoiled and off day 2's tree like
any used area, and where she settled anywhere but the second park the same route is handed and the first
park is clean, off nothing. The first walk's park street, the spur, is left open with the second park's own
street: the seals skip both, the closures refuse both and the dawn records their units empty, no row
standing on either (`TutorialRoute::leaves_open()`), so the same walk still shows the first park, spoiled
where she settled there, to a player who goes on past it. A path, not a route: the spur carries no kerb tint.
**Only a route whose park she has not settled in is handed**: where she settled in the second park on
day 1, day 2's route would end at a spoiled park, no branch could be grown along it, and the day is an
ordinary one, facing south, with the park she remembers shown spoiled as any is. Leaving a street
unsealed and unclosed only adds ground she can reach, so no guarantee rests on it.
*(minty-dolphin #834: "spoiled actually teaches the lesson. there should be a path that touches the
first day's park so the player learns this lesson (since they are free to go to it again)".)*

**The dead end she meets early on day 2 is a side street at her doorstep's junctions with both
sidewalks shut**, the player's own words for the entry grassy-beaver's lesson (c), turning around at
a dead end: "a deadend / both sidewalks are blocked" (curly-moose #819). Every street off the tree
is sealed, so such a side street that day 2's tree leaves off it is usually one. A thinned soft pair
leaves one sidewalk open and a car accident's gaps can be walked, so neither is a dead end by those
words. Her thoughts call the accident's street shut all the same, by its noise ("And it shuts its street to
her by that noise", below). Nothing builds one on purpose, so a city can have none; the record
grassy-beaver-rosy-trout holds how many a city has, counted when day 2 had no route of its own, and
the record merry-lark-gray-owl holds what day 2 leaves on its route instead.

## Road closures

Every morning a few streets are shut. This is the one thing in the game that changes **where the
player may walk** from one day to the next — block purposes change what a place is *worth* walking to and never move a walkable
tile, and that difference is the whole design.

### The unit is a street, not a tile

The lattice is a graph: a **junction** at each end of every block — one more per axis than there are
blocks — and the **streets** between them, each one block long and one corridor wide.
`StreetNetwork` owns that view of the city, and a closure takes out one whole street. A few hundred
segments is cheap enough that validating a whole day's closures costs less than one tile-level flood
fill. Each `CityMap` holds its own (`map.street_network()`), built with the map, and everything
that asks about streets is handed it with the map rather than reading a lattice kept for the
process; the lattice is a function of the block count alone, so every city's network has the
same streets in the same order and a segment key names the same street on all of them.

Half a street would be a closure the player cannot see the shape of, and a whole corridor
would delete a route rather than narrow the choice. A street is the unit the player already
thinks in, because it is the thing between two decisions.

### Legible before it costs anything

The barriers stand at the **two mouths** of the closed street, where it meets the junctions
at either end — never half way down. That is the legibility promise, and it is precise:

> You never commit to a street without having already seen that it is shut.

Standing at a junction, the row of barriers across the mouth is right there from wall to wall, and the sign behind
it says that the road is closed. It cannot be discovered half way down, because there is nothing to
discover half way down — you were stopped at the entrance.

Traffic is the second channel and it carries further: crowd agents divert at the junction
rather than driving into a barrier, so **the street with nobody on it is the street that is
shut**, readable from a block away. That was not designed, it fell out of making the crowd
respect closures, and it is better than the thing it fell out of.

**A hard seal, a region wall and a soft seal carry the same tell**, on the same predicate a
closure does (each kind's `cannot_go_on()`, in `game/crates/crowd`'s `cars/car.rs` and `walkers/walker.rs`): a hard seal or a wall stands bodies kerb to kerb, so
both walkers and cars turn off at the last junction the same way they do for a closure; a soft
seal takes both pavements and leaves the carriageway, so a walker turns away while a car drives
straight through, reading as a street quiet on foot and ordinary on the road. A region **door** is
the one crossing this mostly does not apply to — a car brakes and queues for the gate instead of
diverting, because a door is a crossing the day's own structure means to keep open.

**A walker's answer at a door is its own**, drawn once when it is placed so that it cannot change
halfway down a street. One in four (`DOOR_TURN_BACK_FRACTION` in `game/crates/crowd/src/walkers/walker.rs`) turns back at the last
junction exactly the way it would at a wall — it gets no carve-out, so the door reads to it as the
wall either side of it does. One in eight (`DOOR_PASS_FRACTION`) walks straight
through. Everybody else is **held at the gatehouse on their own sidewalk**, the way she is held at it,
in four states: *walking* up to it, *waiting* stopped beside it in their last facing while whoever
is inside is seen to, *inspection* inside the gatehouse and not drawn for
`crowd_numbers::WALKER_DOOR_HOLD_SECONDS` (1s, under her own two), and *emerging* on the far side on the
same lane, carrying a cooldown that keeps that gatehouse from taking them again until they have left its
area. One walker inside a gatehouse at a time, and the line behind it never grows past
`DOOR_QUEUE_MAX`: a walker whose lookahead first sees a door that is already that
busy turns back at the last junction instead of joining it, so a busy door never grows a queue down
the sidewalk.

What closures do *not* give is planning-time legibility — knowing a street is shut before you
are standing next to it. That would be a route map, which is backlogged; see `docs/TODO.md`.

### Guiding her to the calm — what the game actually does

**Everything the city does about calm areas is a floor under winnability. None of it is
guidance.** Set out in full, because the difference between the two is the whole of the open
question below:

**At generation, once per run — where they are:**

| | |
|---|---|
| how many | 5–7 areas, derived as an act's worth of days **plus one** |
| how far | at least `least_walk_to_calm()` (30 on the game's lattice) of **walking** distance from home — the calm is earned |
| how spread | no two calm areas anywhere in each other's eight-block ring, corners included |
| where not | never at the map edge, never beside the spine — see "Where calm ground may go" |
| what shape | mostly single-block, with one or two zones of 2×2, 2×1 or 1×2 — the first zone is always the square |

**Each day — what is protected:**

- `calm_to_shut()` takes the calm areas she has already settled in this act off the
  day's route tree, at the repaint and before anything grows it, wherever that leaves at least
  `MIN_CALM_AREAS_REACHABLE` calm areas fully on it and cuts nothing off the doorstep — see "Shutting
  a spent park" above.
- The closure planner shuts 1 street a day in act I, rising to 4, and accepts a candidate **only if
  at least two distinct calm areas are still reachable after it**.
- `CalmAreas::unused_ground()` is the ground the day's draw (`game/crates/dawn-phases`) refuses: **nothing is placed near a
  calm area she has not used this act**, so those stay clean rather than being cleaned up
  afterwards.
- `keep_one_calm_area_clean()` covers the day she has used every calm area there is: the one
  area the spoilers pass over joins the ground nothing may reach.
- The spoilers (`game/crates/dawn-phases/src/spoilers.rs`) spoil every area she has already settled in **this act** — what stops
  her going back to the same bench every day — except the currently active `Today::fenced_park_block()`,
  the run's single physical fence, which stands for the remainder of its chosen act.
- Every body the day places, the scars and the spoilers included, is judged by the rules that keep
  the routes open, so nothing seals the city or the one place the resistance sends her to that day
  (see "Guarantees").

**One thing that reads as guidance and was not designed as any:** the crowd respects closures, so
a shut street is the street with nobody on it, and that is legible from a block away.

**And here is the gap: the game does not guide her to calm ground.**

- **A closure points, and nobody has walked past one.** It is a **wall**: never on the day's
  corridor, preferentially on a turning off it — see "Where a closure goes" below. Whether that
  **reads** as guidance to a person is unanswered; the picture says the walls are where they should
  be, and that is all anybody knows.
- **There is no cue of any kind toward calm, except one faint trial.** No marker, no map, no HUD
  line, nothing on the ground — bar M145, which tints the route's own curbstones, the stone strip
  along the pavement's edge, a faint yellow (`palette::ROUTE_KERB_TINT`, blended in by
  0.45 where the ground's tinted pictures are baked, `game/crates/atlas-and-ground`). The tint marks the whole street the day's route tree runs
  along, both kerb lines, from intersection to intersection (`Corridor::depth() == 0`) — never a
  street the tree only crosses at a junction, since a junction cell belongs to no street segment
  (`StreetNetwork::segment_containing()`). **One case ends short of the street's end, on trial**
  (inbox #2690 in azure-sparrow, `ArchwayTintEnd`): a route to a courtyard turns off its street at
  the court's archway, and where no route walks on past it, the yellow runs from the end the route leaves
  toward home to the archway's far jamb, so the opening itself has yellow before it, on both curb
  lines, and the rest of the street is plain. A route that walks past the archway keeps the street
  whole, and so does a second one that turns in from the other end. A way to a park never ends
  partway along a street (below), so nothing else is cut. In the escape the tint marks the streets
  the two chains run through, whole. Both are one tint, laid by the ground
  (`game/crates/atlas-and-ground/src/source.rs`), asking the walk it is handed which curbs it
  marks (`marks_the_curb_at()`). **It is drawn on every day, day 1's included**
  ("The streets point the way on days 1 and 2"). The trial's question is whether a hint this quiet can stay
  below being noticed as one; alpha zero is the off switch the moment it cannot. "Planning-time
  legibility" is named a paragraph above as not existing.
- **The main road as a soft block** — the one thing in the design that would divide the city into
  a near half and a far half — is designed and not built; see `docs/TODO.md`.
- **Blockers are not placed to guide anybody**, which is the whole of it. The design is below.

### Diversions — the design

**Everything about how a blocker is presented is already solved.** The silhouettes, the caret, the
badge, the meters — none of that is the problem. **The problem is placement, and only placement.**

**Two axes, and they are independent.** The first is *permanence*, and it is what hard and soft
mean here — not severity, and not how a thing looks:

| | what it means | what it is made of |
|---|---|---|
| **Hard blocker** | the **layout** has pruned edges that cannot be traversed — permanent for the run | cul-de-sacs, big buildings |
| **Soft blocker** | placed **for a given day**, and changes from day to day | road closures, fallen tree, restaurants, dog walker, homeless yeller |

The second axis splits the soft ones by what they cost:

- **Lethal** — ends the day.
- **Mild / benign** — a price, not a stop.
- **Road closures are their own case**: *not lethal, but they prevent full access.* An absolute
  stop that does not kill.

**The purpose of a blocker is to guide the player to a calm zone.** That is the sentence every
placement rule has to serve, and it gives each kind a different job:

- **Hard and lethal blockers form the paths.** They are the walls. They are placed *"in a way to
  form paths through the map towards the calm zone"* — the route is what is left between them.
- **Benign blockers go on the route.** Not walls: texture. They are placed on the path she is meant
  to take, *"to make it more challenging / force the player to think their route through better"*.
- **A benign blocker suggests a scenario.** The specific one: *"turning around on the curb to cross
  the street and continue"* — a restaurant, a dog walker, a yeller. It is a **local** answer, a
  street to cross rather than a route to rethink, and that is what separates it from a wall.
- **Road closures shape the day without ending it, and they are guidance rather than hindrance.**
  *"A road block becomes guidance and is not a hindrance. It flips its role."* A closure is a
  **wall**: it is placed off the day's tree, to prune the ways that lead nowhere she should go, and
  it is how the set of available routes changes between days. It is **not** placed where it will be
  met — a closure exists to make a route obvious, not to make one harder.

**The main road is the challenge to overcome, and it is what makes a run have an arc — emergent by
construction, and nothing enforces it.** As calm areas on her side are used up they are spoiled,
which makes them worth leaving behind even though the ground is still hers to walk on, and
eventually the only calm still worth having is across the spine. She is never *held* on one side and
never steered at the road — she may cross whenever she wants, and crossing on day 1 is playing
correctly rather than early.

**That is a constraint on what may be built.** The arc falls out of exhaustion plus spoiling a used
park, both of which already exist. Nothing may be added that withholds the far side, gates it behind
a day number, or nudges her toward a crossing — a player who crosses on day 1 is playing correctly.

**Sealing off a section of the map is allowed, and it is the point.** A combination of hard and
soft blockers may make an entire section inaccessible. That is fine — *"the purpose is to guide the
player away from that section anyway, since there are no calm zones in that area."*

**A route to a calm area is not stable across days, and that is the mechanism rather than a side
effect.** The hard blockers hold still for the whole run — they are what the player *learns* — and
the soft ones re-cut the map every morning, so the same destination is reached a different way on
two consecutive days. A city worth knowing plus a day worth reading.

### Hard blockers

There are two. A **dead end** is one street with one end built over; a **big building** is two
neighbouring blocks joined into one mass with the street between them built over. They share a
placement pass, a reference tree and a gate, and each takes exactly one street out of the lattice —
what differs is the size of the thing left standing there.

A dead end is **one street, gone from the lattice, with one end built over**. Four to eight of
them per city, rolled from the city RNG, so they hold still for the whole run and are what the
player learns while the closures re-cut the map every morning.

**The ground stops, and that is the whole difference from a zone's absorbed street.** An absorbed
corridor is *calm ground rather than a closure* — the tiles are park and she walks over them, which
is exactly right for a shortcut and exactly wrong for a hard blocker.
`CityMap::streets_built_over()` (the dead ends' and the landmarks' streets, each with the rect
built over) is kept separate from the absent streets for that reason: the two are absent for
opposite reasons, and anything reasoning about **why** a street is missing has to tell them
apart. Anything asking *can a route go this way* wants `blocked_segments()`, which is both and
does not care.

**They are placed against a tree rather than before one**, so that no combination of them can seal
a region off. The run's reference tree (`CityChecks::runs_routes()`, `game/crates/ports/src/checks.rs`) is that tree, and it is a **witness**: it reaches every calm area the
run will ever use, so a blocker that takes no street off it cannot have made any of them
unreachable. Candidates therefore exclude the tree rather than the reachability gate merely
rejecting them afterwards — and day 1's calm is all the calm there will ever be, because an arc
only ever takes calm ground away. The witness's routes to a park may run along the park's streets, which a day's tree
does not ("A route to a park ends where it touches the park"), so the dead ends, and with them every city
of a seed, do not depend on where a day's route ends.

Five kinds of street may not be a dead end, and the last two are the ones that only show on the ground:

- **The street outside the front door.** The oldest exemption in the project.
- **The main road.** There is one of it and a spine with a hole in it is not a spine.
- **A precinct**, which is a place rather than a road.
- **Anything running alongside calm ground.** A dead end is a claim about where you can get to,
  and the claim is made on the *lattice* while the player walks on *tiles* — so a street with a
  park down one side is a street you walk into and step sideways out of, whatever the graph says.
  It is the absorbed-corridor rule read backwards: calm ground beside a dead end makes the dead end
  a doorway.
- **A marked street of the tutorial's ground** (`TutorialGround::marks()`): the walks' lesson streets,
  the park streets and the side streets meeting the walks, on which no lasting hard barrier stands.

**A big building joins two blocks, and it is a landmark.** One or two per city, one of them the
power station (see "The power station" below): two neighbouring
blocks and the street between them, built as a single mass twenty-seven tiles long, or thirty where one stands above the other, and tall enough to
be the tallest thing in the district. **Every other street around the pair stays**, and so does
every junction — a car still turns at all of them — so what is gone is one road and not the grid
around it. It is a `BlockPurpose` with an empty `BlockLayout` on each block, which is what keeps it
solid for the whole run: a repaint finds nothing to paint back. It obeys the same exclusions,
and refuses every block the tutorial's ground claims, which keeps every marked street clear since
each has a claimed block beside it, plus three of its own — interior blocks only, since the edge of
the world is a ring of frontages rather than somewhere to put a wall; single-block lots only, since a four-block zone is already
a lot; and never on a precinct's own paving, checked over the whole mass — both block interiors and
the street between them — rather than only the street being removed.

**A precinct is paved frontage to frontage, so nothing that takes ground for itself may cover any
of it, and that is a constraint on where a footprint may land rather than a repair once it has.** A
calm zone obeys the identical rule for the identical reason: an open zone would only ever repaint a
precinct's corridor as park, but an apartment complex absorbs its streets *solid*, the same as a big
building's mass, so both are checked before their footprint is accepted.
`touches_a_precinct()` (`game/crates/city-making/src/street_kinds.rs`) is the one place either question is asked.

**A landmark that took the whole ring around its two blocks would be an island in the lattice** —
four streets removed by one roll of the dice, where this removes one. The four-sided kind is a
separate type, recorded in `docs/TODO.md` and not built; what makes it separate is not its size but
what it does to the graph, and that is the question it would have to answer for itself.

A developer's page puts the player on the pavement off the long side of one with `?at=x,y` (it does not
act on the flag `--spawn landmark` yet), which is where the
seam would show if the two blocks read as two buildings. A picture of the *grid* does not answer
that: the whole claim of a landmark is about how it reads from the street.

**The gate is reachability: every calm area the run will ever use can still be walked to.**

It is not the stronger two-routes gate, and the difference costs almost nothing either way: with
candidates already off the reference tree, **99% of them pass either gate**, and a city gets about as many
dead ends as the roll's 4–8 (the figures are in
`docs/evidence/gentle-otter-city-measurements-2026-12-13/`).

What makes reachability the *right* gate here rather than merely an allowed one is that
cul-de-sacs are the point. Every dead end takes one of some area's ways in, so a two-routes rule
refuses exactly the interesting candidates — and *"sealing off a section of the map is allowed,
and it is the point."* What a hard blocker may never do is make calm unreachable, because it
holds for the whole run: a day can be bad, a run cannot be dead.

### The power station

**One big building on every city is the power station**, and any other is an ordinary landmark.
`MIN_BIG_BUILDINGS` to `MAX_BIG_BUILDINGS` (`game/crates/city-making/src/hard_blockers.rs`) counts it, so the ordinary ones are one fewer
than the roll. The last day's task is its front door, so what is guaranteed is where it stands as
well as that it does, and every clause is **checked when the footprint is accepted, never repaired
afterwards** (`place()`, `game/crates/city-making/src/power_station.rs`):

- **Two blocks wide, never two deep.** The front door is on its long south side, the one face the
  2.5D view draws — a house draws no east or west face at all, so a door on the long side of a
  mass two blocks deep could not be seen.
- **Every rule an ordinary landmark obeys**: the exclusions above and the calm-reachability gate.
- **A front door on a real street**: the south street of one of its two blocks, still in the
  lattice, with that block at least `POWER_STATION_MIN_BLOCKS_FROM_HOME` blocks from the
  home block in lattice (Manhattan) distance. A reasonable walk rather than the edge of the map:
  her routes need not pass it before the day she is sent there.
- **Not in the home's region.** The door's street ground (`CityMap::ground_region_of()`)
  belongs to another region than the home street's, so once the wall stands, reaching the door
  takes a door crossing — which the story needs.

**The region clause has an ordering problem, and building first is how it is answered.** Regions are
grown over the streets the hard blockers leave and never across one a big building took, so the
station's own street changes the partition it is asked about. So the station is the last hard
blocker placed: each candidate is built, the regions are grown on the city it makes, and it is kept
only if its door comes out in another region than the home's — otherwise the city is put back
exactly as it was and the next candidate is tried. That is the tentative-then-check shape every
hard blocker's street already has, widened to the tiles because region growth reads tiles as well as
streets. Generation grows the regions once more afterwards, as it always does, and gets the same
answer.

**Industrial where it can be.** Candidates are tried with both blocks `Industrial` first, then one,
then the pair nearest industrial ground (`rank()` in `power_station.rs`), the seed's own shuffle
breaking ties. The industrial district is six blocks placed one at a time, so a free two-wide
industrial pair that is also far enough out and outside the home's region is rare, and the station
usually stands on one industrial block or beside the district.

**On the day she is sent there, the corridor reaches the door, and on no other day.** On
`tuning::POWER_STATION_DAY` — the last day — `grow_a_spur_to()` (`game/crates/routes/src/growing.rs`) joins the door's
pavement to the day's tree with a spur: the shortest way from the door to the nearest cell already on the tree,
grown after the branches and the trunk and rolling nothing, so the rest of the day's corridor is
exactly what it would have been without the station. The spur keeps off the main road and off every open park's ground
and streets like any other route, bar the street the door stands on, which may be a park's (the door
is on the station's south side, so it is where the park lies south of it). Where that leaves it no way, it falls back on
the streets beside parks, and only then on the main road ("How the corridor is built").
That one addition is what keeps the door
reachable, through rules the day already follows for the rest of the tree: a boundary crossing
the spur takes is a door rather than wall, no seal stands on it, and no closure lands on it. And the closure planner
asks for the door beside the calm before accepting each closure that day, so a closure that would cut it off is
refused, not repaired — the second opinion, as it is for the calm — and no body the day places closes a route to it
(the route rules, `RouteGround` among them), since it is the last night's narrow resistance target and the day's
routes run to it (see "Guarantees"). Because the door is outside the home's region, every way there crosses a region
door; with the day's walls, seals and closures standing the door is reachable, and it is out of reach again with the
region doors shut. On every other day the tree ignores the station, so nothing leads her there before she is sent.

A city where no candidate passes has no station, and `validation_problems()` refuses
it like any other broken guarantee, so `generate()` rolls the next seed. `CityMap::power_station_blocks()` is
the pair, `power_station_door_tiles()` the pavement in front of the door,
`power_station_door_street()` the street it faces and `power_station_door_position()` the point she
stands on to reach it.

**The station is where the city's power comes from, and the last night takes it away.** Once the
sabotage is done (`sabotage_went_through()`, asked of the run) and she is `BLACKOUT_DISTANCE` (512px) from the
station's lot — far enough that no part of it, stacks included, is on screen whichever way she
leaves — `Blackout` (`game/crates/the-event-manager/src/manager/blackout.rs`) puts out everything that runs on it in
one step: every traffic light on the spine (`TrafficSignals::use_power()`, see "Traffic
signals"), every loudspeaker mast (`silence_every_mast()`), and, through its `has_power()`, which the day's picture and the
events read, every lit window, every street lamp and the lamps of every checkpoint. *(The player,
2026-09-20: "just wait until a certain distance away -- then everything is off at once".)* The
station's own hall goes with them: on the last night its clerestory is dimly lit while the power
is on and dark after, so the hall is seen to go out; on every other day it is unlit. The city stays
dark while the flag stands, however she walks, and a retry of the day gives the flag back and the
power with it. The city built for the escape is dark from its first frame, because it is the same
night.

### The words for it

These are the words the rest of the project uses — in docs, in identifiers and in the telemetry
map's legend. **Three independent questions get asked about every blocker**, and one word for all
three answers none of them.

**Permanence — hard or soft.** Settled above: in the layout for the whole run, or placed for a day.

**Effect — what it does to a route that meets it.** Three values, and *lethal* is not the top of a
scale, it is a different thing:

| | | |
|---|---|---|
| **lethal** | ends the day | charging dog, robber, the carriageway |
| **impassable** | stops passage, does not kill | road closures |
| **costly** | passable at a price she can read before committing | restaurant, dog walker, yeller |

**Role — what the scheduler is placing it *for*.** `BlockerRole`, recorded on the thing
that was placed rather than derived from it: the same `cyclist` row is
a wall on a day it is rolled onto a street and nothing at all when the director sites one in front
of her.

- **wall** — placed to *bound* the corridor. Hard blockers are always walls; lethal soft ones are
  walls for a day; so is anything very costly, **and so is anything that cannot be walked past
  where it stands** — a row whose body and charging disc leave no lane of a sidewalk free is a wall
  at any price, because *"a wall is also when you physically cannot walk through"*. That last
  reading splits into two: a row wide or loud enough to also cost her something (`EventDef::line_reach()`
  crossing the sidewalk's own far lane) is a wall **by cost**; a silent, narrow body that leaves no
  lane purely by where it stands (`delivery_van`, parked across its sidewalk) is a wall **by fit**, and
  the two are weighted differently below. For a row that **paces**, "where it stands" is its beat,
  so that last question is asked of the placement rather than of the row: a beat she can leave, at
  a crossing or by a side route, is friction and a beat she cannot is a wall — and a beat wide
  enough to wall a sidewalk is wide enough to be a wall by cost too, so a pacing wall keeps the
  rim's own pull. **Never on ground a route runs along**, which is asked per sidewalk rather than
  per street, so the far side of a route's own street is legal for one and the side the tree walks
  never is. A wall by cost is preferentially on the **rim**, which is where a wall can be seen from
  and therefore where it bounds anything (`RIM_WEIGHT` in `game/crates/street-judge/src/row_ground.rs`), and which is two kinds of
  ground: a turning off the corridor, and the far side of the street the route is already on. A
  lethal wall is pulled past both (`DEEP_WEIGHT` there). **A wall by fit alone gets none of that
  pull** *(2026-09-19, the player, asked whether `delivery_van` should also be weighted toward
  junction rims: "A. No (my recommendation). -- do that")* — nothing about it is the big, noisy,
  seen-from-a-distance thing the rim exists for, so beyond the one rule above it is weighted
  exactly as friction is, landing on the far side of a route street through
  `ON_THE_ROUTES_WEIGHT` rather than through the rim.
- **friction** — placed *inside* the corridor, on the route she is meant to take, to make the route
  worth thinking about. Costly blockers. A weight (`ON_THE_ROUTES_WEIGHT`) rather than a rule,
  because a city whose off-route streets are empty reads as a set.
- **set piece** — an authored one-shot placed so that she actually **meets** it, rather than so it
  exists somewhere. See the fire engine below.
- **none** — not placed against the corridor at all, which is the honest answer for an ambient
  playground, a scar the run left, the spoilers of a park she used, and anything the director sites
  in front of her. It is not a leftover bin: calling the charging dog a wall would claim a
  placement nothing made.

The three are stated relative to the corridor and none of them means anything without one.
`Corridor` (`game/crates/facts/src/ways/corridor.rs`) is the one translation from the tree's cells to the tile a placement actually happens
on — *inside*, *rim* or *away* — so an event, a closure and the telemetry picture all mean the
same thing by the words.

And the thing the roles are stated relative to needs a name too: **the corridor** — the ground
today's routes run through, from the doorstep to the calm areas that are still worth reaching.
"Wall" and "friction" mean nothing until there is a corridor to be outside or inside of.

### How the corridor is built

**The target is every calm area still available that day, not one of them.** Each gets a corridor
and **the player chooses which to take** — the guidance is the set of offers, not a single
instruction. So the day's plan is a small **tree**: the doorstep at the root, one path per
available calm area. On the power station's day it also carries one spur to the station's front
door, the last night's task — see "The power station" and "Guarantees".

**One corridor per calm area, and overlaps are a resource rather than a problem.** Paths may share
ground on the way out and separate later, since they end in distinct places. Where several
corridors run together, that shared stretch is a **chokepoint**.

**A chokepoint is a bundle, not a guarantee.** Even in the ideal case — a day with exactly two
distinct paths — she can take either, so nothing placed at dawn on one of them is met whichever way
she goes. **Anything written as "the tile she must cross" is wrong**, and it is the easiest sentence
in this section to write by accident. What she has to meet is sited from the walk she is taking
(day 3's fire; "A set piece has to be met" below).

**A calm area is reached two distinct ways where the map allows it**, and one will often be longer
than the other. That asymmetry is **incidental**: nothing should be tuned to produce it and no rule
should depend on it. Calling it *what makes the pair a choice rather than a mirror* reads a design
goal into an artefact of how the two routes are found.

**And it is a niceness, not a promise.** An area with one way in is a legitimate area; the second
route is an offer the day makes when the ground allows one. What must still hold absolutely is only
that **some** calm is reachable.

**On a tutorial day the tutorial park's branch is the tutorial route.** `routes_for_day()`
(`game/crates/routes/src/growing.rs`) takes the
day's tutorial route as a required argument, `None` on every day but the two whose spec walks one
(`DaySpec::walks_the_tutorial()`, days 1 and 2). It adopts the route as the tutorial park's branch before any other
grows, the shortest way from the park to the doorstep's street along the route's line
(`TutorialRoute::line_ground()`: the sidewalk she is meant to walk along each lesson street, the
junction boxes and the end cell), so the sidewalk the tree walks is the line's and the far one is where a lesson's
row stands (`docs/EVENTS.md`, "The lessons on the tutorial route"), and grows every other branch on a graph without the route's kept ground (`TutorialRoute::kept_ground()`:
the lesson streets, their junction boxes past the first, the park street and its far box, the half
of each side street nearest the route, on day 1 the straight way to the park, and the park). The doorstep's street, the route's first block, stays open to every branch, so
the day's other routes start there (gentle-owl #1253). **On day 1 they may also leave by the road of the street away from the
park at the first junction** (`TutorialRoute::roads_out()`), the one road between two junctions a branch may walk: things stand on
both its sidewalks ("Sealing the tree"), and the branch comes back onto a sidewalk past them. The route is worked out once from the city
by the root (`game/crates/the-game/src/city.rs`), and the tree is grown with it at dawn and both are handed on in
`DayStreets`; nothing grows a second tree.

**A route to a park ends where it touches the park** *(inbox #1950 in lilac-koala, the player: route calculations
stop when they touch a park, and a street adjacent to a park is not on a route)*. The park's edge is
the cells outside it that touch it (`CalmEdge`); the park's streets are the streets holding a cell
of the edge, and its junctions their ends. **One object a calm area says where it can be entered**, made once when
the map is finished and handed to whoever asks (`CityMap::calm_edge()`): the edge, its ways in and where a route
that comes to a junction ends. A way in is a stretch of the area's sides she can step in along, read off the
walkable ground, so an open park has one, its whole edge, and a court one at each archway. The day's tree, the
tutorial route, the streets a calm area is entered from (`CalmArea::access`), the regions
(`game/crates/closures-and-regions/src/regions.rs`, which keeps the streets round a calm area in one) and the fence that
shuts a park (`ParkFence`, which day 12's cordon tapes along) all ask it. A route to the park starts on a cell of the edge beside
the box of one of its junctions, the **end cell**, steps into that box and leaves it, and from there
stands on no cell of the park's ground, none of its edge or streets (either sidewalk), and in no box
of another of its junctions (`Bars`, `game/crates/routes/src/growth_graph.rs`). So a branch holds exactly one cell touching
its own park, its last junction is one of the park's, and the street the end cell stands on is **not
on the walk**: the seal pass treats it as off the tree, the day's rules keep no walked sidewalk on it and
the kerb tint stops at the box, while the end cell itself is route ground at the cell grain
(`Corridor::carries_a_route()`). A route
to a courtyard ends on the first cell of one of its archways, which touches the court from inside the block.
**A route on its way to another park crosses no open park and runs along none** *(inbox #1950 in lilac-koala; R2)*:
the ground of every open park and both sidewalks of every one of its streets are out of every probe's
graph (`keep_off_a_park()`), so no street beside a park is on a route that is not on its
way to that park; a route still crosses a junction at a park's corner, since a box touches the park
only diagonally. A park she has used this act and that the day's routes are taken off (`calm_to_shut()`) is not open here: its
ground is out of the graph as before and its streets are ordinary. **No route the game plans goes
through a park** *(inbox #2390 in jolly-otter, the player: parks are not meant as cut through, a route
shouldn't go through one in the first place)*, one she has used included: a used park that
`calm_to_shut()` could not take off the routes (it would have left fewer than two calm areas, or cut
ground off from her) is an open park for the day and is kept off every route like any other. **A park's
ground is in no search at all**, and a branch has no search that lets a park's street in either: an
area with no way home that keeps off every other park is off the day's tree, as an area no street
reaches is. What leaves every park a way round the others is where the generator puts them: no two calm areas stand anywhere in each other's
eight-block ring, corners included (the table of calm ground above), so no street that leaves a park's corner runs beside
another park.

**Two ways may walk a street beside a park they are not going to: the trunk, which joins the doorstep to the
tree, and the last night's way to the power station's door (the spur).** The door's own street is in every search for that
way, since a door on a park's street has no way that does not start along it (`grow_a_spur_to()`).
Beyond that each looks in one order (`shortest_to_the_tree()`): keeping off the main road and
every park's streets; where that finds nothing, with the parks' streets let in; and only where that finds
nothing either, with the main road let in as well. *(PLAYTEST-22, the player: a path should never go alongside the
main road, paths can only cross it.)* That the parks' streets come before the main road is a pick between two of
the player's words, open to their overturn. The other, "a street adjacent to a park is not on a route" (inbox #1950 in lilac-koala), is said
of every route, with the first day's walk as its example; the orchestrating session's reading is that the main road
weighs more, since a street beside a park costs her nothing on the last night. The
tutorial route's own search has the parks' streets let in, since its ground is laid and runs along no other
park; the escape's two chains (`game/crates/escape-building/src/city_walk.rs`) are grown under the same rule, a leg between two
stops walking the ground of no calm area but the one it leaves and the one it goes to.
A cell a probe cannot get home from without breaking this (a dead-end street off a box it cannot
enter again) is neither a start nor a step. The lattice count (`StreetNetwork::route_count()`) ends a
route at either junction of a street the area opens onto already, which is the same sentence at the
level of junctions.

### A route's cell is one band of the lattice

**The day's route tree, the escape's two chains and the floods of `ReachabilityGrid` walk cells, and a cell is one band of
the street lattice each way** (`RouteCells`, which a map makes from its `StreetLattice` and hands out as
`CityMap::route_cells()`): a whole sidewalk, a whole road, or two tiles of a block. On the game's
streets every cell is two tiles square. A street with a road of three tiles has that road in one
cell, three wide between its sidewalks of two, and a block with an odd side has one cell of three at
its far end.

Two things the search rests on follow from it, whatever the widths of the two directions' streets:
**no cell straddles a sidewalk and a road, or a street and a block**, so a cell answers for every one
of its tiles which street it is on, though not whether each can be walked; and **a junction's box is three by three cells**. An alley is as
wide as a cell of a block and its offset is rolled in cells, so it is one cell wide too.

`ReachabilityGrid` is the tiles contracted into those cells: one node for each group of a cell's
walkable tiles that hang together side by side. Open tiles of one cell with a wall between them, or that
touch only at a corner, are two nodes, and a route never steps from one to the other inside the cell.

### The graph the corridor grows on is smaller than the city

**The corridor is grown on `ReachabilityGrid` cells, and a cell knows nothing about kerbs.** Left to
the bare grid it steps pavement → carriageway → far pavement in the middle of a street, which plans
a route around a crossing the city never promised — *"the routing should only cross the street at
intersections. in block crossings are possible in game but shouldn't be counted on by the routing
algorithm."*

So the growth walks a **smaller graph**, and the player named the shape of the fix: *"why not just
remove the street tiles and main street blocks from the graph entirely?"* Four kinds of cell are
out of it. All four are out for every branch; the trunk and the spur take the parks' streets and then the main
road back, only where they have no way without them:

- **a carriageway between two junctions**, so a route crosses a street only where crossing is legal;
- **the main road anywhere but at a junction** — its pavements as much as its carriageway, since the
  rule about the spine is that a route never goes *alongside* it. Crossing it at a junction is
  untouched. The trunk and the spur take it back as their last try;
- **the ground of every open park and the cells of its streets** (R2), the doorstep's own street
  excepted, so no route crosses a park she can still use or walks beside one on its way somewhere
  else, the street a destination's door stands on excepted. The trunk and the spur take the streets back, never
  the ground, before they take the main road;
- **every through-alley** (`CityMap::is_in_a_through_alley()`), which no search takes back, so a route runs
  along streets alone and goes on at every corner *(inbox #2668 in fluffy-panda, the player: "if you exit an
  alley there is no obvious next direction to go"; "let's take the alleys out of the route planning")*. An
  alley is a shortcut she takes by choice and the place of the chalk marks, and every check of what can be
  reached counts it. A courtyard's archway is no through-alley, so a route still ends in one. The escape's two
  chains keep out of them too (`grow()` in `city_walk.rs`), which is a reading and no word of the player's. The
  generator's sample tree (`routes_for_the_run()`) may take one: it is no route of hers, and the hard
  blockers are placed against it.

**A junction box is kept whole**, all nine cells of it, and is out of none of the four. No cell is
half in it, a box being three by three cells; keeping only the crosswalk cells would refuse the corner cells a
route turning at that junction has to pass through.

**A probe to a park has the park's own cells out of its graph too**: its ground, its edge and
streets, and every box of its junctions but the one it steps into from the end cell (the first
paragraph of "How the corridor is built" says why).

**It is a filter on the growth's own view and on nothing else.** `ReachabilityGrid` is untouched, so
every guarantee stated over walkable ground — the two-calm-areas invariant, the day's walkability
check, the corridor's own proximity field — still sees the city as the player can walk it. **It
gates the plan, not the player**: she may cross anywhere, stand in the road, and take the spine's
pavement if she wants to.

**Nothing can be cut off by it.** A street's two pavements are joined through the junction boxes
at both ends of it, so refusing the carriageway takes no ground out of reach, by the lattice rather
than by a repair. The other two kinds can cut ground off, so the trunk and the spur have a fallback on each, the
parks' streets and then the main road, because a doorstep or a power station's door that is not joined to the tree is
worse than a way along a bad street. A park's ground has none: no route is let through a park to keep another on the tree.

### What a row denies is what it charges for

**Every rule below is stated over one disc, and it is not the row's outer radius.** A row denies
the ground inside which it out-emits `tuning::EXCITEMENT_DECAY_WALKING` — the rate an ordinary street
gives back while she walks — plus its `obstructs_within()` wherever it has a body, whichever is
larger. Past that crossing a walk through the field nets the meter *down*, so the ground is taken
without being planned around, and a rule that refused a placement over it would be refusing ground
nobody has to route around.

**That is the player's own condition on any of this being checked at all**: *"option 2 is valid only
if the influence at a junction is low enough that it can be taken without having to worry or plan
around it."* A junction inside the quiet rim of a row's field is a junction the walk crosses for
free, and everything louder than the rim is checked like any other row's ground.

Two rows are outside the arithmetic. A **lethal** row keeps its whole radius: its price is not a
rate, and nothing about being quiet at the rim makes walking into it survivable. A row with no field
at all — a hoarding, a parked van — denies exactly its body. `EventDef::line_reach()` is
the one place the answer lives.

### Her line is followed through a route's junctions

**A junction is the only place a line along a route may change from one pavement to the other**, so
it is the one piece of a route that nothing on either side of it can answer. A street with a van on
one pavement still has the other; a crossing covered end to end has nowhere to turn, and the walk
has to go back the way it came.

So **her line is followed from a junction the day's routes cross onto the sidewalks she walks to it
and from it** — a box with a route cell in it, of the junctions at each end of every street the tree runs
along and any the tree cuts through from a square (`RouteTree::junctions()`), and the ends of the
home street; a route that leaves a street by a square's cut or a courtyard's archway before its far box, or ends beside it,
guards neither that box nor the stretch past where it left, and a sidewalk is ground of her line only as
far as a route runs on along it from the box — and the box and those sidewalks
are flooded as one piece of ground (`RouteLine`). A row is refused ground where its reach,
together with everything the morning has already put down, would leave no free walk from the far
end of one route street meeting the box, through the box, to the far end of every other, and to
every square's cut, archway or end cell of a route to a park a route runs into beside the box or a
walked sidewalk. A row that
leaves the box a free region and the sidewalk a free line is still refused if the two do not touch:
a free region and a free line that do not meet leave her no line, and no rule that checks one piece
sees it. A street whose two sidewalks are both in that ground (the home street, or a route street
while a man paces it and she passes him across) has a far end on each, and the walk may start from
either, but it has to join everything else inside the box and those sidewalks: the two meet only
across the carriageway at the next junction, which is no part of this crossing. **Checked
before the row is accepted, never repaired after**, the same shape the closure invariant has: the
day is asked, one row at a time, whether the city it is joining still has a line through every
crossing, so a closed one never exists even for a moment.

**The home street is part of her line.** The street the front door opens onto is the first stretch
of every route, and the tree does not carry it, since a door is not a route. So at each of its two
junction boxes the rule takes it as an arm like a route street, with both its sidewalks as the
sidewalks she walks, whether or not a route crosses that box: the free-line probe takes the home
street as ground from the doorstep the same way. A row on a street beside the home that cuts the
mouth of the square or courtyard her route leaves the home street by, or the home street's way to its
boxes, is refused. *Read as* (the player's "sure" to a rule that follows her line the way the probe
does, inbox #1461 in silky-lemur): the home street is part of her line. This widens the ground the line rule
floods and nothing else: the doorstep's exemption from the route-redundancy guarantee, which is about
counting distinct routes, is as it was.

**A man shouting is passed on the far side of his own street.** A pacing row denies only the
ground its beat never leaves free, and on the street it paces the far sidewalk is part of the
ground the flood may take, so his lens over the sidewalk she walks is answered by crossing; a body
on that far sidewalk then closes his opening, and whichever of the two comes second is refused. A
man on another street gets no such room: whoever could close the far sidewalk stands in a unit his
own draw may not see.

**Stating it over the pair rather than over the row is what makes it the rule the measurement asked
for.** The crossing that breaks most routes is covered by two ordinary rows between them — a café on
one corner and a yeller on the other — and a rule that only asked *does this one row take the whole
box* would accept both of them.

**One case is left open, on the player's condition that it is closed once a measurement shows free lines lost to
it** (inbox #1461 in silky-lemur): two rows in units at the two ends of one walked sidewalk, neither standing on
that street, each reaching far into it from opposite sides, are never judged together, since neither unit's draw
sees the other's. The old game's measurement showed none (the record
`docs/decisions/2026-11-11-polite-tapir-golden-egret.md`); nothing measures it in the new game yet.

Six kinds of row are outside it, and each for a reason it already had. **A mast**, the six fixed ones and the two day 11 adds, is a fixture of the street it stands on and its field reaches the junction box at the end of any street, so none of the line rules is asked of it. **Scenery** (a flock) is free already. **A pursuer, and anything
the director sites in front of her**, pay the telegraph contract instead and have no tile the day
chose. **A city-wide row** has no place, so there is no other side of the street to be on. **A
region door and a moving row that does not pace are not blocks at all** — a door costs by design,
and a row that travels is passed by crossing, waiting and crossing back.

**A wall is not outside it.** It bounds the corridor and never stands on a route, but its field
reaches in from one street out, and a corridor whose crossings are covered by the thing bounding it
is guidance the player is being charged for. So a wall is asked the same questions as
everything else — and what makes that fair rather than a second tax on the wall pool is the disc
the questions are asked over: what a wall may still put across a route junction is the part of its
field under the walking decay, which is a crossing the walk takes without planning around it. The
lethal-clearance rule's own wall exemption is a different rule about a different thing (keeping
other events out of a lethal field) and is untouched.

**What it costs is the wide rows' corridor ground**, and that is the intended trade rather than a
side effect. Every corridor street has a route junction at each of its ends, so a row whose reach
covers a whole crossing loses most of the corridor; a row narrower than a junction box's own half
width loses none of it. No test holds that those rows keep their whole share of the corridor.

**A way across the street stays at every junction her routes cross** (`WayAcross`; inbox #2139 in
curly-bison: a dog walker and a leaf blower cannot be placed so that no valid path is left while she
is on the path). The dog walker walks her own line, to the pixel, down a sidewalk she walks, slower than
she does, and she steps across at the box behind or ahead of her, waits out of his reach and comes back, so at every junction box a route crosses, or an end of the street her door opens onto,
**each sidewalk of each route street is a line, carried straight on through the box, and keeps a way
across**: a tile of the column against the buildings across the street (the far column: the box's two far
corners' two tiles and the first two tiles of the far sidewalk of each route street on the line), free of
everything placed that counts against a line and joined over free tiles to the free ground her own line
survives on (`LineGround`, which `RouteLine` and `WayAcross` ask, one flood a candidate; a dawn derives it once and hands it to the judge of its rows and the judge of its scars and spoilers alike).
A candidate is refused only where it takes the last way across of a line that had one among what
stands, so a line the city's own ground leaves none refuses nothing. The column against the buildings is
the one place out of his bark from every line of hers (a place on her own side round the corner is no way
across, since the player met the dog walker where one stood); a box a route does not cross is not asked.
Every row a unit draws, a dawn phase offers or her walk sites is asked, and so are the park spoilers and the
scars; the loudspeaker masts stay exempt (inbox #684 in coral-lark), the region doors deny nothing
(a door costs by design), and the seals and the region wall's bodies are stood before any row is judged, so they are
part of what a row is judged among. `EventDef::validate()`, which the tests of `game/crates/rows` ask of every row,
holds the catalogue to the far column's distance: a row that comes down a sidewalk toward her on foot, slower than
she walks, has a line reach under the distance from a sidewalk's curb edge to the far column
(`EventDef::is_heard_at_the_far_column()`).

### Nothing takes the sidewalk a route is walked along

**A street is walkable frontage to frontage, so the answer to a van is the other side of it** — and
a row whose reach spans the whole width has taken the answer away with the question. That is the
player's own framing: *"all obstacles should be routable around by eg crossing to the other side of
the street, which in turn means the other side of the street must be open enough so we can walk on
it unimpeded."*

**And the side that has to stay open is the one the route is drawn down**, which is the same
sentence one grain finer: *"on the side of the street where the path was chosen only obstacles that
can be bypassed should be possible."* A branch runs along one sidewalk of a street — the growth
graph has no mid-block carriageway in it — and that sidewalk is what a row closing it has taken
the line the day is pointing at, even where the street as a whole is still walkable and the kerb
tint (which marks both sidewalks, not the one) still reads as open. The far side
staying open is not an answer to that; it is the ground she would have to have been sent down
instead.

**The numbers make this shape rather than an unlucky roll.** A street is 240px or 288px from one
row of fronts to the other and a sidewalk 72px or 80px of it, and the loudest rows deny more than either from wherever they
stand. So a counted row is accepted only if a four-connected walk survives from one of the street's
junctions to the other **along each sidewalk the tree runs down**, over that band's own tiles, with
everything the morning has already put down standing too. A row that cannot is refused that ground
and rolls again, landing where it fits or off the corridor entirely.

**Cumulative, like the crossing rule and for the same reason**: the band that breaks most often is
closed by a pair rather than by one row, and a rule that only asked *does this row alone take it*
would accept both of them. Checked before the row is accepted, never repaired after.

**Only a street has sidewalks.** Where a route's cells stand on a square or a courtyard's archway
there is no band to walk along and no two ends to walk between, so the rule says nothing about that
ground rather than inventing an answer for it. A **precinct** needs no special case: it is paved
frontage to frontage with no carriageway in it, so a band of it is walked like any other.

**And a pacing row is not a width.** A beat takes its ground for part of a loop, so what a walk past
one needs is a phase rather than a lane, and its two rules are the next two sections. Counting a
man's field here as though he stood still would refuse him the route's own sidewalk for the one
reason a beat answers by itself.

**One row is exempt, and closing the route is exactly what it is for.** Day 3's fire is sited on the
branch she is walking and the engine parks across from it for the rest of the day: *"you're not
supposed to go past it"*, *"when you see the fire the reaction should be to take a different route"*
(PLAYTEST-119). Asking whether a line survives along that sidewalk would refuse every site the beat
of the day is made of, so `EventDef::has_a_line_to_avoid()` leaves an `OnHerWay` one-shot
out of the line rules altogether. (A poster crew is sited from her walk too, and is not exempt: it
closes nothing.) **What replaces the guarantee is stated over the day rather than over
the street**, and it is the stronger statement of the two: a site is accepted only where, from where
she is standing and with **both fields taken as closed ground**, the home and a calm area she has not
used are still reachable. So the street she is on can be shut, and the day always has another way
round it. Checked before accepting, never repaired — a refused siting is asked again a second later
from wherever she has walked to.

### A street of her routes keeps one sidewalk past its bodies

**Where a street has to keep a sidewalk she can walk, the draw makes sure of it.** The player, on
the board: "what I said was *if* a street needs to have one sidewalk walkable *then* the placement
of the drawn events needs to make sure of that" (inbox #1465 in spry-plover). *Read as:* no street is newly
required to keep one; the streets that already are, her routes' own streets, keep it by
construction. On a day's walk a body (a row she cannot pass, or one that ends the day, at the disc
it blocks with) is refused where, for a street of her routes it reaches, neither sidewalk could then
be walked from one junction to the other past the bodies standing round it, and one could without
it (`OneSidewalkOpen`, `game/crates/street-judge/src/rules/sidewalks.rs`). A street draws all its locations at once and its touching units draw
before or after it with what it drew in view, so the rule holds both ways round: a street's own
second wall is refused, and so is a body in the box at its end reaching its last open sidewalk. It
asks a body, never a cost: a row whose field alone covers the street is the line rules' question. A
street a closure, a seal or the region wall already closes keeps no sidewalk to refuse anything for.
The streets beside the routes and off them keep their blocking events all over (PLAYTEST-17), and
the escape keeps its own, stricter rule (`DaySpec::keeps_her_walk_open()`).

**The streets a tutorial route leaves open are asked by the corridor's own view**: the route's lesson
streets are on the day's tree on both tutorial days, so the rule asks them as it asks any route's
streets; the streets the route leaves open ("Shutting a spent park") are streets off the tree, drawn
empty at dawn (the dawn's tutorial phase, `game/crates/dawn-phases/src/tutorial.rs`, records their units empty: on day 1 the park street, on day 2 the park
street and the spur), so the rule has nothing to ask there.

**The line rules do not already hold it on a route's street.** They ask only a row that counts
against her line, and a pursuer (the alley robbery, the charging dog) does not, since it follows her
rather than holding a tile, yet it stands as a body. A pursuer on one sidewalk and a roadblock or
another pursuer on the other close the street with every line rule satisfied, so this rule asks
every body, not only the roadblock.

**A roadblock is asked too**: the catalogue's `roadblock` is the open kind ("there are two kinds of
roadblocks. one that is open and one that is closing the street", inbox #1491 in silky-lemur; the
closing kind is `closing_roadblock`, below). It spans the street by design, and its
band takes the sidewalk on its own side of the road and the road, standing on the kerb between
them, and leaves the far sidewalk whole, so it is refused where a body already closes that far
sidewalk ("one sidewalk must be open if they're en-route", inbox #747 in woolly-penguin; "okay
let's use the one sidewalk has to be open and match the roadblocks size to one sidewalk + road",
inbox #1465 in spry-plover). Every reading of a body here takes it where it stands
(`BodyStance::of_plan()`): a roadblock's band on its kerb, and a sidewalk body on the middle of its
pavement band, half a tile across from the lane tile the draw chose, where the half tile decides
whether the sidewalk beside it stays walkable. **The band is the disc every rule reads at every
heat.** Its guard catches at a man's 28px, inside its band, so the ground its catch shuts
(`EventDef::catch_shuts_within()`) never reaches past the band, and a hunting roadblock stands on a
route's street wherever a cold one does; the escape reads the same hunting roadblock at its band
(`WalkGround`). The robber and the dog have no body and are read at their catch, which takes one
sidewalk. Day 13's roadblock phase stands its roadblocks in sections beside the routes, which the
rule does not cover, and the task's own swap, which puts a roadblock across such a section where
the day placed none close by, is not judged by the day's rules, so neither loses one.

**The closing roadblock is refused on her routes' streets by the same rule.** `closing_roadblock`
stands on the middle of its street (`EventDef::stands_mid_street()`,
`StreetLattice::street_middle_beside()`) with a band reaching half the street either way, all 240px or 288px of it
("close the street fully", PLAYTEST-135 7), so read at its middle (`BodyStance::of_plan()`) it closes
both sidewalks and the rule refuses it on any street of her routes where a sidewalk could be kept;
the route rules refuse it where it would cut a route. So the bags of her routes' streets hold no
marble of it (`EventDef::stands_off_the_route()`, `Fills`), and what those streets place is
what they place without it. It stands on the streets beside and off her routes, where a closed
street costs her a detour and never the day, and it may stand on a street a seal or a closure
already shuts, where it adds nothing to the route decision; day 13's roadblock phase and the task's
swap keep the open kind.

### A pacing row is passed by waiting, or left at a crossing

**A man walking a footway and back is a timing problem rather than a routing one.** *"Time pass —
don't route around them."* So the ground a pacing row denies is the ground its beat **never** leaves
free — the intersection over the loop rather than the union — and a line that is clear at some phase
of it can simply wait. That reading is the player's and it is what the whole cost rule is stated in.

Which makes the beat's **open end** ground in its own right: the intersection over a walk is far
smaller than the disc, so a beat rarely closes a street by itself. What closes it is something else
standing in the one end the yeller is away from.

**And a beat is left at a way out, which is the other half of being able to get past one.**
*"If the yeller paces across a crosswalk then there is a way to avoid them. If they stay on the
segment for the whole time with no side route then there is no way to avoid them."* A man whose
field is wider than a sidewalk takes both of its lanes at every phase of his loop, so the way past
him is never a lane. It is somewhere his beat passes that she can leave by, and the player named
both kinds:

- a **junction box**, where she steps onto the zebra while he is at the far end of his beat. It is
  the only ground in the city a crosswalk is painted on, so *crosses a crosswalk* and *reaches a
  junction* are the same question, and it is the crossing this design counts on anywhere else.
- a **side route** — ground off the street opening off the sidewalk's own side: an alley mouth, a
  park or square edge, a courtyard, a precinct opening. She leaves by it without crossing anything.
  It is read off the tiles, two deep past the sidewalk band, so that a doorway notch is not a way
  out and no flood fill runs inside the placement loop.

So whether a pacing row is a wall is a fact about its **placement** — friction where the beat
passes a way out, a wall where it passes neither, and the wall takes a wall's one rule with it and
never stands on the sidewalk a route walks. The ordinary case is friction: the one pacing row in
the catalogue paces a block's length, so its beat runs into a junction unless a closure, a calm
zone's absorbed corridor or the map's own margin cuts it short.

So **on a route street carrying a pacing row, the rows reaching that street are asked together**
whether a walk from one of its junctions to the other survives. Both directions of the collision are
the same question and both are refused: a pacing row may not take ground where what is already there
would close its opening, and a standing row may not take the opening a pacing row already leaves.
A body counts with her own 14px beside it, where it stands on its street, as it does on a walked sidewalk: a van
parked across a sidewalk shuts it, though the van charges her nothing.

**It is scoped to the streets a pacing row stands on**, which is what keeps it from being a second,
wider copy of the width rule. Two standing rows closing a street between them is a different shape,
and this design does not have a rule for it.

**The opening is a walkable tile wide** — 32px, against a stroller's 28px across — which is what a
line is measured in and why no number had to be invented for it.

### Two strands side by side, and the street between them

Two strands of corridor running down neighbouring streets with nothing between them are not two
routes she chooses between; they are **one wide easy region**, and the choice they were supposed to
create is not there. The finding is about the corridor's *shape on the ground* rather than about
what a catalogue row costs.

It looked at first like a contradiction of the section above — *"the player can walk the beginning
of path A and then switch to path B without noticing, and that is fine… the constraint is on the
graph and never on spacing"* — so it went back, and the answer dissolves it rather than choosing a
side:

> *"Apply nuance here. Sometimes put a blocker between (wall or event) and sometimes leave it open
> — this is not as important as going off the path completely."*
> *"Only directly adjacent paths (with a single street connecting both) counts for this case
> obviously. Everything further apart should just naturally be never connectable."*

Three things, and the third is the one that resolves it:

- **Sometimes, not always.** Either of the two costed things — a **closure**, which makes the
  switch impossible, or an **event**, which makes it expensive — and sometimes nothing at all. It is
  variety in what one gap is worth, not a rule that closes every gap. A day that closed them all
  would have turned one corridor into several separate ones, which is exactly the star this design
  refuses to grow.
- **It ranks below "off the corridor has to cost".** Closing a gap matters less than making the
  ground away from the corridor expensive, which is the general case of the same idea.
- **Only directly adjacent.** A **gap** is one street with a strand of corridor crossing each of its
  two ends. Two strands further apart have off-corridor ground between them, which is lethal or very
  costly on its own — so they are separated *by the map*, and nothing has to be placed. The
  constraint on the **tree** is untouched; this is about a **placement** in one specific street.

Nothing here changes how the tree is grown. `RouteTree::gaps()` is a question asked of the finished
thing, and both answers to it are weights on placements that already exist: `CLOSURE_GAP_BIAS` aims
the day's closure quota at a gap, and `GAP_WEIGHT` offers a gap's pavement more often to
a **very costly** wall. Not to a lethal one — a gap is on the rim, which is the costly end of the
range, and a thing that ends the day one turning off a route she is being guided down is the
gradient inverted.

**And a strand is a stretch of corridor rather than a branch.** A single branch that runs out along
one street and home along the next one down is two parallel lines with a free step between them, and
the player switching between them cannot see — and has no reason to care — that they are the same
colour. What tells two *routes* apart is `RouteTree::branches_on()`, and that is the telemetry's
question: the trace has to be able to say she left one path and joined another.

**Placement follows the tree, not one number for the city.** Plan the tree first and place from it —
a density *per view* (the bags per view), not a single per-block number that the whole city competes
for. And the important half: **nothing is held for what she never sees.** So the day places
**placeholders**, and a placeholder is resolved into a concrete row when she actually reaches it.

**Which means the one-shots must bind late.** *"This has to influence the design of one-off events
so they actually happen on the route the player chose and in front of the player instead of
somewhere else in the city — e.g. fire truck, which alley contains the note."* An authored one-shot
is not a place the day picks at dawn; it is a promise the day makes and the route redeems.

### A set piece has to be met

An authored set piece that fires once per run and is missed is a fairness contract and a silhouette
spent on nothing — which is what placing it like everything else, at a legal spot somewhere on the
map, produces on a day she may never walk that way.

A **set piece sited from her walk** makes that impossible: the day plans it with no position and
puts it on a building face **on the branch of the tree she is actually walking**, ahead of her by
distance along that route, once her heading is clear. That is what day 3's fire does, and it is
steered onto her on purpose: *"the fire needs to spawn on the current path the player is on"*
(PLAYTEST-119). `docs/EVENTS.md`, "A set piece happens where she is going", is the built mechanism.

**Something she must meet exists wherever she goes**, since she can take either way: things are to
be accounted for as potentially in one of two places at the very least
(M50-the-city-points-somewhere). So a row she must meet is sited on her way, and
`EventDef::validate()`, asked by the tests of `game/crates/rows`, refuses a one-shot that is not (`on_her_way`):
placed at dawn it would stand in one place and be met only if she walked there. Her walk lays it on a location of
the next unit on her way that has not drawn (`docs/EVENTS.md`, "A set piece happens where she is going").

It stays a **place** rather than a moment: a tile, a body, a field, and every question the corridor
asks of a placement asked of it. `SpawnMode::AheadOfPlayer` is for moments, and a burning building is not
one. What siting it from her walk changes is *when* the tile is chosen, never what it is.

**Two invariants this runs into, and both are smaller than they look.**

- **Chokepoints and edge-disjointness barely conflict at all.** Read as a single tile every route
  crosses, a chokepoint *would* break the tree's two-ways-in guarantee. It is a bundle, and the
  design keeps at least two distinct paths standing by construction — which is the same thing the
  guarantee is protecting. Its **formulation**: *distinct* means **sharing no cell**
  (`RouteCells`, the grain `RouteTree` grows on), and corridors that run
  together and then separate share plenty of street even so. The guarantee to keep is *"the calm is
  reachable and no single closure decides the day"*; cell-disjointness is one way to get it and is
  stricter than the design needs.
- **A retried day discards what happened in the failed one**, so late binding costs nothing: the
  **plan** is identical on every attempt — the same tree, the same placeholders, the same candidate
  sets, all deterministic from the seed and the day number — and the **resolutions** she caused by
  walking are thrown away and made again. Determinism is a property of the offer, never of what she
  did with it. The thing that would be a bug is a placeholder resolving off a stream shared with the
  rest of the day, because then *where she walked* would move everything planned after it.

**No invariant forbids any of this**, which is worth stating because it is easy to assume
otherwise. The route rules keep only the day's routes open, which reach the calm, not the city
connected, so a sealed quarter is legal. The closure planner's
two-distinct-routes rule is likewise about reaching calm rather than about global connectivity.

So the honest summary: **the city permits routes to calm and protects them from becoming
impossible. It never suggests one** — except the faint kerb tint M145 is trialing, on trial
precisely because the question is whether it stays under that threshold.

### The invariant

> **At least two distinct calm areas can still be walked to.**

The closure planner checks it *before* accepting each closure rather than repairing the day
afterwards, so the set it produces always satisfies it and there is no order-dependent
unwinding to reason about. Reachability is asked of `ReachabilityGrid` — a flood fill over the
day's tiles, with a candidate's barrier tiles added on top — rather than of the junction graph:
the graph only knows a street is an edge, and cannot see that a park or an alley beside a closed
street offers a way round it. `StreetNetwork::route_count()`'s unit-capacity max flow on the
junction graph still stands behind the structural guarantee below, which is a fact about the fixed
lattice rather than something asked fresh of every candidate.

**It is not *"two distinct routes to two distinct calm areas"*, and the difference matters.**
Edge-disjointness — two routes sharing no street — is a **stand-in** for winnability: by Menger,
two routes means no single street is a cut. The sentence it stands in for is stated directly, and
about the city rather than about each area: **no one street cuts off all the calm**. The second route to any given area is an offer the day makes
when the map allows one.

**The count of areas is two**, because one of the reachable areas may be spoiled with events.
A physically fenced area is excluded before this count. One reachable area is the unwinnable day
this invariant exists to prevent, and going below two would be a separate decision.

Both ends of the journey are exempt from being charged for their own doorway:

- The **home street** is never closed. The home is a notch in a block with one exit, so
  sealing that street seals the player in however well connected the rest of the city is.
  This exemption predates closures — see "Route redundancy" above.
- An area is reached by arriving at **either end** of a street it opens onto. So a courtyard
  with a single archway is still reachable two ways; the routes differ everywhere except the
  doorway. Shutting that one street does put the courtyard out of reach for the day, and the
  invariant is what keeps that safe: two *other* areas can still be walked to.

### What closes a street

| Kind | From | What it is |
| --- | --- | --- |
| `Roadworks` | day 1 | The road dug up from wall to wall down to its pipes and cables, with a heap of sand and the broken road beside the trench. |
| `FallenTree` | day 1 | A tree down across the road, roots and all — only on a street that has trees, and it takes one of their pits with it. |
| `Crash` | day 1 | Two cars that met. |
| `Cordon` | day 4 | Barriers and an order. Act II closes streets on purpose. |
| `Rubble` | day 12 | A facade in the road. |
| `Crane` | day 1 | A red truck crane on its four feet in the road, lifting a water tank up the front of the house above, what it brought and took down on the sidewalks — only on an east-west street with room for all of it. |

The escalation is the point: act I closes a street by accident, act II by order, act IV by
bringing the building down. Mechanically they are identical — a street you cannot walk down
is a street you cannot walk down — and that is deliberate, because a closure that also had
rules would be an event.

**The road dug up** (`RoadDugUp`). A trench runs from house wall to house wall, so **nobody walks over it**: its tiles are
closed ground to everybody and its body stops her. *(The builder's picks, open to the player's overturn.)* It is dug only where it is in nobody's way:

- **clear of every alley and archway** that opens on the street between its two barriers, and with all of them to the same side
  of it, so that it parts none from another and the ground it takes leads nowhere. What the closure planner found reachable when it
  accepted the closure still is, and no closure is asked for again because of a trench;
- **under no street tree and no foot of a lamp or a hydrant**;
- **clear of the doors of the houses above it** on a street running across, 60 px to either side, where the street has the room;
- **not on a pedestrian street**, since what is dug up is asphalt with its yellow line.

On a street running up it lies beside the lower barrier, or the upper one where it does not fit there, and on one running
across nearest the middle. **A street with no such place keeps its barriers and its signs and has no trench**: a street running across with an alley in it
is one, being hardly longer than the trench.

**Nothing else shuts a closed street.** Its barriers do, at both ends, so the seal planner (`game/crates/seals`) puts no seal between them or at its mouth, whatever
closed it: *"inside fully blocked streets (eg tree) restaurants etc can still spawn which is silly"* (PLAYTEST-49). The seal is drawn all the same
and not put down, so that no other street's changes, and one fewer only adds ground she can reach from an alley. Its barriers shut it for
her thoughts too (`game/crates/hints/src/shut_streets.rs`): they take both sidewalks at either end, also where an alley leaves its middle open.

**One kind, `Park`, closes no street.** It is the fence (`ParkFence`) that stands at
`Today::fenced_park_block()`'s entrances — the one used area a run ever physically closes (see "Shutting a spent
park") — drawn with broadside barrier panels, dedicated end-on rails and a
mounted `park_sign.svg` at each run's midpoint, plus one upright `park_post.svg` at each corner and unjoined end. **Where two sides'
runs meet at a corner they turn on that one post**: each line stops exactly at the corner of the
two fence lines, so neither stops short of the other nor runs past it. The upper and lower rails
meet at their own elevations; end-on, the upper rail hides most of the lower one. An unjoined
run's rails end at its inset posts while collision covers the full entrance. Like `Cordon`, it
leaves nothing lying in the road, so it never appears in
`kinds_on()`'s roll for a street.

**`FallenTree` only happens where a tree stood, and the tree that fell is the one that is
missing.** *(2026-09-11, the player: "fallen trees should only be possible on streets with trees
and one spot should be empty (the fallen tree's spot)".)* The closure planner (`name_kind()`) drops the
kind from the draw entirely on a street no tree was planted on — a gate, not a preference —
and weights it up on one it did, since tree-lined streets are a small fraction of the city and a
day closes between one and three of them. The closure then takes one of that street's own pits,
**the one nearest the middle of the street it closed**, and that pit stands empty for the day:
`refresh_street_trees()` (`game/crates/street-things`) does not draw the tree there. A gap at the far end of the street
would read as two different trees, which is why the choice is the planner's rather than the first
pit it finds.

**`Crane` only happens where there is room for all of it, and that is asked before it is offered a street.** *(minty-hedgehog 13:
"red construction crane blocking the whole street".)* It is a
kind of closure rather than a catalogue row, the design's pick and open to the player's overturn: a
closure goes through the closure planner's checks by construction, keeps the barriers at both mouths,
and moves no event density. The crane fills its street from house to house and nearly from barrier to barrier, so a street takes
one (`RoadClosure::takes_a_crane()`) when:

- it runs east to west; on a north-south street the arm would rise over the street's own length and the junction box;
- it is no pedestrian street *(the orchestrating session's pick, open to the player's overturn: a truck crane does not drive onto a
  precinct's paving)*;
- no alley, archway or open ground opens on it between its barriers, so nobody can come to stand in the crane, and all of its ground
  is closed ground;
- no street tree and no foot of a fixture is on the crane's ground (`CityFixtures::stand_on()`);
- every tile of the block to its north that the arm stands over (the block's whole depth, across a strip
  `CRANE_REACH_TILES` (7) tiles wide centred on the street's middle) is a building's lot, so the arm and the tank rise
  up the screen over a house and never over ground anybody can stand on.

Like
the fallen tree it is offered by its street and is no marble of the act's bag
(`RoadClosure::offered_by_street()`). **It changes what closed a street, never which streets
close**: once the planner has accepted a street and named its kind as it always does
(`name_kind()`, the planner's own stream read exactly as on a street no crane can
take), a crane takes it, when the kind is one of act I's (`RoadClosure::a_crane_may_take()`: roadworks
or an accident), on a roll under `RoadClosure::CRANE_OFFER` (0.8) drawn from a stream of its own,
seeded by the city, the day and the street. **A crane never stands in for a cordon or a collapse**:
those are the escalation below, act II closing streets by order and act IV by bringing the building
down, so in the later acts a crane is a building site the city has not cleared, met where the
day's hand named roadworks or an accident. The marble the street drew stays drawn. So every closure keeps its street, and every closure
no crane takes keeps its kind. A crane is one day's, like every closure, and has no last day. It is seen from its own
street, over the barriers, and not from the next one: its arm ends lower than the roofs behind it reach.

**`fallen_tree_seal` is the same rule in the other pass.** The seal planner offers that picture only
on a tree-lined street too, stands its whole-street scene on a pit rather than beside one, and
empties it. It is the single exception to "a tree and an event never share ground" — see
"Rendering (2.5D)" below, and `docs/EVENTS.md`, "Where in the city, and why".

The map's fixtures (`CityMap::fixtures()`, `CityFixtures`) are the one source of truth all of them
read — what the city draws, which segment may carry a felled tree, and which pit that felled tree
takes — so the closure marker's
picture and the standing trees beside it can never be two different species.

**A closure is silent, and so is every seal but one.** A `RoadClosure` contributes nothing to the
excitement meter: the noise of a street is the crowd on it and the danger of a street is the events
on it, and a closure is the *shape* of the route and nothing else. A noisy roadworks already exists
as the `construction` event, which emits and obstructs; keeping the two apart is what stops the city
growing a third thing to sum, and keeps "excitement is a pure query" true. All six kinds in the
table above are silent, `Crash` included — the two cars it leaves in the road are a picture.

**The one exception is the `car_accident` seal, and it is the player's own.** *(2026-09-12: "a car
crash right now has a full bounding box even though there are gaps in the sprite. the bounding box
should only be the crashed cars but it should emanate an excitement field that prevents the player
from walking past it".)* That row is a seal planner's scene rather than a `RoadClosure` — see
"Sealing the tree" — and it is solid only where its two cars are and under whoever stands there, so the
pavements either side of them are ground she can walk. What closes them is
`event_catalogue::CAR_ACCIDENT_INTENSITY`, a field over the scene's own band that costs more than half the
meter to squeeze past. **It is still not a third thing to sum**: a seal is a catalogue row, so it
emits the way every event does and what the baby sums (the events' and the crowd's `sources_at()`) is unchanged. What has changed is
that a seal may be loud, and only this one is — the fallen tree (one trunk kerb to kerb) and the
burst water main (a hole between two rows of barricades from house to house) leave no gaps to close and stay at zero.

**A crash can stand in a tutorial route's mouth.** Day 2's route names the mouth straight on at the bend for it
("Sealing the tree"). It is the same row and the same loud field, placed where it is felt walking up to the
mouth rather than from the route: the junction box and her line through it lie outside its field, so the
route itself stays as quiet as a soft pair leaves it.

**And it shuts its street to her by that noise.** The road *"cannot be taken"* and the noise *"prevents the player from
walking past it"* (PLAYTEST-01 12; PLAYTEST-63), so the street is held for the seal's noise beside the seal
(`HeldStreets::is_shut_by_noise()`, from `EventDef::shuts_a_street_by_its_noise()`), and her thoughts there are those of a
shut street: pressed against its cars she thinks of turning back.

**The seal still seals.** The closure planner goes on counting a closed street as closed for the route
guarantee, and `Today::held_streets()` still keeps the crowd off a hard seal's street; both are
stated over `obstructs_within()` — the ground the scene *closes*, half its street either way (120px on a street running across, 144 on one running up) — rather than over
the bodies it puts down. That is the conservative direction and deliberately so: taking obstruction
away can only add reachable ground, so a day proved winnable against the whole-street band is still
winnable with two cars standing in it.

### How heavy

`CLOSURES_PER_ACT` is `[1, 2, 3, 4]`, the act's quota — a handful of streets of a few hundred on the worst day. That
is a city that has had a bad morning, not a city under siege, and it is deliberately light: the
route pressure the player actually feels is at the scale of a *block*, and it comes from what is
standing on the street rather than from what is shut.

**From the gatehouse day on, the day closes only a share of that**
(`GATEHOUSE_DAY_CLOSURE_SHARE` in `game/crates/closures-and-regions/src/day/counts.rs`, rounded to the nearest street,
a half up). *(azure-puffin, point 4: "when the guard houses are set up the
city gets much harder to navigate let's loosen the density of the hard blocking events in that
case"; "fewer of all three".)* The region wall divides the city from `tuning::REGION_WALL_FIRST_DAY`,
and the closures, the seals and the catalogue's walls off the tree are all thinned from that day so
the two together stay navigable. The candidate order is unchanged — the same streets are tried
first and the quota stops sooner — and a closure fewer only adds ground she can reach.

**The quota is drawn from a bag, and so is the kind.** *(golden-newt, gentle-owl #1189: "How do you
control 120? It should be a bag, no?"; the orchestrator's pick on the player's standing instruction
to build on picks, inbox #1831 in dotted-raven, and open to overturn.)* `day/counts.rs` of `game/crates/closures-and-regions` draws both
from `MarbleBag`, rebuilt for any day from the city's seed. **The count:** the gatehouse share
(`GATEHOUSE_DAY_CLOSURE_SHARE`, rounded as above) is taken first, so each day of an act has
the number of streets it plans, and the days of an act that plan the same number share a bag of that
many marbles each, in which, from three days, one pair of marbles trades a street, a street fewer and a
street more. A day is so at most one street off what it plans, and an act closes exactly its quota's
total, thinned on the gatehouse days, in every city. **A gatehouse day closes fewer than a day of its
act before the wall** (azure-puffin, point 4), so its street more stops one under the act's quota: act
IV's gatehouse days are {1, 3, 2} in some order, and act III's, a quota of three and two planned, are two
each and do not vary. No day closes more than three, and a day that plans a street never closes none
(act I is one street a day). **The kinds:** one bag an act, of 5 marbles for each point of a kind's
weight in `CLOSURE_KINDS` (roadworks 5, accident 4, cordon 7, rubble 8, those the act has reached),
the act's days drawing from it in order, each a hand of as many marbles as it closes streets, so a kind
does not come again before the act's marbles of it have run out. **The fallen tree is no marble**: a
street with a tree on it is offered one at its old odds (its weight in `CLOSURE_KINDS` times 6 against
the bag's kinds' weights), and every other street takes a marble from the hand. **Nor is the crane**: a
street that can take one is offered it after its marble is drawn (`RoadClosure::CRANE_OFFER`, on its
own stream), so it leaves every hand and every other street's kind where they were. Which streets close is
still the weighted shuffle below. An authored scene's pinned closures are held to the day's drawn count
in the scene's own city.

### The streets kept open for the fire's engine

**On the day a house burns (day 3), the houses that may burn are picked first and the streets are shut round them**
*(inbox #2814: "just rig the placement so you choose potential burning house locations first and make sure there are 3
consequtive open street segments. do that before placing the barriers for the day")*. `plan_fire_streets()`
(`game/crates/closures-and-regions/src/day/fires.rs`) picks them once the
day's route tree and the region wall stand and before the first closure: every street across the screen that a route walks
with a building's front beside it, wherever it is one of three streets on end on one line that all carry cars, with no pedestrian
street across the junctions between and beside them, since its paving takes the whole junction. Those three
are kept open for the day, so the engine comes straight along the house's own street from one side or the other. Where a
street has more than one such row, the one that keeps the fewest further streets open is taken.

Whatever would shut a street is told and asks before it is accepted (`DayStreets::keeps_open()`): a closure takes another
street, so the day closes as many; a seal on such a street is one of the pairs that stand on its two sidewalks and leave
the road free; and no row of the day lies on its road (`KeptRoad`, `game/crates/street-judge/src/rules/ground_alone.rs`). The fire takes one of the houses as she walks
(`docs/EVENTS.md`, "A set piece happens where she is going").

### Where a closure goes — a wall, off the corridor

**A closure is never placed on the day's corridor**, and preferentially lands on a turning off it
(`CLOSURE_WALL_BIAS`). A closure is a **wall**: it prunes the ways that lead nowhere she should go
so that the ways that remain are obvious, and putting one across her route is the defect rather than
the point.

**The bias reads as an obstacle rule with its sign flipped, and that is the trap in it.** Biasing
closures *toward* the streets on a shortest way to calm is the same arithmetic and the opposite
design: it makes a closure something to be met, which degrades the good ways instead of pruning the
bad ones. The sanity check inverts with it — *"a closure nobody would have walked is pointless"* is
right for an obstacle and exactly backwards for a signpost.

Two consequences, and the first is what makes the rest of the day's placement possible at all:

- **The corridor is still walkable once the barriers are up.** The day's start grows the tree,
  the closure planner excludes every street on it, and the events are then placed against that same
  tree. Nothing has to re-derive a corridor after the closures, and no closure can cut one.
- **The invariant is the second opinion rather than the guard.** A wall off the tree cannot cut the
  tree, so `invariant_holds()` should never refuse a candidate. It is still checked on every one —
  two independent mechanisms is the point — and a refusal writes a `plan` line saying the wall and
  the corridor disagree about where she is going.

**And the rim is where a wall is worth anything**: a closure in the far corner of the map is not a
decision, it is scenery. A closure at the mouth of a turning is read from the junction, which is
where the wrong way is still a choice — the same reason `RoadClosure` seals both mouths rather than
putting one sign half way down a street.

**Never on a calm area's own access street, and that is a third exclusion beside the tree and the
doorstep.** A park is walked *through*, so a barrier on any of its access streets — every street
round its lot, since `access_segments()` finds all of them — closes nothing, and
reads as broken by anybody standing at it looking at the open ground beside it. A courtyard is a
pocket with a door, so a barrier beside it is a real closure — except on a street its archway opens
onto, which is its own access street and closing it seals the courtyard rather than lengthening the walk
to it; a court with two archways keeps both its streets. Both halves are the same rule: a calm area's
access streets are refused outright rather than merely weighted down. It is stated over the cells the barrier touches rather
than over the map, because the global version — does this closure lengthen the best route to any
calm area — does not work on a lattice with several calm areas scattered across it: removing one
street almost never lengthens the walk to any of them, so a filter stated that way would refuse
almost nothing. See `docs/DECISIONS.md` under M45 for the measurement.

### Everything else has to know

A closed street's ground goes into `Today::closed_tile_set()` wherever the barriers actually
cut it off — which is most of it, but not necessarily all: an alley mouth or a courtyard archway
can open onto the middle of a closed street, and the ground beside it is still reachable from
that side however the two mouths are sealed. `ReachabilityGrid` is what tells the difference,
flooding the day's tiles with every barrier tile added on top; what the flood never reaches is
what `closed_tile_set()` holds. The tiles of a road dug up are barrier tiles too ("What closes a street").

- The **event scheduler** places nothing there, shortens a mobile event's route so it stops
  before a barrier, and counts closures as part of what is in the way when it checks that a
  park is still reachable.
- The **crowd** diverts at the junction. Cars turn as well as walkers, which they otherwise
  never do.
- The **resistance** never puts a contact behind one. Steps expire, so that would silently
  cost a run its good ending.
- **Every figure that moves** is stopped by it as she is. `closed_tile_set()` is one layer of
  the map's one blocked record (a `BlockedLayer` the map holds), beside a precinct's posts,
  the soft seals and the stationary bodies; every step, walk, line and way a figure takes is
  asked of that record through its own `Mover` (`WorldMap::passable()`, the `Navigator` it moves
  by), so a dog, a bike or a pursuer never walks through a closure's barrier, and a closure's
  barrier body stands on ground the closure took (`RoadClosure::mouth_rects()`).

### Sealing the tree

**A road closure is not what makes off-corridor ground closed.** The closure planner shuts a handful
of streets a day — `tuning::CLOSURES_PER_ACT`'s one in act I, rising act by act, and from the
gatehouse day on a share of that (`GATEHOUSE_DAY_CLOSURE_SHARE`) — which is guidance at the scale of a route decision, not a
wall around the whole city. The seal planner (`plan_day()`, `game/crates/seals/src/plan.rs`) is the
separate pass that does that: every street off the day's tree, real and not the home's own —
about 187 of the lattice's 264 on a typical day — carries a **seal** (a share of them from the
gatehouse day on, none on a street a road closure shuts, and none on one where no picture of the day has a place: clear of a
route's end cell, or with room for it, the first and the last below), so the corridor stops being the *cheapest* way through and becomes the
*only* free one. It is planned the same morning as the
closures, off the same tree, and counted apart from the day's events: a seal is a fact about
where she may walk, not a piece of the catalogue's variety.

**Two strengths, both obstacles from the existing catalogue rather than a new mechanism.** A
**hard** seal (the barricade, the fallen tree, the burst water main, the works fence, the car accident
and the later acts' wreckage) stands as many bodies as its width needs across the street's whole width,
sidewalk to sidewalk, so nothing gets past, the outer two flush with the street's edges so none
reaches over the buildings either side (`StreetSpread::of_a_row()`). A **soft** seal takes both pavements (`construction`,
`cafe_tables`, `market_stall` or `delivery_van`, one on each side) and leaves the carriageway open:
the road is always still there, so a soft seal always costs time, never the day. It is the only kind that stands on a
street kept open for the fire's engine. A soft seal's
street is open to the day's rows and the ground of its two bodies is not: no row stands within two
tiles of either, and no row that walks sets out inside one (`SharedGround`, `game/crates/street-judge`; `docs/EVENTS.md`,
"Separation"). **No vehicle of a seal, a burnt-out car included, stands across the power station's door**, where the
neighbor goes in to work (minty-hedgehog #449): on that street the seal stands beside the door, one of the door's two
tiles left open and no vehicle reaching past the street's end, and where a vehicle is too long for that, as the moving
van is, another picture seals the street (`shuts_the_station_door()`, `game/crates/seals/src/ground.rs`). **Whoever looks on at a crash keeps out of
the ways she has to go in or out by**: before the mouth of an alley or an archway, behind which are every chalk mark and the
calm of a courtyard, and before the power station's door, he leaves her own width free in one piece, or the crash is laid on
the nearest tile where he does, and where its street has none another picture seals it
(`has_somebody_in_a_way_in()`). He may stand before a house's door, since nobody goes in there. **The burst water main, the longest thing that shuts a
street in one piece, and the fence round street works stand clear of the ways in**: at the place nearest the street's middle that has room for all of its ground, with
no tree's pit under it and both crossing streets' sidewalks free, before no house's door (`Fronts::house_doors()`) and
across no mouth of an alley or an archway (`leaves_the_ways_in_open()`). A street with no such place takes
another of the day's hard pictures that leaves them open, moved along the street to where it does as the main would be, but for
the fallen tree, which lies at its pit: a quiet one first (burnt-out cars from the day they may stand, a
fallen tree where one fits), then the one the day would draw next, so that a crash, which is loud, comes no more often than the
day draws one. Only where none does the main, or the fence, stand before one. **Neither ever stands in a tree's pit, on a fixture or in a body of the
region's wall**: where its street has no room for it at all, another picture of the day stands there, one that shuts the whole street
before a pair on its two sidewalks, and where none of them has a place the street carries no seal (`in_its_place()`).
**A house front that fell lies before the house that lost it**
(`a_fall_on()`): of the walls that can fall into its street (`Fronts::falls()`) the first with room, off the walk, before no
house's door and across no mouth, the side of the street that is asked first drawn from the street and the day, so that all four sides of
a house come up as often as their streets do. No house loses two walls in a day, and none does that is hers, public, the power station or
burnt. **One house above every street running across is dealt a front that can fall** (`deal_the_fronts_that_may_fall()`, `game/crates/houses/src/put_up.rs`), its door and
its fire escapes in other bays, before any front is drawn and for the whole run; no house of shops is.
**A thing whose
job is to stand in the way costs route and nothing else** — `construction`, `delivery_van` and
`barricade` carry no field at all, so they cost only the detour; `cafe_tables` and `market_stall`
are genuine sources as well as bodies and still charge the meter, tightly, to whoever actually
stands at the tables or the stall. Every day from day 1 has pictures of both strengths: the soft
pairs, and the hard seals whose rows are scripted for act I (the fallen tree, on a street with
trees of its own, the burst water main, and the works fence on a pedestrian street only), each picture offered from the first day its rows are
(`EventDef::own_first_day()`). The car accident is an act-I row too and seals no street before
day 2, its picture's own first day (`Candidate`, `game/crates/seals/src/pictures.rs`), so day 1 stays light
(minty-dolphin #834). A picture added to the candidate list costs nothing here but a longer list.

**On a pedestrian street a seal closes the street frontage to frontage, and no soft seal stands
there** (tiny-lark #931). A precinct is paved wall to wall and no car drives it, so a soft pair's
open middle lanes would cost nothing to walk, and walkers would walk through them. A precinct is
offered only the hard seals solid all across their shape (`closes_a_precinct()`):
the burst water main and the works fence from day 1, the burnt-out car and the collapsed frontage
from day 4 and the barricade from day 12, so a precinct has two pictures on days 1 to 3. The
fallen tree never reaches one, since no precinct is planted (`trees::planted()` plants ordinary streets
only). The car accident is left out as well, since it is solid only at its two cars and its
pavements are walkable; that is the reading of the player's answer, open to their overturn. A hard seal holds
its street (`Today::held_streets()`), so a precinct off the tree carries no catalogue row
either.

**The doorstep is exempt, for the same reason a closure never stands there**: the home is a notch
with one exit, and a seal on its own street would seal her in on the first frame. **The join
between the home street and the rest of the tree is protected too, not merely the home street
itself.** `RouteTree` grows a **trunk** from the home street outward to the nearest tree ground
after every branch has grown, so at least one street meeting the home street's own junctions is
always tree ground — the fact the seal planner already reads to refuse a seal. Without it, which
street that join landed on was whatever a branch's own random walk happened to reach home through,
and on a bad roll every street the home led to could be off-tree and sealed at once.

**The main road is exempt too, and a route never runs along it in the first place.** The spine's own
cells are out of the graph `RouteTree` grows on everywhere but at a junction — she may still cross
it wherever she likes, which is unchanged and unrestricted — so the main road is off every day's
tree by construction, but for the last try of the trunk and of the way to the power station's door.
Sealing it as well would wall the one street the design deliberately leaves open, so the seal planner
refuses it outright rather than treating "off the tree" as reason enough. It is already the worst
ground in the game to stand on (0.02× decay against an ordinary street's 1.0), which is why making
it *not a route* is the whole of the fix.

**Alleys are not streets, so they are never sealed — a through-alley's *mouth* can be, and only
sometimes.** No route goes through an alley, but one that opens onto a street of the tree
at either end stays open outright, which is the way round a wall the design asks for; one that touches it at neither end is a *candidate* to be walled
at both mouths, so it can never bridge two sealed streets into a second city behind them — but only
`ALLEY_MOUTH_SEAL_CHANCE` (`game/crates/seals/src/alleys.rs`) of those candidates actually are, rolled once per qualifying alley,
so an alley reads as the occasional exception rather than a wall of its own.

**From the gatehouse day on, only a share of those streets is sealed.** *(azure-puffin, point 4:
"when the guard houses are set up the city gets much harder to navigate"; "fewer of all three".)*
From `tuning::REGION_WALL_FIRST_DAY` the region wall divides the city, and a seal on every street off
the tree as well made it too hard to find a way through. So the seal planner rolls each street it would
seal against `GATEHOUSE_DAY_SEAL_SHARE` — an independent roll per street, spread evenly
across the off-tree ground rather than kept near the rim, the same way the thinning below picks — and
the alley-mouth chance is multiplied by the same share. The tree, the routing and the region plan
are untouched: a street left unsealed is still off the tree, it is only no longer walled, and a
barrier left out only adds ground she can reach.

**On a tutorial day, day 1 and day 2, nothing leaves the tutorial route past its first block**
(gentle-owl #1253; day 2 is the same walk and one street more). The day's
tree has no other branch there ("How the corridor is built"), so every side street off the route
past its first block is one this pass seals, and it seals each **at its mouth on the route** rather
than mid-street, so a step into it meets the seal at once: a soft pair, never the moving van
nor the delivery van, which shut her own sidewalk for day 1's two crossing lessons, nor a row that reaches past one lane
of a sidewalk across her line, as the café tables and the market stall do, and never thinned. On day 1 that leaves
dumpsters and scaffolding, on day 2 those and the dug-up sidewalk. No side street of the route is a precinct (the generator keeps precinct
paving off the marked streets), so a pair always closes it. Each sidewalk's body stands at a place of its own
(`body_in_a_mouth()`, `game/crates/seals/src/mouths.rs`): the nearest to the junction box that keeps it, and hers beside it, out of the box, clear
of every tree's pit, of every fixture and of the ground a branch walks, and begun in the mouth's half of the street, so she
meets it there. Where the rolled pair has no place on both sidewalks another of the day's pairs does, or each sidewalk takes
the thing that fits it.
**One mouth of day 2's route is named, and takes the loud car accident instead of a soft pair** (the
walk's layout names it, `tutorial_lessons::Layout::named_mouths()`; `TutorialRoute::named_mouths()` reads it as
the street straight on at the bend, and `seal_a_named_mouth()` stands it): the hard
`car_accident_seal` on the first tile in from the junction box whose centre is past its field along the
street and past its reach there (the fifth, 144px in, on a street running across; on one running up the
sixth would be past the mouth's half of the block, so there the mouth takes the soft pair), so the field reaches no tile of the box and her line is free, no body with
hers beside it covers a cell the tree carries, and it stands on the mouth half's last tile, the route's kept
ground, where no branch runs. It is checked when it is placed, never assumed: where a street tree stands
across that tile or a body would cover a cell of the walk, the mouth takes a rolled soft pair like every
other and the run log says so. It is never swapped for a narrower picture (the picture is the lesson) and
never moved past a tree. The mouth's soft pair is rolled first and always, whether or not the crash then stands, so the day's
stream and every other seal's roll are what they would be with no named mouth. It closes its mouth by its field and its cars, not by bodies on both sidewalks: the crash's
pavements are gaps she can push through at its price, the one mouth of the route not shut by a whole pair
(the design's pick, open to the player's overturn: the alternative stands a whole soft pair behind it).
**On day 1 nothing opens where an arrow points but the way it means** (inbox #3111 in breezy-llama), and the straight way to the
park is shut so that she cannot even try it (inbox #3053 in mossy-elk). The walk's layout says which ways are shut besides the side
streets, at which junction, on which side and with what (`tutorial_lessons::Layout::shut_ways()`), and the laid walk carries them:

- **The inner side of the first junction, the straight way to the park: from house to house** (`seal_across()`,
  `game/crates/seals/src/mouths.rs`). A tree of the street's own that stands in the half nearest the junction falls across it, else
  the burst water main stands there, else a works fence, each as near the junction as it has room, clear of the box by her own width
  and before a house's door too; where none has room in that half, the same on the rest of the street. The main is silent, so it
  starts 39px in, and she sees it from the corner. A day's closure that shuts the street already is left to do it.
- **The outer side, the street away from the park: a thing on each sidewalk**, the road open, by which the ways to other parks leave.
- **The inner side of the third junction, where the second van's thought points across the street: from house to house**, as the
  first.
- **Straight on at the last junction, along the park: a thing on each sidewalk**, past the end cell.

A dead end is shut at its mouth as a street is. **Each way is shut only where another park is still reached with it**
(`lesson_route()` asks it as the walk is laid); nothing is mended afterwards. Whether every arrow of day 1 is held to this is asked of
whole days by `game/crates/the-game/tests/real_days/where_arrows_point.rs`, of a hundred cities with `OLD_SWEEPS=all`. *Ours, not
asked for:* the order of the pictures, how near they stand, and that the third junction's inner side is shut from house to house too.

Every through-alley mouth on a lesson street or a side street's mouth half is walled, with no
roll. The laid route is one these seals can close ("Guarantees"), which the generator checked before it
accepted the city, past the first junction and from the first block. The seal planner's tests are in
`game/crates/seals/src/plan/tests.rs`.

**On a tutorial day the streets the route leaves open are neither sealed nor part of the route**: on
day 1 the park street, on day 2 the second park's street and the spur, the first walk's park street.
Each is the one open way on from a route's last junction, so the sidewalk along the park is open and empty, but for day 1's mouth
(above), whose pair stands past the end cell. The day's tree
ends at the park's junction and carries one cell of the street, the end cell, which does not put the
street on the walk, so the seal pass would seal it like any street off the tree:
`plan_day()` skips them on the days she walks a route where the walk names no mouth of theirs, and the other streets at their
far junctions keep their mouth seals.

**On a day that walks no tutorial route the streets of a park are sealed like any street off the tree**, the one a
route ends beside included, and with R2 every street of every open park (bar those the trunk or the way to the power
station's door walks) is off the tree, so the seal planner seals each of them, at the site nearest the street's middle whose bodies, with hers beside
them, cover no cell the walk carries (`covers_the_walk()`, `game/crates/seals/src/sites.rs`): the end cell of a route to
the park stays ground she can stand on. A street with no such site (an end cell at each end of it leaves none to a picture that reaches 3.4 tiles from its
middle) is sealed with the narrowest picture of the day that has one: a line of burnt-out cars in place of a crash
or a fallen tree, and where no hard picture is narrower a pair of delivery vans, which
leaves the carriageway open, so she loses time there instead of finding it shut.

**Where no picture of the day has such a site, the seal keeps clear of the end cells alone**: the
site nearest the middle whose bodies cover no tile of an end cell, which may reach the edge of the
junction box at the street's other end, as a seal at a street's middle can on any day. That is a
street with an end cell at one end and a route through the box and into the street at
the other. **A street where no picture of the day stands clear of even the end cells carries no
seal**: a street lined with trees whose standing trees take every site a narrow picture would clear the end
cells from. A pedestrian street with an end cell at each end is sealed before the burnt-out cars come on day 4 too: of its two pictures
until then the burst water main is too long to stand between the two cells, and on the game's streets the fence round street works is not. The end cell is the one way onto the park, and leaving a street unsealed only adds ground
she can reach, so every guarantee here holds. A park's streets carry no closure (the closure planner refuses them), and
whether they should carry no seal either is open.

**On day 2 the route's streets carry no seal either**: the lesson streets, day 1's four and the leg, are
on day 2's tree, and the second park's street and the spur (the first walk's park street) are left
open by the route (`TutorialRoute::leaves_open()`), so the same walk still leads her to the first park,
spoiled where she settled there, and on to the second ("Shutting a spent park"). Their side streets are
sealed at their mouths, as on day 1: a whole soft pair, never thinned, but the one mouth day 2's route names (the street
straight on at the bend), which takes the crash.

**A final pass thins the seals.** A small `SEAL_THINNING_FRACTION` of the day's soft pairs
lose one body — never a hard seal, never an alley mouth — so a wrong turn stays open long enough to
be taken and discovered rather than reading as a wall on sight the moment she glances down it.

**The winnability guarantee is not repeated here, it is true by construction.** A seal never
stands on tree ground or the doorstep — the two things the tree and the closure planner already
guarantee a route through, and the trunk above is what makes the first of those cover the join as
well — so nothing a seal does can cut the corridor. The catalogue's own placements are kept off
it as they are placed (the route rules of `game/crates/street-judge`); sealing needs no equivalent; the tests in
`game/crates/seals` measure the guarantee instead of
asserting it at runtime.

### The escape is a chain, not a tree

The walk out of the city on the last night is planned by `EscapeWalk::through()`
(`game/crates/escape-building/src/city_walk.rs`) and is the one route in the game that is **not** a `RouteTree`.

**A day grows a tree because a day has to stay winnable whichever way she goes**: several strands
to several calm areas, with two distinct routes to each counted as a max flow. The escape asks the
opposite question — *which single walk does she take, and what does it cost* — so it grows **two
ordered chains** instead: the service exit, three calm areas one after another, and an edge. One
street-walk between consecutive stops and nothing else open, with no branch and no second way to
any of them.

**Two chains, and they share no cell after the door.** One ends at the tunnel at the north end of
the spine and one at the bridge at its south end — the two exits `CityEdge` already draws and
already lets her walk into. The second is grown with every cell of the first treated as wall, so
they part at the service exit, or as near it as the lattice allows, and the choice is made once, at
the door. The home lot sits between the two ends of the spine, so neither exit is trivially nearer.

**A stop is a connected component of calm ground**, which is a park lot, a four-block zone, a
forest, a quiet square or a courtyard without the planner having to know which. Distinctness then
needs no rule: two stops are different components or they are the same stop. Slivers under
`SMALLEST_CALM_AREA` (`city_walk.rs`) are dropped, because a calm area has to be big enough to have a
route through it.

**The rule that makes any of this legal is the one that was already there: a route *out* of the
city is never a route to a calm area.** The tunnel and the bridge are the last stretch of the
spine, walkable and lethal like every other carriageway, and they
never count as calm — which is why an edge can be the end of a chain without a day's own guarantees
having anything to say about it.

**Everything off the chains is sealed**, by the day's own `plan_day()` of the seal planner, handed the
chains as its walk (`EscapeWalk`, `game/crates/facts/src/ways/day_streets.rs`, a walk the day is planned round like
a day's tree) and the city section's
`DaySpec`. Three differences, each a setting of that spec, each for a reason the escape changes:
seals are all **hard**, since a soft one leaves the carriageway open and the brief is a single path;
the **main road is sealed like anything else**, because the chains *end* on the spine and leaving
the rest of it open would join them at the one street that touches both exits; and **every alley
mouth off the chains** is walled rather than a fraction of the qualifying ones — by the day's own
pick of what stands in a mouth, the widest row that still fits it (`widest_that_fits_a_mouth()`,
`game/crates/seals/src/alleys.rs`), made of the escape's own list, so the wall is a crater in the mouth
rather than a street seal reaching past the alley over the buildings either side *(inbox #785 in minty-lemur: "I
saw wood on the roof for example")*. And **the exempt
street is the one she is standing in rather than the doorstep's**: a day's exemption is the front
door, because the home is a notch with one exit; the escape comes out of the service exit on the
side of the block and never uses that door, so sealing *that* street is the same mistake one door
along, and the home street is sealed here like any other.

**Nothing the escape places can be standing on her, by construction.** *(2026-09-19: "the spawning
shouldn't be a check. the pathing should start from the position. then obstacles can never
happen".)* Every pass that puts something in the city is handed the tile she is put down on: the
chains enter the grid at her own cell, the sealing spares her street, and the events
(the dawn's order, `game/crates/dawn-phases/src/order.rs`, drawing the section's marble bag) are never offered ground a body of
their own would reach her from — a
tile within `obstructs_within() + PLAYER_BODY_RADIUS` of her, plus the half tile a stationary body
may be moved by when it is centred on its pavement band. It is refused rather than cleared up
afterwards, and the spawn itself is never checked or moved: a check that rejected a bad spawn is
the option the player named and rejected.

**A street is spared only where a chain walks it**, measured at the street's own midpoint, which is
where a hard seal stands. Asking the looser question — does a chain touch this street at all —
spares every street at every junction the walk turns at, which is several times as much open ground
as the chains themselves.

**A seal never stands over the mouth of an archway a chain goes through**, a court with one archway
as a court with two. A chain turns off a street into an archway at a tile that need not be the
midpoint, where a seal stands, and a court is one of the calm places the escape passes, so a seal over
its mouth would shut a place she is meant to rest in; a court with two archways is walked in by one
street and out by the other, and a lost bridge would follow. The tiles of the archways that a chain
carries are the walk's end tiles (`EscapeWalk`'s `end_tiles`), and on a street that holds one the
seals keep clear of every cell of the chain there, the sidewalk in front of the mouth included, as they
do at the end of a route to a park (`covers_the_walk()`): decided before a seal is placed,
never repaired after. Such a street is sealed with the same picture at the nearest place whose bodies
are clear of the chain's way, and every other street off the walk by its midpoint as ever.

### Regions and the wall

**Every junction in the lattice belongs to exactly one of `tuning::REGION_COUNT` regions**, decided
once at generation from the city's own seed and stored on `CityMap`. A segment whose two ends share
a region is that region's interior; one whose ends differ is a **boundary segment**. The main road is
ordinary ground to the partition: a boundary may cut it, and the crossing is a guardhouse that never
holds its cars (below, "The main road is never walled"). Regions are decided before any day's routes are, and a day's `RouteTree`
grows with no knowledge of them, so a boundary can never make a route worse; it only decides,
afterwards, which of the crossings already on a grown route are doors and which are wall.

**Atoms keep the boundary off ground a route has to reach or use whole.** Before growth, every
junction at either end of a calm area's own access segments is unioned into one atom, and so is a
commercial square's own frontage — open, non-street ground that can border more than one street is
the same shape of bypass whether or not it is calm. The same union covers the near, still-walkable
junction of any dead end or built-over street either kind of ground's buffer touches, because a
cul-de-sac's stub is real tile-level ground even though its street is not in the lattice, plus the
home street's two junctions and every junction along a precinct span's own corridor. A claim during
growth always takes a whole atom at once, so no boundary segment ever borders calm ground or a
square, is the home street, or cuts a precinct.

**Regions are grown by a round-robin flood.** `tuning::REGION_COUNT` seed junctions are chosen by
farthest-point sampling over the real-segment graph — an absent street, of the zone-absorbed and
the built-over kind alike, is never traversed — with the graph's own seed deciding only the first pick and
never choosing two seeds from the same atom. Growth then proceeds one step per region in turn, each
claim taking a junction's whole atom, so the regions come out comparable in size rather than the
first seed's flood eating the map before the others start.

**An alley is not an atom; it is a second kind of crossing.** Its two bordering streets are not
unioned together — a city's worth of alleys chained that way collapses the partition toward one
giant region holding every calm area, since an alley touches all four corners of its own block. An
alley is a **crossing** instead when the ground at its two mouths (see below) belongs to two
different regions; one whose two mouths agree is left untouched, exactly as it always was.

**The wall stands at a crossing's mouth, one tile deep**, or up to three tiles in from it (below). A boundary
segment's wall stands at one of its two ends (`CityMap::wall_stands_at_a()`, decided at generation);
a crossing alley's wall stands at both of its mouths. One tile deep is deliberate: the roadblock
row's own width reaches roughly two tiles along a street each way, wide enough to cover a nearby
alley's mouth outright from a segment's midpoint, and the mouth is where a barrier already stands for
every other closure in the game. **A crossing alley's own two wall bodies carry a narrower
override again, to their own mouth rather than a neighbour's**: the row's shape becomes a point of
half the alley's own width (`alley_wall()`, `game/crates/closures-and-regions/src/day/walls.rs`), so the barrier draws and
collides at exactly the alley's own `ALLEY_WIDTH_TILES × tuning::TILE_SIZE` (64px) instead of the
row's own band (84px either way on a street of 240px, 104 on one of 288), which would lie over the roof edges of the lots either side of the mouth
(`docs/playtests/PLAYTEST-57.md`, "Roofs"). The ground behind a street's wall therefore belongs to the
region at its **far** end, away from the wall, and the strip before a wall that stands in from its mouth
to the region at its near one. No alley or archway opens onto that strip, so what an alley's mouths
ask of a boundary segment is answered by its far end — and which end carries the wall is nudged at
generation so that matching an alley's other, real bordering street's ground keeps as many alleys as
possible from becoming crossings at all.

**A street's wall keeps off the ways in, the traffic lights and the trees** (`place_hard_on()`,
`game/crates/facts/src/plan/barriers.rs`).
Where a body of it at the mouth would stand before a house's door, over a fixture's foot (the main road's
light on a side street's first tile) or in a tree's pit, the whole wall stands the fewest tiles in from
the junction at which none does, the light or the tree before it. It goes at most three tiles in
(`WALL_MOST_TILES_IN`): farther in she does not see it from the far side of the junction. It
also stays two tiles short of the street's other end, and short of the first alley or archway that opens
onto the street, which a wall may not let her round. **Where none of those tiles is clear of all three, a
door is kept open before a light's foot is kept clear of, and a light before a tree's pit. A light the
wall then stands over is taken down for the day** (`RegionPlan::lights_taken_down()`; the city shows no head
and no post there). It is the light of the street the wall holds, which no car drives, so the signals
keep their times. A tree whose pit the wall does not keep off stays, in the wall. The power station's door, two
tiles in the middle of a street at least ten tiles long, is beyond the reach of a wall.

**A boundary segment's wall stands as three `roadblock` bodies across the street — sidewalk, road,
sidewalk — and posts four guards between them, never six.** *(2026-09-25, PLAYTEST-135, statement
8: "maybe four? one on each sidewalk. would that cover everything?")* The two sidewalk bodies keep
the row's own two guards, one on each side of the band; the road body between them posts none,
since a guard stands where she can walk up to it and the tarmac between the sidewalks is not that
ground (`LookSpec::guard_sides()`, `place_hard_on()`). **The road body is as long as its
road**, as a door's boom is (`Span::Road`), and 64px deep along the street on every width of
road, so it lies over no alley's mouth; its picture is drawn over its whole length. A sidewalk's body
is 64px long on the middle of its sidewalk, so what a wall leaves open is a seam beside it, half of
what the sidewalk is wider than 64px, too narrow for her. A crossing alley's own two mouth
bodies post one guard each rather than two — *(2026-09-25, the player: "one guard in alleys on
each end")* — on the side facing out of the alley, never the one that would stand inside an alley
walled at both ends where she can never reach (`alley_wall()`). Wall guards never chase, on a street or an alley alike — a wall body
is never `EventCatalogue::heated()` — so this is drawing only.

**The wall is the day's, not the absent streets'.** From `tuning::REGION_WALL_FIRST_DAY` every morning,
a boundary segment the day's `RouteTree` uses is a **door**, and
so is every crossing of the main road, whether or not the tree uses it; every other crossing is
**wall**, a crossing alley always, since no route goes through an alley, placed as hard seals of the roadblock row. Before that day nothing
is drawn at all — the partition exists from generation, but the milestone's own words are
"checkpoints in the later acts."

**The tree wins over the partition.** A region holding no calm area gets no doors off the main road
on every day its own boundary happens to be off the tree — which is every day unless the tree
genuinely has to cross it to reach calm ground elsewhere, and on that day the crossing is a door
regardless of what the region holds. A region edge may never affect a path is the stronger rule, so
nothing here may override what the tree already decided; there is no separate exemption for the
home region either; a door is a boundary crossing the tree uses, or a crossing of the main road,
and nothing else changes that. **A region the main road crosses into therefore always has a door**,
on the spine, which joins it to the regions beside it every day. For the route decision that is one
more crossing she may take, at its toll (the inspection at a gatehouse along the main road's
sidewalk, or the guard who steps out when she walks under the boom): it changes no route the tree
grew, and a region with no calm area is no more worth entering for it.

**The main road is never walled, and no gate holds its cars** (inbox #1186 in gentle-owl, the
player's words: no barricade on the main road, ever; a region line crossing it becomes a guardhouse;
its traffic always runs from the tunnel at its north end to the bridge at its south, unhindered).
Every crossing of a region boundary on the main road is a door on every day from
`tuning::REGION_WALL_FIRST_DAY`: a gatehouse on each sidewalk and a boom over the carriageway that is
up from the morning and never lowers, so the crowd never holds a car there
(`GateState::holds_cars()`, which the crowd reads of the day's gates: such a gate is never the crowd's). Her
side is every guardhouse's: a gatehouse takes her in along its sidewalk, and walking under the boom
sets the door's guard on her. **The door stands `CityMap::MAIN_ROAD_DOOR_INSET` (2) tiles in
from the junction**, so crossing the main road at a corner never takes her in (inbox #1186: "move it
in so she doesn't accidentally trigger it"); its three points are `CityMap::door_positions()`.
A through-alley opens on tiles 2-3 or 4-5 of the street beside it, so the body at an alley's mouth
beside a gatehouse stands a tile deeper (`alley_mouth_wall()`, `game/crates/facts/src/plan/barriers.rs`), whoever stands it: the
region wall or a seal. **Nothing else closes it on any ordinary day, from day 1** (the closures, seals and placed rows
are kept off it on days 1-8 as on days 9-14, since only the doors wait for the wall's first day): no
road closure is laid on the main road (the closure planner's candidate pool lacks its segments), a
seal never is (the seal planner), and `MainRoadOpen` (`game/crates/street-judge`) refuses any placed row that closes ground
and whose body reaches its carriageway. The escape is exempt: it seals the main road itself
(`DaySpec::seals_off_the_main_road()`) and plans no region wall.

**A door stands the same three-body geometry a wall would, passable instead of held.** A street
door gets a `checkpoint_hut` on each pavement lane and a `checkpoint_gate` over the road between
them, at the wall's own three positions (`StreetSpread::by_bands()`: one on the middle of each sidewalk and
one on the middle of the road, on a street of any width), except on the main road, where all three stand
`CityMap::MAIN_ROAD_DOOR_INSET` (2) tiles further in (`CityMap::door_positions()`). `stand_door()` (`walls.rs`) builds them
alongside the wall's own bodies, among the region plan's door plans (`RegionPlan::door_plans()`). The toll is paid at a gatehouse —
see docs/EVENTS.md, "Checkpoints" — and the gate never inspects her: lowered it is a wall across the
carriageway, and raised for a car it is ground she may walk under.

**A door keeps clear ground around itself, and nothing the day places may reach into it.**
`tuning::CHECKPOINT_EVENT_GAP` (176px) is measured from each door body, so it covers both sides of
the crossing at once — a door works in both directions and there are two release points. Inside it
no event may stand, no event's field may reach, and no mover's beat or run may pass: the distance
is taken to the nearest point of a candidate's whole route, and the candidate's own
`EventDef::field_reach()` is added to the gap, so a patrol that merely walks through it and a row
sitting outside it with a radius that crosses it are both refused. **Refused at placement, never
cleared away afterwards** — the day's rules refuse the candidate (`DoorClearance`, `game/crates/street-judge`) and
`Director`'s `due()` waits, the same way every closure in this city is checked before it is accepted. A row that can
find no ground outside every door simply is not placed that day, which is the failure direction
the scheduler already has everywhere else; measured over six seeds on days 7 and 11 it costs under
one percent of what a day places.

**The wall's own `roadblock` bodies get no gap**, and that is deliberate: a wall is structure, it
stands where the boundary is, and dropping one would open a street the partition means to hold. A
corner where a wall meets a door therefore still has barriers a step from the release point — what
stops them adding up is the field's one-barrier flag (`FieldSpec::as_one_barrier()`, asked as `counts_as_one_barrier()`) (docs/EVENTS.md, "Checkpoints"), which makes
the whole boundary kit charge as one source.

**The ground a door lets her out onto is survivable by construction, and a door is never refused
for it.** A door *is* a boundary crossing the tree uses, so refusing one turns it into a wall
across a street a route needs — the decree that a region edge may never affect a path is the
stronger rule, and what is refused instead is whatever would have made the far side lethal. Four
facts compose into the guarantee: she arrives at `tuning::CHAT_EXCITEMENT` and nothing else was
charged while she was inside; no catalogue field reaches inside the gap; the boundary's own
structures charge as one source, so the ceiling out there is a single structure's peak (the wall's
`roadblock` bands cost nothing, so it is a door's own); and
walking pays back `EXCITEMENT_DECAY_WALKING` times the ground. Walked through every door on sampled
days, both sides and across the pavement band, from the toll and on the worst ground in the city,
the meter stays under `METER_MAX`, and the same days planned without the gap break it. No test in
`game/` walks this.

## Block purposes

The street lattice is fixed for the run. What a block *is* is not.

Every block is generated with an **arc**: the ordered list of purposes it may pass through,
and for each one the earliest day it may be reached and what has to happen first. Planning
the arc up front is what makes the transitions coherent — a block never has to invent a
plausible next state at runtime — and it is what lets the generator check the *whole run*
in one place instead of leaving the scheduler to rescue each day.

| Purpose | Calm? | What it is |
| --- | --- | --- |
| `Park` | yes | Grass, trees, a playground. Contested calm: a day spoils it with events once she has settled there — fenced instead, at most once a run and only in act III or later — though never with its own free swings. |
| `Forest` | yes | Denser trees, darker floor, no playground. The quietest ground there is. |
| `QuietSquare` | yes | Paved, with a statue or a fountain at its centre. Calm without being green. |
| `Courtyard` | yes | A court cut inside a residential block, reached by an archway. Hidden calm. |
| `Residential` `Commercial` `Industrial` `Civic` | no | Built over: the ordinary city. |
| `Requisitioned` | **no** | Calm ground taken by the regime. The same ground, churned; no longer calm. |
| `BoardedUp` | no | A commercial block gone dark. Every window shuttered and unlit, every storefront shuttered — see "The city degrades". |
| `BurntOut` | no | A built block that burned and stayed burnt. |

**A quiet square has a statue or a fountain at its centre** (minty-hedgehog 11). The generator
raises one on every quiet square (`draw_the_monument()`, `game/crates/city-making/src/blocks.rs`), its footing the
middle two by two tiles of the lot (`MONUMENT_FOOTING_TILES`), whose shared corner is the lot's
centre on every lot a square has; which of the two is rolled from the city's seed on a stream of its
own, so a square keeps its monument every run of the seed. **Its footing is solid and she walks round
it**: the map records the footing's tiles with the precincts' posts (`CityDraft::index_posts()`), so
every reader that asks where she or a pursuer can stand or step, every flood and the spoilers a dawn
stands in a used calm area (`game/crates/dawn-phases/src/spoilers.rs`) see them as blocked, and the monument stands a body on them, the base's own ground circle of
`picture_names::MONUMENT_FOOTING_RADIUS` (26px), which covers the middle of each of the four tiles. What stands
above the base is drawn over her as she passes behind it: the prop sorts against her at the footing's
centre. **It is checked before it is accepted**: a footing that would touch the lot's edge ring, where
every way in arrives, or split the rest of the square into pieces is not raised. No route a day needs
runs across a square's middle, since the routes travel the lattice and a zone's absorbed streets are
absent from it. The monument stays when the square is requisitioned, standing on the churned ground,
since no purpose change moves a walkable tile. *Proposed, not asked for:* one per square at its
centre and which of the two by the seed (the entry's proposal), and the footing's size, its staying
through a requisition and the two drawings (the builder's picks), all open to the player's overturn.

A step is taken when its **cause** fires: `Scheduled` (the day arrived — requisitions and
boardings), `Fire` (something burned there), `Military` (the army came down this street), or
`Taken` (she reached the swing in day 12's park, whose arc alone carries this cause).
The event causes come from scars: the event manager (`game/crates/the-event-manager`) funnels every scar through one place, so a
fire cannot leave a shell without the block being given the chance to move. A cause that
arrives at a block whose arc is not waiting for it does nothing at all, which is what keeps
the city coherent — a fire in a park leaves a burnt shell and does not turn the park into a
burnt-out block.

**The one building the fire actually touched is shown burnt regardless of its block's own
purpose or arc.** `show_the_burnt()` (`game/crates/houses/src/houses.rs`) reads the `burnt_shell` scar's position, finds
the single house whose facade it stands against, and sets that one house's own
condition to burnt — the look `BurntOut` gives every building of a block (windows
black and broken under soot, the door boarded, the parapet charred, the wall drained to ash),
here for one frontage a scar names rather than for a block purpose an arc reached. It runs at
every dawn, after the block dressing, so the building is burnt from the morning after the fire
for the rest of the run. Day 8's task calls it once more, live, on a run with no such scar: the
task records one at a front the fire could have caught on and has that building burnt there and
then (`game/crates/resistance/src/tasks/burnt_door.rs`), so the building it sends her to is
burnt. `burning_building` only ever catches on a wall a house actually
draws (the row asks for `AT_THE_FRONT`, the frontage lane of a north sidewalk, and only where the
tile behind it is on the map), so there is always a real facade behind the scar to burn. Never the
power station's: its facade is drawn whole whatever its condition says, and its transformer yard
has no wall at all (`game/crates/street-judge/src/row_ground.rs` refuses that front to a row that burns). It burns on a
street the day keeps open for its engine ("The streets kept open for the fire's engine") wherever her way ahead holds one no
more than ten blocks further to walk to than the nearest front (`A_KEPT_STREET_WITHIN`, `game/crates/the-event-manager/src/sent_to_her/siting.rs`: past that she has mostly
parted from the branch it is on, and would never see it burn), and where it holds none, not first on
a street with too little road for the engine it calls, which stays on a road all the way
(`is_short_of_road()`, `game/crates/ports/src/shared.rs`): a pedestrian street, or a stretch a precinct's paving cuts off
at one end with less than 1372px of road (`ROOM_BUT_FOR_ITS_LENGTH` and the engine's own length) at the other. Such a front burns only
where a look at her way offers the fire no other within a block of it, and only where a road ends in
reach of it.

Causes fire during the day; the city presents the result the **next morning**.
`Today::repaint()` runs at the start of a day, so the fire burns today and the street is
ashes tomorrow.

**Day 12's park is the one block whose purpose is not its arc's for a day.** It is a park on its
day whatever its arc has reached (`BlockPlan::forced_open_day()`, `CityState::purpose_of()`), and when she
reaches its swing `CityState::take()` takes its `Requisitioned` step there and then, whatever the
step's own day or cause — a requisition scheduled for day 13 comes a day early. Park and
requisitioned park are the same walkable ground, so neither half moves a walkable tile.

**Two once-only happenings take a step early, and neither waits for the next morning.**
`CityState::advance_now()` takes the step a block's arc is waiting on today, and only if it becomes
the purpose asked for — when moves, never what. Day 11's market is a commercial block whose arc is
waiting to board up, boarded ahead of her and out of her sight, its buildings shuttered there and
then (`FrontOrder::PresentBlock`), except a building day 3's fire burned, which stays burnt. Day 12's park is taken the instant she reaches its swing, and the
police cordon it off (`ParkCordon`, `game/crates/the-cordon`): its ground stays grass, and its edge is taped a stretch at a
time from the side opposite the last gap until only that gap is open. The gap is checked before it
is accepted, as a closure is: of the edges whose outside ground still reaches home with the park
blocked under the day's obstruction, and stands clear of every body and field, a body counted as the whole circle
round it even where it is solid on a rectangle (`EventPlan::clearance()`), the one nearest
where she stood. The ground that check reads, walked from home with the park blocked, is swept at the dawn with the park shut (`KeptWalkField`, `game/crates/the-cordon/src/kept.rs`) and made over, as she nears the park, only where a unit's draw has shut more ground since, so the cordon's first tick finds it made unless the day's obstruction has changed since, when it is made again. It closes `CLOSING_SECONDS` (`game/crates/the-cordon/src/plan.rs`) after the touch, or later where the first
officer would come into her view too late for her to walk to it with
`WARNING` (there) to spare. A taped stretch is solid and obstructs its edge tiles; she
is shut in, which ends the day, if she is still inside when the last gap closes. **What is seen of the taping
decides none of it**: the officer drops a pole as he walks (`game/crates/the-cordon/src/strung.rs`), pulls the tape along behind him
(the ribbon, which stops nobody and sinks to the ground where somebody is about to cross it), and the stretch
is taut and solid from the tick his round has passed it (the tape). At the last gap each officer stops beside
it, `SHORT_OF_THE_GAP` before his last pole's place, so the way out between the two is free, while his
round runs on by the clock (`trail.rs`); once the gap is closed they come on, put down its middle pole and
leave one behind the other. The
tape stands for the rest of that day; no tile changes. `docs/NARRATIVE.md` says what each is; `ResistanceHappenings` is where they
live.

### What is fixed, and what is absolute

The `CityMap` is not immutable for the run, and the rule that replaces immutability is:

> The street lattice, the block boundaries, the carves and the building footprints are fixed
> for the run. What a block *is* may change, and only ever along the arc the generator
> planned for it.

The half that is absolute is that **no purpose change may move a walkable tile**.
Every block pushed to the end of its arc leaves the walkable set identical tile for tile. Nothing here can seal a street, open a
shortcut or invalidate a route the player learned on day 1. Per-day **closures** are the
one deliberate exception, and they are per-day, sealed at both ends and validated against
the route invariant before they are accepted — see "Road closures" above.

`validation_problems()` also guarantees that at least `MIN_CALM_BLOCKS_AT_END` blocks
stay calm for the whole run. A day can only be won on calm ground, so an arc set that requisitions
everything makes an unwinnable run rather than a hard one.

### Where the state lives

- `BlockPlan` — one block's arc. Fixed at generation, never mutated.
- `BlockLayout` — the carves (open rect, playground, square, alley, courtyard archways).
  Also fixed, which is why repainting a block on day 12 re-rolls nothing: the same court is
  a court on day 1 and churned mud on day 12, in the same place and the same size.
- `CityState` — run-scoped, held by the run's `AttemptSpendState` (`block_arcs()`). Only records how far along each arc the run has
  got. A day is therefore reconstructible from a seed, a day number and the causes fired.

## The city degrades

Block purposes tell the story of the run in the streets she can walk into or out of; the ground
under her feet tells the same story without a word. Cracked paving, litter, garbage sacks and
shuttered shopfronts read the same one curve, `tuning::degradation_for(day)` — zero through the
early days, rising from `tuning::DEGRADATION_FIRST_DAY` (day 5, one day into act II, so the ground
catches up with what the act already told her rather than turning on the same morning) to 1.0 on
the run's last day, the way the day's events rise. **None of it changes what a route
costs** — not a tile's type, not its cost, not the crowd's lanes — it is presentation, the same way
a closure is silent and a scar is a mark rather than an obstruction. One exception is stated below
rather than smuggled in.

- **Cracked ground.** `cracked()` (`game/crates/city-dressing/src/ground.rs`) gives a plain road, sidewalk or alley tile a crack level —
  hairline, cracked, or broken, two patterns each — from a fixed per-tile roll compared against
  the curve: a tile that has already crossed its own roll stays cracked, and the level worsens as
  the curve pushes further past it, so the same tile shows the same crack on the same day every
  time and the share of cracked ground only ever grows. **Pavement cracks before road** — a lower
  threshold, since she walks the pavement and looks at it while the carriageway is behind her — a
  kerb, a road line, a crossing and the main road stay whole. A crack lies on the floor under everything
  that is laid on it, so at a block's corner it ends under the lowered curb.
- **Loose litter.** Small ground decals — a newspaper, loose sheets, a cup, a can, a bottle, a shop's bag, a pizza box, an eaten apple —
  from the curve and a seeded roll, on pavements, alleys and
  squares, and at a curb or a wall's foot what the wind drifts together. Never on the road's own lanes and never inside a calm area, which falls out of the
  eligible ground rather than needing its own check: neither is either. They carry no body, no
  field and no place in the order of what stands by its feet — they are laid flat
  (`game/crates/street-things/src/litter.rs`), between the ground and the buildings, so they
  lie under everything the way a kerb or a centre line does, and she walks over them.
- **Garbage sacks.** Alleys carry sacks from the curve's own first day; building fronts from the day
  after, the day of the first chalk mark, a few at first and all of them a day later — the city's services failing in the back streets before they fail on the
  ones she actually shops on. **A place keeps its garbage and gathers more**: a tile's own roll says whether it has a
  single sack or a pile, and a pile is two sacks at first, a heap from `HEAP_DAY` (day 8) and for half of
  those on a sidewalk a large one from `LARGE_DAY` (day 12; `game/crates/city-dressing/src/sacks.rs`). Each leans on the wall behind it.
  **None stands in anything the day puts down**: once the day is planned they are put out on ground that is free
  (`TakenGround`, `game/crates/city-dressing/src/taken.rs`, which asks the day's plans, the street's fixtures, the houses' ways in and what shuts a street, its barriers and the road dug up; somebody who stands and waits with no
  body, the robber in an alley, has his ground too, and only the mouse is left its garbage), further along the same wall where
  their own place is taken, and what a unit puts down as she walks they make way for while it is out of her sight. **No sack's
  or heap's picture lies over a chalk mark**, asked of every tile one may stand on (`ChalkMarks`), nor reaches a sheet on the wall
  behind it. **A sack
  and a small heap have no body, and she walks over them; the large heap, as high as her shoulder, stops her**, on the ground
  its sacks and chair cover and on to the wall (`Placed`'s `body()` in `sacks.rs`), and it is on the map's record of solid bodies
  like whatever the day stands, so the crowd, whoever chases her, the red arrow and a task's place go by it. So more keeps it
  off a place (`TakenGround::lets_a_body_stand()`): the way past it, from its front to the curb and two tiles past either end,
  is free of whoever stands there, nobody's beat goes over it, a fixture leaves the way it leaves past any body of the day,
  and no sheet she can tear hangs behind it. It looks for a place further along its wall than a sack does, and is a small
  heap where it finds none. While the day runs none comes to stand anywhere, and one in the way of what is put down is a small
  one from then on. No heap keeps the guard of day 13's task from a place (`Mover::put_down()`); the ways to the day's
  roadblocks go round the heaps, so he may wait at another place than he would with no garbage about.
  The mouse in the alley (`alley_mouse`) prefers a tile beside
  a pile, as extra copies in the scheduler's own candidate roll rather than as a new placement rule.
- **The storefronts shutter.** A `BoardedUp` block's shops are boarded up under their signs, its doors under boards (`city_kit::boarded_door()`), and
  every window above is boarded or broken, with nobody behind it: services gone the same day the block itself went dark.
  Short of a block actually boarding, a share of ordinary `Commercial` ground floors is shut behind its shutters too
  as the curve rises past each shop's own fixed roll, which is the city thinning out ahead of any
  one block's arc reaching `BoardedUp`, and a few windows of any house go the same way (`House::window_look()`).
  A door never moves; only what stands either side of it does.

## Life on the streets

The city carries its own traffic: several hundred people on the pavements and several dozen
cars on the roads, as real agents rather than a noise number. They are the reason a street
is loud, and the reason a park is quiet.

- **Lane-following, not pathfinding.** An agent belongs to one lane of one corridor,
  advances along it and steers toward the lane's centre. Walkers turn at junctions and keep
  to the pavement they are already on; cars drive straight and are recycled at the map edge.
  The population is fixed for the day, so the streets never quietly empty out over
  five minutes. About one car in ten (`TAXI_ONE_IN`, `game/crates/figures/src/car_look.rs`) is a taxi, a yellow car that
  drives, strikes and honks as every car does, and is decided afresh each time the traffic
  brings a car in ("The taxi" in GRAPHICS.md).
- **Nobody who stands is a statue** (inbox #2418 in speckled-marmot). A walker stands while they let her
  or an event's figure by, while something holds their way, in the line at a checkpoint hut and at a
  curb while they let a car by or the main road's light for people on foot is red (below); standing, they breathe, shift their weight and turn their head
  by waits of their own (`StandingMotion`), which nothing in play sets off.
- **Some of the crowd wait at the main road's red light** (inbox #2693 in azure-sparrow), so that she learns from
  them that it is red. Who does is a walker's nature, read off its seed (`tuning::CROWD_WAITS_AT_RED`): they
  stand at the curb facing the road and go when it turns green, at every red. **The others go over on red when no car
  would hit them**: one is over the road before a car that comes could be at the crosswalk, or lets it
  by first, and stands at the curb until then.
- **Nobody of the crowd is driven through at a crosswalk** (inbox #2752 in calm-gecko): its cars and its people look at each other.
  **Where no light decides, whoever is on foot goes first.** He looks before the first step onto any road (`GapInTheTraffic`):
  a car that can still stop calmly before the junction holds him up as little as one that stands there, since it stops for
  whoever is on the road (`PeopleOnTheRoad`), so the ones at a curb go over together; one that comes too fast for that he lets
  by. **A car that has stood `crowd_numbers::STANDS_FOR_PEOPLE` (4 s) has its turn**: whoever comes to the curb after it
  lets it go, and it goes before the cars that cross its way. So neither stands for good. A car waits only for who is on the
  road, never for who stands at a curb, and he only for a car, so the two never wait for each other. Beside the main road the
  light says whose turn it is for the side street's crosswalks too: on its cars' green people go in a gap. With somebody on the
  road there no car is put down in that junction.
- **He keeps his line and his pace from the first step until he is over**, and goes round nobody on the road, since the gap was
  looked for with both. **Who stands has a place** (`Curbs`, `game/crates/crowd/src/walkers/curbs.rs`): one in each lane of the sidewalk at the curb, one
  behind each of them, and any more behind the corner, so the middle of the sidewalk stays free toward the crosswalk.
  Those at the corner stand between the lines the crossed street's own sidewalk is walked on, halfway from its curb lane to its middle and from its
  middle to its wall lane, so whoever walks along it passes them in his lane and she passes them down its middle. For her, along
  that street, they stand clear of her line, a step back from the curb or nearer it, and
  come back to their places; for her on her way to the curb they step to the side; never onto the road. With the lights dark nobody waits for one, and
  over the main road they go in a gap, its cars having the right there as they have it against her; after 5 s of standing they are let over.
- **Density is per corridor, not uniform.** Each corridor has a busyness seeded from the
  *city*, so the busy streets are the same streets every morning and learning the quiet ones
  is worth something. The arterial is much the busiest, and it is the same arterial the
  event scheduler uses.
- **And it is per kind, because the two populations do not want the same streets.** A precinct
  corridor is the busiest **pavement** in the city and keeps its ordinary weight of cars, which
  divert at the bollards — the three blocks are closed to them and the eight either side are not.
  Because the crowd is a box around the player, "the busiest corridor" delivers its people to
  wherever on it she is standing.
- **A precinct carries more of the day than a length of ordinary pavement.** Its tiles are offered
  to the event scheduler `PRECINCT_WEIGHT` times over (`game/crates/street-judge/src/row_ground.rs`), which is a retail street said as a
  weighting rather than as a new placement rule.
- **The road has a capacity**, which is what junction control gives it: without a box to wait in,
  two cars on crossing arms drive through each other and the network's throughput is unbounded. So
  the car population (`CROWD_CARS_PER_ACT`) is smaller than an uncontrolled network would want — a
  car waiting at a light beside you is louder for longer than one going past, and a population set
  before the box was rationed puts the arterial's noise over what it may be: one walk across it is to cost less than
  half the meter (`game/crates/crowd/src/keeper/tests/loudness.rs`). **The honest answer to *"the main road is too
  quiet"* has twice been something other than more cars.**
- **Density is per act.** The crowd thins as the occupation settles in: act III's streets
  are close to deserted, which makes the city *easier*. See docs/NARRATIVE.md.
- **Nobody walks through a park.** The crowd lives on the street lattice only, which is the
  structural half of a park being quiet: no crowd walks it, and the middle of every park is out of earshot.
- **A park's benches stand by its paths and its trees in groups** (inbox #2672 in round-heron; `ParkFurniture`, which
  `CityMap::park_furniture()` holds one of for each park): each bench has its front to a path, the open place or the playground, one
  of them at a small playground and up to three round a large one, where there is room; three in a park of one block, up to twelve in a larger one. A bench is solid
  as wide as it stands, with her way free round it (`ParkLayout::HER_WAY`, her 28 px width and 4 px more: a lane
  of exactly her width holds her).
- **A park's playground has a soft rubber floor and modelled pieces** (inbox #2736; `Playground`): swings, a slide, a seesaw and a
  sandbox in a large one, the swings alone in a small one. **Each stops her on the ground its model covers**
  (`park_things::FEET`), and between any two of them, and between them and whatever else is solid in the park, she has her way with
  the stroller. No piece stands in the crowd's way, since nobody of it walks through a park. A lamp stands beside the gravel that
  leads to the floor.
- **A park has a fountain, a statue, a round flower bed or nothing in its middle**, where its paths meet
  (`ParkLayout::middle()`: two parks of five have a fountain, one a statue, one a bed and one nothing), and the first
  benches stand round it and face it. **Lamps, trash cans and flower beds stand beside the paths and never on one**: a lamp 6 px
  off, just inside a way in, by the open place and in a large park all along, any two 190 px apart or more, so that a park of one
  block has one or two (one nearer its edge, 10 px in, where no other place is left) and one of four blocks six or seven; a trash can, the streets' own and nearly empty, at the end of every
  second bench; a bed 8 px off, one for each block's worth of ground and four at the most. **What stands in the middle, the
  trash cans and the beds stop her as the benches do**, each as wide as its foot, with her way free past every one of them, a
  can and its bench being one thing to walk round; a lamp stops nobody. The fountain runs while it is near the view
  (`FountainWater`). **A park's lamps are lit by the street lamps' own switch** (`street_lamps_strength()`, "A street lamp stands at one
  corner" below): from half the day's light on, softly, with the same light on the ground, round the foot, and dark with the
  power off. **Whoever chases her comes round a fountain, a statue and a slide** (`record_the_monuments()` puts them on the map's
  record of solid bodies once the day is planned), and one who waits across from her does not see her past it, as past those of a
  quiet square; over a bench, a can, a bed and a tree's trunk he runs, and between the legs of the swings.
- **A park's tree stops her at its trunk and nowhere else** (inbox #2846 in gentle-sparrow): its body is an oval as large as
  its model's trunk and roots where they come out of the ground (`park_things::FEET`, 9 by 6 px for a birch and 23 by 14 for an oak), so
  she walks round the trunk and under the crown. **A tree whose trunk would leave less than her way to another trunk or to anything
  else solid is not planted there**; to the park's edge it may leave less, since the sidewalk goes on there. Day 12's officers and the
  people they send out walk round a trunk; whoever chases her runs over it as over a bench, since what keeps a chaser off is kept in
  whole tiles, and a tile shut for a trunk far smaller than it would hold him off ground that looks open. The trees of squares,
  courtyards, woods and streets have no body.
- **Whatever a day stands in a park she used keeps her way free past all of that
  too, and stands where no tree, fountain or statue hides it** (`ParkGround`, `game/crates/street-judge`, asked by the units' draw and by the spoilers alike), since trees
  make an event harder to spot (PLAYTEST-58); where the trees hide all the ground a spoiler could have, it stands on the tile
  they hide least. She herself, a child or a dog can still stand behind a crown and not be seen.
  The trees, ten a block's worth of ground at the most, hide no path, nothing that stands beside one, no playground and not the open lawn, the widest round
  of grass, where the squirrels are.
- **A park has its people all the same, and they make no sound** (inbox #2077 in dappled-otter).
  Every park the day leaves open holds a handful of figures, seated on its benches, standing beside a path,
  the open place or the playground, and children in its sandbox and at its swings (`ParkPeople`, `game/crates/park-people`): `ADULTS_PER_BLOCK`
  grown-ups for each block's worth (120 tiles) of its open ground, 3 in a one-block park and 20 in a
  four-block one, whose lot takes in the streets it absorbs, as many as have a reason to stand clear of its trees, and
  two children at the swings of every playground, one swinging and one pushing, and `CHILDREN` in a sandbox, one more in half of them, placed from the city seed as its trees are, so a park holds the same
  people on a retry and every morning, but for a morning when the squirrels keep some of its ground: somebody
  stands elsewhere then, most of the other grown-ups keep their places and coats but may have another head, and
  a child whose place they keep is not there, at the swings neither of the two. Each has a small motion by a clock of their own, a blink or a breath
  (`ParkPersonClock`), that nothing in play sets off. They have no body, no field and no noise, and none is a
  crowd agent, so the park keeps its quiet: the noise floor is the crowd's sum and they are not in
  it. They stand once the day's plan is made and before her first frame
  (`ParkPeople::dress()`, asked as the day begins): none in a park the dawn spoils, whose
  spoilers are what it is busy with today, none in the park this run fences, and none on the
  escape's walk, which has nobody on its streets. Nothing takes them away during the day but day
  12's cordon, which walks the swing park's people out (`ParkCordon`, `game/crates/the-cordon`).

- **A car leaves the city by the bridge and the tunnel, and nowhere else — and the same is true of
  arriving.** This is *"nothing vanishes while you are looking at it"* — the rule written for
  events — arriving at the crowd, which does not otherwise need it: a recycle happens at the edge
  of a box nowhere near anything she can see, and the three holes in the boundary are exactly where
  that is not true. **The two ends of a journey answer differently, on purpose.** A car on the
  spine heading north goes out of existence once its whole body is inside the tunnel's dark
  (`TUNNEL_ROOM`, `game/crates/crowd/src/cars/car/entry.rs`), heading south it stays on the deck (`BRIDGE_RUN`), and
  everybody else keeps a tile — `has_left_the_map()` — because a departure happens
  off-screen almost always, and a tile of slack there is never seen. A fresh arrival is not: it can be the
  very first frame on screen, at the plain boundary itself, if she is standing there. So
  `entry_room()` grants an ordinary walker or car **no** room past the true edge at all —
  only a car on the spine keeps room, and it is put out of sight: in the tunnel's dark and under
  its roof, or on the deck beyond the camera's reach (`hidden_entry()`) — and the roll that picks where a recycle lands is
  kept inside that room from the start rather than rolled the full entry band and rejected
  afterwards, so nobody appears standing on the mountain, the forest or the water and walks in.
  **No room past the edge is not the same guarantee as room for the picture on the near side of
  it.** A centre sitting exactly on the line is legal by that check alone while the drawn body still
  reaches past it — a walker's own picture rises the whole of its height to the north of its centre
  and a striding shoe at most to the south. `picture_reach()` (from the look's
  `crowd_picture_clearance()`) says how far this kind's own picture reaches past its coordinate (a car's from the
  real picture sizes and its look's anchor arithmetic, a walker's as its `HEIGHT` and
  `HALF_WIDTH` in `game/crates/crowd/src/walkers/walker.rs`),
  and `has_room_for_its_picture()`, the final placement clamp, and the morning's own placing all ask for that
  much room before accepting a spot, wherever `entry_room()` grants nothing past the edge.
  **And the same room is what lets a car arrive by the tunnel or the bridge.** The crowd's box is
  clamped to the map, so beside the tunnel the band a southbound spine car enters through is the
  stretch past the north edge, and `has_room_for_its_picture()` accepts a band that reaches that
  far only for the agent `entry_room()` already grants it. Refusing it for everybody would make the
  traffic through both holes one-way — cars that only ever leave. At each end of the main road cars both come and
  leave past the edge, and at a plain edge nobody is ever off the map
  (`game/crates/crowd/src/keeper/tests/edges.rs`).

- **And nobody walks into a cul-de-sac's wall.** The crowd is the one thing that travels the
  lattice without asking `blocked_segments()`, and it does not need to — a dead end is a street
  with its far end built over, so the *tiles* say so. What it has to do is **look** at them, tile
  by tile, cached per tile. **A single probe fired some distance ahead is the trap**: it answers
  *is there something coming up* and looks straight past a two-tile wall into the open road behind
  it, so an agent entering the street from the junction beside the wall never sees it. Walking the
  tiles is also *cheaper* than the probe, because an agent covers a tile in about twenty frames.
  Measured with the probe: **eight agents inside a wall at once, and something in one on 87% of
  frames**; walking the tiles leaves none. It shows only with the crowd's field stood at a dead end.

- **And the same predicate covers a hard seal, a region wall and a soft seal.** `Today::held_streets()`
  (the day's no-catalogue-row ground, and why each segment is held) and `Today::soft_sealed_tiles()` (a soft seal's
  own pavement tiles, kept apart because its carriageway is not held) are what each kind's
  `cannot_go_on()` asks alongside a closure: a hard seal or a
  wall shuts the whole street to both walkers and cars, a soft seal shuts only the pavements so a car still crosses it, and a region
  door is carved out of the held check for everybody the door means to let through — a car brakes
  and queues for the gate the way it does at a light, and so does a walker unless its own answer at
  a door is to turn back, in which case it gets no carve-out and the door reads to it exactly like
  the wall either side of it. A walker that does cross is held at the gatehouse on its own sidewalk,
  which is `hold_walkers_at_doors()` (`game/crates/crowd/src/keeper.rs`) and the door holds rather than anything the tile map
  says: the gatehouse's own ground point, one body inside at a time, and the line waiting behind it.

- **And an about-face commits to its new heading for a stride.** The decision to turn round is
  re-taken from scratch on the very next frame, so a body with a seal at each end of the ground it
  is on would otherwise reverse on *every* frame — at sixty frames a second that is not pacing, it
  is a body facing two ways at once. A stride is each kind's own: a walker's is
  about 35px (`STRIDE`, `walkers/walker.rs`), and a car's is its own length, so the commitment is about half a
  second on foot and a third of one on the road. While it is being walked off the agent keeps going
  the way it turned, and the step that would carry it into the seal is refused the way any illegal
  step is.

- **And no car is put somewhere it could never leave.** A junction whose every arm is held for
  the day is a **pocket**: carriageway with no street out of it. `CrowdPockets` floods the
  carriageway once per day from the same `Today::held_streets()` the crowd already reads, and labels every
  connected piece that reaches at most one junction. A car's placement — the morning's and every
  recycle after it — refuses a spot inside one the way it refuses a spot with no room, because a
  car cannot turn round against a barrier and one stopped nose-on holds its queue. **A walker has
  no pocket.** It turns in a stride wherever it meets a barrier, so closed-off ground carries
  walkers like any street: they walk each stub to the barrier on its end and come back, and a
  closed street reads as closed by its barriers and its missing traffic, not by missing people.

- **And whoever is sealed in leaves, at the first moment nobody is watching.** A seal that goes up
  under somebody already standing there is the one case a placement cannot prevent, so an agent in a
  pocket, which is only ever a car, is recycled like anybody who has left the field — but only
  once it is more than
  `OUT_OF_SIGHT` and half a car's length from the camera, which is *nothing vanishes while you are looking at it* again. In
  view it stands exactly where the seal caught it — no step, no steering, no turn — so a sealed
  crossing holds a car or two standing rather than shunting between its seals. The distance
  is measured from `CrowdField::center()`, which is the player, and the field's own edge is
  twice as far out — so this and the recycle of a car a body is put down on near her (day 13's
  swapped roadblock, an added mast, a place put on her route, a siting moved;
  `recycle_cars_on()`, docs/MECHANICS.md) are the only recycles that can happen somewhere she
  could have been standing. A unit's draw lands out by the field's edge and asks `OUT_OF_SIGHT` all
  the same.

- **Bodies are solid, and cars are lethal.** Walking into somebody displaces you both and startles
  them; stepping into the carriageway in front of a moving car ends the day; traffic gives way at a
  zebra somebody wants to cross at. **A contact deflects rather than blocking** — the separation is
  resolved positionally, so nothing can ever be walked into and stuck on, because stopping her dead
  in a crowd would fight the one verb the game has. See docs/MECHANICS.md, "The street has
  physics", for the geometry and the traffic fairness contract.

## Traffic signals

Every junction the spine passes through is signalled, and no other one is: one column of the
lattice, and every crossing of the main road.
`TrafficSignals` owns the phase; the root (`game/crates/the-game`) owns the object, the heads that show it are
drawn from it, and the crowd (`game/crates/crowd`) advances the clock, because that is what a rig steps.

**A signal is a timing problem where a zebra is a gap-hunting one.** An ordinary crossing is a
negotiation with a driver who can see you and gets better the longer you look; a signalled one is
a wait with a known end. Having both is what makes *which street* worth asking about.

**And the two look different.** A zebra says *the traffic gives way to you* and the spine's traffic
does not — so painting one there makes the opposite promise at every junction of the one street
where believing it ends the day. **The paint belongs to the junction, not the arm**: one light
governs every crossing where the spine meets a side street, so all four — the two across the
spine's own carriageway and the two across the side street's — are dotted lines marking the
pedestrian safe zone, not only the pair that happens to cross the wider road.

**The tile type is the same on both, and that is the point.** Painting the crossing away entirely
would leave a walker crossing a side street standing on open carriageway, and the one thing a zebra
is for is saying where a person on a road is meant to be. So what differs is the picture, in
`add_crossing()` (`game/crates/atlas-and-ground/src/paving.rs`), and nothing that reads `Crossing` has to know — except the trace,
which must not say *"at a zebra"* on a street that has none.

- **The cycle is derived, not authored.** It is `2 × SIGNAL_PROGRESSION_BLOCKS` junction-to-junction
  travelling times. Without a progression, two thirds of the traffic stands still — measured.
- **The wave runs one way, and it cannot run two.** A car going with it holds its phase at
  every junction; a car going against it advances two travel times per junction and meets a green
  at chance. Measured on the wave alone: **93% green with it, 51% against**. It is not fixable —
  a two-way wave needs a 7.1s cycle and the side green plus its two ambers of 2.4 s is 9.8s — and the
  asymmetric offset beats every symmetric one on average. `tuning::SIGNAL_PROGRESSION_BLOCKS`
  carries the derivation; it is checked by walking a car down the platoon rather than
  restating the arithmetic.
- **The side street's green is the fairness contract.** She crosses a main road while the main road
  is red, which is while the side street is green, so that green has to be longer than the walk
  across the carriageway with the doubled hard-fail margin.
- **The amber is a clearance period, not a warning.** The crossing arm stays red through it, and a
  car too close to stop is counted as already in the box. So it is worked out from the box
  (`tuning::signal_amber_seconds()`): as long as the slowest car takes to drive the last distance it can
  stop in, the box along the main road and the front half of its own body, the half that kills. That
  is 2.4 s on a box of 240px and 2.8 s on one of 288.
- **Up to four heads per junction, each beside the carriageway it stops**, and none where the city has no
  sidewalk under it. From directly above a head has
  no face to point with, so *where it stands* is what says which road it is talking about — and
  what you can see of it says the rest. The head facing down the screen is drawn face-on with its
  lamp, the two facing across it are drawn edge-on with the lamp as a cone under the visor, and the
  head north of the junction, which faces up the screen at the southbound traffic, shows its back
  and no lamp at all: the face-on head across the junction already carries that arm's whole
  message, and a lamp on a back plate would be a light shining out of the back of a box.
- **The clock restarts with the day.** Not because a signal is a property of a day, but because two
  attempts at the same day must find the same cars at the same lights. What is learnable is the
  pattern, not where the cycle happens to be.
- **With the power out the lights are dead, and the spine is crossed like a side street.** In the
  blackout (see "The power station") every head stands dark with no lamp lit and
  `TrafficSignals::is_signalled()` answers false, so the crowd's own box rule — nearest first, then
  right before left — decides a spine junction exactly as it decides a side street's, and nothing
  about the crowd's code changes. The spine's traffic still does not give way at its zebras, so the
  crossing is kept by the side street's contract, the painted carriageway and the horn — see
  docs/MECHANICS.md, "The traffic fairness contract". **The roads are harder that night on
  purpose.** *(The player, 2026-09-20: dead traffic lights are "part of the challenge of coming home
  after the sabotage".)* The dark spine
  carries its traffic as well as the lit one does.

## Junctions

A lane is a queue and a junction is a **box**, and the box is the half that is easy to leave out.
With only the queue modelled, two cars on crossing arms each read a clear lane ahead, both enter,
and the positional resolve then does the only thing it can — move a body. Measured that way over
ninety seconds of the arterial: **3,776 overlapping crossing-axis pairs, one in half of all frames,
the deepest 39 px into a 40 px footprint** — with every assertion about the traffic passing
throughout, because each car's own lane was legal.

`give_way_at_junctions()` (`game/crates/crowd/src/keeper.rs`) decides whose turn it is, once a frame, per junction:

- **Only crossing traffic conflicts.** Two cars meeting head-on are in different lanes and pass;
  holding them would stop the city for nothing.
- **A car that cannot stop is counted as already in the box** rather than asked to brake, so nobody
  is waved in on top of it. That is the zebra's commit rule applied to a box.
- **Nothing enters a box it cannot leave.** A car whose own queue has no room beyond the junction
  for the whole of it, its tail included, waits short of it. A car ahead that still rolls counts as
  room only as far as it goes in one headway or while it eases to a stand, whichever is less. Without
  this one rule a single backed-up queue takes the streets either side of it with it. **A car that
  re-enters the crowd is asked the same**: it is not put into a box behind a queue, nor across a car
  the box has just been given to, but comes in where it can still stop at the line, and never
  further on than where it was first put, out of her view at the edge of the crowd's field. **A car
  that turns in the box is not**: it is asked for room where its turn ends, inside the box, so one that
  turns into a full street stands in the box until the queue there moves.
- **Of the cars that can go, nearest first, then right before left.** Distance alone leaves a
  symmetric arrival undecided; right-before-left alone deadlocks four cars in a ring. In that order
  there is at most one winner per box per frame, and a light overrides the whole negotiation where
  there is one. A car waiting at its line for room beyond the box is no winner, and neither is one that waits
  for her at a crosswalk, before the junction or past it, so the crossing street does not wait for it.

A collision stays possible because the commit rule is deliberate, and when it happens it
**startles the cars it happened to** — loud where it happened, composing by addition like every
other body. It is not a catalogue row: an event nobody meets in a run is a silhouette and a
fairness contract spent on decoration.

## The streets point the way on days 1 and 2

**Nothing that stands only on a tutorial day tells her where the park is** (inbox #1840 in
merry-wombat, inbox #1841 in merry-wombat): day 1 teaches finding a park with what is there every day, and the city laid round the
tutorial's ground ("The tutorial's ground") does the pointing. No sign stands at a junction, and the
kerb tint is drawn on day 1 as on every day, for now
(inbox #1953 in misty-panda: keep it on all days, and remove it later if the tutorial comes to teach the way without it), on the four lesson streets (day 2's five: the same four and the leg) and the boxes up to the one on the park's corner, never the park's
street, and on the streets of the day's other branches.

- **From her door** on day 1 the opening shot shows the way once, from the park back to the doorstep
  ("The opening shot", `docs/MECHANICS.md`): day 2 plays none (inbox #1954 in cozy-squirrel). On every day she is
  put down just below her door facing south, the camera centred on her; on both days the game then walks
  her down onto the sidewalk and turns her to face along her street toward the route
  (`TutorialRoute::facing_from()`, the step out of the door in `game/crates/day-flow`) before the first press is hers.
- **From play's start** on day 1 the way-to-park bubble shows the park's sign with a straight blue arrow beside it
  for the route's next step, and on both days again when the park comes into view (`docs/EVENTS.md`, the thought
  bubble): day 2 shows none at its start and the sign alone when the park comes into view, since she walks a way she
  knows. In the first block she may go another way, and the wrong-way bubble offers the way back: it answers a step
  off the route, in the road or round a corner, and a walk along the route backwards.
- **From the second junction on, every side street is shut at its mouth** by what stands on both its
  sidewalks, in sight of the junction box ("Sealing the tree", on a tutorial day), so a step into a mouth meets its
  seal within a tile or two and the turn-back bubble names it. At the route's bend one street is open
  past the one she came by, so she reads that the only street open is the way: the reading every later
  day asks of her.

Both hold on every city: every side street past the first block carries its seal, wholly in the view the camera shows from
the junction box once she faces the street, and at the bend exactly one arm past the one she came by is open.

## The edge of the world

The lattice ends in T-junctions: the outermost corridor on each side is a whole street, and every
interior street runs into it and stops. What makes that legible is what is drawn beyond its far
pavement — without it the boundary reads as a road with a void along one side, and the map stops at
an invisible wall.

- **The border is the land, and each side says why the city ends.** South a sea wall a tile high,
  with a guard rail along its coping and lanterns standing in the rail's line, and then open water,
  no buildings; east
  and west a fence, then grass going into forest; north a low wall and the mountainside behind it. It is the land
  rather than a ring of frontages dressing the edge. `outside_the_map()` (`game/crates/atlas-and-ground/src/source.rs`) says what its
  ground is, outside the map, where no tile, route or event can reach. The rail and the lanterns
  (`game/crates/water-and-edge`, placed by `places.rs`) are the only objects on
  it: they stand on the coping in the bulkhead row with no body, so the walkable set is the same tile for tile and
  the boundary wall is still what stops her, now with a rail to show where it is. The rail runs past
  each end of the map as far as anything can be seen from her (`tuning::OUT_OF_SIGHT`) and stops only
  at the stone the bridge comes ashore on; a lantern stands opposite the axis of every street and the middle of every
  block. Water has its own surfaces, drawn from the harbor's live
  pictures (`Harbor`, `game/crates/paint/src/harbor.rs`) and absent from the static ground sheet and its regions; the bulkhead and bridge remain in the
  static ground, the bulkhead row being the opaque sea wall, and the water begins at its foot, on
  the row south of it, so it never meets the promenade.
- **A band runs the full width of the map, and there is nothing at a corner.** North and south own
  the corners outright, so the mountain and the water run the whole way across and the fence, grass
  and forest are what is left in between. **Giving a corner to whichever side it is further out of
  sounds reasonable and draws a diagonal**: the place where two distances are equal is a 45° line,
  which is not what a coastline or a mountain does. Deliberately no headland, no bay and no new
  terrain: the bulkhead's rail and lanterns run on across a southern corner with the rest of the
  band, and a developer's page that puts her down in a southern corner (`?at=x,y`) is how it is looked at.
- **The camera may see past the boundary.** The city camera has no limits and keeps her centered,
  so the land past the edge is painted for whatever view asks (ground residency follows the view);
  stopping the camera at the last walkable tile would make the edge look like a wall.
- **The spine leaves by a tunnel north and a bridge south**, so the city ends because the land does
  rather than because the map stops. They are lethal for the reason every stretch of carriageway is
  lethal; the danger needs nothing of its own. The two are not the same depth: the bridge carries
  the road as far as any view asks (drawn past `city_edge_sizes::BRIDGE_DECK_PX`, to which she and the cars go), and the tunnel
  carries it only as far as the portal's opening (`city_edge_sizes::DARK_FROM_PX`), fading to dark inside the mouth. The
  portal's upper part and the mountain over it lie over the traffic, so a leaving car is never seen on the rock, and so
  do the bridge's beams. **Each has its name on a plate**, NORTH TUNNEL over the arch and SOUTH BRIDGE on the first tower's
  upper beam, whose near side is the one she sees from the quay (inbox #2786 in velvet-sparrow). Their lanterns and the
  quay's burn when the street lamps do and lay the same light on the ground, the lamps inside the tunnel burn by day too,
  and in the escape all of them are dark with the power (PLAYTEST-119 17).
- **There is no east or west exit, and there is no east-west main road.** There is one main road
  and it runs north to south. A carriageway running out into a wood is a road to nowhere, and the
  corridor it would run on is an arterial in no other part of the game.

**No walkable tile moved.** The exits are the last stretch of the spine as it already was, which
she could already stand on and already be killed on. That matters because the walkable set is
asserted tile for tile across every seed and block arc, and because a route out of the city must
never count as a route to a calm area.

## Rendering (2.5D)

Top-down camera with a fake vertical extrusion:

- Ground is freeable nearby chunks (`game/crates/atlas-and-ground/src/region.rs`) drawn from the sheet put together from the baked `ground` page.
  `source.rs` there says what each cell is, `pieces.rs` which floor it is paved with, and `paving.rs` what lies on
  that floor and where: curbs, a road's line, crossings, a block's corners, covers and patches, cracks, an alley's
  gutter, her steps and a park's paths, worked out in px of the street's section for a whole junction, street beside a
  block, alley or park, of which each tile draws the part over it. So the ground is the same on streets of any width.
  Where a park's paths run is asked of its layout (`CityMap::park_layout()`), which was worked out before anything stood in it.
  Grass clump arrangements vary by city seed and cell coordinates; the source IDs, tile types and walkable
  geometry stay fixed. The pictures are `docs/GRAPHICS.md`'s, "The modelled ground".
- Scenery residency follows the full camera view plus an offscreen preparation margin. A wider
  retention margin preserves loaded chunks on reversals; absent chunks in that band stay absent.
  Ground, shadows, decals and water give up their drawing of distant ground. Building identities,
  collisions, frontage facts, the complete map and offscreen gameplay remain live; window and
  roof preparation returns from fixed seeds and current day, poster and blackout state. Camera
  relocation prepares the destination synchronously before it is revealed.
- Buildings fill their lot: the front wall takes the southern `height` px and the
  roof takes the rest. Fitting the mass inside the lot is what keeps extrusions off the
  street; the one thing drawn past it is the roof's far edge, over a sidewalk (the next bullet). A taller building therefore shows more wall and less roof, which is what an oblique
  view of a taller building should look like. **The collision body follows the lot with one
  exception**: its own north edge — the top of the wall in this projection — sits
  `NORTH_EDGE_INSET` (6px; `game/crates/houses/src/house.rs`) south of the lot's own north edge, so she can step a little
  way into it rather than stop a tile short. The south edge is untouched.
- **A roof reaches a little over the sidewalk behind its building**, by 16 px unless the city's sizes say another
  (`CitySizes::roof_reach()`), so
  whoever walks at that sidewalk's south edge is partly behind it *(inbox #2507 in olive-hawk: "can we also have
  the roof of buildings go over the sidewalk a bit so someone walking at the south end is partially behind the
  roof"; the 16 px are the player's, inbox #2520)*. **Only the picture reaches**: where she can
  walk, where anything stands and the shadows on the ground are what they are without it. `put_up()` asks the
  lattice for it, in one place, and gives each house how far each column of its roof reaches
  (`reach_over_the_sidewalk()`, `game/crates/houses/src/put_up.rs`):
  - **Over a sidewalk**, a precinct's paving included, wherever one lies behind the whole of a column. Side by
    side roofs along one street so end in one line, a wall that shuts a street's near end among them.
  - **Over nothing else.** Over an alley, a courtyard, a square, a park, another building and the map's edge the
    roof ends with its lot, closed by its side lip where a column beside it reaches. An alley is the narrow
    ground the chalk marks and the mice are on, and is seen whole.
  - **A wall that shuts a street with the road behind it reaches nowhere**, the two sidewalks beside that
    road included, so its roof ends in one straight line across the street.
  - **The parapet goes with the edge**: the north lip is drawn at the end of the reach. What stands on the roof
    stays on its cell, since equipment moved up with the edge would rise farther over the sidewalk and hide more
    of who walks there. The shade goes with the edge as "What stands on a roof casts its shadow there too" says.
- **Building heights are whole floors, a floor being two tiles** (64 px, 3.6 m). A district rolls how many a house has
  (`floors_of()`, `game/crates/houses/src/put_up.rs`): one to three for every house and public building *(inbox #2568 in frosty-elk: "I think one to three
  floors are okay. four might be too much")*, five or six for the big building, which is what a player navigates by. The
  lot's depth takes floors from it: at least three rows are left for the roof (`LEAST_ROOF_ROWS`), and never less
  than one floor stands, so a lot of four rows, the fewest
  there are ("Carving is rect subtraction", above), has two of each. The home block's own heights ("The home", above) are
  fixed, not rolled.
- Roofs are assembled from 32px tiles, a fill and edge overlays, and so is the power station's wall; the wall of every
  other house is its front ("A front is put together from parts", below). The fills are authored near-white and multiplied by the variant's colour, so the
  six roof colours still cost one asset each rather than six. Edges are overlays drawn on
  top, which is why a corner needs no dedicated corner tile — it takes two edge overlays
  and the parapet turns. A lot laid over a street (the power station's, an apartment complex's, a
  cul-de-sac's wall) is no whole number of 32 px, since a street's tiles are wider: its last column and
  its last row are drawn back to the lot's own edge, over part of the one before
  (`House::columns()`), and a column another building's roof covers only in part shows its wall, with
  windows only on the floors over that roof.
- **A roof carries furniture, seeded per building from its block's own starting purpose**
  (the house's `district`) — vents, installed HVAC and connected mounted duct networks on `Industrial`,
  skylights and service bulkheads on `Civic`, mostly water tanks with vents and bulkheads on
  `Residential` and `Commercial`.
  Every unit sits on an interior cell — never a cell a roof's own edge tiles already draw, which
  is the perimeter row and column and, on a roof extended over a covered front (below), the step
  where an extended column stands beside a shorter one — so nothing overhangs the silhouette, and
  how many a roof carries scales with how many interior cells it has. An extended roof carries
  furniture as the rest of it does, rolled from the same seed: each column's interior runs up to
  that column's own top, extension included, so a building whose own roof is too shallow for an
  interior cell carries units once its extension gives it one. A fixed seed gives the same roof
  on every run, and a building providing cover rolls its layout over its larger roof, so it is a
  different shuffle from the one it would have with nothing to cover. A duct network grows as a
  connected tree within eligible interior cells, reserving each cell before ordinary equipment.
  Its seeded length and branches vary with available space; at least one ordinary equipment roll
  remains, and roofs too small for a network retain compact furniture. The cells are listed row by
  row before the shuffle (`House::roof_interior()`), which is what keeps a roof with
  nothing to cover on the layout it has without any extension in the city: the shuffle permutes
  positions, so any other order moves its units. Every unit is a visual-only `Unit` (`game/crates/houses/src/roof_units.rs`)
  standing on its building, anchored at its bottom-center roof foot. Full-height art can therefore
  rise beyond its footprint and into the walkable row north of a lot, over whatever stands there,
  since the building sorts at the lot's south edge. The building lot remains the only
  collision body. A base wider than 32px is centered in two reserved horizontal roof cells so
  adjacent installed bases cannot interpenetrate; a compact condenser, pyramidal skylight or
  exhaust fan fits one cell. When a broad roll has no adjoining cell, its district's compact kind
  fills the same counted slot, so a narrow or shuffled roof keeps its ordinary-unit count. The
  furniture density remains unchanged, and reserved cells are visual placement facts rather than
  new obstacles. The industrial vent's
  housing remains stationary while a separate retained child alternates only its small rotor at
  the existing 1.4-second cadence; rebuilding or reentering the tree preserves its current phase.
- **A front is put together from parts, modelled bay by bay** (`game/crates/houses/src/front.rs`, from the table `city_kit`; `docs/GRAPHICS.md`,
  "The houses' fronts"). **A bay and a floor are two tiles each** (64 px): the city makes one `FrontGrid` and hands it to every
  building, and it is the one object that says how a front divides. A door, a shop, a portico and a fire escape stand
  only in whole bays none of whose tiles is covered (`House::bay_is_open()`), a window in a whole bay on a floor no other
  house's roof lies over (`House::wall_shows_at()`), and what a front leaves beside its whole bays is bare brick. The
  roof, and the tile of sidewalk a sheet is pasted from, stay in tiles.
  - **The bricks** are yellow, red or brown by the house, and hers are
    brown (`palette::building_wall()`, `her_wall()`). They are the one part that takes a color; the stone at the foot, the band at each
    floor's line, the rain pipes and the ledge under the roof are laid in their own.
  - **Every window is dealt its room by one object** (`game/crates/city-dressing/src/windows.rs`, from the tables `window_rooms` and `cooling_machines`). Homes over
    each other are laid out alike: a front is divided into kitchens and bathrooms a bay wide and living rooms and bedrooms two, from the
    ground to the roof, and on each floor a kitchen and a bathroom stay in their column four times in five, the others half the time
    (inbox #2619 in merry-alpaca). What does not stay is another room as wide, or curtains, a blind, shutters, flowers. A room of two
    windows shows both or neither, and they have one light. A house of four bays or more has two homes on a floor, one the other way
    round. No window looks like the one beside it or the one under it, and no room is seen twice on a floor, but cooling machines
    stand over each other (inbox #2616). Some houses have one upper floor on which a living room or bedroom has tall windows with
    small balconies. On a ground floor every window is behind bars, a machine behind its house's one kind of cage, a box, a black
    mesh or bulging bars, and a boarded window's boards hide its bars.
  - **The lights** come on by the day's clock: a few windows are lit in full day, more of them one after another until
    dusk (the day's `daylight`, `game/crates/paint/src/now.rs`). With the power out every window, door and shop is dark, hers among them
    (`is_powered` there; "yes all lights should go out", PLAYTEST-119).
  - **What moves behind the windows** (inbox #2687 in azure-sparrow): in some rooms a television's light, steam and
    a lid on the stove, a shadow on the shower's curtain, a cat, or curtains at an open sash, each a loop without a break, and in
    some a light that goes on or off by itself, two to six minutes apart (`room_moves`, `LightTurns`). The window deal picks them with the
    rooms, so a house is the same each day: one room with a loop to so many windows (`room_moves::WINDOWS_TO_A_ROOM`), on every
    floor, the ground floor behind its bars too, but never behind a fire escape's landing or in a public building's window that
    keeps to its opening (in heavy stone, beside a corner's or over the small horns), nor in the ground floor's window under
    either (under a landing its shade lies on the glass), nor in a tall window, and never two of a kind beside or over each other, not even in two
    houses wall to wall. Such a room may be another of its kind than it would be
    with nothing moving, a kitchen the one with the stove; how many kitchens a house has stays. A room with a loop is lit all day. The power station and the front yards beside her steps have no rooms.
    `game/crates/houses/src/rooms.rs` runs each such window in view, for at most `MOST_ROOMS` rooms with a loop at once. **Whatever else happens to the window wins**
    (`seen_moving_in()`): boards, broken panes, soot, dusk turning a light on; with the power out all are dark and still.
    Its time stands still in the pause and behind the title, and begins at another moment in each city, since
    the houses round her home are the same in every run.
  - **A shop takes two bays** and stands on every complete pair of a `Commercial` front. Each front samples the kinds of goods
    in seeded, shuffled groups, each once before any repeats, and keeps its order for the run; it is under an awning or under a
    board with lamps, and shut or boarded up as the city degrades.
  - **A public building wears one of seven fronts** (`Look`, `game/crates/houses/src/stone.rs`), and no two of a city are alike to whoever stands
    before them, by the carving over the portico or by the entrance (`are_alike()`, `game/crates/houses/src/stone.rs`): the city deals each a look the fewest are
    like so far (`dealt()`, handed over by `House::wear()`). What is rolled within a look is the building's own.
    - **Four have a portico** over two bays, with no window on the floor its gable reaches into, where a relief is carved: no wall over
      a portico is bare (inbox #2674). One has that alone, under any of the three reliefs. The others are the carved sets: the ox's skull
      with giant heads on piers beside it; an eagle, with a notched edge round the whole roof and crouched eagles on it that look
      outward; and a lion between wreaths, with lions along the ledge.
    - **Three have an entrance of stone** that joins the window over it, in the portico's place: under a broken pediment with a vase, framed by
      columns, or a woman's face with a balcony over it. Four in five of them have smooth stone on the ground floor, a few of three
      floors on two (inbox #2650: "typically goes only one floor"), with a cornice or a balustrade where the brick begins. Some have stones at the
      corners, stone round their windows, and a relief: horns of plenty over a window and never over the way in (inbox #2649), or a
      winged figure.
    - **A window in heavy stone, or beside a corner's, keeps to its opening**: no flowers, machine, balcony or boards. It breaks as others do, and
      when the house burns it burns in loops of its own, as an entrance's doorway does, and the stone stays whole.
    - **Where a front does not fit it is not dealt** (`fits()` in `stone.rs`): an entrance needs two floors, the notched edge a roof that ends at
      one height all round. A big building over two blocks is no public building and wears a house's front, and the power station has one of its own.
    - **Between two teeth of the notched edge one sees the ground behind the house.** Over a sidewalk the teeth end where another roof
      does, so the roof ends 8 px earlier (`city_kit::NOTCHES_OVER_THE_ROOF`); over a road or any other ground the roof ends with its lot, as
      another does, and the teeth stand those 8 px past it, since no ground is drawn under a building.
  - **One house in three or so carries a fire escape** (`FIRE_ESCAPES`), on a `Residential` front of two floors or more: over two bays, a landing on
    every floor line over the ground floor, each with its flight, and none goes on to the roof. The lowest
    ends over the sidewalk with its ladder drawn up, and nothing comes down to it. A landing has a flower pot by its own roll. A wide front may carry a second, a
    bay or more away. Her own building has none, since she has a stair inside. Behind one no window has flowers or a cooling machine, nor
    is it a tall one: whoever steps out needs the room.
  - **A wall that faces an alley or a courtyard's passage is no front** (`Covers`'s `alley`, `game/crates/houses/src/house.rs`; inbox #2699: "alleyways
    wouldn't have doors... or windows?"). Its ground floor is plain bricks with their stone foot and the rain pipes: no door, window,
    shop, portico or poster. `put_up()` asks the map for the tile before each column and hands the answer over with the covered
    columns, and one question takes both for every part (`House::bay_is_open()`), bay by bay, so a wall partly at an alley and partly at
    a street is plain along the alley alone. A wall on the court itself is a front, like one on a street. From the first floor over the ground up
    a plain wall has plain windows, with no flowers and no balcony, and a fire escape may hang there. Upper windows, and a court's
    walls as fronts, are picks open to the player's overturn.
  - **Every front with no other way in has one door** (`House::entrance_door_bay()`): every `Residential` and `Industrial`
    front with a bay in the open and at no alley, of one floor as of three, a workshop's of steel, and a `Commercial` one with a single open bay. A shop
    is a commercial front's way in and the portico a public building's; a commercial front of two floors or more with an odd bay has
    a house's door in it, to the homes over the shops. Her block has her own door, and the power station draws
    its own. The door keeps off the corners where there is a choice, and may stand under a fire escape's landing. A house whose only
    wall in view is at an alley shows none, its door being on the side toward its street.
  - **Every bay of a front with nothing else in it has its window**, and none gives way to the posters *(the player: "all the windows
    stay and posters only go in the gaps", inbox #2651 in crisp-panda)*.
- **A column with another building directly south of it has no ground floor** — no shop, blank
  wall, door, portico or fire escape — since every rule above only ever describes ground
  she can actually stand on. The building standing there instead draws its own roof up that wall, in its
  own colour, **as far as its own house is high, a floor for each floor** (`House::rows_up_the_wall_of()`,
  handed over by `cover()` in `put_up.rs`) *(inbox #2570 in frosty-elk: "the green store roof should connect to the
  building behind", "otherwise it looks like there is an alley between the buildings", and "here it would need one
  floor to get to the same level as the other roof")*:
  - **Before a house as high as itself or lower** it covers all of the wall and the two roofs meet, edge to edge.
  - **Before a higher one** it ends at a floor line, and the floors above it show with their windows. A house lower
    than one floor still covers the ground floor.
  - **It has no raised edge there** (`ROOF_EDGE_N`), before a wall or a roof: a raised edge is what reads as an
    alley. Between two roofs the front lip of the one behind is the one line. A roof has its raised edge
    where no house stands right behind it, the power station's fenced yard included, and in one place where
    one does: the low houses beside her steps keep theirs before her building, whose front stays whole as the
    one she knows as home (a pick, open to the player's overturn). It has a step cap (`ROOF_EDGE_W`/`ROOF_EDGE_E`)
    wherever the extended roof sits beside a shorter column, covered or not.

  A front behind houses of several heights is right column by column: each is told how far up it the roofs
  before it go, all across it and anywhere in it (the `rows` of `Covers`), and draws its wall over the
  first and its windows over the second. The fire of a burning building burns in the windows that show.
  Decided per column, from `CityMap::is_walkable()` on the tile directly south of the front's own
  ground row (the `covered` of `Covers`, set once by `cover()`), never from
  anything drawn and never from a day's own closures — a covered column stays covered for the whole
  run, the same fixed fact `CityMap::building_lots()` already is. A power station's yard is fenced
  ground with no roof to extend, so a column facing it keeps its facade (below). A partly covered
  front keeps every other column's ordinary ground floor untouched:
  a shop only stands
  where both of its bays are reachable, its entrance door is re-placed onto whichever
  reachable bay the rule that keeps it off the corners still offers (never
  simply dropped while one is reachable), and its portico, one picture across two
  bays, is dropped whole rather than split the moment either is covered, so a
  front left with no other way in still rolls its own door. A front with no reachable column at
  all has no door either way. A fire escape whose own column is covered is dropped outright, the
  same "the roll still runs, only the result is dropped" way her own building already drops one
  (below) — no picture exists for a platform or brackets reaching a column nobody can stand in
  front of. Her own building is never asked: `cover()` computes this only for a
  front that is not on her block. **A column loses its ground floor only where a roof actually covers it**
  (following the player's "Keep its facade"): `cover()` keeps a column
  covered only where an extension reached it, so a column nothing covers — one facing the map's
  own edge (a tile past it is read as `Building`), a power station's yard, or
  any south tile no lot owns — is an ordinary column with its windows, storefronts and door. A
  column with neither a facade nor a roof over it would show the dark background where its wall
  would be, and no column is left that way.
- **A courtyard's roof turns its corners as one roof, outer and inner alike, with no parapet in the
  middle of it and one colour.** A single-block or apartment-complex courtyard is cut into
  five rectangles around its hole with one archway and six with two (`build_one()`'s courtyard branch and
  `subtract()`, `game/crates/city-making/src/blocks.rs`), each its own house — so where one piece's front is covered by another,
  that is the same wall-meets-roof relationship the bullet above already extends a roof to fill,
  but the two pieces are physically one building's roof rather than a front covering a genuinely
  separate one behind it. So wherever both rectangles were cut from the same courtyard lot
  (`map.lot_rect(block)`), the covering piece's roof runs up all of the wall, whatever the two heights are, and
  `cover()` tells the covered piece (the `seamless` of `Covers`), whose column then
  draws no `ROOF_EDGE_S` on its first roof row: the two roofs run into each other with no lip between them.
  `House::lips_of()` is the one place a whole cell's lips are decided. A court laid over a street
  ends inside a cell, and that cell has its lip along the part that lies on the court (`paint_across()`),
  so the lip runs along the whole of a court's edge, once. Every piece of the lot takes one tint (`share_the_tint()`,
  wall and roof alike), since four tints read as four buildings. An ordinary city takes its first
  piece's tint; an authored stretch that shows only part of the courtyard takes the first authored
  piece in the same rectangle order, so hidden context cannot choose the visible colour. The tint
  is a field of its own rather than the house's variant (`House::variant()`), which seeds every other roll a building
  makes. The ordinary front-and-back case (two genuinely separate buildings) keeps the one line between the two
  and each its own colour.
- **Posters go on the bare brick between a ground floor's windows and on its shops, and nowhere else** (`PosterWalls`, `game/crates/the-event-manager`;
  `House::sheet_places()`): one in the gap between two windows, side by side where a stretch is wider, one over the
  boards of a window or a house's door that is boarded up today (inbox #2651 in crisp-panda: "you can place posters on boarded up
  windows / doors"), four side by side on a shop that is shut or boarded up, two on an open one's glass; never on a
  window with glass, bars or a cage in sight or a door in use (inbox #2412 in woolly-hedgehog). A boarded window's boards are
  nailed on from outside, before its bars, so that a sheet there hangs on wood. A place
  carries one only if the sidewalk tile in front of it is the north sidewalk of an east-west
  street (the front is a lot's south face, the one face the city draws), so a lot facing an
  alley or a park carries none, and neither does her home block or the power station. Nothing is
  up before day 4, the first day poster crews appear. From then every dawn pastes a share of the
  walls from the day's own `posters` stream, more of it on the streets the day's routes run along,
  so many sheets are already up that first morning and each day's walls add to the last: two to
  four sheets on a worked wall in act II (the rules and the leader's portrait, the curfew sheet
  among them from day 6), whole walls of the dark uniform sheet from day 8, and from day 12 the
  wanted notice and the portrait nearly everywhere. **The sheets hang in one row**, never two over
  each other *(the player: "why do you want two rows of posters? that looks wrong", inbox #2663 in silky-bison)*.
  How many she passes in a minute of walking is measured in
  `docs/evidence/polite-moose-poster-density-2026-12-22/`; no number is asked for and no test holds one.
  A new sheet on an old one covers it exactly. **A gap holds one sheet**, and none lies half on a lintel, a cage, a door
  or half under another; only inside a row of places, as on a shut shop's front, does the older one show beneath a quarter of the time,
  offset enough to read as pasted over (PLAYTEST-123 31). What is on the walls is run state
  (the run's `PosterState`): it is saved, and a lost day gives it back like the rest
  of what the attempt spent, so the retry's dawn pastes the same sheets again. A burnt front shows
  none. Nothing takes a sheet down but her: pushing against the wall tears it (`docs/MECHANICS.md`,
  "Tearing a poster down"), and a torn sheet stays torn until a crew or a dawn pastes that wall
  again, when the whole wall is pasted, its torn sheets included.
  **Where a large garbage heap comes to lean on the wall by the last day the dawns hang no first sheet, from the first poster
  day on** (`PosterWalls::leave_bare()`, `before_a_large_heap()`), as on a wall place of the tags below: she could not
  get to it. No other cell's sheet moves for it. A crew is sited before no wall that something solid stands before, and leaves
  such a cell out of the wall it pastes.
- **The resistance's tags are sprayed on those places too, a few more for each task the
  resistance has done** (`GraffitiPlaces`, `game/crates/city-dressing/src/graffiti.rs`; the player's ask that graffiti on buildings
  and posters grow with the player's progress, inbox #2259 and #2268 in fluffy-finch). A tag is one
  of the three signs (the sprout, the two birds, the closed eye) in one of four color pairs, a fill
  and an outline with its mist, upright on a front's ground floor. None stands at the start, so a
  player who never helps sees clean walls; after `n` tasks the first `tuning::GRAFFITI_AFTER_TASKS[n]`
  places of the run's list stand, four a task, and a ninth task (the last night's) stands what the
  eighth does. The count is read once at dawn, on the city's word that the day is dressed and
  before the walls are, so a task done today shows tomorrow and no tag appears while she looks.
  - **Where**: a candidate is a place of a sheet with room for a sign beside the parts next to it on brick, or the one place of a shop that is over the
    same tile open and shut, where the sign is on the shutter, on the boards, or a small sprout over the sheet on the glass;
    with no alley ground, a
    courtyard's passage included, within three tiles of the wall
    (`cells_for_tags()`): the chalk mark on an alley's ground stays the one sign of the
    resistance at an alley's mouth. When a city is stood the candidates are sorted, shuffled with
    the run's own `graffiti` stream and kept only `SPACING` (12) tiles or more apart;
    the first task's places are the ones nearest her door, and every later task takes the nearest
    still free and then the rest of its step in the shuffle's order. Nothing looks at where a task
    is, so the walls show a count and never a list (PLAYTEST-02 14). The list comes from the seed
    and the count from the run, so nothing is saved.
  - **Wall places**: the places of the list whose position `i` has `i + i / 4` (whole division) even
    (0, 2, 5, 7, 8, 10, 13, 15, ...: two of each task's four, 16 cells of 32) are wall places: the
    dawn's pasting never hangs the *first* sheet on one, from the first poster day and for every
    player, so it tells nothing about the tasks. At least half of the tags are seen on bare wall;
    the other places stand on bare wall until a dawn or a crew pastes a sheet there, and by the last
    days the dawn has pasted nearly every one. The rule is not "the even positions", which would give
    the wall places two of the four color pairs and the other places the other two, so the paint's
    color would say which lies on wall: here every pair and every sign comes up on both kinds. A
    sheet that already hangs on a wall place is pasted over like any other, a poster crew pastes a
    wall place like any cell, and from then on it is an ordinary cell (`keeps_bare()`,
    `paste_one()`'s `may_hang_the_first`). The dawn still takes the same rolls for a
    kept cell, so no other cell's sheet moves. The list is known to the walls before their first
    pasting, since it decides where the dawn hangs no first sheet as well as where the tags stand.
  - **The look** of the place at position `i` is sign `(i + s) % 3` and pair `(i + p) % 4`, `s` and
    `p` drawn from the same stream, so twelve places in a row are twelve looks; each is shifted a
    whole number of pixels, up to two, along its wall. A tag never moves and never changes its look.
  - **Paint and paper**: the paint lies over bare wall and over a sheet that is whole and hung at
    dawn, and beneath a sheet that is torn or that a crew pasted today, so a crew pasting on a tag
    covers its middle with the edges showing round the sheet until the next dawn, and a torn
    sprayed sheet shows the sign on the wall behind a clean scrap. A sprayed sheet tears like any
    other, and the policeman a tear may bring minds the tearing and not the paint. A burnt front
    draws no tag, as it draws no sheet, and the tag is not moved; a boarded or worn one keeps it.
    Nothing happens at a tag: it is drawn beneath the door and the fire escape, closes nothing,
    raises no thought and never moves, blinks or fades.
- **Street trees stand only on a handful of tree-lined runs, and a run is a *place*.** A run is a
  straight stretch of `RUN_MIN_BLOCKS`–`RUN_MAX_BLOCKS` (`game/crates/city-dressing/src/trees.rs`; three to
  five) consecutive blocks along one street line, horizontal or vertical, and there are
  `RUNS` of them placed at random across the map, well under a ceiling of a
  quarter of the ordinary streets (`trees/tests.rs` there holds the rule that keeps a run to the streets it may take).
  Every street outside every run is bare. **Rare on purpose, and the reason is the
  events rather than the look**: a tree standing beside a van or a yeller is a second silhouette
  to read past, and a street full of them is a street where an obstacle is hard to spot.
- **Inside a run, pits sit two lot-lengths apart — a lot-length is a block and the street the run crosses past it — on each kerb**,
  measured along the whole run rather than street by street, so a four-block run carries about two
  pits a side rather than two per street. **And two runs on the same kerb line keep the same floor
  between them**: `runs()` refuses a candidate run closer to an already accepted run on
  its line than the empty blocks the spacing needs between the last pit one could plant and the
  first pit of the other, checked before either is planted, so the floor holds along the whole
  line and not only inside one run. `planted()` is the one function that decides,
  asked once by the map's fixtures (`CityFixtures`), which everything else asks,
  fixed for the run like a building rather than rebuilt daily like a park's own trees, since a
  street's frontage does not change with what a block behind it currently is. A tree stands at the
  kerb-side tile of a pavement, never within a
  tile of either end of its street (which is already where every crossing and every fixed
  checkpoint mouth stands — see "What closes a street" above) and never within a tile of the
  home's own door. **On a street running across that her first two walks mark** (`TutorialGround::marks()`) it stands only on
  the first or the last tile a pit may take: the things that shut such a street at its mouth are half a block long, and a
  pit further in would leave the sidewalk no room for one. It is anchored at its feet, so she passes behind its canopy.
  **A street tree has no body and she walks through it**, so a pavement with trees costs the route nothing a bare one does
  not. A park's tree stops her at its trunk.
- **A tree and an event never share ground.** *(2026-09-12, the player: "events can only be placed
  where no trees are (except for the fallen tree which must empty out one tree lot)".)* The trees
  are the city's and fixed for the run while the events are the day's, so the day is what yields:
  The ground a row is offered (`game/crates/street-judge/src/row_ground.rs`) refuses any tile a standing tree occupies or its footprint
  reaches, the same way it refuses a closed street, and the seal planner (`along_tile()`, `game/crates/seals/src/sites.rs`) steps a
  seal's bodies along the street to the nearest clear cross-section. Both refuse where the
  candidate is offered rather than moving something afterwards. So a van, a café, a market stall,
  a yeller, a dog walker or a seal is never in or behind a tree. A roadblock's row is wider than the
  tiles it is offered, so it keeps the whole of its drawn ground off a tree's pit
  (`BodySpec::keeps_off_tree_pits()`, `FixtureGround` in `game/crates/street-judge`), and the region wall does the same as far
  as the street lets it ("Regions and the wall"). The escape's own plan keeps the same rule
  through the same two functions — `street_ground()` refuses a tree's ground and
  `plan_day()` of the seals steps its seals off one — **with one exception the escape has and a
  day does not**: a seal stepped off a tree may land on ground one of the chains walks, and there
  it stands in the tree instead, since a picture overlapping a picture is better than the one way
  out of the city being walled. That exception is a small share of
  the escape's bodies, not the ordinary case.
- **A pit the day emptied has no tree in it.** A `FallenTree` closure and a `fallen_tree_seal`
  each take one of their street's own pits — see "What closes a street" above —
  and `Today::is_tree_pit_emptied()` is what `refresh_street_trees()` reads to leave that one
  tree undrawn for the day. The planting itself never changes: where a city's trees stand is a
  fact about the run, which one is lying in the road is a fact about the day, so the day's answer
  lives beside `closed_tile_set()` rather than inside the map's fixtures.
- **A street lamp stands at one corner of every ordinary crossing** (`lamps_at_crossings()`,
  `game/crates/city-dressing/src/fixtures.rs`): a junction off the
  main road, which has its traffic lights, and off every precinct, whose paving meets no road. The corner is one
  between two streets the city has, so both walks that end there are painted and no house stands behind the
  lamp, and it is rolled on the city's own seed, so it is fixed for the run. The foot, 12 by 8px, lies 6px behind the
  edge of each road, between the ends of the two walks, and the arm reaches out over one of the two roads, rolled
  too. **No lamp stands at a corner a sidewalk of her line ends at** on day 1 or day 2
  (`TutorialRoute::corners_of_the_line()`), so a crossing with no other corner has none; where the line crosses a
  box corner to corner, the lamp may stand at one of the other two and she passes it. A lamp has
  no body, like a street tree and a traffic light: she and the walkers pass through it, behind its shaft when
  their feet are north of its foot and in front of it when they are south. It is drawn near the
  camera, with the long shadow of its own shape. **It is lit
  once less than half the day's light is left** (`LAMPS_LIT_BELOW`, `game/crates/paint/src/now.rs`), on every day alike: with 1:45 of
  the 3:30 of days 1 to 5 left on the clock, and 1:30 of the 3:00 from day 6 on; a day won before then ends with the
  lamps still dark. It is dark with the city's power off, in the last night's blackout and the whole escape (see "The
  power station"). **Lit, its glass keeps its own color and it lays a soft warm light on the ground** under its
  head, not under its foot: an ellipse 96 by 64px, 17px out from the foot toward the side the arm reaches across the
  screen and 11px up or down it, over sidewalk, road and crosswalk alike and under every mark, halo, shadow and
  standing thing (`Layer::GroundLight`). The light is faint as the lamp comes on and grows as the day's
  light goes (`LAMPS_GLOW_AT_FIRST`, 0.35 of full). The rim round what costs her is drawn over it: its
  head and arms read, and late in the day the feet of its palest steps are lost on the road and the crosswalk for up to
  half a minute. The day's light dims neither the lit glass nor the light on the ground
  (`game/crates/paint/src/lamp.rs`), and nothing of them is drawn for a lamp far from the view. The light costs nothing and tells nothing: it is no cue.
  No row is offered the lamp's own tile, and no mast is sited on it
  (`game/crates/dawn-phases/src/mast_sites.rs`). **A body that stands still stays off the foot itself, in px**, wherever its tile is
  (`FixtureGround`, which asks `CityFixtures::has_a_foot_under()`): a plan the dawn or her walk sites is refused
  by it, and the resistance's director, which stands day 7's task van with no plan, draws the van's tile from those
  where it asks the same question and the van keeps off a foot, so a parked van never stands over a lamp. The one
  van a director stands without asking is the raid's, two at fixed places beside her door, where no lamp's foot has been
  found to reach.
  **Two rows may**: a protest and a firefight, people in ranks from curb to curb of a crossing
  (`EventDef::stands_in_ranks()`), reach onto its corners, and a lamp may stand among them. A scene recipe's own ground has none.
- **A crossing of the main road has up to eight poles**: up to four traffic lights (none where there is no
  sidewalk under one, and none the region wall takes down for the day) and four **lights for people on foot** (`Kind::WalkLight`), one at each end of the two walks
  over the main road, 6px behind both roads and turned toward whoever
  comes over the main road to it, 54px high against the traffic light's 72. The figure is green while the walk is open
  (`TrafficSignals::walk_is_open()`), which is while the side street has its green, and red otherwise. **It turns red with
  that green and not when the cars go**: through the side street's amber the main road's cars still stand, and red says
  *do not set out*, while whoever set out on the green has the amber to get over. The red figure is above the green one,
  so its place tells it apart as well as its color. **The lit lamp glows**: its lens stands out under a short hood, so
  that it is seen from the side, and a soft light of its own color lies a px or two round it, over the housing and the
  air beside, which the day's light does not dim; it lights neither the ground nor anybody. **With the
  power out neither figure is lit and nothing glows**, and the glass of a lamp that is off, on these and on the traffic
  lights, is near black and of no hue. **Some of the crowd wait at
  it** ("Some of the crowd wait at the main road's red light", above). Neither kind of pole has a body, each casts the long shadow of its own shape and is
  drawn again only when its lamp changes, and the day keeps its bodies off their feet and its rows off their tiles as
  it does for a lamp.
- Everything that stands is drawn in the order of its feet (`Layer::Entities`, `game/crates/paint/src/layer.rs`), so the
  player passes behind and in front of props correctly. **A building is one of them: it stands whole, walls and roof,
  at the south edge of its lot.** Its mass extends a whole block
  north of that edge and no lot tile is walkable, so whoever stands in the
  street has their feet clearly on one side of it:
  - **Beside** the building, with the feet north of the south edge, whoever is drawn is hidden by the
    wall and the roof as far as their picture reaches over the lot, and so is their shadow (the
    shadows are a layer of their own under every entity). A person (18px wide) at a tile's centre,
    16px from the lot's edge, does not reach it. A lorry (60px) reaches 14px over it, and her pram,
    drawn 24px out in front of her, does when she pushes it at the wall.
  - **Behind** the building the roof's reach over the sidewalk (16 px, "A roof reaches a little over the sidewalk"
    above) covers the lowest part of whoever stands near the lot. With her body against the building her feet are
    8px from the lot, so her shoes, her shins and the pram's wheels are behind the roof, and her face, the hood
    and every mark over her are not. The crowd's pedestrians on the lane along the buildings walk 10px from the
    lot, so their shoes and shins are behind it too. The middle of that tile is 18px from the lot, so whoever
    stands or walks there, an event placed on that lane or a precinct's walker, is whole but for what is drawn
    below the feet. Where the roof does not reach, over an alley or a court, nothing is covered: a picture rises
    north from its feet, away from the lot.
  - **In front** of the wall, with the feet south of the south edge, whoever is drawn is over the
    wall and the roof, so a figure taller than the wall keeps its head, down to the lowest
    building there is (one row of wall, 32px).
  - **On the edge itself** the order is the order of being added, so what is set in the wall is added
    after the buildings: her street door (`game/crates/houses/src/home_door.rs`), and the man who steps in at the
    station's door (`StationWay`).

  **The marks that warn are over the buildings.** A mark is read wherever its thing stands, so the
  ones that can reach over a lot's edge from the ground beside it are drawn on
  `Layer::Warning`: her exclamation mark and the baby's cue (her marks,
  the cue standing 34px out from the pram), the thought bubble over her, and a figure standing for
  its warning. The screen-edge badges and the HUD are not in the world at all. The caret over a crowd
  member or an event is drawn with its thing: it is 30px wide, so over a thing at a tile's centre it
  ends at the lot's edge, and over somebody right beside a wall its outer few pixels go behind the
  corner with their shoulder.

  **No mark goes behind the city's edge.** The tunnel's front with the dark inside it and the bridge's
  towers, plate and cables lie over whoever walks or drives there, on `Layer::Overhangs`,
  under the warning layer. The city notes what each covers, and what each quay lantern covers as it
  rises over the promenade (`Overhangs`); the caret over a car or an event under one of these is drawn
  on the warning layer too. A car still wholly in the tunnel's full dark, 64 px inside, has no caret until
  its nose is out (`Overhangs::hides()`), and in the escape what hangs over her goes dark with her there
  (`HerOrder::GoIntoTheDark`).

  **What stands on a roof is drawn with its building** (`game/crates/houses/src/roof_units.rs`, the power station's
  stacks among them), so it is drawn over the roof's cells and sorts with
  the building. A stack of the power station is 192px tall from a foot on the hall's roof and rises
  well past the lot's north edge into the street beyond, where she can stand behind it.
  *(PLAYTEST-143: "the chimneys of the power plant render behind the player. they should be in
  front.")* **The station's yard is no wall**: it is ground behind a fence, drawn on
  `Layer::Buildings` under every entity, so a pram pushed over its edge stays in sight.

  `game/crates/houses/src/houses/tests.rs` holds that a house is drawn among what stands, at its foot, and her door
  after it.
- A picture's anchor is its *feet*, not its centre, so the drawing order matches the ground plane, and a picture is
  drawn upward from where it stands.

- The rig, the props and the event bodies are sprites too. The parents have a picture for each
  of the eight directions — the stride is a frame swap, because with the legs drawn into the
  sprite there is nothing left to swing (`docs/GRAPHICS.md`, "The modelled parents and the stroller").
- Anything whose *size* carries meaning is drawn at that size rather than at the art's own.
  A blocking object is drawn
  by repeating a segment across exactly the width it obstructs — so what is on screen is
  what is in the way. **The catalogue states the same rule from the other end**: an event that
  stands still is *solid at the width it is drawn*. See `docs/EVENTS.md`, "Solid things are solid".

Editable SVG art lives in `art/`, which the atlas bake reads —
ground tiles under `art/tiles/`, building
tiles under `art/buildings/`, scenery under
`art/props/`, event bodies under `art/events/` — with a per-act palette multiplied
over the whole canvas. `palette` (`game/crates/base`) holds only the colours the code still chooses at runtime;
a tree's green lives in the file that draws the tree.
Illustrated PNG counterparts, authorized direct-PNG families and ground component pairings are
documented in [VISUALS.md](VISUALS.md). The default bake selects registered transfers with SVG
fallback when a paired PNG is missing; direct PNGs have their own atlas membership and no SVG
fallback. The runtime reads the resulting atlas pages.
