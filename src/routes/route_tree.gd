class_name RouteTree
extends RouteSource
## The day's corridor: one branch from the doorstep to every calm area still worth reaching, and
## a spur to the day's own narrow destination where one is not already on it — the power station's
## front door on its day (`_grow_a_spur_to`).
##
## The design is docs/CITY.md, "Diversions — the design" and "How the corridor is built", and
## docs/TODO.md, M69, "The day's route tree moves onto the grid too".
##
## **The city permits routes to calm and protects them from becoming impossible. It never
## suggests one** — except the faint curbstone tint M145 is trialing, on trial precisely because the
## question is whether it stays under that threshold. This is the structure that lets it suggest
## one: a *wall* is a street just outside a branch, *friction* is a street on one, and a *set
## piece* is sited on the branch she is walking. None of those three words means anything until
## there is a tree to be inside or outside of.
##
## **It is a tree on purpose, and not a bundle of shortest paths.** *"Don't take the strictly
## shortest path. Aim for paths that share prefixes. The paths to some calm zones might not be
## optimal or short but that is okay."* Independent shortest paths to five calm areas are a
## **star** — five rays out of the doorstep sharing almost nothing — and a star has no bundles,
## no chokepoints and a fan-out equal to the number of destinations. Everything placement
## depends on comes from the sharing, so the sharing is what the construction is for rather
## than something it is allowed to lose.
##
## The growth runs **backwards**, from every destination toward the doorstep, and the trunk is
## what is left where the branches have come together:
##
## - **Two probes at each calm area.** The first is a loop-erased random walk toward home; the
##   second is the shortest way left once the first one's ground is spent.
## - **A path carries the colour of its area**, and both probes from one area carry the same one.
## - **Same colours may not merge**, so where a second route exists at all the area is reached two
##   genuinely distinct ways.
## - **Different colours merge, and the colours add up.** A probe that touches a differently
##   coloured path joins it and the joined stretch carries both. Which is the elegant half: once
##   the `A`+`B` stretch exists, `A`'s other probe is locked out of it by the rule above, so the
##   distinctness maintains itself as the tree grows and nothing has to police it.
##
## **"Touch" means *merge*, never *be near*.** Two branches may run down adjacent streets — *"the
## player can walk the beginning of path A and then switch to path B without noticing"*, and that
## is fine, because both go to the same place. The constraint is on the graph and never on
## spacing; anything here that enforced a distance between branches would have misread it.
##
## **A second route is an offer, not a promise.** *"Having two distinct paths is really a
## niceness to the user. If we cannot construct a path B at all, let's not try."* An area with
## one way in is a legitimate area. What must still hold absolutely is only that *some* calm is
## reachable, which the day's route rules keep (`StreetInvalidation`) and not this class.
##
## **A step is a `ReachabilityGrid` node, one per 4-connected component of a cell — not a street
## and not a tile.** The grain is what lets a branch say which sidewalk of a street it runs down, end on
## one cell of its own park and go in at a courtyard's archway, and the picture in `TelemetryMap` draws
## cells rather than a line down the middle of every street on the tree.
##
## **What still asks about a street asks in segment keys, translated from the cells.** A closure is
## still a whole `StreetNetwork.Segment` — see `StreetNetwork`'s own docstring on why — so
## `rim()`, `gaps()` and `is_on_the_tree()` all answer in `Vector3i` segment keys, each
## one derived from which cells are on the tree rather than tracked directly. `cells()` is the new
## one, for the picture and for `Corridor`'s tile-level questions.
##
## **A route to a park ends where it touches the park, and that is one cell.** *(inbox #1950 in lilac-koala, the
## player: route calculations stop when they touch a park; a street adjacent to a park is not on a
## route.)* A route's first cell is a cell of its area's edge (`CalmEdge`) beside the box of one of
## the area's junctions, the **end cell**, where she steps off toward the grass; its next step is
## into that box, and from there it never stands on the area's ground, never on a cell of the area's
## streets (either sidewalk) and never enters a box of another of the area's junctions
## (`_is_barred()`). So a branch holds exactly one cell touching its own park, its last junction is
## one of the park's, and the street the end cell is on is **not on the walk**: `_through` records
## which cells a route runs through as opposed to ends on, and the street grain
## (`_ensure_street_keys()`) counts only the first. The end cell is still route ground at the cell
## grain (`carries_a_route()`, `cells()`).
##
## **The growth walks a smaller graph than the grid.** *(2026-09-14, the player: "why not just
## remove the street tiles and main street blocks from the graph entirely?")* Five kinds of cell are
## out of it, and a junction box is out of none of them:
##
## - **a carriageway between two junctions**, so a route crosses a street only where crossing is
##   legal. *(2026-09-13, PLAYTEST-69: "the routing should only cross the street at intersections.
##   in block crossings are possible in game but shouldn't be counted on by the routing
##   algorithm".)*
## - **the main road, anywhere but at a junction** — its pavements as much as its carriageway, since
##   the rule about it is that a route never goes *alongside* it. *(2026-09-03, playtest 22: "a path
##   should never go alongside the main road — main road by itself can be considered a blocker —
##   paths can only cross the main road".)* Crossing it at a junction is untouched, and
##   `SealPlanner` refuses the spine as a candidate outright for its own reasons — see its doc. The
##   trunk and the spur take it back as their last try, after the streets beside parks, where no other
##   way out exists (`_path_by_the_rules()`).
## - **the ground and the streets of every open calm area** (R2, `_is_another_areas()`): a route does
##   not cross an open park and walks neither sidewalk of one of its streets, so no street beside a
##   park is on a route that is not on its way to that park. *(inbox #1950 in lilac-koala, the player: route
##   calculations stop when they touch a park; a street adjacent to a park is not on a route.)* A
##   junction box is out of no kind, so a route still crosses at a park's corner. *(inbox #2390 in
##   jolly-otter, the player: "parks are not meant as cut through. A route shouldn't go through it in the
##   first place".)* **No search lets an open park's ground in.** Its streets
##   a branch never walks either: an area with no way home that keeps off them is off the day's tree like
##   any area that cannot be reached. The trunk and the spur may fall back on them, before the main
##   road (`_path_by_the_rules()`), and the spur may always walk the street its destination stands on
##   (`_grow_a_spur_to()`: the power station's door may be on a park's street). The witness
##   (`for_the_run()`) holds no such cells, and the tutorial route's own search has the streets beside parks
##   let in, since the route is laid ground.
## - **the ground of a calm area today's tree leaves alone** (`CityMap.shut_calm()`: one she has
##   already used this act), so no route goes through it, and none is grown to it either — the area
##   stays calm, walkable ground (`CityMap.calm_blocks_now()` still has it); it is only this graph, the one
##   the tree itself walks, that does not.
## - **a through-alley** (`CityMap.is_in_a_through_alley()`), for every search, the trunk's and the
##   spur's included, so a route runs along streets alone and goes on at every corner. *(inbox #2668 in
##   fluffy-panda, the player: "if you exit an alley there is no obvious next direction to go"; "let's
##   take the alleys out of the route planning".)* The alley stays in the city as a shortcut she takes
##   by choice, and what asks whether a place can be reached counts it (`ReachabilityGrid`,
##   `reaches_the_alley()`). A courtyard's archway is no through-alley: it is the way into the calm
##   ground a route ends at. The witness (`for_the_run()`) may take one.
##
## `_is_off_the_growths_graph` is the whole of it and `_ways` is where it is applied. **It filters
## this class's own view and nothing else**: `ReachabilityGrid` is untouched, so every guarantee
## stated over walkable ground still sees the city the player can walk. **It gates the plan and not
## the player** — she may cross anywhere and stand in the road if she likes, and `docs/CITY.md` says
## so.
##
## **The trunk.** *(2026-09-03, playtest 22: "the starting area was sealed off completely and the
## only way out was alongside the main road, which basically ends the day".)* `_home` is a rect of
## nodes and every branch's probe reaches *some* node bordering it, but which one is whatever the
## random walk happened to find first — on a day where every ordinary street near home lost the
## coin flip to the main road, the main road can end up the *only* street the join is protected on.
## `_grow_the_trunk()` runs once after every branch has grown: a plain BFS from the home nodes
## outward to the nearest cell already on the tree, on the graph the branches were grown on, then with the
## streets beside parks and only then with the main road (`_path_by_the_rules()`). Adopted through the same
## `_adopt()` every branch uses, under one of the merge point's own existing colours rather than a
## new one, so `is_on_the_tree()` — the fact `SealPlanner` and `ClosurePlanner` both build their
## guarantee on — is true of the join without either of them having to know the trunk exists.

## One calm area's way home: the branch that reaches it, as one or two routes.
##
## A route is an ordered `Array` of cell coordinates running **from the area to the doorstep**,
## which is the direction it was grown in and the direction the shared stretch is at the end of.
## The inner arrays are deliberately untyped `Array`s of `Vector2i` rather than `Array[Vector2i]`:
## passing an untyped array into an `Array[T]` parameter retains its arguments and leaks at
## shutdown, so the element type is declared at the call sites that need one instead.
class Branch extends RefCounted:
	## The block that anchors the calm area, matching `CityMap.calm_blocks_now()`.
	var area: Vector2i
	## One or two routes. The first is the random walk, the second — where the map allowed one —
	## the shortest way that shares none of its ground.
	var routes: Array[Array] = []

	## Every cell on either route, as a set.
	func on_it() -> Dictionary:
		var found := {}
		for route in routes:
			for cell: Vector2i in route:
				found[cell] = true
		return found

