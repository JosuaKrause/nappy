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
	return "%d %s %s %s" % [placed.pose(), placed.at(), placed.coat(), placed.is_flipped()]

## **Every park has people, and the same people every time it is asked** (inbox #2077 in
## dappled-otter: "the park should have people around as anywhere else"): each park of each city
## holds at least one grown-up, each park with a playground a child, and asking again for the same
## park stands the same figures in the same coats, so a retried day and the next morning show the
## park she remembers.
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
## grown-up's feet on open grass (`GameEnums.TileType.PARK`) and its picture inside the park's open
## ground, off the playground's sand; a child's feet on the sand; and no two pictures within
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
				var rect := ParkPeople.drawn_rect(placed.pose(), placed.at())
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
				if ParkPeople.drawn_rect(placed.pose(), placed.at()).intersects(middle):
					stood_there += 1
			var standing: Array[Rect2] = [middle]
			for placed in _people(map, block, standing):
				if ParkPeople.drawn_rect(placed.pose(), placed.at()).grow(ParkPeople.ROOM) \
						.intersects(middle):
					inside.append("%d %s at %s" % [seed_value, block, placed.at()])
	t.check(stood_there > 0, "with nothing standing, people stand in the parks' middles (%d)"
			% stood_there)
	t.check(inside.is_empty(), "with a picture there, nobody does (%s)" % [inside])
