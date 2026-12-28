extends RefCounted
## What the old game stands in each recipe's city as its day begins, before anything moves: the walls, doors and seals its
## file picks, its events and its posters, with what of them it writes on the day's ground. `SceneRecipeRuntime.install()`
## is asked on the stand-ins of `tests/scene_world.gd`, over the real map and the day's own streets, so nothing here is a
## body or a picture. In `stood.lines`, a line for each quantity of each file, as `built.gd` writes them.
## The escape's scene is stood under the city section's spec. `stood.cases` beside this script holds changed recipes, asked
## after the files: what is refused where they are stood.
##
## A poster is offered every place the file names, since which walls take one is told by the houses that stand there.

const Recipes := preload("recipes.gd")
const Refusals := preload("refusals.gd")
const CityFile := preload("../facts/city_file.gd")
const RUN_SEED := 11

var _write := CityFile.new()


func record(folder: String, _is_large: bool) -> void:
	var recipes := Recipes.new()
	var file := FileAccess.open(folder.path_join("stood.lines"), FileAccess.WRITE)
	for name in recipes.names():
		_say(file, name, recipes.rows(), recipes.built(name))
	var refusals := Refusals.new()
	var lines := FileAccess.get_file_as_string("res://game/recordings/scene-recipes/stood.cases").split("\n", false)
	for line in lines:
		var case: Dictionary = JSON.parse_string(line)
		refusals.call("_put_down", case)
		var built := SceneRecipeRuntime.load_recipe(recipes.rows(), Refusals.ASKED, PackedStringArray())
		_say(file, str(case["name"]), recipes.rows(), built)
	DirAccess.remove_absolute(Refusals.ASKED)
	file.close()


func _say(file: FileAccess, name: String, rows: EventCatalogue, built: Dictionary) -> void:
	var data: Dictionary = built["data"]
	var setup: Dictionary = data["setup"]
	var day := int(str(setup["day"]).to_float())
	var said := _of(rows, built, setup, day, data.get("kind", "city") == "escape")
	for quantity: String in said:
		file.store_line("%s\t%s\t%s" % [name, quantity, said[quantity]])


func _of(rows: EventCatalogue, built: Dictionary, setup: Dictionary, day: int, is_escape: bool) -> Dictionary:
	var run := RunState.new()
	run.start_run(RUN_SEED)
	run.header().set_day(day)
	var map: CityMap = built["map"]
	var spec := DaySpec.for_section(DaySpec.Section.CITY, RunConfig.FINALE_LENGTH_SECONDS) if is_escape \
			else DaySpec.for_day(day)
	var made := SceneWorld.over(map, day, spec)
	var fronts := {}
	for entry: Dictionary in setup.get("posters", []):
		# A sheet at a named place is one of the files' none; a changed recipe's names nothing.
		if not entry["at"] is Array:
			continue
		var at: Array = entry["at"]
		fronts[map.world_to_tile(Vector2(_number(at[0]), _number(at[1])))] = true
	made.posters.fronts_are(fronts)
	var runtime := SceneRecipeRuntime.new()
	runtime.configure(rows, built, RunConfig.parse(PackedStringArray(["--recipe", "test.json"]), "", true), run)
	# The crowd is a stand-in, which puts nobody down and so answers to no number of walkers.
	setup.erase("background")
	var errors := runtime.install(made.world, spec)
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
		"column": _write._list(_trucks(made.events), _plain),
	}
	runtime.free()
	made.free_all()
	return said


func _number(value: Variant) -> float:
	return str(value).to_float()


func _segment(segment: StreetNetwork.Segment) -> String:
	return _write._street(segment.key())


## The column's front truck, where it stands and which way its way goes (1 south, -1 north); nothing without one.
func _trucks(events: FakeEventManager) -> Array[String]:
	for truck: EventInstance in events.instances():
		var way: PackedVector2Array = truck.get("_path")
		if truck.row_id() == "military_convoy" and way.size() > 1:
			return [_write._place(truck.global_position), _write._bits(signf(way[1].y - way[0].y))]
	return []


func _plain(said: String) -> String:
	return said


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
