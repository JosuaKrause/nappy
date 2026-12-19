extends RefCounted
## Measurement probe (never committed): gen and route-tree time on the same three seeds, any commit.

func run(t: TestRunner) -> void:
	var rt: GDScript = load("res://src/routes/route_tree.gd")
	var nargs := 0
	for m: Dictionary in rt.get_script_method_list():
		if m.name == "for_day":
			nargs = (m.args as Array).size()
	var gen_us := 0
	var tree_us := 0
	var trees := 0
	var size := Vector2.ZERO
	for i in 3:
		var seed_value := 90210 + i * 31
		var t0 := Time.get_ticks_usec()
		var map := CityGenerator.generate(seed_value)
		gen_us += Time.get_ticks_usec() - t0
		size = map.world_size()
		for day: int in [2, 9]:
			var state := CityState.new()
			var plans: Dictionary = map.call("plans_by_block") if map.has_method("plans_by_block") else map.get("block_plans")
			state.begin_day(plans, day)
			map.repaint(state)
			t0 = Time.get_ticks_usec()
			if nargs == 3:
				rt.call("for_day", map, day, null)
			else:
				rt.call("for_day", map, day)
			tree_us += Time.get_ticks_usec() - t0
			trees += 1
	print("BISECT size=%s gen_ms=%.0f tree_ms=%.0f" % [size, gen_us / 3000.0, tree_us / float(trees) / 1000.0])
	t.check(true, "bisect probe ran")
