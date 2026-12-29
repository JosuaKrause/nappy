extends RefCounted
## `RowGround`, which tiles a row may stand on and how many times over each is offered, on a
## hand-drawn map (`StreetMap.full()`, the whole lattice of streets round blocks that are all
## building, with one block's interior painted alley). It is handed a stand-in corridor that answers
## what the role asks of the routes (how far off them a tile is, whether a route runs along it,
## whether it is in a gap), weights of the suite's own, each a different number so an answer says
## which one made it, and a wall question of the suite's own, where the game hands the scheduler's
## (`EventScheduler.row_ground()`). The rows are plain data, built here. **One case builds a generated
## city (`MapCache`)**: the refusal of a power station's front can only be compared with the whole
## answer on a map that has a power station, which the hand-drawn one does not. One interaction each:
##
## - **An answer is kept**: the same question asked again, by the row or by another row that asks
##   the same thing, is given the very answer the first was, and a row that asks for another lane
##   is given another.
## - **A row placed for no role, or on a walk with no routes, is offered every tile once.**
## - **Friction is drawn onto the routes' streets**: a tile of a street a route runs along
##   `on_the_routes` times, whichever sidewalk, and any other tile once.
## - **A wall never stands on a tile a route runs along.** A costly one is offered the rim `rim`
##   times, the far sidewalk of a route's street and a turning one street out alike, a gap `gap`
##   times that, and ground further out once; one that ends the day is offered ground two turnings
##   out `deep` times and the rim once; a wall by its fit alone is offered what friction is.
## - **A parked vehicle never shuts the crossing street's sidewalk**: one so long that it would leave her
##   under 28px of it is refused the tile beside the junction and offered the next one, on the game's
##   streets and on the player's, where each street's tiles and sidewalks are another width. No row of
##   the catalogue is that long, so the vehicle is drafted here.
## - **What fills its sidewalk ends at its house's corner at the latest**: the restaurant's tables and the dug-up
##   sidewalk, on both kinds of street and at both ends; the market stall, which keeps off the corner tile alone, takes
##   the first tile.
## - **A front that burns keeps to a street with road for the engine** (`RoadsToAFront.is_short_of_road()`,
##   whose own suite says when a street has): one on a pedestrian street, or cut off by paving at both ends,
##   is refused and kept apart as the fire's second choice, and a row that burns nothing is offered it.

const StreetMap := preload("res://tests/fixtures/street_map.gd")
const MapCache := preload("res://tests/city_map_cache.gd")
## A generated city with a power station.
const GENERATED_SEED := 4242

const ON_THE_ROUTES := 5
const RIM := 3
const GAP := 2
const DEEP := 7
## A block well inside the map, its interior painted alley.
const ALLEY_BLOCK := Vector2i(3, 3)

## A corridor that answers for the tiles it was told about, and `Corridor.DEEP` off the routes for
## every other.
class _Routes extends Corridor:
	var _away := {}
	var _on_a_route := {}
	var _in_a_gap := {}

	## `tile` is `away` turnings off the routes; a route runs along it where `carries`; it is on a
	## street joining two strands of the routes where `in_a_gap`.
	func put(tile: Vector2i, away: int, carries := false, in_a_gap := false) -> void:
		_away[tile] = away
		if carries:
			_on_a_route[tile] = true
		if in_a_gap:
			_in_a_gap[tile] = true

	## Overrides Corridor.depth.
	func depth(tile: Vector2i) -> int:
		return int(_away.get(tile, Corridor.DEEP))

	## Overrides Corridor.carries_a_route.
	func carries_a_route(tile: Vector2i) -> bool:
		return _on_a_route.has(tile)

	## Overrides Corridor.is_in_a_gap.
	func is_in_a_gap(tile: Vector2i) -> bool:
		return _in_a_gap.has(tile)

var _map: CityMap
## Rows that are walls by their fit alone, as the suite's wall question answers.
var _by_fit: Array[EventDef] = []

