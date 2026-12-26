extends RefCounted
## `RouteLineGround`: her line followed from a route's junction box onto the sidewalks she walks to it
## and from it. One interaction each, on a hand-drawn map (`StreetMap.full()`, every block a
## building) of streets of square tiles (`Lattices.square_tiles()`, the rows fitted to them,
## `Shipped.square_tile_rows()`), round junction (3, 3), whose box is tiles 42 to 47 each way, under a fake corridor that
## names the route's streets, the junction they cross and the tiles they walk; the rows are the
## catalogue's own, stood by hand. The shapes are the free-line probe's
## (`tests/probes/m129_zero_cost_line.gd`), turned onto this junction.
##
## - **The seam:** her route comes along the west street's south sidewalk, crosses the box and goes
##   down the south street's east sidewalk. A leaf blower on the east street's south sidewalk four
##   tiles from the box leaves the south street's sidewalk a free line and the box a free region,
##   which do not touch: refused. One tile further down the street it leaves them touching: allowed.
##   With the south street the only route street at the box, the first is still refused. A stall
##   closing the walked sidewalk between the box and its far end is refused.
## - **A beat on another street:** a man shouting on the east street pacing into the box covers the
##   seam, and is refused with nothing across: the south street's far sidewalk is no way round for
##   a man on another street.
## - **A beat on her own street:** a man shouting on the south street's walked sidewalk, whose lens
##   closes it, is passed on its far sidewalk: allowed with that open; with café tables across it,
##   refused, and the tables are refused where they come second and allowed alone.
## - **A box split in two:** two barricades side by side across the box leave the west street's
##   side and the east street's side free and unjoined: refused; the second alone stands.
## - **Three route streets** stay joined past a barricade at the top of the box, and a barricade on
##   the south street's corner cuts it: refused.
## - **A list announced** (`reads_among()`) is read once for the candidates judged among it, and
##   they are answered as unannounced: the barricades' box stays refused and allowed as it was, and
##   a list the rule was not told is read where it stands.
## - **A box no street uses** keeps a free tile: an ice cream van whose field covers it all is
##   refused, a leaf blower beside it stands.
## - **The end cell of a route to a park:** with the north street the park's, a route that ends on its
##   east sidewalk's cell beside the box (a street the route does not walk) keeps the box's way to it:
##   café tables closing the box tiles it opens onto are refused, and stand where no route ends there.
## - **A mouth:** with the north street a park her route crosses from the box, café tables in the
##   box's corner, whose field stops short of the park, close the box tiles the park opens onto:
##   refused; one corner over they stand.
## - **The home street:** with the east street the one the front door opens onto, and her route
##   leaving it down an alley from its south sidewalk, a man shouting on the street south of its
##   east box, pacing into the box, whose lens cuts the alley's mouth off the home street, is
##   refused, though no route runs along the home street and no route crosses either of its boxes;
##   with no home street named he stands, and further down his street he stands.
## - **The home street's two sidewalks are not joined at its far end:** with the east street the
##   home street and her route crossing the box from the north street's east sidewalk to the south
##   street's, a man shouting pacing the box's west edge, whose lens takes one tile of its east
##   edge, leaves the north half joined to the home street's north sidewalk and the south half to
##   its south one: refused, though each of the home street's far ends is reached. One tile longer,
##   his beat leaves the east edge whole, and he stands.

const NONE: Array[EventPlan] = []
const JUNCTION := Vector2i(3, 3)
const WEST := Vector3i(2, 3, 0)
const EAST := Vector3i(3, 3, 0)
const SOUTH := Vector3i(3, 3, 1)
const NORTH := Vector3i(3, 2, 1)
## The sidewalks the routes walk: the west street's south one, the south street's east one and
## the east street's south one.
const WEST_SOUTH_SIDE := Rect2i(34, 46, 8, 2)
const SOUTH_EAST_SIDE := Rect2i(46, 48, 2, 8)
const EAST_SOUTH_SIDE := Rect2i(48, 46, 8, 2)
## The north street's east sidewalk.
const NORTH_EAST_SIDE := Rect2i(46, 34, 2, 8)

var _map: CityMap

func run(t: TestRunner) -> void:
	_map = StreetMap.full(StreetMap.MAIN_ROAD, [] as Array[Vector4i], Lattices.square_tiles())
	_test_a_wide_field_that_cuts_the_seam_is_refused(t)
	_test_a_beat_on_another_street_over_the_seam_is_refused(t)
	_test_a_beat_on_her_own_street_is_passed_on_its_far_sidewalk(t)
	_test_a_box_split_in_two_is_refused(t)
	_test_a_plan_read_once_is_read_again_once_it_moves(t)
	_test_a_plan_moved_to_the_box_is_read_again_there(t)
	_test_a_rule_that_read_the_walk_ahead_answers_as_one_asked_cold(t)
	_test_an_announced_list_answers_as_one_not_announced(t)
	_test_an_answer_kept_is_asked_again_once_what_it_was_asked_among_changes(t)
	_test_three_route_streets_stay_joined(t)
	_test_a_box_no_street_uses_keeps_a_free_tile(t)
	_test_the_box_keeps_its_way_into_a_mouth(t)
	_test_the_box_keeps_its_way_to_the_end_cell_of_a_route_to_a_park(t)
	_test_the_home_street_is_part_of_her_line(t)
	_test_a_rule_prepared_ahead_answers_as_one_asked_cold(t)
	_test_the_home_streets_two_sidewalks_do_not_join_the_box(t)
	_test_a_leaf_blower_beside_the_box_takes_the_way_across(t)
	_test_the_far_sidewalk_counts_for_two_tiles(t)
	_test_a_man_pacing_the_far_column_takes_the_way_across(t)
	_test_the_last_way_across_is_refused_in_either_order(t)
	_test_a_line_the_cities_ground_leaves_none_refuses_nothing(t)
	_test_the_home_streets_box_is_asked(t)
	_test_a_row_that_counts_against_no_line_denies_nothing(t)
	_test_a_box_no_route_crosses_asks_nothing(t)
	_test_the_sidewalk_across_from_hers_is_a_line(t)
	_test_a_box_the_route_leaves_the_street_short_of_is_no_piece(t)
	_test_a_crossed_boxs_arm_ends_where_the_route_leaves_the_street(t)
	_test_a_far_sidewalk_another_route_walks_is_still_passed_on(t)

