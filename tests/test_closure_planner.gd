extends RefCounted
## `ClosurePlanner.calm_to_shut()`, which of the calm areas she used are taken off the day's route
## tree, and the floor it keeps: **at least two calm areas stay open and reachable**, the count
## that stops a day arriving where the only calm left is the one this morning spoiled.
##
## **The number two is written as a literal here, on purpose.** `ClosurePlanner.MIN_CALM_AREAS_REACHABLE`
## is a setting, and a test that reads it moves in step with it, so lowering it to one would lower
## the bar the guarantee is held to and pass. The guarantee is "two", so this suite states it as
## two and fails when the constant drops below it.
##
## Raising the floor fails here too: three reachable areas let one be shut (the control), so a floor
## of three refuses it.
##
## **The map is a real `CityMap` with a hand-drawn tile grid, not a mock of one**: a strip of
## sidewalk with the home at its west end, and a park on each of three blocks of the first row, as
## many of them connected to the strip as a case wants. `calm_to_shut` asks the grid itself
## (`walk_field`, `reaches`, `rect_tiles`), and a fake would have to answer those from the same
## tiles, so the tiles are drawn and swept as the game sweeps them, in the hand-drawn shape
## `test_city_map_calm_reach` uses. The one answer a subclass gives is which blocks are calm
## (`CityMap.calm_blocks_now()`), which is the day's repaint and no part of the planner.

const BLOCK_A := Vector2i(0, 0)
const BLOCK_B := Vector2i(1, 0)
const BLOCK_C := Vector2i(2, 0)
const WIDTH := 48
const HEIGHT := 20

## A map whose calm blocks are the ones it is told, since which blocks are calm today is the
## day's repaint and the planner asks it through one method.
class _CalmMap extends CityMap:
	var _mock_calm: Array[Vector2i] = []

	func _init(size: Vector2i, calm: Array[Vector2i]) -> void:
		super(size)
		_mock_calm = calm

	## Overrides CityMap.calm_blocks_now.
	func calm_blocks_now() -> Array[Vector2i]:
		return _mock_calm

## A map that also says which ground is closed today (`CityMap.closed_tile_set()`), as a fenced park's
## ground is: the closure itself is the repaint's, and the judgement only reads the set.
class _ClosedMap extends _CalmMap:
	var _mock_closed := {}

	func _init(size: Vector2i, calm: Array[Vector2i], closed: Dictionary) -> void:
		super(size, calm)
		_mock_closed = closed

	## Overrides CityMap.closed_tile_set.
	func closed_tile_set() -> Dictionary:
		return _mock_closed

func run(t: TestRunner) -> void:
	_test_one_area_left_open_is_refused(t)
	_test_three_reachable_areas_let_one_be_shut(t)
	_test_an_area_that_leaves_one_reachable_is_refused(t)
	_test_the_second_of_two_is_refused(t)
	_test_a_fenced_parks_closed_ground_is_not_reached_through(t)
	_test_a_closure_may_not_cut_the_days_narrow_target_off(t)
	_test_an_area_is_reached_only_by_a_calm_tile_of_it_that_is_reached(t)

## `third_joined`: whether the sidewalk reaches the third park, or ends before it and leaves it
## walled in by buildings.
func _map(calm: Array[Vector2i], third_joined: bool) -> CityMap:
	var map := _CalmMap.new(Vector2i(WIDTH, HEIGHT), calm)
	map.fill_rect(Rect2i(0, 0, WIDTH, HEIGHT), GameEnums.TileType.BUILDING)
	map.fill_rect(Rect2i(0, 3, WIDTH if third_joined else 32, 3), GameEnums.TileType.SIDEWALK)
	var blocks: Array[Vector2i] = [BLOCK_A, BLOCK_B, BLOCK_C]
	for block: Vector2i in blocks:
		map.fill_rect(CityMap.block_rect(block), GameEnums.TileType.PARK)
	map.lay_home(Rect2i(0, 2, 1, 1))
	return map

func _blocks(blocks: Array[Vector2i]) -> Array[Vector2i]:
	return blocks

func _test_one_area_left_open_is_refused(t: TestRunner) -> void:
	var calm: Array[Vector2i] = [BLOCK_A, BLOCK_B]
	var shut := ClosurePlanner.calm_to_shut(_map(calm, true), _blocks([BLOCK_A]))
	t.check(shut.is_empty(),
			"with two calm areas, shutting one would leave one open, so it stays open (%s)" % [shut])

## The control: with a third area there is somewhere else to go, so the same request is granted.
## Without it the refusals below could be a planner that shuts nothing.
func _test_three_reachable_areas_let_one_be_shut(t: TestRunner) -> void:
	var calm: Array[Vector2i] = [BLOCK_A, BLOCK_B, BLOCK_C]
	var shut := ClosurePlanner.calm_to_shut(_map(calm, true), _blocks([BLOCK_A]))
	t.check(shut == _blocks([BLOCK_A]),
			"with three reachable calm areas the one she used is shut (%s)" % [shut])

