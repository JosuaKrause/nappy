extends RefCounted
## `EventSeenWarning`, a warning that begins when she sees the thing (`WarningSpec.from_the_moment_she_sees_it()`), on the
## dog walker as the director hands him out for day 1's lesson (3): he walks toward her with his dog quiet, and it barks a
## moment later (inbox #2693 in azure-sparrow). A behaviour acts only through its figure, so it is driven through an
## `EventInstance` out of the tree on open ground, stepped by hand, with where she is told by hand (`WhereSheIs`). No case
## names the seconds or the distance: each reads them off his row.

const STEP := 1.0 / 60.0
## She stands east of him and he walks east toward her, out of her picture at first.
const HER_AT := Vector2(700.0, 0.0)

func run(t: TestRunner) -> void:
	_test_he_walks_all_the_way_and_the_dog_barks_a_moment_after_she_sees_him(t)
	_test_the_dog_barks_in_front_of_whoever_walks_on(t)
	_test_whoever_crosses_is_not_barked_at(t)
	_test_a_warning_carried_out_of_the_world_goes_on_where_it_was(t)

static func _dog_walker(where: WhereSheIs) -> EventInstance:
	var def := Shipped.rows().by_id("dog_walker").as_sent_ahead().as_coming_quietly(
			EventDirector.LESSON_DOG_QUIET_SECONDS, EventDirector.LESSON_DOG_QUIET_WITHIN, EventDirector.LESSON_DOG_CALLED)
	var path := PackedVector2Array([Vector2.ZERO, Vector2(4000.0, 0.0)])
	var instance := EventInstance.new()
	instance.setup(def, path[0], path, Vector2.RIGHT, EventSurroundings.new().reading(Shipped.rows()).hearing(where))
	instance.restore(EventSave.aged(1.0))
	return instance

## One tick with her at `her`, going `going`, her camera on her.
static func _tick(instance: EventInstance, where: WhereSheIs, her: Vector2, going := Vector2.ZERO) -> void:
	where.tell(her, Vector2.INF, VisibleView.around(her, null), false, true, false, null, going)
	instance.step(STEP)

static func _is_seen_whole(instance: EventInstance, her: Vector2) -> bool:
	return VisibleView.around(her, null).share_of(instance.drawn_rect()) >= EventSeenWarning.THE_WHOLE

## **He never stands still, and his dog is quiet from out of her picture until its seconds after she sees the whole of him.**
func _test_he_walks_all_the_way_and_the_dog_barks_a_moment_after_she_sees_him(t: TestRunner) -> void:
	var where := WhereSheIs.new()
	var instance := _dog_walker(where)
	var seen := 0.0
	var stood := 0
	var ticks := 0
	var loudest := 0.0
	while instance.is_telegraphing() and ticks < 3600:
		var before := instance.position
		loudest = maxf(loudest, instance.current_intensity())
		_tick(instance, where, HER_AT)
		ticks += 1
		seen += STEP if _is_seen_whole(instance, HER_AT) else 0.0
		stood += 1 if instance.position.x <= before.x else 0
	var quiet := EventDirector.LESSON_DOG_QUIET_SECONDS
	t.check(ticks * STEP > quiet + 2.0, "out of her picture the moment does not begin (%.1f s)" % (ticks * STEP))
	t.check(absf(seen - quiet) <= 3.0 * STEP, "the dog barks %.2f s after she sees him (%.2f s)" % [quiet, seen])
	t.check(stood == 0, "and he walked on every tick (%d stood)" % stood)
	t.check(loudest == 0.0, "until then it makes no noise, so no rim calls it a cost (%.1f)" % loudest)
	t.check(instance.current_intensity() > 0.0, "and then it does")
	instance.free()

## **Whoever walks on toward him has it bark in front of her**, before she is beside him and sooner than the moment runs.
func _test_the_dog_barks_in_front_of_whoever_walks_on(t: TestRunner) -> void:
	var where := WhereSheIs.new()
	var instance := _dog_walker(where)
	var her := HER_AT
	var seen := 0.0
	while instance.is_telegraphing() and her.x > instance.position.x:
		her.x -= Tuning.WALK_SPEED * STEP
		_tick(instance, where, her, Vector2.LEFT * Tuning.WALK_SPEED)
		seen += STEP if _is_seen_whole(instance, her) else 0.0
	t.check(not instance.is_telegraphing() and her.x > instance.position.x,
			"it barks with him still in front of her (%.0f px)" % (her.x - instance.position.x))
	t.check(seen < EventDirector.LESSON_DOG_QUIET_SECONDS, "she did not have to wait for it (%.1f s)" % seen)
	t.check(instance.current_intensity() > instance.peak() * 0.95,
			"at the top of its bark (%.1f of %.1f)" % [instance.current_intensity(), instance.peak()])
	instance.free()

## **Whoever gets out of its way is not barked at**, whether she begins before the dog barks or after: within its noise and
## walking across his line, nothing lands on her. Once she is out of its reach it barks.
func _test_whoever_crosses_is_not_barked_at(t: TestRunner) -> void:
	for begins_at: float in [EventDirector.LESSON_DOG_QUIET_WITHIN * 2.0, EventDirector.LESSON_DOG_QUIET_WITHIN * 0.5]:
		var where := WhereSheIs.new()
		var instance := _dog_walker(where)
		var her := HER_AT
		while her.x - instance.position.x > begins_at:
			her.x -= Tuning.WALK_SPEED * STEP
			_tick(instance, where, her, Vector2.LEFT * Tuning.WALK_SPEED)
		var worst := 0.0
		while her.distance_to(instance.position) < instance.heard_within():
			her.y += Tuning.WALK_SPEED * STEP
			_tick(instance, where, her, Vector2.DOWN * Tuning.WALK_SPEED)
			worst = maxf(worst, instance.field_at(her, instance.current_intensity(), Vector2.INF))
		t.check(worst == 0.0,
				"crossing from %.0f px ahead of him costs her nothing (%.1f a second at worst)" % [begins_at, worst])
		for _i in int((EventDirector.LESSON_DOG_QUIET_SECONDS + 1.0) / STEP):
			_tick(instance, where, instance.position + Vector2(0.0, instance.heard_within() + 20.0))
		t.check(not instance.is_telegraphing(), "and it barks with her across the street")
		instance.free()

## **Streamed out and back it goes on where it was**: neither quiet again from the start, nor quiet at all once it has barked.
func _test_a_warning_carried_out_of_the_world_goes_on_where_it_was(t: TestRunner) -> void:
	var where := WhereSheIs.new()
	var instance := _dog_walker(where)
	var near := Vector2(200.0, 0.0)
	var seen := 0.0
	while seen < EventDirector.LESSON_DOG_QUIET_SECONDS * 0.5:
		_tick(instance, where, near)
		seen += STEP if _is_seen_whole(instance, near) else 0.0
	var back := _dog_walker(where)
	back.restore(instance.save())
	var ticks := 0
	while back.is_telegraphing() and ticks < 3600:
		_tick(back, where, back.position + Vector2(200.0, 0.0))
		ticks += 1
	t.check(absf(ticks * STEP - EventDirector.LESSON_DOG_QUIET_SECONDS * 0.5) <= 3.0 * STEP,
			"it has the rest of its moment left (%.2f s)" % (ticks * STEP))
	var again := _dog_walker(where)
	again.restore(back.save())
	_tick(again, where, Vector2(5000.0, 0.0))
	t.check(not again.is_telegraphing(), "and once it has barked it does not come back quiet")
	for one: EventInstance in [instance, back, again]:
		one.free()
