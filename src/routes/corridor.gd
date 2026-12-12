class_name Corridor
extends RefCounted
## The ground today's routes run through, as a question that can be asked about a **tile**.
##
## The words are `docs/CITY.md`, "The words for it"; the tree they are stated against is
## `RouteTree`.
##
## `RouteTree` grows on `ReachabilityGrid` nodes now (M69), and every placement decision in this
## game is about a tile — so this is still the one translation between the two, and a street tile
## and a block-interior tile keep being told apart by two different questions on purpose.
##
## **A street tile answers at the grain of its whole street; anything else answers at the grain of
## its own cell.** A route is a thin chain of cells now, but a street is walkable frontage to
## frontage — three cells wide — and a player on it can be on either side of the specific line the
## tree's path happened to draw through it. Answering a street tile from the cell grid instead was
## tried and measured: the share of costly rows landing on the corridor nearly halved, because two
## thirds of every on-tree street's own pavement priced as one turning further out than it was.
## `RouteTree.segment_depths()` is the street-level question, asked exactly as it was before M69;
## `RouteTree.node_depths()` is the cell-level one, and it is what answers correctly for a park cut
## or an alley the tree actually takes — ground no street question could ever have told apart from
## the rest of the same park.
##
## Three answers, and the middle one is the one the design is built on:
##
## - **`INSIDE`** — the tile's street, or its own cell where it has no street, is on the tree. This
##   is where **friction** goes: *"benign blockers go on the route… to make it more challenging /
##   force the player to think their route through better."*
## - **`RIM`** — one turning further out. This is where a **wall** goes, and the adjacency is the
##   whole of why: a wall bounds the corridor, so it has to be visible from beside the ground the
##   wrong turning would have crossed. A lethal thing several turnings away bounds nothing.
## - **`AWAY`** — everywhere else. Still legal ground for a wall (a wall further out bounds less;
##   it does not bound the wrong thing), and never legal ground for friction to be *aimed* at.
##
## **And since the off-corridor ground stopped being merely unweighted, there is a fourth thing to
## ask and it is a number rather than a name.** *(2026-08-31: "areas that outside the paths should
## have blocking events all over — we don't want the player to step in those areas and it ranges
## from very costly to deadly.")* `depth()` is how far off the routes a tile is, in **grid steps**:
## zero inside, one on the rim, and upwards. The three names above are the first two values and
## everything else, kept because they are what the design is written in.
##
## **And one place inside the rim is asked about by name.** `is_in_a_gap()` is the street a
## player switches strands through — the rim is a band round the whole corridor, and a gap is a
## hole in the middle of it. It is a *further* preference inside the rim rather than a fourth band,
## which is why it is a question of its own and not another value of `depth()`. A gap is still a
## **street** by its own definition (`RouteTree.gaps()`), so this one question still goes through
## `StreetNetwork.segment_containing` rather than the grid.
##
## **A tile that is on no street still has an answer**, which is the part that had to be got right
## rather than assumed, and the grid gets it for free: sixteen rows of the catalogue stand on
## alley, park, square or courtyard ground, and every one of those tiles resolves to a node exactly
## like a street tile does.
##
## `INSIDE` wins over `RIM` wherever a tile could be both, because the corridor is a *place she is
## meant to walk* and the rim is defined as what is beside it.
##
## **And one question is asked at the cell grain about a street tile after all**, which is not a
## contradiction of the paragraph above but the other half of it: `carries_a_route()` answers
## whether the tree runs along *this* sidewalk. A **price** is stated over a whole street because a
## player may be anywhere across it; **where a thing may stand** is narrower, since a branch runs
## along one sidewalk rather than down the middle. `depth()` is the first question and
## `carries_a_route()` the second, and a caller that confuses them either prices two thirds of every
## on-tree street wrong or refuses a wall the far side of the street it belongs on.

