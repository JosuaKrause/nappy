extends RefCounted
## `EventDeparture` at a wall and by legs. **At a wall**: what meets one nearly square-on, so that it only slides along
## it by a sliver of its step, takes a way out once it has made no ground for `Navigator.LOOKS_ROUND_AFTER`, and what
## still makes ground along one keeps its way. **By legs**: a row told a way on (`EventInstance.go_on_by()`) leaves by the legs it
## gives (`WayOn.leg_to_leave_by()`), asked again from each leg's end the way it then faces, and is
## held to her sight, so `EventDeparture.LEAVING_GIVES_UP` never ends it beside her; a row told none
## leaves as every row does, and the backstop ends it. A pack of schoolchildren, drawn strung out
## behind its leader, is not gone while its last child could be in her view, nor the street chase
## while the policeman behind the robber could be.
##
## The departure is a behaviour an event is composed of (`EventBehaviours.compose()`), handed its
## figure, so it is driven through an `EventInstance` out of the tree on open ground, stepped by hand,
## with a fake way on (`FakeWayOn`) and where she is told by hand (`WhereSheIs`); the wall is open ground shut from
## one row of tiles on (`WalledGround`). A man shouting whose
## task is done leaves for it (`EventInstance.leave_for_a_completed_task()`) by the same departure.

const STEP := 1.0 / 60.0
const TILE := Tuning.TILE_SIZE

## **A way on that gives no live leg** (`next_leg()`), so its row's route ends where it ends, **and a
## leg to leave by that turns**: a tile on the way it is asked about, then four tiles to that way's
## right, so a departure that walks it turns a quarter turn. Records what it was asked.
class FakeWayOn extends WayOn:
	var asked: Array[Array] = []

	func _init() -> void:
		super(null, null, null)

	## Overrides WayOn.next_leg.
	func next_leg(_row: EventDef, _at: Vector2, _heading: Vector2,
			_her: Vector2) -> PackedVector2Array:
		return PackedVector2Array()

	## Overrides WayOn.leg_to_leave_by.
	func leg_to_leave_by(_row: EventDef, at: Vector2, heading: Vector2,
			_her: Vector2) -> PackedVector2Array:
		asked.append([at, heading])
		var turn := heading.orthogonal() * -1.0
		return PackedVector2Array([at, at + heading * TILE, at + heading * TILE + turn * 4.0 * TILE])

## **A way on that walks straight on**: a leg to leave by four tiles along the way it is asked about,
## so a departure by legs runs on in a straight line.
class StraightWayOn extends WayOn:
	func _init() -> void:
		super(null, null, null)

	## Overrides WayOn.next_leg.
	func next_leg(_row: EventDef, _at: Vector2, _heading: Vector2,
			_her: Vector2) -> PackedVector2Array:
		return PackedVector2Array()

	## Overrides WayOn.leg_to_leave_by.
	func leg_to_leave_by(_row: EventDef, at: Vector2, heading: Vector2,
			_her: Vector2) -> PackedVector2Array:
		return PackedVector2Array([at, at + heading * 4.0 * TILE])

## **A way on that gives nothing**: a road shut before it.
class NoWayOn extends WayOn:
	func _init() -> void:
		super(null, null, null)

	## Overrides WayOn.next_leg.
	func next_leg(_row: EventDef, _at: Vector2, _heading: Vector2,
			_her: Vector2) -> PackedVector2Array:
		return PackedVector2Array()

	## Overrides WayOn.leg_to_leave_by.
	func leg_to_leave_by(_row: EventDef, _at: Vector2, _heading: Vector2,
			_her: Vector2) -> PackedVector2Array:
		return PackedVector2Array()

## **Open ground with a wall across it**: everything below the world's x axis is shut to everybody.
class WalledGround extends WorldMap:
	## Overrides WorldMap.has_ground.
	func has_ground() -> bool:
		return true

	## Overrides WorldMap._ground_lets.
	func _ground_lets(tile: Vector2i, _layers: int) -> bool:
		return tile.y < 0

func run(t: TestRunner) -> void:
	_test_a_wall_met_nearly_square_on_turns_it_onto_a_way_out(t)
	_test_a_wall_it_still_makes_ground_along_leaves_it_its_way(t)
	_test_by_legs_it_is_held_to_her_sight(t)
	_test_a_pack_is_gone_only_once_its_last_child_is_out_of_her_sight(t)
	_test_it_walks_the_legs_it_is_given(t)
	_test_a_long_one_with_no_leg_stands_until_she_is_gone(t)
	_test_told_none_the_backstop_ends_it_beside_her(t)
	_test_a_pacing_yeller_leaves_away_from_her_on_either_half_of_its_beat(t)
	_test_a_completed_tasks_rider_does_not_vanish_while_she_is_watching(t)
	_test_an_ordinary_departure_still_gives_up_at_six_seconds(t)

