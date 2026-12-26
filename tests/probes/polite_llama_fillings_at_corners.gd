extends RefCounted
## **How many things that fill a sidewalk stand past their house's corner**, over cities by days, each day planned as the game
## plans it (`PlacementProbeDay`, its tutorial route included): for each filling, the single ones and the seals that shut a
## street apart, on a street running across the screen and up it, at its low end (left, or the top of the screen) and its
## high one. "On the ground" is the body's rectangle past the junction box's edge, "drawn" is that or what is drawn of it
## (`SidewalkFilling.reach_along_its_street()`), and `most` is the furthest one in px. `PLACED` lines are how many of each
## row the days hold (the seal bodies over a street tree's pit among them), `TOTAL` everything the days hold, `DAY` what each day holds of each filling, and `AT` the places of
## the tables past a corner.
##
## A measurement, not a suite. `SEALS_ONLY=1` leaves the dawn's draw out, for the seals and their streets alone. `CITIES` is how many, `FROM` the first and `DAYS` the days:
##
##     DAYS=1,2,3 CITIES=20 FROM=0 tools/test.sh probes/polite_llama_fillings_at_corners.gd

var _past := {}
var _placed := {}
var _days := 0
var _total := 0

func run(t: TestRunner) -> void:
	var first := int(OS.get_environment("FROM"))
	for named in OS.get_environment("DAYS").split(","):
		for i in range(first, first + int(OS.get_environment("CITIES"))):
			var day := int(named)
			var the_day := PlacementProbeDay.prepared(day, i, "polite_llama", t, true)
			var shut := the_day.seals()
			var dawn: Array[EventPlan] = []
			if OS.get_environment("SEALS_ONLY") == "":
				dawn = the_day.placements()
			for plan in dawn:
				_take(the_day.map, plan, "single", day, i)
			for plan in shut:
				_take(the_day.map, plan, "seal", day, i)
			var held := {}
			for plan in dawn + shut:
				var fills := plan.row().body().fills_as()
				if fills != &"":
					held[String(fills)] = int(held.get(String(fills), 0)) + 1
			print("DAY %d city %d things %d seals %d streets %d %s" % [day, i, dawn.size() + shut.size(), shut.size(),
					_streets_with(the_day.map, shut), JSON.stringify(held)])
			_days += 1
			_total += dawn.size() + shut.size()
			the_day.city.free()
	var keys := _past.keys()
	keys.sort()
	for key: String in keys:
		var counts: Array = _past[key]
		print("PAST %s ground %d drawn %d most %.1f %.1f" % [key, counts[0], counts[1], counts[2], counts[3]])
	var rows := _placed.keys()
	rows.sort()
	for row: String in rows:
		print("PLACED %s %d" % [row, _placed[row]])
	print("TOTAL days %d things %d" % [_days, _total])
	t.check(_days > 0, "ran")

## How many streets hold a body of `shut`; one in a junction, an alley or a square is on none.
func _streets_with(map: CityMap, shut: Array[EventPlan]) -> int:
	var found := {}
	for plan in shut:
		var tile := map.world_to_tile(plan.placed_at())
		var offsets := map.corridor_offsets(tile)
		if (offsets.x >= 0) == (offsets.y >= 0):
			continue
		var at := map.tile_to_world(tile)
		found["%s %d %d" % [offsets.x >= 0, map.lattice().up().index_at_px(at.x),
				map.lattice().across().index_at_px(at.y)]] = true
	return found.size()

func _take(map: CityMap, plan: EventPlan, how: String, day: int, city: int) -> void:
	var fills := plan.row().body().fills_as()
	if fills == &"":
		return
	var row := "%s %s" % [plan.row_id(), how]
	_placed[row] = int(_placed.get(row, 0)) + 1
	var stance := BodyStance.of_plan(map, plan)
	var offsets := map.corridor_offsets(map.world_to_tile(stance.center()))
	if (offsets.x >= 0) == (offsets.y >= 0):
		var where := "%s %s" % [row, "in-a-junction" if offsets.x >= 0 else "off-street"]
		_placed[where] = int(_placed.get(where, 0)) + 1
		return
	var vertical := offsets.x >= 0
	var crossing := map.lattice().cross_streets(vertical)
	var into := crossing.into_px(stance.center().y if vertical else stance.center().x)
	var room: Array[float] = [into - crossing.width_px(), crossing.period_px() - into]
	if how == "seal" and map.fixtures().has_a_pit_under(plan.shut_ground().box()):
		var pits := "%s %s" % [row, "over-a-tree-pit"]
		_placed[pits] = int(_placed.get(pits, 0)) + 1
	var filling := SidewalkFilling.of(fills)
	var half := filling.half_extents(vertical, 0.0).x
	var reach := filling.reach_along_its_street(vertical)
	for end in 2:
		var ground := half - room[end]
		var drawn := (reach.x if end == 0 else reach.y) - room[end]
		var end_name := "low" if end == 0 else "high"
		var key := "%s %s %s" % [row, "up" if vertical else "across", end_name]
		var counts: Array = _past.get(key, [0, 0, 0.0, 0.0])
		if ground > 0.01:
			counts[0] += 1
			counts[2] = maxf(counts[2], ground)
		if drawn > 0.01:
			counts[1] += 1
			counts[3] = maxf(counts[3], drawn)
			if fills == &"restaurant":
				print("AT day %d city %d %s tile %s %s %s past %.1f %.1f" % [day, city, how,
						map.world_to_tile(stance.center()), "up" if vertical else "across", end_name, ground, drawn])
		_past[key] = counts
