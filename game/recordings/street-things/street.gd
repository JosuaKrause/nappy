extends RefCounted
## What stands in the streets and parks of a city, asked of the old game: a real `City` is built and a day dawns in it,
## and everything of this part in it is made to draw, in the order of the tree, into lists. What the day was (what is
## shut, fenced, emptied, lying and sat on) is written with it, so the new game can be given the same day.
##
## One file a city, `street-<seed>.answers`, beside the city's own `city-<seed>.json`:
##   N <name>    a picture's name, numbered in the order they stand in the file from 0
##   L <line>    a drawn line, numbered the same way
##   case <seed> <day>, then the day's facts, and one `m` line a moment: the second of the signals, whether the power
##   is off, how much daylight is left, the second of the scenery's clock, how strong the lamps are, and the numbers of
##   the drawn lines in the order the old game draws them.
## A number that is not whole is written as its own bits: 8 hex digits of a part of a place or of a color, 16 of a
## `float`. A tint is `-` for white and `s` for the color of a shadow.
##
## Drawn lines: `i <layer> <feet> <picture> <left> <top> <wide> <high> <part or -> <mirrored> <tint> <shine>` and
## `o <layer> <feet> <tint> <corners...>`. The layers are G the ground, L the light on it, M marks on it, S shadows,
## E what stands; the shine is n (the light of the day), c (its own color) or a (added light).

const CityFile := preload("../facts/city_file.gd")
const Sinks := preload("sinks.gd")

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const DAYS: Array[int] = [1, 5, 9, 14]
## The days on which a park stands behind its fence.
const FENCED_DAYS: Array[int] = [5, 14]
## Second of the signals, power off, daylight left, second of the scenery's clock. The one with the power off is last,
## since the old game has no way back from it within a day.
const MOMENTS: Array[Array] = [
	[0.0, false, 1.0, 0.0],
	[13.0, false, 0.45, 1.7],
	[37.5, false, 0.2, 3.3],
	[61.25, false, 0.0, 7.9],
	[100.7, true, 0.2, 11.9],
]
## The scripts whose nodes are not of this part: houses, her door, the edge of the city, water, people.
const NOT_OURS: Array[String] = ["building.gd", "city_edge.gd", "fountain_water.gd", "park_figure.gd",
	"poster_walls.gd", "chalk_marks.gd", "quay_rail.gd", "quay_lantern.gd"]

var _sinks := Sinks.new()
var _closure_probe: GDScript
var _prop_probe: GDScript
var _lines: Dictionary[String, int] = {}
var _names: Dictionary[String, int] = {}
## The row of colors of each page of numbers that was drawn from, by the row's name.
var _colors: Dictionary[StringName, int] = {}
var _out: FileAccess
var _city: City
var _library: Sinks.NamingLibrary
## What of the city's nodes was walked past, by its script, for whoever reads the program's output.
var _passed_over: Dictionary[String, bool] = {}


func record(folder: String, seeds: Array[int], root: Node) -> void:
	_prop_probe = _sinks.probe("res://src/city/prop.gd")
	_closure_probe = _sinks.probe("res://src/routes/closure_marker.gd")
	for seed_value in seeds:
		_lines.clear()
		_names.clear()
		_out = FileAccess.open(folder.path_join("street-%d.answers" % seed_value), FileAccess.WRITE)
		for day in DAYS:
			_one_case(folder, seed_value, day, root)
		_out.close()
	print("street-things: passed over ", _passed_over.keys())


