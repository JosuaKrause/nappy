extends RefCounted
## The day's pockets (`CrowdPockets`), and what a car asks of them.
##
## On a hand-laid lattice of nine by nine junction boxes (`StreetLayout.lay()`), with the four arms of one
## junction, or of two far apart, held by hand for the days that have pockets. **The car is real beside the
## record**, since what is held is what a car's question costs away from every pocket: no tile is worked out
## to ask about. Whether a sealed-in car stands and goes is `test_crowd_closures_a.gd`'s and its siblings'.

## A city that counts the tiles it is asked for.
class _CountingMap extends CityMap:
	var tiles_worked_out := 0

	## Overrides WorldMap.world_to_tile.
	func world_to_tile(world_position: Vector2) -> Vector2i:
		tiles_worked_out += 1
		return super(world_position)

## The two junctions a day seals, far apart along both axes.
const NEAR := Vector2i(2, 2)
const FAR := Vector2i(6, 6)
## How far off the rectangle round the pockets a place still counts as just outside it, in px.
const JUST := 0.5

func run(t: TestRunner) -> void:
	var map := _CountingMap.new(Lattices.game(), Lattices.map_of(Vector2i.ONE * 8))
	map.index_posts()
	StreetLayout.lay(map)
	var field := CrowdField.new(map, map.world_size() * 0.5)
	var pockets := CrowdPockets.new()
	pockets.refresh(map)
	t.check(not pockets.may_hold(map.world_size() * 0.5), "a day with no street held can hold nobody anywhere")
	var car := CrowdAgent.new(CrowdAgent.Kind.CAR)
	car.use_crowd_parts(null, pockets, null, null)
	car.setup(CrowdAgent.Kind.CAR, map, field, 7, 0.0)
	map.tiles_worked_out = 0
	t.check(not car.lane().strategy().is_in_a_pocket() and car.velocity() != Vector2.ZERO
			and map.tiles_worked_out == 0,
			"and a car asks about none there without working a tile out (%d worked out)"
			% map.tiles_worked_out)

	_seal(map, NEAR)
	pockets.refresh(map)
	var one := _round_what_it_holds(map, pockets)
	_test_the_rectangle_answers_as_the_tiles_do(t, map, pockets, one, "one pocket")
	_test_a_car_is_asked_by_where_it_stands(t, map, car, one)

	_seal(map, FAR)
	pockets.refresh(map)
	var both := _round_what_it_holds(map, pockets)
	_test_the_rectangle_answers_as_the_tiles_do(t, map, pockets, both, "two pockets far apart")
	var between := both.get_center()
	t.check(both.size.x > one.size.x * 2.0 and pockets.may_hold(between)
			and not pockets.holds(map.world_to_tile(between)),
			"the rectangle round two pockets takes in ground between them that is in neither (%s)" % between)

	map.clear_day_holds()
	pockets.refresh(map)
	t.check(not pockets.may_hold(one.get_center()) and not pockets.may_hold(both.get_center()),
			"the holds given up, there is nowhere to hold anybody again")
	car.free()

## Holds all four arms of `junction` for the day, which shuts it in.
func _seal(map: CityMap, junction: Vector2i) -> void:
	for arm: StreetNetwork.Segment in map.street_network().at_junction(junction):
		map.hold_segment(arm.key(), HeldStreets.Why.SEAL)

## The ground of the smallest rect of tiles holding every tile `pockets` answers for, found by asking it of
## every tile of the map.
func _round_what_it_holds(map: CityMap, pockets: CrowdPockets) -> Rect2:
	var tiles := Rect2i()
	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			if pockets.holds(Vector2i(x, y)):
				var one := Rect2i(x, y, 1, 1)
				tiles = tiles.merge(one) if tiles.has_area() else one
	return map.tile_rect_to_world(tiles)

## Inside, at the edge and outside: nowhere a pocket's tile is does `may_hold()` answer no, and it answers no
## just off every side of the rectangle round them.
func _test_the_rectangle_answers_as_the_tiles_do(t: TestRunner, map: CityMap, pockets: CrowdPockets,
		round_them: Rect2, what: String) -> void:
	var held := 0
	var missed := 0
	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			if not pockets.holds(Vector2i(x, y)):
				continue
			held += 1
			var ground := map.tile_rect_to_world(Rect2i(x, y, 1, 1))
			for at: Vector2 in [ground.position, ground.get_center(), ground.end - Vector2.ONE * JUST]:
				missed += int(not pockets.may_hold(at))
	t.check(held > 0 and missed == 0, "%s: every place in one of its %d tiles may be held (%d missed)"
			% [what, held, missed])
	var first := round_them.position
	var last := round_them.end - Vector2.ONE * JUST
	t.check(pockets.may_hold(first) and pockets.may_hold(last),
			"%s: the first and the last place of the rectangle round them may be" % what)
	var middle := round_them.get_center()
	var outside: Array[Vector2] = [
		Vector2(first.x - JUST, middle.y), Vector2(middle.x, first.y - JUST),
		Vector2(round_them.end.x, middle.y), Vector2(middle.x, round_them.end.y),
	]
	for at in outside:
		t.check(not pockets.may_hold(at) and not pockets.holds(map.world_to_tile(at)),
				"%s: just off it at %s nothing can be" % [what, at])

## **A car away from the rectangle works no tile out, and one in it is answered for its own tile.**
func _test_a_car_is_asked_by_where_it_stands(t: TestRunner, map: _CountingMap, car: CrowdAgent,
		round_them: Rect2) -> void:
	car.position = round_them.end + Vector2.ONE * JUST
	map.tiles_worked_out = 0
	t.check(not car.lane().strategy().is_in_a_pocket() and map.tiles_worked_out == 0,
			"a car outside the rectangle works no tile out to answer (%d)" % map.tiles_worked_out)
	car.position = map.tile_to_world(map.world_to_tile(round_them.get_center()))
	map.tiles_worked_out = 0
	var caught := car.lane().strategy().is_in_a_pocket()
	t.check(caught and map.tiles_worked_out == 1 and car.velocity() == Vector2.ZERO,
			"one standing in the pocket works its tile out, is caught and stands (%d worked out)"
			% map.tiles_worked_out)
