extends RefCounted
## What the crowd's walkers do at the main road's crossings, by what the light for people on foot shows: how many step
## onto its road while the figure is green and while it is red, and how many of those on red step out in the amber,
## when the main road's cars still stand. Not a suite: it prints. Some of the crowd wait for the light and the others go
## over on red in a gap between the cars (`docs/CITY.md`, "The crowd"), so this measures how often somebody is seen doing so.
##
##     tools/test.sh probes/spotted_moose_walkers_at_the_lights.gd

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STEP := 1.0 / 30.0
const SECONDS := 180.0

func run(t: TestRunner) -> void:
	for seed_value: int in [4242, 90210]:
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, RunCity.started_run(seed_value), map)
		var signals := city.traffic_signals()
		var junction := Vector2i(map.main_road_corridor(), 5)
		var box := map.grid().rect_of(map.lattice().box_rect(junction))
		var crowd := RunCity.crowd(city)
		crowd.start_day(1, RandomNumberGenerator.new(), box.get_center())
		crowd.use_focus(FakeCrowdFocus.new(box.get_center()))
		var road := map.lattice().streets(true).road_px()
		var on_the_road := {}
		var stepped := {"green": 0, "red, amber": 0, "red, cars go": 0}
		var seconds := {"green": 0.0, "red, amber": 0.0, "red, cars go": 0.0}
		for tick in int(SECONDS / STEP):
			crowd.step(STEP)
			for y in StreetNetwork.junction_count().y:
				var at := Vector2i(junction.x, y)
				var ground := map.grid().rect_of(map.lattice().box_rect(at))
				var over := Rect2(ground.get_center().x - road * 0.5, ground.position.y, road, ground.size.y)
				var shows := "green" if signals.walk_is_open(at) \
						else "red, amber" if signals.amber_for(at, false) else "red, cars go"
				if y == junction.y:
					seconds[shows] += STEP
				for agent: CrowdAgent in crowd.agents():
					if agent.lane().kind() != CrowdAgent.Kind.WALKER or agent.travelling_vertically():
						continue
					var key := [agent.get_instance_id(), y]
					if not over.has_point(agent.position):
						on_the_road.erase(key)
					elif not on_the_road.has(key):
						on_the_road[key] = true
						stepped[shows] += 1
		print("WALKERS seed %d, %d s: stepped onto the main road's road %s, seconds of each at one crossing %s"
				% [seed_value, int(SECONDS), stepped, seconds])
		city.free()
	t.check(true, "measured")
