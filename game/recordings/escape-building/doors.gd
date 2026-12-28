extends RefCounted
## The escape building's doors and their black, picture by picture, into `doors.txt`: a line for each picture, with where
## she was put and what was handed in, and then how black the screen is, which part is lit and what was said.
##
## A picture is what the old game does in one frame: `process_player()`, then the step of the fade's tween, which the tree
## takes after every node has had its frame. No frame passes here; the tween is stepped by hand.

var _lines: Array[String] = []
var _scene: InteriorScene
var _her: Node2D
var _is_chased := false
var _said: Array[String] = []
var _stepped: Tween = null
var _is_over := false
## Where she is, which a door moves.
var _at := Vector2.ZERO


func record(folder: String, _large: bool, root: Node) -> void:
	_scene = InteriorScene.new()
	root.add_child(_scene)
	_her = Node2D.new()
	root.add_child(_her)
	_scene.let_her_turn_back_while(func() -> bool: return _is_chased)
	_scene.arrived_through_a_door.connect(func(at: Vector2, look: Vector2, black: float) -> void:
			_at = at
			_said.append("door:%s:%s:%s" % [_v(at), _v(look), _n(black)]))
	_scene.exit_requested.connect(func() -> void: _said.append("exit"))
	_at = _scene.map().start_world_position()
	_through_every_door()
	_turning_back()
	_long_pictures()
	_cut_off()
	_out_of_the_building()
	_at_random()
	FileAccess.open(folder.path_join("doors.txt"), FileAccess.WRITE).store_string("\n".join(_lines) + "\n")
	_scene.free()
	_her.free()


func _v(at: Vector2) -> String:
	return PackedFloat32Array([at.x, at.y]).to_byte_array().hex_encode()


func _n(value: float) -> String:
	return PackedFloat64Array([value]).to_byte_array().hex_encode()


func _fade_on(delta: float) -> void:
	var fade: Tween = _scene._fade
	if fade != _stepped:
		_stepped = fade
		_is_over = false
	if fade != null and not _is_over and fade.is_valid():
		_is_over = not fade.custom_step(delta)


func _after(words: Array) -> void:
	var black := PackedFloat32Array([_scene._fade_rect.modulate.a]).to_byte_array().hex_encode()
	var lit := InteriorMap.part_at(_scene._lit_for)
	words.append_array([black, lit if lit else "-", ",".join(_said) if _said else "-"])
	_said.clear()
	_lines.append(" ".join(words))


func _picture(delta: float) -> void:
	var was := _at
	_her.global_position = was
	_scene.process_player(_her, delta)
	_fade_on(delta)
	_after(["picture", _n(delta), int(_is_chased), _v(was)])


func _pictures(count: int, delta: float) -> void:
	for i in count:
		_picture(delta)


func _clear() -> void:
	_scene.clear_fade()
	_after(["clear"])


## A picture once she has left the building: the tween alone goes on.
func _outside(delta: float) -> void:
	_fade_on(delta)
	_after(["outside", _n(delta)])


func _on(id: String) -> Vector2:
	return _scene.map().tile_to_world(_scene.map().door(id).tile)


## Away from every door, so that the latch lets go.
func _away() -> void:
	_at += Vector2(0.0, 70.0) if _at.y < 300.0 else Vector2(0.0, -70.0)
	_picture(1.0 / 60.0)


func _through_every_door() -> void:
	_pictures(3, 1.0 / 60.0)
	for id: String in _scene.map().door_ids():
		_away()
		_at = _on(id)
		_pictures(30, 1.0 / 60.0)
		_pictures(30, 1.0 / 60.0)
		# Back and forth across the circle it came out of, and on it once more.
		var out := _at
		_at = out + Vector2(0.0, 40.0)
		_pictures(3, 1.0 / 60.0)
		_at = out
		_pictures(30, 1.0 / 60.0)
		_at = out + Vector2(60.0, 0.0)
		_picture(1.0 / 60.0)
		_at = out
		_pictures(8, 0.1)
		_pictures(6, 0.1)


func _turning_back() -> void:
	for chased: bool in [true, false]:
		for id: String in ["hallway_second:left", "stairwell_left:landing_first", "lobby:right", "stairwell_right:landing_first"]:
			for by: Vector2 in [Vector2(0.0, -2.0), Vector2(0.0, 2.0), Vector2.ZERO, Vector2(0.0, -0.9), Vector2(0.0, 1.1), Vector2(8.0, 0.0)]:
				_is_chased = false
				_clear()
				_pictures(1, 0.5)
				_away()
				_at = _on(id)
				_pictures(9, 0.1)
				_is_chased = chased
				var out := _at
				_at = out + by
				_pictures(3, 0.05)
				_at = out + by * 2.0
				_pictures(9, 0.1)
		# Onto the tile from beside it, toward the opening and away from it.
		for id: String in ["hallway_second:left", "stairwell_left:landing_second"]:
			for from: float in [32.0, -32.0]:
				_is_chased = false
				_away()
				_at = _on(id)
				_pictures(9, 0.1)
				_at = _on(id) + Vector2(0.0, from)
				_picture(1.0 / 60.0)
				_is_chased = chased
				_at = _on(id) + Vector2(0.0, signf(from) * 0.5)
				_pictures(9, 0.1)
	_is_chased = false


func _long_pictures() -> void:
	for delta: float in [0.35, 0.3499, 0.36, 0.5, 0.69, 0.7, 0.71, 2.0, 0.0]:
		_clear()
		_pictures(1, 1.0)
		_away()
		_at = _on("hallway_second:left")
		_pictures(3, delta)
		_pictures(3, 0.2)


func _cut_off() -> void:
	for after: int in [1, 10, 20, 24, 30, 40]:
		_clear()
		_pictures(1, 1.0)
		_away()
		_at = _on("hallway_first:left")
		_pictures(after, 1.0 / 60.0)
		_clear()
		_at = _scene.map().start_world_position()
		_pictures(30, 1.0 / 60.0)
	# A second door while the black of the first still goes.
	_is_chased = true
	_away()
	_at = _on("hallway_first:right")
	_pictures(26, 1.0 / 60.0)
	_at = _on("hallway_second:right")
	_pictures(60, 1.0 / 60.0)
	_is_chased = false


func _out_of_the_building() -> void:
	for delta: float in [1.0 / 60.0, 0.1, 0.5]:
		_clear()
		_pictures(1, 1.0)
		_away()
		_at = _scene.map().tile_to_world(_scene.map().exit_position())
		_pictures(26, delta)
		_clear()
		for i in 25:
			_outside(delta)
	# Cleared while the exit's black is still coming.
	_pictures(1, 1.0)
	_away()
	_at = _scene.map().tile_to_world(_scene.map().exit_position())
	_pictures(8, 1.0 / 60.0)
	_clear()
	for i in 12:
		_outside(1.0 / 60.0)


func _at_random() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var places: Array[Vector2] = []
	for id: String in _scene.map().door_ids():
		places.append(_on(id))
	places.append(_scene.map().tile_to_world(_scene.map().exit_position()))
	var near := places[0]
	for i in 1200:
		if rng.randf() < 0.05:
			near = places[rng.randi_range(0, places.size() - 1)]
			_at = near
		if rng.randf() < 0.3:
			_at += Vector2(rng.randf_range(-6.0, 6.0), rng.randf_range(-30.0, 30.0))
		elif rng.randf() < 0.1:
			_at = near + Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(-3.0, 3.0))
		if rng.randf() < 0.1:
			_is_chased = not _is_chased
		if rng.randf() < 0.01:
			_clear()
		_picture(rng.randf_range(0.0, 0.12))
