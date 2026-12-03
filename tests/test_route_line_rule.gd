extends RefCounted
## `RouteLineRule`: her line followed from a route's junction box onto the sidewalks she walks to it
## and from it. One interaction each, on a hand-drawn map (`StreetMap.full()`, every block a
## building) round junction (3, 3), whose box is tiles 42 to 47 each way, under a fake corridor that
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
## - **An ask is taken a piece at a time** (`begin_ask()`): with two junctions on the east street, a
##   stall the first piece lets stand and the second refuses is asked in two steps, refused in the
##   second, and a stall both let stand allowed after two; each answers what `allows()` answers, and
##   a row that counts against no line has no ask.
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
	_map = StreetMap.full()
	_test_a_wide_field_that_cuts_the_seam_is_refused(t)
	_test_a_beat_on_another_street_over_the_seam_is_refused(t)
	_test_a_beat_on_her_own_street_is_passed_on_its_far_sidewalk(t)
	_test_a_box_split_in_two_is_refused(t)
	_test_a_plan_read_once_is_read_again_once_it_moves(t)
	_test_a_rule_that_read_the_walk_ahead_answers_as_one_asked_cold(t)
	_test_an_announced_list_answers_as_one_not_announced(t)
	_test_an_answer_kept_is_asked_again_once_what_it_was_asked_among_changes(t)
	_test_three_route_streets_stay_joined(t)
	_test_a_box_no_street_uses_keeps_a_free_tile(t)
	_test_the_box_keeps_its_way_into_a_mouth(t)
	_test_the_box_keeps_its_way_to_the_end_cell_of_a_route_to_a_park(t)
	_test_the_home_street_is_part_of_her_line(t)
	_test_a_rule_prepared_ahead_answers_as_one_asked_cold(t)
	_test_an_ask_is_taken_a_piece_at_a_time(t)
	_test_the_home_streets_two_sidewalks_do_not_join_the_box(t)

## `id` standing at the middle of `tile`, walking a beat to `to` where one is given.
func _standing(id: String, tile: Vector2i, to := Vector2i(-1, -1)) -> EventPlan:
	var at := _map.tile_to_world(tile)
	var beat := PackedVector2Array()
	if to != Vector2i(-1, -1):
		beat = PackedVector2Array([at, _map.tile_to_world(to)])
	return EventPlan.new(Shipped.rows().by_id(id), at, beat)

## The rule for routes along `streets`, walking `sides` (and `more` tiles off the streets), across
## the junction.
func _rule(streets: Array[Vector3i], sides: Array[Rect2i],
		more: Array[Vector2i] = []) -> RouteLineRule:
	var tiles: Array[Vector2i] = more.duplicate()
	for side in sides:
		for y in range(side.position.y, side.end.y):
			for x in range(side.position.x, side.end.x):
				tiles.append(Vector2i(x, y))
	var corridor := FakeCorridor.new().set_routes(streets, [JUNCTION] as Array[Vector2i], tiles)
	return RouteLineRule.new(_map, corridor)

func _west_to_south() -> RouteLineRule:
	return _rule([WEST, SOUTH] as Array[Vector3i], [WEST_SOUTH_SIDE, SOUTH_EAST_SIDE] as Array[Rect2i])

func _test_a_wide_field_that_cuts_the_seam_is_refused(t: TestRunner) -> void:
	var rule := _west_to_south()
	var at := Vector2i(51, 46)
	var further := Vector2i(52, 46)
	t.check(not rule.allows(_standing("leaf_blower", at), at, NONE, NONE),
			"a leaf blower that leaves the walked sidewalk and the box free but unjoined is refused")
	t.check(rule.allows(_standing("leaf_blower", further), further, NONE, NONE),
			"one tile further down its street it leaves them joined and stands")
	var alone := _rule([SOUTH] as Array[Vector3i], [SOUTH_EAST_SIDE] as Array[Rect2i])
	t.check(not alone.allows(_standing("leaf_blower", at), at, NONE, NONE),
			"with the south street the only route street at the box, it is still refused")
	t.check(alone.allows(_standing("leaf_blower", further), further, NONE, NONE),
			"and one tile further down it stands")
	var middle := Vector2i(46, 51)
	t.check(not rule.allows(_standing("market_stall", middle), middle, NONE, NONE),
			"a stall closing the walked sidewalk between the box and its far end is refused")

