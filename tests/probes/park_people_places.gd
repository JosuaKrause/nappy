extends RefCounted
## **Where the people of the parks stand in thirty cities**, printed so a change to how they are drawn
## can be shown to move none of them. Not a suite: it prints rather than asserts. Run by name, on both
## sides of the change, and `diff` the `PARK_PEOPLE` lines:
##
##     tools/test.sh probes/park_people_places.gd
##
## Each city is a real `City` dressed for day 1 as the game dresses it, so its trees and swings
## stand where the people keep clear of them. A line holds the seed, how many of each kind stand, and a
## hash of every one's kind, place and coat in the order they were placed.
##
## A `PARK_DOUBLES` line says how far look-alikes are kept apart: of how many people with somebody of their kind
## (the grown-ups, the children) in their park the nearest is their own double, the same asked of the whole city
## within a view's reach, how many playgrounds have a third child, and how near two look-alikes of a park come,
## grown-ups and children, in px.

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
		var kinds: Array[int] = []
		kinds.resize(ParkPeople.Pose.size())
		var all := PackedStringArray()
		for figure in city.park_people_within(Rect2(Vector2.ZERO, city.map().world_size())):
			kinds[figure.look().kind()] += 1
			all.append("%d %s %s" % [figure.look().kind(), figure.position, figure.coat()])
		_count_the_doubles(city, seed_value)
		print("PARK_PEOPLE %d sitting, standing, in the sand, swinging, pushing %s hash %d" % [seed_value, kinds, hash("\n".join(all))])
		city.free()
	t.check(true, "printed")

func _count_the_doubles(city: City, seed_value: int) -> void:
	var asked := 0
	var in_the_park := 0
	var in_the_city := 0
	var thirds := 0
	var nearest_pair: Array[float] = [INF, INF]
	var by_park := {}
	for figure in city.park_people_within(Rect2(Vector2.ZERO, city.map().world_size())):
		var kind := 1 if figure.look().is_a_child() else 0
		# The block a park of several is kept under, so its people are counted as one park's.
		var block := city.map().anchor_of(city.map().lattice().block_of(city.map().world_to_tile(figure.position)))
		if not by_park.has(block):
			by_park[block] = [[], []]
		var of_its_kind: Array = by_park[block][kind]
		of_its_kind.append(figure)
	for kind in 2:
		var all: Array[ParkFigure] = []
		for block: Vector2i in by_park:
			all.append_array(by_park[block][kind])
		for block: Vector2i in by_park:
			var there: Array[ParkFigure] = []
			there.append_array(by_park[block][kind])
			thirds += 1 if kind == 1 and there.size() > 2 else 0
			for figure in there:
				var near := _nearest_to(figure, there)
				if near:
					asked += 1
					in_the_park += 1 if near.look().who() == figure.look().who() else 0
				var nearest := _nearest_to(figure, all)
				if nearest and absf(nearest.position.x - figure.position.x) <= Tuning.VIEW_HALF_EXTENT.x * 2.0 \
						and absf(nearest.position.y - figure.position.y) <= Tuning.VIEW_HALF_EXTENT.y * 2.0:
					in_the_city += 1 if nearest.look().who() == figure.look().who() else 0
				for other in there:
					if other != figure and other.look().who() == figure.look().who():
						nearest_pair[kind] = minf(nearest_pair[kind], other.position.distance_to(figure.position))
	var playgrounds := 0
	for block: Vector2i in by_park:
		var children: Array = by_park[block][1]
		playgrounds += 0 if children.is_empty() else 1
	print("PARK_DOUBLES %d people %d, nearest in the park a double %d, in the city %d, playgrounds with a third child %d of %d, nearest look-alikes %.0f and %.0f px"
			% [seed_value, asked, in_the_park, in_the_city, thirds,
			playgrounds, nearest_pair[0], nearest_pair[1]])

func _nearest_to(somebody: ParkFigure, others: Array[ParkFigure]) -> ParkFigure:
	var nearest: ParkFigure = null
	for other in others:
		if other != somebody and (nearest == null or other.position.distance_to(somebody.position)
				< nearest.position.distance_to(somebody.position)):
			nearest = other
	return nearest
