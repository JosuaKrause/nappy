extends RefCounted
## Real Main installs only authored subjects while keeping production crowd simulation.
##
## **Boots the actual `main` in a child process: its subject is what `main` installs from a recipe**
## (authored subjects only, production crowd), which is the game's composition and so cannot be split.

const PROBE := """extends Node
const BootedMain := preload("res://tests/booted_main.gd")
const RoofReads := preload("res://tests/roof_reads.gd")
func _ready() -> void:
	# The recipe the boot plays, loaded as `main` loads it (`SceneRecipeRuntime.load_recipe()`): its
	# data and the places it names. The booted game's parts are read off its scene tree.
	var config := RunConfig.at_boot()
	var loaded := SceneRecipeRuntime.load_recipe(EventCatalogue.new(config.charger_timing(), Lattices.game()),
			config.recipe_path(), config.dev_flag_words())
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main := packed.instantiate()
	add_child(main)
	var city := BootedMain.city(main)
	var load_errors: Array[String] = loaded.errors
	var loaded_data: Dictionary = loaded.data
	var anchors: Dictionary = loaded.anchors
	if not load_errors.is_empty() or not city:
		return
	var setup: Dictionary = loaded_data.setup
	var run := run_of(main)
	var act := Tuning.act_for_day(run.header().day())
	var background: Dictionary = setup.get("background", {})
	var multiplier: float = background.get("walker_multiplier", 1)
	var pins: Array = setup.get("actors", [])
	if RunCity.crowd(city).agent_count() != roundi(Tuning.crowd_pedestrians(act) * multiplier) + Tuning.crowd_cars(act) + pins.size():
		fail("background population differs from ordinary day density")
		return
	for pin: Dictionary in pins:
		var actor := city.find_child(pin.name, true, false) as CrowdAgent
		if not actor or not actor.position.is_equal_approx(position_of(pin.at, anchors, city)):
			fail("background population dropped or moved an explicit walker")
			return
	var events: Array = setup.get("events", [])
	var seals: Array = setup.get("seals", [])
	var gates: Array = setup.get("gates", [])
	var barriers: Array = setup.get("barriers", [])
	var expected := events.size() + seals.size() * 2 + gates.size() * 3 + barriers.size() * 3
	if RunCity.events(city).plans().size() != expected:
		fail("an unselected event, seal or region body is installed")
		return
	# No ordinary filling above, and the director owes nothing more on the walk: the baby falling
	# asleep turns the day to its return, which a played day answers with patrols owed on the way
	# back (acts III and IV), and a scene's day owes none beyond what its own events are.
	var owed_before: int = RunCity.events(city).owed_ahead()
	BootedMain.baby(main).force_sleep()
	if RunCity.events(city).owed_ahead() != owed_before:
		fail("authored scene enables ordinary event filling or director")
		return
	for entry: Dictionary in setup.get("events", []):
		var matched := false
		for plan in RunCity.events(city).plans():
			if plan.row_id() == entry.row:
				matched = plan.placed_at().is_equal_approx(position_of(entry.at, anchors, city))
		if not matched:
			fail("construction moved the pinned subject")
			return
	for roof: Dictionary in setup.get("roof_fixtures", []):
		var matched := false
		for building in city.buildings():
			if building.lot_rect() == SceneRecipe.rect(roof.lot):
				matched = roof_matches(building, roof.fixtures)
		if not matched:
			fail("authored fixtures did not reach the real production building")
			return
	if setup.has("seals"):
		for plan in RunCity.events(city).plans():
			if plan.row_id() == "cafe_tables" and not is_equal_approx(plan.placed_at().x, 3504):
				fail("restaurant guests did not move exactly one block east")
				return
	if setup.has("barriers"):
		# Between the two edges of the street across that she walks: the band shuts it.
		var streets := city.map().lattice().across()
		for plan in RunCity.events(city).plans():
			if plan.row_id() == "roadblock" and (not is_equal_approx(plan.placed_at().x, 2128)
					or plan.placed_at().y < streets.start_px(2) or plan.placed_at().y > streets.end_px(2)):
				fail("truck barrier is not a vertical band across the left street")
				return
	if setup.has("posters"):
		for entry: Dictionary in setup.posters:
			var tile := city.map().world_to_tile(Vector2(entry.at[0], entry.at[1]))
			if not RunCity.poster_walls(city).fronts().has(tile) or run.posters().cells()[tile].kind \
					!= PosterArt.Kind[str(entry.kind).to_upper()]:
				fail("authored poster is not a real eligible wall cell")
				return
	if anchors.has("gate"):
		var found := false
		# The gate stands on the road's middle, the hut it is read from on the middle of its sidewalk.
		var across := city.map().lattice().across()
		var gate_below := (across.sidewalk_px() + across.road_px()) * 0.5
		for body in city.streets().region_plan().door_plans():
			if body.row_id() == "checkpoint_gate" and body.placed_at().is_equal_approx(
					anchors.gate + Vector2(0, gate_below)):
				found = not EventPictures.gate_runs_north_south(body.faces())
		if not found:
			fail("the father's horizontal approach does not meet the standard vertical gate")
			return
	print("RECIPE_ACTIVITY_OK")
## Where the recipe puts `value`: a point, one of its named places, or the doorstep.
func position_of(value: Variant, anchors: Dictionary, city: City) -> Vector2:
	if value is Array:
		return Vector2(float(value[0]), float(value[1]))
	if anchors.has(value):
		return anchors[value]
	return city.map().doorstep_world_position()
## The run the booted `main` plays, off its sitting: its own child on a first boot, parked at the
## tree's root across a reload.
func run_of(main: Node) -> RunState:
	var sitting := main.get_node_or_null(NodePath(Sitting.NODE_NAME)) as Sitting
	if not sitting:
		sitting = get_tree().root.get_node_or_null(NodePath(Sitting.NODE_NAME)) as Sitting
	return sitting.take_the_run()
## The picture each public fixture kind stands as on the roof: the texture keys `Building` names.
const ROOF_TEXTURE_OF_KIND := {
	"VENT": Building.VENT_HOUSING, "HVAC_A": Building.HVAC_A, "HVAC_B": Building.HVAC_B,
	"DUCT_STRAIGHT": Building.DUCT_RUN, "DUCT_CORNER": Building.DUCT_RUN,
	"SKYLIGHT_A": Building.SKYLIGHT_A, "SKYLIGHT_B": Building.SKYLIGHT_B,
	"VENT_STACK": Building.VENT_STACK, "WATER_TANK": Building.WATER_TANK,
	"SERVICE_BULKHEAD": Building.SERVICE_BULKHEAD, "EXHAUST_FAN": Building.EXHAUST_FAN,
	"PIPE_MANIFOLD": Building.PIPE_MANIFOLD,
}
## Whether the roof the building stands (read off where its roof objects stand) carries the
## authored fixtures: one picture per cell, a duct straight taking its cell and the one east of it.
func roof_matches(building: Building, fixtures: Array) -> bool:
	var expected := {}
	for fixture: Dictionary in fixtures:
		var cell := Vector2i(fixture.cell[0], fixture.cell[1])
		var kind := str(fixture.kind).to_upper()
		expected[cell] = ROOF_TEXTURE_OF_KIND.get(kind, &"")
		if kind == "DUCT_STRAIGHT":
			expected[cell + Vector2i.RIGHT] = Building.DUCT_RUN
	building.residence().set_resident(true)
	var none: Array[int] = []
	var layout := RoofReads.units_of(building, none)
	if layout.is_empty() or expected.size() != layout.size():
		return false
	for entry: Dictionary in layout:
		if expected.get(entry.cell, &"") != entry.texture:
			return false
	return true
func fail(message: String) -> void:
	print("RECIPE_ACTIVITY_FAILED " + message)
	get_tree().quit(1)
"""

