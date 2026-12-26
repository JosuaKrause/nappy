extends RefCounted
## **How deep the houses of a city are**, printed: the rows of roof of every home, shop and courtyard building but
## hers, over a number of cities on the game's sizes. A roof of three rows is a house 5.5 m deep, a room and a hallway.
##
##     CITY_SEEDS=10 tools/test.sh probes/downy_bunny_house_depths.gd

const CITY_SCENE := preload("res://scenes/world/city.tscn")

func run(t: TestRunner) -> void:
	var seeds := 10
	if OS.get_environment("CITY_SEEDS") != "":
		seeds = int(OS.get_environment("CITY_SEEDS"))
	var by_roof := {}
	var by_lot := {}
	var houses := 0
	for i in seeds:
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, RunCity.started_run(7), CityGenerator.generate(4400 + 31 * i, Lattices.game()))
		for building: Building in city.buildings():
			if building.is_on_home_block() or building.district() not in [GameEnums.BlockPurpose.RESIDENTIAL,
					GameEnums.BlockPurpose.COMMERCIAL, GameEnums.BlockPurpose.COURTYARD]:
				continue
			houses += 1
			by_roof[building.roof_tiles()] = int(by_roof.get(building.roof_tiles(), 0)) + 1
			var rows := building.roof_tiles() + building.wall_tiles()
			by_lot[rows] = int(by_lot.get(rows, 0)) + 1
		city.free()
	by_roof.sort()
	by_lot.sort()
	print("HOUSE_DEPTHS cities %d houses %d by rows of roof %s by rows of lot %s" % [seeds, houses, by_roof, by_lot])
	t.check(true, "printed")