## A rule told to do its first ask's work at a day's start (`prepare()`) answers every ask as one
## never told: refusals and passes alike, among nothing and among a plan.
func _test_a_rule_prepared_ahead_answers_as_one_asked_cold(t: TestRunner) -> void:
	var cold := _west_to_south()
	var ahead := _west_to_south()
	ahead.prepare()
	var tables: Array[EventPlan] = [_standing("cafe_tables", Vector2i(42, 50))]
	var asked := 0
	var same := true
	for case: Array in [["leaf_blower", Vector2i(51, 46)], ["leaf_blower", Vector2i(52, 46)],
			["market_stall", Vector2i(46, 51)], ["homeless_yeller", Vector2i(47, 54)]]:
		var at: Vector2i = case[1]
		for among: Array[EventPlan] in [NONE, tables]:
			var candidate := _standing(case[0], at)
			same = same and cold.allows(candidate, at, among, among) == ahead.allows(candidate, at, among, among)
			asked += 1
	t.check(asked == 8 and same, "a rule prepared ahead answers as one asked cold (%d asks)" % asked)
	t.check(not ahead.allows(_standing("leaf_blower", Vector2i(51, 46)), Vector2i(51, 46), NONE, NONE),
			"and it still refuses what cuts the seam")

func _test_an_ask_is_taken_a_piece_at_a_time(t: TestRunner) -> void:
	var corridor := FakeCorridor.new().set_routes([EAST] as Array[Vector3i],
			[JUNCTION, Vector2i(4, 3)] as Array[Vector2i], _tiles_of(Rect2i(48, 46, 8, 2)))
	var rule := RouteLineRule.new(_map, corridor)
	var passes := Vector2i(46, 44)
	var refused_second := Vector2i(57, 46)
	var both := rule.begin_ask(_standing("market_stall", passes), passes, NONE, NONE)
	t.check(both != null and not both.is_done(), "an ask is not done before a step is taken")
	both.advance()
	t.check(not both.is_done(), "a stall both pieces let stand is not done after the first piece")
	both.advance()
	t.check(both.is_done() and both.allowed()
			and rule.allows(_standing("market_stall", passes), passes, NONE, NONE),
			"it is allowed after the second, as allows() answers")
	var second := rule.begin_ask(_standing("market_stall", refused_second), refused_second, NONE, NONE)
	second.advance()
	t.check(not second.is_done(), "a stall the second piece refuses is not done after the first")
	second.advance()
	t.check(second.is_done() and not second.allowed()
			and not rule.allows(_standing("market_stall", refused_second), refused_second, NONE, NONE),
			"it is refused in the second step, as allows() answers")
	second.advance()
	t.check(second.is_done() and not second.allowed(), "a step on an ask that is done changes nothing")
	var robbery := _standing("alley_robbery", passes)
	t.check(not robbery.counts_against_the_line()
			and rule.begin_ask(robbery, passes, NONE, NONE) == null,
			"a row that counts against no line has no ask to take steps of")

func _test_a_beat_on_another_street_over_the_seam_is_refused(t: TestRunner) -> void:
	var rule := _west_to_south()
	var man := _standing("homeless_yeller", Vector2i(49, 46), Vector2i(43, 46))
	t.check(not rule.allows(man, Vector2i(49, 46), NONE, NONE),
			"a man pacing from another street into the box over the seam is refused, nothing across")

func _test_a_beat_on_her_own_street_is_passed_on_its_far_sidewalk(t: TestRunner) -> void:
	var rule := _west_to_south()
	var man := _standing("homeless_yeller", Vector2i(47, 54), Vector2i(47, 46))
	var tables := _standing("cafe_tables", Vector2i(42, 50))
	var with_man: Array[EventPlan] = [man]
	var with_tables: Array[EventPlan] = [tables]
	t.check(rule.allows(man, Vector2i(47, 54), NONE, NONE),
			"a man pacing her walked sidewalk is passed on the far sidewalk, open")
	t.check(not rule.allows(man, Vector2i(47, 54), with_tables, with_tables),
			"with café tables across, he is refused")
	t.check(not rule.allows(tables, Vector2i(42, 50), with_man, with_man),
			"and the tables are refused where they come second")
	t.check(rule.allows(tables, Vector2i(42, 50), NONE, NONE),
			"the tables alone stand on the far sidewalk")

