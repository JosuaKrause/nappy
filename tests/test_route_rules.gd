extends RefCounted
## `RouteSidewalkRule`, `PacingOpeningRule` and `RouteGroundRule`, three of the rules that keep the
## day's routes open (the line rule, `RouteLineRule`, has its own suite, and is asked here once, of
## the home street). **Every case is one interaction on a hand-drawn map** (`StreetMap.full()`, with
## a home and one block painted alley) **under a stand-in corridor** (`FakeCorridor`, or `_Route`
## for the ground rule) that names the streets and the tiles the routes run along, so no seed is
## searched for. A walked sidewalk is the one band of a street a route cell stands on
## (`Corridor.walked_sidewalks()`: `[street, the band's tile rect, its world rect]`); the stand-in
## corridor names one such band, the south sidewalk of the street north of the alley block, and
## the cases draw on it. (The corridor also answers the whole street where no route cell stands on
## either sidewalk, which its own comment calls unreachable today; no case stands on that entry.)
##
## **One case keeps a generated city** (`SEED`, day 5, the route tree built once): the line rule's
## case of the home street asks the corridor the way the game builds it, `Corridor.of(tree)`,
## which hands the line rule the street the real tree starts in. That link between the corridor and
## the rule is the guarantee, and the stand-in cannot hold it; it holds on any generated city.
##
## - **The sidewalk:** the same body on the middle of a sidewalk a route is walked along closes the
##   route's line and is refused; on a street no route runs along it is allowed.
##   A row with no body but a reach over it (the curfew announcement) is refused by the cost of walking
##   past it alone, and allowed out of its reach; a delivery van alone across the band is refused by
##   her own body not passing beside it alone, its cost closing no run.
## - **The pacing opening:** a man shouting paces one sidewalk of a route street, west and then east, his lens
##   never off a stretch of it, so the other sidewalk is her way along the street. A delivery van on any tile
##   the day offers it there is refused, and he is refused where the van stands first; with no man there the
##   same van is allowed. The stand-in corridor only puts the street on the routes.
## - **The route's ground:** a barricade (a body 62px each way) on the alley a route runs down is
##   refused, and the same barricade on the same alley four tiles beside the route stands; an
##   abduction, whose 22px body stops short of the route a tile away and whose 54px lethal inner
##   disc reaches it, standing there is refused; a dog walker, who has no body and is passed by
##   crossing, stands on the route itself, and so does a region door's post, whose body does not
##   block the way.
## - **The route's ground, at her line:** a man shouting, who has no body, pacing the alley four
##   tiles beside the route, covers the route's tiles with his lens and is refused; pacing the far
##   side of the street north of the block, where his lens stops short of the alley, he stands. With
##   the streets counted, the scars' and spoilers' reading, his lens is not asked. With the
##   streets counted, the barricade across the sidewalk a route walks is refused and on the far
##   sidewalk stands, and on the street she starts on, which the tree does not carry, it is refused
##   too; with them not counted, the line rules' ground and the home street's hold, it stands on
##   both.
## - **The home street:** a burst water main in the middle of the street the front
##   front door opens onto, whose field crosses both its sidewalks and stops short of the junction
##   boxes at its ends, cuts her line from the door and is refused by the line rule; the same burst
##   in the middle of a street far from the home street stands. Asked once on the stand-in and once
##   of the corridor a generated day builds.

const MapCache := preload("res://tests/city_map_cache.gd")
const SEED := 4249
const DAY := 5
const NONE: Array[EventPlan] = []