## `id` standing at the middle of `tile`, walking a beat to `to` where one is given.
func _standing(id: String, tile: Vector2i, to := Vector2i(-1, -1)) -> EventPlan:
	var at := _map.tile_to_world(tile)
	var beat := PackedVector2Array()
	if to != Vector2i(-1, -1):
		beat = PackedVector2Array([at, _map.tile_to_world(to)])
	return EventPlan.new(_a_small_table() if id == "small_table" else Shipped.square_tile_rows().by_id(id), at, beat)

## A row that is round and small and loud: 24 px of body and the cafe tables' noise, so that what it denies is one disc and
## a case about discs turns on nothing else.
static func _a_small_table() -> EventDef:
	var draft := Shipped.square_tile_rows().by_id("cafe_tables").redraft()
	draft.body(BodySpec.solid(GroundShape.point(24.0)).walked_round().parked())
	return draft.build()

## The rule for routes along `streets`, walking `sides` (and `more` tiles off the streets), across
## the junction.
func _rule(streets: Array[Vector3i], sides: Array[Rect2i],
		more: Array[Vector2i] = []) -> RouteLineGround:
	var tiles: Array[Vector2i] = more.duplicate()
	for side in sides:
		for y in range(side.position.y, side.end.y):
			for x in range(side.position.x, side.end.x):
				tiles.append(Vector2i(x, y))
	var corridor := FakeCorridor.new(Lattices.square_tiles()).set_routes(streets, [JUNCTION] as Array[Vector2i],
			_crossing(tiles, JUNCTION))
	return RouteLineGround.new(_map, corridor)

func _west_to_south() -> RouteLineGround:
	return _rule([WEST, SOUTH] as Array[Vector3i], [WEST_SOUTH_SIDE, SOUTH_EAST_SIDE] as Array[Rect2i])

func _test_a_wide_field_that_cuts_the_seam_is_refused(t: TestRunner) -> void:
	var rule := _west_to_south()
	var at := Vector2i(51, 46)
	var further := Vector2i(52, 46)
	t.check(not _allows(rule, _standing("leaf_blower", at), at, NONE, NONE),
			"a leaf blower that leaves the walked sidewalk and the box free but unjoined is refused")
	t.check(_allows(rule, _standing("leaf_blower", further), further, NONE, NONE),
			"one tile further down its street it leaves them joined and stands")
	var alone := _rule([SOUTH] as Array[Vector3i], [SOUTH_EAST_SIDE] as Array[Rect2i])
	t.check(not _allows(alone, _standing("leaf_blower", at), at, NONE, NONE),
			"with the south street the only route street at the box, it is still refused")
	t.check(_allows(alone, _standing("leaf_blower", further), further, NONE, NONE),
			"and one tile further down it stands")
	var middle := Vector2i(46, 51)
	t.check(not _allows(rule, _standing("market_stall", middle), middle, NONE, NONE),
			"a stall closing the walked sidewalk between the box and its far end is refused")

## A rule told to do its first ask's work at a day's start (`prepare()`) answers every ask as one
## never told: refusals and passes alike, among nothing and among a plan.
func _test_a_rule_prepared_ahead_answers_as_one_asked_cold(t: TestRunner) -> void:
	var cold := _west_to_south()
	var ahead := _west_to_south()
	ahead.prepare()
	var tables: Array[EventPlan] = [_standing("small_table", Vector2i(42, 50))]
	var asked := 0
	var same := true
	for case: Array in [["leaf_blower", Vector2i(51, 46)], ["leaf_blower", Vector2i(52, 46)],
			["market_stall", Vector2i(46, 51)], ["homeless_yeller", Vector2i(47, 54)]]:
		var at: Vector2i = case[1]
		for among: Array[EventPlan] in [NONE, tables]:
			var candidate := _standing(case[0], at)
			same = same and _allows(cold, candidate, at, among, among) == _allows(ahead, candidate, at, among, among)
			asked += 1
	t.check(asked == 8 and same, "a rule prepared ahead answers as one asked cold (%d asks)" % asked)
	t.check(not _allows(ahead, _standing("leaf_blower", Vector2i(51, 46)), Vector2i(51, 46), NONE, NONE),
			"and it still refuses what cuts the seam")

func _test_a_beat_on_another_street_over_the_seam_is_refused(t: TestRunner) -> void:
	var rule := _west_to_south()
	var man := _standing("homeless_yeller", Vector2i(49, 46), Vector2i(43, 46))
	t.check(not _allows(rule, man, Vector2i(49, 46), NONE, NONE),
			"a man pacing from another street into the box over the seam is refused, nothing across")

func _test_a_beat_on_her_own_street_is_passed_on_its_far_sidewalk(t: TestRunner) -> void:
	var rule := _west_to_south()
	var man := _standing("homeless_yeller", Vector2i(47, 54), Vector2i(47, 46))
	var tables := _standing("small_table", Vector2i(42, 50))
	var with_man: Array[EventPlan] = [man]
	var with_tables: Array[EventPlan] = [tables]
	t.check(_allows(rule, man, Vector2i(47, 54), NONE, NONE),
			"a man pacing her walked sidewalk is passed on the far sidewalk, open")
	t.check(not _allows(rule, man, Vector2i(47, 54), with_tables, with_tables),
			"with café tables across, he is refused")
	t.check(not _allows(rule, tables, Vector2i(42, 50), with_man, with_man),
			"and the tables are refused where they come second")
	t.check(_allows(rule, tables, Vector2i(42, 50), NONE, NONE),
			"the tables alone stand on the far sidewalk")

