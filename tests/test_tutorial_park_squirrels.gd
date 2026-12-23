extends RefCounted
## **Day 1's tutorial park always has its group of squirrels, and no other park's group moves**
## (inbox #2088 in freckled-owl: "put some squirrels in the park when the game begins"): on a wide set
## of generated cities, the dawn's ambient phase (`DawnAmbient`), given the tutorial route of day 1,
## stands one group on the park the route shows, on park grass and inside its calm ground by the
## least inset; and the groups of every other park stand on the tiles they stand on when the dawn is
## given no route. **And the park keeps its bench with that group standing** (inbox #2672 in
## round-heron): peopled clear of the group's ground, somebody sits there. That spans the dawn and the
## park's people (`ParkPeople`), which is why this suite peoples the park: what may be stood clear of
## is the people's to say and where the group stands is the dawn's, and neither alone holds the
## bench. The day's seed is the one the run's calendar draws. The park is the generator's own (a block's square with its playground in the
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
## it is not `CalmAreas.NONE`, and the ground that park's benches keep to themselves.
static func _plans(map: CityMap, seed_value: int, block: Vector2i) -> Array[EventPlan]:
	var day_seed := RunCity.started_run(seed_value).calendar().day_rng(1, DaySpec.for_day(1).events_stream()).seed
	var context := DawnContext.new(Shipped.rows(), DaySpec.for_day(1), day_seed, map,
			RouteSource.new(), CalmAreas.of(map), null, Callable())
	context.use_the_run([], [], 0)
	if block != CalmAreas.NONE:
		context.use_the_tutorial_route(_Shown.new(block))
		context.use_the_shot_parks_benches(ParkPeople.bench_room(map, block, map.layout_of(block), _pictures(map, block)))
	DawnAmbient.new().run(context)
	var groups: Array[EventPlan] = []
	for plan in context.events().placements():
		if plan.row_id() == "squirrels":
			groups.append(plan)
	return groups

## The tile each of those groups stands on.
static func _groups(map: CityMap, seed_value: int, block: Vector2i) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	for plan in _plans(map, seed_value, block):
		tiles.append(map.world_to_tile(plan.placed_at()))
	return tiles

## The park's trees and swing, as the city stands them before its people.
static func _pictures(map: CityMap, block: Vector2i) -> Array[Rect2]:
	return ParkPeople.pictures_round(map, map.layout_of(block),
			ParkTrees.planted(map, block, GameEnums.BlockPurpose.PARK))

## Whether somebody sits in `block`'s park, peopled clear of the ground each of `groups` stands on.
static func _somebody_sits(map: CityMap, block: Vector2i, groups: Array[EventPlan]) -> bool:
	var standing := _pictures(map, block)
	for group in groups:
		standing.append(group.flock_ground(EventPlan.AMBIENT_ROOM))
	return ParkPeople.placed(map, block, map.layout_of(block), standing).any(
			func(placed: ParkPeople.Placed) -> bool: return placed.pose() == ParkPeople.Pose.SITTING)

func _test_every_city_has_its_group_in_the_tutorial_park_and_no_other_group_moves(
		t: TestRunner) -> void:
	var missing: Array[int] = []
	var off_grass := 0
	var shallow := 0
	var moved := 0
	var benchless: Array[int] = []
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
		if not _somebody_sits(map, block, _plans(map, seed_value, block)):
			benchless.append(seed_value)
		var others_shown := shown.filter(func(tile: Vector2i) -> bool: return not rect.has_point(tile))
		var others_plain := _groups(map, seed_value, CalmAreas.NONE).filter(
				func(tile: Vector2i) -> bool: return not rect.has_point(tile))
		if others_shown != others_plain:
			moved += 1
	t.check(missing.is_empty(),
			"every one of %d cities has exactly one group in the tutorial park (not on: %s)"
			% [SEEDS, missing])
	t.check(benchless.is_empty(),
			"and keeps its bench with the group standing (not on: %s)" % [benchless])
	t.check(off_grass == 0, "each stands on park grass (%d did not)" % off_grass)
	t.check(shallow == 0, "and inside the least inset of its calm ground (%d did not)" % shallow)
	t.check(moved == 0, "no other park's group moved against a dawn with no shot (%d cities)" % moved)
