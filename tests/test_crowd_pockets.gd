extends RefCounted
## The day's pockets (`CrowdPockets`), and what a car asks of them.
##
## On a hand-laid lattice of nine by nine junction boxes (`StreetLayout.lay()`), with the four arms of one
## junction held by hand for the day that has a pocket. **The car is real beside the record**, since what is
## held is what a car's question costs on a day without one: no tile is worked out to ask about. Whether a
## sealed-in car stands and goes is `test_crowd_closures_a.gd`'s and its siblings'.

## A city that counts the tiles it is asked for.
class _CountingMap extends CityMap:
	var tiles_worked_out := 0

	## Overrides WorldMap.world_to_tile.
	func world_to_tile(world_position: Vector2) -> Vector2i:
		tiles_worked_out += 1
		return super(world_position)

func run(t: TestRunner) -> void:
	var map := _CountingMap.new(Lattices.game(), Lattices.map_of(Vector2i.ONE * 8))
	map.index_posts()
	StreetLayout.lay(map)
	var field := CrowdField.new(map, map.world_size() * 0.5)
	var pockets := CrowdPockets.new()
	pockets.refresh(map)
	t.check(not pockets.has_any(), "a day with no street held has no pocket")
	var car := CrowdAgent.new(CrowdAgent.Kind.CAR)
	car.use_crowd_parts(null, pockets, null, null)
	car.setup(CrowdAgent.Kind.CAR, map, field, 7, 0.0)
	map.tiles_worked_out = 0
	t.check(not car.lane().strategy().is_in_a_pocket() and car.velocity() != Vector2.ZERO
			and map.tiles_worked_out == 0,
			"and a car asks about none there without working a tile out (%d worked out)"
			% map.tiles_worked_out)
	var junction := Vector2i(4, 4)
	for arm: StreetNetwork.Segment in map.street_network().at_junction(junction):
		map.hold_segment(arm.key(), HeldStreets.Why.SEAL)
	pockets.refresh(map)
	t.check(pockets.has_any(), "a junction with all four arms held is a pocket")
	map.tiles_worked_out = 0
	car.lane().strategy().is_in_a_pocket()
	t.check(map.tiles_worked_out == 1, "and there a car works out its tile to ask (%d)" % map.tiles_worked_out)
	map.clear_day_holds()
	pockets.refresh(map)
	t.check(not pockets.has_any(), "the holds given up, there is none again")
	car.free()