func _test_a_box_split_in_two_is_refused(t: TestRunner) -> void:
	var rule := _rule([WEST, EAST] as Array[Vector3i],
			[WEST_SOUTH_SIDE, EAST_SOUTH_SIDE] as Array[Rect2i])
	var top := _standing("barricade", Vector2i(44, 43))
	var bottom := _standing("barricade", Vector2i(44, 46))
	var with_top: Array[EventPlan] = [top]
	t.check(not _allows(rule, bottom, Vector2i(44, 46), with_top, with_top),
			"two barricades across the box, its two route streets' sides free and unjoined, are refused")
	t.check(_allows(rule, bottom, Vector2i(44, 46), NONE, NONE), "one alone stands")

## The rule keeps what it read of each plan standing round a candidate, so a plan moved after it was
## read (a beat her walk takes a place for, `EventPlan.stand_where()`) is read again where it now
## stands: the top barricade closes the box with the bottom one while it is at the box, and leaves
## it once it stands far from it.
func _test_a_plan_read_once_is_read_again_once_it_moves(t: TestRunner) -> void:
	var rule := _rule([WEST, EAST] as Array[Vector3i],
			[WEST_SOUTH_SIDE, EAST_SOUTH_SIDE] as Array[Rect2i])
	var top := _standing("barricade", Vector2i(44, 43))
	var bottom := _standing("barricade", Vector2i(44, 46))
	var with_top: Array[EventPlan] = [top]
	t.check(not _allows(rule, bottom, Vector2i(44, 46), with_top, with_top),
			"with the top barricade at the box the bottom one is refused")
	top.stand_where(_standing("barricade", Vector2i(10, 10)))
	t.check(_allows(rule, bottom, Vector2i(44, 46), with_top, with_top),
			"once the top barricade stands far from the box the bottom one stands")

## The other way round: a plan read where it stood far from the box, and so counted against no piece of
## it, is read again once it is moved to the box. The top barricade stands far from the box and lets the
## bottom one stand; moved to the box (`EventPlan.stand_where()`), it refuses the bottom one.
func _test_a_plan_moved_to_the_box_is_read_again_there(t: TestRunner) -> void:
	var rule := _rule([WEST, EAST] as Array[Vector3i],
			[WEST_SOUTH_SIDE, EAST_SOUTH_SIDE] as Array[Rect2i])
	var top := _standing("barricade", Vector2i(10, 10))
	var bottom := _standing("barricade", Vector2i(44, 46))
	var with_top: Array[EventPlan] = [top]
	t.check(_allows(rule, bottom, Vector2i(44, 46), with_top, with_top),
			"with the top barricade far from the box the bottom one stands")
	top.stand_where(_standing("barricade", Vector2i(44, 43)))
	t.check(not _allows(rule, bottom, Vector2i(44, 46), with_top, with_top),
			"once the top barricade is moved to the box the bottom one is refused")

## **A rule told to read the plans ahead (`read_ahead()`) answers as one that read nothing**: the top
## barricade read ahead at the box refuses the bottom one beside it, read ahead far from the box it
## lets the bottom one stand, and it is read again at each place it is moved to.
func _test_a_rule_that_read_the_walk_ahead_answers_as_one_asked_cold(t: TestRunner) -> void:
	var rule := _rule([WEST, EAST] as Array[Vector3i],
			[WEST_SOUTH_SIDE, EAST_SOUTH_SIDE] as Array[Rect2i])
	rule.prepare()
	var top := _standing("barricade", Vector2i(44, 43))
	var bottom := _standing("barricade", Vector2i(44, 46))
	var list: Array[EventPlan] = [top]
	rule.read_ahead(list)
	rule.reads_among(list)
	t.check(not _allows(rule, bottom, Vector2i(44, 46), list, list),
			"the top barricade, read ahead at the box, refuses the bottom one")
	top.stand_where(_standing("barricade", Vector2i(10, 10)))
	rule.reads_among(list)
	t.check(_allows(rule, bottom, Vector2i(44, 46), list, list),
			"it lets the bottom one stand once it has moved far from the box, read again")
	rule.read_ahead(list)
	rule.reads_among(list)
	t.check(_allows(rule, bottom, Vector2i(44, 46), list, list),
			"and read ahead there it still does")
	top.stand_where(_standing("barricade", Vector2i(44, 43)))
	rule.reads_among(list)
	t.check(not _allows(rule, bottom, Vector2i(44, 46), list, list),
			"and refuses it again once it is moved back to the box")

## A list the rule is told it judges among is read once a piece, and every candidate asked among it
## is answered as when the rule was told nothing: the bottom barricade is refused beside the top one
## and stands alone, and the list the rule was not told is read where it stands.
func _test_an_announced_list_answers_as_one_not_announced(t: TestRunner) -> void:
	var rule := _rule([WEST, EAST] as Array[Vector3i],
			[WEST_SOUTH_SIDE, EAST_SOUTH_SIDE] as Array[Rect2i])
	var top := _standing("barricade", Vector2i(44, 43))
	var bottom := _standing("barricade", Vector2i(44, 46))
	var blower := _standing("leaf_blower", Vector2i(51, 46))
	var plain := _rule([WEST, EAST] as Array[Vector3i],
			[WEST_SOUTH_SIDE, EAST_SOUTH_SIDE] as Array[Rect2i])
	var with_top: Array[EventPlan] = [top]
	rule.reads_among(with_top)
	t.check(not _allows(rule, bottom, Vector2i(44, 46), with_top, with_top),
			"among the announced list the bottom barricade is refused beside the top one")
	t.check(not _allows(rule, bottom, Vector2i(44, 46), with_top, with_top),
			"and asked again")
	t.check(_allows(rule, blower, Vector2i(51, 46), with_top, with_top)
			== _allows(plain, blower, Vector2i(51, 46), with_top, with_top),
			"a candidate elsewhere is answered as by a rule told nothing")
	t.check(_allows(rule, bottom, Vector2i(44, 46), NONE, NONE),
			"a list the rule was not told is read where it stands: the bottom one alone stands")
	var with_blower: Array[EventPlan] = [blower]
	t.check(_allows(rule, bottom, Vector2i(44, 46), with_blower, with_blower)
			== _allows(plain, bottom, Vector2i(44, 46), with_blower, with_blower),
			"and so is another list of the same size")

