extends Node2D
## Makes the trial's data once: `slice.bin` (the ground of a generated city, 800 people as the game's own morning puts
## them down, the camera's way, the figures that keep their course) and `truth-<people>.bin`, where every person stands
## at each second of 60, and how his plan stands, when the game's own classes run it from that file. `busy.bin` is a
## second start for the proof alone: another city, and figures that walk over every corner round the camera.
##
##     godot --headless --path . res://trials/rust-and-typescript/godot/make_slice.tscn

const Slice := preload("res://src/dev/walking_slice.gd")
const HERE := "res://trials/rust-and-typescript/data/"
const CITY := 4242
const BUSY_CITY := 1977
const PEOPLE := 800
const COUNTS: Array[int] = [200, 400, 800]
const SECONDS := 60

func _ready() -> void:
	_write(HERE + "slice.bin", _the_file(CITY, _a_few_figures))
	_write(HERE + "busy.bin", _the_file(BUSY_CITY, _figures_at_every_corner))
	for count in COUNTS:
		_run("slice.bin", "truth-%d.bin" % count, count)
	_run("busy.bin", "truth-busy.bin", PEOPLE)
	get_tree().quit()

func _the_file(city: int, figures: Callable) -> PackedByteArray:
	var map := CityGenerator.generate(city, StreetLattice.new(CitySizes.of_the_game()))
	var size := map.size_in_tiles()
	var numbers := PackedFloat64Array([size.x, size.y, map.main_road_corridor(), map.city_seed(), 0, 0, 0, 0, 0, 0])
	for vertical: bool in [true, false]:
		numbers[8 if vertical else 9] = numbers.size()
		var street := map.lattice().streets(vertical)
		numbers.append_array(PackedFloat64Array([street.period(), street.width(), street.road_start(), street.road_end(),
				street.curb_lanes()[0]]))
		for tile in street.period():
			numbers.append(street.axis().size_of(tile))
	numbers[4] = numbers.size()
	numbers.append(map.precinct_stretches().size())
	for span in map.precinct_stretches():
		numbers.append_array(PackedFloat64Array([span.x, span.y, span.z, span.w]))
	numbers[5] = numbers.size()
	var up := map.lattice().up()
	var across := map.lattice().across()
	var way: Array[Vector2] = [Vector2(up.middle_px(3), across.middle_px(3)), Vector2(up.middle_px(5), across.middle_px(3)),
			Vector2(up.middle_px(5), across.middle_px(5)), Vector2(up.middle_px(3), across.middle_px(5))]
	numbers.append_array(PackedFloat64Array([way.size(), Tuning.WALK_SPEED * Slice.STEP]))
	for place in way:
		numbers.append_array(PackedFloat64Array([place.x, place.y]))
	numbers[6] = numbers.size()
	var rows: Array[PackedFloat64Array] = figures.call(map)
	numbers.append(rows.size())
	for row in rows:
		numbers.append_array(row)
	numbers[7] = numbers.size()
	var field := CrowdField.new(map, way[0])
	var view := CrowdView.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = city
	for i in PEOPLE:
		var walker := ToldWalker.new()
		walker.use_crowd_parts(TrafficIndex.new(), CrowdPockets.new(), view, null, null)
		walker.setup(LaneMover.Kind.WALKER, map, field, rng.randi(), 0.0 if i % 2 == 0 else 1.0)
		numbers.append_array(walker.as_a_row())
		walker.free()
	var bytes := PackedByteArray()
	bytes.resize(Slice.HEADER)
	bytes.encode_u32(0, 1)
	bytes.encode_u32(4, numbers.size())
	bytes.append_array(numbers.to_byte_array())
	for y in size.y:
		for x in size.x:
			bytes.append(map.tile_at(Vector2i(x, y)))
	return bytes

