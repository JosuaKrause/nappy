extends RefCounted
## `OneSidewalkOpenRule`: no street of her routes has both its sidewalks closed by bodies a draw
## put on them. One interaction each, on a hand-drawn map (`StreetMap.full()`, every block a
## building) under a fake corridor that names the street a route runs along and the streets beside
## it; the bodies are the catalogue's own, stood by hand. The street is the one east of junction (3, 3), its tiles read off
## the map's own street network (`_east()`).
##
## - **A second body across from the first** is refused anywhere along the street, and a body with
##   nothing across stands.
## - **A roadblock is asked too**: its band takes the sidewalk on its side of the road and the road,
##   read on its kerb, so it is refused across from a stall on the far one and stands alone, and a
##   stall drawn after it is refused across from it; beside a poster crew on the far sidewalk's
##   outer row (pinned against the frontage) it stands, where read at its lane it would close the
##   inner row too. Its guard's catch lies inside its band, so the disc it is read at is its band at
##   every heat: where its guard hunts (heat 4 and 5) it still stands alone.
## - **A street a seal already closes** refuses nothing.
## - **A body in the box at the street's end** reaching its last open sidewalk is refused.
## - **Only her routes' streets**: a street beside the routes and one off them keep their two
##   walls.
## - **A plan read once is read again once it has moved**: a stall refused across from another is
##   allowed once the other stands far from the street (`EventPlan.stand_where()`).
## - **A body is read where it stands**: a leaf blower drawn on the south sidewalk's outer row
##   stands on the middle of its band, takes both rows, and is refused across from a stall.

const NONE: Array[EventPlan] = []
const EAST := Vector3i(3, 3, 0)
## The street running south from the east street's west junction, beside the routes.
const BESIDE := Vector3i(3, 3, 1)

var _map: CityMap
var _corridor: FakeCorridor

## The tiles of the street east of junction (3, 3).
func _east() -> Rect2i:
	return _map.street_network().by_key(EAST).tile_rect()

## Every column along the street.
func _along() -> Array[int]:
	var along: Array[int] = []
	along.assign(range(_east().position.x, _east().end.x))
	return along

## A tile of the street's north sidewalk, its outer row, four tiles along.
func _north_side() -> Vector2i:
	return _east().position + Vector2i(3, 0)

## The south sidewalk's outer row.
func _south_row() -> int:
	return _east().end.y - 1

## The road's rows: its north lane's, then its south lane's.
func _lane_rows() -> Array[int]:
	var street := Lattices.across()
	return [_east().position.y + street.road_start(), _east().position.y + street.road_end() - 1]

func run(t: TestRunner) -> void:
	_map = StreetMap.full()
	_corridor = FakeCorridor.new().set_routes([EAST] as Array[Vector3i], [] as Array[Vector2i],
			[] as Array[Vector2i]).set_beside([BESIDE] as Array[Vector3i])
	_test_a_second_body_across_is_refused(t)
	_test_a_roadblock_keeps_the_far_sidewalk(t)
	_test_a_closing_roadblock_stands_only_off_her_routes(t)
	_test_a_street_a_seal_closes_refuses_nothing(t)
	_test_a_body_in_the_end_box_is_refused(t)
	_test_only_her_routes_streets_are_asked(t)
	_test_a_body_is_read_where_it_stands(t)
	_test_a_plan_read_once_is_read_again_once_it_moves(t)

## The rule keeps what it read of each plan standing round a candidate, so a plan moved after it was
## read (a beat her walk takes a place for, `EventPlan.stand_where()`) is read again where it now
## stands: the stall on the north sidewalk shuts the street with the one across from it while it
## stands there, and leaves it once it stands far off.
func _test_a_plan_read_once_is_read_again_once_it_moves(t: TestRunner) -> void:
	var rule := _rule()
	var north := _standing("market_stall", _north_side())
	var first: Array[EventPlan] = [north]
	var across := Vector2i(_north_side().x, _south_row())
	t.check(not rule.allows(_standing("market_stall", across), across, first, first),
			"with the stall on the north sidewalk a second across from it is refused")
	north.stand_where(_standing("market_stall", Vector2i(10, 10)))
	t.check(rule.allows(_standing("market_stall", across), across, first, first),
			"once that stall stands far from the street the second one stands")

## `id` standing at the middle of `tile`.
func _standing(id: String, tile: Vector2i) -> EventPlan:
	return EventPlan.new(Shipped.rows().by_id(id), _map.tile_to_world(tile))

