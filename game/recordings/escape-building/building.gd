extends RefCounted
## The escape's building, asked question by question into `building.txt`: a line for each answer, its places and lengths by
## their bits.

var _lines: Array[String] = []


func record(folder: String, _large: bool, root: Node) -> void:
	var map := InteriorMap.build()
	_the_plan(map)
	_the_ground(map)
	_the_walks(map)
	_who_is_inside(map)
	_the_pictures(root)
	FileAccess.open(folder.path_join("building.txt"), FileAccess.WRITE).store_string("\n".join(_lines) + "\n")


func _say(words: Array) -> void:
	var said: Array[String] = []
	for word: Variant in words:
		if word is Vector2i:
			said.append("%d,%d" % [word.x, word.y])
		elif word is Rect2i:
			said.append("%d,%d,%d,%d" % [word.position.x, word.position.y, word.size.x, word.size.y])
		elif word is Vector2:
			said.append(PackedFloat32Array([word.x, word.y]).to_byte_array().hex_encode())
		elif word is Rect2:
			said.append(PackedFloat32Array([word.position.x, word.position.y, word.size.x, word.size.y])
					.to_byte_array().hex_encode())
		elif word is PackedVector2Array:
			said.append("(%s)" % (word as PackedVector2Array).to_byte_array().hex_encode())
		elif word is float:
			said.append(PackedFloat64Array([word]).to_byte_array().hex_encode())
		else:
			said.append(str(word))
	_lines.append(" ".join(said))


func _the_plan(map: InteriorMapPlan) -> void:
	for tile: Vector2i in map.floor_tiles():
		_say(["floor", tile, int(map.floor_kind_at(tile)), int(map.is_walkable(tile))])
	for tile: Vector2i in map.wall_tiles():
		_say(["wall", tile, int(map.wall_kind_at(tile))])
	for id: String in map.door_ids():
		var door := map.door(id)
		_say(["door", id, door.tile, door.target_door, map.comes_out_at(door)])
	for part: String in ["hallway_second", "stairwell_left", "hallway_first", "stairwell_right", "lobby", "basement",
			"stairwell_right:landing_first", "nowhere"]:
		_say(["part", part, map.part_world_position(part)])
	_say(["start", map.start_world_position(), "exit", map.exit_position(), "size", map.size_in_tiles(),
			"rubble", map.rubble_area(), "entrance", map.entrance_positions()[0]])


func _the_ground(map: InteriorMapPlan) -> void:
	# The walls as the scene puts them up.
	var bands := map.flight_bands()
	var box := map.footprint().grow(1)
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var tile := Vector2i(x, y)
			if map.is_walkable(tile) or (not map.has_floor_at(tile) and map.has_collision_clearance_at(tile)):
				continue
			var outline := map.blocker_outline(tile, bands)
			if not outline.is_empty():
				_say(["cut", tile, outline])
			else:
				_say(["whole", tile])
	_say(["burning", BuildingPlan.burning_steps(map)])
	for tile: Vector2i in map.floor_tiles():
		_say(["at", tile, InteriorMap.part_at(tile), map.alley_at(tile)])
		# Places round the tile's middle, the corners between tiles among them, and lines from it to them.
		var middle := map.tile_to_world(tile)
		var slopes := ""
		var lines := ""
		for step in 16:
			var there := middle + Vector2((step % 4) * 11 - 17, (step / 4) * 11 - 16)
			slopes += str(map.slope_dir_at(there) + 1)
			lines += str(int(map.step_is_clear(middle, there, Mover.lattice())))
			lines += str(int(map.wall_between(middle, there + (there - middle) * 2.0)))
		_say(["round", tile, slopes, lines])


func _the_walks(map: InteriorMapPlan) -> void:
	_say(["basement", _tiles(map.basement_walk())])
	_say(["down", map.run_down_the_stairs("stairwell_right", "stairwell_right:landing_first")])
	var fire := {BuildingPlan.fire_tile(map): true}
	for tile: Vector2i in map.floor_tiles():
		if not map.is_walkable(tile) or (tile.x + tile.y) % 3 != 0:
			continue
		for blocked: Dictionary in [{}, fire]:
			var legs := ""
			for leg: Array in map.way_out(tile, blocked):
				legs += _tiles(leg) + "/"
			_say(["out", tile, blocked.size(), legs if legs.length() < 400 or tile == map.start_position() else str(legs.hash())])


func _tiles(tiles: Array) -> String:
	var said: Array[String] = []
	for tile: Vector2i in tiles:
		said.append("%d,%d" % [tile.x, tile.y])
	return ";".join(said)


func _who_is_inside(map: InteriorMapPlan) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var door := map.tile_to_world(map.door("hallway_first:right").tile)
	for plan in BuildingPlan.plan(EventCatalogue.new(EventCatalogue.shipped_charger_timing(), StreetLattice.new(CitySizes.read({}))), map, rng):
		_say(["plan", plan.row_id(), plan.placed_at(), plan.walks(), plan.comes_again_every(), plan.first_comes_in(),
				plan.comes_where_she_stands(), plan.arrives_aged(), plan.comes_after_it(),
				plan.is_stepped_onto(Vector2.ZERO, door), plan.stays_off(map.part_world_position("stairwell_right")),
				plan.stays_off(map.part_world_position("lobby"))])


func _the_pictures(root: Node) -> void:
	var table := AtlasTable.baked()
	# A picture's name by where it lies on its sheet.
	var names := {}
	for name: StringName in table._regions:
		if not (name.begins_with("interior/") or name.begins_with("illustrated/escape-")):
			continue
		var rect := table.region_rect(name)
		names["%s %s" % [table.group_of(name), rect]] = name
		_say(["picture", name, rect.size])
	var scene := InteriorScene.new()
	root.add_child(scene)
	for tile: Vector2i in scene._ground.get_used_cells():
		_say(["ground", tile, scene._ground.get_cell_source_id(tile)])
	for layer: int in [DrawLayer.Layer.BUILDINGS, DrawLayer.Layer.DOORS, DrawLayer.Layer.ENTITIES, DrawLayer.Layer.OVERHEAD]:
		for child in scene.layers().node(layer).get_children():
			var sprite := child as Sprite2D
			if sprite == null:
				continue
			var texture := sprite.texture as AtlasTexture
			var name := ""
			for group: StringName in [&"interior", BuildingRooms.GROUP]:
				var key := "%s %s" % [group, Rect2i(texture.region)]
				if names.has(key) and texture.atlas == scene._atlas.region(names[key]).atlas:
					name = names[key]
			_say(["drawn", DrawLayer.Layer.find_key(layer), name, sprite.position + sprite.offset * sprite.scale,
					sprite.position.y, sprite.scale.x, int(sprite.material != null)])
	for seconds in 40:
		scene._rooms.go_on(0.137, Color.WHITE)
		var at := scene.map().part_world_position("stairwell_left") + Vector2(seconds * 9.0, seconds * 7.0)
		var light := scene._rooms.firelight_on(at, Palette.ESCAPE_EMERGENCY_RED)
		_say(["light", at, light.r, light.g, light.b])
	scene.free()
