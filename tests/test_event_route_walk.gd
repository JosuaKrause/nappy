extends RefCounted
## `EventRouteWalk`, at the end of a route worked out as it goes: a row told a way on
## (`EventInstance.go_on_by()`) is given a further leg there while she could be watching it, and goes
## on, still the event it was; out of her sight it ends its route; a row told none ends its route
## where it ends whatever its row (a copy of a row the director sends, as day 13's column is); and a
## row that paces a beat never asks.
##
## The route walk is a behaviour an event is composed of (`EventBehaviours.compose()`), handed its
## figure, so it is driven through an `EventInstance` out of the tree on open ground, stepped by hand,
## with a fake way on (`FakeWayOn`) and where she is told by hand (`WhereSheIs`).
##
## **And a route that stops to look at her** (`RouteSpec.stopping_to_look()`), on the dog walker as lesson
## (3)'s send hands him out: he stands once a share of him is in her view, for his stop, and walks on and
## never stands twice; he walks on the moment she is inside his noise; he stands only off a crossing; a stand
## carried out of the world is finished and not begun again; and with nobody looking he never stands. No case
## names the stop's seconds or its share: each reads them off his row.

const STEP := 1.0 / 60.0
const TILE := Tuning.TILE_SIZE

## **A way on that answers a live leg straight on**, three tiles down the way it is asked about, and
## records what it was asked; and no leg to leave by, so a row that leaves falls to the way out every
## event has.
class FakeWayOn extends WayOn:
	var asked: Array[Array] = []

	func _init() -> void:
		super(null, null, null)

	## Overrides WayOn.next_leg.
	func next_leg(_row: EventDef, at: Vector2, heading: Vector2, her: Vector2) -> PackedVector2Array:
		asked.append([at, heading, her])
		return PackedVector2Array([at, at + heading * 3.0 * TILE])

	## Overrides WayOn.leg_to_leave_by.
	func leg_to_leave_by(_row: EventDef, _at: Vector2, _heading: Vector2,
			_her: Vector2) -> PackedVector2Array:
		return PackedVector2Array()

func run(t: TestRunner) -> void:
	_test_told_a_way_on_and_watched_it_goes_on(t)
	_test_out_of_her_sight_it_ends_its_route(t)
	_test_told_none_it_ends_its_route_whatever_its_row(t)
	_test_a_pacing_row_never_asks(t)
	_test_he_stands_once_a_share_of_him_is_in_her_view_and_walks_on(t)
	_test_he_walks_on_the_moment_she_is_inside_his_noise(t)
	_test_he_stands_only_off_a_crossing(t)
	_test_a_stand_carried_out_of_the_world_is_finished_not_begun_again(t)
	_test_with_nobody_looking_he_never_stands(t)
	_test_a_player_who_stands_two_seconds_is_not_come_up_to_inside_his_noise(t)
	_test_a_player_who_follows_the_line_is_not_come_up_to_inside_his_noise(t)

## The convoy the director sends, on a two-tile route east, live past its telegraph.
static func _convoy(where: WhereSheIs, way_on: WayOn) -> EventInstance:
	var def := Shipped.rows().by_id("military_convoy").as_sent_ahead()
	var instance := EventInstance.new()
	var path := PackedVector2Array([Vector2.ZERO, Vector2(2.0 * TILE, 0.0)])
	instance.setup(def, path[0], path, Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).hearing(where))
	instance.restore(EventSave.new(maxf(def.telegraphs_for(), 0.01) + 0.05, 0.0))
	if way_on:
		instance.go_on_by(way_on)
	return instance

## Steps `instance` for `seconds` with her standing at `her`.
static func _step(instance: EventInstance, where: WhereSheIs, her: Vector2, seconds: float) -> void:
	for _i in int(seconds / STEP):
		where.tell(her)
		instance.step(STEP)

