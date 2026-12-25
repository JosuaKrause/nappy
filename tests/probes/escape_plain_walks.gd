extends RefCounted
## **What the plain shortest legs of the escape's two chains would cross**, printed for each city scanned: `left`,
## `ahead`, `other` and `neither`, as `tests/finale_rig.gd` names them. It is how a city that shows one is found when a
## change to the generator takes the situation from the one the rig names. A city with a chain that has no walk to its
## exit is printed too, and counted.
##
##     CITY_FROM=1 CITY_SEEDS=60 tools/test.sh probes/escape_plain_walks.gd
##
## `CITY_BLOCK` and `CITY_HOUSE_ROWS` ask for a city of other sizes, as `--block` and `--house-rows` do (`10x10`, `2`).

const Rig := preload("res://tests/finale_rig.gd")

func run(t: TestRunner) -> void:
	var from := maxi(1, int(OS.get_environment("CITY_FROM")))
	var seeds := maxi(1, int(OS.get_environment("CITY_SEEDS")))
	var asked := {}
	for setting: Array in [["CITY_BLOCK", "block"], ["CITY_HOUSE_ROWS", "house-rows"]]:
		if OS.get_environment(str(setting[0])) != "":
			asked[setting[1]] = OS.get_environment(str(setting[0]))
	var lattice := Lattices.game() if asked.is_empty() else Lattices.asked_for(asked)
	var rig := Rig.new()
	var cut_off := 0
	for seed_value in range(from, from + seeds):
		var map := CityGenerator.generate(seed_value, lattice)
		var shown := rig.what_the_plain_walks_cross(t, seed_value, map)
		if not shown.is_empty():
			print("PLAIN_WALK seed %d: %s" % [seed_value, ", ".join(shown.keys())])
		var walk := FinalePlanner.route(map).summary(0)
		if walk.contains("incomplete"):
			cut_off += 1
			print("PLAIN_WALK seed %d has a chain with no walk: %s" % [seed_value, walk])
	print("PLAIN_WALK %d of %d cities have a chain with no walk" % [cut_off, seeds])