func _one_case(folder: String, seed_value: int, day: int, root: Node) -> void:
	var writer := CityFile.new()
	var map := writer.made(seed_value)
	writer.keep(map, seed_value, folder)
	var run := RunCity.started_run(seed_value)
	_library = Sinks.NamingLibrary.new()
	_city = RunCity.new_city(CITY_SCENE)
	root.add_child(_city)
	_city.draw_scenery_through(_sinks.scenery())
	RunCity.build(_city, run, map, null, false, _library)

	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	var facts: Array[String] = []
	var act := Tuning.act_for_day(day)
	var calm := state.calm_blocks(map.plans_by_block())
	if day in FENCED_DAYS and not calm.is_empty():
		var fenced: Vector2i = calm[0]
		map.set_fenced_park_state(fenced, act, act)
		facts.append("fenced %d %d %d" % [fenced.x, fenced.y, act])
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 100 + day
	_city.start_day(state, day, rng, DaySpec.for_day(day))
	var block := map.fenced_park_block()
	facts.append("block %d %d" % [block.x, block.y])

	# Three pits more are emptied, as a seal of the day's plan would.
	var trees := map.fixtures().of_kind(Fixture.Kind.STREET_TREE)
	var seals: Array[Vector2i] = [trees[0].tile(), trees[trees.size() / 2].tile(), trees[-1].tile()]
	map.set_seal_tree_pits(seals)
	_city.refresh_street_trees()
	for tree in trees:
		if map.is_tree_pit_emptied(tree.tile()):
			facts.append("pit %d %d" % [tree.tile().x, tree.tile().y])

	var before := _obstructed(map)
	var nothing_spoiled: Array[Rect2i] = []
	_city.people_the_parks(nothing_spoiled)
	for tile in _obstructed(map):
		if not before.has(tile):
			facts.append("blocked %d %d" % [tile.x, tile.y])
	var no_plans: Array[EventPlan] = []
	_city.put_out_the_garbage(no_plans)

	_day_facts(map, facts)
	_bodies(facts)
	_out.store_line("case %d %d %s" % [seed_value, day, writer.sizes_of(seed_value)])
	_colors.clear()
	var moments := _moments()
	for colors in _colors:
		facts.append("colors %s %d" % [colors, _colors[colors]])
	for fact in facts:
		_out.store_line(fact)
	for moment in moments:
		_out.store_line(moment)
	root.remove_child(_city)
	_city.free()


## Every tile a body stands on today, in the order of the rows.
func _obstructed(map: CityMap) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			if map.is_obstructed(Vector2i(x, y)):
				found.append(Vector2i(x, y))
	return found


func _day_facts(map: CityMap, facts: Array[String]) -> void:
	var plan := _city.streets().region_plan()
	if plan != null:
		for place in plan.lights_taken_down():
			facts.append("down %s %s" % [_f32(place.x), _f32(place.y)])
	var closures := _city.streets().closures()
	for closure in closures:
		var segment: StreetNetwork.Segment = closure.get("_segment")
		if closure is ParkClosure:
			var edge := segment as ParkClosure.Edge
			var area: Rect2i = closure.get("_area")
			var out := (closure as ParkClosure).outward()
			var from_along: float = closure.get("_from_along")
			var to_along: float = closure.get("_to_along")
			facts.append("closure park %d %d %s %s %d %d %s %s %d %d" % [edge.a.x, edge.a.y, _cells(area),
					_cells(edge.run), out.x, out.y, _f64(from_along), _f64(to_along),
					int((closure as ParkClosure).start_turns_a_corner()),
					int((closure as ParkClosure).end_turns_a_corner())])
		else:
			facts.append("closure street %s %d %d %d" % [RoadClosure.display_name(closure.kind()).replace(" ", "_"),
					segment.a.x, segment.a.y, int(segment.horizontal)])
		if closure.kind() == RoadClosure.Kind.ROADWORKS and not closure.barrier_runs_across():
			var middle := closure.cause_centre(map)
			var wall := middle.y - closure.barrier_width() * 0.5
			var doors: Array[String] = []
			for building in _city.buildings():
				if absf(building.global_position.y - wall) < 2.0:
					var door := building.to_global(building.way_in_local_point(building.to_local(middle).x))
					doors.append(_f64(door.x))
			facts.append("doors %s %s %s" % [_f64(wall), _f64(middle.x), " ".join(doors)])
	for road: RoadDugUp in _city.call("_roads_dug_up", closures):
		facts.append("dug %s %s" % [_f32(road.middle().x), _f32(road.middle().y)])
	var decals: CityDecals = _city.get_node("Decals")
	var litter: Array = decals.get("_placed")
	for placed: Litter.Placed in litter:
		facts.append("litter %d %s %s" % [_named(Litter.TEXTURES[placed.texture_index]), _f32(placed.position.x),
				_f32(placed.position.y)])
	var garbage: Dictionary = _city.get("_garbage")
	for placed: GarbageSacks.Placed in garbage:
		facts.append("sack %d %s %s" % [_named(placed.picture()), _f32(placed.at().x), _f32(placed.at().y)])
	var parks: Dictionary = _city.get("_park_seats")
	for block: Vector2i in parks:
		var seats: Dictionary = parks[block]
		for seat: Vector2 in seats:
			var thing: ParkThing = seats[seat]
			var is_taken: bool = thing.get("_is_taken")
			if is_taken:
				facts.append("seat %s %s" % [_f32(seat.x), _f32(seat.y)])
	var shut_off: Array = _city.get("_ground_shut_off")
	for rect: Rect2 in shut_off:
		facts.append("shut %s" % _rect(rect))


