extends "res://tests/probes/city_sizes.gd"
## Cities and planned days on the game's own sizes (`Lattices.game()`), city by city so a hang names its seed.
## DB_FROM (first city, 0), DB_COUNT (cities, 5). Seeds 1000 + i*7919, the next seed on a refusal, as the game does.
## Each city plans five days, (i*5 + k) % 14 + 1, so 40 cities are 200 days over all 14 days.

func run(t: TestRunner) -> void:
	var from := int(OS.get_environment("DB_FROM"))
	var count := maxi(1, int(OS.get_environment("DB_COUNT")))
	var lattice := Lattices.game()
	var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice)
	for i in range(from, from + count):
		var seed_value := 1000 + i * 7919
		print("DB_START city %d seed %d" % [i, seed_value])
		var started := Time.get_ticks_msec()
		var map: CityMap = null
		var attempt := 0
		var why: Array[String] = []
		while attempt < CityGenerator.MAX_ATTEMPTS and map == null:
			var tried := CityGenerator._attempt(seed_value + attempt, lattice)
			var problem := CityGenerator._validate(tried)
			attempt += 1
			if problem == "":
				map = tried
			else:
				why.append(problem)
		if map == null:
			print("DB_CITY %d seed %d NONE after %d: %s" % [i, seed_value, attempt, "; ".join(why)])
			continue
		print("DB_CITY %d seed %d attempts %d walk %d tiles %dx%d calm %d ms %d %s" % [i, seed_value, attempt,
				map.home_to_nearest_calm(), map.size_in_tiles().x, map.size_in_tiles().y,
				ClosurePlanner.calm_areas(map).size(), Time.get_ticks_msec() - started, "; ".join(why)])
		for k in 5:
			var day := (i * 5 + k) % 14 + 1
			var at := Time.get_ticks_msec()
			var copy := map.copy()
			var reached := _calm_reached_on(rows, copy, day, i)
			print("DB_DAY city %d seed %d day %d act %d areas %d reached %d ms %d" % [i, seed_value, day,
					Tuning.act_for_day(day), ClosurePlanner.calm_areas(copy).size(), reached, Time.get_ticks_msec() - at])
	t.check(true, "printed")
