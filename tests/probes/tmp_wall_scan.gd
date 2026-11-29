extends RefCounted
const FIRST := 1
const LAST := 700
func run(t: TestRunner) -> void:
	for seed_value in range(FIRST, LAST):
		var map := CityGenerator.generate(seed_value)
		var st := map.power_station_blocks()
		if st.size == Vector2i.ZERO:
			continue
		for dx in st.size.x:
			var key := Vector3i(st.position.x + dx, st.position.y, 0)
			if map.streets_built_over().has(key):
				print("SCAN2 seed %d | station %s | wall key %s rect %s | door %s" % [
						map.city_seed(), st, key, map.streets_built_over()[key], map.power_station_door_tiles()])
	t.check(true, "scan")