## **An answer is kept by what it was asked among, each plan at its version**: café tables across
## the far sidewalk of her own street are refused among the man pacing it, and stand once he paces a
## longer beat from the same end (`EventPlan.stand_where()`), which still reaches the box, so the
## plans the question is asked among are the same and only the man's version tells the two asks
## apart. Asked among the man before and after, each answer is the one of a rule built after the
## move, which has kept nothing.
func _test_an_answer_kept_is_asked_again_once_what_it_was_asked_among_changes(t: TestRunner) -> void:
	var kept := _west_to_south()
	var man := _standing("homeless_yeller", Vector2i(47, 44), Vector2i(47, 48))
	var with_man: Array[EventPlan] = [man]
	var at := Vector2i(42, 50)
	t.check(not _allows(kept, _standing("small_table", at), at, with_man, with_man),
			"café tables are refused among the man pacing a short beat of her street")
	t.check(not _allows(kept, _standing("small_table", at), at, with_man, with_man),
			"each answer is the same asked again, of tables built again")
	man.stand_where(_standing("homeless_yeller", Vector2i(47, 44), Vector2i(47, 55)))
	var plain := _west_to_south()
	t.check(_allows(plain, _standing("small_table", at), at, with_man, with_man),
			"a rule built after the move lets the tables stand among the man pacing the longer beat")
	t.check(_allows(kept, _standing("small_table", at), at, with_man, with_man),
			"and so does the rule that answered before it, the same plan at a new version")

func _test_three_route_streets_stay_joined(t: TestRunner) -> void:
	var rule := _rule([WEST, EAST, SOUTH] as Array[Vector3i],
			[WEST_SOUTH_SIDE, EAST_SOUTH_SIDE, SOUTH_EAST_SIDE] as Array[Rect2i])
	t.check(_allows(rule, _standing("barricade", Vector2i(44, 43)), Vector2i(44, 43), NONE, NONE),
			"three route streets stay joined past a barricade at the top of the box")
	t.check(not _allows(rule, _standing("barricade", Vector2i(47, 47)), Vector2i(47, 47), NONE, NONE),
			"a barricade on the corner the south street opens from cuts it and is refused")

func _test_a_box_no_street_uses_keeps_a_free_tile(t: TestRunner) -> void:
	var rule := _rule([] as Array[Vector3i], [] as Array[Rect2i], [Vector2i(44, 44)] as Array[Vector2i])
	t.check(not _allows(rule, _standing("ice_cream_van", Vector2i(44, 44)), Vector2i(44, 44),
			NONE, NONE), "a field covering the whole box of a route junction is refused")
	t.check(_allows(rule, _standing("leaf_blower", Vector2i(51, 46)), Vector2i(51, 46), NONE, NONE),
			"a field covering part of it stands")

func _test_the_box_keeps_its_way_into_a_mouth(t: TestRunner) -> void:
	var map := StreetMap.full(StreetMap.MAIN_ROAD, [] as Array[Vector4i], Lattices.square_tiles())
	var park: Array[Vector2i] = []
	for y in range(34, 42):
		for x in range(42, 48):
			map.set_tile(Vector2i(x, y), GameEnums.TileType.PARK)
			if x >= 46:
				park.append(Vector2i(x, y))
	var corridor := FakeCorridor.new(Lattices.square_tiles()).set_routes([SOUTH] as Array[Vector3i],
			[JUNCTION] as Array[Vector2i], _crossing(park + _tiles_of(SOUTH_EAST_SIDE), JUNCTION))
	var rule := RouteLineGround.new(map, corridor)
	var corner := Vector2i(46, 43)
	var other := Vector2i(43, 43)
	var tables := EventPlan.new(Shipped.square_tile_rows().by_id("cafe_tables"),
			map.tile_to_world(corner))
	t.check(tables.distance_from(map.tile_to_world(Vector2i(46, 41))) > tables.row().line_reach(),
			"the tables' field stops short of the park")
	t.check(not _allows(rule, tables, corner, NONE, NONE),
			"café tables closing the box tiles the park her route crosses opens onto are refused")
	t.check(_allows(rule, EventPlan.new(Shipped.square_tile_rows().by_id("cafe_tables"),
			map.tile_to_world(other)), other, NONE, NONE), "one corner over they stand")

## **The end cell of a route to a park is an opening of its box**, though it stands on a street the
## route does not walk: the north street along the park carries no route, and its east sidewalk's
## cell beside the box is where her route ends, stepping off toward the grass. Café tables in the box's
## corner, whose field stops short of that cell, close the box tiles it opens onto: refused. The same
## tables with no end cell in the route stand.
func _test_the_box_keeps_its_way_to_the_end_cell_of_a_route_to_a_park(t: TestRunner) -> void:
	var end_cell: Array[Vector2i] = [Vector2i(46, 40), Vector2i(47, 40), Vector2i(46, 41),
			Vector2i(47, 41)]
	var with_end := _rule([SOUTH] as Array[Vector3i], [SOUTH_EAST_SIDE] as Array[Rect2i], end_cell)
	var without := _rule([SOUTH] as Array[Vector3i], [SOUTH_EAST_SIDE] as Array[Rect2i])
	var corner := Vector2i(46, 43)
	var tables := EventPlan.new(Shipped.square_tile_rows().by_id("cafe_tables"), _map.tile_to_world(corner))
	t.check(tables.distance_from(_map.tile_to_world(Vector2i(46, 41))) > tables.row().line_reach(),
			"the tables' field stops short of the end cell")
	t.check(not _allows(with_end, tables, corner, NONE, NONE),
			"café tables closing the box tiles the end cell opens onto are refused")
	t.check(_allows(without, tables, corner, NONE, NONE),
			"the same tables stand where no route ends beside the box")