## A dog a tile above `WalledGround`'s wall, its chase over, leaving `toward`, away from her four tiles behind it.
static func _dog_leaving_toward(where: WhereSheIs, toward: Vector2) -> EventInstance:
	var map := WalledGround.new()
	var at := Vector2(0.0, -TILE)
	where.tell(at - toward * 4.0 * TILE)
	var instance := EventInstance.new()
	instance.setup(Shipped.rows().by_id("charging_dog"), at, PackedVector2Array(), Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).on(map).moving_by(Navigator.new(map)).hearing(where))
	instance.give_up_the_chase()
	return instance

## Running nearly square at a wall it can only slide along it by a fifth of its step, which is no ground
## (`Navigator.makes_ground()`): it goes on like that no longer than a chase does before looking for a way round, and
## then gets away. Fails with a departure that looks for a way out only where no step is left to it, which holds it
## at the wall until `EventDeparture.LEAVING_GIVES_UP`.
func _test_a_wall_met_nearly_square_on_turns_it_onto_a_way_out(t: TestRunner) -> void:
	var where := WhereSheIs.new()
	var toward := Vector2(0.2, 1.0).normalized()
	var dog := _dog_leaving_toward(where, toward)
	var her := dog.position - toward * 4.0 * TILE
	var stood := 0.0
	var longest := 0.0
	var farthest := 0.0
	for _i in int(EventDeparture.LEAVING_GIVES_UP / STEP):
		var from := dog.position
		dog.step(STEP)
		if dog.is_gone():
			break
		var made := Navigator.makes_ground(dog.position - from, dog.departure_speed() * STEP)
		stood = 0.0 if made else stood + STEP
		longest = maxf(longest, stood)
		farthest = maxf(farthest, dog.position.distance_to(her))
	t.check(longest > 0.0, "a dog running at a wall nearly square-on is held by it")
	t.check(longest <= Navigator.LOOKS_ROUND_AFTER + STEP,
			"and makes ground again within the time a chase looks round after (%.2fs without)" % longest)
	t.check(farthest > 10.0 * TILE, "and gets away from her (%.0fpx at the farthest)" % farthest)
	dog.free()

## Running at a wall at a slant that keeps under half of its step along it, it is still making ground, so it slides
## on the way it was going and no way out is planned.
func _test_a_wall_it_still_makes_ground_along_leaves_it_its_way(t: TestRunner) -> void:
	var where := WhereSheIs.new()
	var toward := Vector2(0.5, 1.0).normalized()
	var dog := _dog_leaving_toward(where, toward)
	var start := dog.position
	var clock := Navigator.LOOKS_ROUND_AFTER * 4.0
	for _i in int(clock / STEP):
		dog.step(STEP)
	var slid := dog.departure_speed() * toward.x * clock
	t.check(dog.walks_straight_away() and dog.facing_now().is_equal_approx(toward),
			"a dog sliding along a wall it makes ground at keeps its way: %s" % [dog.facing_now()])
	t.check(dog.position.y < 0.0 and dog.position.x - start.x > slid * 0.9,
			"and is carried along it (%.0fpx of %.0f)" % [dog.position.x - start.x, slid])
	dog.free()

## The convoy the director sends (152px/s, faster than her walk), on a two-tile route east, live past
## its telegraph.
static func _convoy(where: WhereSheIs, way_on: WayOn) -> EventInstance:
	return _down_the_street(Shipped.rows().by_id("military_convoy").as_sent_ahead(), where, way_on)

## `def` on that route.
static func _down_the_street(def: EventDef, where: WhereSheIs, way_on: WayOn) -> EventInstance:
	var instance := EventInstance.new()
	var path := PackedVector2Array([Vector2.ZERO, Vector2(2.0 * TILE, 0.0)])
	instance.setup(def, path[0], path, Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).hearing(where))
	instance.restore(EventSave.new(maxf(def.telegraphs_for(), 0.01) + 0.05, 0.0))
	if way_on:
		instance.go_on_by(way_on)
	return instance

