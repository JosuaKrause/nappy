extends Node2D
## Makes the trial's data once: `slice.bin` (the ground of a generated city, 800 people as the game's own morning puts
## them down, the camera's way, the figures that keep their course) and `truth-<people>.bin`, where every person stands
## at each second of 60 when the game's own classes run it from that file.
##
##     godot --headless --path . res://trials/rust-and-typescript/godot/make_slice.tscn

const Slice := preload("res://trials/rust-and-typescript/godot/slice.gd")
const HERE := "res://trials/rust-and-typescript/data/"
const CITY := 4242
const PEOPLE := 800
const COUNTS: Array[int] = [200, 400, 800]
const SECONDS := 60

func _ready() -> void:
	var map := CityGenerator.generate(CITY, StreetLattice.new(CitySizes.of_the_game()))
	_write(HERE + "slice.bin", _the_file(map))
	for count in COUNTS:
		_run(count, true)
	get_tree().quit()

func _the_file(map: CityMap) -> PackedByteArray:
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
	numbers.append(12)
	for i in 12:
		var vertical := i % 2 == 0
		var street := map.lattice().streets(vertical)
		var crossed := map.lattice().cross_streets(vertical)
		var lane := street.sidewalk_lanes()[i % 4]
		var corridor := 3 if i % 4 < 2 else 5
		numbers.append_array(PackedFloat64Array([1.0 if vertical else 0.0,
				CrowdLanes.walker_lane_centre(street, corridor, lane, street.sidewalk_lanes()),
				crossed.end_px(3 + i % 2), crossed.start_px(4 + i % 2), (30.0 + 2.0 * i) * Slice.STEP, 40.0 * i, 14.0]))
	numbers[7] = numbers.size()
	var field := CrowdField.new(map, way[0])
	var view := CrowdView.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = CITY
	for i in PEOPLE:
		var walker := Slice.Walker.new()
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

func _run(count: int, with_plans: bool) -> void:
	var slice: Slice = Slice.new()
	add_child(slice)
	slice.lay(FileAccess.get_file_as_bytes(HERE + "slice.bin"))
	slice.use_plans(with_plans)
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
			aside += int(walker.lane().detour() != 0.0)
	_write(HERE + "truth-%d.bin" % count, places.to_byte_array())
	print("[slice] %d people: %.3f ms a step, %d put down anew, %d of %d seen off their line" % [count,
			taken / 1000.0 / (SECONDS * 30), recycled, aside, count * SECONDS])
	slice.free()

func _write(path: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
