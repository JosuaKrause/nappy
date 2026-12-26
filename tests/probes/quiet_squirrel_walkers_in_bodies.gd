extends RefCounted
## Walkers standing inside a body's tile on seed 67, days 2 and 7, at the precinct column x=24
## (quiet-squirrel). Printed, not asserted; not a suite, run by name:
##
##     tools/test.sh probes/quiet_squirrel_walkers_in_bodies.gd
##
## Boots each day the way `main.gd` does (as `m219_precinct_pile.gd` does), puts the crowd's focus
## on (24,156), and for two minutes counts walker-frames whose tile is in the day's body record
## (`CityMap.is_obstructed`). Each stay inside a body is one episode: the frame a walker entered,
## whether it stood on a free tile the frame before (it walked in), was not in the crowd the frame
## before (it was placed or recycled in), or stood on an obstructed tile already (a body appeared
## under it), and how many frames it stayed. A walker still inside at the end is an episode with
## no end. At dawn the bodies there are a `burst_water_main` across all six precinct lanes
## (x=24, y=154..159) on day 2, and a `car_accident` in lanes 2-3 ((24,156), (24,157)) on day 7.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STEP := 1.0 / 60.0
const SECONDS := 120.0

func run(t: TestRunner) -> void:
	for day: int in [2, 7]:
		var seed_value := 67
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var run := RunCity.started_run(seed_value)
		var city: City = RunCity.new_city(CITY_SCENE)
		run.header().set_day(day)
		t.add_child(city)
		RunCity.build(city, run, map)
		run.attempt_spend().block_arcs().begin_day(map.plans_by_block(), day)
		city.start_day(run.attempt_spend().block_arcs(), day, run.calendar().day_rng(day,
				"closures"))
		var doorstep := map.doorstep_world_position()
		RunCity.events(city).start_day(DaySpec.for_day(day), run.calendar().day_rng(),
				run.attempt_spend().consumed_one_shots(), doorstep)
		var at := map.tile_to_world(Vector2i(24, 156))
		RunCity.events(city).stream_around(at)
		RunCity.crowd(city).start_day(day, run.calendar().day_rng(day, "crowd"), at)
		RunCity.crowd(city).set_gates(city.streets().region_plan().gate_states())
		RunCity.crowd(city).use_focus(FakeCrowdFocus.new(at))
		var prev := {}
		var open := {}
		var inside_frames := 0
		var episodes: Array[String] = []
		for frame in int(SECONDS / STEP):
			RunCity.crowd(city).step(STEP)
			var now := {}
			for agent in RunCity.crowd(city).agents():
				if agent.lane().kind() != CrowdAgent.Kind.WALKER:
					continue
				var tile := map.world_to_tile(agent.position)
				var id := agent.get_instance_id()
				var inside := map.is_obstructed(tile)
				now[id] = [agent.position, inside]
				if not inside:
					if open.has(id):
						episodes.append("%s left after %d frames" % [open[id][0], frame - open[id][1]])
						open.erase(id)
					continue
				inside_frames += 1
				if open.has(id):
					continue
				var how := "was not in the crowd the frame before (placed or recycled in)"
				if prev.has(id):
					var was: Array = prev[id]
					how = "bodies appeared under it" if was[1] else "walked in from %s" % was[0]
				open[id] = ["f%d id%d tile %s pos %s: %s" % [frame, id, tile, agent.position, how], frame]
			# an agent that left the crowd while inside ends its episode too
			for id: int in open.keys():
				if not now.has(id):
					episodes.append("%s left the crowd after %d frames" % [open[id][0], frame - open[id][1]])
					open.erase(id)
			prev = now
		for id: int in open.keys():
			episodes.append("%s still inside at the end (%d frames)" % [open[id][0], int(SECONDS / STEP) - open[id][1]])
		print("quiet-squirrel seed %d day %d: inside walker-frames %d, episodes %d"
				% [seed_value, day, inside_frames, episodes.size()])
		for line: String in episodes.slice(0, 40):
			print("  ", line)
		city.free()
	t.check(true, "quiet_squirrel_walkers_in_bodies probe ran")
