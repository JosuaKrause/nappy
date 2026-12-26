extends RefCounted
## `WayOnFoot`: which way some ground lies from a tile on foot, the walk the wrong-way arrow and the walk home's
## arrow point the first step of. How the step is chosen and that it is always one nearer is held over the
## route's ground in `test_way_to_route.gd`; here is what an arrow that stands while she walks asks besides,
## whether its step is still true (`still_leads()`) and whether its walk is still open over ground shut since
## (`still_stands()`), and that ground forgotten has no way.
##
## **The field is swept over the map's own tile grid** (`CityMap.walk_field_from()`), so the ground is a real
## `CityMap` of streets (`StreetMap.full()`), as it is there.

func run(t: TestRunner) -> void:
	_test_on_open_ground_either_of_two_short_ways_still_leads(t)
	_test_on_a_street_only_the_step_along_it_still_leads(t)
	_test_a_way_still_stands_while_a_walk_as_short_is_open(t)
	_test_ground_forgotten_has_no_way(t)

func _box(junction: Vector2i) -> Rect2i:
	return Lattices.game().box_rect(junction)

## A walk to the tiles of the box at junction (2, 2), on `map`.
func _to_the_box(map: CityMap) -> WayOnFoot:
	var way := WayOnFoot.new(map)
	way.lead_to(map.rect_tiles(_box(Vector2i(2, 2))), {})
	return way

## A lawn on the block south-east of the box leads to it as well up as left: whichever the arrow points stays
## true, the ways away from the box are not, and neither is a way on the box itself.
func _test_on_open_ground_either_of_two_short_ways_still_leads(t: TestRunner) -> void:
	var map := StreetMap.full()
	var box := _box(Vector2i(2, 2))
	var lawn := Rect2i(box.end, Vector2i(5, 5))
	map.fill_rect(lawn, GameEnums.TileType.PARK)
	var way := _to_the_box(map)
	var on_it := lawn.position + Vector2i(2, 2)
	t.check(way.still_leads(on_it, Vector2i.UP) and way.still_leads(on_it, Vector2i.LEFT),
			"up and left are both a step nearer on the lawn")
	t.check(not way.still_leads(on_it, Vector2i.DOWN) and not way.still_leads(on_it, Vector2i.RIGHT),
			"down and right lead away")
	t.check(not way.still_leads(box.position, Vector2i.LEFT), "at the ground itself no step leads on")

## On a street that leads there, a step across it is no longer the arrow's, though a tile on the far side may be as near.
func _test_on_a_street_only_the_step_along_it_still_leads(t: TestRunner) -> void:
	var map := StreetMap.full()
	var street := Lattices.game().street_rect(Vector2i(2, 2), true)
	var way := WayOnFoot.new(map)
	# Ground on the street's upper sidewalk, so that from its lower one the step up is one nearer too.
	way.lead_to([street.position], {})
	var below := street.position + Vector2i(4, street.size.y - 1)
	t.check(way.steps_from(below + Vector2i.UP) == way.steps_from(below) - 1, "the step across is one nearer")
	t.check(way.still_leads(below, Vector2i.LEFT) and not way.still_leads(below, Vector2i.UP),
			"but the arrow runs along the street")
	t.check(way.toward(below, Vector2.ZERO) == Vector2i.LEFT, "as the step it points does")

## Ground shut since the sweep takes the way from a tile only where no walk as short is left: her
## own lane of the street left open is one, the whole width shut leaves none.
func _test_a_way_still_stands_while_a_walk_as_short_is_open(t: TestRunner) -> void:
	var map := StreetMap.full()
	var way := _to_the_box(map)
	var street := Lattices.game().street_rect(Vector2i(2, 2), true)
	var from := street.position + Vector2i(6, 2)
	var shut := {}
	var is_shut := func(tile: Vector2i) -> bool: return shut.has(tile)
	t.check(way.still_stands(from, is_shut), "nothing shut since: it stands")
	for y in street.size.y:
		if y != 2:
			shut[street.position + Vector2i(3, y)] = true
	t.check(way.still_stands(from, is_shut), "every lane but hers shut: it stands")
	shut[street.position + Vector2i(3, 2)] = true
	t.check(not way.still_stands(from, is_shut), "hers shut too: it does not")

func _test_ground_forgotten_has_no_way(t: TestRunner) -> void:
	var map := StreetMap.full()
	var way := _to_the_box(map)
	var beside := _box(Vector2i(2, 2)).end + Vector2i(3, -1)
	t.check(way.steps_from(beside) == 4 and way.toward(beside, Vector2.ZERO) == Vector2i.LEFT, "a way while it is led there")
	way.forget()
	t.check(way.steps_from(beside) < 0 and way.toward(beside, Vector2.ZERO) == Vector2i.ZERO
			and not way.still_leads(beside, Vector2i.LEFT), "and none once it is forgotten")