func run(t: TestRunner) -> void:
	_test_a_body_closing_a_route_sidewalk_is_refused(t)
	_test_a_plan_read_once_is_read_again_once_it_moves(t)
	_test_a_rule_that_read_the_walk_ahead_answers_as_one_asked_cold(t)
	_test_a_body_closing_a_beats_opening_is_refused(t)
	_test_a_body_on_a_routes_ground_off_the_streets_is_refused(t)
	_test_a_body_on_a_routes_street_is_refused_where_the_streets_count(t)
	_test_a_lens_over_a_routes_ground_off_the_streets_is_refused(t)
	_test_a_row_with_no_body_that_is_loud_over_a_route_sidewalk_is_refused(t)
	_test_a_body_she_cannot_pass_beside_on_a_route_sidewalk_is_refused(t)
	_test_the_home_street_is_part_of_her_line(t)
	_test_the_home_street_is_part_of_her_line_in_the_real_corridor(t)
	_test_a_carriageway_tile_is_one_of_the_road_of_the_street_it_is_in(t)

## `id` built at `tile` of `map` as the day builds it, given a counted role so it is asked about.
static func _at(map: CityMap, id: String, tile: Vector2i) -> EventPlan:
	var plan := GamePlanBuilder.over(map).build(Shipped.rows().by_id(id), tile,
			RandomNumberGenerator.new())
	if plan:
		plan.give_role(GameEnums.BlockerRole.WALL)
	return plan

## A tile of the street north of `ALLEY_BLOCK`, one a route is walked along in the cases below:
## the route's sidewalk is its south one, `_route_sidewalk_rows`, one band of a block's 10 tiles by 2. On the street's road,
## level with the block's fifth column.
static var _walked_street_tile := Vector2i(45, Lattices.across().start_of(2) + Lattices.across().road_start())
## The two tiles of that band, one on each of its rows in one column, where a food cart (a body 14px
## across, which closes one row of the band and not both) stands alone and two close the band. A
## delivery van is not used: its body (22px, with her own radius) closes both rows of the band by
## itself, so no pair of them could say anything about the second one.
static var _cart_north := Vector2i(45, Lattices.across().end_of(2) - 2)
static var _cart_south := Vector2i(45, Lattices.across().end_of(2) - 1)
## A tile of the street south of the alley block, the street the pacing case stands on: its road, in the same column.
static var _pacing_street_tile := Vector2i(45, Lattices.across().start_of(3) + Lattices.across().road_start())

## The drawn corridor of the first case: the street of `_walked_street_tile` with a route on its south
## sidewalk, so that sidewalk is the one walked entry.
static func _walked_corridor(map: CityMap) -> FakeCorridor:
	var street := map.street_network().segment_containing(_walked_street_tile)
	var tiles: Array[Vector2i] = []
	var band := Lattices.game().sidewalk_bands(street.tile_rect(), street.horizontal)[1]
	for y in range(band.position.y, band.end.y):
		for x in range(band.position.x, band.end.x):
			tiles.append(Vector2i(x, y))
	var streets: Array[Vector3i] = [street.key()]
	var none: Array[Vector2i] = []
	return FakeCorridor.new().set_routes(streets, none, tiles)

## **A deliberate stand-in, not a generated day's corridor**: the street of `_pacing_street_tile` on
## the routes with no route cell named at all. `PacingOpeningRule` asks only whether the street is on
## the routes (`Corridor.depth()` of 0) and then whether a walk survives along the street's whole
## ground, both sidewalks (`closes_the_street()`), so it reads no walked sidewalk of the corridor and
## the pacing case needs none; a real band would leave the street's other sidewalk free for any
## single van and the question would never be refused.
static func _routed_street_corridor(map: CityMap) -> FakeCorridor:
	var street := map.street_network().segment_containing(_pacing_street_tile)
	var streets: Array[Vector3i] = [street.key()]
	var none: Array[Vector2i] = []
	return FakeCorridor.new().set_routes(streets, none, none)