## **What a probe to one calm area may not step on** (`_is_barred()`), as grid nodes: the area's own
## ground, the cells of its streets (both sidewalks and the carriageway) and of its edge, and each of
## its junctions' boxes (node -> the box's index), with the keys of its streets.
class AreaBars extends RefCounted:
	var ground := {}
	var streets := {}
	var boxes := {}
	var street_keys := {}
	## Node id -> 1 for the nodes a probe to the area can still get home from without breaking the
	## bars, worked out the first time a probe is grown (`_reach_home()`): where a probe may start
	## and step.
	var reach := PackedByteArray()
	## Node id -> `_open_ways()` of the node for a step that is not the probe's first, made the first
	## time it is asked and dropped with `reach`, which it is made of.
	var steps_from := {}
	var reach_is_known := false
	## True for the witness (`for_the_run()`): nothing is barred.
	var is_open := false

## The branches, in the order they were grown.
var _branches: Array[Branch] = []
## Area block -> its `AreaBars`, made for every area the growth is handed.
var _bars := {}
## Whether a route to a park ends at the park's junction (R1), and no route goes through an alley
## (`_is_a_barred_alley()`): true for every day's tree, false for the generator's witness
## (`for_the_run()`).
var _ends_at_areas := true
## Node id -> `true` for every node a route runs through, as opposed to one that is only the first
## cell of a branch's route, its end cell (`_adopt()`). A street holding no node of this set is not
## on the walk.
var _through := {}
## Node id -> `true` for every node of an open calm area's ground, in a tree grown by R1: the half of R2
## (`_is_another_areas()`) that no search lifts. Empty for the witness.
var _open_ground := {}
## Node id -> `true` for every node of a street that holds a cell of an open calm area's edge, in a tree
## grown by R1: the half of R2 a search may lift (`_let_in()`). A junction box is in no area's set. Empty
## for the witness.
var _open_streets := {}
## Whether the streets beside open parks are in the growth's graph, and whether the main road is
## (`_let_in()`): both false for every probe of a branch.
var _park_streets_are_in := false
var _main_road_is_in := false
## Node id -> `true` for the nodes of the street a destination stands on, while the spur to it is
## grown: the one street beside a park every search for the spur may walk (`_grow_a_spur_to()`). Empty
## otherwise.
var _destination_street := {}
## Segment key -> `true` for every street of every area the growth was handed: not a gap
## (`gaps()`), since a park's street is the park's edge and not a way between two strands.
var _area_streets := {}

## The branches, in the order they were grown. A branch's index is its **colour**, which is what
## the sharing is recorded in.
func branches() -> Array[Branch]:
	return _branches

## The grid the tree was grown on. Kept rather than rebuilt, because `Corridor` and the telemetry
## map both need to translate a cell or a tile against the same one the tree used.
var _grid: ReachabilityGrid
## The tree's corridor (`corridor()`), made the first time it is asked.
var _corridor: Corridor = null

## The city the tree is grown against. Kept for the two facts about the lattice the growth needs
## beyond plain walkability: which cells are the main road, so the growth can leave the spine out of
## its graph and `_grow_the_trunk()` can put it back where the doorstep has no other way out, and
## what each tile actually is, so a carriageway between two junctions can be told from a calm zone's
## absorbed street at the same offset. See `_is_off_the_growths_graph` and the class doc.
var _map: CityMap

## Node id -> the set of colours carried by that cell.
var _colours := {}
## Node id -> the next node toward the doorstep.
##
## Set the first time a node enters the tree and never overwritten, which is what keeps this a
## tree rather than a mesh: a later probe that passes through an existing node without merging
## leaves the way home it already had.
var _parent := {}
## Node id -> the colours carried by the chain of parents from it to the doorstep. This is the
## whole of the same-colour rule: a probe may merge at a node whose tail does not already carry
## its colour, and may not at one that does. See `_resettle_the_tails`.
var _tail := {}
## Node id -> the nodes whose way home runs through it. The inverse of `_parent`, kept rather than
## searched because a colour reaches a node's whole subtree.
var _children := {}
## Every node of the home street's own tile rect, which is where every branch ends. The home
## street itself is not on the tree — a door is not a route, which is the same exemption both ends
## of the journey have.
var _home := {}
## The segments this tree's own lattice does not have — `map.blocked_segments()`, i.e. absent
## segments only, since the tree is grown before today's closures are chosen. Kept for the one
## question still asked in segment terms without a cell to derive it from: whether a candidate
## street for `gaps()` is a real street at all.
var _absent := {}
## The street the tree is grown from: the one the front door opens onto, `ClosurePlanner.home_street()`.
## Kept even for a tree that grew nothing, since a seal still spares it (`street_it_starts_in()`).
var _home_street: StreetNetwork.Segment = null

## What a cell says of its street (`_band_facts_at()`), as bits.
const _BAND_KNOWN := 1
const _BAND_JUNCTION := 2
const _BAND_MAIN := 4
const _BAND_ROAD := 8
## What `_is_off_the_growths_graph()` answered for a tile (`_off_graph`).
const _TILE_ON := 1
const _TILE_OFF := 2

## Node id -> the edges that remain after `_is_off_the_growths_graph`. The grid topology, the map's
## paint and its main-road position are all fixed for the tree's lifetime, so repeated probes can
## reuse the filtered edge order until what the graph lets in changes (`_forget_the_graph()`).
var _ways_cache := {}
## Cell index -> the `_BAND_*` bits of the cell (`_band_facts_at()`), 0 for a cell not asked yet.
var _band_facts := PackedByteArray()
## What `_is_off_the_growths_graph()` answered for a tile, `_TILE_ON` or `_TILE_OFF`, 0 for a tile not
## asked yet. Two edges of the grid, one each way, cross the same tile, and so do the edges of the
## several nodes a `_ways()` is made for.
var _off_graph := PackedByteArray()
## The map's width in tiles once `_off_graph` is made, which is its row.
var _off_graph_width := 0
## `_steps_into()`'s table: the graph's edges backwards, empty until asked.
var _steps_into_cache: Array[Array] = []

## The day's tutorial route (`for_day()`), or null.
var _tutorial: TutorialRoute = null
## Node id -> `true` for every node of the tutorial route's kept ground
## (`TutorialRoute.kept_ground()`): out of every probe's graph once the route's own branch is grown.
var _kept := {}

## Segment key -> `true`, lazily derived from `_colours` the first time anything asks a
## segment-level question. A `ReachabilityGrid` node is a handful of tiles and a tree touches many
## of them, so this is worth computing once rather than once per candidate `_shuffled_candidates`
## or `CityGenerator` asks about.
var _street_keys := {}
var _street_keys_built := false

## Every way adopted into the tree, in the order adopted, each as the cells `_adopt()` returned, from
## its far end toward the doorstep: the branches' routes, and the trunk's and the spur's, which no
## branch holds.
var _adopted: Array[Array] = []
## Where the streets' yellow ends short of their end, a trial (`ArchwayTintEnd`): null until the tint
## first asks, and dropped when a cell is added.
var _tint_end: ArchwayTintEnd = null

## Tile -> `true` for the tiles of the end cells (`end_tiles()`), derived the first time it is asked and
## dropped when a cell is added.
var _end_tiles := {}
var _end_tiles_built := false

## When a random walk has taken this many steps without arriving, it is replaced by the shortest
## way home from where it started.
##
## A walk on a connected graph arrives with probability one, so this is not a correctness
## measure — it is insurance against the one failure mode this project cannot see: a runtime
## hang inside a suite prints nothing at all and looks exactly like a slow test.
const _WALK_STEP_LIMIT := 20000

const _NEIGHBOUR_OFFSETS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]

# ---------------------------------------------------------------- construction ---

## The tree for one day, from the map and what is shut on it.
##
## **Deterministic from the city's seed and the day number, and from nothing else** — not from
## where the player walked, not from an RNG threaded through the rest of the day. Two callers ask
## for the day's tree for different reasons: the scheduler, which places against it, and
## `TelemetryMap`, which draws it. They have to get the same tree or the picture is of a plan
## nobody used, and telemetry may not touch a gameplay stream to get one. A pure function of
## `(seed, day, closed)` is the cheapest way for both to be true at once.
## The day number the **reference** tree is grown under. Not a day anybody plays: it is the one
## sample of the construction that generation takes, to place hard blockers against something
## rather than before anything. Zero, so it can never collide with a real day.
const REFERENCE_DAY := 0

## One example of a way to everywhere calm, on the finished lattice and with nothing shut.
##
## *"First construct an example tree from the initial map, then place the hard blockers — that way
## we can't block off regions entirely. Then when a day starts we construct a tree for real."*
##
## What it is **for** is the thing to keep straight: it is not the corridor and no day uses it. It
## is a witness. A hard blocker placed off it cannot cut it, and the tree reaches every calm area
## the run will ever use, so *every one of them is still reachable* — which is the property the
## gate would otherwise have to search for on every candidate.
##
## **It does not end its routes at the parks' junctions** (R1, "A route to a park ends at ..."): the
## generator places the hard blockers against it, and a witness grown by R1 would move
## every city of every seed. It is a witness of reach, which a route along a park's streets is as much as
## one that ends at its junction.
##
## Named against `for_day` rather than `reference`, which is a method on `RefCounted` and would
## have been an override that the engine never calls.
static func for_the_run(map: CityMap) -> RouteTree:
	return _for(map, REFERENCE_DAY, null, false)