## The grid the tree this corridor answers for was grown on. `null` for an empty tree, which
## answers `AWAY` everywhere without needing a special case anywhere below.
var _grid: ReachabilityGrid
## The lattice of the map the tree was grown on (`CityMap.street_network()`), which names the
## street a tile is on. Set with `_grid`, so an empty tree's corridor needs none.
var _network: StreetNetwork
## Node id -> how many grid steps off the tree it is, `DEEP` where the grid never reached it from
## the tree at all. A `PackedByteArray` indexed by node id rather than a `Dictionary`: node ids are
## dense over `0 ..< grid.node_count()`, and `EventScheduler` asks `depth()` of every sidewalk in
## the city once per role, so the lookup per tile is an array index rather than a `Dictionary`'s
## hash; no suite measures the difference. Used for a tile with no street of its own; see the class doc for why a street tile is answered a different way.
var _node_depth := PackedByteArray()
## Segment key -> how many turnings off the corridor that whole street is. See
## `RouteTree.segment_depths()`.
var _segment_depth := {}
## The streets between two adjacent strands of corridor, as a set. See `RouteTree.gaps()`.
var _gaps := {}
## The junctions today's routes cross. See `RouteTree.junctions()` and `route_junctions()`.
var _junctions: Array[Vector2i] = []
## The street the routes start in, the one the front door opens onto. See
## `street_it_starts_in()`.
var _home_street: StreetNetwork.Segment = null

## `walked_sidewalks()`'s answer and the map it was worked out for.
var _walked_sidewalks: Array = []
var _walked_for: CityMap = null

## The corridor of a tree. An empty tree gives a corridor that answers `AWAY` everywhere, which
## is the right answer rather than a special case: a day with no reachable calm has no route for
## anything to be inside or outside of.
static func of(tree: RouteTree) -> Corridor:
	var corridor := Corridor.new()
	if not tree or not tree.reachability_grid():
		return corridor
	corridor._grid = tree.reachability_grid()
	corridor._network = tree.network()
	corridor._node_depth = PackedByteArray()
	corridor._node_depth.resize(corridor._grid.node_count())
	corridor._node_depth.fill(DEEP)
	var depths := tree.node_depths()
	for node: int in depths:
		corridor._node_depth[node] = mini(int(depths[node]), DEEP)
	corridor._segment_depth = tree.segment_depths()
	for key in tree.gaps():
		corridor._gaps[key] = true
	corridor._junctions = tree.junctions()
	corridor._home_street = tree.street_it_starts_in()
	return corridor

## The junctions today's routes cross or may cross — `RouteTree.junctions()`, carried here because
## every placement decision is stated against a `Corridor` rather than against the tree itself. It
## names the far end of every street on the tree, which a route may leave short of; the line rules
## keep only the boxes a route cell stands in (`RouteLineGround`), and `_is_beside_the_routes()` asks
## the whole list.
##
## It is a list of **junction coordinates** rather than a question about a tile, which is the one
## place this class answers in the tree's own units: the rule stated over it (`RouteLineRule`)
## floods a whole junction **box** with the sidewalks she walks to it, and a box is six tiles
## square. A per-tile answer would say *this tile is in a route
## junction* and could not say *that crossing is still open*, which is the whole question.
func route_junctions() -> Array[Vector2i]:
	return _junctions

## **The street the routes start in**: the one the front door opens onto
## (`RouteTree.street_it_starts_in()`), null for an empty tree. The tree does not carry it, since a
## door is not a route and every branch ends on it; it is still the first stretch of every route
## she walks, so the line rule takes it as an arm of her line at its two junction boxes
## (`RouteLineRule`). Nothing that counts the day's distinct routes asks it.
func street_it_starts_in() -> StreetNetwork.Segment:
	return _home_street

