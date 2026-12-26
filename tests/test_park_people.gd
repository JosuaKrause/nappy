extends RefCounted
## `ParkPeople`: where a park's people stand, asked of generated maps from the cache of generated
## cities (`tests/city_map_cache.gd`), since what is held is a property of the parks the generator
## lays out (their grass, their playgrounds, their size), over every park of three cities. No city is
## built: the placement is handed the map and what the park already stands.

const MapCache := preload("res://tests/city_map_cache.gd")
const SEEDS: Array[int] = [4242, 4243, 166299]

func run(t: TestRunner) -> void:
	_test_every_park_is_peopled_the_same_every_time(t)
	_test_each_figure_stands_on_its_own_ground_clear_of_the_others(t)
	_test_a_figure_keeps_clear_of_what_the_park_already_stands(t)
	_test_who_sits_has_a_bench_and_who_stands_a_reason(t)
	_test_a_parks_people_are_not_each_others_twins(t)
	_test_a_child_is_where_the_playground_has_a_place_for_one(t)

## The park blocks of `map` on day 1.
func _parks(map: CityMap) -> Array[Vector2i]:
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), 1)
	var found: Array[Vector2i] = []
	for block: Vector2i in map.blocks_with_plans():
		if state.purpose_of(map.plans_by_block(), block) == GameEnums.BlockPurpose.PARK:
			found.append(block)
	return found

func _is_a_child(placed: ParkPeople.Placed) -> bool:
	return placed.look().who() in ParkPersonLook.CHILDREN

func _people(map: CityMap, block: Vector2i, kept_clear: Array[Rect2] = []) -> Array[ParkPeople.Placed]:
	return ParkPeople.placed(map, block, map.layout_of(block), kept_clear)

func _key(placed: ParkPeople.Placed) -> String:
	var look := placed.look()
	return "%d %s %s %s %s %d" % [placed.pose(), placed.at(), placed.coat(), look.who(), look.way(),
			placed.roll()]

## The room `placed` is given, as world ground.
func _room_of(placed: ParkPeople.Placed) -> Rect2:
	if placed.pose() == ParkPeople.Pose.SITTING:
		var drawn := ParkSeat.drawn(placed.look().way())
		return Rect2(placed.at() + drawn.position, drawn.size)
	var room: Vector2 = ParkPeople.ROOM_FOR[placed.pose()]
	return Sprites.standing_rect(placed.at(), room)

## **Every park has people, and the same people every time it is asked** (inbox #2077 in
## dappled-otter: "the park should have people around as anywhere else"): each park of each city
## holds at least one grown-up, each park with a playground a child, and asking again for the same
## park stands the same figures in the same coats, so a retried day and the next morning with
## nothing else in the park show the park she remembers.
func _test_every_park_is_peopled_the_same_every_time(t: TestRunner) -> void:
	var parks := 0
	var empty: Array[String] = []
	var childless: Array[String] = []
	var unlike: Array[String] = []
	for seed_value in SEEDS:
		var map := MapCache.of(seed_value)
		for block in _parks(map):
			parks += 1
			var first := _people(map, block)
			var again := _people(map, block)
			if first.map(_key) != again.map(_key):
				unlike.append("%d %s" % [seed_value, block])
			var adults := first.filter(func(placed: ParkPeople.Placed) -> bool:
					return not _is_a_child(placed))
			if adults.is_empty():
				empty.append("%d %s" % [seed_value, block])
			if map.layout_of(block).has_playground() and adults.size() == first.size():
				childless.append("%d %s" % [seed_value, block])
	t.check(parks > 0, "there are parks to ask (%d)" % parks)
	t.check(empty.is_empty(), "every park holds grown-ups (none in %s)" % [empty])
	t.check(childless.is_empty(), "every playground holds children (none at %s)" % [childless])
	t.check(unlike.is_empty(), "and the same ones every time (differed in %s)" % [unlike])