## Three areas are open but one is walled in, so shutting the first leaves one reachable.
func _test_an_area_that_leaves_one_reachable_is_refused(t: TestRunner) -> void:
	var calm: Array[Vector2i] = [BLOCK_A, BLOCK_B, BLOCK_C]
	var shut := ClosurePlanner.calm_to_shut(_map(calm, false), _blocks([BLOCK_A]))
	t.check(shut.is_empty(),
			"shutting the area leaves one reachable of the three, so it stays open (%s)" % [shut])

func _test_the_second_of_two_is_refused(t: TestRunner) -> void:
	var calm: Array[Vector2i] = [BLOCK_A, BLOCK_B, BLOCK_C]
	var shut := ClosurePlanner.calm_to_shut(_map(calm, true), _blocks([BLOCK_A, BLOCK_B]))
	t.check(shut == _blocks([BLOCK_A]),
			"of two used areas only the first is shut, the second would leave one (%s)" % [shut])

# --------------------------------------------------- the judgement of a closure ---

## `ClosurePlanner._invariant_holds()`, the judgement every candidate closure goes through: private,
## with `plan_day()` its one public caller, which plans a whole day over a route tree and a region plan.
## The cases ask it directly because what they hold is its answer for the ground it is handed, on the
## strip of sidewalk of `_map()`, with no closure candidates, tree or day built round it.
func _holds(map: CityMap, places: Array[Array]) -> bool:
	var grid := ReachabilityGrid.build(map)
	return ClosurePlanner._invariant_holds(map, grid, ClosurePlanner.calm_areas(map), {}, places)

## Today's closed ground (a fenced park's) is ground she cannot reach through: with the second and third
## parks closed only the first stands reachable and the judgement refuses, with only the third closed
## two stand and it holds.
func _test_a_fenced_parks_closed_ground_is_not_reached_through(t: TestRunner) -> void:
	var calm: Array[Vector2i] = [BLOCK_A, BLOCK_B, BLOCK_C]
	var third_only := _closed_ground([BLOCK_C] as Array[Vector2i])
	var second_and_third := _closed_ground([BLOCK_B, BLOCK_C] as Array[Vector2i])
	var none: Array[Array] = []
	t.check(_holds(_closed_map(calm, third_only), none),
			"with the third park closed two parks are still reachable")
	t.check(not _holds(_closed_map(calm, second_and_third), none),
			"with the second and third closed one park is reachable, and a closure is refused")

## A place the day sends her to (the pool of its narrow target) must keep one tile reached: a place
## walled in by buildings is refused, and the same judgement with the place on the strip holds.
func _test_a_closure_may_not_cut_the_days_narrow_target_off(t: TestRunner) -> void:
	var calm: Array[Vector2i] = [BLOCK_A, BLOCK_B]
	var map := _map(calm, true)
	var open_place: Array[Array] = [[Vector2i(10, 4)]]
	var walled_in_place: Array[Array] = [[Vector2i(10, 15)]]
	t.check(_holds(map, open_place), "a place on the strip is reached, so the judgement holds")
	t.check(not _holds(map, walled_in_place),
			"a place walled in by buildings is not reached, so a closure is refused")

## An area counts as reached only when a calm tile of it is reached: two areas that are calm, one of
## them walled in, are one reachable area and not two.
func _test_an_area_is_reached_only_by_a_calm_tile_of_it_that_is_reached(t: TestRunner) -> void:
	var calm: Array[Vector2i] = [BLOCK_A, BLOCK_C]
	var none: Array[Array] = []
	t.check(_holds(_map(calm, true), none), "with both areas joined to the strip two are reachable")
	t.check(not _holds(_map(calm, false), none),
			"with the second walled in only one is reachable, and a closure is refused")

func _closed_ground(blocks: Array[Vector2i]) -> Dictionary:
	var closed := {}
	for block in blocks:
		var rect := CityMap.block_rect(block)
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				closed[Vector2i(x, y)] = true
	return closed

func _closed_map(calm: Array[Vector2i], closed: Dictionary) -> CityMap:
	var map := _ClosedMap.new(Vector2i(WIDTH, HEIGHT), calm, closed)
	map.fill_rect(Rect2i(0, 0, WIDTH, HEIGHT), GameEnums.TileType.BUILDING)
	map.fill_rect(Rect2i(0, 3, WIDTH, 3), GameEnums.TileType.SIDEWALK)
	var blocks: Array[Vector2i] = [BLOCK_A, BLOCK_B, BLOCK_C]
	for block: Vector2i in blocks:
		map.fill_rect(CityMap.block_rect(block), GameEnums.TileType.PARK)
	map.lay_home(Rect2i(0, 2, 1, 1))
	return map
