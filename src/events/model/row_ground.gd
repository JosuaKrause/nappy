class_name RowGround
extends RefCounted
## **Which tiles a row may stand on today, and how many times over the day offers each**: one
## object for one walk, which scans the map once for each question a row asks and keeps the
## answer, and is handed to every placement that asks, at dawn and while she walks. So the city is
## scanned once a day for a question, and what is sited on her walk stands on the very ground the
## day was planned on.
##
## *(inbox #1156 in gray-dolphin: "have an object that contains the derived information -- don't
## rederive over and over again -- then pass that object around".)*
##
## **It is handed everything it asks**: the map; the walk's corridor (`Corridor`), or none for a
## walk with no routes, where a role asks nothing more than the row does; whether she sets off
## from the home's front door, whose street nothing then stands on
## (`DaySpec.keeps_the_home_streets_clear()`); how many times over a tile is offered (`Weights`); and
## whether a wall is one by what it costs to walk through, as a function. Whoever makes a ground
## names them. The game's are `EventScheduler.row_ground()`'s: the scheduler's own numbers and its
## own reading of a wall, neither of which this file names.
##
## **An answer is kept under the question, not under the row**, because almost every row in the
## catalogue asks the same one (a sidewalk, either side), so one scan serves most of a day. The
## scan is the expensive half: two passes over every tile of the right type, a sidewalk being five
## thousand of them, with a closure test, a doorstep test and a kerb test on each, while the dawn
## draw asks for every row a location weighs.
##
## **A ground lives exactly one walk.** Nothing it reads moves inside one: the grid is repainted
## and the day's closures and holds are on the map before the first question is asked. Kept past
## its walk it would answer for streets that have since been closed or held, which is why it is
## made for the walk and handed round rather than kept on the map.
##
## **An answer is handed out as it is kept**: a caller reads it and never changes it. Model: no
## node.

## **How many times over the day offers a tile to a row**: the numbers a ground is made with. Each
## is one or more, and a ground made with `Weights.new()` offers every tile once.
class Weights extends RefCounted:
	var _precinct := 1
	var _on_the_routes := 1
	var _rim := 1
	var _gap := 1
	var _deep := 1

	## The weights of one walk:
	##
	## - `precinct`: a tile of a precinct street, to any row, against an ordinary tile's once;
	## - `on_the_routes`: a tile of a street the routes run along, to friction and to a wall by its
	##   fit alone;
	## - `rim`: a tile on the rim of the routes, to a costly wall that does not end the day;
	## - `gap`: such a tile on the street joining two strands of the routes, on top of `rim`;
	## - `deep`: a tile two turnings or more off the routes, to a wall that ends the day.
	static func of(precinct: int, on_the_routes: int, rim: int, gap: int, deep: int) -> Weights:
		var weights := Weights.new()
		weights._precinct = precinct
		weights._on_the_routes = on_the_routes
		weights._rim = rim
		weights._gap = gap
		weights._deep = deep
		return weights

	func precinct() -> int:
		return _precinct

	func on_the_routes() -> int:
		return _on_the_routes

	func rim() -> int:
		return _rim

	func gap() -> int:
		return _gap

	func deep() -> int:
		return _deep

var _map: CityMap
var _corridor: Corridor
var _from_the_door := true
var _weights: Weights
## `(row: EventDef) -> bool`: whether a wall is one by what it costs to walk through, and so
## pulled along the wall band's gradient, rather than by its fit alone (`_times_for_role()`).
var _wall_by_cost: Callable
## The question a row asks -> every tile that answers it, once for each time it is offered
## (`Array[Vector2i]`), in the map's own order.
var _tiles := {}
## The same question -> tile -> how many times it is offered.
var _offers := {}
## The question a row asks for a role -> tile -> how many times it is offered.
var _role_offers := {}
## The home street's tile rect, asked once a ground (`_doorstep()`).
var _doorstep_rect := Rect2i()
var _doorstep_is_known := false
## Where a car called to a front has a road on this map (`roads()`).
var _roads: RoadsToAFront
## The question a row asks -> the tiles its scan refused for paving alone (`fronts_short_of_road()`).
var _short_of_road := {}

