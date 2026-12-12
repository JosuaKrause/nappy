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
## **The map is a real `CityMap` with a hand-drawn tile grid, not a mock of one**, since `calm_to_shut`
## asks the grid itself (`walk_field`, `reaches`, `rect_tiles`) and a fake would have to answer those
## from the same tiles; the one answer a subclass gives is which blocks are calm, which is the day's
## repaint and no part of the planner. It is the hand-drawn shape `test_city_map_calm_reach` uses.
##
## **The map is a hand-drawn lattice, the planner's only collaborator**: a strip of sidewalk with
## the home at its west end, and a park on each of three blocks of the first row, as many of them
## connected to the strip as a case wants. Which blocks are calm is the one answer the mock gives
## (`CityMap.calm_blocks_now()`), the rest is the tiles drawn, swept as the game sweeps them.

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

func run(t: TestRunner) -> void:
	_test_one_area_left_open_is_refused(t)
	_test_three_reachable_areas_let_one_be_shut(t)
	_test_an_area_that_leaves_one_reachable_is_refused(t)
	_test_the_second_of_two_is_refused(t)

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