func _test_a_body_closing_a_route_sidewalk_is_refused(t: TestRunner) -> void:
	var map := _alley_map()
	var corridor := _walked_corridor(map)
	var rule := RouteSidewalkRule.new(map, corridor)
	var walked: Array = corridor.walked_sidewalks(map)
	t.check(walked.size() == 1, "the day's route is walked along the one sidewalk it stands on (%d)"
			% walked.size())
	var band: Rect2i = walked[0][1]
	var middle := band.get_center()
	var far := middle + Vector2i(0, Lattices.across().period() * 3)
	var on_it := _at(map, "burst_water_main", middle)
	var away := _at(map, "burst_water_main", far)
	t.check(on_it != null and away != null, "the body stands on both")
	t.check(not rule.allows(on_it, middle, NONE, NONE),
			"a body across the sidewalk a route is walked along is refused")
	t.check(rule.allows(away, far, NONE, NONE),
			"the same body on a street no route runs along is allowed")

## **A plan is read again once it moves**: a food cart on the walked sidewalk stands alone, and
## once another cart has moved (`EventPlan.stand_where()`) onto the same column beside it, the two
## close the band and the first is refused. The rule is told the list again after each change, as a
## draw does at each offer, so what answers the second ask rather than the first is the reading kept
## of the moved cart, which has to be made again at its new version. Each answer is held against a
## rule built after the change, which has read nothing.
func _test_a_plan_read_once_is_read_again_once_it_moves(t: TestRunner) -> void:
	var map := _alley_map()
	var corridor := _walked_corridor(map)
	var candidate := _at(map, "food_cart", _cart_north)
	var far := _at(map, "food_cart", _far_from_the_routes())
	var beside := _at(map, "food_cart", _cart_south)
	var kept := RouteSidewalkRule.new(map, corridor)
	var list: Array[EventPlan] = [far]
	kept.reads_among(list)
	t.check(kept.allows(candidate, _cart_north, list, list),
			"a cart stands on the walked sidewalk with the other cart far from every route")
	far.stand_where(beside)
	kept.reads_among(list)
	var fresh := RouteSidewalkRule.new(map, corridor)
	t.check(not fresh.allows(candidate, _cart_north, list, list),
			"a rule built after the move refuses it, the two carts closing the band")
	t.check(not kept.allows(candidate, _cart_north, list, list),
			"and so does the rule that read the other cart before it moved")

## **A rule told to read the plans ahead (`read_ahead()`) answers as one that read nothing**: with the
## second cart beside the first the band is closed and the first is refused, and with it far from
## every route it stands; the plan read far away is read again once it moves beside, and read again
## once it moves back.
func _test_a_rule_that_read_the_walk_ahead_answers_as_one_asked_cold(t: TestRunner) -> void:
	var map := _alley_map()
	var corridor := _walked_corridor(map)
	var candidate := _at(map, "food_cart", _cart_north)
	var other := _at(map, "food_cart", _far_from_the_routes())
	var beside := _at(map, "food_cart", _cart_south)
	var rule := RouteSidewalkRule.new(map, corridor)
	rule.prepare()
	var with_beside: Array[EventPlan] = [beside]
	rule.read_ahead(with_beside)
	rule.reads_among(with_beside)
	t.check(not rule.allows(candidate, _cart_north, with_beside, with_beside),
			"the cart beside the first, read ahead, still closes the band with it")
	var list: Array[EventPlan] = [other]
	rule.read_ahead(list)
	rule.reads_among(list)
	t.check(rule.allows(candidate, _cart_north, list, list),
			"the cart far from every route, read ahead, leaves it standing")
	other.stand_where(beside)
	rule.reads_among(list)
	t.check(not rule.allows(candidate, _cart_north, list, list),
			"it closes the band once it has moved beside it, read again at its new place")
	other.stand_where(_at(map, "food_cart", _far_from_the_routes()))
	rule.reads_among(list)
	t.check(rule.allows(candidate, _cart_north, list, list),
			"and leaves it standing once it has moved back")