func _test_the_home_street_is_part_of_her_line(t: TestRunner) -> void:
	var map := StreetMap.full(StreetMap.MAIN_ROAD, [] as Array[Vector4i], Lattices.square_tiles())
	var alley: Array[Vector2i] = []
	for y in range(48, 56):
		for x in range(52, 54):
			map.set_tile(Vector2i(x, y), GameEnums.TileType.ALLEY)
			alley.append(Vector2i(x, y))
	var corridor := FakeCorridor.new(Lattices.square_tiles()).set_routes([] as Array[Vector3i], [] as Array[Vector2i],
			alley).set_home_street(EAST)
	var rule := RouteLineGround.new(map, corridor)
	var at := Vector2i(56, 51)
	var man := EventPlan.new(Shipped.square_tile_rows().by_id("homeless_yeller"),
			map.tile_to_world(at),
			PackedVector2Array([map.tile_to_world(at), map.tile_to_world(Vector2i(56, 43))]))
	t.check(man.denies(map.tile_to_world(Vector2i(53, 47)), man.row().line_reach())
			and not man.denies(map.tile_to_world(Vector2i(53, 48)), man.row().line_reach()),
			"his lens covers the home street's sidewalk at the alley's mouth, not the alley")
	t.check(not _allows(rule, man, at, NONE, NONE),
			"a man whose lens cuts her route's alley off the home street is refused")
	var nameless := RouteLineGround.new(map, FakeCorridor.new(Lattices.square_tiles()).set_routes(
			[] as Array[Vector3i], [] as Array[Vector2i], alley))
	t.check(_allows(nameless, man, at, NONE, NONE), "with no home street named, he stands")
	var further := Vector2i(56, 55)
	var down := EventPlan.new(Shipped.square_tile_rows().by_id("homeless_yeller"),
			map.tile_to_world(further),
			PackedVector2Array([map.tile_to_world(further), map.tile_to_world(Vector2i(56, 51))]))
	t.check(_allows(rule, down, further, NONE, NONE), "further down his street he stands")

func _test_the_home_streets_two_sidewalks_do_not_join_the_box(t: TestRunner) -> void:
	var corridor := FakeCorridor.new(Lattices.square_tiles()).set_routes([NORTH, SOUTH] as Array[Vector3i],
			[JUNCTION] as Array[Vector2i], _tiles_of(NORTH_EAST_SIDE) + _tiles_of(SOUTH_EAST_SIDE)) \
			.set_home_street(EAST)
	var rule := RouteLineGround.new(_map, corridor)
	var at := Vector2i(42, 46)
	var man := _standing("homeless_yeller", at, Vector2i(42, 42))
	t.check(man.denies(_map.tile_to_world(Vector2i(47, 44)), man.row().line_reach())
			and not man.denies(_map.tile_to_world(Vector2i(47, 43)), man.row().line_reach())
			and not man.denies(_map.tile_to_world(Vector2i(47, 45)), man.row().line_reach()),
			"his lens takes the box's east edge at the home street's carriageway, not beside it")
	t.check(not _allows(rule, man, at, NONE, NONE),
			"a man splitting the box between the home street's two sidewalks is refused")
	var longer := _standing("homeless_yeller", Vector2i(42, 47), Vector2i(42, 42))
	t.check(_allows(rule, longer, Vector2i(42, 47), NONE, NONE),
			"one tile longer, his beat leaves the box's east edge whole and he stands")

## Whether every route piece `candidate` touches keeps her line: the rule's ask finished, the ground's
## answer for each piece in turn.
func _allows(ground: RouteLineGround, candidate: EventPlan, _tile: Vector2i,
		_placed: Array[EventPlan], around: Array[EventPlan]) -> bool:
	if not candidate.counts_against_the_line():
		return true
	for piece in ground.pieces_touched_by(candidate):
		if not ground.keeps_her_line(piece, candidate, around):
			return false
	return true

## Whether every route piece `candidate` touches keeps the ways across: the way rule's ask finished.
func _keeps_the_ways(ground: RouteLineGround, candidate: EventPlan,
		around: Array[EventPlan]) -> bool:
	if not candidate.counts_against_the_line():
		return true
	for piece in ground.pieces_touched_by(candidate):
		if not ground.keeps_the_ways_across(piece, candidate, around):
			return false
	return true

## The ground of routes along `streets` walking `rects` (box tiles her routes cross included), on `map`;
## with `crossed` a tile of the box carries a route where no rect has one.
func _ground_of(map: CityMap, streets: Array[Vector3i], rects: Array[Rect2i],
		junctions: Array[Vector2i] = [JUNCTION], crossed := true) -> RouteLineGround:
	var tiles: Array[Vector2i] = []
	for rect in rects:
		tiles.append_array(_tiles_of(rect))
	if crossed:
		tiles = _crossing(tiles, junctions[0])
	return RouteLineGround.new(map, FakeCorridor.new(Lattices.square_tiles()).set_routes(streets, junctions, tiles))

## `tiles` with one tile of `junction`'s box added where none of them stands in it: the route crosses the box.
func _crossing(tiles: Array[Vector2i], junction: Vector2i) -> Array[Vector2i]:
	var box := Lattices.square_tiles().box_rect(junction)
	for tile in tiles:
		if box.has_point(tile):
			return tiles
	var crossed := tiles.duplicate()
	crossed.append(box.position + Vector2i(2, 4))
	return crossed

## The straight route: up the north street's east sidewalk, across the box's east columns and on down the
## south street's east sidewalk. The far column of the line it walks is column 42.
func _straight() -> RouteLineGround:
	return _ground_of(_map, [NORTH, SOUTH] as Array[Vector3i],
			[NORTH_EAST_SIDE, Rect2i(46, 42, 2, 6), SOUTH_EAST_SIDE] as Array[Rect2i])