func run(t: TestRunner) -> void:
	_map = StreetMap.full()
	var origin := Lattices.game().block_rect(ALLEY_BLOCK).position
	for y in range(origin.y, origin.y + Lattices.across().block()):
		for x in range(origin.x, origin.x + Lattices.up().block()):
			_map.set_tile(Vector2i(x, y), GameEnums.TileType.ALLEY)
	_test_an_answer_is_kept(t)
	_test_no_role_and_no_routes_offer_every_tile_once(t)
	_test_friction_is_drawn_onto_the_routes_streets(t)
	_test_a_wall_never_stands_on_a_route(t)
	_test_a_long_vehicle_keeps_a_corner_open(t)
	_test_what_fills_a_sidewalk_ends_at_its_houses_corner(t)
	_test_a_tile_asked_alone_is_answered_as_the_whole_map_is(t)
	_test_a_front_that_burns_has_road_for_its_engine(t)

## A row that stands on `type`, in the lane `side` of a sidewalk, one that ends the day when `lethal`.
func _row(type: GameEnums.TileType, side := EventDef.Pavement.ANY, lethal := false) -> EventDef:
	var draft := EventDraft.new("", Lattices.game())
	draft.ground([type] as Array[int])
	draft.in_the_lane(side)
	if lethal:
		draft.lethal(LethalSpec.at_its_core())
	return draft.build()

## A row on a sidewalk drawn as a spread across its street, refused a corner.
func _spread_row() -> EventDef:
	var draft := EventDraft.new("", Lattices.game())
	draft.ground([GameEnums.TileType.SIDEWALK] as Array[int])
	draft.body(BodySpec.none().as_a_spread())
	return draft.build()

## A row on a sidewalk that leaves the burnt shell, refused the power station's front.
func _burning_row() -> EventDef:
	var draft := EventDraft.new("", Lattices.game())
	draft.ground([GameEnums.TileType.SIDEWALK] as Array[int])
	draft.aftermath(Aftermath.none().scarring(EventCatalogue.BURNT_SHELL_ID))
	return draft.build()

## The ground of a walk on the suite's map routed by `routes`, with the suite's weights, a precinct
## weighing nothing more, and its wall question: a row is a wall by cost unless `_by_fit` holds it.
func _ground(routes: Corridor) -> RowGround:
	return RowGround.new(_map, routes, false,
			RowGround.Weights.of(1, ON_THE_ROUTES, RIM, GAP, DEEP),
			func(row: EventDef) -> bool: return not _by_fit.has(row))

## Six sidewalk tiles of the ground's own, and what the stand-in corridor says of each: `[on a
## route, across the street from it, a turning out, in a gap a turning out, two turnings out, far
## off]`.
func _six_tiles(routes: _Routes) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	var sidewalks := _ground(null).tiles_for(_row(GameEnums.TileType.SIDEWALK))
	for i in 6:
		tiles.append(sidewalks[i * 40])
	routes.put(tiles[0], 0, true)
	routes.put(tiles[1], 0)
	routes.put(tiles[2], 1)
	routes.put(tiles[3], 1, false, true)
	routes.put(tiles[4], 2)
	return tiles

func _test_an_answer_is_kept(t: TestRunner) -> void:
	var ground := _ground(_Routes.new())
	var one := _row(GameEnums.TileType.SIDEWALK)
	var another := _row(GameEnums.TileType.SIDEWALK)
	var at_the_kerb := _row(GameEnums.TileType.SIDEWALK, EventDef.Pavement.AT_THE_KERB)
	var first := ground.tiles_for(one)
	t.check(not first.is_empty(), "a sidewalk row has ground on the streets (%d tiles)" % first.size())
	t.check(is_same(first, ground.tiles_for(one)), "asked again, a row is given the answer it was given")
	t.check(is_same(first, ground.tiles_for(another)),
			"and a row that asks the same thing is given that answer too")
	t.check(is_same(ground.offers_for(one), ground.offers_for(another)),
			"as it is tile by tile")
	t.check(is_same(ground.offers_for_role(one, GameEnums.BlockerRole.FRICTION),
			ground.offers_for_role(another, GameEnums.BlockerRole.FRICTION)),
			"and for a role")
	var kerb := ground.tiles_for(at_the_kerb)
	t.check(not kerb.is_empty() and kerb.size() < first.size(),
			"a row that asks for the kerb's lane is given the kerb's tiles alone (%d of %d)"
			% [kerb.size(), first.size()])
	t.check(is_same(ground.tiles_for(one, EventDef.Pavement.AT_THE_KERB), kerb),
			"which is what a row asked about that lane is given")

