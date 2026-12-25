extends RefCounted
## **Whether the unmarked van still comes up with her when she turns at its badge**: how often the van that comes for
## her (`EventCatalogue.escape_van()`) stops for her while she walks away from it, or runs. A probe, run by name after a
## change of her pace, of the van's or of where it is sent:
##
##     tools/test.sh probes/coral_rabbit_van_follows.gd      (prints VAN lines)
##
## On the sidewalks of two real cities, every `CITY_STRIDE`th sidewalk tile and each way her street runs, the real
## `EventDirector` is owed the van and sites it as in a walk with her walking toward it. The van is then made with the man
## it lets out and driven down the leg it was given, on past its end by 3000 px, for up to 20 s, with her turned round and
## walking or running from it, in a view of `Tuning.VIEW_HALF_EXTENT` round her. It has stopped for her once it owes its
## man. A line gives how many were sent, how many stopped, the seconds to the stop (least, middle, most), and how many
## never did or saw her off the map first. The badge's own second is not played.

const Director := preload("res://tests/test_event_director.gd")
const MapCache := preload("res://tests/city_map_cache.gd")
const STEP := 1.0 / 60.0
## Seconds the van is driven: a leg is a few hundred pixels at its pace.
const DRIVEN := 20.0

## The run seeds of the real cities swept, and how many sidewalk tiles apart the places are.
const CITY_SEEDS: Array[int] = [4242, 1]
const CITY_STRIDE := 151

func run(t: TestRunner) -> void:
	for seed_value: int in CITY_SEEDS:
		_print_city(t, seed_value)
	t.check(true, "the probe ran")

## Every van sent in the city of `seed_value`, told apart by whether her street runs up or across and by her pace.
func _print_city(t: TestRunner, seed_value: int) -> void:
	var map := MapCache.of(seed_value)
	var van := Shipped.rows().escape_van()
	var man := Shipped.rows().man_out_of(van, DaySpec.for_day(10))
	var tally := {}
	var index := 0
	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			var tile := Vector2i(x, y)
			if map.tile_at(tile) != GameEnums.TileType.SIDEWALK:
				continue
			index += 1
			if index % CITY_STRIDE != 0:
				continue
			var offsets := map.corridor_offsets(tile)
			var in_box := offsets.x >= 0 and offsets.y >= 0
			var runs := map.street_runs_along(tile)
			var edge_margin := 12
			if tile.x < edge_margin or tile.y < edge_margin or tile.x > map.size_in_tiles().x - edge_margin \
					or tile.y > map.size_in_tiles().y - edge_margin:
				continue
			var headings: Array[Vector2] = []
			if runs == Vector2i.ZERO:
				if not in_box:
					continue
				headings = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
			else:
				headings = [Vector2(runs), -Vector2(runs)]
			var her := map.tile_to_world(tile)
			for heading: Vector2 in headings:
				var kind := "up or down" if heading.x == 0.0 else "across"
				var director := EventDirector.new(Shipped.rows(), map)
				director.use_way_on(Director.FakeWayOn.new())
				director.force("abduction", 1.0)
				var rng := RandomNumberGenerator.new()
				rng.seed = 1
				director.start_day(Director.DAY, FakeWalkEvents.new().set_plans(Director._no_plans()), rng,
						DaySpec.DirectorSends.THE_DAYS_ROWS)
				var due := director.due(10.0, her, heading * Tuning.WALK_SPEED)
				if due.size() < 2:
					continue
				for speed: float in [Tuning.WALK_SPEED, Tuning.RUN_SPEED]:
					var key := "%s, %s away" % [kind, "walking" if speed == Tuning.WALK_SPEED else "running"]
					if not tally.has(key):
						tally[key] = {"n": 0, "stops": 0, "never": 0, "off": 0, "took": []}
					var result := _drive(t, map, van, man, due[1] as PackedVector2Array, her, speed)
					tally[key]["n"] += 1
					if float(result[1]) < INF:
						tally[key]["stops"] += 1
						(tally[key]["took"] as Array).append(float(result[1]))
					else:
						tally[key][result[0]] += 1
	for key: String in tally:
		var c: Dictionary = tally[key]
		print("VAN %d %s: %d sent, %d stop for her (seconds to it: %s), %d never, %d she off the map" % [seed_value, key, c["n"],
				c["stops"], _spread(c["took"]), c["never"], c["off"]])

static func _spread(took: Array) -> String:
	took.sort()
	return "none" if took.is_empty() else "%.1f / %.1f / %.1f" % [took[0], took[took.size() / 2], took.back()]

## `[how it ended, the seconds to its stop]`: "stops", "never" or "off" the map, and `INF` where it did not stop.
func _drive(t: TestRunner, map: CityMap, def: EventDef, man: EventDef, path: PackedVector2Array,
		her_start: Vector2, speed: float) -> Array:
	var where := WhereSheIs.nowhere()
	var instance := EventInstance.new()
	var going := (path[path.size() - 1] - path[0]).normalized()
	path = path.duplicate()
	path[path.size() - 1] += going * 3000.0
	instance.setup(def, path[0], path, going,
			EventSurroundings.new().reading(Shipped.rows()).hearing(where).on(map))
	t.add_child(instance)
	instance.set_process(false)
	instance.lets_out_as(man)
	var view := VisibleView.new()
	var her := her_start
	var result := ["never", INF]
	for i in int(DRIVEN / STEP):
		her += going * speed * STEP
		if not map.in_bounds(map.world_to_tile(her)):
			result[0] = "off"
			break
		view.look(Rect2(her - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0), null)
		where.tell(her, Vector2.INF, view)
		instance.step(STEP)
		if not instance.is_waiting():
			result = ["stops", i * STEP]
			break
		if instance.is_gone():
			break
	instance.free()
	return result