## The bodies of what stands: posts, monuments, the feet of the parks' things, barriers and dug up roads. A heap's is
## the garbage's own.
func _bodies(facts: Array[String]) -> void:
	var found: Array[Node] = []
	_gather(_city, found)
	for node in found:
		var shape_node := node as CollisionShape2D
		var body := shape_node.get_parent()
		var owner := body.get_parent()
		var of := ""
		if owner is Prop and body.name != "HeapBody":
			of = "s"
		elif owner is ParkThing:
			of = "p"
		elif owner == _city and (_city.get("_closure_nodes") as Array).has(body):
			of = "s"
		if of == "":
			continue
		var at := shape_node.global_position
		var shape := shape_node.shape
		var what := ""
		if shape is CircleShape2D:
			what = "disc %s" % _f32((shape as CircleShape2D).radius)
		elif shape is RectangleShape2D:
			var half := (shape as RectangleShape2D).size * 0.5
			what = "rect %s %s" % [_f32(half.x), _f32(half.y)]
		elif shape is ConvexPolygonShape2D:
			what = "outline"
			for corner in (shape as ConvexPolygonShape2D).points:
				what += " %s %s" % [_f32(corner.x), _f32(corner.y)]
		else:
			assert(false, "a body of a shape nobody writes: %s" % shape)
		facts.append("solid %s %s %s %s" % [of, _f32(at.x), _f32(at.y), what])


func _gather(node: Node, found: Array[Node]) -> void:
	if node.is_queued_for_deletion():
		return
	if node is CollisionShape2D and node.get_parent() is StaticBody2D:
		found.append(node)
	for child in node.get_children():
		_gather(child, found)


func _moments() -> Array[String]:
	var loads: Dictionary[Node, float] = {}
	_stand_up(_city, loads)
	var drawer := _sinks.heads(_library)
	var found: Array[String] = []
	for moment in MOMENTS:
		var seconds: float = moment[0]
		var is_dark: bool = moment[1]
		var daylight: float = moment[2]
		var clock: float = moment[3]
		_city.set_daylight(daylight)
		_city.start_the_signals(seconds, is_dark)
		for load_node: Node in loads:
			load_node.set("_now", loads[load_node])
			load_node.call("_process", clock)
		var drawn: Array[int] = []
		_draw_of(_city, drawer, drawn)
		found.append("m %s %d %s %s %s %s" % [_f64(seconds), int(is_dark), _f64(daylight), _f64(clock),
				_f64(_city.street_lamps().strength()), _ranges(drawn)])
	return found


## Every picture stood up, however far from any view, and the clock of each crane's load kept.
func _stand_up(node: Node, loads: Dictionary[Node, float]) -> void:
	if node.is_queued_for_deletion():
		return
	if node is ScenerySprite:
		(node as ScenerySprite).residence().set_resident(true)
	if node is CraneLoadSprite:
		var now: float = node.get("_now")
		loads[node] = now
	for child in node.get_children():
		_stand_up(child, loads)


