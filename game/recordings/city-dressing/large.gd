extends "dressing.gd"
## The large set: three other cities on seven days **as the arcs of their blocks paint them**, on which chalk marks move;
## houses of odd sizes; and every authored scene that shows less than its city. The files are too large to check in, so
## `large.sha256` holds their checksums. `game/crates/city-dressing/src/dressing/tests/large.rs` writes the same lines.

const SceneFile := preload("res://game/recordings/facts/scene_file.gd")
const Questions := preload("res://game/recordings/facts/city_questions.gd")

## The last has streets and blocks of other sizes.
const MORE_SEEDS: Array[int] = [31, 90210, 20]
## The days on which something begins or changes, and those beside them.
const MORE_DAYS: Array[int] = [4, 6, 7, 8, 11, 12, 13]


func record(folder: String) -> void:
	var cities := CityFile.new()
	var questions := Questions.new()
	for seed_value in MORE_SEEDS:
		var map: CityMap = cities.made(seed_value)
		_write(folder, "city-%d.json" % seed_value, cities.written(map, seed_value))
		_lines.clear()
		_the_walks(map, seed_value)
		_every_fixture(map, seed_value)
		_the_large_heaps(map, seed_value)
		_the_tags(map, seed_value)
		_few_tags(map, seed_value)
		for day in MORE_DAYS:
			questions.paint_the_day(map, day)
			_the_ground(map, seed_value, day)
			_the_garbage(map, seed_value, day)
			_moved(map, seed_value, day)
		_store(folder, "city-%d.txt" % seed_value)
	_lines.clear()
	for number in range(5000, 6500):
		_odd_house(number)
	_store(folder, "odd-houses.txt")
	_lines.clear()
	var scenes := SceneFile.new()
	for scene_name: String in scenes.that_show_a_part("res://scene-recipes"):
		var map := scenes.built("res://scene-recipes/%s.json" % scene_name)
		_write(folder, "scene-%s.json" % scene_name, scenes.written(map))
		for day: int in ([scenes.day()] if map.has_stretch() else [scenes.day(), 13]):
			questions.paint_the_day(map, day)
			_a_scene(map, scene_name, day)
	_store(folder, "scenes.txt")


func _write(folder: String, file_name: String, text: String) -> void:
	var file := FileAccess.open(folder.path_join(file_name), FileAccess.WRITE)
	file.store_string(text)
	file.close()


## Whether a scene shows `at`, as `City._recipe_contains()` says it.
func _shown(map: CityMap, at: Vector2) -> bool:
	var tile := map.world_to_tile(at)
	if map.has_stretch():
		return map.in_stretch(tile)
	return not map.has_recipe_exterior() or map.recipe_window().has_point(tile)


## As `City` lays a scene: its ground and litter with the scene's edges on, its garbage with them off
## (`scene_recipe_runtime.gd`), and what gives way while she walks with them on again.
func _a_scene(map: CityMap, scene_name: String, day: int) -> void:
	for y in map.size_in_tiles().y:
		var row: PackedStringArray = []
		for x in map.size_in_tiles().x:
			row.append(str(GroundTiles.source_for(map, Vector2i(x, y), day)))
		_lines.append("ground %s %d %d %d" % [scene_name, day, y, " ".join(row).hash()])
	var litter: PackedStringArray = []
	if map.has_stretch():
		for listed in map.stretch_litter_list():
			litter.append("%s %s" % [Litter.TEXTURES[int(listed.texture)], _at(listed.at)])
	else:
		for placed in Litter.placed(map, day):
			if _shown(map, placed.position):
				litter.append("%s %s" % [Litter.TEXTURES[placed.texture_index], _at(placed.position)])
	_lines.append("litter %s %d %s" % [scene_name, day, _summed(litter)])
	var edges: Array = map.witness_only()
	var sites: Array[GarbageSacks.Site] = []
	if map.has_stretch():
		for listed in map.stretch_prop_list():
			if int(listed.kind) in [Prop.Kind.SACK, Prop.Kind.SACK_PILE]:
				sites.append(GarbageSacks.site_at(map, listed.at, int(listed.kind) == Prop.Kind.SACK_PILE))
	else:
		sites = GarbageSacks.sites_on(map, day)
	var none: Array[EventPlan] = []
	var free: Array[Rect2] = []
	var sacks := GarbageSacks.new(map, day, TakenGround.new(map, none, free, free))
	var out := sacks.put_out(sites)
	var seen: Array[GarbageSacks.Placed] = []
	for placed in out:
		if _shown(map, placed.at()):
			seen.append(placed)
	map.restore_edges(edges)
	_seen_garbage("sacks", map, scene_name, day, seen)
	var config := RunConfig.parse(PackedStringArray(), "", true)
	var rows := EventCatalogue.of_run(null, config.charger_timing(), map.lattice())
	for index in range(0, out.size(), 3):
		var moved := sacks.make_way_for(EventPlan.new(rows.by_id("market_stall"), out[index].at()))
		for placed: GarbageSacks.Placed in moved:
			seen.erase(placed)
			if moved[placed] != null and _shown(map, moved[placed].at()):
				seen.append(moved[placed])
	_seen_garbage("walked", map, scene_name, day, seen)
	var trees: PackedStringArray = []
	for tree in map.fixtures().of_kind(Fixture.Kind.STREET_TREE):
		trees.append(_at(tree.place()))
	_lines.append("trees %s %d %s" % [scene_name, day, " ".join(trees)])