func run(t: TestRunner) -> void:
	var stem := "user://recipe_activity_%d" % OS.get_process_id()
	var script := FileAccess.open(stem + ".gd", FileAccess.WRITE)
	script.store_string(PROBE)
	script.close()
	var scene := FileAccess.open(stem + ".tscn", FileAccess.WRITE)
	scene.store_string("[gd_scene load_steps=2 format=3]\n[ext_resource type=\"Script\" path=\"%s.gd\" id=\"1\"]\n[node name=\"Probe\" type=\"Node\"]\nscript = ExtResource(\"1\")\n" % stem)
	scene.close()
	for name: String in ["choice", "birds", "dog", "trucks", "gatehouse", "title"]:
		var output: Array = []
		var status := OS.execute(OS.get_executable_path(), PackedStringArray([
			"--headless", "--quit-after", "120", "--path", ProjectSettings.globalize_path("res://"),
			stem + ".tscn", "--", "--recipe", "res://scene-recipes/trailer-%s.json" % name,
			"--recipe-mode", "scripted", "--recipe-validate", "--no-telemetry", "--no-save"
		]), output, true)
		var body := "\n".join(output)
		t.check(status == 0 and body.contains("RECIPE_ACTIVITY_OK")
				and not body.contains("ERROR"), "%s real background/subject setup: %s" % [name, body])
	for suffix: String in [".gd", ".gd.uid", ".tscn"]:
		DirAccess.remove_absolute(stem + suffix)
