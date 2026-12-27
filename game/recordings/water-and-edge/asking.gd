extends RefCounted
## The questions themselves: a real city for each seed, the pieces of its edge asked what they draw through a recording
## drawer, the harbor's surfaces asked what they lay over every cell of the shore, and a fountain's water asked which of
## its pictures it shows. A place is written as the 32 bits of each of its parts in hex, a float of GDScript as its 64.

const MapCache := preload("res://tests/city_map_cache.gd")
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const RecordingSceneryDrawer := preload("res://tests/recording_scenery_drawer.gd")

const SMALL_SEEDS: Array[int] = [4242]
const LARGE_SEEDS: Array[int] = [4242, 4245, 4247, 7, 11, 100]

## The states the edge is drawn in: its name, the lamps' strength and whether the city has power.
const STATES: Array = [["day", 0.0, true], ["dusk", 0.5, true], ["dark", 0.0, false]]

## The seconds of the clock a fountain's water is asked at: five moments, and each of its boundaries and what lies by it.
const MOMENTS: Array[float] = [0.0, 0.5, 1.25, 7.3, 61.0]


## Keeps what the harbor's water is asked for, as each surface asks it.
class AskedWater:
	extends HarborWater
	var asked: Array[Rect2] = []

	## Overrides HarborWater.region_for.
	func region_for(piece: Rect2) -> Rect2:
		var region := super(piece)
		asked.append(region)
		return region


## Keeps what a water surface lays: each piece, whether upside down, and the part of the picture.
class AskedSurface:
	extends SceneryWater
	var laid: Array = []

	## Overrides SceneryWater._lay.
	func _lay(piece: Rect2, top: float, turned: bool) -> void:
		var water := _water as AskedWater
		var before := water.asked.size()
		super(piece, top, turned)
		laid.append([piece, turned, water.asked[before]])


func record(tree: SceneTree, folder: String, is_large: bool) -> void:
	for seed_value: int in LARGE_SEEDS if is_large else SMALL_SEEDS:
		await _city(tree, folder, seed_value)
	await _fountain(tree, folder)


func _city(tree: SceneTree, folder: String, seed_value: int) -> void:
	var run := RunCity.started_run(seed_value)
	var city: City = RunCity.new_city(CITY_SCENE)
	tree.root.add_child(city)
	RunCity.build(city, run, MapCache.of(seed_value))
	var size := city.map().world_size()
	var reach := float(city.map().outside_depth() * Tuning.TILE_SIZE)
	# Everything of the city's edge and of its shore, the corners under the forest bands included.
	city.prepare_scenery_in(Rect2(Vector2(-reach, -reach), size + Vector2(reach, reach) * 2.0))
	# The city follows its camera home on its next frame and would let go of all that is not near it.
	city.scenery.set_process(false)
	var out := FileAccess.open(folder.path_join("edge-%d.txt" % seed_value), FileAccess.WRITE)
	var lattice := city.map().lattice()
	var sizes := city.map().size_in_tiles()
	out.store_line("city %d %d %d %d" % [seed_value, city.map().main_road_corridor(), sizes.x, sizes.y])
	out.store_line("ends %s %s" % [_place(city.tunnel_world_position()), _place(city.bridge_world_position())])
	out.store_line("lattice %s %s" % [_hex(lattice.up().period_px()), _hex(lattice.up().middle_px(0))])
	for picture: String in _names(city).values():
		out.store_line("size %s %s" % [picture, _place(AtlasTable.baked().native_size(StringName(picture)))])
	await _edge(tree, city, out)
	_overhangs(city, out)
	out.close()
	await _water(tree, city, folder, seed_value)
	city.free()


## The pieces of the edge: the ways out in the order of their kinds, the rail's runs and the lanterns from west to east.
func _pieces(city: City) -> Array[Node2D]:
	var exits: Array[Node2D] = []
	var rails: Array[Node2D] = []
	var lanterns: Array[Node2D] = []
	for layer: int in [DrawLayer.Layer.ENTITIES, DrawLayer.Layer.BUILDINGS, DrawLayer.Layer.OVERHANGS]:
		for node in city.layers().node(layer).get_children():
			if node is CityEdge:
				exits.append(node as Node2D)
			elif node is QuayRail:
				rails.append(node as Node2D)
			elif node is QuayLantern:
				lanterns.append(node as Node2D)
	exits.sort_custom(func(a: CityEdge, b: CityEdge) -> bool: return a.piece < b.piece)
	rails.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.position.x < b.position.x)
	lanterns.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.position.x < b.position.x)
	var all: Array[Node2D] = []
	all.append_array(exits)
	all.append_array(rails)
	all.append_array(lanterns)
	return all


