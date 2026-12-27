extends RefCounted
## What the old game says a source will net her (`ExcitementSource.expected_impact_at()`), over drawn sources whose
## field falls off in a straight line to nothing at their reach.

const Bits := preload("res://game/recordings/ports/bits.gd")


class Source extends ExcitementSource:
	var peak := 0.0
	var reach := 0.0
	var goes := Vector2.ZERO
	var reckoned := true
	var catches := 0.0

	func at_from(point: Vector2, from: Vector2) -> float:
		return maxf(0.0, peak * (1.0 - from.distance_to(point) / reach))

	## Overrides ExcitementSource._field.
	func _field(at: Vector2) -> float:
		return at_from(at, body().global_position)

	## Overrides ExcitementSource._projected_field.
	func _projected_field(its_place: Vector2, her_place: Vector2, _velocity: Vector2) -> float:
		return at_from(her_place, its_place)

	## Overrides ExcitementSource._projection_velocity.
	func _projection_velocity() -> Vector2:
		return goes

	## Overrides ExcitementSource._projection_reach.
	func _projection_reach() -> float:
		return reach

	## Overrides ExcitementSource._projects.
	func _projects() -> bool:
		return reckoned

	## Overrides ExcitementSource._expected_catch_at.
	func _expected_catch_at(_player_position: Vector2) -> float:
		return catches


var _random := RandomNumberGenerator.new()


func _place(within: float) -> Vector2:
	return Vector2(_random.randf_range(-within, within), _random.randf_range(-within, within))


func record() -> PackedStringArray:
	_random.seed = 4242
	var lines := PackedStringArray()
	var body := Node2D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(body)
	for i in 400:
		var source := Source.new(body)
		body.global_position = _place(1000.0)
		source.peak = _random.randf_range(1.0, 30.0)
		source.reach = _random.randf_range(40.0, 400.0)
		source.goes = Vector2.ZERO if _random.randi() % 3 == 0 else _place(200.0)
		source.reckoned = _random.randi() % 6 != 0
		source.catches = _random.randf_range(0.0, 50.0) if _random.randi() % 5 == 0 else 0.0
		var her := body.global_position + _place(source.reach * 1.5)
		var walks := Vector2.ZERO if _random.randi() % 3 == 0 else _place(230.0)
		var met := _random.randi() % 4 != 0
		var sensitivity := _random.randf_range(0.2, 2.0)
		var total := _random.randf_range(0.0, 200.0) if _random.randi() % 5 != 0 else 0.0
		var taken := _random.randf_range(0.0, 60.0)
		if met:
			source.set_her_motion(walks, 3.0, sensitivity)
			source.set_expected_horizon(total, taken)
		var words: Array[String] = [Bits.place(body.global_position), Bits.of(source.peak), Bits.of(source.reach),
				Bits.place(source.goes), str(int(source.reckoned)), Bits.of(source.catches), Bits.place(her),
				str(int(met)), Bits.place(walks), Bits.of(sensitivity), Bits.of(total), Bits.of(taken),
				Bits.of(source.expected_impact_at(her))]
		lines.append(Bits.line(words))
	body.free()
	return lines
