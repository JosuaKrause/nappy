extends RefCounted
## **Which of its seven fronts (`PublicFront`) each public building of 22 cities wears**, and which of them one sees
## from where a run may start (`--spawn`). Not a suite: it prints. Run by name:
##
##     tools/test.sh probes/public_fronts.gd | grep '^PF '
##
## For each city the fronts by their count, how many of the nearest pairs are alike, and for each start the fronts whose
## door is on the screen there with its place from her.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const CITIES: Array[int] = [1, 4, 77, 555, 4242, 90210, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18]
const STARTS: Array[String] = ["public:0", "public:1"]

func run(t: TestRunner) -> void:
	for seed_value in CITIES:
		var city := RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, RunCity.started_run(2), CityGenerator.generate(seed_value, Lattices.game()))
		var count: Dictionary[String, int] = {}
		var civic := 0
		var worn: Dictionary[Building, String] = {}
		for building in city.buildings():
			var look := _look(building)
			if building.district() == GameEnums.BlockPurpose.CIVIC and not building.is_power_station():
				civic += 1
			if look != "":
				worn[building] = look
				count[look] = count.get(look, 0) + 1
		var alike := 0
		for one in worn:
			for other in worn:
				if one != other and worn[one] == worn[other] and one.lot_rect().grow(1).intersects(other.lot_rect()):
					alike += 1
		print("PF city %d: %s, touching and alike %d, %d public buildings in all" % [seed_value, count, alike / 2, civic])
		for start in STARTS:
			var at := DevRig.for_spawn_target(start, city.map(), null, null, null, null, null)
			for building in worn:
				var door := building.way_in_local_point(0.0) + building.global_position - at
				if absf(door.x) < 420.0 and door.y > -240.0 and door.y < 260.0:
					print("PF   --seed %d --spawn %s: %s at %s, %s" % [seed_value, start, worn[building], door.round(), _parts(building)])
		t.remove_child(city)
		city.free()

static func _look(building: Building) -> String:
	var names := _parts(building)
	for sign_of: String in ["entrance_vase", "entrance_framed", "entrance_face", "gargoyle_west", "gargoyle_east", "head_visor", "lion"]:
		if sign_of in names:
			return sign_of
	for name in names:
		if name.begins_with("over_portico"):
			return "portico alone, " + name
	if "portico" in names:
		return "portico"
	return ""

static func _parts(building: Building) -> Array[String]:
	var names: Array[String] = []
	if building.is_power_station() or building.is_a_front_yard() or building.district() != GameEnums.BlockPurpose.CIVIC:
		return names
	building.facade()
	for laid in building.front().laid():
		var name := String(laid.part().picture()).get_file()
		if name not in names and not name.begins_with("window") and name not in ["bricks", "edge", "pipe", "pipe_on"]:
			names.append(name)
	return names