## **It is grown on the permanent lattice, and today's closures are not in it.**
## That reads backwards until the order the day is planned in is in view: the corridor comes
## **first**, and the closures are then placed off it — so a tree grown against today's barriers
## would be a tree grown against decisions that were taken by consulting it. What makes it sound
## rather than merely circular is the guarantee on the other side: `ClosurePlanner` excludes every
## street on the tree, so a corridor grown this morning is still walkable this evening.
##
## It took a parameter for the day's closures until step 2 and nothing may pass one now. A tree
## that included them would differ from the one the day was planned against — the random walk sees
## a different graph, not merely a shorter one — and the picture would then be of a plan nobody
## used.
##
## **On `Tuning.POWER_STATION_DAY` the tree also reaches the power station's front door**, the
## last night's task — see `_grow_a_spur_to`. On every other day nothing leads her there. Day 9's
## door and day 12's swing need no spur of their own: a region door is a boundary crossing the
## tree already uses (`RegionPlanner.plan_day`), and a park with a playground is a calm area the
## tree already grows a branch to. Keyed on the day and never on the run, so a day plans the same
## whether or not this run will be offered the last night's task.
##
## **`tutorial` is the day's tutorial route, or null on a day that does not walk one**
## (`DaySpec.walks_the_tutorial()`, `DayStreets.tutorial_route()`). Required rather than defaulted,
## so a caller that forgets it fails at the parse rather than on a different tree. Where it is
## handed, the tutorial park's branch is the route itself, grown first, and no other branch may use
## the route's ground past its first block or the park (`_grow_the_tutorial()`).
static func for_day(map: CityMap, day: int, tutorial: TutorialRoute) -> RouteTree:
	return _for(map, day, tutorial, true)

## `for_day()`, with whether a route to a park ends at the park's junction (R1). The witness does not
## end them: the generator places its dead ends against it, so a witness grown by R1 would
## move every city of every seed, and every recipe and golden that names a street of one.
static func _for(map: CityMap, day: int, tutorial: TutorialRoute, ends_at_areas: bool) -> RouteTree:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("routes:%d:%d" % [map.city_seed(), day])
	var tree := RouteTree.new()
	tree._ends_at_areas = ends_at_areas
	tree._tutorial = tutorial
	_grow_into(tree, map, ClosurePlanner.home_street(map), _growable_areas(map),
			map.blocked_segments(), _lattice_grid(map), rng)
	if day == Tuning.POWER_STATION_DAY and map.has_power_station():
		tree._grow_a_spur_to(map.rect_tiles(map.power_station_door_tiles()))
	return tree

## `ClosurePlanner.calm_areas(map)`, minus whatever `CityMap.shut_calm()` names today. **A shut area
## is still in `map.calm_blocks_now()`** — it stays calm ground for every guarantee stated over reachable
## calm, `ClosurePlanner`'s street-closure invariant among them — but it is not a destination this
## tree may grow a branch to: `_grow_a_branch()` would otherwise still reach its access streets and
## record a branch for it, even with its own interior tiles off the graph, which is a route "to" the
## area exactly as much as one "through" it. Both are what statement 8 refuses.
static func _growable_areas(map: CityMap) -> Array[ClosurePlanner.CalmArea]:
	var areas: Array[ClosurePlanner.CalmArea] = []
	for area in ClosurePlanner.calm_areas(map):
		if not area.block in map.shut_calm():
			areas.append(area)
	return areas

## The grid a tree is grown on: the permanent lattice as the tile types lay it, **without** the
## precinct posts (`ReachabilityGrid.build()` over `Mover.ground()`). `for_day()` grows on it, and a
## caller of `grow()` takes the same grid, so no tree is grown on a grid that sees the posts while
## `for_day()` grows on one that does not.
static func _lattice_grid(map: CityMap) -> ReachabilityGrid:
	return ReachabilityGrid.build(map, Mover.ground())

## Grows the tree. `closed` is the merged set `CityMap.blocked_segments()` returns — the streets a
## calm zone absorbed. Their ground is already reflected in `grid` as walkable calm tiles, so it
## costs the growth nothing extra; it is kept here only for `gaps()`'s "is this candidate a real
## street" question, which a segment key alone cannot answer.
static func grow(map: CityMap, home: StreetNetwork.Segment, areas: Array[ClosurePlanner.CalmArea],
		closed: Dictionary, grid: ReachabilityGrid, rng: RandomNumberGenerator) -> RouteTree:
	return _grow_into(RouteTree.new(), map, home, areas, closed, grid, rng)

## Runs the production growth algorithm into a fresh tree. The caller may supply a subclass to
## compare one internal strategy, but a tree with existing growth state would mix two days.
static func _grow_into(tree: RouteTree, map: CityMap, home: StreetNetwork.Segment,
		areas: Array[ClosurePlanner.CalmArea], closed: Dictionary, grid: ReachabilityGrid,
		rng: RandomNumberGenerator) -> RouteTree:
	tree._map = map
	tree._home_street = home
	if not home or areas.is_empty():
		return tree
	tree._grid = grid
	tree._absent = closed
	for area in areas:
		var bars := tree._bars_for(map, area)
		tree._area_streets.merge(bars.street_keys)
		tree._spare(map, bars)
	for tile in _rect_tiles(home.tile_rect()):
		var node := grid.node_at(tile)
		if node >= 0:
			tree._home[node] = true
	# The order decides which area's probe gets home first and therefore which one the trunk
	# belongs to, so it is rolled rather than left as `calm_blocks_now()`' generation order — otherwise
	# the same area anchors the tree on every day of the run.
	var taught := tree._grow_the_tutorial(map, areas)
	for area in tree._in_a_rolled_order(areas, rng):
		if area.block != taught:
			tree._grow_a_branch(map, area, rng)
	tree._grow_the_trunk()
	return tree

