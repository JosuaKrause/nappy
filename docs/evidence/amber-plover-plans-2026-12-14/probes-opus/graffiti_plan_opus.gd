extends RefCounted
## Planner's probe: how many wall cells may take a tag, how many stand under a spacing, and how many
## of the first N a day's route passes in view. Prints GRAF lines; asserts nothing.
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const SEEDS := [4242, 90210, 7, 31337, 555, 1234, 98765, 2024]
const SPACINGS := [8, 12, 16]
const COUNTS := [4, 6, 8, 10, 12, 16, 20, 24, 30, 32, 40, 48, 64, 80, 96]
const HALF := Vector2(320.0, 180.0)
const ALLEY_CLEAR := 2

func run(t: TestRunner) -> void:
	var sums := {}
	for seed_value: int in SEEDS:
		var map := CityGenerator.generate(seed_value)
		var run := RunCity.started_run(seed_value)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, run, map)
		var walls := RunCity.poster_walls(city)
		var all: Array[Vector2i] = []
		for tile: Vector2i in walls.fronts():
			all.append(tile)
		var clear: Array[Vector2i] = []
		for tile in all:
			if not _near_an_alley(map, tile):
				clear.append(tile)
		var rng := run.run_rng("graffiti")
		for i in range(clear.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var held := clear[i]
			clear[i] = clear[j]
			clear[j] = held
		var taken := {}
		for spacing: int in SPACINGS:
			var got: Array[Vector2i] = []
			for tile in clear:
				var ok := true
				for other in got:
					var d := (tile - other).abs()
					if maxi(d.x, d.y) < spacing:
						ok = false
						break
				if ok:
					got.append(tile)
			taken[spacing] = got
		print("GRAF_CITY seed %d buildings %d front cells %d clear of alleys %d, at most under spacing 8/12/16: %d %d %d"
				% [seed_value, city.buildings().size(), all.size(), clear.size(),
				(taken[8] as Array).size(), (taken[12] as Array).size(), (taken[16] as Array).size()])
		var state := CityState.new()
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			state.begin_day(map.plans_by_block(), day)
			run.posters().photograph()
			city.start_day(state, day, run.calendar().day_rng(day, "closures"))
			if day < 7:
				continue
			for spacing: int in SPACINGS:
				var got: Array = taken[spacing]
				var routes := _seen_by_routes(city, map, got)
				for count: int in COUNTS:
					var key := "%d/%d" % [spacing, count]
					if not sums.has(key):
						sums[key] = {"routes": 0, "seen": 0, "none": 0, "max": 0, "two": 0, "cells": 0, "with": 0, "posters": 0, "tags": 0, "share": []}
					var s: Dictionary = sums[key]
					for i in mini(count, got.size()):
						s["tags"] += 1
						s["posters"] += 1 if run.posters().has_sheet(got[i]) else 0
					for route: Dictionary in routes:
						var seen := 0
						for index: int in route["first"]:
							seen += 1 if index < count else 0
						s["routes"] += 1
						s["seen"] += seen
						s["none"] += 1 if seen == 0 else 0
						s["max"] = maxi(s["max"], seen)
						for here: PackedInt32Array in route["cells"]:
							var n := 0
							for index in here:
								n += 1 if index < count else 0
							s["cells"] += 1
							s["with"] += 1 if n > 0 else 0
							s["two"] += 1 if n > 1 else 0
		city.free()
	for key: String in sums:
		var s: Dictionary = sums[key]
		print("GRAF spacing/tags %s: a route passes %.2f, none on %.0f%%, most %d; in view %.1f%% of the way, two or more %.2f%%; over a poster %.0f%%"
				% [key, float(s["seen"]) / s["routes"], 100.0 * s["none"] / s["routes"], s["max"],
				100.0 * s["with"] / s["cells"], 100.0 * s["two"] / s["cells"], 100.0 * s["posters"] / s["tags"]])
	t.check(true, "measured")

func _near_an_alley(map: CityMap, tile: Vector2i) -> bool:
	for rect in map.alley_lots():
		if rect.grow(ALLEY_CLEAR).has_point(tile):
			return true
	return false

func _seen_by_routes(city: City, map: CityMap, tags: Array) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var at_wall: Array[Vector2] = []
	for tile: Vector2i in tags:
		at_wall.append(map.tile_to_world(tile) + Vector2(0, -float(Tuning.TILE_SIZE)))
	for branch in city.streets().route_tree().branches():
		for route in branch.routes:
			var first := {}
			var cells: Array[PackedInt32Array] = []
			for cell: Vector2i in route:
				var at := map.tile_to_world(cell * ReachabilityGrid.CELL + Vector2i.ONE)
				var here := PackedInt32Array()
				for i in at_wall.size():
					var d := (at_wall[i] - at).abs()
					if d.x <= HALF.x and d.y <= HALF.y:
						here.append(i)
						first[i] = true
				cells.append(here)
			found.append({"first": first.keys(), "cells": cells})
	return found