## The ground of a walk on `map` routed by `corridor` (null for a walk with no routes), setting off
## from the home's front door or not (`from_the_door`), each tile offered as often as `weights`
## says, a wall told by `wall_by_cost`.
func _init(map: CityMap, corridor: Corridor, from_the_door: bool, weights: Weights,
		wall_by_cost: Callable) -> void:
	_map = map
	_corridor = corridor
	_from_the_door = from_the_door
	_weights = weights
	_wall_by_cost = wall_by_cost

## **How many times over this ground offers a tile**, as it was made (`Weights`). A judge of
## locations weighs a location by the same numbers where a tile's weight is a location's too (a
## precinct street, the street between two strands of the routes:
## `RuledLocationGround.scale()`), so they are said once, by whoever made the ground.
func weights() -> Weights:
	return _weights

## **Whether `def` is a wall by what it costs to walk through**, as whoever made the ground reads
## it (the function it was handed): what the ground's own role weights ask, and a judge of
## locations with them (`RuledLocationGround.scale()`).
func is_a_wall_by_cost(def: EventDef) -> bool:
	var by_cost: bool = _wall_by_cost.call(def)
	return by_cost

# ---------------------------------------------------------------- questions ---

## **Every tile `def` may stand on today, once for each time the day offers it**, in the map's own
## order, a tile's copies together. The order matters to whoever rolls an index into it: a day has
## to be reproducible from its seed. `side` is the lane of the sidewalk asked for
## (`EventDef.Pavement`), or the row's own where it is under zero; it is typed `int` because a
## cross-script enum parameter does not always match the type Godot infers for a value read off
## another script's property.
##
## **Five kinds of ground are refused outright**, by construction rather than as a repair once
## something has landed there:
##
## - **a closed street**, which nobody can get to, so the day would hold an event for nothing;
## - **a held one** (`CityMap.is_held_at()`): not closed but spoken for, a hard seal's segment, a
##   region wall or door, or a segment bordering the home block;
## - **the home block's own interior**;
## - **the street the front door opens onto**, on a walk that sets off from that door
##   (`ClosurePlanner.home_street()`). The home is a notch with one exit, so the walk from the
##   doorstep to the first junction is the one stretch of a day she does not choose to be on, and a
##   thing standing on it is not a route decision, it is a tax. The segment rather than a radius: a
##   radius is a number somebody has to tune and it stops at an arbitrary distance down a street,
##   and a segment ends at the junction where the choice is made. The escape comes out of the
##   service exit on the side of the block and never uses that door
##   (`RouteSource.street_it_starts_in()`), so its ground keeps that street;
## - **a standing street tree's own ground.** The trees are the city's and fixed for the run while
##   the events are the day's, so the day is what yields. *(2026-09-12, the player: "events can only
##   be placed where no trees are (except for the fallen tree which must empty out one tree lot)".)*
##   The footprint rather than the trunk tile, because the ground a tree's shadow reaches over is
##   ground a van would be standing in. The fallen tree needs no exception here: it arrives as a
##   closure or a hard seal, and both hold their whole street already.
##
## **And the lane the row does not want** (`_wants_this_side()`).
##
## **A precinct is a retail street**, so it carries more of the day than a length of ordinary
## sidewalk does: it is where the cafés, the market stalls and the street musicians are, and each of
## its tiles is offered `Weights.precinct()` times over. Weighting the ground rather than adding a
## rule keeps everything that reads the answer working unchanged.
##
## **What fills its sidewalk and keeps to its house is refused a tile from which it would pass the corner**
## (`ends_at_its_corners()`), on its ground or as it is drawn: the restaurant's tables and the dug-up sidewalk among them.
## **And what shuts its sidewalk without keeping to a house is refused one from which it would shut the crossing
## street's too** (`_keeps_the_corner_open()`): a parked vehicle, and the market stall where the sidewalks are narrow. Kept
## under a question of its own for the same reason as the next.
##
## **Anything `EventDef.takes_no_corner()` is refused a corner**, kept under a question of its own so the
## scan stays shared with every row that has no orientation to get wrong on one: a tile whose two
## coordinates are both inside a street belongs to two streets at once, and there is no single
## street left for a spread to lie across or be centered on.
##
## **A row that burns its front is refused the power station's** (`EventDef.burns_its_front()`): the
## station's facade is drawn whole whatever its building's condition says, its transformer yard
## has no wall at all for the burnt building's red arrow to end on, and it is the last night's
## building. Kept under its own question, so a poster crew asking for the same lane keeps the
## station's front.
##
## **A row that burns its front is refused one whose street has too little road for the engine it
## calls** (`RoadsToAFront.is_short_of_road()`): one on a pedestrian street, which has none, and one that
## paving cuts off within the road its engine needs (`RoadsToAFront.ROOM_BUT_FOR_ITS_LENGTH` and its length) with no such length of road on the other side either.
## They are kept apart (`fronts_short_of_road()`) for the fire her walk lays where it offers no other.
func tiles_for(def: EventDef, side: int = -1) -> Array[Vector2i]:
	var wanted: int = def.sidewalk_lane() if side < 0 else side
	var scanned := _scanned(def, wanted)
	# What fills its sidewalk takes no corner either, so it is filtered here.
	if not def.takes_no_corner() and not _can_reach_a_corner(def):
		return scanned
	var question := _question(def, wanted)
	if not _tiles.has(question):
		var without_corners: Array[Vector2i] = []
		for tile in scanned:
			if not _is_refused_at_a_corner(def, tile):
				without_corners.append(tile)
		_tiles[question] = without_corners
	var kept: Array[Vector2i] = _tiles[question]
	return kept