## Told a way on, with her standing beside the end of its route: it leaves, and after twice
## `EventDeparture.LEAVING_GIVES_UP` with her still in sight of it, it is still there. Fails with
## the line that holds a departure by legs to her sight removed.
func _test_by_legs_it_is_held_to_her_sight(t: TestRunner) -> void:
	var where := WhereSheIs.new()
	var instance := _convoy(where, FakeWayOn.new())
	var left := -1.0
	var clock := 0.0
	var gone_near_her := false
	# Beside its road and clear of its side, or it would stand for her.
	var beside := Vector2(0.0, 2.5 * TILE)
	var her := Vector2(2.0 * TILE, 0.0) + beside
	# She walks along beside it, keeping it within her sight.
	for _i in int((EventDeparture.LEAVING_GIVES_UP * 2.0 + 2.0) / STEP):
		where.tell(her)
		instance.step(STEP)
		clock += STEP
		if instance.is_on_its_way_out() and left < 0.0:
			left = clock
		if instance.is_gone():
			gone_near_her = instance.position.distance_to(her) <= Tuning.OUT_OF_SIGHT
			break
		her = her.move_toward(instance.position + beside, Tuning.WALK_SPEED * 1.5 * STEP)
	t.check(left >= 0.0, "it leaves at the end of its route")
	t.check(not gone_near_her and not instance.is_gone(),
			"and %.0fs after, with her in sight of it all the while, it is still there"
			% (clock - left))
	instance.free()

## **A pack of schoolchildren is not gone while its last child could be in her view** *(minty-hedgehog
## 13)*: the children run strung out behind their leader, up to what the row trails
## (`EventDef.out_of_sight_beyond()`, `Tuning.OUT_OF_SIGHT` and the trail), so a pack leaving away
## from her toward the far corner of her view passes `Tuning.OUT_OF_SIGHT`, the corner, with its last
## child still inside it, and is gone only once that child is past it too. Sent ahead of her and
## told a way on, as the director sends it, with her standing where its route began. Fails with the
## departure asking `Tuning.OUT_OF_SIGHT` alone. The street chase is held the same way, its policeman
## running `EventCatalogue.CHASE_TRAIL` behind the robber.
func _test_a_pack_is_gone_only_once_its_last_child_is_out_of_her_sight(t: TestRunner) -> void:
	for id: String in ["schoolchildren", "street_chase"]:
		_gone_only_once_the_last_figure_is_out_of_her_sight(t, id)

## Whether the row `id`, drawn strung out behind the figure where the instance is, is gone only
## once the figure furthest back is out of her sight, as `_test_a_pack_is_gone_only_once_its_last_
## child_is_out_of_her_sight()` says.
func _gone_only_once_the_last_figure_is_out_of_her_sight(t: TestRunner, id: String) -> void:
	var def := Shipped.rows().by_id(id)
	var trail := def.look().trails_behind()
	var way := Vector2(640.0, 360.0).normalized()
	var where := WhereSheIs.new()
	var instance := EventInstance.new()
	var path := PackedVector2Array([Vector2.ZERO, way * 2.0 * TILE])
	instance.setup(def, path[0], path, way,
			EventSurroundings.new().reading(Shipped.rows()).hearing(where))
	instance.arrive_from_its_warning()
	instance.restore(EventSave.new(EventSpawner.age_when_warned(def), 0.0))
	instance.go_on_by(StraightWayOn.new())
	var her := Vector2.ZERO
	var live_past_the_corner := false
	var gone_with_a_child_inside := false
	var gone_at := -1.0
	for _i in int(20.0 / STEP):
		where.tell(her)
		instance.step(STEP)
		var out := instance.position.distance_to(her)
		if instance.is_gone():
			gone_with_a_child_inside = out - trail <= Tuning.OUT_OF_SIGHT
			gone_at = out
			break
		live_past_the_corner = live_past_the_corner or out > Tuning.OUT_OF_SIGHT
	t.check(trail > 0.0 and live_past_the_corner,
			"'%s': its first figure passes the corner of her view, %.0fpx out, and it is still there"
			% [id, Tuning.OUT_OF_SIGHT])
	t.check(gone_at > 0.0 and not gone_with_a_child_inside,
			"'%s': gone only once its last figure, %.0fpx behind the first, is past it too (the first %.0fpx out)"
			% [id, trail, gone_at])
	instance.free()

