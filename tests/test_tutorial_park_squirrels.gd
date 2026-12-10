extends RefCounted
## **Day 1's tutorial park always has its group of squirrels, and no other park's group moves**
## (inbox #2088 in freckled-owl: "put some squirrels in the park when the game begins"): on a wide set
## of generated cities, the dawn's ambient phase (`DawnAmbient`), given the tutorial route of day 1,
## stands one group on the park the route shows, on park grass and inside its calm ground by the
## least inset; and the groups of every other park stand on the tiles they stand on when the dawn is
## given no route. The park is the generator's own (an eight-tile square with its playground in the
## middle, whose lawn two tiles in is what a group takes where none is three in), the day is day 1 and
## nothing is settled. What the phase does on a hand-drawn map is `test_dawn_ambient.gd`'s.

const MapCache := preload("res://tests/city_map_cache.gd")

## How many generated cities the gate runs on: the least a wide set is taken to be.
const SEEDS := 50

func run(t: TestRunner) -> void:
	_test_every_city_has_its_group_in_the_tutorial_park_and_no_other_group_moves(t)

## A tutorial route that shows the park of one block: all the phase asks of one.
class _Shown extends TutorialRoute:
	func _init(block: Vector2i) -> void:
		super(null, null, [] as Array[StreetNetwork.Segment], [] as Array[Vector2i], block, Rect2i())

## The groups the phase stands on `map` on day 1, the dawn given `block`'s park as the shot's when
## it is not `CalmAreas.NONE`, by the tile each stands on.
static func _groups(map: CityMap, seed_value: int, block: Vector2i) -> Array[Vector2i]:
	var context := DawnContext.new(Shipped.rows(), DaySpec.for_day(1), seed_value, map,
			RouteSource.new(), CalmAreas.of(map), null, Callable())
	context.use_the_run([], [], 0)
	if block != CalmAreas.NONE:
		context.use_the_tutorial_route(_Shown.new(block))
	DawnAmbient.new().run(context)
	var tiles: Array[Vector2i] = []
	for plan in context.events().placements():
		if plan.row_id() == "squirrels":
			tiles.append(map.world_to_tile(plan.placed_at()))
	return tiles

func _test_every_city_has_its_group_in_the_tutorial_park_and_no_other_group_moves(
		t: TestRunner) -> void:
	var missing: Array[int] = []
	var off_grass := 0
	var shallow := 0
	var moved := 0
	for seed_value in range(1, SEEDS + 1):
		var map := MapCache.of(seed_value)
		var block := map.tutorial_ground().park_blocks()[0]
		var rect := ClosurePlanner.calm_area_rect(map, block)
		var found := 0
		var shown := _groups(map, seed_value, block)
		for tile in shown:
			if not rect.has_point(tile):
				continue
			found += 1
			if map.tile_at(tile) != GameEnums.TileType.PARK:
				off_grass += 1
			if not rect.grow(-DawnAmbient.SQUIRRELS_LEAST_INSET_TILES).has_point(tile):
				shallow += 1
		if found != 1:
			missing.append(seed_value)
		var others_shown := shown.filter(func(tile: Vector2i) -> bool: return not rect.has_point(tile))
		var others_plain := _groups(map, seed_value, CalmAreas.NONE).filter(
				func(tile: Vector2i) -> bool: return not rect.has_point(tile))
		if others_shown != others_plain:
			moved += 1
	t.check(missing.is_empty(),
			"every one of %d cities has exactly one group in the tutorial park (not on: %s)"
			% [SEEDS, missing])
	t.check(off_grass == 0, "each stands on park grass (%d did not)" % off_grass)
	t.check(shallow == 0, "and inside the least inset of its calm ground (%d did not)" % shallow)
	t.check(moved == 0, "no other park's group moved against a dawn with no shot (%d cities)" % moved)
