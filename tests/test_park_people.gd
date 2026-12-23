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
	_test_a_bench_stands_beside_a_path(t)
	_test_somebody_sits_while_one_bench_ground_is_left_clear(t)
	_test_a_parks_people_are_not_each_others_twins(t)
	_test_a_child_plays_on_the_sand(t)

## The park blocks of `map` on day 1.
func _parks(map: CityMap) -> Array[Vector2i]:
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), 1)
	var found: Array[Vector2i] = []
	for block: Vector2i in map.blocks_with_plans():
		if state.purpose_of(map.plans_by_block(), block) == GameEnums.BlockPurpose.PARK:
			found.append(block)
	return found

func _people(map: CityMap, block: Vector2i, standing: Array[Rect2] = []) -> Array[ParkPeople.Placed]:
	return ParkPeople.placed(map, block, map.layout_of(block), standing)

func _key(placed: ParkPeople.Placed) -> String:
	var look := placed.look()
	return "%d %s %s %s %s %d" % [placed.pose(), placed.at(), placed.coat(), look.who(), look.way(),
			placed.roll()]

## The room `placed` is given, as world ground.
func _room_of(placed: ParkPeople.Placed) -> Rect2:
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
					return placed.pose() != ParkPeople.Pose.CHILD)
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
## ground, off the playground's sand; a child's feet on the sand; and no two rooms within
## `ParkPeople.ROOM` of each other, so no two figures read as one shape.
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
			for placed in _people(map, block):
				figures += 1
				var tile := map.world_to_tile(placed.at())
				var rect := _room_of(placed)
				var on_ground := map.tile_at(tile) == GameEnums.TileType.PLAYGROUND
				if placed.pose() != ParkPeople.Pose.CHILD:
					on_ground = map.tile_at(tile) == GameEnums.TileType.PARK and map.is_open(tile) \
							and park.encloses(rect) and not rect.intersects(sand)
				if not on_ground:
					off_ground.append("%d %s at %s" % [seed_value, block, placed.at()])
				for other in rects:
					if rect.grow(ParkPeople.ROOM).intersects(other):
						overlapping.append("%d %s at %s" % [seed_value, block, placed.at()])
				rects.append(rect)
	t.check(figures > 0, "there are figures to read (%d)" % figures)
	t.check(off_ground.is_empty(), "every figure stands on its own ground (not %s)" % [off_ground])
	t.check(overlapping.is_empty(), "and clear of every other (not %s)" % [overlapping])

## **What the park already stands is kept clear**: handed a picture over the middle of each park,
## as a tree's or the swing frame's is handed (`City._dress_block()`), no figure's picture comes
## within `ParkPeople.ROOM` of it, where the same park handed nothing stands someone there.
func _test_a_figure_keeps_clear_of_what_the_park_already_stands(t: TestRunner) -> void:
	var stood_there := 0
	var inside: Array[String] = []
	for seed_value in SEEDS:
		var map := MapCache.of(seed_value)
		for block in _parks(map):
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
	t.check(inside.is_empty(), "with a picture there, nobody does (%s)" % [inside])

## **Whoever sits sits beside a path, the open place or the playground**, on one of the places the park's layout has for a bench
## and on none of its gravel, with grass between two benches.
func _test_a_bench_stands_beside_a_path(t: TestRunner) -> void:
	var benches := 0
	var elsewhere: Array[String] = []
	var close := 0
	for seed_value in SEEDS:
		var map := MapCache.of(seed_value)
		for block in _parks(map):
			var park := map.park_layout(block)
			var places := park.bench_places(ParkPeople.ROOM_FOR[ParkPeople.Pose.SITTING])
			var stood: Array[Rect2] = []
			for placed in _people(map, block):
				if placed.pose() != ParkPeople.Pose.SITTING:
					continue
				benches += 1
				var room := _room_of(placed)
				if not places.has(placed.at()) or not park.is_clear(room):
					elsewhere.append("%d %s at %s" % [seed_value, block, placed.at()])
				for other in stood:
					close += int(other.grow(ParkPeople.BETWEEN_BENCHES).intersects(room))
				stood.append(room)
	t.check(benches > 0 and elsewhere.is_empty(), "each of %d benches stands beside a path (not %s)" % [benches, elsewhere])
	t.check(close == 0, "with grass between two (%d stand close)" % close)