static func _rect_tiles(rect: Rect2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			found.append(Vector2i(x, y))
	return found

func _in_a_rolled_order(areas: Array[ClosurePlanner.CalmArea],
		rng: RandomNumberGenerator) -> Array[ClosurePlanner.CalmArea]:
	var order: Array[ClosurePlanner.CalmArea] = areas.duplicate()
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held := order[i]
		order[i] = order[j]
		order[j] = held
	return order

## One area's branch: a probe, and then the offer of a second one.
##
## The colour is the branch's index, taken **before** the branch is appended so the two agree. If
## the first probe finds no way home at all the area is simply not on the tree today — an area
## that cannot be reached is not a destination, and the walkability guarantee is stated over
## *some* calm rather than over this one.
func _grow_a_branch(map: CityMap, area: ClosurePlanner.CalmArea, rng: RandomNumberGenerator) -> void:
	var bars := _bars_for(map, area)
	var sources := _starts_of(map, area, bars)
	if sources.is_empty():
		return
	var colour := _branches.size()
	var first := _walk_home(sources, colour, bars, rng)
	# No way home, or an area next door to the home (arrived at without walking, so not a corridor).
	if first.is_empty() or _is_no_route(first):
		return
	var branch := Branch.new()
	branch.area = area.block
	_branches.append(branch)
	branch.routes.append(_adopt(first, colour, _ends_at_areas))
	# Probe two, and it is **the shortest way left** rather than a second wander. A shorter B puts
	# less of the map in play: *"the shortest path also reduces the overall number of available
	# blocks, which makes the area more approachable — the player feels less lost."* The same
	# search that answers *is there a second route* is the second route, so there is no second walk.
	var second := _shortest_home(sources, colour, bars)
	if not _is_no_route(second):
		branch.routes.append(_adopt(second, colour, _ends_at_areas))

## A probe that found nothing, or found that the area's way in **is** the doorstep.
##
## The second is the case worth naming: a calm area next door to the home is arrived at without
## walking any ground, so its route is empty. That is not a corridor — there is nothing to place a
## wall outside of — and a route nothing can ever hit is not a route. Not a branch.
func _is_no_route(path: Array[int]) -> bool:
	return path.is_empty() or (path.size() == 1 and _home.has(path[0]))

## The nodes that count as having arrived at a calm area: every node that borders the area's own
## calm ground from outside it. Found by walking the area's own tiles rather than by reasoning
## about the lot — a park's every frontage tile is a way in and a courtyard's is the one tile its
## archway lands on, and neither needs a special case here because the tiles already say so. A
## through-alley beside the area is no way in for a route (`_is_a_barred_alley()`).
func _access_nodes(map: CityMap, area: ClosurePlanner.CalmArea) -> Array[int]:
	var found := {}
	for tile in _rect_tiles(area.rect):
		if not Tile.is_calm(map.tile_at(tile)):
			continue
		for offset in _NEIGHBOUR_OFFSETS:
			var neighbour := tile + offset
			if area.rect.has_point(neighbour):
				continue
			var node := _grid.node_at(neighbour)
			if node >= 0 and not _is_a_barred_alley(neighbour):
				found[node] = true
	var result: Array[int] = []
	for node: int in found:
		result.append(node)
	return result

## **Where a probe to `area` may start**: a cell of the area's edge that has a way, on the growth's
## graph, to a cell that is neither the area's ground nor on one of its streets, or to the doorstep.
## For a park that is the first sidewalk cell either side of each corner box, and a cell in a box a
## street meets at a T; a cell mid-block has none. A courtyard's archway cell is its edge and has one.
func _starts_of(map: CityMap, area: ClosurePlanner.CalmArea, bars: AreaBars) -> Array[int]:
	if bars.is_open:
		return _access_nodes(map, area)
	_reach_home(bars)
	var found: Array[int] = []
	for node in _access_nodes(map, area):
		for edge: Array in _ways(node):
			var next: int = edge[0]
			if bars.reach[next] == 1 and not (bars.ground.has(next) or bars.streets.has(next)):
				found.append(node)
				break
	return found

## **The nodes a probe to the area can still get home from** (`bars.reach`): the doorstep's nodes
## and every node with an allowed step (`_is_barred()`) onto one already in the set, found by
## walking the steps backwards from the doorstep. A probe that stays in it always arrives: a pocket
## of the graph (a dead-end street off a box the probe cannot enter again, a stretch of sidewalk
## between the area and the main road) is a place the bars would leave it in for good.
func _reach_home(bars: AreaBars) -> void:
	if bars.reach_is_known:
		return
	bars.reach_is_known = true
	bars.steps_from.clear()
	bars.reach.resize(_grid.node_count())
	bars.reach.fill(0)
	var queue: Array[int] = []
	for node: int in _home:
		bars.reach[node] = 1
		queue.append(node)
	var steps_into := _steps_into()
	var head := 0
	while head < queue.size():
		var to: int = queue[head]
		head += 1
		# `_is_barred(bars, from, to, false)` for every `from` at once: the home, the ground and the
		# streets are asked of `to` alone and bar every step into it or none, and what is left is
		# the box: a step into a node that has a box must start in that same box.
		var box_of_to := -1
		if not _home.has(to):
			if bars.ground.has(to) or bars.streets.has(to):
				continue
			box_of_to = bars.boxes.get(to, -1)
		for from in steps_into[to] as Array[int]:
			if bars.reach[from] == 1:
				continue
			if box_of_to >= 0 and bars.boxes.get(from, -1) != box_of_to:
				continue
			bars.reach[from] = 1
			queue.append(from)

## Node id -> the nodes with a step onto it on the growth's graph (`_ways()`): the graph's edges
## backwards, which every area's search home walks and which does not depend on the area. Made the
## first time it is asked and dropped with the `_ways()` it is made of.
func _steps_into() -> Array[Array]:
	if not _steps_into_cache.is_empty():
		return _steps_into_cache
	for node in _grid.node_count():
		_steps_into_cache.append([] as Array[int])
	for node in _grid.node_count():
		for edge: Array in _ways(node):
			(_steps_into_cache[edge[0]] as Array[int]).append(node)
	return _steps_into_cache

## What a probe to `area` may not step on, made once an area.
func _bars_for(map: CityMap, area: ClosurePlanner.CalmArea) -> AreaBars:
	if _bars.has(area.block):
		return _bars[area.block]
	var bars := AreaBars.new()
	if not _ends_at_areas:
		bars.is_open = true
		_bars[area.block] = bars
		return bars
	for tile in _rect_tiles(area.rect):
		if Tile.is_calm(map.tile_at(tile)):
			_put_node_of(tile, bars.ground)
	var edge := CalmEdge.of(map, area.rect)
	for cell in edge.cells():
		for tile in _rect_tiles(map.route_cells().rect_of(cell)):
			_put_node_of(tile, bars.streets)
	for key in edge.streets():
		bars.street_keys[key] = true
		var segment := map.street_network().by_key(key)
		if segment:
			for tile in _rect_tiles(segment.tile_rect()):
				_put_node_of(tile, bars.streets)
	var index := 0
	for junction in edge.junctions():
		for tile in _rect_tiles(map.lattice().box_rect(junction)):
			_put_node_of(tile, bars.boxes, index)
		index += 1
	_bars[area.block] = bars
	return bars

## Puts the nodes R2 keeps a route off where it reads them: `bars`' area's ground (`_open_ground`) and its
## streets' whole tile rects, both sidewalks (`_open_streets`), where `bars` is built (not the witness's).
func _spare(map: CityMap, bars: AreaBars) -> void:
	_open_ground.merge(bars.ground)
	for key: Vector3i in bars.street_keys:
		var segment := map.street_network().by_key(key)
		if segment:
			for tile in _rect_tiles(segment.tile_rect()):
				_put_node_of(tile, _open_streets)

func _put_node_of(tile: Vector2i, into: Dictionary, value: Variant = true) -> void:
	var node := _grid.node_at(tile)
	if node >= 0:
		into[node] = value

## **Whether a probe to the area `bars` stands for may not step from `from` to `to`** (R1): onto
## the area's ground or a cell of its streets, or into a box of one of its junctions from a cell
## outside that box, except as the first step from its own start (`from_start`). The doorstep's
## street is never barred, since reaching it is the end of every probe.
func _is_barred(bars: AreaBars, from: int, to: int, from_start: bool) -> bool:
	if _home.has(to):
		return false
	if bars.ground.has(to) or bars.streets.has(to):
		return true
	if bars.boxes.has(to):
		return not from_start and bars.boxes.get(from, -1) != bars.boxes[to]
	return false

## `node`'s ways that `bars` allows (all of them for null).
func _open_ways(node: int, bars: AreaBars, from_start: bool) -> Array:
	var ways := _ways(node)
	if bars == null or bars.is_open:
		return ways
	if not from_start:
		var made: Variant = bars.steps_from.get(node)
		if made != null:
			return made as Array
	var found: Array = []
	for edge: Array in ways:
		var next: int = edge[0]
		if bars.reach[next] == 1 and not _is_barred(bars, node, next, from_start):
			found.append(edge)
	if not from_start:
		bars.steps_from[node] = found
	return found

## **The tutorial park's branch is the tutorial route**, adopted before any other branch grows,
## and the route's kept ground is then out of every later probe's graph (`_kept`). So no other
## branch merges into the route past its first block, crosses a side street's mouth (the half of it
## nearest the route) or reaches the park another way, so the seal at each mouth past the first
## block stands off the tree by construction (`SealPlanner`). The route is the shortest way on the growth's own graph from the
## park to the doorstep's street along the route's line (`TutorialRoute.line_ground()`: the sidewalk
## she walks along each lesson street and the junction boxes), which runs down the lesson streets in
## order because it is the only ground it may take. So the sidewalk the branch walks is the line's,
## and the far one is where a lesson's row stands (`DawnTutorial`).
##
## Returns the park's block, or `(-1, -1)` where there is no route, its park is not one of today's
## growable areas, or no way along it is found; the park is then grown like any area.
##
## The streets beside parks are let in for the search, since the line is laid ground and runs along its
## own park's street. Taking them out again drops the graph's answers, which the kept ground changes too.
func _grow_the_tutorial(map: CityMap, areas: Array[ClosurePlanner.CalmArea]) -> Vector2i:
	_let_in(true, false)
	var taught := _grow_the_tutorial_on_its_line(map, areas)
	_let_in(false, false)
	return taught

## **What the growth's graph holds beyond what every probe may walk**: the streets beside open parks,
## and the main road. Every branch is grown with neither. The ground of an open park is no part of the
## question: no search lets it in.
func _let_in(park_streets: bool, main_road: bool) -> void:
	if park_streets == _park_streets_are_in and main_road == _main_road_is_in:
		return
	_park_streets_are_in = park_streets
	_main_road_is_in = main_road
	_forget_the_graph()

## Drops every answer the growth's graph has memoized (`_ways()`, `_off_graph`, `_steps_into()`), for
## a rule that changes what the graph is between two searches.
func _forget_the_graph() -> void:
	_ways_cache.clear()
	_steps_into_cache.clear()
	_off_graph.clear()

func _grow_the_tutorial_on_its_line(map: CityMap, areas: Array[ClosurePlanner.CalmArea]) -> Vector2i:
	var none := Vector2i(-1, -1)
	if not _tutorial:
		return none
	var park: ClosurePlanner.CalmArea = null
	for area in areas:
		if area.block == _tutorial.park_block():
			park = area
	if not park:
		return none
	var walked := _tutorial.line_ground()
	var previous := {}
	var queue: Array[int] = []
	for node in _access_nodes(map, park):
		if walked.has(_grid.any_tile_of(node)):
			previous[node] = -1
			queue.append(node)
	var head := 0
	var path: Array[int] = []
	while head < queue.size() and path.is_empty():
		var node: int = queue[head]
		head += 1
		for edge: Array in _ways(node):
			var next: int = edge[0]
			if previous.has(next):
				continue
			if _home.has(next):
				path = _unwind(previous, node)
				path.append(next)
				break
			if not walked.has(_grid.any_tile_of(next)):
				continue
			previous[next] = node
			queue.append(next)
	if path.is_empty():
		return none
	var branch := Branch.new()
	branch.area = park.block
	branch.routes.append(_adopt(path, _branches.size(), true))
	_branches.append(branch)
	for tile: Vector2i in _tutorial.kept_ground():
		var node := _grid.node_at(tile)
		if node >= 0:
			_kept[node] = true
	return park.block

# --------------------------------------------------------------------- probes ---

## The first probe: a loop-erased random walk from one of the area's ways in, until it reaches
## the doorstep or merges into another colour's path.
##
## **Wilson's algorithm rather than a drift toward home.** Walk at random and delete each loop as
## it closes — the standard tool for growing a tree with variety in it, and the reason a route to
## a calm area is not the same route two days running. A walk that drifts homeward is a shortest
## path with jitter on it, which is the star this class exists to avoid.
func _walk_home(sources: Array[int], colour: int, bars: AreaBars,
		rng: RandomNumberGenerator) -> Array[int]:
	var start: int = sources[rng.randi_range(0, sources.size() - 1)]
	var path: Array[int] = [start]
	var index := {start: 0}
	var at := start
	var steps := 0
	while not _is_the_end_of_a_probe(at, colour, bars, path):
		var ways: Array = _open_ways(at, bars, path.size() == 1)
		if ways.is_empty():
			return []
		steps += 1
		if steps > _WALK_STEP_LIMIT:
			var only: Array[int] = [start]
			return _shortest_home(only, colour, bars)
		at = (ways[rng.randi_range(0, ways.size() - 1)] as Array)[0]
		if index.has(at):
			var keep: int = index[at]
			for i in range(keep + 1, path.size()):
				index.erase(path[i])
			path.resize(keep + 1)
		else:
			index[at] = path.size()
			path.append(at)
	return path

## The second probe: the shortest way home that uses none of this colour's ground.
##
## It stops where the first one does — at the doorstep or at a merge — and the mergeable set is
## what makes the two routes distinct all the way rather than only up to the trunk: a node whose
## tail already carries this colour is not a merge, it is the first route.
##
## **A source the first probe's own route already stands on is excluded from starting the second
## one, and this is not the same fact as the tail check above.** A cell is now the coloured unit —
## the first probe's start node is *itself* part of route one, since a door is not a route but an
## access cell is real ground — so seeding every access node as a free root here the way the
## junction-graph version safely could would let probe two start again from that same cell and
## share it with probe one. A junction was never part of a route in the old model and had nothing
## to protect; a cell is, and does.
func _shortest_home(sources: Array[int], colour: int, bars: AreaBars) -> Array[int]:
	var previous := {}
	var queue: Array[int] = []
	for node in sources:
		if previous.has(node) or _carries(node, colour):
			continue
		previous[node] = -1
		queue.append(node)
	var head := 0
	while head < queue.size():
		var node: int = queue[head]
		head += 1
		if _could_end_at(node, colour):
			var path := _unwind(previous, node)
			if _end_is_clear(node, bars, path):
				return path
		for edge: Array in _open_ways(node, bars, previous[node] == -1):
			var next: int = edge[0]
			if previous.has(next) or _carries(next, colour):
				continue
			previous[next] = node
			queue.append(next)
	return []

func _unwind(previous: Dictionary, node: int) -> Array[int]:
	var path: Array[int] = []
	var at := node
	while at != -1:
		path.append(at)
		at = previous[at]
	path.reverse()
	return path

## A probe is finished when it is home, or when it has found somewhere to merge that does not carry
## it back to its own area (`_end_is_clear()`).
func _is_the_end_of_a_probe(node: int, colour: int, bars: AreaBars, path: Array[int]) -> bool:
	return _could_end_at(node, colour) and _end_is_clear(node, bars, path)

## Whether `node` is the doorstep or a cell of the tree this colour may merge into.
func _could_end_at(node: int, colour: int) -> bool:
	if _home.has(node):
		return true
	if not _parent.has(node):
		return false
	return not (_tail[node] as Dictionary).has(colour)

## **Whether ending at `node` leaves the whole route clear of its own area** (`bars`, null for no
## area): a merge stands on a way home that was grown for other areas, and the route a probe adopts
## is its path and that way, so no cell of the way may touch the area (`AreaBars.streets`), and
## the boxes of the area's junctions the path and the way hold are one box. The doorstep is always
## clear.
##
## **What the first half refuses is a way through a junction where a street ends against the long side of
## a park of two or four blocks**: that box holds cells of the park's edge, and a box is out of no probe's
## graph, so another area's route may cross it there. A route of the park itself that took that way over
## would touch its park a second time. The area's ground is not asked about, since no cell of the tree is on it
## but the end cell of the area's own route to a courtyard, whose way home carries the area's colour.
func _end_is_clear(node: int, bars: AreaBars, path: Array[int]) -> bool:
	if bars == null or _home.has(node):
		return true
	var box := -1
	for step in path:
		box = _box_after(bars, step, box)
		if box == -2:
			return false
	var at := node
	var guard := 0
	while guard <= _grid.node_count():
		if bars.streets.has(at):
			return false
		box = _box_after(bars, at, box)
		if box == -2:
			return false
		if _home.has(at) or not _parent.has(at):
			return true
		at = _parent[at]
		guard += 1
	return false

## The index of the one area-junction box a route has been in after `node`, `box` before it (-1
## for none), or -2 where `node` is in a second one.
func _box_after(bars: AreaBars, node: int, box: int) -> int:
	var here: int = bars.boxes.get(node, -1)
	if here < 0 or here == box:
		return box
	return here if box < 0 else -2

func _carries(node: int, colour: int) -> bool:
	return _colours.has(node) and (_colours[node] as Dictionary).has(colour)

# ------------------------------------- the main road, and the kerbs (M129) ---

## **The graph the growth actually walks**, which is the grid's with four kinds of cell taken out
## of it (`_is_off_the_growths_graph()`): a carriageway between two junctions, the main road anywhere
## but at a junction, the ground and the streets of every open calm area, and a
## shut calm area's ground. A junction box is out of none of them.
## *(2026-09-14, the player: "why not just remove the street tiles and main street blocks from the
## graph entirely?")* Every probe that plans a route calls this rather than the grid directly —
## `_walk_home`, `_shortest_home` and `_grow_the_trunk`'s own search. `node_depths()` does not,
## because it answers a proximity question about the physical lattice rather than proposing a way to
## walk, and both kinds of ground are real either way.
##
## **It is a filter on this class's own view and nothing else.** `ReachabilityGrid` is
## untouched, so every guarantee stated over walkable ground — `ClosurePlanner`'s two-calm-areas
## invariant, `Corridor.depth()`'s own
## proximity field — still sees the city the player can walk, which is the city she can walk:
## **she may cross a street anywhere and stand in the road if she likes.** What changes is only
## what the day plans against.
##
## **What a probe of a branch may not walk, the trunk's and the spur's search may fall back on**
## (`_path_by_the_rules()`, `_let_in()`): the streets beside open parks, then the main road. *"The
## starting area was sealed off completely and the only way out was alongside the main road, which
## basically ends the day"* (playtest 22): a day whose tree is not joined to the home is worse than a
## trunk on a bad street. A mid-block carriageway has no fallback, since it is never the only way
## anywhere: a street's two pavements are joined through the junction boxes at both ends of it. Nor has
## a park's ground: no route goes through a park.
func _ways(node: int) -> Array:
	var cached: Variant = _ways_cache.get(node)
	if cached != null:
		return cached
	var found: Array = []
	for edge: Array in _grid.neighbours(node):
		if not _kept.has(edge[0]) and not _is_off_the_growths_graph(edge[2]):
			found.append(edge)
	_ways_cache[node] = found
	return found

## **Mid-block crossings are not counted on, and the main road is not a route.** *(2026-09-13,
## PLAYTEST-69: "the routing should only cross the street at intersections. in block crossings are
## possible in game but shouldn't be counted on by the routing algorithm"; 2026-09-03, playtest 22:
## "a path should never go alongside the main road — main road by itself can be considered a
## blocker — paths can only cross the main road".)*
##
## A cell knows nothing about kerbs, so without this the corridor steps pavement → carriageway → far
## pavement in the middle of a street: `tests/probes/m129_zero_cost_line.gd` measured it doing so on
## 258 of 298 routes, 871 crossings in all.
##
## **Stated as a cell the growth may not enter rather than as a step it may not take**, which is the
## smaller rule and the stronger one: a route that walked *along* a carriageway would be worse than
## one that crossed it, and stating the spine as a step meant only refusing to walk its length while
## leaving its pavements and its road on the tree for a closure or a seal to find.
##
## **A junction box is kept whole — all nine cells of it — rather than the crosswalk tiles alone.**
## The box is as wide as the two streets that cross there (`StreetLattice.box_rect()`), which is
## three by three cells whatever their widths (`RouteCells`), and
## a cell is never half in it. Keeping the whole box is what the line is measured against —
## `tests/probes/m129_zero_cost_line.gd` takes a junction box as ground in one piece, *"which is
## exactly where a zebra or a signalled line stands"* — and keeping only the crosswalk cells would
## refuse the two corner cells a route turning at that junction has to pass through.
##
## **The tile's own type decides the carriageway, not its offset across the corridor.** A four-block
## calm zone is painted over the streets between its blocks, so those tiles sit at a road offset and
## are grass somebody walks on — *"an absorbed street is calm ground, not a closure"* — and a
## precinct is paved frontage to frontage with no carriageway at all.
##
## **The spine is the whole street and not only its road**, because the rule about it is that a
## route never goes *alongside* it: its pavements are as much the main road as its carriageway is.
func _is_off_the_growths_graph(tile: Vector2i) -> bool:
	if not _map:
		return false
	if _off_graph.is_empty():
		var tiles := _map.lattice().map_tiles()
		_off_graph_width = tiles.x
		_off_graph.resize(tiles.x * tiles.y)
	var index := tile.y * _off_graph_width + tile.x
	var known := _off_graph[index]
	if known != 0:
		return known == _TILE_OFF
	var off := _is_off_the_growths_graph_at(tile)
	_off_graph[index] = _TILE_OFF if off else _TILE_ON
	return off

## What `_is_off_the_growths_graph()` works out for a tile the first time it is asked, from whether the
## tile is shut ground, the lattice's bands (the `_BAND_*` bits of its cell), the nodes R2 keeps a route
## off (`_is_another_areas()`) and the tile's type, and from what the search lets in (`_let_in()`).
func _is_off_the_growths_graph_at(tile: Vector2i) -> bool:
	# **A used calm area the tree has been told to leave alone is not a route, the trunk's way past the
	# main road included.** *(PLAYTEST-140, statement 8: "no route of the day goes through it".)* Its ground
	# stays open (`CityMap.shut_calm()`, `is_shut()`) — she is stopped by the events placed there, not
	# by the tile — and unlike the spine it is never the only way anywhere: `ClosurePlanner.
	# calm_to_shut()` refuses to exclude an area whose exclusion would cut any ground off.
	if _map.is_shut(tile) or _is_a_barred_alley(tile):
		return true
	var facts := _band_facts_at(tile)
	if facts & _BAND_JUNCTION:
		return false
	if _is_another_areas(tile):
		return true
	if not _main_road_is_in and facts & _BAND_MAIN:
		return true
	if not facts & _BAND_ROAD:
		return false
	var type := _map.tile_at(tile)
	return type == GameEnums.TileType.ROAD or type == GameEnums.TileType.CROSSING

## Whether `tile` is a through-alley's, in a tree whose routes keep out of them: every day's, and not
## the generator's witness (`_ends_at_areas`), which would move every city's hard blockers with it.
func _is_a_barred_alley(tile: Vector2i) -> bool:
	return _ends_at_areas and _map.is_in_a_through_alley(tile)

## What every tile of the cell `tile` is in answers alike (`RouteCells`: a cell is one band of the
## lattice each way), as the `_BAND_*` bits: a junction's box, the main road's street, a street's
## carriageway band. Asked of the lattice and the street network the first time a cell is asked,
## which are the same for the tree's whole life; what stays a question of the tile is whether it is
## shut and what type it is.
func _band_facts_at(tile: Vector2i) -> int:
	var cells := _map.route_cells()
	var count := cells.count()
	if _band_facts.is_empty():
		_band_facts.resize(count.x * count.y)
	var cell := cells.cell_of(tile)
	var index := cell.y * count.x + cell.x
	var known := _band_facts[index]
	if known != 0:
		return known
	var facts := _BAND_KNOWN
	if _map.lattice().junction_at(tile) != Vector2i(-1, -1):
		facts |= _BAND_JUNCTION
	else:
		if _map.main_road_corridor() >= 0 \
				and _map.street_kind_at(true, tile) == GameEnums.StreetKind.MAIN:
			facts |= _BAND_MAIN
		var segment := _map.street_network().segment_containing(tile)
		if segment:
			var street := segment.section()
			if street.is_road(street.offset_at(tile.y if segment.horizontal else tile.x)):
				facts |= _BAND_ROAD
	_band_facts[index] = facts
	return facts

## **R2: whether `tile` is the ground of an open calm area, or on one of its streets while those are not
## let in** (`_let_in()`), the doorstep's own street and a destination's excepted. *(inbox #1950 in
## lilac-koala, the player: a street adjacent to a park is not on a route.)* A
## route to a park leaves its own park's corner by a step off a cell of that park's streets, which is
## the start of the probe and never a cell it steps onto, so the rule bars no first step.
func _is_another_areas(tile: Vector2i) -> bool:
	var node := _grid.node_at(tile)
	if node < 0 or _home.has(node):
		return false
	if _open_ground.has(node):
		return true
	return not _park_streets_are_in and _open_streets.has(node) and not _destination_street.has(node)

# --------------------------------------------------------------------- adoption ---

## Puts a probe's path into the tree and returns the whole route it stands for, as a chain of
## cells.
##
## The path itself is only the new stretch. Where it ended in a merge, the route continues down
## the parent chain to the doorstep, and **this colour is added to every node of that chain**:
## that is "the colours add up", and it is also what locks this area's other probe out of the
## shared stretch, since a node whose tail now carries the colour is no longer a merge. The home
## nodes themselves are never coloured and never appear in the returned route — a door is not a
## route.
func _adopt(path: Array[int], colour: int, ends_at_an_area := false) -> Array:
	for i in range(path.size() - 1):
		if not _parent.has(path[i]):
			_parent[path[i]] = path[i + 1]
			var below: Array[int] = _children.get(path[i + 1], [] as Array[int])
			below.append(path[i])
			_children[path[i + 1]] = below

	var nodes: Array[int] = path.duplicate()
	var at: int = nodes[nodes.size() - 1]
	# Bounded rather than trusted. The chain cannot cycle — a node's parent is set once, when it
	# joins, and always points at something already on the way home — but a hang here would be a
	# suite that prints nothing, so the one impossible case is the one worth bounding.
	while not _home.has(at) and _parent.has(at) and nodes.size() <= _grid.node_count():
		at = _parent[at] as int
		nodes.append(at)

	var route: Array[Vector2i] = []
	for i in nodes.size():
		var node := nodes[i]
		if _home.has(node):
			continue
		# A route's first cell is its end only where it ends at an area; where it does not (the
		# trunk, the spur), the cells it adds are ones a route runs through, and a cell it merely
		# passes keeps what it was.
		if ends_at_an_area:
			if i > 0:
				_through[node] = true
		elif not _colours.has(node):
			_through[node] = true
		var carried: Dictionary = _colours.get(node, {})
		carried[colour] = true
		_colours[node] = carried
		route.append(_grid.cell_of(node))
	_adopted.append(route)
	_resettle_the_tails()
	return route

## Recomputes every node's tail, from the doorstep outwards.
##
## **A tail is not the stretch that was just walked, it is everything hanging off it**, and this
## is the one piece of bookkeeping in the class that has to be transitive: adding a colour to a
## node adds it to the tail of every node that reaches home *through* it, including whole branches
## adopted earlier that merged into it further up, and including branches that will hang off it
## later.
##
## Recomputing the lot is O(the tree) a dozen times a day, which is nothing, and it is the version
## whose correctness can be read off the definition instead of argued about subtree by subtree.
func _resettle_the_tails() -> void:
	_tail.clear()
	var stack: Array[int] = []
	for node: int in _home:
		_tail[node] = {}
		stack.append(node)
	while not stack.is_empty():
		var node: int = stack.pop_back()
		for child: int in _children.get(node, [] as Array[int]):
			var tail: Dictionary = (_tail[node] as Dictionary).duplicate()
			for colour: int in (_colours.get(child, {}) as Dictionary):
				tail[colour] = true
			_tail[child] = tail
			stack.append(child)

# ------------------------------------------------------------------------ the trunk ---

## Guarantees the join between the doorstep and the rest of the tree, regardless of which street a
## branch's own random walk happened to reach home through. See the class doc, "The trunk", and
## `docs/DECISIONS.md`, M64: "grow the day's tree from the doorstep and exempt the trunk with it, so
## home-to-corridor is tree ground like any other."
##
## A no-op when nothing grew at all — there is no tree to join home to, and that day's
## walkability is somebody else's question (`ClosurePlanner.MIN_CALM_AREAS_REACHABLE`),
## not this one's.
func _grow_the_trunk() -> void:
	if _colours.is_empty():
		return
	var path := _path_by_the_rules(_trunk_path)
	if path.is_empty():
		return
	# `path` runs merge point first, home last (see `_trunk_path`) — the merge point is the end
	# that already carries a colour; the home end never does.
	_adopt(path, _any_colour_of(path[0]))

## **The order a way for the trunk or the spur is looked for in**: `search` on the graph every branch is
## grown on, then with the streets beside open parks let in, and only then with the main road let in as
## well. *(2026-09-03, playtest 22, the player: "a path should never go alongside the main road ... paths can
## only cross the main road".)* That is taken as the stronger of the two words the fallbacks go against, the
## other being that a street adjacent to a park is not on a route (inbox #1950 in lilac-koala), said of every
## route: a street beside a park costs her nothing on the last night. No search lets a park's ground in
## (`_is_another_areas()`).
func _path_by_the_rules(search: Callable) -> Array[int]:
	var found: Array[int] = []
	for fallback in 3:
		_let_in(fallback > 0, fallback > 1)
		found.assign(search.call())
		if not found.is_empty():
			break
	_let_in(false, false)
	return found

## The shortest way from any home node to the nearest cell already on the tree, oriented the way
## `_adopt()` expects — far end first, home last — exactly like a branch's own probe.
func _trunk_path() -> Array[int]:
	var previous := {}
	var queue: Array[int] = []
	for node: int in _home:
		previous[node] = -1
		queue.append(node)
	var head := 0
	while head < queue.size():
		var node: int = queue[head]
		head += 1
		if _colours.has(node):
			var path := _unwind(previous, node)
			path.reverse()
			return path
		for edge: Array in _ways(node):
			var next: int = edge[0]
			if previous.has(next):
				continue
			previous[next] = node
			queue.append(next)
	return []

## Joins a destination the day sends her to — the power station's front door — to the tree, so it is tree ground like a calm area's way in, which is what every
## guarantee about the day is stated over. A boundary crossing the spur takes is a door rather than
## wall (`RegionPlanner.plan_day`), nothing seals it (`SealPlanner`) and no closure lands on it
## (`ClosurePlanner`), all by the rules they already follow for the rest of the tree; the station's
## door is outside the home's region, so its spur always crosses at least one.
##
## **Grown after the branches and the trunk, and from nothing they rolled**: a breadth-first search
## from the destination's own tiles to the nearest cell already on the tree, the trunk's own shape
## run from the other end, adopted under the merge point's lowest colour. So the rest of the day's
## corridor is exactly what it would have been without it, and only the spur is added — the day is
## not bent toward the destination, the destination is joined to the day. Several tiles are one
## search, so the spur joins whichever of them is nearest the tree.
##
## **The spur keeps off the main road and off every open park's ground and streets** (R2) like a branch,
## the street its destination stands on excepted (`_destination_street`): a door on a park's street has no
## way that does not start along it. Where that leaves no way, it falls back on the streets beside
## parks and only then on the main road, in the order the trunk does (`_path_by_the_rules()`). A park's
## ground is in none of its searches.
##
## A no-op when nothing grew, or when the destination cannot reach the tree at all; the first leaves
## the day to `ClosurePlanner`'s calm areas kept reachable. **The second is not ruled out by the city being
## walkable**, since she may cross a park and the spur may not: every last night measured has its
## door on the tree, which is a measurement and not a guarantee. What helps it is the generator's rule that no
## two calm areas stand in each other's eight-block ring (`docs/CITY.md`, the table of calm ground): no
## street leaving a park's corner is another park's.
func _grow_a_spur_to(tiles: Array[Vector2i]) -> void:
	if _colours.is_empty() or not _grid:
		return
	var sources: Array[int] = []
	for tile in tiles:
		var node := _grid.node_at(tile)
		if node >= 0 and not sources.has(node):
			sources.append(node)
	if sources.is_empty():
		return
	_destination_street = _street_nodes_of(tiles)
	_forget_the_graph()
	var path := _path_by_the_rules(_spur_path.bind(sources))
	_destination_street = {}
	_forget_the_graph()
	if path.is_empty():
		return
	if path.size() == 1:
		return   # the destination's own ground is already on the tree
	_adopt(path, _any_colour_of(path[path.size() - 1]))
	_street_keys_built = false
	_street_keys.clear()
	_end_tiles_built = false
	_tint_end = null

## The nodes of the street each of `tiles` stands on. A street's rect holds no tile of a block, so none of
## them is a park's ground, whoever's street it is.
func _street_nodes_of(tiles: Array[Vector2i]) -> Dictionary:
	var found := {}
	for tile in tiles:
		var segment := _map.street_network().segment_containing(tile)
		if segment == null:
			continue
		for covered in _rect_tiles(segment.tile_rect()):
			var node := _grid.node_at(covered)
			if node >= 0:
				found[node] = true
	return found

## The shortest way from the destination's nodes to the nearest node already on the tree,
## destination first and merge point last, which is the orientation `_adopt()` expects of a probe.
##
## **Never through the home street.** Its nodes are not on the tree — a door is not a route — so a
## search from a destination beside it would otherwise walk straight across it to the tree on the
## far side, and `_adopt()` would give a home node a parent. The trunk hangs off that same home
## node, so its chain would run back into itself, and `_resettle_the_tails()`, which walks the tree
## outward from the home nodes, would never finish. The station's door stands at least
## `CityGenerator.POWER_STATION_MIN_BLOCKS_FROM_HOME` blocks from the home, so the guard costs it nothing.
func _spur_path(sources: Array[int]) -> Array[int]:
	var previous := {}
	var queue: Array[int] = []
	for node in sources:
		if _home.has(node):
			continue
		previous[node] = -1
		queue.append(node)
	var head := 0
	while head < queue.size():
		var node: int = queue[head]
		head += 1
		if _colours.has(node):
			var path := _unwind(previous, node)
			return path
		for edge: Array in _ways(node):
			var next: int = edge[0]
			if previous.has(next) or _home.has(next):
				continue
			previous[next] = node
			queue.append(next)
	return []

## Any one colour already carried at `node` — deterministic (the lowest), so the trunk's own
## colour does not depend on dictionary iteration order.
func _any_colour_of(node: int) -> int:
	var best := -1
	for colour: int in (_colours.get(node, {}) as Dictionary):
		if best == -1 or colour < best:
			best = colour
	return best

# ---------------------------------------------------------------------- asking ---

## Every cell on the tree, in no particular order — what the dusk map draws.
func cells() -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for node: int in _colours:
		found.append(_grid.cell_of(node))
	return found

## Builds `_street_keys` the first time anything asks a segment-level question. A node's cell
## resolves to a segment exactly when the cell is wholly street — `StreetNetwork.segment_
## containing` already tells a street tile from a junction or a block-interior one, and a cell
## never straddles that distinction (`RouteCells`).
func _ensure_street_keys() -> void:
	if _street_keys_built:
		return
	for node: int in _colours:
		if not _through.has(node):
			continue
		var segment := _map.street_network().segment_containing(_grid.any_tile_of(node))
		if segment:
			_street_keys[segment.key()] = true
	_street_keys_built = true

## Whether the tree touches the street `key` names — the streets `ClosurePlanner` may not close and
## `CityGenerator` may not take for a hard blocker. The tree crosses no open park (R2) and no
## through-alley, and the end cell of a route to a courtyard straddles its archway, which is ground
## with no street to protect. The witness (`for_the_run()`) may take an alley, and touches no street
## for that stretch.
func is_on_the_tree(key: Vector3i) -> bool:
	_ensure_street_keys()
	return _street_keys.has(key)

# --------------------------------------------------------- as the day's walk ---

## Every street the tree runs along, in `StreetNetwork.segments()`' order — `RouteSource`'s question,
## answered from `is_on_the_tree()`.
##
## Overrides RouteSource.streets_on_the_walk.
func streets_on_the_walk() -> Array[StreetNetwork.Segment]:
	var found: Array[StreetNetwork.Segment] = []
	for segment in _map.street_network().segments():
		if is_on_the_tree(segment.key()):
			found.append(segment)
	return found

## A tree answers for a whole street: a branch that is on it at all walks it end to end, so where
## along it the question is asked does not change the answer.
##
## Overrides RouteSource.walks_the_street.
func walks_the_street(segment: StreetNetwork.Segment, _along := -1) -> bool:
	return is_on_the_tree(segment.key())

## **An alley that opens onto the tree at either end is the way round a wall**, so the walk reaches
## it though no branch goes down it; one that touches the tree at neither end would only join
## two streets off it. The two streets are the ones its two mouths open onto, across its block.
##
## Overrides RouteSource.reaches_the_alley.
func reaches_the_alley(map: CityMap, rect: Rect2i) -> bool:
	var vertical := rect.size.x < rect.size.y
	var block := map.block_at(map.tile_rect_to_world(rect).get_center())
	var side_a: int = StreetNetwork.Side.NORTH if vertical else StreetNetwork.Side.WEST
	var side_b: int = StreetNetwork.Side.SOUTH if vertical else StreetNetwork.Side.EAST
	var segment_a := map.street_network().beside_block(block, side_a)
	var segment_b := map.street_network().beside_block(block, side_b)
	return (segment_a != null and is_on_the_tree(segment_a.key())) \
			or (segment_b != null and is_on_the_tree(segment_b.key()))

## The tiles of the cells the tree carries without running through them: where a route to a park ends,
## beside the park's own street (`_through`).
##
## Overrides RouteSource.end_tiles.
func end_tiles() -> Dictionary:
	if not _end_tiles_built:
		_end_tiles.clear()
		for node: int in _colours:
			if _through.has(node):
				continue
			for tile in _map.rect_tiles(_map.route_cells().rect_of(_grid.cell_of(node))):
				_end_tiles[tile] = true
		_end_tiles_built = true
	return _end_tiles

## Whether a branch runs along `tile`'s own cell: the cell's node is one the tree carries, which is
## `Corridor.carries_a_route()`'s depth zero read without building a corridor.
##
## Overrides RouteSource.carries_a_route.
func carries_a_route(tile: Vector2i) -> bool:
	if not _grid:
		return false
	var node := _grid.node_at(tile)
	return node >= 0 and _colours.has(node)

## **The street grain, where a tile has a street**: every tile of a street the tree runs along, and
## a tile on no street (a junction's box, a courtyard's archway) by its own cell —
## `Corridor.depth()` at zero, the two halves it answers at — **but for the stretch past a courtyard's
## archway that no route walks**, which is left plain (`ArchwayTintEnd`, a trial).
##
## Overrides RouteSource.marks_the_kerb_at.
func marks_the_kerb_at(tile: Vector2i) -> bool:
	var segment := _map.street_network().segment_containing(tile)
	if segment:
		return is_on_the_tree(segment.key()) and not _archway_tint_end().leaves_plain(segment, tile)
	return carries_a_route(tile)

## `_tint_end`, read off the adopted ways and the cells a way runs through the first time it is
## asked.
func _archway_tint_end() -> ArchwayTintEnd:
	if _tint_end == null:
		var run_through: Array[Vector2i] = []
		for node: int in _through:
			run_through.append(_grid.cell_of(node))
		_tint_end = ArchwayTintEnd.of(_map, _adopted, run_through)
	return _tint_end

## The home street, which the tree is grown from and nothing seals: the home is a notch with one
## exit, so sealing it seals her in.
##
## Overrides RouteSource.street_it_starts_in.
func street_it_starts_in() -> StreetNetwork.Segment:
	return _home_street

## The street lattice of the map the tree was grown on (`CityMap.street_network()`), for a corridor
## or a caller that names the streets the tree runs along.
func network() -> StreetNetwork:
	return _map.street_network()

## The grid the tree was grown on (`_grid`), null for a tree grown with no home street or no calm
## area to reach, which is how `Corridor.of()` tells an empty tree.
func reachability_grid() -> ReachabilityGrid:
	return _grid

## The tree's own corridor: what every placement of the day is stated against. Worked out once
## and kept, since it reads only what the tree grew, which nothing changes once it is grown, and what
## the corridor asks of the lattice (the street network, the run's absent streets), fixed for the
## run; the dawn's phases and every siting made as she walks are handed the one.
##
## Overrides RouteSource.corridor.
func corridor() -> Corridor:
	if _corridor == null:
		_corridor = Corridor.of(self)
	return _corridor

## Her doorstep.
##
## Overrides RouteSource.start.
func start() -> Vector2:
	return _map.doorstep_world_position() if _map else Vector2.INF

## Every junction a route passes through, and the junction at each end of every street the tree
## runs along: **every box a walk along a route might cross, and no promise that it does**.
##
## A junction is the only place a line may change from one pavement to the other, so a junction
## whose box is covered is a route cut in a way no amount of ground on either side can answer:
## `tests/probes/m129_zero_cost_line.gd` measured it as the shape that breaks more routes than
## every other shape together (135 of 298 routes, 401 of the cuts). The day's rules refuse a row
## the ground that would close one — see `RouteLineRule`, which keeps of this list the boxes a route
## cell stands in (`RouteLineGround`).
##
## **Both halves are needed and neither implies the other.** A street on the tree is a street a route
## runs along, and a route can leave it by a square or a courtyard's archway before its far box, so the
## street's two junctions are the boxes it meets, and a route cell need not stand inside either. And a
## route that crosses a junction from ground on no street contributes a junction no on-tree street
## names, because the cells either side of it resolve to no segment at all.
func junctions() -> Array[Vector2i]:
	_ensure_street_keys()
	var found := {}
	for key: Vector3i in _street_keys:
		var segment := _map.street_network().by_key(key)
		if segment:
			found[segment.a] = true
			found[segment.b] = true
	for node: int in _colours:
		var junction := _map.lattice().junction_at(_grid.any_tile_of(node))
		if junction != Vector2i(-1, -1):
			found[junction] = true
	var result: Array[Vector2i] = []
	for junction: Vector2i in found:
		result.append(junction)
	return result

## The streets just outside the corridor: not on the tree, and meeting one that is at a junction.
##
## **Kept junction-based rather than moved to grid depth, on purpose, and this is the one place
## the milestone's own "everything moves to cells" does not reach.** `gaps()` stays a street-level
## question stated over junctions — "a street of the tree crosses each of its two ends" — and its
## own docstring promises every gap is on the rim by construction. A grid-depth rim would break
## that promise the moment the tree can shortcut through calm ground: a gap street's own junction
## might sit two or three grid hops from the nearest on-tree cell if the shorter way there runs
## through a park, while still being exactly the street two tree strands cross at both ends. The
## rim a wall is placed against is a fact about **streets meeting at a junction**, which is what
## `_shuffled_candidates` and `CityGenerator`'s hard-blocker gate both actually ask about, so this
## answers at that grain rather than the cell's.
func rim() -> Array[Vector3i]:
	_ensure_street_keys()
	var found := {}
	for key: Vector3i in _street_keys:
		var segment := _map.street_network().by_key(key)
		if not segment:
			continue
		for junction: Vector2i in [segment.a, segment.b]:
			for candidate in _map.street_network().at_junction(junction):
				var beside := candidate.key()
				if _street_keys.has(beside) or _absent.has(beside):
					continue
				found[beside] = true
	var result: Array[Vector3i] = []
	for key: Vector3i in found:
		result.append(key)
	return result

## How far off the corridor every reachable node is, counted in grid steps. Zero is on the tree;
## `Corridor` is what turns this into the byte-a-tile answer placement actually asks.
func node_depths() -> Dictionary:
	var found := {}
	var frontier: Array[int] = []
	for node: int in _colours:
		found[node] = 0
		frontier.append(node)
	var hop := 0
	while not frontier.is_empty():
		hop += 1
		var next: Array[int] = []
		for node in frontier:
			for edge: Array in _grid.neighbours(node):
				var neighbour: int = edge[0]
				if found.has(neighbour):
					continue
				found[neighbour] = hop
				next.append(neighbour)
		frontier = next
	return found

## How far off the corridor every reachable **street** is, counted in turnings — the junction-graph
## question `node_depths()` answered before M69, kept for street ground specifically rather than
## replaced by the grid everywhere.
##
## **A street tile still answers at the grain of its whole street, not its own cell.** A route is
## a thin chain of cells now, but a street is walkable frontage to frontage — three cells wide —
## and a player on it can be anywhere across that width, on the side the tree's path happened to
## take or the other one. Answering street tiles from `node_depths()` instead would price two
## thirds of every on-tree street's own pavement as one turning further out than it is, which
## `Corridor.depth()` found by measurement: the share of costly rows landing on the corridor nearly
## halved the day this used the grid for streets too. Cells still answer the question they exist to
## answer — a courtyard's archway a route ends in reads as depth zero, which no street question could
## ever have told it.
func segment_depths() -> Dictionary:
	_ensure_street_keys()
	var found := {}
	var frontier: Array[Vector3i] = []
	for key: Vector3i in _street_keys:
		found[key] = 0
		frontier.append(key)
	var hop := 0
	while not frontier.is_empty():
		hop += 1
		var next: Array[Vector3i] = []
		for key in frontier:
			var segment := _map.street_network().by_key(key)
			if not segment:
				continue
			for junction: Vector2i in [segment.a, segment.b]:
				for candidate in _map.street_network().at_junction(junction):
					var beside := candidate.key()
					if found.has(beside):
						continue
					found[beside] = hop
					next.append(beside)
		frontier = next
	return found

## Whether a street is still in the lattice today, asked of the run-fixed absent set rather than
## of the grid: a segment a calm zone absorbed resolves to perfectly walkable (calm) ground, so the
## grid alone cannot tell it apart from a real street.
func _is_a_real_street(segment: StreetNetwork.Segment) -> bool:
	return not _absent.has(segment.key())

## The streets that sit **between two adjacent strands of the corridor**: one street of the tree
## crossing each end, and nothing of the tree on the street itself.
##
## What it is for: two strands of corridor running parallel with one free street between them are
## one wide route rather than two, so something goes in that street.
##
## **Directly adjacent means one street, and that is the whole definition.** Two strands two
## turnings apart have off-corridor ground between them, which is lethal or very costly on its own
## — so they are separated by the map and nothing has to be placed. Asking this question of
## anything wider invents a rule nobody asked for.
##
## **A strand is a stretch of corridor and not a branch**, so a single branch that runs out along
## one street and home along the next one down answers yes here. `branches_on()` is what tells two
## routes apart, and it is the telemetry's question rather than this one.
func gaps() -> Array[Vector3i]:
	var found: Array[Vector3i] = []
	for segment in _map.street_network().segments():
		var key := segment.key()
		if is_on_the_tree(key) or not _is_a_real_street(segment) or _area_streets.has(key):
			continue
		if _crossed_by_the_tree(segment.a, key.z) and _crossed_by_the_tree(segment.b, key.z):
			found.append(key)
	return found

## Whether a street of the tree runs across this junction at right angles to `along`.
##
## At right angles is what makes the two strands **parallel**. A tree street collinear with the
## connector is the corridor carrying straight on through the junction, which is one strand rather
## than two, and counting it would call every dead end off a route a gap.
func _crossed_by_the_tree(junction: Vector2i, along: int) -> bool:
	for segment in _map.street_network().at_junction(junction):
		if segment.key().z != along and is_on_the_tree(segment.key()):
			return true
	return false

## Which branches carry `tile`, sorted. Empty for a tile off the tree, which is what makes it
## meaningful to the telemetry — *she left one path and entered another* is only sayable because a
## count could not tell it apart from *she left the corridor*.
func branches_on(tile: Vector2i) -> Array[int]:
	var found: Array[int] = []
	var node := _grid.node_at(tile)
	if node >= 0 and _colours.has(node):
		for colour: int in (_colours[node] as Dictionary):
			found.append(colour)
	found.sort()
	return found


## **Every cell of the tree ahead of `at` along the branch through it**, as `cell -> how far she
## walks down the route to reach it`, out to `limit` pixels: every route through the cell holding
## `at`, walked the way that agrees with `heading`. Empty where `at` is off the tree.
##
## Empty when she is not standing on the tree at all, which is a real answer rather than a
## failure: a route is the ground she is offered, and she is allowed to be off it.
##
## **Which way is "ahead" is read off her heading against the route itself**, not assumed to be
## outbound. A route runs from the calm area to the doorstep (`Branch.routes`), so the walk out is
## toward the head of the array and the walk home is toward its tail, and the one that agrees with
## the direction she is actually travelling is the one taken. At a corner both neighbours can be
## off her heading; the better of the two is still the way the route goes, which is what puts a
## place round the corner she is about to turn.
func cells_ahead(at: Vector2, heading: Vector2, limit: float) -> Dictionary:
	var found := {}
	if not _grid or not _map:
		return found
	var her_tile := _map.world_to_tile(at)
	if branches_on(her_tile).is_empty():
		return found
	var her_cell := _grid.cell_of(_grid.node_at(her_tile))
	for branch in _branches:
		for route: Array in branch.routes:
			var index := route.find(her_cell)
			if index < 0:
				continue
			var step := _onward_from(route, index, heading)
			if step == 0:
				continue
			var travelled := 0.0
			var from := at
			var i := index + step
			while i >= 0 and i < route.size():
				var cell: Vector2i = route[i]
				var centre := cell_centre(cell)
				travelled += from.distance_to(centre)
				if travelled > limit:
					break
				from = centre
				if not found.has(cell) or travelled < float(found[cell]):
					found[cell] = travelled
				i += step
	return found

## **Whether `position` is ahead of `at` along the branch through `at`**, by any distance. True
## where the answer cannot be had (`at` is off the tree), so a place is left alone for a corner cut.
##
## **Ahead by any distance, not inside a band.** She is walking toward it, so the distance shrinks
## with every step; asking a band again would move a place she is about to reach.
##
## **True when the answer cannot be had.** Off the tree — a park cut, an alley, a thinned seal —
## there is no branch to be ahead on, and the honest answer there is to leave the place alone
## rather than to re-site it for a corner she is cutting.
func is_ahead(at: Vector2, heading: Vector2, position: Vector2) -> bool:
	var ahead := cells_ahead(at, heading, INF)
	if ahead.is_empty():
		return true
	return ahead.has(_cell_of(position))

## The world centre of a cell `cells_ahead()` names.
func cell_centre(cell: Vector2i) -> Vector2:
	return _map.route_cells().middle_of(cell)

## The cell of the grid that holds `position`, or `(-1, -1)` off the grid.
func _cell_of(position: Vector2) -> Vector2i:
	if not _grid or not _map:
		return Vector2i(-1, -1)
	var node := _grid.node_at(_map.world_to_tile(position))
	if node < 0:
		return Vector2i(-1, -1)
	return _grid.cell_of(node)

## How many cells down a route each way is looked at to tell which way she is going
## (`_onward_from()`).
const _ONWARD_LOOKAHEAD := 8

## Which way along `route` from `index` agrees with the direction she is travelling: `-1` toward
## the calm area, `+1` toward the doorstep, or `0` where the route has no neighbour to go to at
## all (a route one cell long, which is a calm area on the doorstep's own street).
##
## **Asked over `_ONWARD_LOOKAHEAD` cells rather than the next one**, because a route is a
## loop-erased walk and its next step is as often sideways as onward: a single-cell tangent flips
## from one direction to the other at every wiggle, so a place would read as ahead of her on one
## frame and behind her on the next. Looking a block down each way asks the question the walk is
## actually about — which end of this route is she heading for.
##
## **The nearer of the two ways, so a turn of her heading changes the answer only where the route
## doubles back.** Her heading's angle to each way moves by at most the turn she makes, so a
## heading more than 60 degrees nearer one way than the other keeps its answer through any turn of
## 30 degrees either side. Where the route doubles back inside the block each way is read over, its
## two ways are fewer than 60 degrees apart and a heading 30 degrees off one is as near the other:
## no answer could hold for both. A cell two routes share answers each route by its own two ways.
func _onward_from(route: Array, index: int, heading: Vector2) -> int:
	var here := cell_centre(route[index])
	var step := 0
	var best := -INF
	for candidate: int in [-1, 1]:
		var i: int = clampi(index + candidate * _ONWARD_LOOKAHEAD, 0, route.size() - 1)
		if i == index or (i - index) * candidate < 0:
			continue
		var toward: Vector2 = cell_centre(route[i]) - here
		if toward.length_squared() < 1.0:
			continue
		var score := toward.normalized().dot(heading)
		if score > best:
			best = score
			step = candidate
	return step