## The corner route: along the east street's north sidewalk and up the north street's east sidewalk
## through the box's north-east corner.
func _corner() -> RouteLineGround:
	return _ground_of(_map, [EAST, NORTH] as Array[Vector3i],
			[Rect2i(48, 42, 8, 2), Rect2i(46, 42, 2, 2), NORTH_EAST_SIDE] as Array[Rect2i])

## **The player's case** (inbox #2139 in curly-bison): a leaf blower on the west street's north sidewalk one
## tile from the box keeps her line (the box's east column is 6.08 tiles off its 5.17) and covers every
## far-column tile of the north street's line, so the dog walker down that line would leave her no place across
## the street. It is refused for the way across at one, two and three tiles from the box and stands from four.
## **The east street is a route street with a free walked sidewalk round the corner on her own side, and the
## answer is still no**: a place round the corner is not a way across. The tile one column nearer her in the far
## corner is free and joined at three tiles, and does not make one.
func _test_a_leaf_blower_beside_the_box_takes_the_way_across(t: TestRunner) -> void:
	var ground := _corner()
	var refused: Array[int] = []
	var stands: Array[int] = []
	for x in range(34, 42):
		var at := Vector2i(x, 43)
		var blower := _standing("leaf_blower", at)
		t.check(_allows(ground, blower, at, NONE, NONE), "the leaf blower at x=%d keeps her line" % x)
		if _keeps_the_ways(ground, blower, NONE):
			stands.append(x)
		else:
			refused.append(x)
	t.check(refused == [39, 40, 41] and stands == [34, 35, 36, 37, 38],
			"the way across is refused one, two and three tiles from the box and stands from four (refused %s)"
			% [refused])

## **The far sidewalk counts, for two tiles**: cafe tables on the north-west corner take that corner's far
## tiles and leave the south-west one's; tables whose reach takes the south-west corner's two far tiles stand
## because the first tile of the south street's far sidewalk is a way across, reached along the box's south
## rows; on the tiles that take that tile too they are refused. A leaf blower beside the box, with the south
## street a route street, stands from three tiles out where the corner route's refuses it.
func _test_the_far_sidewalk_counts_for_two_tiles(t: TestRunner) -> void:
	var ground := _straight()
	var north_west := _standing("small_table", Vector2i(42, 42))
	var among: Array[EventPlan] = [north_west]
	t.check(_keeps_the_ways(ground, north_west, NONE), "tables on the north-west corner stand alone")
	var stands := _standing("small_table", Vector2i(41, 47))
	t.check(_keeps_the_ways(ground, stands, among),
			"tables denying the south-west corner's two far tiles stand: the south street's far sidewalk is a way across")
	for tile: Vector2i in [Vector2i(42, 46), Vector2i(42, 47), Vector2i(43, 47)]:
		t.check(not _keeps_the_ways(ground, _standing("small_table", tile), among),
				"tables at %s take the last way across and are refused" % [tile])
	for x: int in [41, 40]:
		var at := Vector2i(x, 43)
		t.check(not _keeps_the_ways(ground, _standing("leaf_blower", at), NONE),
				"a leaf blower at %s is refused" % [at])
	var at := Vector2i(39, 43)
	t.check(_keeps_the_ways(ground, _standing("leaf_blower", at), NONE),
			"a leaf blower three tiles out stands where the south street's far sidewalk is a route street's")
	t.check(not _keeps_the_ways(_corner(), _standing("leaf_blower", at), NONE),
			"and is refused where the south street is no route street")

## **A man shouting pacing the far column** denies the whole of it (each tile is within his reach of both ends
## of his beat): refused. One who paces the north street's far sidewalk down into the box leaves the far end of
## his beat 11 tiles from (42, 42), which is free: he stands.
func _test_a_man_pacing_the_far_column_takes_the_way_across(t: TestRunner) -> void:
	var ground := _straight()
	var in_the_box := _standing("homeless_yeller", Vector2i(42, 42), Vector2i(42, 47))
	t.check(_allows(ground, in_the_box, Vector2i(42, 42), NONE, NONE) \
			and not _keeps_the_ways(ground, in_the_box, NONE),
			"a man pacing the box's west column keeps her line and takes every far-column tile")
	var from_the_street := _standing("homeless_yeller", Vector2i(42, 36), Vector2i(42, 47))
	t.check(_keeps_the_ways(ground, from_the_street, NONE),
			"a man pacing the far sidewalk into the box leaves (42, 42) free at the far end of his beat")

## **The last one is the one refused, in either order**: tables on (42, 42) stand alone, tables on (42, 46)
## stand alone, and each offered among the other takes the last way across.
func _test_the_last_way_across_is_refused_in_either_order(t: TestRunner) -> void:
	var ground := _straight()
	var first := _standing("small_table", Vector2i(42, 42))
	var second := _standing("small_table", Vector2i(42, 46))
	var with_first: Array[EventPlan] = [first]
	var with_second: Array[EventPlan] = [second]
	t.check(_keeps_the_ways(ground, first, NONE) and _keeps_the_ways(ground, second, NONE),
			"each stands alone")
	t.check(not _keeps_the_ways(ground, second, with_first)
			and not _keeps_the_ways(ground, first, with_second),
			"each is refused among the other")

## **Only the plan that takes the last way across is blamed**: with the far column built over at the box (the
## shape of a line the city's own ground leaves none), nothing is refused for a way that was never there.
func _test_a_line_the_cities_ground_leaves_none_refuses_nothing(t: TestRunner) -> void:
	var map := StreetMap.full(StreetMap.MAIN_ROAD, [] as Array[Vector4i], Lattices.square_tiles())
	for y: int in [40, 41, 42, 43, 46, 47, 48, 49]:
		map.set_tile(Vector2i(42, y), GameEnums.TileType.BUILDING)
	var ground := _ground_of(map, [NORTH, SOUTH] as Array[Vector3i],
			[NORTH_EAST_SIDE, Rect2i(46, 42, 2, 6), SOUTH_EAST_SIDE] as Array[Rect2i])
	var stands := 0
	for x in range(34, 42):
		var at := Vector2i(x, 46)
		var candidate := EventPlan.new(Shipped.square_tile_rows().by_id("leaf_blower"), map.tile_to_world(at))
		if _keeps_the_ways(ground, candidate, NONE):
			stands += 1
	t.check(stands == 8, "a leaf blower stands at every tile from (34, 46) to (41, 46) (%d)" % stands)
	var tables := EventPlan.new(_a_small_table(), map.tile_to_world(Vector2i(43, 47)))
	t.check(_keeps_the_ways(ground, tables, NONE), "and so do cafe tables at (43, 47)")

