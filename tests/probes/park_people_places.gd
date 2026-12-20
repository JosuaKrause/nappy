extends RefCounted
## **Where the people of the parks stand in thirty cities**, printed so a change to how they are drawn
## can be shown to move none of them. Not a suite: it prints rather than asserts. Run by name, on both
## sides of the change, and `diff` the `PARK_PEOPLE` lines:
##
##     tools/test.sh probes/park_people_places.gd
##
## Each city is a real `City` dressed for day 1 as the game dresses it, so its trees and swing frames
## stand where the people keep clear of them. A line holds the seed, how many of each kind stand, and a
## hash of every one's kind, place and coat in the order they were placed.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const SEEDS := 30

func run(t: TestRunner) -> void:
	var nobody_spoiled: Array[Rect2i] = []
	for i in SEEDS:
		var seed_value := 1000 + i * 7919
		var started := RunCity.started_run(seed_value)
		var city := RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		var builder := RunCity.new_builder()
		builder.leave_out(true, true, false)
		RunCity.build(city, started, CityGenerator.generate(seed_value, Lattices.game()), builder)
		var state := CityState.new()
		state.begin_day(city.map().plans_by_block(), 1)
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		city.start_day(state, 1, rng, DaySpec.for_day(1))
		city.people_the_parks(nobody_spoiled)
		var kinds := [0, 0, 0]
		var all := PackedStringArray()
		for figure in city.park_people_within(Rect2(Vector2.ZERO, city.map().world_size())):
			kinds[figure.look().kind()] += 1
			all.append("%d %s %s" % [figure.look().kind(), figure.position, figure.coat()])
		print("PARK_PEOPLE %d sitting, standing, children %s hash %d" % [seed_value, kinds, hash("\n".join(all))])
		city.free()
	t.check(true, "printed")
