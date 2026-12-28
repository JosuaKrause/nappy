extends RefCounted
## What the old game stands in each recipe's city as its day begins, before anything moves: the walls, doors and seals its
## file picks, its events and its posters, with what of them it writes on the day's ground. `SceneRecipeRuntime.install()`
## is asked on the stand-ins of `tests/scene_world.gd`, over the real map and the day's own streets, so nothing here is a
## body or a picture. In `stood.lines`, a line for each quantity of each file, as `built.gd` writes them.
##
## The escape's scene is left out: its city is planned with the escape's own routes. A poster is offered every place the
## file names, since which walls take one is told by the houses that stand there.

const Recipes := preload("recipes.gd")
const CityFile := preload("../facts/city_file.gd")
const RUN_SEED := 11

var _write := CityFile.new()


func record(folder: String, _is_large: bool) -> void:
	var recipes := Recipes.new()
	var file := FileAccess.open(folder.path_join("stood.lines"), FileAccess.WRITE)
	for name in recipes.names():
		var built := recipes.built(name)
		var data: Dictionary = built["data"]
		if data.get("kind", "city") == "escape":
			continue
		var setup: Dictionary = data["setup"]
		var day := int(str(setup["day"]).to_float())
		var said := _of(recipes.rows(), built, setup, day)
		for quantity: String in said:
			file.store_line("%s\t%s\t%s" % [name, quantity, said[quantity]])
	file.close()


func _of(rows: EventCatalogue, built: Dictionary, setup: Dictionary, day: int) -> Dictionary:
	var run := RunState.new()
	run.start_run(RUN_SEED)
	run.header().set_day(day)
	var map: CityMap = built["map"]
	var made := SceneWorld.over(map, day)
	var fronts := {}
	for entry: Dictionary in setup.get("posters", []):
		var at: Array = entry["at"]
		fronts[map.world_to_tile(Vector2(_number(at[0]), _number(at[1])))] = true
	made.posters.fronts_are(fronts)
	var runtime := SceneRecipeRuntime.new()
	runtime.configure(rows, built, RunConfig.parse(PackedStringArray(["--recipe", "test.json"]), "", true), run)
	# The crowd is a stand-in, which puts nobody down and so answers to no number of walkers.
	setup.erase("background")
	var errors := runtime.install(made.world, DaySpec.for_day(day))
	var region := made.streets.region_plan()
	var said := {
		"errors": _write._list(errors, _write._text),
		"plans": _write._list(made.events.plans(), _plan),
		"doors": _write._list(region.door_segments(), _segment),
		"walls": _write._list(region.wall_segments(), _segment),
		"gates": str(region.gate_states().size()),
		"soft": _write._list(map.soft_sealed_tiles().keys(), _write._cell),
		"held": _write._pairs(map.held_streets()._reasons, _write._street, _write._whole),
		"posters": _write._list(_posters(run), _write._text),
	}
	runtime.free()
	made.free_all()
	return said


func _number(value: Variant) -> float:
	return str(value).to_float()


func _segment(segment: StreetNetwork.Segment) -> String:
	return _write._street(segment.key())


## Each sheet the scene pastes: its tile and its kind.
func _posters(run: RunState) -> Array[String]:
	var found: Array[String] = []
	for tile: Vector2i in run.posters().cells():
		found.append("%s %s" % [tile, JSON.stringify(run.posters().sheet_at(tile))])
	return found


## The row as it is known, where it stands and looks, its way, its role, its mast's id, how far into its warning it comes
## and whether it stands in a region's wall or as a door.
func _plan(plan: EventPlan) -> String:
	var way: Array[Vector2] = []
	way.assign(Array(plan.walks()))
	return "[%s,%s,%s,%s,%s,%s,%s,%s,%s]" % [_write._text(plan.row_id()), _write._place(plan.placed_at()),
		_write._place(plan.faces()), _write._list(way, _write._place),
		_write._text(str(GameEnums.BlockerRole.keys()[plan.role()])), _write._text(plan.mast_id()),
		_write._bits(plan.arrives_aged()), _write._yes(plan.is_in_the_wall()), _write._yes(plan.is_door())]
