extends RefCounted
## The old walls of real cities: which tiles a tag of the resistance may stand on, asked as the city is put up, and which
## sheets hang after a morning, with everything that morning's pasting reads of the other parts. Plays the day as the dawn
## recorder does (`../dawn/played_run.gd`), a run begun on that day.

const MORNINGS: Array[Vector2i] = [Vector2i(4242, 12), Vector2i(5, 9), Vector2i(31, 13), Vector2i(77, 10)]


## Writes one file for each morning into `folder`; the run's own files go to `scratch`.
func record(tree: SceneTree, folder: String, scratch: String) -> bool:
	var run_script := load("res://game/recordings/dawn/played_run.gd") as GDScript
	for morning in MORNINGS:
		var run: RefCounted = run_script.new()
		# No day's files are written: no day is the day -1.
		var none: Array[int] = [-1]
		run.call("open", tree, scratch, morning.x, {}, none, "none")
		var lines: Array[String] = []
		_write_the_setup(run, lines, morning)
		var state: RunState = run.get("_run")
		state.header().set_day(morning.y)
		await run.call("play", morning.y)
		var faults: Array[String] = run.get("faults")
		if not faults.is_empty():
			printerr("walls.gd: %s" % "; ".join(faults))
			return false
		_write_the_morning(run, lines)
		var file := FileAccess.open(folder.path_join("walls-%d-%d" % [morning.x, morning.y]), FileAccess.WRITE)
		for line in lines:
			file.store_line(line)
		file.close()
		await run.call("close")
	return true


func _posters(run: RefCounted) -> PosterWalls:
	var simulation: WorldSimulation = run.get("_simulation")
	return simulation.poster_walls()


func _tiles(tiles: Array) -> String:
	var line := ""
	for tile: Vector2i in tiles:
		line += " %d,%d" % [tile.x, tile.y]
	return line


## The walls as the city is put up: the tiles that are alley, the places and what the old walls say may take a tag.
func _write_the_setup(run: RefCounted, lines: Array[String], morning: Vector2i) -> void:
	var map: CityMap = run.get("_map")
	var posters := _posters(run)
	lines.append("morning %d %d" % [morning.x, morning.y])
	var size: Vector2i = map._size
	lines.append("size %d %d" % [size.x, size.y])
	var alleys: Array[Vector2i] = []
	for y in size.y:
		for x in size.x:
			if map.tile_at(Vector2i(x, y)) == GameEnums.TileType.ALLEY:
				alleys.append(Vector2i(x, y))
	lines.append("alleys" + _tiles(alleys))
	_write_the_walls(posters, lines, "setup")
	lines.append("cells" + _tiles(posters.cells_for_tags()))


## A line for each wall: its places, each the column, the tile, whether it takes a sign and whether it is glass. For a
## morning, before them: whether the house is burnt and whether the day's routes run past its first place.
func _write_the_walls(posters: PosterWalls, lines: Array[String], head: String) -> void:
	var corridor: Corridor = null
	if head == "wall":
		corridor = Corridor.of(posters._streets.route_tree())
	for wall in posters._walls:
		var building: Building = wall["building"]
		var line := head
		var tiles: Array = wall["tiles"]
		if corridor != null:
			var first: Vector2i = tiles[0]
			line += " %d %d" % [int(building.is_burnt()), int(corridor.carries_a_route(first))]
		for i in tiles.size():
			var tile: Vector2i = tiles[i]
			line += " %d,%d,%d,%d,%d" % [wall["cols"][i], tile.x, tile.y, int(wall["signs"][i]), int(wall["glass"][i])]
		lines.append(line)


## The walls of the morning and every sheet that hangs: its tile, kind, tear, the sheet beneath and its tear, and its side.
func _write_the_morning(run: RefCounted, lines: Array[String]) -> void:
	var posters := _posters(run)
	_write_the_walls(posters, lines, "wall")
	var list: GraffitiPlaces = posters._graffiti._places
	var places: Array[Vector2i] = []
	var bare: Array[Vector2i] = []
	for i in list.size():
		var tile: Vector2i = list._tiles[i]
		places.append(tile)
		if list.is_wall_place(i):
			bare.append(tile)
	lines.append("places" + _tiles(places))
	lines.append("bare" + _tiles(bare))
	lines.append("heaps" + _tiles(posters._behind_heaps.keys()))
	var state: RunState = run.get("_run")
	var cells := state.posters().cells()
	var tiles := cells.keys()
	tiles.sort()
	for tile: Vector2i in tiles:
		var cell: Dictionary = cells[tile]
		lines.append("sheet %d %d %d %d %d %d %d" % [tile.x, tile.y, cell["kind"], cell["tear"], cell["under"],
				cell["under_tear"], cell["side"]])