## `tiles_for()`'s answer as `tile -> how many times it is offered`: what a caller asks whether a
## tile is the row's ground, or how strongly a stretch of ground draws the row, without walking the
## whole city's list.
func offers_for(def: EventDef, side: int = -1) -> Dictionary:
	var wanted: int = def.sidewalk_lane() if side < 0 else side
	var question := _question(def, wanted)
	if not _offers.has(question):
		var offers := {}
		for tile in tiles_for(def, wanted):
			offers[tile] = int(offers.get(tile, 0)) + 1
		_offers[question] = offers
	var kept: Dictionary = _offers[question]
	return kept

## **The tiles `def` may stand on when the day places it for `role`**, as `tile -> how many times
## it is offered`; a tile the role refuses is not in it.
##
## **The role is part of the question, and it is answered the way the precinct weight is**: by how
## many times a tile is offered (`_times_for_role()`), on top of what `offers_for()` gives it, so a
## wall is kept off the routes and friction drawn onto them without a rule downstream. Rows that
## ask the same question for the same role share the answer: what ends the day is part of the
## question, since the wall band has a gradient, and so is whether a wall is one by cost, since two
## rows alike in everything else can still disagree about the rim.
##
## **No row that stands only in alleys stands in one she has to walk down**, and nothing here has to
## refuse it: no route goes through an alley (`RouteTree`), so every alley is ground she chooses to
## enter, which is where a risk with no telegraph she could see coming, a robbery, is fair.
##
## With no corridor, or for a row the day does not place for a role
## (`GameEnums.BlockerRole.NONE`), the answer is `offers_for()`'s.
func offers_for_role(def: EventDef, role: GameEnums.BlockerRole) -> Dictionary:
	if _corridor == null or role == GameEnums.BlockerRole.NONE:
		return offers_for(def)
	var by_cost := is_a_wall_by_cost(def)
	var question := "%s|%d|%s|%s" % [_question(def, def.sidewalk_lane()), role, def.ends_the_day(),
			by_cost]
	if not _role_offers.has(question):
		var offers := {}
		var open := offers_for(def)
		for tile: Vector2i in open:
			var times := _times_for_role(tile, role, def.ends_the_day(), by_cost)
			if times > 0:
				offers[tile] = int(open[tile]) * times
		_role_offers[question] = offers
	var kept: Dictionary = _role_offers[question]
	return kept

## **Whether the day places `def` for `role` on `tile`**: `offers_for_role(def, role).has(tile)`,
## answered for that one tile, with none of the whole-city scan and pass over its tiles that the
## first ask of a question makes (the scan is 25 to 80 ms and the pass 15 to 20 ms on a city of this
## size). A caller that asks about the tiles of a place, the ground a unit's draw judges its
## locations on, pays for those and no others. Exact: it reads what the scan and the role pass read
## (`_is_open_to()`, `_times_for_role()`), tile by tile, so the two answers agree on every tile of
## the map.
func offers_for_role_at(def: EventDef, role: GameEnums.BlockerRole, tile: Vector2i) -> bool:
	if not _is_open_to(def, def.sidewalk_lane(), tile):
		return false
	if _corridor == null or role == GameEnums.BlockerRole.NONE:
		return true
	return _times_for_role(tile, role, def.ends_the_day(), is_a_wall_by_cost(def)) > 0

