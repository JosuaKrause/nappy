extends RefCounted
## What all sources together will land, as the old halo finds it (`ExcitementHalo._pick_and_predict()`), over drawn
## sources whose field is `impact.gd`'s, in two sets.

const Bits := preload("res://game/recordings/ports/bits.gd")
const Impact := preload("res://game/recordings/ports/impact.gd")


class Sources extends ExcitementSources:
	var held: Array = []

	## Overrides ExcitementSources.every_source.
	func every_source(into: Array) -> void:
		into.append_array(held)


class Still extends Baby:
	var rate := 0.0
	var feels := 1.0

	## Overrides Baby.decay_rate.
	func decay_rate() -> float:
		return rate

	## Overrides Baby.current_sensitivity.
	func current_sensitivity() -> float:
		return feels


var _random := RandomNumberGenerator.new()


func _place(within: float) -> Vector2:
	return Vector2(_random.randf_range(-within, within), _random.randf_range(-within, within))


func record() -> PackedStringArray:
	_random.seed = 4245
	var lines := PackedStringArray()
	var root := (Engine.get_main_loop() as SceneTree).root
	for i in 90:
		var her := _place(1000.0)
		var walks := Vector2.ZERO if _random.randi() % 3 == 0 else _place(230.0)
		var player := CharacterBody2D.new()
		root.add_child(player)
		player.global_position = her
		player.velocity = walks
		var baby := Still.new()
		baby.rate = _random.randf_range(0.0, 8.0)
		baby.feels = 0.5 if _random.randi() % 5 == 0 else 1.0
		baby._excitement = _random.randf_range(0.0, 100.0) if _random.randi() % 4 != 0 else _random.randf_range(0.0, 4.0)
		baby._last_self_incoming = _random.randf_range(0.0, 10.0) if _random.randi() % 3 == 0 else 0.0
		var sets: Array[ExcitementSources] = [Sources.new(), Sources.new()]
		var words: Array[String] = []
		var bodies: Array[Node2D] = []
		for j in _random.randi_range(0, 7):
			var body := Node2D.new()
			root.add_child(body)
			bodies.append(body)
			var source := Impact.Source.new(body)
			source.peak = _random.randf_range(1.0, 30.0)
			source.reach = _random.randf_range(40.0, 400.0)
			source.goes = Vector2.ZERO if _random.randi() % 2 == 0 else _place(200.0)
			source.reckoned = _random.randi() % 6 != 0
			body.global_position = her + _place(source.reach * 1.2)
			var which := 0 if _random.randi() % 2 == 0 else 1
			(sets[which] as Sources).held.append(source)
			words.append("%d:%s:%s:%s:%s:%d" % [which, Bits.place(body.global_position), Bits.of(source.peak),
					Bits.of(source.reach), Bits.place(source.goes), int(source.reckoned)])
		var halo := ExcitementHalo.new()
		halo.setup(sets, player, baby)
		halo._pick_and_predict()
		var total := 0.0
		var taken := 0.0
		for one in sets:
			for source: ExcitementSource in (one as Sources).held:
				total = source._player_expected_total_landing
				taken = source._player_expected_decay_taken
		var series: Array[String] = []
		for rate in halo._series:
			series.append(Bits.of(rate))
		lines.append("lands %s %s %s %s %s %s %s %s %s %s" % [Bits.place(her), Bits.place(walks), Bits.of(baby.rate),
				Bits.of(baby.feels), Bits.of(baby._excitement), Bits.of(baby._last_self_incoming),
				",".join(words) if words else "-", ",".join(series), Bits.of(total) if words else "-",
				Bits.of(taken) if words else "-"])
		halo.free()
		baby.free()
		player.free()
		for body in bodies:
			body.free()
	return lines