## How many grid steps off the corridor a tile is. Zero is on it, one is the rim, and it counts
## outwards; `DEEP` is the answer for ground the day's routes cannot reach at all or for a tile off
## the lattice entirely.
##
## **The cap is what makes this small and it is also the design.** Beyond a couple of turnings the
## player is not straying, she is somewhere else, and pricing the fourth turning differently from
## the third would be a gradient nobody can feel — so the range saturates and the constant says
## where.
func depth(tile: Vector2i) -> int:
	if not _grid:
		return DEEP
	var segment := _network.segment_containing(tile)
	if segment:
		return mini(int(_segment_depth.get(segment.key(), DEEP)), DEEP)
	var node := _grid.node_at(tile)
	if node < 0:
		return DEEP
	return _node_depth[node]

## Whether the tree itself runs along this tile's **own cell** — the question `depth()` deliberately
## does not answer for a street tile.
##
## `depth()` answers a street tile at the grain of its whole street, because a price is a fact about
## ground a player may be anywhere across. **Where a thing may *stand* is a different question**: a
## street's six tiles are a sidewalk cell, a road cell and a sidewalk cell, the growth graph refuses
## the road cells between two junctions, and a branch therefore runs along *one* sidewalk of a
## street rather than down the middle of it. So the sidewalk across the street from a route is
## ground the route never touches, although the street it belongs to is the route's own — which is
## exactly where a wall belongs. The kerb tint does not follow this grain: it marks the whole
## street, both kerb lines (`City.tint_the_route()`, which asks the tree's `RouteTree.marks_the_kerb_at()`, `depth()` at zero), so that which of a
## street's two sidewalks the route walks is not painted on the ground.
##
## It is the depth map read at the cell grain rather than a second structure: a node the tree
## carries is a node at depth zero, by construction in `RouteTree.node_depths()`.
func carries_a_route(tile: Vector2i) -> bool:
	if not _grid:
		return false
	var node := _grid.node_at(tile)
	return node >= 0 and _node_depth[node] == 0

## The sidewalks the day's routes are actually walked along, with the geometry the width rule asks
## about: `[segment, the band's tile rect, the same rect in world space]`
## (`RouteSidewalkRule._leaves_the_routes_sidewalk_open()` asks it of every counted row). Worked out
## once per map and kept, since the corridor is the day's.
func walked_sidewalks(map: CityMap) -> Array:
	if _walked_for != map:
		var found: Array = []
		for segment in map.street_network().segments():
			var rect := segment.tile_rect()
			if depth(rect.position) != 0:
				continue
			var walked := 0
			for band in sidewalk_bands(rect, segment.horizontal):
				if not _walks_along(band):
					continue
				walked += 1
				found.append([segment, band, map.tile_rect_to_world(band)])
			# A street on the corridor whose tree cells are neither of its sidewalks: the whole
			# street is the honest question there, and it is the question the rule asked before.
			# The growth graph has no mid-block carriageway cell in it, so this is unreachable
			# today rather than merely rare -- it is here so the guarantee cannot quietly lapse if
			# that ever changes.
			if walked == 0:
				found.append([segment, rect, map.tile_rect_to_world(rect)])
		_walked_sidewalks = found
		_walked_for = map
	return _walked_sidewalks

## The two sidewalk bands of a street's own tile rect, in the order the corridor runs across it
## (`walked_sidewalks()` and `WalkGround` ask it of a street).
static func sidewalk_bands(rect: Rect2i, horizontal: bool) -> Array[Rect2i]:
	var across := Vector2i.DOWN if horizontal else Vector2i.RIGHT
	var size := Vector2i(rect.size.x, Tuning.SIDEWALK_WIDTH) if horizontal \
			else Vector2i(Tuning.SIDEWALK_WIDTH, rect.size.y)
	var far := across * (Tuning.STREET_WIDTH - Tuning.SIDEWALK_WIDTH)
	return [Rect2i(rect.position, size), Rect2i(rect.position + far, size)]

## Whether a route's cell stands on any tile of `band` (`walked_sidewalks()` keeps the bands this
## answers yes for).
func _walks_along(band: Rect2i) -> bool:
	for y in range(band.position.y, band.end.y):
		for x in range(band.position.x, band.end.x):
			if carries_a_route(Vector2i(x, y)):
				return true
	return false