func _test_a_box_split_in_two_is_refused(t: TestRunner) -> void:
	var rule := _rule([WEST, EAST] as Array[Vector3i],
			[WEST_SOUTH_SIDE, EAST_SOUTH_SIDE] as Array[Rect2i])
	var top := _standing("barricade", Vector2i(44, 43))
	var bottom := _standing("barricade", Vector2i(44, 46))
	var with_top: Array[EventPlan] = [top]
	t.check(not rule.allows(bottom, Vector2i(44, 46), with_top, with_top),
			"two barricades across the box, its two route streets' sides free and unjoined, are refused")
	t.check(rule.allows(bottom, Vector2i(44, 46), NONE, NONE), "one alone stands")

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
	t.check(not rule.allows(bottom, Vector2i(44, 46), with_top, with_top),
			"with the top barricade at the box the bottom one is refused")
	top.stand_where(_standing("barricade", Vector2i(10, 10)))
	t.check(rule.allows(bottom, Vector2i(44, 46), with_top, with_top),
			"once the top barricade stands far from the box the bottom one stands")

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
	t.check(not rule.allows(bottom, Vector2i(44, 46), list, list),
			"the top barricade, read ahead at the box, refuses the bottom one")
	top.stand_where(_standing("barricade", Vector2i(10, 10)))
	rule.reads_among(list)
	t.check(rule.allows(bottom, Vector2i(44, 46), list, list),
			"it lets the bottom one stand once it has moved far from the box, read again")
	rule.read_ahead(list)
	rule.reads_among(list)
	t.check(rule.allows(bottom, Vector2i(44, 46), list, list),
			"and read ahead there it still does")
	top.stand_where(_standing("barricade", Vector2i(44, 43)))
	rule.reads_among(list)
	t.check(not rule.allows(bottom, Vector2i(44, 46), list, list),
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
	t.check(not rule.allows(bottom, Vector2i(44, 46), with_top, with_top),
			"among the announced list the bottom barricade is refused beside the top one")
	t.check(not rule.allows(bottom, Vector2i(44, 46), with_top, with_top),
			"and asked again")
	t.check(rule.allows(blower, Vector2i(51, 46), with_top, with_top)
			== plain.allows(blower, Vector2i(51, 46), with_top, with_top),
			"a candidate elsewhere is answered as by a rule told nothing")
	t.check(rule.allows(bottom, Vector2i(44, 46), NONE, NONE),
			"a list the rule was not told is read where it stands: the bottom one alone stands")
	var with_blower: Array[EventPlan] = [blower]
	t.check(rule.allows(bottom, Vector2i(44, 46), with_blower, with_blower)
			== plain.allows(bottom, Vector2i(44, 46), with_blower, with_blower),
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
	t.check(not kept.allows(_standing("cafe_tables", at), at, with_man, with_man),
			"café tables are refused among the man pacing a short beat of her street")
	t.check(not kept.allows(_standing("cafe_tables", at), at, with_man, with_man),
			"each answer is the same asked again, of tables built again")
	man.stand_where(_standing("homeless_yeller", Vector2i(47, 44), Vector2i(47, 55)))
	var plain := _west_to_south()
	t.check(plain.allows(_standing("cafe_tables", at), at, with_man, with_man),
			"a rule built after the move lets the tables stand among the man pacing the longer beat")
	t.check(kept.allows(_standing("cafe_tables", at), at, with_man, with_man),
			"and so does the rule that answered before it, the same plan at a new version")

func _test_three_route_streets_stay_joined(t: TestRunner) -> void:
	var rule := _rule([WEST, EAST, SOUTH] as Array[Vector3i],
			[WEST_SOUTH_SIDE, EAST_SOUTH_SIDE, SOUTH_EAST_SIDE] as Array[Rect2i])
	t.check(rule.allows(_standing("barricade", Vector2i(44, 43)), Vector2i(44, 43), NONE, NONE),
			"three route streets stay joined past a barricade at the top of the box")
	t.check(not rule.allows(_standing("barricade", Vector2i(47, 47)), Vector2i(47, 47), NONE, NONE),
			"a barricade on the corner the south street opens from cuts it and is refused")

func _test_a_box_no_street_uses_keeps_a_free_tile(t: TestRunner) -> void:
	var rule := _rule([] as Array[Vector3i], [] as Array[Rect2i])
	t.check(not rule.allows(_standing("ice_cream_van", Vector2i(44, 44)), Vector2i(44, 44),
			NONE, NONE), "a field covering the whole box of a route junction is refused")
	t.check(rule.allows(_standing("leaf_blower", Vector2i(51, 46)), Vector2i(51, 46), NONE, NONE),
			"a field covering part of it stands")

func _test_the_box_keeps_its_way_into_a_mouth(t: TestRunner) -> void:
	var map := StreetMap.full()
	var park: Array[Vector2i] = []
	for y in range(34, 42):
		for x in range(42, 48):
			map.set_tile(Vector2i(x, y), GameEnums.TileType.PARK)
			if x >= 46:
				park.append(Vector2i(x, y))
	var corridor := FakeCorridor.new().set_routes([SOUTH] as Array[Vector3i],
			[JUNCTION] as Array[Vector2i], park + _tiles_of(SOUTH_EAST_SIDE))
	var rule := RouteLineRule.new(map, corridor)
	var corner := Vector2i(46, 43)
	var other := Vector2i(43, 43)
	var tables := EventPlan.new(Shipped.rows().by_id("cafe_tables"),
			map.tile_to_world(corner))
	t.check(tables.distance_from(map.tile_to_world(Vector2i(46, 41))) > tables.row().line_reach(),
			"the tables' field stops short of the park")
	t.check(not rule.allows(tables, corner, NONE, NONE),
			"café tables closing the box tiles the park her route crosses opens onto are refused")
	t.check(rule.allows(EventPlan.new(Shipped.rows().by_id("cafe_tables"),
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
	var tables := EventPlan.new(Shipped.rows().by_id("cafe_tables"), _map.tile_to_world(corner))
	t.check(tables.distance_from(_map.tile_to_world(Vector2i(46, 41))) > tables.row().line_reach(),
			"the tables' field stops short of the end cell")
	t.check(not with_end.allows(tables, corner, NONE, NONE),
			"café tables closing the box tiles the end cell opens onto are refused")
	t.check(without.allows(tables, corner, NONE, NONE),
			"the same tables stand where no route ends beside the box")

func _test_the_home_street_is_part_of_her_line(t: TestRunner) -> void:
	var map := StreetMap.full()
	var alley: Array[Vector2i] = []
	for y in range(48, 56):
		for x in range(52, 54):
			map.set_tile(Vector2i(x, y), GameEnums.TileType.ALLEY)
			alley.append(Vector2i(x, y))
	var corridor := FakeCorridor.new().set_routes([] as Array[Vector3i], [] as Array[Vector2i],
			alley).set_home_street(EAST)
	var rule := RouteLineRule.new(map, corridor)
	var at := Vector2i(56, 51)
	var man := EventPlan.new(Shipped.rows().by_id("homeless_yeller"),
			map.tile_to_world(at),
			PackedVector2Array([map.tile_to_world(at), map.tile_to_world(Vector2i(56, 43))]))
	t.check(man.denies(map.tile_to_world(Vector2i(53, 47)), man.row().line_reach())
			and not man.denies(map.tile_to_world(Vector2i(53, 48)), man.row().line_reach()),
			"his lens covers the home street's sidewalk at the alley's mouth, not the alley")
	t.check(not rule.allows(man, at, NONE, NONE),
			"a man whose lens cuts her route's alley off the home street is refused")
	var nameless := RouteLineRule.new(map, FakeCorridor.new().set_routes(
			[] as Array[Vector3i], [] as Array[Vector2i], alley))
	t.check(nameless.allows(man, at, NONE, NONE), "with no home street named, he stands")
	var further := Vector2i(56, 55)
	var down := EventPlan.new(Shipped.rows().by_id("homeless_yeller"),
			map.tile_to_world(further),
			PackedVector2Array([map.tile_to_world(further), map.tile_to_world(Vector2i(56, 51))]))
	t.check(rule.allows(down, further, NONE, NONE), "further down his street he stands")

func _test_the_home_streets_two_sidewalks_do_not_join_the_box(t: TestRunner) -> void:
	var corridor := FakeCorridor.new().set_routes([NORTH, SOUTH] as Array[Vector3i],
			[JUNCTION] as Array[Vector2i], _tiles_of(NORTH_EAST_SIDE) + _tiles_of(SOUTH_EAST_SIDE)) \
			.set_home_street(EAST)
	var rule := RouteLineRule.new(_map, corridor)
	var at := Vector2i(42, 46)
	var man := _standing("homeless_yeller", at, Vector2i(42, 42))
	t.check(man.denies(_map.tile_to_world(Vector2i(47, 44)), man.row().line_reach())
			and not man.denies(_map.tile_to_world(Vector2i(47, 43)), man.row().line_reach())
			and not man.denies(_map.tile_to_world(Vector2i(47, 45)), man.row().line_reach()),
			"his lens takes the box's east edge at the home street's carriageway, not beside it")
	t.check(not rule.allows(man, at, NONE, NONE),
			"a man splitting the box between the home street's two sidewalks is refused")
	var longer := _standing("homeless_yeller", Vector2i(42, 47), Vector2i(42, 42))
	t.check(rule.allows(longer, Vector2i(42, 47), NONE, NONE),
			"one tile longer, his beat leaves the box's east edge whole and he stands")

func _tiles_of(rect: Rect2i) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			tiles.append(Vector2i(x, y))
	return tiles