## **A figure stands where it can be seen whole, on its own ground, and never in another**: a
## grown-up's feet on open grass (`GameEnums.TileType.PARK`) and its room inside the park's open
## ground, its feet off the playground; a child's feet on the playground; and no two rooms within
## `ParkPeople.ROOM` of each other, so no two figures read as one shape, but those of who swings and who pushes the swing.
func _test_each_figure_stands_on_its_own_ground_clear_of_the_others(t: TestRunner) -> void:
	var figures := 0
	var off_ground: Array[String] = []
	var overlapping: Array[String] = []
	for seed_value in SEEDS:
		var map := MapCache.of(seed_value)
		for block in _parks(map):
			var layout := map.layout_of(block)
			var park := map.tile_rect_to_world(layout.open_ground())
			var sand := map.tile_rect_to_world(layout.playground_rect()) \
					if layout.has_playground() else Rect2()
			var rects: Array[Rect2] = []
			var who_swings := Rect2()
			for placed in _people(map, block):
				figures += 1
				var tile := map.world_to_tile(placed.at())
				var rect := _room_of(placed)
				var on_ground := map.tile_at(tile) == GameEnums.TileType.PLAYGROUND
				if not _is_a_child(placed):
					on_ground = map.tile_at(tile) == GameEnums.TileType.PARK and map.is_open(tile) \
							and park.encloses(rect) and not sand.has_point(placed.at())
				if not on_ground:
					off_ground.append("%d %s at %s" % [seed_value, block, placed.at()])
				for other in rects:
					if placed.pose() == ParkPeople.Pose.CHILD_PUSHING and other == who_swings:
						continue
					if rect.grow(ParkPeople.ROOM).intersects(other):
						overlapping.append("%d %s at %s" % [seed_value, block, placed.at()])
				rects.append(rect)
				if placed.pose() == ParkPeople.Pose.CHILD_SWINGING:
					who_swings = rect
	t.check(figures > 0, "there are figures to read (%d)" % figures)
	t.check(off_ground.is_empty(), "every figure stands on its own ground (not %s)" % [off_ground])
	t.check(overlapping.is_empty(), "and clear of every other (not %s)" % [overlapping])

## **What the park stands and what the day's animals keep is kept clear**: no grown-up who stands is within `ParkPeople.ROOM`
## of a tree, a bench or a piece of the playground, and handed the middle of each park as the animals' ground, no figure's picture comes
## near it, where the same park handed nothing stands someone there.
func _test_a_figure_keeps_clear_of_what_the_park_already_stands(t: TestRunner) -> void:
	var stood_there := 0
	var inside: Array[String] = []
	var in_a_thing := 0
	for seed_value in SEEDS:
		var map := MapCache.of(seed_value)
		for block in _parks(map):
			var things := map.park_furniture(block).pictures()
			for placed in _people(map, block):
				if placed.pose() == ParkPeople.Pose.STANDING:
					in_a_thing += int(things.any(_room_of(placed).grow(ParkPeople.ROOM).intersects))
			var park := map.tile_rect_to_world(map.layout_of(block).open_ground())
			var middle := Rect2(park.position + park.size * 0.25, park.size * 0.5)
			for placed in _people(map, block):
				if _room_of(placed).intersects(middle):
					stood_there += 1
			var standing: Array[Rect2] = [middle]
			for placed in _people(map, block, standing):
				if _room_of(placed).grow(ParkPeople.ROOM) \
						.intersects(middle):
					inside.append("%d %s at %s" % [seed_value, block, placed.at()])
	t.check(stood_there > 0, "with nothing standing, people stand in the parks' middles (%d)"
			% stood_there)
	t.check(inside.is_empty(), "with animals there, nobody does (%s)" % [inside])
	t.check(in_a_thing == 0, "and nobody stands in a tree, a bench or the swings (%d do)" % in_a_thing)

## **Somebody sits in every park, each on a bench of their own and facing as it does, and who stands has a reason to**: they are
## on the grass, right beside a path, the open place or the playground.
const BESIDE := 40.0

func _test_who_sits_has_a_bench_and_who_stands_a_reason(t: TestRunner) -> void:
	var nobody_sits: Array[String] = []
	var wrong: Array[String] = []
	for seed_value in SEEDS:
		var map := MapCache.of(seed_value)
		for block in _parks(map):
			var free := {}
			for bench in map.park_furniture(block).benches():
				free[bench.at()] = bench.way()
			var benches := free.size()
			var park := map.park_layout(block)
			for placed in _people(map, block):
				match placed.pose():
					ParkPeople.Pose.SITTING:
						if free.get(placed.at(), &"") != placed.look().way():
							wrong.append("%d %s sits at %s" % [seed_value, block, placed.at()])
						free.erase(placed.at())
					ParkPeople.Pose.STANDING:
						var from := park.clear_round(placed.at())
						if from <= 0.0 or from > BESIDE:
							wrong.append("%d %s stands at %s, %.0f px from any path" % [seed_value, block, placed.at(), from])
			if free.size() == benches:
				nobody_sits.append("%d %s" % [seed_value, block])
	t.check(nobody_sits.is_empty(), "somebody sits in every park (not in %s)" % [nobody_sits])
	t.check(wrong.is_empty(), "on a bench of their own, and who stands does so beside a path (not %s)" % [wrong])