func _edge(tree: SceneTree, city: City, out: FileAccess) -> void:
	var drawer := RecordingSceneryDrawer.new()
	var pieces := _pieces(city)
	for piece in pieces:
		piece.set("_drawer", drawer)
		for child in piece.get_children():
			if child is LampShine:
				child.set("_drawer", drawer)
	for state: Array in STATES:
		var strength: float = state[1]
		var is_powered: bool = state[2]
		for piece in pieces:
			if piece is CityEdge:
				(piece as CityEdge).use_power(is_powered)
			if piece.has_method(&"shine"):
				piece.call(&"shine", strength)
			piece.queue_redraw()
			for child in piece.get_children():
				(child as CanvasItem).queue_redraw()
		await tree.process_frame
		await tree.process_frame
		var named := _names(city)
		out.store_line("state %s %s %d" % [state[0], _hex(strength), 1 if is_powered else 0])
		for piece in pieces:
			var layer := _layer_of(city, piece)
			_lines(drawer, piece, piece, layer, named, out)
			for child in piece.get_children():
				if not child is LampShine or not (child as LampShine).visible:
					continue
				var on: int = DrawLayer.Layer.GROUND_LIGHT if DrawLayer.is_drawn_on(child as CanvasItem, DrawLayer.Layer.GROUND_LIGHT) else layer
				_lines(drawer, piece, child as LampShine, on, named, out)


## What `canvas`, a piece or a lamp of it, draws: a line a call, its layer, picture, part of the picture, where in the
## world, its tint, and where its piece stands.
func _lines(drawer: RecordingSceneryDrawer, piece: Node2D, canvas: CanvasItem, layer: int, named: Dictionary,
		out: FileAccess) -> void:
	for draw: Dictionary in drawer.shown_on(canvas):
		var rect: Rect2 = draw.rect
		var source: Rect2 = draw.source
		var tint: Color = draw.tint
		if canvas != piece:
			tint *= canvas.modulate
		var at := piece.global_position + rect.position
		out.store_line("draw %d %s %s %s %s %s %s %s" % [layer, named[draw.texture], _place(source.position),
				_place(source.size), _place(at), _place(rect.size), _color(tint), _place(piece.global_position)])


func _layer_of(city: City, piece: Node2D) -> int:
	for layer: int in [DrawLayer.Layer.ENTITIES, DrawLayer.Layer.BUILDINGS, DrawLayer.Layer.OVERHANGS]:
		if piece.get_parent() == city.layers().node(layer):
			return layer
	return -1


## The picture each texture of the edge is, by its texture.
func _names(city: City) -> Dictionary:
	var library: AtlasLibrary = city.get("_atlas")
	var named := {}
	for picture: String in ["tunnel_west", "tunnel_east", "tunnel_feet", "tunnel_inside", "tunnel_dark",
			"tunnel_dark_off", "tunnel_lamps", "tunnel_lamps_off", "tunnel_over", "tunnel_glow_west",
			"tunnel_glow_east", "bridge_landing_west", "bridge_landing_east", "bridge_glow_west",
			"bridge_glow_east", "bridge_tower", "bridge_sign", "bridge_deck", "bridge_shadow", "bridge_cables",
			"quay_rail", "quay_lantern", "quay_lantern_glass"]:
		var whole := "illustrated/city-edge/" + picture
		named[library.region(StringName(whole))] = whole
	named[library.region(&"props/street_lamp_light")] = "props/street_lamp_light"
	return named


## What the city says hangs over the street, and where under it nothing is seen.
func _overhangs(city: City, out: FileAccess) -> void:
	var overhangs := city.overhangs()
	var areas: Array[Rect2] = overhangs.get("_areas")
	var dark: Array[Rect2] = overhangs.get("_dark")
	for area in areas:
		out.store_line("over %s %s" % [_place(area.position), _place(area.size)])
	for area in dark:
		out.store_line("dark %s %s" % [_place(area.position), _place(area.size)])


