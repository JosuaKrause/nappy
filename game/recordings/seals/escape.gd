extends "res://game/recordings/dawn/dawn_file.gd"
## **The seals of the last night of one city, as the day planner asks them** (`DayPlanner.plan_the_escape_city()`), a
## line a thing: what the seals are handed (the walk and the walls that can fall into each street) and what they answer
## (every seal, the fronts they let fall, and the number the stream draws next). The city is `facts`' recorded one of the
## same seed, held to its file, and the walk is the escape's own on it (`FinalePlanner.route()`). Numbers that are not
## whole are written by their bits.

const CITY_SCENE := preload("res://scenes/world/city.tscn")

## A city of the recorded dawns' small set, on the game's own sizes.
const SEED := 1000
## The stream the seals are asked with, by its name.
const DRAWS := "1000:escape:seals"
const CITY_FILE := "res://game/crates/facts/tests/old_game/dawns/city-%d.json"


## Writes the answer into `folder`, standing the city's houses under `tree`. False where the city is not the recorded one.
func write(tree: Node, folder: String) -> bool:
	var config := RunConfig.parse(PackedStringArray(), "", true)
	var lattice := StreetLattice.new(CitySizes.read({}), config.ground_rule())
	var rows := EventCatalogue.of_run(null, config.charger_timing(), lattice)
	var run := RunState.new()
	run.start_run(SEED)
	var map := CityGenerator.generate(run.header().run_seed(), lattice)
	if written(map, SEED) != FileAccess.get_file_as_string(CITY_FILE % SEED):
		printerr("escape.gd: FAULT: the city of seed %d is not the recorded one" % SEED)
		return false

	var host := Node.new()
	host.process_mode = Node.PROCESS_MODE_DISABLED
	tree.add_child(host)
	var city := CITY_SCENE.instantiate() as City
	city.equip(RunTrace.new(), AtlasLibrary.new(), FrameTiming.new())
	city.use_run(run)
	city.use_the_drawn_view(DrawnView.on(host))
	city.schedule_scenery(config.ground_mode() as SceneryGround.Mode, config.plays_the_recipe_scripted())
	city.leave_out(config.leaves_out_the_shadows())
	host.add_child(city)
	city.build(rows, map)

	map.clear_day_holds()
	var walk := FinalePlanner.route(map)
	var spec := DaySpec.for_section(DaySpec.Section.CITY, 60.0)
	var falls := city.fronts().falls()
	var lines: Array[String] = ["day %d" % spec.day_number(), "draws %s" % DRAWS]
	for segment in walk.open_streets:
		lines.append("street %s" % _words(segment.key()))
	for cell: Vector2i in walk.open_cells:
		lines.append("cell %d %d" % [cell.x, cell.y])
	for tile: Vector2i in walk.end_tiles():
		lines.append("end %d %d" % [tile.x, tile.y])
	lines.append("starts %s" % _words(walk.street_it_starts_in().key()))
	for key: Vector3i in falls._by_street:
		for fall: WallFall in falls._by_street[key]:
			lines.append("fall %s %s" % [_words(key), _wall(fall)])

	var rng := RandomNumberGenerator.new()
	rng.seed = DRAWS.hash()
	var none: Array[EventPlan] = []
	var seals := SealPlanner.plan_day(rows, map, spec, walk, rng, {}, null, null, none, none, null, null, null, falls)
	for plan in seals:
		var row := plan.row()
		var heap := str(row.body()._loops_as)
		var sides: Array[String] = []
		for side: int in row.look().guard_sides():
			sides.append(str(side))
		lines.append("seal %s %s [%s] %s %s %s %s %d" % [row.id(),
				str(EventDef.Pavement.find_key(row.sidewalk_lane())).replace("_", "").to_lower(), ",".join(sides),
				heap if heap != "" else "-", _pair(plan.placed_at()), _pair(plan.body_at()), _pair(plan.faces()),
				plan.walks().size()])
	for fall: WallFall in falls.fallen():
		lines.append("fallen %s" % _wall(fall))
	lines.append("next %d" % rng.randi())

	var file := FileAccess.open(folder.path_join("escape-%d.txt" % SEED), FileAccess.WRITE)
	file.store_string("".join(lines.map(func(line: String) -> String: return line + "\n")))
	file.close()
	host.free()
	return true


func _words(key: Vector3i) -> String:
	return "%d %d %d" % [key.x, key.y, key.z]


func _pair(at: Vector2) -> String:
	return "%s %s" % [_hex(at.x), _hex(at.y)]


## A number's bits without the quotes a file of JSON writes round them.
func _hex(value: float) -> String:
	return _bits(value).trim_prefix("\"").trim_suffix("\"")


func _wall(fall: WallFall) -> String:
	var lot := fall.lot_of_the_house()
	return "%d %d %d %d %s %s %d %d" % [lot.position.x, lot.position.y, lot.size.x, lot.size.y,
			WallFall.Wall.find_key(fall.side()), _pair(fall.middle()), fall.floors(), fall.bricks()]