## **`bench_room()` says what may be stood clear of and still leave a bench**: with a square of ground stood clear of in
## a park, as a group of animals' is, somebody sits where the square keeps out of one of the grounds it names, and nobody
## where it reaches into every one.
func _test_somebody_sits_while_one_bench_ground_is_left_clear(t: TestRunner) -> void:
	var size := Vector2(104.0, 104.0)
	var asked := [0, 0]
	var wrong: Array[String] = []
	for seed_value in SEEDS:
		var map := MapCache.of(seed_value)
		for block in _parks(map):
			var layout := map.layout_of(block)
			var park := map.tile_rect_to_world(layout.open_ground())
			var trees := ParkTrees.planted(map, block, GameEnums.BlockPurpose.PARK)
			var pictures := ParkPeople.pictures_round(map, layout, trees)
			var room := ParkPeople.bench_room(map, block, layout, pictures)
			var grounds: Array[Rect2] = [park]
			for y in range(int(park.position.y), int(park.end.y), 96):
				for x in range(int(park.position.x), int(park.end.x), 96):
					grounds.append(Rect2(Vector2(x, y), size))
			for ground in grounds:
				var left := room.any(func(bench: Rect2) -> bool: return not bench.intersects(ground))
				var standing: Array[Rect2] = pictures.duplicate()
				standing.append(ground)
				var sits := _people(map, block, standing).any(func(placed: ParkPeople.Placed) -> bool:
						return placed.pose() == ParkPeople.Pose.SITTING)
				asked[int(left)] += 1
				if sits != left:
					wrong.append("%d %s at %s" % [seed_value, block, ground.position])
	t.check(int(asked[0]) > 0 and int(asked[1]) > 0, "there are grounds that leave a bench and grounds that do not (%s)" % [asked])
	t.check(wrong.is_empty(), "somebody sits exactly where one is left (not %s)" % [wrong.slice(0, 6)])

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
				else:
					t.check(placed.look().way() == ParkPersonLook.SOUTH, "who sits faces south, as the bench does")
			for standing in _what_may_stand_in(map, block):
				var children: Array[ParkPeople.Placed] = []
				var grown_ups: Array[ParkPeople.Placed] = []
				for placed in _people(map, block, standing):
					if placed.pose() == ParkPeople.Pose.CHILD:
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
	t.check(ways.size() == ParkPersonLook.WAYS.size(), "who stands or plays faces every way (%s)"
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

## **A child digs in the sand and nowhere else**: the ground its play takes is on the playground, wherever
## on it the child kneels and whichever way it faces.
func _test_a_child_plays_on_the_sand(t: TestRunner) -> void:
	var children := 0
	var off_the_sand: Array[String] = []
	for seed_value in SEEDS:
		var map := MapCache.of(seed_value)
		for block in _parks(map):
			var sand := map.tile_rect_to_world(map.layout_of(block).playground_rect())
			for placed in _people(map, block):
				if placed.pose() != ParkPeople.Pose.CHILD:
					continue
				children += 1
				var ground: Rect2 = ParkPersonLook.PLAY_GROUND[placed.look().way()]
				if not sand.encloses(Rect2(placed.at() + ground.position, ground.size)):
					off_the_sand.append("%d %s at %s" % [seed_value, block, placed.at()])
	t.check(children > 0 and off_the_sand.is_empty(),
			"what each of %d children digs is on the sand (not %s)" % [children, off_the_sand])
