extends RefCounted
## A day's crowd as the old `Crowd` makes it, and as it goes on for ninety steps while the place its field lies round
## jumps: every body's numbers by their bits, after the day's start and after some of the steps.
##
## The crowd stands on a made city with nothing of a day's plan on it, so that both games stand on the same ground; on
## a "hard" day thirty streets are held besides, as a region wall holds them, which makes pockets and refuses places.
## She is not there, so nothing of this says what a car or a walker does about her.

const CityFile := preload("../facts/city_file.gd")

const SEEDS: Array[int] = [4242, 4243, 4245]
## A day, whether streets are held, and where the field lies first: 0 the doorstep, 1 the middle of the city, 2 near
## its upper left corner.
const CASES: Array = [[1, false, 0], [5, true, 1], [9, false, 2], [14, true, 0]]
const HELD := 30
const STEPS := 90
## After these steps the bodies are written down, 0 for the day's start.
const SNAPSHOTS: Array[int] = [0, 1, 2, 9, 11, 41, 90]
## Before these steps the field jumps to the first place and so much besides.
const JUMPS: Dictionary = {10: Vector2(900.0, 0.0), 40: Vector2(0.0, 1100.0), 70: Vector2(-700.0, -700.0)}
const FNV_START := -3750763034362895579


## Where the field is to lie round: the crowd follows it after the world has had its step, as in play.
class Place extends CrowdFocus:
	var at := Vector2.ZERO

	## Overrides CrowdFocus.where.
	func where() -> Vector2:
		return at


func record(root: Window, folder: String, is_large: bool) -> void:
	var out := FileAccess.open(folder.path_join("day.answers"), FileAccess.WRITE)
	var writer := CityFile.new()
	for seed_value: int in SEEDS:
		_keep_the_city(writer, seed_value, folder)
		for case: Array in CASES:
			var day: int = case[0]
			var is_hard: bool = case[1]
			var from: int = case[2]
			var map := CityGenerator.generate(seed_value, Lattices.game())
			var held: Array[Vector3i] = []
			if is_hard:
				held = _hold_streets(map, seed_value * 100 + day)
			_ask_a_day(root, out, map, held, seed_value, day, from, is_large)
	out.close()


## The city's file for the new game: that of `facts` where it has this city, else one of our own.
func _keep_the_city(writer: RefCounted, seed_value: int, folder: String) -> void:
	var map := CityGenerator.generate(seed_value, Lattices.game())
	var text: String = writer.call("written", map, seed_value)
	var theirs := "res://game/crates/facts/tests/old_game/answers/city-%d.json" % seed_value
	if FileAccess.file_exists(theirs):
		if FileAccess.get_file_as_string(theirs) != text:
			printerr("day.gd: the city %d is not the one facts has" % seed_value)
			OS.crash("two cities of one seed")
		return
	var file := FileAccess.open(folder.path_join("city-%d.json" % seed_value), FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _hold_streets(map: CityMap, seed_value: int) -> Array[Vector3i]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var segments := map.street_network().segments()
	var held: Array[Vector3i] = []
	for _i in HELD:
		var segment: StreetNetwork.Segment = segments[rng.randi_range(0, segments.size() - 1)]
		map.hold_segment(segment.key(), HeldStreets.Why.WALL)
		held.append(segment.key())
	return held


func _ask_a_day(root: Window, out: FileAccess, map: CityMap, held: Array[Vector3i], seed_value: int, day: int,
		from: int, is_large: bool) -> void:
	var world := WorldContext.new()
	root.add_child(world)
	var crowd := Crowd.new()
	world.add_child(crowd)
	crowd.setup(Shipped.rows(), world, map, TrafficSignals.new(map), DayStreets.new())
	var at := Vector2.INF
	if from == 0:
		at = map.doorstep_world_position()
	elif from == 2:
		at = map.world_size() * 0.1
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 1000 + day
	crowd.start_day(day, rng, at)
	var first: Vector2 = crowd._field.centre_point()
	out.store_line("case %d %d %d %d %s %s" % [seed_value, day, from, rng.seed, _f32(first.x), _f32(first.y)])
	for key: Vector3i in held:
		out.store_line("held %d %d %d" % [key.x, key.y, key.z])
	_pockets(out, crowd, map)
	out.store_line("next %d" % rng.randi())
	_snapshot(out, crowd, 0, is_large or (seed_value == SEEDS[0] and day == 1))
	var place := Place.new()
	place.at = first
	crowd.use_focus(place)
	for step in range(1, STEPS + 1):
		if JUMPS.has(step):
			var jump: Vector2 = JUMPS[step]
			place.at = first + jump
		crowd.step(1.0 / 60.0)
		if step in SNAPSHOTS:
			_snapshot(out, crowd, step, is_large)
	crowd.clear()
	root.remove_child(world)
	world.free()


func _pockets(out: FileAccess, crowd: Crowd, map: CityMap) -> void:
	var size := map.size_in_tiles()
	var count := 0
	var sum := FNV_START
	for y in size.y:
		for x in size.x:
			if crowd._pockets.holds(Vector2i(x, y)):
				count += 1
				sum = _fnv(sum, "%d,%d;" % [x, y])
	out.store_line("pockets %d %d" % [count, sum])


func _snapshot(out: FileAccess, crowd: Crowd, step: int, full: bool) -> void:
	var lines: Array[String] = []
	for agent: CrowdAgent in crowd.agents():
		lines.append(_body(agent))
	var sum := FNV_START
	for line: String in lines:
		sum = _fnv(sum, line + "\n")
	out.store_line("snap %d %d %d %s" % [step, lines.size(), sum, "full" if full else "sum"])
	if full:
		for line: String in lines:
			out.store_line(line)


func _body(agent: CrowdAgent) -> String:
	var is_a_car := agent.lane().kind() == CrowdAgent.Kind.CAR
	var at := agent.position
	var heading := agent.heading()
	var velocity := agent.velocity()
	var parts: Array[String] = ["C" if is_a_car else "W", _f32(at.x), _f32(at.y), _f32(heading.x), _f32(heading.y),
			_f32(velocity.x), _f32(velocity.y), _f64(agent.speed()), str(int(agent.travelling_vertically())),
			_f64(agent.queue_position())]
	if is_a_car:
		var held: Vector3i = agent.box_held()
		var ahead: Vector2i = agent.junction_ahead()
		parts.append(_f64(agent.nose()))
		parts.append("%d,%d,%s" % [ahead.x, ahead.y, _f64(agent.distance_to_junction())])
		parts.append("%d,%d,%d" % [held.x, held.y, held.z & 3] if held.z != 0 else "-")
	else:
		var coat := agent.clothing_colour()
		parts.append(_f32(coat.r) + _f32(coat.g) + _f32(coat.b) + _f32(coat.a))
	return " ".join(parts)


func _fnv(sum: int, text: String) -> int:
	for byte in text.to_ascii_buffer():
		sum = (sum ^ byte) * 1099511628211
	return sum


func _f32(value: float) -> String:
	return PackedFloat32Array([value]).to_byte_array().hex_encode()


func _f64(value: float) -> String:
	return PackedFloat64Array([value]).to_byte_array().hex_encode()
