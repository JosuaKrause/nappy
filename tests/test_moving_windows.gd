extends RefCounted
## **What moves behind a house's windows, from the house to the node that shows it**: `RoomRunner` with real `Building`s,
## since what wins over a mover (the power, a fire's soot, boards, the light) is the house's answer and what the runner owes
## is that its node shows that answer in the same step. What a house deals is `test_window_deal.gd`'s.

const FrontReads := preload("res://tests/front_reads.gd")

## A front's drawer that keeps what is laid in a window.
class Drawer extends FrontDrawer:
	var laid: Array[StringName] = []

	## Overrides FrontDrawer.lay_in_a_window.
	func lay_in_a_window(_canvas: CanvasItem, piece: RoomMoves.Piece, _corner: Vector2) -> void:
		laid.append(piece.picture())

const VIEW := Rect2(-400.0, -400.0, 800.0, 800.0)
const FLOORS := 3

var _view := VIEW

func run(t: TestRunner) -> void:
	await _test_what_happens_to_a_house_wins(t)
	await _test_it_runs_what_is_in_view(t)

func _house(t: TestRunner, at: Vector2, variant: int) -> Building:
	var building := FrontReads.new_building()
	building.let_rooms_move()
	building.position = at
	var tiles := Vector2i(12, FLOORS * FrontGrid.FLOOR_TILES + 2)
	building.stand_on(Rect2i(Vector2i.ZERO, tiles), Vector2(tiles) * Building.TILE, variant,
			GameEnums.BlockPurpose.RESIDENTIAL, FLOORS * FrontGrid.FLOOR_TILES * Building.TILE)
	t.add_child(building)
	return building

## A house with a pot on some stove, which steams without a rest, at `at`.
func _house_with_a_pot(t: TestRunner, at: Vector2) -> Building:
	for variant in 200:
		var building := _house(t, at, variant)
		for cell in building.windows_that_may_move():
			if _steams(building, cell):
				return building
		building.free()
	return null

func _steams(building: Building, cell: Vector2i) -> bool:
	var piece := building.seen_moving_in(cell, 0.0)
	return piece != null and String(piece.picture()).contains("pot_")

func _runner(t: TestRunner, houses: Array[Building], drawer: FrontDrawer) -> RoomRunner:
	var runner := RoomRunner.new(houses, func() -> Rect2: return _view, drawer)
	t.add_child(runner)
	return runner

func _windows_on(building: Building) -> Array[RoomRunner.MovingWindow]:
	var found: Array[RoomRunner.MovingWindow] = []
	for child in building.get_children():
		if child is RoomRunner.MovingWindow:
			found.append(child as RoomRunner.MovingWindow)
	return found

func _something_shows_on(building: Building) -> bool:
	return _windows_on(building).any(func(window: RoomRunner.MovingWindow) -> bool: return window.shown() != &"")

## Lets frames pass until `met` holds, a few seconds at the most, and says whether it does.
func _until(t: TestRunner, met: Callable) -> bool:
	var by := Time.get_ticks_msec() + 4000
	while not met.call() and Time.get_ticks_msec() < by:
		await t.get_tree().process_frame
	return met.call()

func _frames(t: TestRunner, count: int) -> void:
	for frame in count:
		await t.get_tree().process_frame

func _test_what_happens_to_a_house_wins(t: TestRunner) -> void:
	_view = VIEW
	var house := _house_with_a_pot(t, Vector2.ZERO)
	var drawer := Drawer.new(AtlasLibrary.new())
	var houses: Array[Building] = [house]
	var runner := _runner(t, houses, drawer)
	var shows := func() -> bool: return _something_shows_on(house)
	t.check(await _until(t, shows), "something moves behind a lit window")
	t.check(await _until(t, func() -> bool: return not drawer.laid.is_empty()), "what is seen there is laid over the window")
	house.switch_power(false)
	await _frames(t, 2)
	t.check(not _something_shows_on(house), "with the power out every window is as the front has it at once")
	house.switch_power(true)
	t.check(await _until(t, shows), "it goes on with the power back")
	for condition: Building.Condition in [Building.Condition.BURNT, Building.Condition.BOARDED]:
		house.show_condition(condition)
		await _frames(t, 2)
		t.check(not _something_shows_on(house), "nothing moves in a house that is %s" % Building.Condition.find_key(condition))
	house.show_condition(Building.Condition.LIVED_IN)
	t.check(await _until(t, shows), "it moves again in a house lived in")
	t.get_tree().paused = true
	var before := drawer.laid.size()
	await _frames(t, 30)
	t.get_tree().paused = false
	t.check(drawer.laid.size() <= before + 1, "it stands still with the game")
	runner.free()
	house.free()

func _test_it_runs_what_is_in_view(t: TestRunner) -> void:
	_view = VIEW
	var near := _house_with_a_pot(t, Vector2.ZERO)
	var far := _house_with_a_pot(t, Vector2(6000.0, 0.0))
	var houses: Array[Building] = [near, far]
	var runner := _runner(t, houses, Drawer.new(AtlasLibrary.new()))
	t.check(await _until(t, func() -> bool: return _windows_on(near).size() == near.windows_that_may_move().size()),
			"a node for each window in view")
	t.check(_windows_on(far).is_empty(), "and none out of view")
	var first := _windows_on(near)
	_view = Rect2(VIEW.position + far.position, VIEW.size)
	t.check(await _until(t, func() -> bool: return _windows_on(far).size() == far.windows_that_may_move().size()),
			"the windows that come into view have theirs")
	t.check(_windows_on(near).is_empty(), "those that left have none")
	t.check(_windows_on(far).any(func(window: RoomRunner.MovingWindow) -> bool: return window in first), "a node that left the view is taken for one that came")
	runner.free()
	near.free()
	far.free()
