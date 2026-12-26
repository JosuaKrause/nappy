extends RefCounted
## Probe a4 (feathery-hawk, the amended plan): **what a bigger city costs once it is built and its
## day is laid out.** For `A_SEEDS` cities (3) of the placement probes' family and the days of
## `DAYS`, the day is planned and the city scene built as the placement probes do it
## (`PlacementProbeDay`), and it prints:
##
## - the nodes under the built city, and for the first city the classes that make up most of them;
## - what stands for the day before the dawn (the roadblocks and the wall's bodies), what the dawn
##   places, the same for every hundred streets, and how much of it is within the events' stream
##   radius of her door (`Tuning.EVENT_STREAM_RADIUS`), which is what is alive at once;
## - how long the city and its day take to build and the dawn to place, in ms.
##
## The city's size and parks come from the scratch patch (`A_COLS`, `A_ROWS`, `A_PARKS`), and
## `H_BLOCK` makes the game's own lattice the earlier probes' (the patch again). Prints, asserts
## nothing.
##     H_BLOCK=10 A_COLS=13 A_ROWS=13 tools/test.sh probes/a4_built_city.gd

const H1 := preload("res://tests/probes/h1_ways_in.gd")
const A1 := preload("res://tests/probes/a1_city_census.gd")
const DAYS: Array[int] = [2, 6, 10, 13]

static var SEEDS := 3 if OS.get_environment("A_SEEDS") == "" else OS.get_environment("A_SEEDS").to_int()

static func _count(node: Node, classes: Dictionary) -> int:
	var total := 1
	var name := node.get_class()
	var script: Script = node.get_script()
	if script != null and script.get_global_name() != &"":
		name = String(script.get_global_name())
	classes[name] = int(classes.get(name, 0)) + 1
	for child in node.get_children():
		total += _count(child, classes)
	return total

func run(t: TestRunner) -> void:
	# The city's size and the parks' option are put back, so that the run leaves the game's settings as it found them.
	var blocks_before := Tuning.CITY_BLOCKS
	var parks_before := OS.get_environment("A_PARKS")
	for config in A1.configs():
		A1.use(config)
		_run_one(t)
	Tuning.CITY_BLOCKS = blocks_before
	OS.set_environment("A_PARKS", parks_before)
	t.check(true, "printed")

func _run_one(t: TestRunner) -> void:
	var n := {}
	var shown := false
	for i in SEEDS:
		for day in DAYS:
			var t0 := Time.get_ticks_msec()
			var the_day := PlacementProbeDay.prepared(day, i, "a4", t, true)
			var t1 := Time.get_ticks_msec()
			var classes := {}
			var nodes := _count(the_day.city, classes)
			var standing := the_day.standing().size()
			var t2 := Time.get_ticks_msec()
			var placed := the_day.placements()
			var t3 := Time.get_ticks_msec()
			var streets := the_day.map.street_segments().size()
			var door := the_day.map.doorstep_world_position()
			var near := 0
			for plan in placed:
				if plan.is_placed() and plan.placed_at().distance_to(door) <= Tuning.EVENT_STREAM_RADIUS:
					near += 1
			A1._add(n, "the city and its day built, ms", t1 - t0)
			A1._add(n, "the dawn placed, ms", t3 - t2)
			A1._add(n, "nodes under the built city", nodes)
			A1._add(n, "roadblock and wall bodies standing before the dawn", standing)
			A1._add(n, "what the dawn holds once it has placed", placed.size())
			A1._add(n, "the same for every hundred streets", placed.size() * 100 / streets)
			A1._add(n, "of it within the stream radius of her door", near)
			A1._add(n, "streets the city has", streets)
			if not shown:
				shown = true
				var names := classes.keys()
				names.sort_custom(func(a: String, b: String) -> bool: return int(classes[a]) > int(classes[b]))
				var parts: Array[String] = []
				for name: String in names.slice(0, 14):
					parts.append("%s %d" % [name, classes[name]])
				print("A4 the first city's nodes by class: %s" % ", ".join(parts))
			the_day.city.free()
	print("A4 block %d, city %s blocks, parks option '%s', %d cities, days %s" % [Lattices.game().block(),
			Tuning.CITY_BLOCKS, OS.get_environment("A_PARKS"), SEEDS, DAYS])
	var keys := n.keys()
	keys.sort()
	for key: String in keys:
		print("A4 %s: %s" % [key, H1._stats(n[key])])
	print("A4 ==")
