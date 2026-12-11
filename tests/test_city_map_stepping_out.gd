extends RefCounted
## `CityMap.stepping_out_position()`, the spot where stepping out of her front door facing south puts
## her, against the map's other answer about her door, `doorstep_world_position()`, which the day's end,
## the flood from home and every placement that anchors on her door's street keep. A direct test of
## the city map, on the real cities the generator builds: the guarantee is about the notch the
## generator carves and the sidewalk it leaves below, which a hand-drawn map would only restate.

const MapCache := preload("res://tests/city_map_cache.gd")

const SEEDS: Array[int] = [4242, 3, 77, 166299, 12, 31, 58]

func run(t: TestRunner) -> void:
	for seed_value: int in SEEDS:
		var map := MapCache.of(seed_value)
		_test_she_appears_in_the_notch_under_the_door(t, map, seed_value)
		_test_the_doorstep_is_straight_down_from_where_she_appears(t, map, seed_value)

## Centred under the door and half a tile below its foot, on the notch's first row, which is her own
## front-door ground (`HOME`), walkable, and never on a wall.
func _test_she_appears_in_the_notch_under_the_door(t: TestRunner, map: CityMap, seed_value: int) -> void:
	var notch := map.tile_rect_to_world(map.home_tile_rect())
	var at := map.stepping_out_position()
	t.check(is_equal_approx(at.x, notch.get_center().x),
			"seed %d: centred under the door, the middle of the notch (%s, notch %s)" % [seed_value, at, notch])
	t.check(is_equal_approx(at.y, notch.position.y + Tuning.TILE_SIZE * 0.5),
			"seed %d: half a tile below the door's foot, which stands at the notch's back (%s)" % [seed_value, at])
	var tile := map.world_to_tile(at)
	t.check(map.tile_type_at_world(at) == GameEnums.TileType.HOME and map.is_walkable(tile),
			"seed %d: on the notch's walkable ground (%s)" % [seed_value, at])

## The day's other anchor is the sidewalk tile below the notch and she walks there straight down:
## every tile between is walkable, and the sidewalk is below her and on her own column. A day's end,
## the flood from home and the placements keep `doorstep_world_position()` because of this.
func _test_the_doorstep_is_straight_down_from_where_she_appears(t: TestRunner, map: CityMap,
		seed_value: int) -> void:
	var at := map.stepping_out_position()
	var doorstep := map.doorstep_world_position()
	t.check(is_equal_approx(at.x, doorstep.x) and doorstep.y > at.y,
			"seed %d: the doorstep is straight below where she appears (%s, %s)" % [seed_value, at, doorstep])
	var from := map.world_to_tile(at)
	var to := map.world_to_tile(doorstep)
	var clear := true
	for y in range(from.y, to.y + 1):
		clear = clear and map.is_walkable(Vector2i(from.x, y)) and map.is_walkable(Vector2i(to.x, y))
	t.check(clear and to.y > from.y,
			"seed %d: and the way down to it is walkable on both tiles of the column" % seed_value)
