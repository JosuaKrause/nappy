extends Node
## The walks. Each is one line `walk`, a line `solid` for each body within reach of it, then a line `step` for each step
## of the tick: what was held, and what stood after it.

const SEED := 4242
const STEP := 1.0 / 30.0
## How far from where a walk begins its solid things are written down, in px: farther than any of them goes.
const REACH := 3000.0

var _out: PackedStringArray = []
var _city: City
var _map: CityMap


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


func record(folder: String) -> void:
	var run := RunCity.started_run(SEED)
	_city = RunCity.new_city(load("res://scenes/world/city.tscn") as PackedScene)
	add_child(_city)
	_map = (load("res://tests/city_map_cache.gd") as GDScript).call("of", SEED)
	RunCity.build(_city, run, _map, RunCity.new_builder())
	await get_tree().physics_frame
	for walk: Array in _walks():
		await _walk(walk)
	var file := FileAccess.open(folder.path_join("walks.answers"), FileAccess.WRITE)
	file.store_string("\n".join(_out) + "\n")
	file.close()


func _walk(walk: Array) -> void:
	var from: Vector2 = walk[1]
	var parked: Array[StaticBody2D] = []
	if walk[2]:
		for side: float in [-1.0, 1.0]:
			parked.append(_car(from + Vector2(side * 38.0, 60.0)))
	_out.append("walk %s %s" % [walk[0], _place(from)])
	for node in _solids(self):
		if node.global_position.distance_to(from) < REACH:
			_solid(node)
	var her: Stroller = (load("res://scenes/player/stroller.tscn") as PackedScene).instantiate()
	her.use_lead_growth(Vector2(Tuning.CAMERA_LEAD_GROWS_ACROSS_MOST, Tuning.CAMERA_LEAD_GROWS_DOWN))
	her.set_map(_map)
	add_child(her)
	(her.get_node("Baby") as Baby).set_world(_city)
	her.reset_at(from)
	for held: Array in walk[3]:
		for _step in roundi(float(held[0]) / STEP):
			_hold("move_right", held[1])
			_hold("move_left", -float(held[1]))
			_hold("move_down", held[2])
			_hold("move_up", -float(held[2]))
			_hold("run", held[3])
			var keys := Input.get_vector("move_left", "move_right", "move_up", "move_down")
			# The signal comes before the step of a tick, so the second one sees what the first's made.
			await get_tree().physics_frame
			_note(her, keys, float(held[3]) > 0.0)
	for action: String in ["move_right", "move_left", "move_down", "move_up", "run"]:
		Input.action_release(action)
	her.free()
	for car in parked:
		car.free()


func _hold(action: String, by: float) -> void:
	if by > 0.0:
		Input.action_press(action, by)
	else:
		Input.action_release(action)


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


func _note(her: Stroller, keys: Vector2, runs: bool) -> void:
	var baby := her.get_node("Baby") as Baby
	var at := her.global_position
	_out.append("step %s %d %s %s %s %s %s %s %s %s %s %s %d" % [_place(keys), int(runs), _place(at),
			_place(her.velocity), _place(her.facing_direction()), _place(her.view_place_of_the_tick()),
			_number(her.view_margin_of_the_tick()), _number(baby.excitement_level()), _number(baby.sleepiness_level()),
			_number(_city.decay_multiplier(at)), _number(_city.sleepiness_multiplier(at)),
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


func _solid(node: Node2D) -> void:
	var shape := (node as CollisionShape2D).shape
	var along := node.global_transform.x.normalized()
	if shape is RectangleShape2D:
		_out.append("solid box %s %s %s" % [_place(node.global_position), _place(along),
				_place((shape as RectangleShape2D).size * 0.5)])
	elif shape is CircleShape2D:
		_out.append("solid disc %s %s" % [_place(node.global_position), _number((shape as CircleShape2D).radius)])
	elif shape is CapsuleShape2D:
		var pole := shape as CapsuleShape2D
		_out.append("solid pole %s %s %s %s" % [_place(node.global_position), _place(node.global_transform.y.normalized()),
				_number(pole.height * 0.5 - pole.radius), _number(pole.radius)])
	elif shape is ConvexPolygonShape2D:
		var corners: PackedStringArray = []
		for corner in (shape as ConvexPolygonShape2D).points:
			corners.append(_place(corner))
		_out.append("solid outline %s %s %s" % [_place(node.global_position), _place(along), " ".join(corners)])
	else:
		printerr("walks.gd: a shape this script does not write down: %s" % shape)


## A number and a place by their bits: 8 bytes, and 4 for each part.
func _number(value: float) -> String:
	return PackedFloat64Array([value]).to_byte_array().hex_encode()


func _place(at: Vector2) -> String:
	return PackedFloat32Array([at.x, at.y]).to_byte_array().hex_encode()