## Whether a tile is on one of the streets that run **between two adjacent strands of the
## corridor** — the single street a player switches routes through.
##
## `RouteTree.gaps()` is what it means and why; this is that question asked about a tile, which is
## what a placement is stated in. Every gap is on the rim, so this is a refinement of `depth() == 1`
## rather than a fourth band — what a caller does with it is a *further* preference inside the rim.
## A gap is a **street** by definition, so a tile that belongs to none (a junction, or a block
## interior) answers no here even where its cell is on the rim.
func is_in_a_gap(tile: Vector2i) -> bool:
	if _gaps.is_empty():
		return false
	var segment := _network.segment_containing(tile)
	return segment != null and _gaps.has(segment.key())

## **Which of the three views `segment` is in** (`PlacementView.View`, inbox #1185 in gentle-owl), the one
## definition every location of the street is told at dawn (`DayLocations.lay_out()`):
##
## - **on the route** where a route runs along the street, both its sidewalks — the street's grain,
##   which the player's example asks for: a restaurant drawn on one side leaves the side across it a
##   subset to draw from (inbox #1185 in gentle-owl), so the street as a whole is the route's;
## - **route-adjacent** where it is beside the routes (`_is_beside_the_routes()`): off them, one of
##   its two junctions on the list of `route_junctions()`: a box a route crosses (a junction a park
##   or alley cut crosses included) or the far end of a street a route runs along, which it may leave
##   short of;
## - **off the route** everywhere else, and everywhere for a corridor with no tree.
##
## *Read as, the orchestrator's and open to correction:* the street grain and the junctions a park or
## alley cut crosses (forks 1(a) and 1(b) of the placement proposal).
func view_of(segment: StreetNetwork.Segment) -> int:
	if not _grid:
		return PlacementView.View.OFF_THE_ROUTE
	if int(_segment_depth.get(segment.key(), DEEP)) == 0:
		return PlacementView.View.ON_THE_ROUTE
	if _is_beside_the_routes(segment):
		return PlacementView.View.ROUTE_ADJACENT
	return PlacementView.View.OFF_THE_ROUTE

## **Which of the three views ground beyond the streets is in**: an alley, an open lot's cell or a
## junction box (`DayLocations`), by the nearest of its tiles to the routes (`depth()`): on the route
## where a route runs over any of them, route-adjacent one grid step off, off the route further. The
## grid's own grain, which tells an alley or a park cut the routes take apart from the rest of the
## same lot.
func view_of_ground(tiles: Rect2i) -> int:
	var nearest := DEEP
	for y in range(tiles.position.y, tiles.end.y):
		for x in range(tiles.position.x, tiles.end.x):
			nearest = mini(nearest, depth(Vector2i(x, y)))
	if nearest == 0:
		return PlacementView.View.ON_THE_ROUTE
	if nearest == 1:
		return PlacementView.View.ROUTE_ADJACENT
	return PlacementView.View.OFF_THE_ROUTE

## **Whether `segment` is beside the routes**: a street no route runs along (its whole street is off
## the tree, `depth()` above zero) one of whose two junction boxes is on the list of
## `route_junctions()`, a box a route crosses or the far end of a street a route runs along. Where
## dawn stands day 13's roadblocks and the task's swap takes a section, close to her way and off it
## (inbox #1185 in gentle-owl).
func _is_beside_the_routes(segment: StreetNetwork.Segment) -> bool:
	if int(_segment_depth.get(segment.key(), DEEP)) == 0:
		return false
	if _junction_set.is_empty():
		for junction in _junctions:
			_junction_set[junction] = true
	return _junction_set.has(segment.a) or _junction_set.has(segment.b)

## `_junctions` as a set, made the first time `_is_beside_the_routes()` asks.
var _junction_set := {}

## As far off the corridor as this answers. Anything at or past it is simply *elsewhere*.
const DEEP := 3
