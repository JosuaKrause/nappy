extends "res://tests/test_resistance_neighbor_walks.gd"
## **On how many mornings the neighbor who goes to work gets in at the power station's door**, in cities 1 to `ASKED`,
## each on day `1 + seed % 9`, and, where he does not, what takes the door's two tiles. Not a suite: it prints rather than
## asserts. She stands at her door throughout, so what draws as she walks is not in it.
##
## About ten minutes: `tools/test.sh probes/golden_pelican_the_neighbors_door.gd | grep -E '^(DOOR|CITY)'`.

const ASKED := 30

## Overrides test_resistance_neighbor_walks.run.
func run(t: TestRunner) -> void:
	var goes_in := 0
	for seed_value in range(1, ASKED + 1):
		var day := 1 + seed_value % 9
		var walker := _morning_neighbor(t, day, seed_value)
		if walker == null:
			print("CITY %d day %d sends no neighbor" % [seed_value, day])
			_free_the_directors()
			continue
		var mover := EventInstance.mover_for(walker.row())
		var at := _walk_until_it_is_over(walker)
		var end := "in" if walker.is_gone() else "left" if _fewest_road_tiles(at, mover) == -1 else "gave up"
		if walker.is_gone():
			goes_in += 1
		print("CITY %d day %d: %s, by the door stand %s" % [seed_value, day, end, _what_stands_by_the_door()])
		_free_the_directors()
	_free_city()
	print("DOOR he goes in on %d of %d mornings" % [goes_in, ASKED])
	t.check(goes_in > 0, "he goes in somewhere")

## The rows whose ground, with her body beside it, takes a tile of the door's, each with how many it takes.
func _what_stands_by_the_door() -> Array[String]:
	var map := _city.map()
	var found: Array[String] = []
	for plan in RunCity.events(_city).plans():
		var takes := 0
		for tile in map.rect_tiles(map.power_station_door_tiles()):
			if plan.is_placed() and plan.shut_ground().is_within(map.tile_to_world(tile), Tuning.PLAYER_BODY_RADIUS):
				takes += 1
		if takes > 0:
			found.append("%s (%d) at %s" % [plan.row_id(), takes, map.world_to_tile(plan.placed_at())])
	return found
