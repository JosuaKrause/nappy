extends RefCounted
## Scratch: which streets take a crane, per seed, hashed.

func run(t: TestRunner) -> void:
	var total := 0
	var all := ""
	for i in 120:
		var seed_value := 1000 + i * 7919
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var keys: Array[String] = []
		for street in map.street_segments():
			if RoadClosure.takes_a_crane(map, street):
				keys.append(str(street.key()))
		total += keys.size()
		all += "%d:%s;" % [seed_value, ",".join(keys)]
	print("CRANE_TOTAL %d" % total)
	print("CRANE_HASH %d" % hash(all))
	t.check(true, "printed")