## **The cost reading, alone**: the sidewalk rule refuses on two readings, what a row's reach costs
## her walking past it (`closes_the_run`) and what its body physically closes
## (`closes_a_walked_sidewalk_band`). The curfew announcement has no body (`obstructs_within()` is 0)
## and a reach of about 190px, so only the cost reading can refuse it: stood on the walked
## sidewalk it is refused, and stood three blocks away, out of reach of it, it is allowed.
func _test_a_row_with_no_body_that_is_loud_over_a_route_sidewalk_is_refused(t: TestRunner) -> void:
	var map := _alley_map()
	var corridor := _walked_corridor(map)
	var rule := RouteSidewalkRule.new(map, corridor)
	var band: Rect2i = corridor.walked_sidewalks(map)[0][1]
	var middle := band.get_center()
	var far := middle + Vector2i(0, Lattices.across().period() * 3)
	var on_it := _at(map, "curfew_announce", middle)
	var away := _at(map, "curfew_announce", far)
	t.check(on_it != null and away != null and on_it.obstructs_within() == 0.0
			and on_it.counts_against_the_line(),
			"the announcement stands on both, counts against her line and has no body")
	t.check(not rule.allows(on_it, middle, NONE, NONE),
			"a row with no body whose reach covers the walked sidewalk is refused")
	t.check(rule.allows(away, far, NONE, NONE),
			"the same row out of reach of it is allowed")

## **The physical reading, alone**: a delivery van's body is 22px, and with her own body (14px) it
## closes both rows of the 2-tile band in its column, though what its reach costs her
## (`closes_the_run`, its `line_reach()` of 22px) covers only the tile it stands on. Alone on the
## walked sidewalk it is refused by the body she cannot pass beside, and out of reach it is allowed.
func _test_a_body_she_cannot_pass_beside_on_a_route_sidewalk_is_refused(t: TestRunner) -> void:
	var map := _alley_map()
	var corridor := _walked_corridor(map)
	var rule := RouteSidewalkRule.new(map, corridor)
	var van := _at(map, "delivery_van", _cart_north)
	var away := _at(map, "delivery_van", _far_from_the_routes())
	var band: Rect2i = corridor.walked_sidewalks(map)[0][1]
	t.check(van != null and away != null
			and not RouteSidewalkRule.closes_the_run(map, band, true, [van] as Array[EventPlan]),
			"the cost of walking past a lone van closes no run")
	t.check(not rule.allows(van, _cart_north, NONE, NONE),
			"a lone van across the band, her own body counted, is refused")
	t.check(rule.allows(away, _far_from_the_routes(), NONE, NONE),
			"the same van out of reach of the band is allowed")

## A tile on a street no route runs along, a street away from the walked one in the cases above.
static func _far_from_the_routes() -> Vector2i:
	return _walked_street_tile + Vector2i(0, Lattices.across().period() * 3)