## **The fronts `tiles_for(def)` refuses for want of road and for nothing else**, each once, in the
## map's own order: the second choice of a fire her walk lays (`SitedGround.short_of_road()`). Empty for
## a row that burns no front.
func fronts_short_of_road(def: EventDef) -> Array[Vector2i]:
	if not def.burns_its_front():
		return [] as Array[Vector2i]
	_scanned(def, def.sidewalk_lane())
	var question := _scan_question(def, def.sidewalk_lane())
	var kept: Array[Vector2i] = _short_of_road[question]
	return kept

## Where a car called to a front has a road on this ground's map.
func roads() -> RoadsToAFront:
	if not _roads:
		_roads = RoadsToAFront.new(_map)
	return _roads

# ------------------------------------------------------------------ the scan ---

## Whether `tile` is one `tiles_for(def, side)` lists: of a kind `def` stands on, none of the five
## refusals above, and no corner for a spread. What `_scan()` decides tile by tile, asked of one.
func _is_open_to(def: EventDef, side: int, tile: Vector2i) -> bool:
	if not _map.in_bounds(tile) or not def.ground_kinds().has(_map.tile_at(tile)):
		return false
	if _map.is_closed(tile) or _doorstep().has_point(tile) or _map.is_held_at(tile) \
			or _map.is_on_home_block(tile) or _map.fixtures().refused_tiles().has(tile) \
			or _station_of(def).has_point(tile + Vector2i.UP) \
			or not _wants_this_side(tile, side) \
			or (def.burns_its_front() and roads().is_short_of_road(tile)):
		return false
	return not _is_refused_at_a_corner(def, tile)

## What `def` asks of the ground when it wants `side`: rows that ask the same thing share one
## answer. A spread asks for no corner on top of what its scan asks (`_scan_question()`), what fills its sidewalk for
## none it would pass, by what it stands as, and a parked vehicle long enough to reach over one for none near it, by its
## own length and by which vehicles it may be.
func _question(def: EventDef, side: int) -> String:
	var question := _scan_question(def, side) + ("|no-corner" if def.takes_no_corner() else "")
	if def.body().fills_as() != &"":
		question += "|ends-%s" % def.body().fills_as()
	if not _can_reach_a_corner(def):
		return question
	var body := def.body()
	return "%s|corner-clear-%s-%s-%s" % [question, body.vehicles(), body.half_along_its_street(false),
			body.half_along_its_street(true)]

## What `def` asks of the scan when it wants `side`: the kinds of tile it stands on, the lane of
## the sidewalk (a parked vehicle is put where what stands at the kerb is, so the two share a scan), and
## whether it burns the front it stands at, which two of the refusals turn on.
func _scan_question(def: EventDef, side: int) -> String:
	if side == EventDef.Pavement.PARKED:
		side = EventDef.Pavement.AT_THE_KERB
	return "%s|%d%s" % [def.ground_kinds(), side, "|burns" if def.burns_its_front() else ""]

## The scan's answer for `def` wanting `side`, corners included, kept under the scan's own question.
func _scanned(def: EventDef, side: int) -> Array[Vector2i]:
	var question := _scan_question(def, side)
	if not _tiles.has(question):
		_tiles[question] = _scan(def, side)
	var kept: Array[Vector2i] = _tiles[question]
	return kept