func _script_of(node: Node) -> String:
	var script: Script = node.get_script()
	return "" if script == null else script.resource_path.get_file()


## What `node` and everything under it draws, in the order of the tree, as numbers of lines.
func _draw_of(node: Node, drawer: Sinks.Heads, drawn: Array[int]) -> void:
	if node.is_queued_for_deletion():
		return
	var item := node as CanvasItem
	if item != null and not item.visible:
		return
	var script := _script_of(node)
	if script in NOT_OURS or node is City.HomeDoor:
		_passed_over[script] = true
		return
	if item != null:
		_draw_one(item, script, drawer, drawn)
	for child in node.get_children():
		_draw_of(child, drawer, drawn)


func _draw_one(item: CanvasItem, script: String, drawer: Sinks.Heads, drawn: Array[int]) -> void:
	var shine := "n"
	match script:
		"prop.gd":
			var probe: Node2D = _prop_probe.new()
			for name: String in ["_kind", "_variant", "_scale_factor", "_garbage", "atlas"]:
				probe.set(name, item.get(name))
			probe.set("keep", _sinks.lay)
			probe.set("keep_fill", _sinks.fill)
			probe.call("_draw")
			probe.free()
		"closure_marker.gd":
			var probe: Node2D = _closure_probe.new()
			for name: String in ["_piece", "_kind", "_across", "_span", "_atlas", "_drawer", "_shadow"]:
				probe.set(name, item.get(name))
			probe.set("keep", _sinks.lay)
			probe.set("keep_fill", _sinks.fill)
			probe.call("_draw")
			probe.free()
		"fixture_sprite.gd", "park_thing.gd", "street_filling_sprite.gd", "park_fence_marker.gd":
			item.call("_draw")
		"crane_load_sprite.gd":
			item.call("_draw")
			var frame: StringName = _sinks.laid[-1][1]
			var colors := StringName(AtlasLibrary.COLORS_OF % AtlasTable.baked().group_of(frame))
			_colors[colors] = AtlasTable.baked().region_rect(colors).position.y
			shine = "r%d" % _colors[colors]
		"traffic_light.gd", "walk_light.gd":
			item.set("drawer", drawer)
			item.call("_draw")
		"lamp_shine.gd":
			var laid_by := (item.material as CanvasItemMaterial).blend_mode
			shine = "a" if laid_by == CanvasItemMaterial.BLEND_MODE_ADD else "c"
			item.call("_draw")
		"city_decals.gd":
			item.set("streamed", false)
			item.call("_draw")
		"ground_shadow.gd":
			_shadow_of(item as GroundShadow)
		"":
			if item.name == "ShadowOfHerYards":
				var sprite := item as Sprite2D
				_sinks.lay(Rect2(Vector2.ZERO, sprite.texture.get_size()), sprite.texture, Rect2(), false, Color.WHITE)
		_:
			_passed_over[script] = true
	_write(item as Node2D, shine, drawn)


func _shadow_of(shadow: GroundShadow) -> void:
	var pictures: Array = shadow.get("_pictures")
	var at: Array = shadow.get("_pictures_at")
	for i in pictures.size():
		var name: StringName = pictures[i]
		var corner: Vector2 = at[i]
		var texture := _library.region(name)
		_sinks.lay(Rect2(corner, texture.get_size()), texture, Rect2(), false, Palette.SHADOW)
	var ovals: Array = shadow.get("_ovals")
	if not ovals.is_empty():
		var circle := _library.region(GroundShape.SHADOW_OVAL_PICTURE)
		for oval: Rect2 in ovals:
			_sinks.lay(oval, circle, Rect2(), false, Palette.SHADOW)