## **A van that shuts the sidewalk a man's beat leaves her is refused**, whichever way he walks: from either end of the
## north sidewalk, his ten tiles along it, his lens is never off a stretch of it, and the south one is her way along
## the street. A beat that reaches further than the street's own tiles, into the junction box's wider ones, is longer
## than twice his reach and leaves no ground he never leaves, so the beats here start at the street's ends. A delivery van on any tile the day offers it there (`RowGround`) stands across that sidewalk and leaves
## under the 28px she needs on both sides of it, while what it charges her for covers one of the two tiles alone. Each
## beat is drawn on a seed of its own, so both ways are asked every run.
func _test_a_body_closing_a_beats_opening_is_refused(t: TestRunner) -> void:
	var map := _alley_map()
	var corridor := _routed_street_corridor(map)
	var rule := PacingOpeningRule.new(map, corridor)
	var segment := map.street_network().segment_containing(_pacing_street_tile)
	var street := segment.tile_rect()
	var offered := EventScheduler.row_ground(map, corridor).offers_for_role(
			Shipped.rows().by_id("delivery_van"), GameEnums.BlockerRole.WALL)
	# How far along the street he starts, the seed his beat is drawn on and the way that seed sends him.
	for beat: Array in [[9, 1, -1], [0, 2, 1]]:
		var start := street.position + Vector2i(int(beat[0]), 0)
		var rng := RandomNumberGenerator.new()
		rng.seed = int(beat[1])
		var man := GamePlanBuilder.over(map).build(Shipped.rows().by_id("homeless_yeller"), start, rng,
				segment.run_rect())
		man.give_role(GameEnums.BlockerRole.FRICTION)
		var west := int(beat[2]) < 0
		var way := "west" if west else "east"
		t.check(man.walks().size() == 2 and (man.walks()[1].x < man.walks()[0].x) == west,
				"the man shouting paces %s along the route street" % way)
		t.check(rule.allows(man, start, NONE, NONE), "walking %s he leaves her a way along it by himself" % way)
		var around: Array[EventPlan] = [man]
		var asked := 0
		var refused := 0
		var refused_beside_him := 0
		var allowed_alone := 0
		var he_is_refused := 0
		for y in range(street.position.y, street.end.y):
			for x in range(street.position.x, street.end.x):
				var tile := Vector2i(x, y)
				if not offered.has(tile):
					continue
				var van := _at(map, "delivery_van", tile)
				var stands: Array[EventPlan] = [van]
				var allowed := rule.allows(van, tile, around, around)
				if y < segment.tile_rect().position.y + segment.section().road_start():
					refused_beside_him += 0 if allowed else 1
					continue
				asked += 1
				refused += 0 if allowed else 1
				allowed_alone += 1 if rule.allows(van, tile, NONE, NONE) else 0
				he_is_refused += 0 if rule.allows(man, start, stands, stands) else 1
		t.check(asked == street.size.x and refused == asked,
				"with him walking %s a van is refused on every tile of the sidewalk he leaves open (%d of %d)"
				% [way, refused, asked])
		t.check(refused_beside_him == 0, "and on none of the sidewalk he shuts himself (%d)" % refused_beside_him)
		t.check(allowed_alone == asked, "each of those vans is allowed with no man there (%d of %d)"
				% [allowed_alone, asked])
		t.check(he_is_refused == asked, "and with the van there first he is refused (%d of %d)" % [he_is_refused, asked])

# ------------------------------------------------------------- the route's ground ---

## The block the alley is painted over, and the alley a route runs down it: the block's whole
## interior is alley ground, and the route runs down two of its columns near its west side (its second and third),
## from the street north of the block to the street south of it.
const ALLEY_BLOCK := Vector2i(2, 2)
const ROUTE_COLUMNS: Array[int] = [42, 43]
## The row of the alley the bodies are stood on, in the block's middle.
static var _alley_row := Lattices.across().block_middle(2)
## The street north of the block: its far (north) sidewalk's outer row, and the south sidewalk band
## the route walks, whose frontage row (against the alley block) the body is stood on.
static var _far_sidewalk_row := Lattices.across().start_of(2)
static var _route_sidewalk_rows: Array[int] = [Lattices.across().end_of(2) - 2, Lattices.across().end_of(2) - 1]
## The home, on the middle two columns of block (4, 2) against its south edge, well east of the alley, so its door
## opens onto the street south of that block, a street no route of the cases runs along; and the tile of that street's
## near sidewalk the body is stood on, its inner row.
static var _home := Rect2i(79, Lattices.across().start_of(3) - 2, 2, 2)
static var _on_the_home_street := Vector2i(80, Lattices.across().start_of(3) + 1)

## A corridor whose routes run along exactly `tiles`, the one question the ground rule asks of it.
class _Route extends Corridor:
	var _tiles := {}

	func _init(tiles: Array[Vector2i]) -> void:
		for tile in tiles:
			_tiles[tile] = true

	## Overrides Corridor.carries_a_route.
	func carries_a_route(tile: Vector2i) -> bool:
		return _tiles.has(tile)