## Every tile of the kinds `def` stands on that `tiles_for()` does not refuse, a precinct's tile
## `Weights.precinct()` times over.
func _scan(def: EventDef, side: int) -> Array[Vector2i]:
	var doorstep := _doorstep()
	var refused := _map.fixtures().refused_tiles()
	var station := _station_of(def)
	var precinct := _weights.precinct()
	var burns := def.burns_its_front()
	var open: Array[Vector2i] = []
	var short_of_road: Array[Vector2i] = []
	for type in def.ground_kinds():
		for candidate in _map.tiles_of_type(type as GameEnums.TileType):
			if _map.is_closed(candidate) or doorstep.has_point(candidate) \
					or _map.is_held_at(candidate) or _map.is_on_home_block(candidate) \
					or refused.has(candidate) \
					or station.has_point(candidate + Vector2i.UP) \
					or not _wants_this_side(candidate, side):
				continue
			if burns and roads().is_short_of_road(candidate):
				short_of_road.append(candidate)
				continue
			open.append(candidate)
			if _map.street_kind_at(true, candidate) == GameEnums.StreetKind.PEDESTRIAN \
					or _map.street_kind_at(false, candidate) == GameEnums.StreetKind.PEDESTRIAN:
				for _extra in precinct - 1:
					open.append(candidate)
	if burns:
		_short_of_road[_scan_question(def, side)] = short_of_road
	return open

## The tiles of the home street on a walk that sets off from the home's front door, else none.
func _doorstep() -> Rect2i:
	if not _doorstep_is_known:
		if _from_the_door:
			var home_street := ClosurePlanner.home_street(_map)
			if home_street:
				_doorstep_rect = home_street.tile_rect()
		_doorstep_is_known = true
	return _doorstep_rect

## The power station's tiles for a row that burns its front, else none. In tiles:
## `CityMap.power_station_blocks()` names the station's two blocks.
func _station_of(def: EventDef) -> Rect2i:
	if def.burns_its_front() and _map.has_power_station():
		return _map.lattice().blocks_rect(_map.power_station_blocks())
	return Rect2i()

## A tile whose two coordinates are **both** inside a street: a junction, belonging to two streets
## at once. A spread's look and its place on the sidewalk band both give up there, for there is no
## single street left for it to lie across or be centered on.
func _is_a_corner(tile: Vector2i) -> bool:
	var offsets := _map.corridor_offsets(tile)
	return offsets.x >= 0 and offsets.y >= 0

## Whether `def` is refused `tile` for a junction's corner it stands in or reaches over: a spread on the corner
## itself, what keeps to its house where it would pass the corner (`ends_at_its_corners()`), and what shuts its own
## sidewalk where it leaves her too little of the crossing street's (`_keeps_the_corner_open()`).
func _is_refused_at_a_corner(def: EventDef, tile: Vector2i) -> bool:
	if def.takes_no_corner() and _is_a_corner(tile):
		return true
	if not ends_at_its_corners(_map, def.body(), _map.tile_to_world(tile)):
		return true
	return _can_reach_a_corner(def) and not _keeps_the_corner_open(def, tile)

## **Whether what fills its sidewalk, standing with its middle at `at` on `map`, ends at its house's corner at the latest**,
## at both ends of its street: from its middle to the junction box there is at least as far as it reaches that way, on its
## ground or in what is drawn of it (`BodySpec.reach_from_a_corner()`), so nothing of it lies on or is drawn over the
## crossing street's sidewalk. On a street running up the screen it is drawn higher than its ground, so it stands further
## from the corner at the top end than at the bottom one. Every other body, and ground off every street or in a junction,
## is not asked. Asked of a tile here and of the place of a seal's body before the body is built
## (`SealPlanner._would_pass_a_corner()` along a street, `_body_in_a_mouth()` at a mouth of the tutorial's walk).
static func ends_at_its_corners(map: CityMap, body: BodySpec, at: Vector2) -> bool:
	if body.fills_as() == &"":
		return true
	var offsets := map.corridor_offsets(map.world_to_tile(at))
	if (offsets.x >= 0) == (offsets.y >= 0):
		return true
	var vertical := offsets.x >= 0
	var crossing := map.lattice().cross_streets(vertical)
	var into := crossing.into_px(at.y if vertical else at.x)
	var reach := body.reach_from_a_corner(vertical)
	return reach.x <= into - crossing.width_px() and reach.y <= crossing.period_px() - into