func _test_no_role_and_no_routes_offer_every_tile_once(t: TestRunner) -> void:
	var routes := _Routes.new()
	var tiles := _six_tiles(routes)
	var row := _row(GameEnums.TileType.SIDEWALK)
	var ground := _ground(routes)
	var open := ground.offers_for(row)
	var once := 0
	for tile: Vector2i in open:
		if int(open[tile]) == 1:
			once += 1
	t.check(once == open.size() and open.size() == ground.tiles_for(row).size(),
			"with a precinct weighing nothing more, every tile is offered once (%d)" % open.size())
	t.check(is_same(ground.offers_for_role(row, GameEnums.BlockerRole.NONE), open),
			"a row placed for no role is offered the same")
	var unrouted := _ground(null)
	t.check(is_same(unrouted.offers_for_role(row, GameEnums.BlockerRole.WALL),
			unrouted.offers_for(row)), "and so is any role on a walk with no routes")
	t.check(open.has(tiles[0]), "the tile a route runs along among them")

func _test_friction_is_drawn_onto_the_routes_streets(t: TestRunner) -> void:
	var routes := _Routes.new()
	var tiles := _six_tiles(routes)
	var offers := _ground(routes).offers_for_role(_row(GameEnums.TileType.SIDEWALK),
			GameEnums.BlockerRole.FRICTION)
	t.check(int(offers[tiles[0]]) == ON_THE_ROUTES and int(offers[tiles[1]]) == ON_THE_ROUTES,
			"friction is offered both sidewalks of a route's street as often as the routes weigh")
	t.check(int(offers[tiles[2]]) == 1 and int(offers[tiles[4]]) == 1 and int(offers[tiles[5]]) == 1,
			"and every tile off the routes once")

func _test_a_wall_never_stands_on_a_route(t: TestRunner) -> void:
	var routes := _Routes.new()
	var tiles := _six_tiles(routes)
	var ground := _ground(routes)
	var costly := _row(GameEnums.TileType.SIDEWALK)
	var lethal := _row(GameEnums.TileType.SIDEWALK, EventDef.Pavement.ANY, true)
	var by_fit := _row(GameEnums.TileType.SIDEWALK)
	_by_fit = [by_fit]
	var wall := GameEnums.BlockerRole.WALL
	var walls: Array[EventDef] = [costly, lethal, by_fit]
	for row in walls:
		t.check(not ground.offers_for_role(row, wall).has(tiles[0]),
				"no wall is offered a tile a route runs along")
	var for_costly := ground.offers_for_role(costly, wall)
	t.check(int(for_costly[tiles[1]]) == RIM and int(for_costly[tiles[2]]) == RIM,
			"a costly wall is offered the rim, across the street from a route and a turning out alike")
	t.check(int(for_costly[tiles[3]]) == RIM * GAP, "a gap as often again as a gap weighs")
	t.check(int(for_costly[tiles[4]]) == 1 and int(for_costly[tiles[5]]) == 1,
			"and ground further out once")
	var for_lethal := ground.offers_for_role(lethal, wall)
	t.check(int(for_lethal[tiles[4]]) == DEEP and int(for_lethal[tiles[5]]) == DEEP,
			"a wall that ends the day is offered ground two turnings out and beyond")
	t.check(int(for_lethal[tiles[1]]) == 1 and int(for_lethal[tiles[2]]) == 1
			and int(for_lethal[tiles[3]]) == 1, "and the rim once, a gap included")
	var for_fit := ground.offers_for_role(by_fit, wall)
	t.check(int(for_fit[tiles[1]]) == ON_THE_ROUTES and int(for_fit[tiles[2]]) == 1
			and int(for_fit[tiles[3]]) == 1 and int(for_fit[tiles[4]]) == 1,
			"a wall by its fit alone is offered what friction is, off the route's own tiles")
	_by_fit = []