## The streets, with `ALLEY_BLOCK`'s interior painted alley and the home at `_home`; the route of the
## cases below runs down `ROUTE_COLUMNS` of the alley and along the street north of it on
## `_route_sidewalk_rows`.
static func _alley_map() -> CityMap:
	var map := StreetMap.full()
	map.lay_home(_home)
	var origin := Lattices.game().block_rect(ALLEY_BLOCK).position
	for y in range(origin.y, origin.y + Lattices.across().block()):
		for x in range(origin.x, origin.x + Lattices.up().block()):
			map.set_tile(Vector2i(x, y), GameEnums.TileType.ALLEY)
	return map

static func _alley_route() -> _Route:
	var origin := Lattices.game().block_rect(ALLEY_BLOCK).position
	var tiles: Array[Vector2i] = []
	for y in range(origin.y, origin.y + Lattices.across().block()):
		for x: int in ROUTE_COLUMNS:
			tiles.append(Vector2i(x, y))
	for x in range(origin.x, origin.x + Lattices.up().block()):
		for y: int in _route_sidewalk_rows:
			tiles.append(Vector2i(x, y))
	return _Route.new(tiles)

## The tiles of the street she starts on, as the day hands them to the rule.
static func _home_street(map: CityMap) -> Rect2i:
	return ClosurePlanner.home_street(map).tile_rect()

## `id`, standing at the middle of `tile`.
static func _standing(map: CityMap, id: String, tile: Vector2i) -> EventPlan:
	return EventPlan.new(Shipped.rows().by_id(id), map.tile_to_world(tile))

func _test_a_body_on_a_routes_ground_off_the_streets_is_refused(t: TestRunner) -> void:
	var map := _alley_map()
	var rule := RouteGroundRule.new(map, _alley_route())
	var on_it := Vector2i(ROUTE_COLUMNS[1], _alley_row)
	var beside := Vector2i(ROUTE_COLUMNS[1] + 4, _alley_row)
	var lethal_at := Vector2i(ROUTE_COLUMNS[1] + 1, _alley_row)
	t.check(map.tile_at(beside) == GameEnums.TileType.ALLEY
			and map.tile_at(lethal_at) == GameEnums.TileType.ALLEY,
			"the tiles beside the route are the same alley")
	t.check(not rule.allows(_standing(map, "barricade", on_it), on_it, NONE, NONE),
			"a body on the alley a route runs down is refused")
	t.check(rule.allows(_standing(map, "barricade", beside), beside, NONE, NONE),
			"the same body on the alley four tiles beside the route stands")
	var lorry := _standing(map, "reversing_lorry", lethal_at)
	t.check(lorry.row().obstructs_within() < Tuning.TILE_SIZE
			and lorry.blocking_radius() >= Tuning.TILE_SIZE,
			"the lorry's body stops short of the route a tile away, and its inner disc reaches it")
	t.check(not rule.allows(lorry, lethal_at, NONE, NONE),
			"a lethal row whose inner disc reaches the route's alley is refused")
	var walker := _standing(map, "dog_walker", on_it)
	t.check(not walker.obstructs() and not walker.counts_against_the_line(),
			"the dog walker has no body and is passed by crossing")
	t.check(rule.allows(walker, on_it, NONE, NONE), "a row with no body stands on the route itself")
	var door := _standing(map, "checkpoint_post", on_it)
	door.stand_as_a_door()
	t.check(door.blocking_radius() >= Tuning.TILE_SIZE * 0.5 and not door.obstructs(),
			"a region door's post has a body that covers its own tile and does not block the way")
	t.check(rule.allows(door, on_it, NONE, NONE),
			"a region door's body on the route's alley stands: she walks through a door")