## Told a way on, with her beside its route: at the end of its route it asks for a leg from where it
## stands, the way it drives, with her place, and goes on down it still live, well past where its
## route ended.
func _test_told_a_way_on_and_watched_it_goes_on(t: TestRunner) -> void:
	var where := WhereSheIs.new()
	var way_on := FakeWayOn.new()
	var instance := _convoy(where, way_on)
	var her := Vector2(TILE, 2.0 * TILE)
	_step(instance, where, her, 1.0)
	t.check(not way_on.asked.is_empty(), "at the end of its route it asks for a further leg")
	if way_on.asked.is_empty():
		instance.free()
		return
	var first: Array = way_on.asked[0]
	t.check((first[0] as Vector2).is_equal_approx(Vector2(2.0 * TILE, 0.0))
			and (first[1] as Vector2).is_equal_approx(Vector2.RIGHT)
			and (first[2] as Vector2).is_equal_approx(her),
			"from where its route ended, the way it drives, with her place: %s" % [first])
	t.check(not instance.is_on_its_way_out() and not instance.is_gone()
			and instance.position.x > 3.0 * TILE,
			"and goes on down it, still the event it was (%.0fpx along)" % instance.position.x)
	instance.free()

## Told a way on, with her further from its route's end than `Tuning.OUT_OF_SIGHT`: it asks nothing
## and ends its route, leaving.
func _test_out_of_her_sight_it_ends_its_route(t: TestRunner) -> void:
	var where := WhereSheIs.new()
	var way_on := FakeWayOn.new()
	var instance := _convoy(where, way_on)
	_step(instance, where, Vector2(-Tuning.OUT_OF_SIGHT - 4.0 * TILE, 0.0), 1.0)
	t.check(way_on.asked.is_empty() and (instance.is_on_its_way_out() or instance.is_gone()),
			"out of her sight it asks nothing (%d) and ends its route" % way_on.asked.size())
	instance.free()

## Told none, with her beside its route: it ends its route where it ends. Its row is the copy the
## director sends (`EventDef.is_sent_ahead()`), as every copy of the row is, day 13's column and the
## escape's trucks among them: going on is told to the instance, never read off its row.
func _test_told_none_it_ends_its_route_whatever_its_row(t: TestRunner) -> void:
	var where := WhereSheIs.new()
	var instance := _convoy(where, null)
	t.check(instance.row().is_sent_ahead(), "its row is one the director sends")
	_step(instance, where, Vector2(TILE, 2.0 * TILE), 1.0)
	t.check(instance.is_on_its_way_out() or instance.is_gone(),
			"and told no way on, it ends its route where it ends")
	instance.free()

## A row that paces a beat (the raid's car, the patrol pacing) told a way on never asks: its route
## folds back and forth and has no end to go on from.
func _test_a_pacing_row_never_asks(t: TestRunner) -> void:
	var patrol := Shipped.rows().by_id("police_patrol")
	var folding := patrol.redraft()
	folding.route(patrol.route().pacing())
	var pacing := folding.build()
	var where := WhereSheIs.new()
	var way_on := FakeWayOn.new()
	var instance := EventInstance.new()
	var beat := PackedVector2Array([Vector2.ZERO, Vector2(2.0 * TILE, 0.0)])
	instance.setup(pacing, beat[0], beat, Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).hearing(where))
	instance.restore(EventSave.new(maxf(pacing.telegraphs_for(), 0.01) + 0.05, 0.0))
	instance.go_on_by(way_on)
	_step(instance, where, Vector2(TILE, 4.0 * TILE), 4.0)
	t.check(way_on.asked.is_empty() and not instance.is_on_its_way_out(),
			"a pacing row told a way on never asks (%d) and paces on" % way_on.asked.size())
	instance.free()


# ------------------------------------------------------------------ the stop to look ---

## Where the middle of her view is: he walks east along the x axis from `STOP_PATH_START` toward it, so the
## first of him comes into view at its west edge.
const HER_AT := Vector2(300.0, 0.0)
const STOP_PATH_START := -200.0

## A map of streets whose columns `crossing_columns` are a crosswalk and the rest sidewalk: the street questions
## a stop to look reads (`WorldMap.is_street()`, `is_carriageway()`, `is_crossing()`).
class CrossingMap extends WorldMap:
	var crossing_columns: Array[int] = []

	## Overrides WorldMap.is_street.
	func is_street(_tile: Vector2i) -> bool:
		return true

	## Overrides WorldMap.is_carriageway.
	func is_carriageway(tile: Vector2i) -> bool:
		return crossing_columns.has(tile.x)

	## Overrides WorldMap.is_crossing.
	func is_crossing(tile: Vector2i) -> bool:
		return crossing_columns.has(tile.x)

