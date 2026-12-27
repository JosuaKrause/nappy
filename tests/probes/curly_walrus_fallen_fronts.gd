extends RefCounted
## **Where house fronts fall over cities by days**: how many streets have a wall that could fall into them, by the side of the house, how
## many fall there, how many streets a front was drawn for and none could lie in, whether the same streets are shut whole as with a
## heap in the middle of the street and no house, and how long the houses take to say it. Not a suite.
##
## `ESCAPE=1` asks the same of each city's escape as well.
##
##     CITIES=10 DAYS=4,9,13 tools/test.sh probes/curly_walrus_fallen_fronts.gd

func run(t: TestRunner) -> void:
	for named in OS.get_environment("DAYS").split(","):
		var day := int(named)
		var could: Array[int] = [0, 0, 0, 0]
		var fell: Array[int] = [0, 0, 0, 0]
		var streets := Vector2i.ZERO
		var drawn := 0
		var no_house := 0
		var floors: Dictionary[int, int] = {}
		var twice := 0
		var shut_otherwise := 0
		var slowest := 0.0
		for i in int(OS.get_environment("CITIES")):
			var the_day := PlacementProbeDay.prepared(day, i, "fallen_fronts", t, false)
			var map := the_day.map
			var asked := Time.get_ticks_usec()
			var falls := the_day.city.fronts().falls()
			slowest = maxf(slowest, (Time.get_ticks_usec() - asked) / 1000.0)
			for segment in map.street_network().segments():
				if not map.has_street(segment.key()):
					continue
				streets += Vector2i(1, 0) if segment.horizontal else Vector2i(0, 1)
				var sides: Dictionary[int, bool] = {}
				for fall in falls.on(segment.key(), 0):
					sides[fall.side()] = true
				for side in sides:
					could[side] += 1
			var before := drawn
			var with_houses := _shut(map, the_day.seals())
			var houses: Dictionary[Rect2i, bool] = {}
			for seal in the_day.seals():
				if seal.row().look().picture() == EventDef.Look.COLLAPSED_FRONTAGE:
					drawn += 1
			no_house += drawn - before - the_day.falls().fallen().size()
			for fall in the_day.falls().fallen():
				fell[fall.side()] += 1
				floors[fall.floors()] = floors.get(fall.floors(), 0) + 1
				twice += 1 if houses.has(fall.lot_of_the_house()) else 0
				houses[fall.lot_of_the_house()] = true
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("%s seals:%d:%d" % ["fallen_fronts", i, day])
			var without := _shut(map, SealPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day), the_day.tree(), rng, the_day.boundary(), null,
					null, the_day.door_plans(), the_day.wall_plans(), the_day.city.fronts().upper_windows(), the_day.city.fronts().house_doors()))
			for key in without:
				if not with_houses.has(key):
					shut_otherwise += 1
			for key in with_houses:
				if not without.has(key):
					shut_otherwise += 1
			the_day.city.queue_free()
			await t.get_tree().process_frame
		print("FALLS day %d: streets across %d, up %d; streets with a wall that could fall n/s/w/e %s; fell %s; heaps %d, %d before no house, %d a second wall of one house; %d streets shut in one plan alone; slowest %.1f ms; floors %s"
				% [day, streets.x, streets.y, could, fell, drawn, no_house, twice, shut_otherwise, slowest, floors])
	if OS.has_environment("ESCAPE"):
		await _ask_the_escape(t)
	t.check(true, "ran")

func _ask_the_escape(t: TestRunner) -> void:
	var fell: Array[int] = [0, 0, 0, 0]
	var floors: Dictionary[int, int] = {}
	var heaps := 0
	var shut_otherwise := 0
	for i in int(OS.get_environment("CITIES")):
		var the_day := PlacementProbeDay.prepared(Tuning.RUN_LENGTH_DAYS, i, "fallen_fronts", t, false)
		var map := the_day.map
		map.clear_day_holds()
		var walk := FinalePlanner.route(map)
		var falls := the_day.city.fronts().falls()
		var shut: Array[Dictionary] = []
		for with_houses: bool in [true, false]:
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("fallen_fronts escape:%d" % i)
			var plans := DayPlanner.plan_the_escape_city(Shipped.rows(), map, walk, rng, DaySpec.for_section(DaySpec.Section.CITY, RunConfig.FINALE_LENGTH_SECONDS), GamePlanBuilder.over(map),
					false, null, falls if with_houses else null)
			shut.append(_shut(map, plans))
			if with_houses:
				heaps += plans.filter(func(plan: EventPlan) -> bool: return plan.row().look().picture() == EventDef.Look.COLLAPSED_FRONTAGE).size()
		for fall in falls.fallen():
			fell[fall.side()] += 1
			floors[fall.floors()] = floors.get(fall.floors(), 0) + 1
		for key: Vector3i in shut[0]:
			shut_otherwise += 0 if shut[1].has(key) else 1
		for key: Vector3i in shut[1]:
			shut_otherwise += 0 if shut[0].has(key) else 1
		the_day.city.queue_free()
		await t.get_tree().process_frame
	print("FALLS escape: fell n/s/w/e %s; heaps %d; %d streets shut in one plan alone; floors %s" % [fell, heaps, shut_otherwise, floors])

## The streets a seal that takes the whole street stands in.
func _shut(map: CityMap, seals: Array[EventPlan]) -> Dictionary[Vector3i, bool]:
	var found: Dictionary[Vector3i, bool] = {}
	for seal in seals:
		for segment in map.street_network().segments():
			if segment.tile_rect().has_point(map.world_to_tile(seal.placed_at())):
				found[segment.key()] = true
	return found