func _rule() -> OneSidewalkOpenRule:
	return OneSidewalkOpenRule.new(_map, _corridor)

func _test_a_second_body_across_is_refused(t: TestRunner) -> void:
	var rule := _rule()
	var first: Array[EventPlan] = [_standing("market_stall", _north_side())]
	var refused := 0
	for x in _along():
		var tile := Vector2i(x, _south_row())
		if not rule.allows(_standing("market_stall", tile), tile, first, first):
			refused += 1
	t.check(refused == _along().size(),
			"a second stall across from the first is refused all along the street (%d of %d)"
			% [refused, _along().size()])
	var alone := Vector2i(_north_side().x, _south_row())
	t.check(rule.allows(_standing("market_stall", alone), alone, NONE, NONE),
			"a stall with nothing across stands")

func _test_a_roadblock_keeps_the_far_sidewalk(t: TestRunner) -> void:
	var rule := _rule()
	var first: Array[EventPlan] = [_standing("market_stall", _north_side())]
	var at := Vector2i(_north_side().x, _lane_rows()[1])
	var roadblock := _standing("roadblock", at)
	t.check(roadblock.obstructs() and roadblock.row().spans_the_street(),
			"the roadblock is a body that spans the street")
	t.check(not rule.allows(roadblock, at, first, first),
			"a roadblock across from a stall is refused: its band closes the other sidewalk")
	t.check(rule.allows(roadblock, at, NONE, NONE),
			"a roadblock alone stands: its band leaves the far sidewalk open")
	var standing: Array[EventPlan] = [roadblock]
	var stall := _standing("market_stall", _north_side())
	t.check(not rule.allows(stall, _north_side(), standing, standing),
			"a stall drawn after the roadblock, on the sidewalk it left open, is refused")
	for level: int in [EventDef.HEAT_HUNTS_LEVEL, Tuning.RESISTANCE_GOAL]:
		var hunting := Shipped.rows().heated(Shipped.rows()
				.by_id("roadblock"), level)
		var hot := EventPlan.new(hunting, _map.tile_to_world(at))
		t.check(hunting.ends_the_day() and rule.allows(hot, at, NONE, NONE),
				"at heat %d, where its guard hunts, a roadblock alone stands: its band is its body" % level)
		var hot_standing: Array[EventPlan] = [hot]
		t.check(not rule.allows(stall, _north_side(), hot_standing, hot_standing),
				"at heat %d a stall across from it is still refused" % level)
	# **Read where its body stands, on the kerb.** A poster crew on the far sidewalk's outer row
	# (pinned against the frontage, `EventDef.Pavement.AGAINST_THE_BUILDING`, so it stands where it
	# is drawn), level with the roadblock, closes that row beside it and not the inner row. The band
	# read on its kerb leaves the inner row's tiles clear past it, so the far sidewalk stays
	# walkable and the roadblock stands; read 16px across at its lane, the same band takes the inner
	# row's tile beside the crew and closes both sidewalks. An unpinned body there, such as a mast's
	# pole, stands on its band's middle and takes the inner row itself.
	var pole := EventPlan.new(Shipped.rows().by_id("poster_crew"),
			_map.tile_to_world(Vector2i(at.x, _north_side().y)))
	var with_the_pole: Array[EventPlan] = [pole]
	t.check(pole.obstructs() and rule.allows(roadblock, at, with_the_pole, with_the_pole),
			"a roadblock level with a poster crew on the far sidewalk's outer row stands: read on "
			+ "its kerb, its band leaves the inner row open past the crew")
	for level: int in [EventDef.HEAT_HUNTS_LEVEL, Tuning.RESISTANCE_GOAL]:
		var hot := EventPlan.new(
				Shipped.rows().heated(Shipped.rows().by_id("roadblock"),
				level), _map.tile_to_world(at))
		t.check(rule.allows(hot, at, with_the_pole, with_the_pole),
				"at heat %d the hunting roadblock beside the crew stands too: its guard's catch lies "
				% level + "inside its band, so its band is the disc read")