## Writes what `item` has just laid and filled, with its layer, its feet and every tint on the way to it.
func _write(item: Node2D, shine: String, drawn: Array[int]) -> void:
	if _sinks.laid.is_empty() and _sinks.filled.is_empty():
		return
	var layer := _layer_of(item)
	var feet := "-"
	if layer == "E":
		var standing: Node = item
		while standing.get_parent() != _city.layers().node(DrawLayer.Layer.ENTITIES):
			standing = standing.get_parent()
		feet = _f64((standing as Node2D).global_position.y)
	var modulated := item.self_modulate
	var above: CanvasItem = item
	while above != null:
		modulated *= above.modulate
		above = above.get_parent() as CanvasItem
	assert(item.global_transform.x == Vector2.RIGHT and item.global_transform.y == Vector2.DOWN)
	var at := item.global_position
	# What is filled with a color of its own, a shadow that is no picture, lies under the picture of the same node.
	for fill in _sinks.filled:
		var corners: PackedVector2Array = fill[0]
		var color: Color = fill[1]
		var line := "o %s %s %s" % [layer, feet, _color(color * modulated)]
		for corner in corners:
			line += " %s %s" % [_f32((at + corner).x), _f32((at + corner).y)]
		drawn.append(_number(line))
	for one in _sinks.laid:
		var rect: Rect2 = one[0]
		var picture: StringName = one[1]
		var part: Rect2 = one[2]
		var is_mirrored: bool = one[3]
		var tint: Color = one[4]
		drawn.append(_number("i %s %s %d %s %s %d %s %s" % [layer, feet, _named(picture),
				_rect(Rect2(at + rect.position, rect.size)), _rect(part).replace(" ", ",") if part.has_area() else "-",
				int(is_mirrored), _color(tint * modulated), shine]))
	_sinks.laid.clear()
	_sinks.filled.clear()


func _layer_of(item: CanvasItem) -> String:
	var z := 0
	var at := item
	while at != null:
		z += at.z_index
		if not at.z_as_relative:
			break
		at = at.get_parent() as CanvasItem
	match z:
		DrawLayer.Layer.GROUND:
			return "G"
		DrawLayer.Layer.GROUND_LIGHT:
			return "L"
		DrawLayer.Layer.GROUND_MARKS:
			return "M"
		DrawLayer.Layer.SHADOWS:
			return "S"
		DrawLayer.Layer.ENTITIES:
			return "E"
	assert(false, "a layer nothing of this part is on: %d" % z)
	return "?"


func _named(name: String) -> int:
	if not _names.has(name):
		_names[name] = _names.size()
		_out.store_line("N " + name)
	return _names[name]


func _number(line: String) -> int:
	if not _lines.has(line):
		_lines[line] = _lines.size()
		_out.store_line("L " + line)
	return _lines[line]


## Numbers as runs: `3-9,12,4`.
func _ranges(numbers: Array[int]) -> String:
	var parts: Array[String] = []
	var i := 0
	while i < numbers.size():
		var j := i
		while j + 1 < numbers.size() and numbers[j + 1] == numbers[j] + 1:
			j += 1
		parts.append(str(numbers[i]) if i == j else "%d-%d" % [numbers[i], numbers[j]])
		i = j + 1
	return ",".join(parts)


func _f32(value: float) -> String:
	return PackedFloat32Array([value]).to_byte_array().hex_encode()


func _f64(value: float) -> String:
	return PackedFloat64Array([value]).to_byte_array().hex_encode()


func _rect(rect: Rect2) -> String:
	return "%s %s %s %s" % [_f32(rect.position.x), _f32(rect.position.y), _f32(rect.size.x), _f32(rect.size.y)]


func _color(color: Color) -> String:
	if color == Color.WHITE:
		return "-"
	if color == Palette.SHADOW:
		return "s"
	return _f32(color.r) + _f32(color.g) + _f32(color.b) + _f32(color.a)


func _cells(rect: Rect2i) -> String:
	return "%d %d %d %d" % [rect.position.x, rect.position.y, rect.size.x, rect.size.y]