func _a_figure(map: CityMap, vertical: bool, corridor: int, lane: int, from: float, to: float, pace: float, ahead: float) -> PackedFloat64Array:
	var street := map.lattice().streets(vertical)
	return PackedFloat64Array([1.0 if vertical else 0.0,
			CrowdLanes.walker_lane_centre(street, corridor, street.sidewalk_lanes()[lane], street.sidewalk_lanes()),
			from, to, pace * Slice.STEP, ahead, 14.0])

func _a_few_figures(map: CityMap) -> Array[PackedFloat64Array]:
	var rows: Array[PackedFloat64Array] = []
	for i in 12:
		var crossed := map.lattice().cross_streets(i % 2 == 0)
		rows.append(_a_figure(map, i % 2 == 0, 3 if i % 4 < 2 else 5, i % 4, crossed.end_px(3 + i % 2),
				crossed.start_px(4 + i % 2), 30.0 + 2.0 * i, 40.0 * i))
	return rows

func _figures_at_every_corner(map: CityMap) -> Array[PackedFloat64Array]:
	var rows: Array[PackedFloat64Array] = []
	for corridor in range(2, 7):
		for junction in range(2, 7):
			for vertical: bool in [true, false]:
				var crossed := map.lattice().cross_streets(vertical)
				rows.append(_a_figure(map, vertical, corridor, (corridor + junction) % 4, crossed.start_px(junction) - 60.0,
						crossed.end_px(junction) + 60.0, 24.0 + rows.size(), 30.0 * rows.size()))
	return rows

func _run(file: String, truth: String, count: int) -> void:
	var slice := ToldSlice.new()
	add_child(slice)
	slice.lay(FileAccess.get_file_as_bytes(HERE + file), StreetLattice.new(CitySizes.of_the_game()))
	slice.people(count)
	var places := PackedFloat32Array()
	var taken := 0
	var recycled := 0
	var aside := 0
	for second in SECONDS:
		for tick in 30:
			var before: Array[Vector2] = []
			for walker in slice.walkers():
				before.append(walker.position)
			var from := Time.get_ticks_usec()
			slice.step()
			taken += Time.get_ticks_usec() - from
			for i in count:
				recycled += int(before[i].distance_to(slice.walkers()[i].position) > 40.0)
		for walker in slice.walkers():
			places.append(walker.position.x)
			places.append(walker.position.y)
			var told: ToldWalker = walker
			places.append(told.how_his_plan_stands())
			aside += int(walker.lane().detour() != 0.0)
	_write(HERE + truth, places.to_byte_array())
	print("[slice] %s, %d people: %.3f ms a step, %d put down anew, %d of %d seen off their line" % [file, count,
			taken / 1000.0 / (SECONDS * 30), recycled, aside, count * SECONDS])
	slice.free()

func _write(path: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()

## The slice with walkers who also tell what only the proof and the start's file ask.
class ToldSlice extends Slice:
	## Overrides walking_slice._a_walker.
	func _a_walker() -> Slice.Walker:
		return ToldWalker.new()

class ToldWalker extends Slice.Walker:
	## His row of the file, `Slice.PERSON` numbers.
	func as_a_row() -> PackedFloat64Array:
		var curb := WaitAtTheCurb.new(self, null, null, null, WaitAtTheCurb.heeds_the_light(_rng.seed), _rng.seed)
		return PackedFloat64Array([float(_rng.seed >> 32 & 0xffffffff), float(_rng.seed & 0xffffffff),
				float(_rng.state >> 32 & 0xffffffff), float(_rng.state & 0xffffffff), 1.0 if _vertical else 0.0,
				_corridor, _lane, _direction, _speed, _lane_centre, position.x, position.y, _junction,
				1.0 if curb._heeds else 0.0, curb._apart, curb._looks, _coat, _walk])
	## The ticks his plan still holds, and how many of them pass without a question, as one number.
	func how_his_plan_stands() -> float:
		return _plan._ticks_left * 1000.0 + _plan._quiet