## Every row that stands mid street, the closing roadblock among them, takes both sidewalks from the
## street's middle, so on a street of her routes it is refused alone, at any lane: what
## `EventDef.stands_off_the_route()` restates for the bag, held here in step with the rule. On a
## street beside the routes, where no sidewalk is kept, it stands.
func _test_a_closing_roadblock_stands_only_off_her_routes(t: TestRunner) -> void:
	var rule := _rule()
	var asked := 0
	for def in CatalogueRows.every():
		if not def.stands_mid_street():
			continue
		asked += 1
		t.check(def.stands_off_the_route(),
				"%s stands mid street, so the route's bags hold no marble of it" % def.id())
		for row: int in _lane_rows():
			var at := Vector2i(_north_side().x, row)
			var closing := EventPlan.new(def, _map.tile_to_world(at))
			t.check(closing.obstructs(), "%s is a body that closes its street" % def.id())
			t.check(not rule.allows(closing, at, NONE, NONE),
					"%s alone on her route's street (lane row %d) is refused: its band takes both "
					% [def.id(), row] + "sidewalks")
	t.check(asked > 0, "there were rows that stand mid street to ask (%d)" % asked)
	var beside := _map.street_network().by_key(BESIDE)
	var rect := beside.tile_rect()
	var lane := rect.position + (Vector2i(3, Lattices.game().sidewalk()) if beside.horizontal
			else Vector2i(Lattices.game().sidewalk(), 3))
	var off := _standing("closing_roadblock", lane)
	t.check(rule.allows(off, lane, NONE, NONE),
			"a closing roadblock on a street beside her routes stands: that street keeps no sidewalk")

func _test_a_street_a_seal_closes_refuses_nothing(t: TestRunner) -> void:
	var rule := _rule()
	var seal := _standing("burst_water_main", Vector2i(_north_side().x, _lane_rows()[0]))
	seal.stand_as_a_seal()
	var standing: Array[EventPlan] = [seal]
	var at := _east().position + Vector2i(1, 0)
	t.check(rule.allows(_standing("market_stall", at), at, NONE, standing),
			"a stall on a street a seal already closes stands")

func _test_a_body_in_the_end_box_is_refused(t: TestRunner) -> void:
	var rule := _rule()
	var first: Array[EventPlan] = [_standing("market_stall", _north_side())]
	var corner := Vector2i(_east().position.x - 1, _east().position.y + Lattices.across().road_end())
	t.check(_map.street_network().segment_containing(corner) == null,
			"the corner is in the junction box, on no street")
	t.check(not rule.allows(_standing("barricade", corner), corner, first, first),
			"a barricade in the box reaching the street's last open sidewalk is refused")

func _test_only_her_routes_streets_are_asked(t: TestRunner) -> void:
	for key: Vector3i in [BESIDE, Vector3i(7, 7, 0)]:
		var segment := _map.street_network().by_key(key)
		var view := _corridor.view_of(segment)
		var rect := segment.tile_rect()
		var first_tile := rect.position + (Vector2i(3, 0) if segment.horizontal else Vector2i(0, 3))
		var second_tile := first_tile + (Vector2i(0, rect.size.y - 1) if segment.horizontal
				else Vector2i(rect.size.x - 1, 0))
		var first: Array[EventPlan] = [_standing("market_stall", first_tile)]
		t.check(view != PlacementView.View.ON_THE_ROUTE
				and _rule().allows(_standing("market_stall", second_tile), second_tile, first, first),
				"a street %s keeps its two walls" % ("beside the routes"
				if view == PlacementView.View.ROUTE_ADJACENT else "off the routes"))

## **Read where it stands.** The leaf blower is drawn on the lane tile of the south sidewalk's outer
## row, and stands on the middle of the band (`BodyStance.of_plan()`), half a tile in, where its
## body and hers beside it take both of the band's rows. Read at the lane tile, the inner row
## would stay walkable past it.
func _test_a_body_is_read_where_it_stands(t: TestRunner) -> void:
	var rule := _rule()
	var at := Vector2i(_north_side().x, _south_row())
	var blower := _standing("leaf_blower", at)
	t.check(blower.obstructs() and BodyStance.of_plan(_map, blower).center() != blower.body_at(),
			"the leaf blower is a body that stands off the lane tile it was drawn on")
	var first: Array[EventPlan] = [_standing("market_stall", _north_side())]
	t.check(not rule.allows(blower, at, first, first),
			"a leaf blower on the outer row across from a stall is refused: where it stands, it "
			+ "takes the whole south sidewalk")
	t.check(rule.allows(blower, at, NONE, NONE), "a leaf blower with nothing across stands")