## **The home street's boxes are asked**, though no route street meets them: with her door on the east street
## the lines are its two sidewalks. A leaf blower on the north street's west sidewalk keeps her line and takes
## the way across of the line along the home street's south sidewalk (the far column is the north row); it is
## refused at (43, 41) and (43, 40) and stands from (43, 39). With the straight route as well, cafe tables at
## (46, 42) or (47, 42) among tables at (42, 42) cut her line itself; at (48, 42) and (49, 42) they stand.
func _test_the_home_streets_box_is_asked(t: TestRunner) -> void:
	var ground := RouteLineGround.new(_map, FakeCorridor.new(Lattices.square_tiles()).set_routes([] as Array[Vector3i],
			[] as Array[Vector2i], [] as Array[Vector2i]).set_home_street(EAST))
	var results: Array[bool] = []
	for y: int in [41, 40, 39]:
		var at := Vector2i(43, y)
		var blower := _standing("leaf_blower", at)
		t.check(_allows(ground, blower, at, NONE, NONE), "the leaf blower at %s keeps her line" % [at])
		results.append(_keeps_the_ways(ground, blower, NONE))
	t.check(results == [false, false, true], "refused at 41 and 40, standing at 39 (%s)" % [results])
	var with_route := RouteLineGround.new(_map, FakeCorridor.new(Lattices.square_tiles()).set_routes(
			[NORTH, SOUTH] as Array[Vector3i], [JUNCTION] as Array[Vector2i],
			_tiles_of(NORTH_EAST_SIDE) + _tiles_of(Rect2i(46, 42, 2, 6)) + _tiles_of(SOUTH_EAST_SIDE)) \
			.set_home_street(EAST))
	var corner := _standing("small_table", Vector2i(42, 42))
	var among: Array[EventPlan] = [corner]
	for x: int in [46, 47]:
		var at := Vector2i(x, 42)
		t.check(not _allows(with_route, _standing("small_table", at), at, among, among),
				"tables at %s cut her line itself" % [at])
	for x: int in [48, 49]:
		var at := Vector2i(x, 42)
		t.check(_allows(with_route, _standing("small_table", at), at, among, among)
				and _keeps_the_ways(with_route, _standing("small_table", at), among),
				"tables at %s stand" % [at])

## **A row that counts against no line denies nothing**: pigeons on the far column stand among tables that
## would otherwise be the last way's.
func _test_a_row_that_counts_against_no_line_denies_nothing(t: TestRunner) -> void:
	var ground := _straight()
	var tables := _standing("small_table", Vector2i(42, 46))
	var among: Array[EventPlan] = [tables]
	var pigeons := _standing("pigeon_flock", Vector2i(42, 42))
	t.check(not pigeons.counts_against_the_line() and _keeps_the_ways(ground, pigeons, among),
			"pigeons at (42, 42) stand among the tables")

## **A box no route crosses asks nothing**: with the north street's east sidewalk the only walked ground and
## no route tile in the box, the leaf blower of the first case stands whether the sidewalk is walked for four
## of its eight tiles or all eight, and no piece of the ground is the box's.
func _test_a_box_no_route_crosses_asks_nothing(t: TestRunner) -> void:
	var at := Vector2i(41, 43)
	for rect: Rect2i in [NORTH_EAST_SIDE, Rect2i(46, 34, 2, 4)]:
		var ground := _ground_of(_map, [NORTH] as Array[Vector3i], [rect] as Array[Rect2i],
				[JUNCTION] as Array[Vector2i], false)
		var blower := _standing("leaf_blower", at)
		t.check(ground.pieces_touched_by(blower).is_empty() and _keeps_the_ways(ground, blower, NONE),
				"the leaf blower stands with %s walked: the box is no crossing" % [rect])

## **The sidewalk across from hers is a line too**: she comes up the south street's east sidewalk, crosses the
## box along its two south rows and leaves along the west street's south sidewalk. The north-south sidewalk
## across from hers (column 42, which no route walks) is a line whose far column is column 47. A man pacing
## column 47 from (47, 52) up into the box stands alone (her line survives: he denies only what his beat never
## leaves free), a man pacing (48, 42) to (50, 42) beside the box stands alone, and each among the other is
## refused: once she has crossed to the west sidewalk, every tile of column 47 the rule reads is one man's or
## the other's.
func _test_the_sidewalk_across_from_hers_is_a_line(t: TestRunner) -> void:
	var ground := _ground_of(_map, [SOUTH, WEST] as Array[Vector3i],
			[SOUTH_EAST_SIDE, Rect2i(42, 46, 6, 2), WEST_SOUTH_SIDE] as Array[Rect2i])
	var up := _standing("homeless_yeller", Vector2i(47, 52), Vector2i(47, 44))
	var beside := _standing("homeless_yeller", Vector2i(48, 42), Vector2i(50, 42))
	var with_up: Array[EventPlan] = [up]
	var with_beside: Array[EventPlan] = [beside]
	t.check(_allows(ground, up, Vector2i(47, 52), NONE, NONE) and _keeps_the_ways(ground, up, NONE),
			"the man pacing column 47 stands alone")
	t.check(_allows(ground, beside, Vector2i(48, 42), NONE, NONE) and _keeps_the_ways(ground, beside, NONE),
			"the man pacing beside the box stands alone")
	t.check(not _keeps_the_ways(ground, beside, with_up) and not _keeps_the_ways(ground, up, with_beside),
			"each is refused among the other: the other sidewalk's line has no way across left")

