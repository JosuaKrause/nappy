extends RefCounted
## Evidence rig for amber-plover, graffiti on buildings and posters grows with the resistance's
## tasks: a map of where the run's list puts its tags, since the camera shows one street at a time.
## It stands the city the game stands for `SEED`, makes the list the builder makes (the walls'
## cells, her door, the run's `graffiti` stream) and draws the whole city at `SCALE` pixels a tile:
## buildings dark, streets and sidewalks mid grey, parks green, alleys and courtyards brown, her
## door a white square, and each place a dot colored by the task it first stands at: red for the
## first task's four, orange for the eight the second and third add (12 at three tasks), yellow for
## the twenty the fourth to eighth add (32). It prints each place, its position on the list and its
## distance from her door in steps.
##
## Not a suite: it saves a PNG and prints where, so it runs only by path:
##
##     tools/test.sh probes/amber_plover_places_map.gd

const MapCache := preload("res://tests/city_map_cache.gd")
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const SEED := 4242
const SCALE := 4
const OUT := "user://amber-plover-places-map.png"

func run(t: TestRunner) -> void:
	var map := MapCache.of(SEED)
	var run_state := RunCity.started_run(SEED)
	var city := RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run_state, map, RunCity.new_builder(), false, AtlasLibrary.new())
	var walls := RunCity.poster_walls(city)
	var cells := walls.cells_for_tags()
	var home := map.home_tile()
	var places := GraffitiPlaces.of(cells, home, run_state.run_rng("graffiti"))
	var size := map.size_in_tiles()
	var image := Image.create(size.x * SCALE, size.y * SCALE, false, Image.FORMAT_RGB8)
	for y in size.y:
		for x in size.x:
			image.fill_rect(Rect2i(x * SCALE, y * SCALE, SCALE, SCALE), _ground(map.tile_at(Vector2i(x, y))))
	_dot(image, home, Color.WHITE, 3)
	for tile: Vector2i in cells:
		var i := places.index_of(tile)
		if i < 0:
			continue
		var colour := Color("e8423a") if i < Tuning.GRAFFITI_AFTER_TASKS[1] \
				else Color("f29a2e") if i < Tuning.GRAFFITI_AFTER_TASKS[3] else Color("f5e04a")
		_dot(image, tile, colour, 2)
		print("PLACE #%d %s %d steps from her door" % [i, tile, absi(tile.x - home.x) + absi(tile.y - home.y)])
	image.save_png(OUT)
	print("[amber-plover] home %s, %d candidates, %d places, saved to %s" % [home, cells.size(),
			places.size(), ProjectSettings.globalize_path(OUT)])
	city.free()

static func _ground(type: GameEnums.TileType) -> Color:
	match type:
		GameEnums.TileType.BUILDING, GameEnums.TileType.HOME:
			return Color("3a3a40")
		GameEnums.TileType.PARK, GameEnums.TileType.FOREST, GameEnums.TileType.PLAYGROUND:
			return Color("4f6b45")
		GameEnums.TileType.ALLEY, GameEnums.TileType.COURTYARD:
			return Color("6b5a44")
		_:
			return Color("8a8a8a")

static func _dot(image: Image, tile: Vector2i, colour: Color, half: int) -> void:
	var centre := tile * SCALE + Vector2i(SCALE / 2, SCALE / 2)
	image.fill_rect(Rect2i(centre - Vector2i(half + 1, half + 1), Vector2i(2 * half + 2, 2 * half + 2)), Color.BLACK)
	image.fill_rect(Rect2i(centre - Vector2i(half, half), Vector2i(2 * half, 2 * half)), colour)