func _seen_garbage(word: String, map: CityMap, scene_name: String, day: int, seen: Array[GarbageSacks.Placed]) -> void:
	var lines: PackedStringArray = []
	var under: PackedStringArray = []
	for placed in seen:
		lines.append(_placed_line(placed))
		if placed.stops_her():
			under.append(_cells(placed.tiles_under(map.grid())))
	lines.sort()
	under.sort()
	_lines.append("%s %s %d %s # %s" % [word, scene_name, day, _summed(lines), _summed(under)])


## A plan told, moved and told again, a thing with no plan, somebody who walks, and a heap back where a plan was.
func _moved(map: CityMap, seed_value: int, day: int) -> void:
	var none: Array[EventPlan] = []
	var free: Array[Rect2] = []
	var config := RunConfig.parse(PackedStringArray(), "", true)
	var rows := EventCatalogue.of_run(null, config.charger_timing(), map.lattice())
	var sacks := GarbageSacks.new(map, day, TakenGround.new(map, none, free, free))
	var out := sacks.put_out(GarbageSacks.sites_on(map, day))
	var mover: EventPlan = null
	for index in out.size():
		var at := out[index].at()
		if index % 13 == 0:
			if mover == null:
				mover = EventPlan.new(rows.by_id("delivery_van"), at)
			else:
				mover.stand_where(EventPlan.new(rows.by_id("delivery_van"), at))
			sacks.make_way_for(mover)
		elif index % 13 == 5:
			sacks.make_way_for(EventPlan.as_it_stands(rows.by_id("market_stall"), at, Vector2.RIGHT))
		elif index % 13 == 9 or out[index].stops_her():
			sacks.make_way_for(EventPlan.new(rows.by_id("dog_walker"), at,
					PackedVector2Array([at - Vector2(0.0, 300.0), at + Vector2(0.0, 300.0)])))
	_lines.append("moved %d %d %s" % [seed_value, day, _summed(_standing(sacks))])


## The tags of a run whose walls have no place, one, three and nine, once all of them stand.
func _few_tags(map: CityMap, seed_value: int) -> void:
	for count: int in [0, 1, 3, 9]:
		var cells: Array[Vector2i] = []
		for index in count:
			cells.append(Vector2i(100 - index * 7, (index * 37) % 50))
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value + count
		var places := GraffitiPlaces.of(cells, Vector2i(3, 4), rng)
		var tags: PackedStringArray = []
		for tile in cells:
			var index := places.index_of(tile)
			var look := places.look(index) if index >= 0 else null
			tags.append("-" if look == null else "%d:%d:%d:%d" % [look.which_sign(), look.pair(),
					int(look.shift()), int(places.is_wall_place(index))])
		_lines.append("few %d %d %s %d" % [seed_value, count, " ".join(tags), rng.randi()])


## A house of up to 16 columns and 9 floors, or none at all, with many windows behind landings, asked late in a day.
func _odd_house(number: int) -> void:
	var made := RandomNumberGenerator.new()
	made.seed = number * 31 + 7
	var bays := made.randi_range(0, 16)
	var floors := made.randi_range(0, 9)
	var windows: Dictionary[Vector2i, WindowDeal.Place] = {}
	var asked: PackedStringArray = []
	for level in floors:
		for bay in bays:
			if made.randf() >= 0.8:
				continue
			var place := made.randi_range(0, 2) as WindowDeal.Place
			windows[Vector2i(bay, level)] = place
			asked.append("%d,%d,%d" % [bay, level, place])
	var moving := made.randf() < 0.9
	var west: Dictionary[int, RoomMoves.Kind] = {}
	var beside: PackedStringArray = []
	for level in floors:
		if made.randf() < 0.8:
			var kind := made.randi_range(0, 5) as RoomMoves.Kind
			west[level] = kind
			beside.append("%d,%d" % [level, kind])
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var deal := WindowDeal.new(bays, floors, windows, rng, moving, west)
	var said: PackedStringArray = ["%d %d" % [deal.cage(), rng.randi()]]
	for cell: Vector2i in windows:
		said.append("%s %s %s %s %d" % [_cell(cell), _picture(deal.look_at(cell, true)),
				_picture(deal.look_at(cell, false)), _cell(deal.lights_with(cell)), int(deal.is_tall(cell))])
	for cell in deal.moving_windows():
		var pieces: PackedStringArray = []
		for lit: bool in [false, true, true, false]:
			for seconds in SECONDS:
				pieces.append(_piece(deal.mover_at(cell).piece(cell, lit, seconds + 5000.0)))
		said.append("%s:%d %s" % [_cell(cell), deal.mover_at(cell).kind(), ";".join(pieces)])
	_lines.append("odd %d %d %d %d|%s|%s|%d" % [number, bays, floors, int(moving), " ".join(asked), " ".join(beside),
			"\n".join(said).hash()])