func _test_a_body_on_a_routes_street_is_refused_where_the_streets_count(t: TestRunner) -> void:
	var map := _alley_map()
	var route := _alley_route()
	var counting := RouteGroundRule.new(map, route, true, _home_street(map))
	var origin := Lattices.game().block_rect(ALLEY_BLOCK).position
	var middle := origin.x + Lattices.up().block() / 2
	var across := Vector2i(middle, _route_sidewalk_rows[1])
	var far := Vector2i(middle, _far_sidewalk_row)
	t.check(map.tile_at(across) == GameEnums.TileType.SIDEWALK
			and map.tile_at(far) == GameEnums.TileType.SIDEWALK,
			"both bodies stand on the street's sidewalks")
	t.check(not counting.allows(_standing(map, "barricade", across), across, NONE, NONE),
			"with the streets counted, a body across the sidewalk a route walks is refused")
	t.check(counting.allows(_standing(map, "barricade", far), far, NONE, NONE),
			"and the same body on the far sidewalk stands")
	var line_ground := RouteGroundRule.new(map, route)
	t.check(line_ground.allows(_standing(map, "barricade", across), across, NONE, NONE),
			"with them not counted, the body on the route's sidewalk is left to the line rules")
	var home := _on_the_home_street
	t.check(not route.carries_a_route(home)
			and ClosurePlanner.home_street(map).tile_rect().has_point(home),
			"the tile is on the street she starts on, which no route runs along")
	t.check(not counting.allows(_standing(map, "barricade", home), home, NONE, NONE),
			"with the streets counted, a body on the street she starts on is refused")
	t.check(line_ground.allows(_standing(map, "barricade", home), home, NONE, NONE),
			"with them not counted, it is left to the home street's own hold")

func _test_a_lens_over_a_routes_ground_off_the_streets_is_refused(t: TestRunner) -> void:
	var map := _alley_map()
	var route := _alley_route()
	var rule := RouteGroundRule.new(map, route)
	var beside := ROUTE_COLUMNS[1] + 4
	var man := _pacing(map, Vector2i(beside, _alley_row - 3), Vector2i(beside, _alley_row + 3))
	t.check(not man.obstructs() and man.counts_against_the_line(),
			"the man shouting has no body and counts against her line")
	t.check(not rule.allows(man, Vector2i(beside, _alley_row - 3), NONE, NONE),
			"pacing the alley beside the route, his lens over the route's tiles, he is refused")
	var origin := Lattices.game().block_rect(ALLEY_BLOCK).position
	var far := _pacing(map, Vector2i(origin.x + 1, _far_sidewalk_row),
			Vector2i(origin.x + Lattices.up().block() - 2, _far_sidewalk_row))
	t.check(rule.allows(far, Vector2i(origin.x + 1, _far_sidewalk_row), NONE, NONE),
			"pacing the far side of the street north of the block, his lens short of the alley, he stands")
	var counting := RouteGroundRule.new(map, route, true, _home_street(map))
	t.check(counting.allows(man, Vector2i(beside, _alley_row - 3), NONE, NONE),
			"with the streets counted, his lens is not asked")

## A man shouting pacing from `from` to `to`.
static func _pacing(map: CityMap, from: Vector2i, to: Vector2i) -> EventPlan:
	return EventPlan.new(Shipped.rows().by_id("homeless_yeller"),
			map.tile_to_world(from),
			PackedVector2Array([map.tile_to_world(from), map.tile_to_world(to)]))

## **The home street is part of her line**: a burst water main in the middle of the street the front
## door opens onto, whose field crosses both its sidewalks and stops short of the junction boxes at its
## ends, cuts her line from the door and is refused by the line rule; the same burst in the middle of
## a street far from the home street stands. The corridor names the home street and no route. A seal is
## stood on its street's middle, as what spans a street is placed, not on a tile's.
func _test_the_home_street_is_part_of_her_line(t: TestRunner) -> void:
	var map := _alley_map()
	var home_street := ClosurePlanner.home_street(map)
	var corridor := FakeCorridor.new().set_home_street(home_street.key())
	var rule := RouteLineRule.new(RouteLineGround.new(map, corridor))
	var burst := Shipped.rows().by_id("burst_water_main")
	var home_at := map.tile_rect_to_world(home_street.tile_rect()).get_center()
	var home := map.world_to_tile(home_at)
	var far_at := home_at + Vector2(0.0, Lattices.across().period_px() * 3.0)
	var far := map.world_to_tile(far_at)
	var on_the_home_street := EventPlan.new(burst, home_at)
	var off_the_routes := EventPlan.new(burst, far_at)
	t.check(_crosses_the_street_and_stops_short_of_its_boxes(burst, on_the_home_street),
			"the burst counts against her line, and its field crosses the street but stops short "
			+ "of the boxes at its ends")
	t.check(not rule.allows(on_the_home_street, home, NONE, NONE),
			"in the middle of the home street, cutting her line from the door, it is refused")
	t.check(rule.allows(off_the_routes, far, NONE, NONE),
			"in the middle of a street far from the home street it stands")

