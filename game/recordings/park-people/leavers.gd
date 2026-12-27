extends RefCounted
## A child of a park walking out of it, asked of the old game: a `ParkLeaver` is dressed as a child who played there,
## stood at their place and walked a tick at a time as the cordon walks them (`ParkCordon._walk_out()`): from their place
## to the park's edge and out, then on, turning slowly one way round and back the other, swaying over the borders between
## two ways it can be drawn, turning sharply now and then, standing and creeping. What it draws is taken after every tick.
## `crates/park-people/src/old_game.rs` reads `leavers.answers`, in the form of `lines.gd` and:
##   v <who> <x> <y> <r> <g> <b> <a>      who gets up, at this place, in this coat
##   k <x> <y>                            a tick's step ends here
##   k <x> <y> : <lines>                  the same, and what is drawn is no longer what it was

const Lines := preload("lines.gd")
const CityFile := preload("../facts/city_file.gd")

const SMALL_SEEDS: Array[int] = [4242]
const LARGE_SEEDS: Array[int] = [4242, 4243, 4244, 4245, 4246, 4247, 7, 90]
## The day on which a park's people are sent out.
const DAY := 12
## Half a minute of each in the small set, two minutes of each in the large one.
const SMALL_TICKS := 1800
const LARGE_TICKS := 7200
const TICK := 1.0 / 60.0

var _lines := Lines.new()


func record(folder: String, large: bool, root: Node) -> void:
	_lines.library = Lines.Sinks.NamingLibrary.new()
	_lines.library.acquire(&"crowd")
	_lines.library.acquire(&"park")
	_lines.open(folder.path_join("leavers.answers"))
	for seed_value in LARGE_SEEDS if large else SMALL_SEEDS:
		_of_a_city(seed_value, LARGE_TICKS if large else SMALL_TICKS, root)
	_lines.out.close()


## One walk for each of the two children there are, from the first park that has them at play.
func _of_a_city(seed_value: int, ticks: int, root: Node) -> void:
	var map := CityFile.new().made(seed_value)
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), DAY)
	var walked: Array[StringName] = []
	for block: Vector2i in map.blocks_with_plans():
		var layout := map.layout_of(block)
		if state.purpose_of(map.plans_by_block(), block) != GameEnums.BlockPurpose.PARK or layout == null \
				or not layout.has_open_ground():
			continue
		var nothing: Array[Rect2] = []
		for one in ParkPeople.placed(map, block, layout, nothing):
			var who := one.look().who()
			if one.look().is_a_child() and not walked.has(who):
				walked.append(who)
				_walk(one, map.tile_rect_to_world(layout.open_ground()), ticks, hash("a leaver:%d:%s" % [seed_value, who]),
						root)
	assert(walked.size() == ParkPersonLook.CHILDREN.size(), "a city without both children at play")


func _walk(one: ParkPeople.Placed, lawn: Rect2, ticks: int, roll: int, root: Node) -> void:
	var walker := ParkLeaver.new()
	walker.dress(_lines.library, one.look(), one.coat())
	walker.position = one.at()
	root.add_child(walker)
	# The shadow the walker made is changed for one that remembers what it is cast, and what it lays goes to the sinks.
	var had: GroundShadow = walker.get("_shadow")
	walker.remove_child(had)
	had.free()
	var shadow := _lines.shadow()
	walker.add_child(shadow)
	walker.set("_shadow", shadow)
	walker.set("_drawer", _lines.sinks.scenery())
	walker.call("_cast_shadow")

	var coat := one.coat()
	_lines.out.store_line("v %s %s %s %s %s %s %s" % [one.look().who(), Lines.f32(one.at().x), Lines.f32(one.at().y),
			Lines.f32(coat.r), Lines.f32(coat.g), Lines.f32(coat.b), Lines.f32(coat.a)])
	var chance := RandomNumberGenerator.new()
	chance.seed = roll
	var at := one.at()
	var heading := Vector2.DOWN
	var path := _to_the_edge(at, lawn)
	var degrees := chance.randf_range(0.0, 360.0)
	var last := ""
	for tick in ticks:
		var from := at
		var step := ParkCordon.PARK_CLOSING_LEAVE_SPEED * TICK
		# The first tick is theirs before any step: stood up, not yet walking.
		if tick > 0 and not path.is_empty():
			while step > 0.0 and not path.is_empty():
				var next := path[0]
				var left := at.distance_to(next)
				if left <= step:
					at = next
					step -= left
					path.remove_at(0)
				else:
					at += (next - at) / left * step
					step = 0.0
		elif tick > 0:
			var turning := 0.4 if tick < ticks / 2 else -0.4
			degrees += turning
			if tick % 311 == 0:
				degrees += chance.randf_range(60.0, 300.0)
			# It stands for a third of a second now and then, and creeps for one where it covers too little to walk.
			if tick % 401 >= 20:
				if tick % 211 < 10:
					step = 0.008
				at += Vector2.from_angle(deg_to_rad(degrees + 7.0 * sin(tick * 0.45))) * step
		if at != from:
			heading = (at - from).normalized()
		walker.position = at
		walker.walk(heading, from.distance_to(at))
		walker._draw()
		var found := _lines.shadow_lines(shadow)
		found.append_array(_lines.laid_lines(coat))
		var drawn := Lines.numbers(found)
		var written := "k %s %s" % [Lines.f32(at.x), Lines.f32(at.y)]
		if drawn != last:
			written += " : " + drawn
			last = drawn
		_lines.out.store_line(written)
	walker.free()


## Straight to the nearest side of the park's ground, and a few steps past it.
func _to_the_edge(at: Vector2, lawn: Rect2) -> PackedVector2Array:
	var sides: Array[Vector2] = [Vector2(lawn.position.x - 20.0, at.y), Vector2(lawn.end.x + 20.0, at.y),
			Vector2(at.x, lawn.position.y - 20.0), Vector2(at.x, lawn.end.y + 20.0)]
	var nearest := sides[0]
	for side in sides:
		if at.distance_squared_to(side) < at.distance_squared_to(nearest):
			nearest = side
	return PackedVector2Array([nearest])
