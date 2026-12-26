extends "res://game/recordings/her/asking.gd"
## Walks through the old game's cities: six short ones of the recorded city 4242 for the small set, twenty of two minutes
## with drawn keys, in it and another, for the large one.

const SEED := 4242
const OTHER_SEED := 777
## How far from where a walk begins its solid things are written down, in px: farther than any of them goes.
const REACH := 3000.0
const FAR_REACH := 9000.0

var _city: City
var _map: CityMap


func record(folder: String, size: String) -> void:
	if size == "small":
		await _stand_in(SEED)
		for walk: Array in _walks():
			await _walk(walk, REACH)
		write(folder, "walks")
		return
	for seed_of_city: int in [SEED, OTHER_SEED]:
		await _stand_in(seed_of_city)
		for walk: Array in _long_walks():
			await _walk(walk, FAR_REACH)
		write(folder, "long%d" % seed_of_city)


func _stand_in(seed_of_city: int) -> void:
	if _city != null:
		_city.free()
	var run := RunCity.started_run(seed_of_city)
	_city = RunCity.new_city(load("res://scenes/world/city.tscn") as PackedScene)
	add_child(_city)
	_map = (load("res://tests/city_map_cache.gd") as GDScript).call("of", seed_of_city)
	RunCity.build(_city, run, _map, RunCity.new_builder())
	await get_tree().physics_frame


## `[name, from, whether two cars are parked round her, [[seconds, right, down, run], ...]]`
func _walks() -> Array:
	var home := _map.doorstep_world_position()
	var park := _gate()
	return [
		["open_street", home, false, [[3, 1, 0, 0], [2, 1, 1, 0], [0.3, 0, 0, 0], [2, -1, 0, 0], [3, 0, 1, 0],
				[2, -1, 1, 0], [1, 0, 0, 0], [5, 1, 0, 0], [3, 0.5, 0.2, 0]]],
		["along_a_house", home, false, [[1, 0, -1, 0], [4, 1, -1, 0], [4, -1, -1, 0], [3, 0.3, -1, 0], [2, 0.2, -1, 0],
				[4, 1, -0.4, 1], [3, -1, 0, 0]]],
		["into_a_corner", home, false, [[3, -1, -1, 0], [2, -1, 0, 0], [2, 0, -1, 0], [4, 1, -1, 0], [3, 1, 0, 1],
				[3, 1, 1, 0], [3, -1, -1, 1]]],
		["between_two_cars", home + Vector2(0.0, 40.0), true, [[2, 0, 1, 0], [2, 1, 1, 0], [2, -1, 1, 0], [2, 0, 1, 0],
				[2, 0, -1, 0], [2, 1, -1, 0], [3, -1, 0.1, 0], [3, 1, 0.3, 0]]],
		["a_parks_gate", park[0], false, [[4, park[1].x, park[1].y, 0], [3, 1, park[1].y, 0], [3, -1, park[1].y, 0],
				[4, -park[1].x, -park[1].y, 0], [3, 1, 0, 0], [3, park[1].x, park[1].y, 0], [4, -1, 0.4, 0]]],
		["until_out_of_breath", home, false, [[4, 1, 0, 1], [4, 0, 1, 1], [4, -1, 0, 1], [4, 1, 1, 1], [2, 0, 0, 0],
				[4, 0, -1, 0], [4, 1, 0, 1]]],
	]


## Ten walks of two minutes, from her door and from a park's gate, held a way for half a second to six.
func _long_walks() -> Array:
	var found := []
	var park := _gate()
	var draw := RandomNumberGenerator.new()
	for i in 10:
		draw.seed = 500 + i
		var held := []
		var left := 125.0
		while left > 0.0:
			var way := Vector2(draw.randi() % 3 - 1, draw.randi() % 3 - 1) if draw.randf() < 0.7 \
					else Vector2.from_angle(draw.randf() * TAU)
			var long := draw.randf_range(0.5, 6.0)
			held.append([long, way.x, way.y, int(draw.randf() < 0.3)])
			left -= long
		found.append(["long_%d" % i, _map.doorstep_world_position() if i % 2 == 0 else park[0], false, held])
	return found


## Just outside a park, at the calm tile nearest to home that has a street beside it, and the way in.
func _gate() -> Array:
	var home := _map.home_tile()
	var best := Vector2i.ZERO
	var way := Vector2i.DOWN
	var far := INF
	for tile in _map.tiles_of_type(GameEnums.TileType.PARK):
		for step: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if Tile.is_calm(_map.tile_at(tile + step)) or not _map.is_walkable(tile + step) or not _map.is_walkable(tile):
				continue
			var off := float((tile - home).length_squared())
			if off < far:
				far = off
				best = tile + step
				way = -step
	return [_map.tile_to_world(best), Vector2(way)]


func _walk(walk: Array, reach: float) -> void:
	var from: Vector2 = walk[1]
	var parked: Array[StaticBody2D] = []
	if walk[2]:
		for side: float in [-1.0, 1.0]:
			parked.append(_car(from + Vector2(side * 38.0, 60.0)))
	_out.append("walk %s %s" % [walk[0], _place(from)])
	for node in _solids(self):
		if node.global_position.distance_to(from) < reach:
			_solid(node)
	var her := _made(_map)
	add_child(her)
	(her.get_node("Baby") as Baby).set_world(_city)
	her.reset_at(from)
	for held: Array in walk[3]:
		await _keep_holding(her, held, _note)
	_let_go()
	her.free()
	for car in parked:
		car.free()


func _car(at: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(40.0, 90.0)
	shape.shape = box
	body.add_child(shape)
	body.position = at
	add_child(body)
	return body


## A step in the city has the baby's meters too, and what they go by.
func _note(her: Stroller, keys: Vector2, runs: bool) -> void:
	var baby := her.get_node("Baby") as Baby
	var at := her.global_position
	_out.append("%s %s %s %s %s %s %d" % [_step_of(her, keys, runs), _number(baby.excitement_level()),
			_number(baby.sleepiness_level()), _number(_city.decay_multiplier(at)), _number(_city.sleepiness_multiplier(at)),
			_number(her._figure._step.at_the_tick()), int(_city.is_alley(at))])


func _solids(under: Node) -> Array[Node2D]:
	var found: Array[Node2D] = []
	for node in under.find_children("*", "CollisionShape2D", true, false):
		var shape := node as CollisionShape2D
		var body := shape.get_parent() as StaticBody2D
		if body != null and not shape.disabled and body.collision_layer & 1:
			found.append(shape)
	for node in under.find_children("*", "CollisionPolygon2D", true, false):
		printerr("walks.gd: an outline this script does not write down: %s" % node.get_path())
	return found