static func _crosses_the_street_and_stops_short_of_its_boxes(burst: EventDef, plan: EventPlan) -> bool:
	var half_a_street := Lattices.across().width_px() / 2.0
	var half_a_block := (Lattices.up().start_px(1) - Lattices.up().end_px(0)) / 2.0
	return plan.counts_against_the_line() \
			and burst.line_reach() > half_a_street \
			and burst.line_reach() < half_a_block

## **The corridor the game builds hands the line rule the street she starts in**: on a generated
## day, `Corridor.of(tree)` carries the tree's home street, and the burst in the middle of it is
## refused where the same burst far from every route stands.
func _test_the_home_street_is_part_of_her_line_in_the_real_corridor(t: TestRunner) -> void:
	var map := MapCache.of(SEED)
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), DAY)
	map.repaint(state)
	var tree := RouteTree.for_day(map, DAY, null)
	var corridor := Corridor.of(tree)
	var rule := RouteLineRule.new(RouteLineGround.new(map, corridor))
	var burst := Shipped.rows().by_id("burst_water_main")
	var home_at := map.tile_rect_to_world(tree.street_it_starts_in().tile_rect()).get_center()
	var home := map.world_to_tile(home_at)
	var far_at := Vector2.INF
	for segment in map.street_network().segments():
		var middle := map.tile_rect_to_world(segment.tile_rect()).get_center()
		if far_at == Vector2.INF and corridor.depth(map.world_to_tile(middle)) >= 3 \
				and map.tile_at(map.world_to_tile(middle)) == GameEnums.TileType.ROAD:
			far_at = middle
	t.check(far_at != Vector2.INF, "there is a street far from every route")
	if far_at == Vector2.INF:
		return
	t.check(not rule.allows(EventPlan.new(burst, home_at), home, NONE, NONE),
			"in the middle of the home street the real corridor carries, it is refused")
	t.check(rule.allows(EventPlan.new(burst, far_at), map.world_to_tile(far_at), NONE, NONE),
			"in the middle of a street far from every route it stands")

## **Which tiles of a street are carriageway is that street's own**: on a lattice whose streets up the screen are seven tiles
## wide (road at offsets 2 to 4: x = 17 to 19 of the street at x = 15) and across it six (road at offsets 2 and 3: y = 16
## and 17 of the street at y = 14), a tile at the third road offset of the street up is carriageway where the street across
## has only sidewalk, and the tiles of a street laid by hand answer as its own width lays them.
func _test_a_carriageway_tile_is_one_of_the_road_of_the_street_it_is_in(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.seven_up_six_across(8, 2))
	Lattices.lay_a_street(map, Vector2i(15, 0), 12, true)
	Lattices.lay_a_street(map, Vector2i(22, 14), 8, false)
	for x in range(15, 22):
		t.check(RouteSidewalkRule.is_a_carriageway_tile(map, Vector2i(x, 9), false) == (x >= 17 and x <= 19),
				"column %d of the street running up is %s" % [x, "road" if x >= 17 and x <= 19 else "sidewalk"])
	for y in range(14, 20):
		t.check(RouteSidewalkRule.is_a_carriageway_tile(map, Vector2i(25, y), true) == (y >= 16 and y <= 17),
				"row %d of the street running across is %s" % [y, "road" if y >= 16 and y <= 17 else "sidewalk"])