## Whether what shuts its sidewalk, parked along it (`EventDef.Pavement.PARKED`) or solid on its own ground
## (`BodySpec.stands_on_its_ground()`), is so long that it shuts the crossing street's too from the tile beside a
## junction: what `_keeps_the_corner_open()` is asked of, so that no shorter one costs the ask. What keeps to its house is
## not asked: it passes no corner at all (`ends_at_its_corners()`), which leaves her all of the crossing sidewalk.
func _can_reach_a_corner(def: EventDef) -> bool:
	if def.body().keeps_to_its_house():
		return false
	if def.sidewalk_lane() != EventDef.Pavement.PARKED and not def.body().stands_on_its_ground():
		return false
	return def.body().half_along_its_street(false) \
			> Tuning.TILE_SIZE * 0.5 + _map.lattice().narrowest_sidewalk_px() - SidewalkStance.HER_WIDTH

## **Whether `def` on `tile` leaves her the crossing street's sidewalk at both ends of its street**: what
## lies between the tile's middle and the junction box, and the sidewalk of the crossing street inside the box, less
## half the length of the body that would stand there, is as wide as she is (`SidewalkStance.HER_WIDTH`). On a corner
## itself it does not, and off every street, in a square, there is no corner to shut.
func _keeps_the_corner_open(def: EventDef, tile: Vector2i) -> bool:
	var offsets := _map.corridor_offsets(tile)
	if (offsets.x >= 0) == (offsets.y >= 0):
		return offsets.x < 0
	var vertical := offsets.x >= 0
	var crossing := _map.lattice().cross_streets(vertical)
	var at := _map.tile_to_world(tile)
	var past := crossing.into_px(at.y if vertical else at.x) - crossing.width_px()
	var nearest := minf(past, crossing.period_px() - crossing.width_px() - past)
	var reach := def.on_the_street_at(at).body().half_along_its_street(vertical)
	return nearest + crossing.sidewalk_px() - reach >= SidewalkStance.HER_WIDTH

## Whether `tile` is the lane of the sidewalk `side` names (`EventDef.Pavement`).
##
## Almost every row says `ANY` and this is a free `true`. The rows that do not are placement
## questions rather than balance ones: a parked van belongs beside a road rather than in a traffic
## lane the crowd will drive straight through, and a lorry reversing into a yard belongs with its
## back to a wall. A tile with no building side at all (`CityMap.pavement_inward()` answering
## zero: a square, a junction box) is no lane of any side.
##
## `AGAINST_THE_BUILDING` asks for two things and the second is about the *art*: there has to be
## a real building on the far side, and it has to be **east or west**, because the silhouettes
## that back into things are drawn side-on and a sprite cannot face north. A frontage the lorry
## would have to reverse into sideways is not one it can be drawn reversing into, and half the
## sidewalks in the city are still eligible.
##
## `AT_THE_FRONT` is the south face's own lane, the one side a front is drawn on: the burning
## building's own side, since the building it catches on is drawn burnt afterwards, and what a
## siting on her walk asks for a row that pastes a front. **The tile behind has to be on the map
## as well as read `BUILDING`**, because `CityMap.tile_at()` reads anything off the map as
## `BUILDING`: without the bounds check the north sidewalk of the map's northmost street, with
## nothing behind it but the edge of the world, passes as a front.
func _wants_this_side(tile: Vector2i, side: int) -> bool:
	if side == EventDef.Pavement.ANY:
		return true
	var inward := _map.pavement_inward(tile)
	if inward == Vector2i.ZERO:
		return false
	if side == EventDef.Pavement.AT_THE_FRONT:
		return inward == Vector2i.UP and _map.in_bounds(tile + inward) \
				and _map.tile_at(tile + inward) == GameEnums.TileType.BUILDING
	if side == EventDef.Pavement.AT_THE_KERB or side == EventDef.Pavement.PARKED:
		# The kerb lane is the one whose *road* side is actually road: on a two-tile sidewalk
		# that is the inner of the two, and asking the tiles rather than the offset keeps it true
		# of a crossing or a closed carriageway.
		return _map.is_street(tile - inward) \
				and _map.tile_at(tile - inward) != GameEnums.TileType.SIDEWALK
	return inward.y == 0 \
			and _map.tile_at(tile + inward) == GameEnums.TileType.BUILDING

# ------------------------------------------------------------------ the role ---