## The dog walker as lesson (3)'s send hands him out going to the park: the director's copy with his stop,
## walking east from `STOP_PATH_START` on `map` (open ground where none), his telegraph spent.
static func _dog_walker(where: WhereSheIs, map: WorldMap = null) -> EventInstance:
	var def := Shipped.rows().by_id("dog_walker").as_sent_ahead().as_stopping_to_look(
			EventDirector.LESSON_WALKER_STOP_SECONDS, EventDirector.LESSON_WALKER_STOP_SHARE)
	var path := PackedVector2Array([Vector2(STOP_PATH_START, 0.0), Vector2(2000.0, 0.0)])
	var surroundings := EventSurroundings.new().reading(Shipped.rows()).hearing(where)
	if map != null:
		surroundings.on(map)
	var instance := EventInstance.new()
	instance.setup(def, path[0], path, Vector2.RIGHT, surroundings)
	instance.restore(EventSave.new(maxf(def.telegraphs_for(), 0.01) + 0.05, 0.0))
	return instance

## One tick of `instance` with her at `her` seeing through `view`; how far it moved.
static func _tick(instance: EventInstance, where: WhereSheIs, her: Vector2, view: VisibleView) -> float:
	var before := instance.position
	where.tell(her, Vector2.INF, view)
	instance.step(STEP)
	return instance.position.distance_to(before)

## What a walker at his speed covers in one tick.
static func _pace(instance: EventInstance) -> float:
	return instance.row().route().speed() * STEP

## **He stands once a share of him is in her view, for his stop, and walks on; he does not stand twice.** He
## walks toward a view he starts outside of: before enough of his box is inside it he covers his speed times
## the time; from the tick enough of it is, his place does not change until his stop has run; then he covers his
## speed times the time again, and the view taken off him and put back does not stop him a second time.
func _test_he_stands_once_a_share_of_him_is_in_her_view_and_walks_on(t: TestRunner) -> void:
	var where := WhereSheIs.new()
	var instance := _dog_walker(where)
	var view := VisibleView.around(HER_AT, null)
	var share := instance.row().route().looks_from_share()
	var stop := instance.row().route().looks_for()
	var pace := _pace(instance)
	var moved: Array[bool] = []
	var shares: Array[float] = []
	for _i in int((stop + 12.0) / STEP):
		moved.append(_tick(instance, where, HER_AT, view) > pace * 0.5)
		shares.append(view.share_of(instance.drawn_rect()))
	var first := moved.find(false)
	t.check(first > 1, "he walks to his place first (first tick standing: %d)" % first)
	if first < 2:
		instance.free()
		return
	t.check(shares[first - 1] >= share and shares[first - 2] < share,
			"he stands on the tick after enough of him is in view (%.2f then %.2f of his box, from %.2f)"
			% [shares[first - 2], shares[first - 1], share])
	var standing := 0
	while first + standing < moved.size() and not moved[first + standing]:
		standing += 1
	t.check(absf(float(standing) * STEP - stop) <= 2.0 * STEP,
			"he stands for his stop (%.2f s of %.2f s)" % [float(standing) * STEP, stop])
	var after := moved.slice(first + standing)
	t.check(not after.is_empty() and not after.has(false),
			"and walks on to the end of the walk, never standing a second time")
	instance.free()
	# The view taken off him and put back after he has walked on does not stop him again.
	var again := _dog_walker(where)
	var ticks := 0
	while ticks < int(40.0 / STEP) and _tick(again, where, HER_AT, view) > pace * 0.5:
		ticks += 1
	for _i in int((stop + 0.5) / STEP):
		_tick(again, where, HER_AT, view)
	var walked := true
	for i in 120:
		var seen := view if i % 40 < 20 else null
		walked = walked and _tick(again, where, HER_AT, seen) > pace * 0.5
	t.check(walked, "the view taken off him and put back stops him no more")
	again.free()