## **Nobody's nearest neighbor is their own double**: of the grown-ups of a park, and of its children, the one
## standing nearest to somebody is always somebody else, and each of the modelled people is there before any is
## there twice. With more people than models two who look alike are still in one park, as a third child always
## looks like one of the other two, and what holds of them is that each has somebody else nearer
## (`tests/probes/park_people_places.gd` counts both over thirty cities). No two people of a city run by the
## same clock.
func _test_a_parks_people_are_not_each_others_twins(t: TestRunner) -> void:
	var beside_a_double: Array[String] = []
	var left_out: Array[String] = []
	var neighbors := 0
	var shared := 0
	var ways := {}
	for seed_value in SEEDS:
		var map := MapCache.of(seed_value)
		var rolls := {}
		for block in _parks(map):
			for placed in _people(map, block):
				if rolls.has(placed.roll()):
					shared += 1
				rolls[placed.roll()] = true
				if placed.pose() != ParkPeople.Pose.SITTING:
					ways[placed.look().way()] = true
			for standing in _what_may_stand_in(map, block):
				var children: Array[ParkPeople.Placed] = []
				var grown_ups: Array[ParkPeople.Placed] = []
				for placed in _people(map, block, standing):
					if _is_a_child(placed):
						children.append(placed)
					else:
						grown_ups.append(placed)
				for kind: Array[ParkPeople.Placed] in [grown_ups, children]:
					var there := {}
					for placed in kind:
						there[placed.look().who()] = true
						var nearest := _nearest_to(placed, kind)
						if nearest:
							neighbors += 1
							if nearest.look().who() == placed.look().who():
								beside_a_double.append("%d at %s" % [seed_value, placed.at()])
					var models := ParkPersonLook.CHILDREN if kind == children else ParkPersonLook.GROWN_UPS
					if there.size() < mini(kind.size(), models.size()):
						left_out.append("%d %s: %s" % [seed_value, block, there.keys()])
	t.check(neighbors > 0 and beside_a_double.is_empty(),
			"of %d people nobody's nearest is their own double (not %s)" % [neighbors, beside_a_double])
	t.check(left_out.is_empty(), "each is in a park once before any is there twice (not %s)" % [left_out])
	t.check(shared == 0, "no two people have the same clock (%d do)" % shared)
	t.check(ways.size() == 3, "who stands or plays faces every way (%s)"
			% [ways.keys()])

## What a park may already hold when its people are placed: nothing, or one thing two tiles wide at each of
## `CLEARINGS` by `CLEARINGS` spots over it, as a day's animals keep some ground, so that one park gives many
## arrangements of its people to ask.
const CLEARINGS := 6

func _what_may_stand_in(map: CityMap, block: Vector2i) -> Array[Array]:
	var ground := map.tile_rect_to_world(map.layout_of(block).open_ground())
	var found: Array[Array] = [[] as Array[Rect2]]
	for row in CLEARINGS:
		for column in CLEARINGS:
			var at := ground.position + ground.size * Vector2(column + 0.5, row + 0.5) / CLEARINGS
			found.append([Rect2(at, Vector2.ZERO).grow(Tuning.TILE_SIZE)] as Array[Rect2])
	return found

## Whoever of `others` stands nearest `somebody`, or null where they are alone.
func _nearest_to(somebody: ParkPeople.Placed, others: Array[ParkPeople.Placed]) -> ParkPeople.Placed:
	var nearest: ParkPeople.Placed = null
	for other in others:
		if other != somebody and (nearest == null
				or other.at().distance_to(somebody.at()) < nearest.at().distance_to(somebody.at())):
			nearest = other
	return nearest

## **A child kneels in a sandbox, swings or pushes, each where the playground has a place for one** (`Playground.children()`,
## `at_the_swings()`), and digs nowhere else; and every park with a playground has the two at its swings, who share one time.
func _test_a_child_is_where_the_playground_has_a_place_for_one(t: TestRunner) -> void:
	var children := 0
	var elsewhere: Array[String] = []
	for seed_value in SEEDS:
		var map := MapCache.of(seed_value)
		for block in _parks(map):
			var spots := {}
			var playground := map.park_furniture(block).playground()
			for spot in playground.children():
				spots[spot.at()] = [spot.way(), ParkPeople.Pose.CHILD]
			var two := playground.at_the_swings()
			spots[two[0].at()] = [two[0].way(), ParkPeople.Pose.CHILD_SWINGING]
			spots[two[1].at()] = [two[1].way(), ParkPeople.Pose.CHILD_PUSHING]
			var shared := {}
			for placed in _people(map, block):
				if not _is_a_child(placed):
					continue
				children += 1
				if placed.pose() != ParkPeople.Pose.CHILD:
					shared[placed.pose()] = placed.together()
				if spots.get(placed.at()) != [placed.look().way(), placed.pose()]:
					elsewhere.append("%d %s at %s" % [seed_value, block, placed.at()])
			if shared.size() != 2 or shared.values()[0] != shared.values()[1]:
				elsewhere.append("%d %s at its swings: %s" % [seed_value, block, shared])
	t.check(children > 0 and elsewhere.is_empty(), "each of %d children is at a place of its own (not %s)" % [children, elsewhere])
