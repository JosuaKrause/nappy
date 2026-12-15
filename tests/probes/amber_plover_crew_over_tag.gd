extends Node2D
## Evidence rig for amber-plover, graffiti on buildings and posters grows with the resistance's
## tasks: a poster crew pasting over a tag, which a played day meets only by chance. It stands the
## city the game stands for `SEED` on day `DAY` with eight tasks' tags worn (the builder's own
## steps: the walls' cells, the run's `graffiti` stream, `PosterWalls.wear()`), puts her three tiles
## below the tagged front `TILE` with her own camera, and has a real crew (`poster_crew`, through
## `EventManager.spawn_extra()`, as `tests/test_posters.gd` does) paste that wall while she sees it.
## It saves the screen before the crew comes, while the crew stands there, and once it has gone.
## Every dawn is marked pasted, as the posters suite's rig marks it (`GivenRun.pasted_through()`),
## so the wall holds only the crew's sheet, and before the crew comes the tag stands on bare wall.
## It never sets the city's act, so the pictures keep act I's light and are warmer than day 8's.
##
## Not a suite: it needs a window, since a headless run makes no pixels, so it runs as a scene:
##
##     "$GODOT" --path . --resolution 1280x720 --disable-vsync res://tests/probes/amber_plover_crew_over_tag.tscn -- --no-save
##
## and prints where it saved. It quits on its own.

const MapCache := preload("res://tests/city_map_cache.gd")
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STROLLER_SCENE := preload("res://scenes/player/stroller.tscn")
const SEED := 4242
const DAY := 8
## The front of the run's first place for `SEED`, the nearest to her door.
const TILE := Vector2i(68, 84)
const OUT := "user://amber-plover-crew-over-tag"

func _ready() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	_go.call_deferred()

func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var map := MapCache.of(SEED)
	var run := RunCity.started_run(SEED)
	var city := RunCity.new_city(CITY_SCENE)
	add_child(city)
	RunCity.build(city, run, map, RunCity.new_builder(), false, AtlasLibrary.new())
	run.header().set_day(DAY)
	GivenRun.pasted_through(run, DAY)
	var walls := RunCity.poster_walls(city)
	run.resistance().set_progress(Tuning.GRAFFITI_AFTER_TASKS.size() - 1)
	var graffiti := Graffiti.new(GraffitiPlaces.of(walls.cells_for_tags(), map.home_tile(),
			run.run_rng("graffiti")), run.resistance())
	graffiti.count_the_tasks()
	walls.wear(graffiti)
	walls.dress_for(DAY, DaySpec.for_day(DAY))
	var her: Stroller = STROLLER_SCENE.instantiate()
	add_child(her)
	var events := RunCity.events(city)
	events.use_player(her)
	RunCity.show_her_to_the_walls_and_the_blackout(city, her)
	var at := map.tile_to_world(TILE)
	her.reset_at(at + Vector2(0.0, 3.0 * Tuning.TILE_SIZE), Vector2.UP)
	for child in her.find_children("*", "Camera2D", true, false):
		(child as Camera2D).make_current()
	await _wait(1.0)
	await _save("1-before")
	events.use_controls(null)
	var crew := events.spawn_extra(Shipped.rows().by_id("poster_crew"), at)
	await _wait(PosterWalls.FIRST_PASTE_AFTER + 0.6)
	await _save("2-crew-pasting")
	events.retire(crew)
	await _wait(0.5)
	await _save("3-crew-gone")
	print("[amber-plover] saved to %s" % ProjectSettings.globalize_path(OUT))
	get_tree().quit()

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OUT, name])