## **She comes inside his noise while he stands: he walks on.** The stop is for her to turn in, and a pass of a
## dog walker who walks is the price `docs/COSTS.md` has for the row.
func _test_he_walks_on_the_moment_she_is_inside_his_noise(t: TestRunner) -> void:
	var where := WhereSheIs.new()
	var instance := _dog_walker(where)
	var view := VisibleView.around(HER_AT, null)
	var pace := _pace(instance)
	var ticks := 0
	while ticks < int(30.0 / STEP) and _tick(instance, where, HER_AT, view) > pace * 0.5:
		ticks += 1
	t.check(ticks < int(30.0 / STEP), "he stands")
	for _i in int(0.5 / STEP):
		_tick(instance, where, HER_AT, view)
	var near := instance.position + Vector2(instance.row().heard_within() * 0.5, 0.0)
	var walked := true
	for _i in int(0.5 / STEP):
		walked = walked and _tick(instance, where, near, view) > pace * 0.5
	t.check(walked, "she inside his noise, he walks on though his stop has not run")
	for _i in int(1.0 / STEP):
		walked = walked and _tick(instance, where, HER_AT, view) > pace * 0.5
	t.check(walked, "and stands no more once she is out of it again: he has had his look")
	instance.free()

## **He stands only off a crossing**: a share of him comes into view while he is on a crosswalk, he walks on over
## it and stands on the first tile past it, his place changing every tick on the crossing and not on the tile after.
func _test_he_stands_only_off_a_crossing(t: TestRunner) -> void:
	var map := CrossingMap.new()
	map.crossing_columns = [4, 5]
	var where := WhereSheIs.new()
	var instance := _dog_walker(where, map)
	# The west edge of her view lies where he is on the crosswalk when enough of him is in it.
	var west := float(4 * TILE) + 0.5 * TILE
	var her := Vector2(west + Tuning.VIEW_HALF_EXTENT.x, 0.0)
	var view := VisibleView.around(her, null)
	var pace := _pace(instance)
	var places: Array[Vector2] = []
	var moved: Array[bool] = []
	for _i in int(20.0 / STEP):
		moved.append(_tick(instance, where, her, view) > pace * 0.5)
		places.append(instance.position)
	var first := moved.find(false)
	t.check(first > 0, "he stands (first tick standing: %d)" % first)
	if first > 0:
		var tile := map.world_to_tile(places[first])
		t.check(not map.is_crossing(tile) and places[first].x >= float(6 * TILE),
				"on the first tile past the crosswalk and not on it (%v, tile %v)" % [places[first], tile])
	instance.free()

## **A stand carried out of the world is finished, not begun again**: saved a second into his stand and put back
## into a fresh instance in her view, he stands the rest and no longer; one saved after his stand does not stand.
func _test_a_stand_carried_out_of_the_world_is_finished_not_begun_again(t: TestRunner) -> void:
	var where := WhereSheIs.new()
	var instance := _dog_walker(where)
	var view := VisibleView.around(HER_AT, null)
	var stop := instance.row().route().looks_for()
	var pace := _pace(instance)
	var ticks := 0
	while ticks < int(30.0 / STEP) and _tick(instance, where, HER_AT, view) > pace * 0.5:
		ticks += 1
	for _i in int(1.0 / STEP):
		_tick(instance, where, HER_AT, view)
	var mid_stand := instance.save()
	var fresh := _dog_walker(where)
	fresh.restore(mid_stand)
	var standing := 0
	while standing < int((stop + 2.0) / STEP) and _tick(fresh, where, HER_AT, view) <= pace * 0.5:
		standing += 1
	t.check(standing > 0 and absf(float(standing) * STEP - (stop - 1.0)) <= 3.0 * STEP,
			"restored a second into his stop he stands the rest of it (%.2f s of %.2f s)"
			% [float(standing) * STEP, stop - 1.0])
	var after := fresh.save()
	var later := _dog_walker(where)
	later.restore(after)
	t.check(_tick(later, where, HER_AT, view) > pace * 0.5,
			"restored after his stop he does not stand again")
	instance.free()
	fresh.free()
	later.free()

## **With nobody looking he never stands**: no view told, he covers his speed times the time all the way. A row
## in a rig that hands no view is not a row she has seen.
func _test_with_nobody_looking_he_never_stands(t: TestRunner) -> void:
	var where := WhereSheIs.new()
	var instance := _dog_walker(where)
	var pace := _pace(instance)
	var walked := true
	for _i in int(10.0 / STEP):
		walked = walked and _tick(instance, where, HER_AT, null) > pace * 0.5
	t.check(walked, "told no view, he never stands")
	instance.free()

## The stop the committed walks were played with, seconds and the share of him in view: the walk's own, since where she
## goes in it answers that stop, and not the one the director hands out.
const REPLAYED_STOP_SECONDS := 2.5
const REPLAYED_STOP_SHARE := 1.0 / 3.0