## A silent vehicle parked along its street that reaches `reach` px along it either way.
func _parked(reach: float, lattice: StreetLattice) -> EventDef:
	var draft := EventDraft.new("", lattice)
	draft.ground([GameEnums.TileType.SIDEWALK] as Array[int])
	draft.body(BodySpec.solid(GroundShape.segment(reach - 22.0, 22.0)).walked_round().parked()
			.parked_along_its_street())
	draft.in_the_lane(EventDef.Pavement.PARKED)
	return draft.build()

## **A vehicle parked beside a junction leaves her the crossing street's sidewalk**, 28px of it to walk along. One that
## reaches 70px along its street leaves, from the tile beside the junction box, the 16px to the box and the crossing
## sidewalk's width less those 70: 10px on streets of square tiles (64px), 18 and 26 on the player's (72 and 80px). Each is
## refused, and the next tile, 32px further from the box, is offered. A delivery van's 22px is offered the first.
func _test_a_long_vehicle_keeps_a_corner_open(t: TestRunner) -> void:
	# The lattice, whether the vehicle's street runs across the screen, and what it leaves from the tile beside the box.
	for case: Array in [
		[Lattices.square_tiles(), false, 10], [Lattices.square_tiles(), true, 10],
		[Lattices.the_players_streets(), false, 18], [Lattices.the_players_streets(), true, 26],
	]:
		var lattice: StreetLattice = case[0]
		var across: bool = case[1]
		var left: int = case[2]
		var map := SpanningStreets.map_of(lattice)
		var ground := RowGround.new(map, null, false, RowGround.Weights.new(), Callable())
		var long := ground.offers_for(_parked(70.0, lattice))
		var short := ground.offers_for(_parked(22.0, lattice))
		var segment := SpanningStreets.street_of(lattice, across)
		var rect := segment.tile_rect()
		var length := rect.size.x if across else rect.size.y
		for curb in segment.section().curb_lanes():
			for from_the_end in 2:
				for end: int in [from_the_end, length - 1 - from_the_end]:
					var tile := rect.position + (Vector2i(end, curb) if across else Vector2i(curb, end))
					var name := "%d tiles from a junction on a street running %s with %.0fpx sidewalks crossing it" % [
							from_the_end, "across" if across else "up",
							lattice.cross_streets(not across).sidewalk_px()]
					t.check(long.has(tile) == (from_the_end > 0), "a vehicle reaching 70px is %s %s, where it leaves %dpx"
							% ["offered" if from_the_end > 0 else "refused", name, left + 32 * from_the_end])
					t.check(short.has(tile), "a vehicle reaching 22px is offered %s" % name)