## **A box the route leaves the street short of is no piece**: the route walks the north street's east
## sidewalk for four of its eight tiles and leaves it by an alley (and, in the second round, a park cut), so
## the street's far box, which the tree's list still names, has no route cell in it and no walked sidewalk
## reaching it. An ice cream van whose field covers the whole box stands, and touches no piece; so does it
## where the route walks the sidewalk on to the box's edge and no further, since her line joins the sidewalk's
## end to where she leaves without the box; where a route cell stands in the box, the same van is refused.
func _test_a_box_the_route_leaves_the_street_short_of_is_no_piece(t: TestRunner) -> void:
	for kind: GameEnums.TileType in [GameEnums.TileType.ALLEY, GameEnums.TileType.PARK]:
		var map := StreetMap.full(StreetMap.MAIN_ROAD, [] as Array[Vector4i], Lattices.square_tiles())
		for y in range(35, 37):
			for x in range(48, 50):
				map.set_tile(Vector2i(x, y), kind)
		var mouth := Rect2i(48, 35, 2, 2)
		var van := EventPlan.new(Shipped.square_tile_rows().by_id("ice_cream_van"), map.tile_to_world(Vector2i(44, 44)))
		var leaves := _ground_of(map, [NORTH] as Array[Vector3i],
				[Rect2i(46, 34, 2, 4), mouth] as Array[Rect2i], [JUNCTION] as Array[Vector2i], false)
		t.check(leaves.pieces_touched_by(van).is_empty() and _allows(leaves, van, Vector2i(44, 44), NONE, NONE),
				"a box the route leaves the street short of by %s is no piece: the van covering it stands"
				% [GameEnums.TileType.keys()[kind]])
		var arrives := _ground_of(map, [NORTH] as Array[Vector3i],
				[NORTH_EAST_SIDE, mouth] as Array[Rect2i], [JUNCTION] as Array[Vector2i], false)
		t.check(arrives.pieces_touched_by(van).is_empty() and _allows(arrives, van, Vector2i(44, 44), NONE, NONE),
				"a sidewalk walked to the box's edge with no route cell in the box makes it no piece either")
		var crosses := _ground_of(map, [NORTH] as Array[Vector3i], [NORTH_EAST_SIDE, mouth] as Array[Rect2i])
		t.check(not _allows(crosses, van, Vector2i(44, 44), NONE, NONE),
				"and with a route cell in the box the same van is refused")

## **A crossed box's arm ends where the route leaves the street**: the route crosses the box and walks the
## south street's east sidewalk for four of its eight tiles, leaving by an alley. A market stall across the
## sidewalk's unwalked end, and scaffolding standing there as a seal does, close ground she never walks and
## stand; a stall between the box and the alley, which she does walk, is refused.
func _test_a_crossed_boxs_arm_ends_where_the_route_leaves_the_street(t: TestRunner) -> void:
	var map := StreetMap.full(StreetMap.MAIN_ROAD, [] as Array[Vector4i], Lattices.square_tiles())
	for y in range(50, 52):
		for x in range(48, 50):
			map.set_tile(Vector2i(x, y), GameEnums.TileType.ALLEY)
	var ground := _ground_of(map, [SOUTH] as Array[Vector3i],
			[Rect2i(46, 46, 2, 2), Rect2i(46, 48, 2, 4), Rect2i(48, 50, 2, 2)] as Array[Rect2i])
	for id: String in ["market_stall", "scaffolding"]:
		var at := Vector2i(46, 54)
		var unwalked := EventPlan.new(Shipped.square_tile_rows().by_id(id), map.tile_to_world(at))
		t.check(_allows(ground, unwalked, at, NONE, NONE),
				"a %s closing the sidewalk's unwalked end past the alley stands" % id)
	var walked := EventPlan.new(Shipped.square_tile_rows().by_id("market_stall"), map.tile_to_world(Vector2i(46, 49)))
	t.check(not _allows(ground, walked, Vector2i(46, 49), NONE, NONE),
			"a stall closing the sidewalk between the box and the alley is refused")
	var whole := _ground_of(map, [SOUTH] as Array[Vector3i],
			[Rect2i(46, 46, 2, 2), SOUTH_EAST_SIDE] as Array[Rect2i])
	var far := EventPlan.new(Shipped.square_tile_rows().by_id("market_stall"), map.tile_to_world(Vector2i(46, 54)))
	t.check(not _allows(whole, far, Vector2i(46, 54), NONE, NONE),
			"the same stall is refused where the route walks the sidewalk to its far end")

## **A second route walking the far half of the far sidewalk changes nothing about the ground she is passed on**:
## her routes are `_west_to_south()`'s, and another walks the south street's west sidewalk only at its far half
## (rows 52 to 55) from the street's far box and turns west into an alley. The man shouting pacing her walked
## sidewalk (the east one, from (47, 54) to (47, 46)) is passed on that west sidewalk, which her arm keeps as the
## sidewalk across from hers, within its reach, whoever else walks it: allowed, as where no second route walks it.
func _test_a_far_sidewalk_another_route_walks_is_still_passed_on(t: TestRunner) -> void:
	var alley: Array[Vector2i] = []
	for y in range(52, 54):
		for x in range(40, 42):
			alley.append(Vector2i(x, y))
	var with_second := _rule([WEST, SOUTH] as Array[Vector3i],
			[WEST_SOUTH_SIDE, SOUTH_EAST_SIDE, Rect2i(42, 52, 2, 4)] as Array[Rect2i], alley)
	var man := _standing("homeless_yeller", Vector2i(47, 54), Vector2i(47, 46))
	t.check(_allows(_west_to_south(), man, Vector2i(47, 54), NONE, NONE),
			"without a second route the man pacing her walked sidewalk stands")
	t.check(_allows(with_second, man, Vector2i(47, 54), NONE, NONE),
			"with a second route on the far half of the far sidewalk he stands too")

func _tiles_of(rect: Rect2i) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			tiles.append(Vector2i(x, y))
	return tiles