## Told a way on, it walks the leg it is given, turning a quarter turn onto it, and asks for the next
## from that leg's end the way it then faces.
func _test_it_walks_the_legs_it_is_given(t: TestRunner) -> void:
	var where := WhereSheIs.new()
	var way_on := FakeWayOn.new()
	var instance := _convoy(where, way_on)
	var her := Vector2(TILE, -3.0 * TILE)
	for _i in int(3.0 / STEP):
		where.tell(her)
		instance.step(STEP)
	t.check(way_on.asked.size() >= 2, "it asks for legs to leave by (%d)" % way_on.asked.size())
	if way_on.asked.size() < 2:
		instance.free()
		return
	var first: Array = way_on.asked[0]
	var second: Array = way_on.asked[1]
	var first_end := (first[0] as Vector2) + (first[1] as Vector2) * TILE \
			+ (first[1] as Vector2).orthogonal() * -4.0 * TILE
	t.check((first[1] as Vector2).is_equal_approx(Vector2.RIGHT),
			"the first from where its route ended, the way it drove: %s" % [first])
	t.check((second[0] as Vector2).is_equal_approx(first_end)
			and (second[1] as Vector2).is_equal_approx(Vector2.DOWN),
			"the next from the first leg's end, the way it then faces: %s" % [second])
	instance.free()

## An army truck on its way out with no leg to leave by stands where it is, the way it faced, for as long as she could see it,
## silent, and is gone once she could not: it turns round on no spot and drives over no sidewalk.
func _test_a_long_one_with_no_leg_stands_until_she_is_gone(t: TestRunner) -> void:
	var where := WhereSheIs.new()
	var instance := _convoy(where, NoWayOn.new())
	var her := Vector2(TILE, -3.0 * TILE)
	var stood_at := Vector2.INF
	var turned := false
	for i in int((EventDeparture.LEAVING_GIVES_UP + 2.0) / STEP):
		where.tell(her)
		instance.step(STEP)
		if instance.is_on_its_way_out() and stood_at == Vector2.INF:
			stood_at = instance.position
		turned = turned or not instance.facing_now().is_equal_approx(Vector2.RIGHT)
	t.check(stood_at != Vector2.INF and not turned and not instance.is_gone() and instance.position.distance_to(stood_at) < 8.0
			and instance.current_intensity() == 0.0, "with no way on it stands, silent (%.0fpx on)" % instance.position.distance_to(stood_at))
	where.tell(instance.position + Vector2.RIGHT * 2.0 * Tuning.OUT_OF_SIGHT)
	instance.step(STEP)
	t.check(instance.is_gone(), "and is gone once she is")
	instance.free()

## A cyclist told none, with her beside him as he leaves: the backstop ends it, as it ends every departure not
## held to her sight, and it is gone within `EventDeparture.LEAVING_GIVES_UP` and a second of leaving
## though she could still see it.
func _test_told_none_the_backstop_ends_it_beside_her(t: TestRunner) -> void:
	var where := WhereSheIs.new()
	var instance := _down_the_street(Shipped.rows().by_id("cyclist"), where, null)
	var her := Vector2(2.0 * TILE, TILE)
	var left := -1.0
	var gone := -1.0
	var clock := 0.0
	for _i in int((EventDeparture.LEAVING_GIVES_UP + 4.0) / STEP):
		where.tell(her)
		instance.step(STEP)
		clock += STEP
		if instance.is_on_its_way_out() and left < 0.0:
			left = clock
		if instance.is_gone():
			gone = clock
			break
		her = her.move_toward(instance.position, Tuning.WALK_SPEED * 1.5 * STEP)
	t.check(left >= 0.0 and gone > 0.0 and gone - left <= EventDeparture.LEAVING_GIVES_UP + 1.0,
			"told no way on, it is gone %.1fs after it leaves, with her following" % (gone - left))
	instance.free()

