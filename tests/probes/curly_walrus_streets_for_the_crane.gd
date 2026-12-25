extends RefCounted
## Measurement for the crane that shuts a street: where the modelled one, which takes a street running across from wall to wall
## and nearly from barrier to barrier, has room. For each of `CITIES` cities (3) from the `FROM`th on it goes over every street that
## `RoadClosure.takes_a_crane()`, and over the streets that `DAYS` (with commas) close, and says how many have no opening
## between their barriers, no street tree and no fixture's foot in the crane's ground (`GROUND`), and both; and how many of the
## cities have a crane on one of the days of act I. Not a suite.
##
##     CITIES=30 tools/test.sh probes/curly_walrus_streets_for_the_crane.gd

## The crane's ground from the middle of its street, as `things.json` of its evidence folder gives it.
const GROUND := Rect2(-123.0, -115.0, 242.0, 230.0)

func run(t: TestRunner) -> void:
	var cities := maxi(1, int(OS.get_environment("CITIES"))) if OS.has_environment("CITIES") else 3
	var from := int(OS.get_environment("FROM"))
	var days := (OS.get_environment("DAYS") if OS.has_environment("DAYS") else "1,2,3,4").split(",")
	var sums: Dictionary[String, int] = {}
	for i in range(from, from + cities):
		var met_in_act_one := false
		for named in days:
			var day := PlacementProbeDay.prepared(int(named), i, "streets for the crane", t, true)
			if named == days[0]:
				for street in day.map.street_network().segments():
					if day.map.has_street(street.key()) and RoadClosure.takes_a_crane(day.map, street):
						_count(day.map, RoadClosure.new(RoadClosure.Kind.CRANE, street), "of all", sums)
			for closure in day.closures():
				if closure is ParkClosure or closure.barrier_runs_across():
					continue
				var street := day.map.street_network().by_key(closure.street_key())
				_add(sums, "closed streets running across")
				if closure.kind() == RoadClosure.Kind.CRANE:
					met_in_act_one = met_in_act_one or Tuning.act_for_day(int(named)) == 1
					_count(day.map, closure, "cranes now", sums)
				elif RoadClosure.takes_a_crane(day.map, street):
					_count(day.map, closure, "closed, may take one", sums)
			day.city.free()
		if met_in_act_one:
			_add(sums, "cities with a crane in act I")
	sums.sort()
	for one in sums:
		print("CRANE %s: %d" % [one, sums[one]])
	t.check(true, "ran")

func _count(map: CityMap, closure: RoadClosure, which: String, sums: Dictionary[String, int]) -> void:
	var mouths := closure.mouth_centres(map)
	var middle := closure.cause_centre(map)
	var ground := Rect2(GROUND.position + middle, GROUND.size)
	var opens := closure.tiles(map).any(func(tile: Vector2i) -> bool:
		return closure.opens_beside(tile, map))
	var tree := map.fixtures().has_a_pit_under(ground)
	var piece := StandingPiece.new(ground.get_center(), GroundShape.rect(ground.size * 0.5), Vector2.RIGHT, map.grid())
	var foot := map.fixtures().has_a_foot_under([piece] as Array[StandingPiece])
	_add(sums, which)
	_add(sums, "%s, %d px from barrier to barrier" % [which, roundi(mouths[1].x - mouths[0].x)])
	for said: Array in [["an opening", opens], ["a tree", tree], ["a fixture's foot", foot], ["paved", closure.is_a_precinct(map)],
			["ROOM", not (opens or tree or foot)], ["room but for trees", not (opens or foot)], ["room but for an opening", not (tree or foot)]]:
		if said[1]:
			_add(sums, "%s, %s" % [which, said[0]])

func _add(sums: Dictionary[String, int], one: String) -> void:
	sums[one] = int(sums.get(one, 0)) + 1