## Replays a committed walk of day 1's lesson (3): he is created at `start` and walks `way`, she and the camera's view
## follow the track; how close he comes to her over the replay and the second he first stands.
static func _replay(stops: bool, start: Vector2, way: Vector2, her_track: PackedVector2Array,
		camera_track: PackedVector2Array) -> Dictionary:
	var where := WhereSheIs.new()
	var base := Shipped.rows().by_id("dog_walker").as_sent_ahead()
	var def := base
	if stops:
		def = base.as_stopping_to_look(REPLAYED_STOP_SECONDS, REPLAYED_STOP_SHARE)
	var path := PackedVector2Array([start, start + way * 1200.0])
	var surroundings := EventSurroundings.new().reading(Shipped.rows()).hearing(where)
	var instance := EventInstance.new()
	instance.setup(def, path[0], path, way, surroundings)
	instance.restore(EventSave.new(maxf(def.telegraphs_for(), 0.01) + 0.05, 0.0))
	var closest := INF
	var closest_at := 0.0
	var stood_from := -1.0
	var stood_for := 0.0
	var ticks_per_place := int(DogWalkerTracks.STEP / STEP + 0.5)
	for i in her_track.size():
		var view := VisibleView.around(camera_track[i], null)
		for _j in ticks_per_place:
			var before := instance.position
			where.tell(her_track[i], Vector2.INF, view)
			instance.step(STEP)
			if instance.position.distance_to(before) < _pace(instance) * 0.5:
				stood_for += STEP
				if stood_from < 0.0:
					stood_from = float(i) * DogWalkerTracks.STEP
		var gap := instance.position.distance_to(her_track[i])
		if gap < closest:
			closest = gap
			closest_at = float(i) * DogWalkerTracks.STEP
	var heard := instance.row().heard_within()
	instance.free()
	return {"closest": closest, "closest_at": closest_at, "stood_from": stood_from, "stood_for": stood_for, "heard": heard}

## **A player who stands where his thought finds her is never come up to inside his noise**: seed 2's real walk of
## day 1 (`tests/dog_walker_tracks.gd`: his street runs up the screen, she and the camera's view replayed every tenth of a
## second), him stopping to look. The same walk with the row that has no stop is the control: he comes inside his
## noise of her, so the replay is one that can fail.
func _test_a_player_who_stands_two_seconds_is_not_come_up_to_inside_his_noise(t: TestRunner) -> void:
	var with_stop := _replay(true, DogWalkerTracks.UP_HIS_START, DogWalkerTracks.UP_HIS_WAY,
			DogWalkerTracks.up_her(), DogWalkerTracks.up_camera())
	var without := _replay(false, DogWalkerTracks.UP_HIS_START, DogWalkerTracks.UP_HIS_WAY,
			DogWalkerTracks.up_her(), DogWalkerTracks.up_camera())
	t.check(float(with_stop["closest"]) >= float(with_stop["heard"]),
			"he stops and stays outside his noise of her (%.0f px of %.0f)" % [with_stop["closest"], with_stop["heard"]])
	t.check(float(without["closest"]) < float(without["heard"]),
			"with no stop he comes inside it (%.0f px of %.0f)" % [without["closest"], without["heard"]])

## **A player who follows the drawn line is not come up to inside his noise either**: seed 1's walk, his street running
## down the screen, her turning onto his sidewalk toward him and back.
func _test_a_player_who_follows_the_line_is_not_come_up_to_inside_his_noise(t: TestRunner) -> void:
	var with_stop := _replay(true, DogWalkerTracks.DOWN_HIS_START, DogWalkerTracks.DOWN_HIS_WAY,
			DogWalkerTracks.down_her(), DogWalkerTracks.down_camera())
	var without := _replay(false, DogWalkerTracks.DOWN_HIS_START, DogWalkerTracks.DOWN_HIS_WAY,
			DogWalkerTracks.down_her(), DogWalkerTracks.down_camera())
	t.check(float(with_stop["closest"]) >= float(with_stop["heard"]),
			"he stops and stays outside his noise of her (%.0f px of %.0f)" % [with_stop["closest"], with_stop["heard"]])
	t.check(float(without["closest"]) < float(without["heard"]),
			"with no stop he comes inside it (%.0f px of %.0f)" % [without["closest"], without["heard"]])
