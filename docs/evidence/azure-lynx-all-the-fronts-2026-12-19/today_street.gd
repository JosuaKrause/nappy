extends RefCounted
## Writes down how many sheets and signs of the resistance the game of today has on its walls on a
## late day, and what one piece of a street of it looks like. The day is the 13th, with every task
## before it done, which is seven: the most there can be.
##
## For ten cities it counts the front tiles (the south faces of houses on a street running across),
## the sheets and the signs. For the first city it takes two blocks side by side and records each
## house's pictures as `Building` hands them to its drawer, the sheets on it and the signs;
## `sheets.py` lays them. It is no test of the game: copied to `tests/test_zz_today_street.gd` it
## runs by name, with `TODAY_STREET` naming the file it writes.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const UI := preload("res://tests/ui_screens.gd")
const RecordingFrontDrawer := preload("res://tests/recording_front_drawer.gd")
const SEEDS := [4242, 90210, 7, 31337, 555, 1234, 98765, 2024, 4248, 90215]
const DAY := 13
const TASKS := 7

func run(t: TestRunner) -> void:
	var told := {"day": DAY, "tasks": TASKS, "cities": []}
	for seed_value: int in SEEDS:
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var run_state := RunCity.started_run(seed_value)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, run_state, map)
		var state := CityState.new()
		for day in range(1, DAY + 1):
			state.begin_day(map.plans_by_block(), day)
			if day == DAY:
				run_state.resistance().set_progress(TASKS)
			city.start_day(state, day, run_state.calendar().day_rng(day, "closures"))
		(told["cities"] as Array).append(_counted(city, map, run_state, seed_value))
		if seed_value == SEEDS[0]:
			told["street"] = await _street(t, city, map, run_state)
		city.free()
	var file := FileAccess.open(OS.get_environment("TODAY_STREET"), FileAccess.WRITE)
	file.store_string(JSON.stringify(told, " ") + "\n")
	file.close()
	t.check((told["cities"] as Array).size() == SEEDS.size(), "counted")

func _counted(city: City, map: CityMap, run_state: RunState, seed_value: int) -> Dictionary:
	var fronts := 0
	var size := map.size_in_tiles()
	for y in size.y:
		for x in size.x:
			fronts += 1 if PosterWalls._is_a_front(map, Vector2i(x, y)) else 0
	var walls := RunCity.poster_walls(city)
	return {"seed": seed_value, "front_tiles": fronts, "places": walls.fronts().size(),
		"sheets": run_state.posters().cells().size(), "signs": walls._graffiti.standing()}

## The two neighboring blocks of one street whose fronts wear signs and the most sheets.
func _street(t: TestRunner, city: City, map: CityMap, run_state: RunState) -> Dictionary:
	var walls := RunCity.poster_walls(city)
	var rows := {}
	for building in city.buildings():
		var foot := map.world_to_tile(building.global_position + Vector2(0.0, 8.0))
		if not PosterWalls._is_a_front(map, foot):
			continue
		if not rows.has(foot.y):
			rows[foot.y] = []
		(rows[foot.y] as Array).append(building)
	var best := {}
	var most := -1
	for y: int in rows:
		for start in range(0, map.size_in_tiles().x - 22):
			if not _is_front_run(map, start, y) or not _is_front_run(map, start + 14, y):
				continue
			var signs := 0
			var sheets := 0
			for x in range(start, start + 22):
				signs += 1 if walls._graffiti.tag_at(Vector2i(x, y)) != null else 0
				sheets += 1 if run_state.posters().has_sheet(Vector2i(x, y)) else 0
			print("STRETCH y %d x %d: %d sheets, %d signs" % [y, start, sheets, signs])
			if signs * 100 + sheets > most:
				most = signs * 100 + sheets
				best = {"y": y, "x": start}
	var houses: Array[Building] = []
	for building: Building in rows[best["y"]]:
		var at := building.global_position.x / Tuning.TILE_SIZE - int(best["x"])
		if at > 0.0 and at < 22.0:
			houses.append(building)
	var told: Array[Dictionary] = []
	for building in houses:
		var front := RecordingFrontDrawer.new()
		building._front_drawer = front
		building.residence().set_resident(true)
		building.queue_redraw()
		await UI.frames(t, 2)
		told.append(_house(building, front, best))
	best["houses"] = told
	best["neighbor_taken"] = run_state.neighbor_was_taken()
	return best

static func _is_front_run(map: CityMap, x: int, y: int) -> bool:
	for k in 8:
		if not PosterWalls._is_a_front(map, Vector2i(x + k, y)):
			return false
	return not PosterWalls._is_a_front(map, Vector2i(x - 1, y))

static func _house(building: Building, front: RecordingFrontDrawer,
		best: Dictionary) -> Dictionary:
	var lines: Array[Dictionary] = []
	for entry in front.shown():
		var at: Vector2 = entry.at
		var colour: Color = entry.colour
		lines.append({"picture": String(entry.picture), "x": at.x, "y": at.y,
			"color": colour.to_html(false), "standing": entry.standing})
	var sheets: Array[Dictionary] = []
	for col: int in building._posters:
		var cell: Dictionary = building._posters[col]
		var at := building._cell(col, 0)
		sheets.append({"x": at.x, "y": at.y, "kind": int(cell["kind"]), "under": int(cell["under"]),
			"side": float(cell["side"])})
	return {"x": building.global_position.x - int(best["x"]) * Tuning.TILE_SIZE,
		"columns": building.columns(), "wall_rows": building.wall_tiles(),
		"roof_rows": building.roof_tiles(), "pictures": lines, "sheets": sheets}