## How many times over a tile is offered because of what the day is placing there, on top of what
## the scan gives it.
##
## Zero means the tile is not offered at all, and there is exactly one case of it: **a wall never
## stands on ground a route runs along.** Every other preference here is a weight, because a weight
## cannot starve a row of ground and a filter can. What makes this one safe to state absolutely is
## that the rest of the city stays available to it: a wall wants its own band, it settles for
## anywhere else off the routes, and only the routes themselves are refused.
##
## **The refusal is per sidewalk and the rest of the band is per street**, which is the one place
## those two grains differ on purpose. `Corridor.depth()` answers a street tile for its whole
## street, because what a *price* is stated over is ground the player may be anywhere across; where
## a thing may **stand** is the narrower question, and a branch runs along one sidewalk of a street
## rather than down the middle of it. So `Corridor.carries_a_route()` is what closes the ground,
## and the sidewalk **across the street from a route** is where a very costly wall **wants** to be:
## *"the market stall should appear on the other side of the street where for some reason no event
## was chosen"* (PLAYTEST-77). What keeps a wide row off it is the width rule: a wall across the
## street whose reach covers the route's own sidewalk is refused that ground by
## `RouteSidewalkRule._leaves_the_routes_sidewalk_open()`.
##
## **The wall band has a gradient in it, and the gradient is the instruction**: the ground off the
## paths ranges from *very costly* to *deadly*. Stray one turning and it is expensive; stray further
## and it ends the day. So a **very costly** wall is pulled to the rim and a **lethal** one is
## pulled past it. Both keep the whole off-corridor city as a weight rather than a filter, so
## neither can be starved of ground on a day whose corridor happens to be most of the map.
##
## **The rim has two members and they are the same thing seen from the two grains.** One is a
## turning she might wrongly take, one street out (`depth() == 1`); the other is the far side of the
## street she is already on (`depth() == 0` with no route along it), which is the nearest ground to
## the route there is and the one she can read without leaving her own line. A wall is what bounds
## the corridor, and both of those bound it from somewhere she can see. That is why the costly
## weight is `away <= 1` rather than a turning exactly: the far sidewalk carries `Weights.rim()`
## like a turning does.
##
## The **lethal** half keeps its own gradient rather than joining that: it is pulled past the rim by
## `Weights.deep()`, and the far sidewalk is inside the rim, so a lethal row is no likelier there
## than at any other single turning.
##
## **And one street inside the rim is worth more than the rest of it.** A gap is the single street
## two adjacent strands of today's corridor are joined by, so it is the one piece of rim that is
## *inside* the day's own plan rather than beside it: with nothing on it the two strands are one
## wide easy region and choosing between them is not a choice. It is a **weight on top of the rim
## weight** (`Weights.gap()`) rather than a rule that closes every gap: a gap is likelier than an
## ordinary turning to carry something and never certain to, which is the variety the design asks
## for.
##
## **It applies to the costly half of the wall band and not to the lethal half.** A gap is on the
## rim by construction, so a lethal row's weight there is 1 against `Weights.deep()` further out,
## and multiplying that by the gap weight would make a gap the best lethal ground in the city and
## level the deep band with the corridor. The gradient's own sentence is the rule: stray one turning
## and it is expensive, stray further and it ends the day. So what stands in a gap is very
## expensive, and the deadly end stays where it was put.
##
## **A wall by fit alone skips the gradient entirely and reads like friction beyond the one
## refusal every wall keeps** (`by_cost`, the question the ground is handed, asked once a row
## rather than once a tile): a silent, narrow body earns no distance-before-she-commits pull, so it
## is weighted onto a tile of a route's street exactly as friction is, and left at one copy
## everywhere else, never pulled to the rim, never pushed past it.
func _times_for_role(tile: Vector2i, role: GameEnums.BlockerRole, lethal: bool,
		by_cost: bool) -> int:
	var away := _corridor.depth(tile)
	match role:
		GameEnums.BlockerRole.WALL:
			if _corridor.carries_a_route(tile):
				return 0
			if not by_cost:
				return _weights.on_the_routes() if away == 0 else 1
			if lethal:
				return _weights.deep() if away >= 2 else 1
			if away > 1:
				return 1
			return _weights.rim() * (_weights.gap() if _corridor.is_in_a_gap(tile) else 1)
		GameEnums.BlockerRole.FRICTION:
			return _weights.on_the_routes() if away == 0 else 1
		_:
			return 1
