extends RefCounted
## The mark the events raise over her head (`WarningBoard.warn_about_the_ground_she_is_on()`), over live events of the
## catalogue's rows standing in drawn states round her.

const Bits := preload("res://game/recordings/ports/bits.gd")


## A live event that says what it is told to, of one row.
class Thing extends EventInstance:
	var row_of_it: EventDef
	var closes := false
	var gone := false
	var hand := false
	var lost := false
	var warns := false
	var waits := false
	var goes := Vector2.ZERO

	func drives() -> bool:
		return row_of_it.drives()

	func closes_on(_point: Vector2) -> bool:
		return closes

	func is_gone() -> bool:
		return gone

	func ends_the_day() -> bool:
		return row_of_it.ends_the_day()

	func is_warning_by_his_raised_hand_alone() -> bool:
		return hand

	func has_lost_its_guard() -> bool:
		return lost

	func core_within() -> float:
		return row_of_it.core_within()

	func heard_within() -> float:
		return row_of_it.heard_within()

	func is_telegraphing() -> bool:
		return warns

	func is_waiting() -> bool:
		return waits

	func travel_velocity() -> Vector2:
		return goes


var _random := RandomNumberGenerator.new()


func _place(within: float) -> Vector2:
	return Vector2(_random.randf_range(-within, within), _random.randf_range(-within, within))


func record() -> PackedStringArray:
	_random.seed = 4247
	var lines := PackedStringArray()
	var lattice := StreetLattice.new(CitySizes.read({}))
	var catalogue := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice)
	var deadly: Array[EventDef] = []
	var others: Array[EventDef] = []
	for row in catalogue.all():
		(deadly if row.ends_the_day() or row.drives() else others).append(row)
	var player := Stroller.new()
	for i in 500:
		var world := EventWorld.new()
		world._player = player
		player.global_position = _place(1000.0)
		player.velocity = Vector2.ZERO if _random.randi() % 3 == 0 else _place(230.0)
		var things: Array[Thing] = []
		var words: Array[String] = []
		for j in 1 + (_random.randi() % 3 if i % 3 == 0 else 0):
			var thing := Thing.new()
			var pool := deadly if _random.randi() % 6 != 0 else others
			thing.row_of_it = pool[_random.randi() % pool.size()]
			var core := thing.row_of_it.core_within()
			var far: float = [0.5, core * 0.9, core + 30.0, core + 120.0,
					thing.row_of_it.heard_within()][_random.randi() % 5]
			thing.global_position = player.global_position + _place(1.0).normalized() * far * _random.randf_range(0.8, 1.2)
			thing.closes = _random.randi() % 2 == 0
			thing.gone = _random.randi() % 10 == 0
			thing.hand = _random.randi() % 10 == 0
			thing.lost = _random.randi() % 10 == 0
			thing.warns = _random.randi() % 4 == 0
			thing.waits = _random.randi() % 6 == 0
			thing.goes = Vector2.ZERO if _random.randi() % 3 == 0 \
					else thing.global_position.direction_to(player.global_position) * _random.randf_range(-100.0, 250.0)
			world.take_in(thing)
			things.append(thing)
			words.append("%s:%s:%s:%d%d%d%d%d%d" % [thing.row_of_it.id(), Bits.place(thing.global_position),
					Bits.place(thing.goes), int(thing.closes), int(thing.gone), int(thing.hand), int(thing.lost),
					int(thing.warns), int(thing.waits)])
		player.stand_down(&"events")
		WarningBoard.new(world).warn_about_the_ground_she_is_on()
		lines.append("mark %s %s %s %d" % [Bits.place(player.global_position), Bits.place(player.velocity),
				",".join(words), int(player.alert_level())])
		for thing in things:
			thing.free()
	player.free()
	return lines
