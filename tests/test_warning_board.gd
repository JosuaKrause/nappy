extends RefCounted
## **`WarningBoard.send_from_out_of_sight()`**: a pursuer sent at her from out of her sight comes only from a start his
## search answers, one it answers none for is owed and asked again as she walks on, and the start his badge chose is held
## while it is still one, else his search is asked again. The search is each case's own, in place of `SpawnSiting`'s; the
## siting that judges the start held is over open ground, with a door's body where a case needs one.

const HER := Vector2(1000.0, 1000.0)
const STEP := 0.1

## One send watched: what the search answers, how often it was asked, how often he came and his badge first went up.
class Watched:
	extends RefCounted
	var open_from := HER.x
	var shut := false
	## The body of a district's door, none where it has no reach.
	var door := Vector2.ZERO
	var door_reach := 0.0
	var asked := 0
	var came: Array[Vector2] = []
	var went_up := 0

	func search(standing: Vector2, _prefer: Vector2) -> SpawnSiting.Start:
		asked += 1
		return SpawnSiting.Start.new(standing + Vector2.UP * 300.0, true) if standing.x >= open_from and not shut \
				else SpawnSiting.Start.new()

	func arrive(place: Vector2, _standing: Vector2, _start: SpawnSiting.Start) -> void:
		came.append(place)

	func region() -> SpawnSiting.Region:
		var today := SpawnSiting.Region.new()
		if door_reach > 0.0:
			today.centres.append(door)
			today.radii.append(door_reach)
		return today

	func badge() -> void:
		went_up += 1

func run(t: TestRunner) -> void:
	_test_one_with_no_open_way_is_asked_again_as_she_walks_on(t)
	_test_a_badge_once_up_brings_him_from_where_it_chose(t)
	_test_one_whose_place_she_walks_into_view_is_looked_for_again(t)
	_test_one_with_a_door_on_his_way_now_is_looked_for_again(t)
	_test_a_badge_with_no_start_left_waits_and_then_owes_him(t)
	_test_nobody_is_owed_past_the_day(t)

func _board() -> WarningBoard:
	return WarningBoard.new(EventWorld.new(EventSurroundings.new().reading(Shipped.rows())))

func _send(board: WarningBoard, watched: Watched) -> void:
	board.send_from_out_of_sight(Shipped.rows().by_id("robber_giving_chase"), HER,
			SpawnSiting.new(null, null, Callable(), watched.region), watched.search, watched.arrive,
			watched.badge)

## Runs the board for `seconds` with her standing at `here`.
func _stand(board: WarningBoard, here: Vector2, seconds: float) -> void:
	for _tick in roundi(seconds / STEP):
		board.run(STEP, here)

func _test_one_with_no_open_way_is_asked_again_as_she_walks_on(t: TestRunner) -> void:
	var board := _board()
	var watched := Watched.new()
	watched.open_from = HER.x + 100.0
	_send(board, watched)
	_stand(board, HER, 5.0)
	t.check(watched.asked == 1 and board.pending_warnings().is_empty(),
			"with no open way no badge goes up, and standing still he is not asked again (%d)" % watched.asked)
	_stand(board, HER + Vector2.RIGHT * 50.0, 5.0)
	t.check(watched.asked == 2 and watched.went_up == 0, "a tile on he is asked once more (%d)" % watched.asked)
	_stand(board, HER + Vector2.RIGHT * 120.0, 5.0)
	t.check(watched.went_up == 1 and watched.came == [HER + Vector2(120.0, -300.0)],
			"and he comes under his badge from where his way is open (%d, %s)" % [watched.went_up, watched.came])
	_stand(board, HER + Vector2.RIGHT * 400.0, 5.0)
	t.check(watched.came.size() == 1, "once")

func _test_a_badge_once_up_brings_him_from_where_it_chose(t: TestRunner) -> void:
	var board := _board()
	var watched := Watched.new()
	_send(board, watched)
	t.check(board.pending_warnings().size() == 1, "his way open, his badge is up at once")
	watched.open_from = INF
	_stand(board, HER + Vector2.RIGHT * 100.0, 5.0)
	t.check(watched.came == [HER + Vector2.UP * 300.0] and watched.went_up == 1,
			"shut and walked away from under it, he starts where the badge chose (%s)" % [watched.came])

func _test_one_whose_place_she_walks_into_view_is_looked_for_again(t: TestRunner) -> void:
	var board := _board()
	var watched := Watched.new()
	_send(board, watched)
	var walked_to := HER + Vector2.UP * 250.0
	_stand(board, walked_to, 5.0)
	t.check(watched.asked == 2 and watched.came == [walked_to + Vector2.UP * 300.0],
			"walked up to the place, he comes from where his search finds him a start now (%s)" % [watched.came])

func _test_one_with_a_door_on_his_way_now_is_looked_for_again(t: TestRunner) -> void:
	var board := _board()
	var watched := Watched.new()
	_send(board, watched)
	# She goes round the door while the badge is up: the place is still out of her sight, and his run at her from it goes
	# through the door's body.
	var here := HER + Vector2(200.0, 0.0)
	watched.door = HER + Vector2(100.0, -150.0)
	watched.door_reach = 20.0
	_stand(board, here, 5.0)
	t.check(watched.came == [here + Vector2.UP * 300.0], "he does not come through the door (%s)" % [watched.came])

func _test_a_badge_with_no_start_left_waits_and_then_owes_him(t: TestRunner) -> void:
	var board := _board()
	var watched := Watched.new()
	_send(board, watched)
	var alone := Shipped.rows().by_id("robber_giving_chase").warned_for()
	var in_view := HER + Vector2.UP * 250.0
	watched.shut = true
	_stand(board, in_view, alone + STEP * 2.0)
	t.check(board.pending_warnings().size() == 1 and watched.asked == 2 and watched.came.is_empty(),
			"with no start from where she is now the badge waits (%d)" % watched.asked)
	_stand(board, in_view, alone)
	t.check(board.pending_warnings().is_empty() and watched.asked == 2,
			"as long again at most, not asked again while she stands (%d)" % watched.asked)
	watched.shut = false
	_stand(board, in_view + Vector2.UP * 40.0, 5.0)
	t.check(watched.came.size() == 1 and watched.went_up == 1, "he is owed, comes as she walks on, and is counted once (%d, %d)"
			% [watched.came.size(), watched.went_up])

func _test_nobody_is_owed_past_the_day(t: TestRunner) -> void:
	var board := _board()
	var watched := Watched.new()
	watched.open_from = INF
	_send(board, watched)
	board.clear()
	watched.open_from = 0.0
	_stand(board, HER + Vector2.RIGHT * 120.0, 5.0)
	t.check(watched.asked == 1 and watched.came.is_empty(), "a day over owes nobody")