## **What fills its sidewalk ends at its house's corner at the latest** (inbox #2847 in gentle-sparrow: "they should at most
## be flush"), on its ground and as it is drawn, on a street of either kind and at both its ends. The tiles' middles lie 16,
## 48, 80 and 112px from the junction box. The restaurant's tables reach 80px either way on a street running across, so the
## third tile from either box is the first that takes them. Up the screen their planter is drawn 65px up from their middle
## and their ground 44px down it: the third tile is the first below a crossing, the second above one. The dug-up sidewalk,
## 69px either way across and 77px and 52px up, takes the third everywhere. The two are of two lengths and neither is given
## the other's answer.
func _test_what_fills_a_sidewalk_ends_at_its_houses_corner(t: TestRunner) -> void:
	var lattice := Lattices.the_players_streets()
	var ground := RowGround.new(SpanningStreets.map_of(lattice), null, false, RowGround.Weights.new(), Callable())
	# The row, whether its street runs across the screen, and the first tile from the box at the street's low end (the left
	# one, or the top one) and from the box at its high end that takes it, counted from 0.
	for case: Array in [
		["cafe_tables", true, 2, 2], ["cafe_tables", false, 2, 1],
		["construction", true, 2, 2], ["construction", false, 2, 2],
	]:
		var id: String = case[0]
		var across: bool = case[1]
		var offers := ground.offers_for(Shipped.rows().by_id(id))
		var segment := SpanningStreets.street_of(lattice, across)
		var rect := segment.tile_rect()
		var length := rect.size.x if across else rect.size.y
		for curb in segment.section().curb_lanes():
			for end in 2:
				var first: int = case[2 + end]
				for from_the_box in 4:
					var along := from_the_box if end == 0 else length - 1 - from_the_box
					var tile := rect.position + (Vector2i(along, curb) if across else Vector2i(curb, along))
					t.check(offers.has(tile) == (from_the_box >= first), "%s is %s %d tiles from the %s box on a street running %s"
							% [id, "offered" if from_the_box >= first else "refused", from_the_box,
							"low" if end == 0 else "high", "across" if across else "up"])
	t.check(not is_same(ground.offers_for(Shipped.rows().by_id("cafe_tables")),
			ground.offers_for(Shipped.rows().by_id("construction"))), "each is answered by its own length")
	var stalls := ground.offers_for(Shipped.rows().by_id("market_stall"))
	for across: bool in [true, false]:
		var segment := SpanningStreets.street_of(lattice, across)
		var rect := segment.tile_rect()
		var curb: int = segment.section().curb_lanes()[0]
		var first := rect.position + (Vector2i(0, curb) if across else Vector2i(curb, 0))
		t.check(stalls.has(first), "the market stall is offered the first tile on a street running %s"
				% ("across" if across else "up"))

## **A tile asked alone is answered as the whole map is**: `offers_for_role_at()` says of every tile
## of the map, and of a few off it, what `offers_for_role().has()` does, for every lane of the
## sidewalk, an alley row and a lethal one, a spread (refused a corner) and one that burns its front
## (refused the power station's), every role, with the routes' stand-in corridor and with none. On
## the hand-drawn map and on a generated one, the only kind that has a power station. What the unit
## draw asks of the ground instead of the scan of the whole city.
func _test_a_tile_asked_alone_is_answered_as_the_whole_map_is(t: TestRunner) -> void:
	var hand_drawn := _map
	var generated: CityMap = MapCache.of(GENERATED_SEED)
	t.check(generated.has_power_station(), "the generated map has a power station to refuse")
	var asked := 0
	var offered_tiles := 0
	var differing := 0
	for map in [hand_drawn, generated] as Array[CityMap]:
		_map = map
		var routes := _Routes.new()
		_six_tiles(routes)
		var by_fit := _row(GameEnums.TileType.SIDEWALK)
		var spread := _spread_row()
		var burning := _burning_row()
		_by_fit = [by_fit]
		var rows: Array[EventDef] = [by_fit, _row(GameEnums.TileType.SIDEWALK),
				_row(GameEnums.TileType.SIDEWALK, EventDef.Pavement.AT_THE_KERB),
				_row(GameEnums.TileType.SIDEWALK, EventDef.Pavement.AGAINST_THE_BUILDING),
				_row(GameEnums.TileType.SIDEWALK, EventDef.Pavement.AT_THE_FRONT),
				_row(GameEnums.TileType.SIDEWALK, EventDef.Pavement.ANY, true),
				_row(GameEnums.TileType.ALLEY), spread, burning]
		var roles: Array[GameEnums.BlockerRole] = [GameEnums.BlockerRole.NONE,
				GameEnums.BlockerRole.FRICTION, GameEnums.BlockerRole.WALL,
				GameEnums.BlockerRole.SET_PIECE]
		if map != hand_drawn:
			rows = [by_fit, spread, burning]
			roles = [GameEnums.BlockerRole.NONE, GameEnums.BlockerRole.WALL]
		var size := Lattices.game().map_tiles()
		var grounds: Array[RowGround] = [_ground(routes), _ground(null)]
		for ground in grounds:
			for row in rows:
				for role in roles:
					var whole := ground.offers_for_role(row, role)
					offered_tiles += whole.size()
					for y in range(-2, size.y + 2):
						for x in range(-2, size.x + 2):
							var tile := Vector2i(x, y)
							asked += 1
							if ground.offers_for_role_at(row, role, tile) != whole.has(tile):
								differing += 1
		t.check(_ground(null).offers_for_role(burning, GameEnums.BlockerRole.NONE).size()
				< _ground(null).offers_for_role(_row(GameEnums.TileType.SIDEWALK),
						GameEnums.BlockerRole.NONE).size() or not map.has_power_station(),
				"a row that burns its front is refused ground where there is a power station")
		t.check(_ground(null).offers_for_role(spread, GameEnums.BlockerRole.NONE).size()
				< _ground(null).offers_for_role(_row(GameEnums.TileType.SIDEWALK),
						GameEnums.BlockerRole.NONE).size(),
				"a spread is refused the corners")
	_map = hand_drawn
	t.check(offered_tiles > 0 and asked > 0,
			"the sweep asked about tiles that are offered (%d offers in %d asks)"
			% [offered_tiles, asked])
	t.check(differing == 0,
			"a tile asked alone is answered as the whole map's answer has it (%d of %d differ)"
			% [differing, asked])
	_by_fit = []