## Every cell of the shore the city paints as water, and every cell of the wall it splashes, as surfaces of their own
## lay them.
func _water(tree: SceneTree, city: City, folder: String, seed_value: int) -> void:
	var cells: Array[Vector2i] = []
	var wall: Array[Vector2i] = []
	for chunk: SceneryRegion in city.scenery_ground.chunks().values():
		for child in chunk.get_children():
			if child is SceneryWater:
				cells.append_array((child as SceneryWater).cells)
			elif child is SeaWallSplash:
				wall.append_array((child as SeaWallSplash).wall_cells())
	cells.sort()
	wall.sort()
	var grid: TileGrid = city.scenery_ground.get("_grid")
	var real: HarborWater = city.scenery_ground.get("_water")
	var water := AskedWater.new(real.foot())
	tree.root.add_child(water)
	var surface := AskedSurface.new()
	surface.use_water(water)
	surface.configure(cells, grid)
	tree.root.add_child(surface)
	var drawer := RecordingSceneryDrawer.new()
	var splash := SeaWallSplash.new()
	splash.use_water(water)
	splash.draw_through(drawer)
	splash.configure(wall, grid)
	tree.root.add_child(splash)
	await tree.process_frame
	await tree.process_frame
	var out := FileAccess.open(folder.path_join("water-%d.txt" % seed_value), FileAccess.WRITE)
	out.store_line("foot %s %d" % [_hex(water.foot()), HarborWater.STONE_ROW])
	for cell in cells:
		out.store_line("cell %s %s" % [_place(grid.start_of(cell)), _place(grid.size_of(cell))])
	for laid: Array in surface.laid:
		var piece: Rect2 = laid[0]
		var turned: bool = laid[1]
		var part: Rect2 = laid[2]
		out.store_line("lay %s %s %d %s %s" % [_place(piece.position), _place(piece.size), 1 if turned else 0,
				_place(part.position), _place(part.size)])
	for cell in wall:
		out.store_line("wall %s %s" % [_place(grid.start_of(cell)), _place(grid.size_of(cell))])
	for draw: Dictionary in drawer.shown_on(splash):
		var rect: Rect2 = draw.rect
		var source: Rect2 = draw.source
		out.store_line("splash %s %s %s %s" % [_place(rect.position), _place(rect.size), _place(source.position),
				_place(source.size)])
	out.close()
	splash.free()
	surface.free()
	water.free()


## Which picture a fountain's water shows after so many seconds of the clock, handed to it as one frame, and where it
## lays each at a fountain standing at a place.
func _fountain(tree: SceneTree, folder: String) -> void:
	var library := AtlasLibrary.new()
	library.acquire(ParkThing.PARK_ATLAS)
	var drawer := RecordingSceneryDrawer.new()
	var out := FileAccess.open(folder.path_join("fountain.txt"), FileAccess.WRITE)
	var moments: Array[float] = []
	moments.append_array(MOMENTS)
	for step in 14:
		for aside: float in [-0.001, 0.0, 0.001, 0.05]:
			moments.append(maxf(step * ParkThings.PICTURE_SECONDS + aside, 0.0))
	for seconds in moments:
		var one := FountainWater.new(library, drawer, &"fountain")
		one._process(seconds)
		var frame: int = one.get("_frame")
		out.store_line("moment %s %d" % [_hex(seconds), frame])
		one.free()
	for frame in ParkThings.WATER_FRAMES:
		var picture := ParkThings.water(&"fountain", frame)
		out.store_line("size %s %s" % [picture, _place(AtlasTable.baked().native_size(picture))])
	var stands := Vector2(1234.5, 678.25)
	var water := FountainWater.new(library, drawer, &"fountain")
	var thing := Node2D.new()
	thing.position = stands
	thing.add_child(water)
	tree.root.add_child(thing)
	water.set_process(false)
	out.store_line("foot %s" % _place(stands))
	for frame in ParkThings.WATER_FRAMES:
		water.set("_frame", frame)
		water.queue_redraw()
		await tree.process_frame
		await tree.process_frame
		for draw: Dictionary in drawer.shown_on(water):
			var rect: Rect2 = draw.rect
			out.store_line("water %d %s %s" % [frame, _place(thing.global_position + rect.position), _place(rect.size)])
	out.close()
	thing.free()
	library.release(ParkThing.PARK_ATLAS)


## A float of GDScript, its 64 bits in hex.
func _hex(value: float) -> String:
	var bytes := StreamPeerBuffer.new()
	bytes.put_double(value)
	return bytes.data_array.hex_encode()


## A part of a place, its 32 bits in hex.
func _number(value: float) -> String:
	var bytes := StreamPeerBuffer.new()
	bytes.put_float(value)
	return bytes.data_array.hex_encode()


func _place(value: Vector2) -> String:
	return _number(value.x) + _number(value.y)


func _color(value: Color) -> String:
	return _number(value.r) + _number(value.g) + _number(value.b) + _number(value.a)