## A pacing row folds a beat back and forth over its path, so "the way it was going" mid-beat
## means something different on each half — walking out toward the far end, or already turned
## round and walking back. `_be_done()`'s own rule ("something on a route carries on the way it
## was going") would carry him at her on whichever half has him walking toward where she is
## standing; `leave_for_a_completed_task()` turns him to leave away from her regardless.
func _test_a_pacing_yeller_leaves_away_from_her_on_either_half_of_its_beat(t: TestRunner) -> void:
	for on_the_second_half: bool in [false, true]:
		var where := WhereSheIs.nowhere()
		var instance := EventInstance.new()
		instance.setup(Shipped.rows().by_id("homeless_yeller"), Vector2.ZERO,
				PackedVector2Array([Vector2.ZERO, Vector2(200.0, 0.0)]), Vector2.RIGHT,
				EventSurroundings.new().reading(Shipped.rows()).hearing(where))
		t.add_child(instance)
		instance.set_process(false)

		# 50px is the beat's first half (walking east); 350px is past the 200px turn, the second
		# half (walking west) — `restore()` puts him that far along his beat, reading it back into a
		# heading and a position without covering any further ground.
		instance.restore(EventSave.new(STEP, 350.0 if on_the_second_half else 50.0))
		var walking := instance.facing_now()
		t.check((walking.x < 0.0) == on_the_second_half,
				"set up walking %s" % ("west, the second half" if on_the_second_half
						else "east, the first half"))
		# Sited ahead of him on his own heading — where "the way it was going" would walk him
		# straight at her if nothing turned him round.
		where.tell(instance.position + walking * 40.0)

		instance.leave_for_a_completed_task()

		t.check(instance.is_on_its_way_out(), "he leaves (%s half)"
				% ("second" if on_the_second_half else "first"))
		t.check(instance.facing_now().dot(walking) < -0.99,
				"and turns to walk away from her rather than along the beat (%s half)"
						% ("second" if on_the_second_half else "first"))
		instance.free()

## Contribution stops the instant he leaves, and he walks rather than vanishing. He does **not**
## pop out of existence mid-screen at `EventDeparture.LEAVING_GIVES_UP` (6.0s) while she is still
## standing right there watching — that backstop is for a departure nobody could be watching (a
## headless rig, a streamed-out day), not for one that starts with her in reach. He only finishes
## once he has actually walked far enough away.
func _test_a_completed_tasks_rider_does_not_vanish_while_she_is_watching(t: TestRunner) -> void:
	var where := WhereSheIs.nowhere()
	var instance := EventInstance.new()
	instance.setup(Shipped.rows().by_id("homeless_yeller"), Vector2.ZERO,
			PackedVector2Array([Vector2.ZERO, Vector2(200.0, 0.0)]), Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).hearing(where))
	t.add_child(instance)
	instance.set_process(false)
	# She stands still for the whole test — the case that used to pop him out of existence
	# mid-screen at the backstop.
	var her := Vector2(20.0, 0.0)
	where.tell(her)
	t.check(instance.current_intensity() > 0.0, "shouting, before the task is done")

	instance.leave_for_a_completed_task()
	t.check(instance.is_on_its_way_out(), "he stops the instant she hands him the note")
	t.close_to(instance.source().contribution_at(instance.global_position), 0.0,
			"and contributes nothing the same frame", 0.001)

	var before := instance.global_position
	var before_distance := before.distance_to(her)
	instance.step(EventDeparture.LEAVING_GIVES_UP)
	t.check(not instance.is_gone(),
			"still leaving past the backstop's own six seconds, since she is still watching")
	t.close_to(instance.source().contribution_at(instance.global_position), 0.0,
			"and still contributes nothing")
	t.check(instance.global_position.distance_to(her) > before_distance,
			"farther away than when he started, not stalled")

	# She still has not moved. At `departs_at` (60px/s) from 20px away, he clears
	# `Tuning.OUT_OF_SIGHT` in well under ten more seconds.
	instance.step(10.0)
	t.check(instance.is_gone(), "gone once he is actually out of sight, not before")
	instance.free()

## The departure's sight rule (`EventDeparture._must_clear_sight`) is set by `leave_for_a_completed_task()`. An ordinary
## departure — `_be_done()` reached with nothing routing it through the resistance, here by his
## giving up (`give_up_the_chase()`), since a man shouting has no duration to run out — still gives
## up at the plain six-second backstop, watched or not: this changes nothing about it.
func _test_an_ordinary_departure_still_gives_up_at_six_seconds(t: TestRunner) -> void:
	var where := WhereSheIs.nowhere()
	var instance := EventInstance.new()
	instance.setup(Shipped.rows().by_id("homeless_yeller"), Vector2.ZERO,
			PackedVector2Array(), Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).hearing(where))
	t.add_child(instance)
	instance.set_process(false)
	where.tell(Vector2(20.0, 0.0))

	instance.give_up_the_chase()
	t.check(instance.is_on_its_way_out(), "an ordinary departure starts leaving the same way")

	instance.step(EventDeparture.LEAVING_GIVES_UP - 0.1)
	t.check(not instance.is_gone(), "not gone yet, just under six seconds in")
	instance.step(0.2)
	t.check(instance.is_gone(), "gone at the six-second backstop, watched or not")
	instance.free()