## A precinct along the horizontal street 4 (blocks 3 to 5), and two up the vertical streets 8 and 9 that
## cross the horizontal street 7 (blocks 6 and 7) with one block of it between them. A front is named by
## its street and its block, the first tile or the middle of the block's face along that street.
func _test_a_front_that_burns_has_road_for_its_engine(t: TestRunner) -> void:
	var precincts: Array[Vector4i] = [Vector4i(0, 4, 3, 5), Vector4i(1, 8, 6, 7), Vector4i(1, 9, 6, 7)]
	var map := StreetMap.full(StreetMap.MAIN_ROAD, precincts)
	var ground := RowGround.new(map, null, false, RowGround.Weights.new(), Callable())
	var burning := _burning_front()
	var front := _row(GameEnums.TileType.SIDEWALK, EventDef.Pavement.AT_THE_FRONT)
	var offered := ground.offers_for(burning)
	var second := ground.fronts_short_of_road(burning)
	var up := map.lattice().up()
	var row_of := func(street: int) -> int: return map.lattice().across().start_of(street)
	var first := func(street: int, block: int) -> Vector2i:
		return Vector2i(up.end_of(block), row_of.call(street))
	var middle := func(street: int, block: int) -> Vector2i:
		return Vector2i((up.end_of(block) + up.start_of(block + 1)) / 2, row_of.call(street))
	var cases: Array = [
		[middle.call(4, 4), false, "on the precinct"],
		[middle.call(7, 8), false, "between two boxes precincts cross its street in"],
		[first.call(4, 6), true, "a block past the precinct's end, its road running on"],
		[middle.call(6, 4), true, "on a street with no paving near"],
		[middle.call(7, 7), true, "beside a box a precinct crosses its street in, with road on the other side"],
	]
	for case: Array in cases:
		var tile: Vector2i = case[0]
		var wanted: bool = case[1]
		var named: String = case[2]
		t.check(ground.offers_for(front).has(tile), "%s: %s is a front" % [named, tile])
		t.check(offered.has(tile) == wanted, "%s: a fire %s catch there (%s)"
				% [named, "may" if wanted else "may not", tile])
		t.check(second.has(tile) != wanted, "%s: it is %s fire's second choice"
				% [named, "no" if wanted else "a"])
		t.check(ground.offers_for_role_at(burning, GameEnums.BlockerRole.NONE, tile) == wanted,
				"%s: asked of the tile alone it is answered the same" % named)
	t.check(ground.fronts_short_of_road(front).is_empty(), "a row that burns nothing has no second choice")

## A burning row as day 3's fire is placed: at the front of a building, leaving the burnt shell.
func _burning_front() -> EventDef:
	var draft := EventDraft.new("", Lattices.game())
	draft.ground([GameEnums.TileType.SIDEWALK] as Array[int])
	draft.in_the_lane(EventDef.Pavement.AT_THE_FRONT)
	draft.aftermath(Aftermath.none().scarring(EventCatalogue.BURNT_SHELL_ID))
	return draft.build()
