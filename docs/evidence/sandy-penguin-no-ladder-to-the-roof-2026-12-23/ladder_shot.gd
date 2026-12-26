extends RefCounted
## Photographs houses with a fire escape as the game draws them: the city of one seed, a camera at the game's zoom
## over each house, and the viewport saved. No test of the game: copied to `tests/test_zz_ladder_shot.gd` of a
## tree and run by name in a window (the folder's README says how), with `LADDER_SHOTS` naming the folder the
## pictures go to. Run on the tree before the change and on the tree after it, it takes the same houses.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const UI := preload("res://tests/ui_screens.gd")
const SEED := 4242
## The camera's zoom on her (`scenes/player/stroller.tscn`).
const ZOOM := 2.0

func run(t: TestRunner) -> void:
	var out := OS.get_environment("LADDER_SHOTS")
	var map := CityGenerator.generate(SEED, Lattices.game())
	var run_state := RunCity.started_run(SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run_state, map)
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), 1)
	city.start_day(state, 1, run_state.calendar().day_rng(1, "closures"))
	var camera := Camera2D.new()
	camera.name = "LadderCamera"
	camera.zoom = Vector2(ZOOM, ZOOM)
	t.add_child(camera)
	camera.make_current()
	await UI.frames(t, 4)
	var chosen: Dictionary[String, Building] = {}
	for building in city.buildings():
		var bays: Array = building.get("_fire_escape_bays")
		if bays.is_empty():
			continue
		var floors: int = building.call("_floors")
		if floors == 2 and bays.size() == 1:
			chosen.get_or_add("two-floors", building)
		elif floors >= 3 and bays.size() == 1:
			chosen.get_or_add("three-floors", building)
		if bays.size() == 2:
			chosen.get_or_add("two-escapes", building)
	for said: String in chosen:
		var house := chosen[said]
		var high := (float(house.call("_floors")) + 2.0) * CityKit.FLOOR
		var wide: float = house.columns() * Building.TILE
		var corner := house.global_position + Vector2(-wide * 0.5, -high)
		camera.global_position = house.global_position + Vector2(0.0, -high * 0.5 + 16.0)
		camera.reset_smoothing()
		await UI.frames(t, 30)
		await RenderingServer.frame_post_draw
		var shot := t.get_viewport().get_texture().get_image()
		var to_screen := house.get_global_transform_with_canvas() * house.get_global_transform().affine_inverse()
		var from := to_screen * (corner + Vector2(-32.0, 0.0))
		var to := to_screen * (corner + Vector2(wide + 32.0, high + 40.0))
		var crop := Rect2i(Vector2i(from), Vector2i(to - from)).intersection(Rect2i(Vector2i.ZERO, shot.get_size()))
		t.check(shot.get_region(crop).save_png(out.path_join(said + ".png")) == OK, "%s is written" % said)
		print("SHOT %s at %s, %s floors, escapes at %s, crop %s of %s" % [said, house.global_position,
				house.call("_floors"), house.get("_fire_escape_bays"), crop, shot.get_size()])
	city.free()
	camera.free()
