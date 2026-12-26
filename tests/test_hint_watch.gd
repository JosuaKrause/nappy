extends RefCounted
## `HintWatch`: asks the watchers it is handed and puts the winner up, counted, one at a time, a
## higher one replacing a lower one, and not while the exclamation mark is over her; a walk's start
## takes the bubble down and re-arms every watcher. The picture the bubble is told is the one the
## pictures answer for the winner's kind and subject, and a hint with no picture to show is neither
## shown nor counted; the sign it is told is the one the signs answer for the winner's kind and the
## way it stated as the cloud went up, made again when the arrow comes off (the watcher says it is untrue) and when the
## watcher asks again under its own cloud and states another way; a bubble whose watcher says she already does what it asks is obsolete: it stands
## its second, which she can win back until the fade begins, and then fades out and goes. Watchers,
## pictures and signs are fakes that answer on cue and the bubble is a fake
## that records what it is told; frames pass for real (the watch ticks in physics).
##
## **Two cases use the real `WayToParkWatcher`** (the doorstep's cloud that ends early, and the one whose time runs
## out), for a stated reason: the fault they hold was in the order of calls between
## the watch and that watcher (a cloud that ends early is asked `is_over()` on its last tick), which a fake that answers on
## cue cannot repeat, so the watcher is real over a fake map, view and route.
##
## **She is the real stroller scene**, for a stated reason: the watch reads her own position,
## facing and alert (`facing_direction()`, `alert_level()`), and the mark over her is raised the
## way the game raises it, through `Stroller.warn()` and `stand_down()`. A fake would be a second
## copy of the stroller's alert levels for the watch to agree with.

## A watcher that applies while `start()`ed and counts the walks it was handed.
class _Cue extends HintWatcher:
	var _kind := HintKind.Kind.WAY_TO_PARK
	var _applies := true
	var _every_time := false
	var _walks: Array[TutorialRoute] = []
	var _subject := ThoughtPicture.new()
	var _direction := Vector2i.ZERO
	var _walks_on := false
	var _across := Vector2i.ZERO
	var _over := false
	var _obsolete := false
	var _stays_away := false
	var _counted := &""
	var _runs := Tuning.HINT_SHOWS_PER_LESSON
	var _case := &""
	var _thing := 0
	var _called := &""
	var given_back := 0
	var stood_again := 0
	var came_down := 0
	var _moves_its_way := false
	var _per_thing := false
	var _urgent := false
	var _stays := false

	func _init(the_kind: HintKind.Kind, applies := true, every := false) -> void:
		_kind = the_kind
		_applies = applies
		_every_time = every

	func start() -> void:
		_applies = true

	## Counts its shows per thing, as the seen-thing hints do.
	func count_per_thing() -> void:
		_per_thing = true

	## Overrides HintWatcher.counts_per_thing.
	func counts_per_thing() -> bool:
		return _per_thing

	func stop() -> void:
		_applies = false

	## Makes the lesson one whose show a lost day does not give back.
	func stay_counted() -> void:
		_stays = true

	## Overrides HintWatcher.stays_through_a_lost_day.
	func stays_through_a_lost_day() -> bool:
		return _stays

	## Makes the hint one that pre-empts a standing thought at once.
	func be_urgent() -> void:
		_urgent = true

	## Overrides HintWatcher.pre_empts.
	func pre_empts() -> bool:
		return _urgent

	## Points the hint's arrow `direction`: a way across for the crosswalk's hint, a way back for any other.
	func point(direction: Vector2i) -> void:
		_direction = direction

	## Makes the hint's way one she walks on, where it is a way back, or a way back again.
	func walk_on(walks := true) -> void:
		_walks_on = walks

	## Overrides HintWatcher.way.
	func way() -> ThoughtWay:
		if _walks_on or _kind == HintKind.Kind.CROSS_STREET:
			return ThoughtWay.walk(_direction)
		return ThoughtWay.back(_direction)

	## Sets the step across the street the crosswalk's picture shows, another fact than the way.
	func lay_the_stripes(step: Vector2i) -> void:
		_across = step

	## Overrides HintWatcher.across_the_street.
	func across_the_street() -> Vector2i:
		return _across

	## Overrides HintWatcher.cloud_down.
	func cloud_down() -> void:
		came_down += 1

	## Overrides HintWatcher.stands_again.
	func stands_again() -> bool:
		stood_again += 1
		return _moves_its_way

	## Makes the watcher one whose cloud takes the way it states when it asks again, as turn back's does.
	func move_its_way() -> void:
		_moves_its_way = true

	## Says the hint's arrow is no longer true, or is true.
	func end(over := true) -> void:
		_over = over

	## Says the hint could no longer go up from under the exclamation mark, as one about a thing she does not see any more.
	func stay_away() -> void:
		_stays_away = true

	## Overrides HintWatcher.comes_back.
	func comes_back(frame: HintFrame) -> bool:
		return not _stays_away and super(frame)

	## Says she already does what the hint asks, or does not.
	func be_obsolete(obsolete := true) -> void:
		_obsolete = obsolete

	func walks() -> Array[TutorialRoute]:
		return _walks

	## Overrides HintWatcher.kind.
	func kind() -> HintKind.Kind:
		return _kind

	## Overrides HintWatcher.every_time.
	func every_time() -> bool:
		return _every_time

	## Counts the hint's shows under `id`, `runs` a run.
	func count_as(id: StringName, runs := Tuning.HINT_SHOWS_PER_LESSON) -> void:
		_counted = id
		_runs = runs

	## Says the case, the thing and what she calls it, for the standing thought.
	func be_about_a(case_id: StringName, thing: int, called := &"") -> void:
		_case = case_id
		_thing = thing
		_called = called

	## Overrides HintWatcher.counted_as.
	func counted_as() -> StringName:
		return _counted if _counted != &"" else HintKind.id_of(_kind)

	## Overrides HintWatcher.shows_a_run.
	func shows_a_run() -> int:
		return _runs

	## Overrides HintWatcher.about.
	func about() -> StringName:
		return _case

	## Overrides HintWatcher.thing.
	func thing() -> int:
		return _thing

	## Overrides HintWatcher.called.
	func called() -> StringName:
		return _called

	## Overrides HintWatcher.show_given_back.
	func show_given_back() -> void:
		given_back += 1

	## Names the thing the hint is about, as the pictures are asked.
	func be_about(picture: ThoughtPicture) -> void:
		_subject = picture

	## Overrides HintWatcher.subject.
	func subject() -> ThoughtPicture:
		return _subject

	## Overrides HintWatcher.is_over.
	func is_over(_frame: HintFrame) -> bool:
		return _over

	## Overrides HintWatcher.is_obsolete.
	func is_obsolete(_frame: HintFrame) -> bool:
		return _obsolete

	## Overrides HintWatcher.begin_walk.
	func begin_walk(route: TutorialRoute) -> void:
		_walks.append(route)

	## Overrides HintWatcher.asks.
	func asks(_frame: HintFrame) -> bool:
		return _applies

## The pictures of the hints: one picture of its own per kind, none for a kind the suite takes away,
## and what each kind was asked with.
class _Pictures extends HintPictures:
	var _made := {}
	var _without: Array[HintKind.Kind] = []
	var _asked: Array[ThoughtPicture] = []
	var _asked_directions: Array[Vector2i] = []

	func _init() -> void:
		super(null)

	## Takes the kind's picture away.
	func take_away(kind: HintKind.Kind) -> void:
		_without.append(kind)

	## The picture the kind is answered, the same one every time.
	func picture_of(kind: HintKind.Kind) -> HintPicture:
		if not _made.has(kind):
			_made[kind] = HintPicture.new(Vector2.ONE)
		var picture: HintPicture = _made[kind]
		return picture

	## The subjects the pictures were asked with, in order.
	func subjects_asked() -> Array[ThoughtPicture]:
		return _asked

	## The directions the pictures were asked with, in order.
	func directions_asked() -> Array[Vector2i]:
		return _asked_directions

	## Overrides HintPictures.of.
	func of(kind: HintKind.Kind, subject: ThoughtPicture, direction := Vector2i.ZERO) -> HintPicture:
		_asked.append(subject)
		_asked_directions.append(direction)
		if _without.has(kind):
			return null
		return picture_of(kind)

## The signs of the hints: one sign of its own per kind, direction and manner, the same every time.
class _Signs extends HintSigns:
	var _made := {}

	## The sign the kind, direction and manner are answered, the same one every time. With no manner said it is
	## the one `_Cue` points that kind's arrow in: walked on for the crosswalk's, back for any other.
	func sign_of(kind: HintKind.Kind, direction := Vector2i.ZERO, manner := -1) -> HintSign:
		if manner < 0:
			manner = ThoughtWay.Manner.WALK if kind == HintKind.Kind.CROSS_STREET else ThoughtWay.Manner.BACK
			if direction == Vector2i.ZERO:
				manner = ThoughtWay.Manner.NONE
		var key := [kind, direction, manner]
		if not _made.has(key):
			_made[key] = HintSign.new(&"ui/hint_sign_noise", direction)
		var made: HintSign = _made[key]
		return made

	## Overrides HintSigns.of.
	func of(kind: HintKind.Kind, way: ThoughtWay) -> HintSign:
		return sign_of(kind, way.direction(), way.manner())

## A bubble that records what it is told to show and draws nothing.
class _Bubble extends ThoughtBubble:
	var _shown_now := false
	var _told: Array[HintPicture] = []
	var _told_signs: Array[HintSign] = []
	var _fades: Array[float] = []

	func is_shown_now() -> bool:
		return _shown_now

	func told() -> Array[HintPicture]:
		return _told

	func told_signs() -> Array[HintSign]:
		return _told_signs

	## The shares of strength the bubble was told to fade to, in order.
	func fades() -> Array[float]:
		return _fades

	## Overrides ThoughtBubble.fade_to.
	func fade_to(share: float) -> void:
		_fades.append(share)

	## Overrides ThoughtBubble._enter_tree.
	func _enter_tree() -> void:
		pass

	## Overrides ThoughtBubble._exit_tree.
	func _exit_tree() -> void:
		pass

	## Overrides ThoughtBubble.put_up.
	func put_up(picture: HintPicture, beside: HintSign) -> void:
		if not _shown_now or _told.back() != picture or _told_signs.back() != beside:
			_told.append(picture)
			_told_signs.append(beside)
		_shown_now = true

	## Overrides ThoughtBubble.take_down.
	func take_down() -> void:
		_shown_now = false

## The bus the watch reports the cloud on (`EventBus`'s script, so a test makes one of its own).
const _BUS := preload("res://src/autoload/event_bus.gd")

## A show short enough to run out within a few physics frames.
const QUICK_SHOW_SECONDS := 0.03
## An obsolete second and a fade short enough to run out within a few physics frames.
const OBSOLETE_FOR_TESTS := 0.1
const FADE_FOR_TESTS := 0.05

func run(t: TestRunner) -> void:
	await _test_the_first_watcher_to_apply_wins_and_is_counted_once(t)
	await _test_a_higher_thought_waits_out_the_standing_ones_first_second_and_an_urgent_one_does_not(t)
	await _test_her_own_steering_is_her_first_step_and_her_being_moved_is_not(t)
	await _test_a_higher_hint_replaces_a_lower_one_that_is_shown_now(t)
	await _test_an_every_time_hint_shows_past_the_lessons_limit(t)
	await _test_a_lesson_hint_stops_at_its_limit(t)
	await _test_a_timed_bubble_goes_after_its_show(t)
	await _test_the_exclamation_mark_wins_the_column(t)
	await _test_a_walk_begun_under_the_mark_brings_nothing_back(t)
	await _test_only_an_obsolete_thought_about_a_thing_stays_away_after_the_mark(t)
	await _test_a_thought_that_could_not_go_up_again_does_not_come_back(t)
	await _test_a_walk_starts_afresh(t)
	await _test_the_bubble_is_the_watchs_and_stands_over_her_once(t)
	await _test_the_bubble_keeps_one_offset_from_her_while_she_moves(t)
	await _test_the_bubble_is_told_the_picture_of_the_winners_kind_and_subject(t)
	await _test_a_hint_with_no_picture_is_neither_shown_nor_counted(t)
	await _test_the_bubble_is_told_the_winners_sign_with_its_picture(t)
	await _test_the_sign_follows_from_the_way_read_once_as_the_cloud_goes_up(t)
	await _test_the_pictures_are_asked_with_the_way_the_watcher_points(t)
	_test_a_walk_says_the_shows_each_hint_has_left(t)
	await _test_a_bubble_she_makes_obsolete_stands_its_second_and_fades_out(t)
	await _test_an_obsolete_bubble_has_its_time_back_until_the_fade_begins(t)
	await _test_a_bubble_fades_over_the_last_of_its_time_and_says_so_once(t)
	await _test_an_untrue_arrow_comes_off_at_once_and_the_bubble_goes_after_its_second(t)
	await _test_a_true_arrow_stays_to_the_end(t)
	await _test_an_arrow_she_follows_stays_when_the_watcher_no_longer_points(t)
	await _test_a_watcher_that_asks_again_under_its_cloud_re_points_it(t)
	await _test_a_watcher_that_asks_again_with_a_cloud_that_stays_leaves_it_its_way(t)
	await _test_an_arrow_that_changes_its_manner_alone_is_drawn_anew(t)
	await _test_a_bubble_obsolete_at_once_does_not_use_up_a_show(t)
	await _test_a_bubble_replaced_at_once_gives_its_show_back(t)
	await _test_a_bubble_replaced_after_it_stood_keeps_its_show_spent(t)
	await _test_a_show_that_stays_is_counted_only_once_seen(t)
	await _test_a_show_that_stays_is_not_counted_where_she_could_not_see_it(t)
	await _test_a_show_that_stays_waits_behind_a_higher_thought(t)
	await _test_the_cloud_going_up_is_reported_once_with_its_hint_and_arrow(t)
	await _test_the_cloud_is_reported_again_when_its_arrow_comes_off(t)
	await _test_the_cloud_coming_down_is_reported_however_it_comes_down(t)
	await _test_a_replacing_hint_is_reported_going_up(t)
	await _test_the_exclamation_mark_takes_the_report_down_and_the_return_puts_it_back(t)
	await _test_a_hint_is_counted_under_the_id_it_names_and_the_runs_it_asks(t)
	await _test_a_thought_counted_under_an_id_of_its_own_and_one_under_its_row_both_go_up(t)
	await _test_a_thought_of_its_own_id_replaced_in_its_first_second_gives_its_own_id_back(t)
	await _test_the_report_carries_the_case_and_the_thing(t)
	await _test_a_given_back_show_is_told_to_its_watcher(t)
	await _test_a_watcher_is_told_each_way_its_cloud_comes_down(t)
	await _test_the_doorsteps_cloud_is_not_put_up_again_after_it_ends_early(t)
	await _test_the_doorsteps_cloud_is_not_put_up_again_when_its_time_runs_out(t)

## A route that is day 1's (no park remembered), passes none and leads on down the column.
class _DoorRoute extends TutorialRoute:
	func _init() -> void:
		super(null, StreetNetwork.Segment.new(Lattices.game(), Vector2i(0, 0), true),
				[] as Array[StreetNetwork.Segment], [Vector2i(1, 0)] as Array[Vector2i], Vector2i(1, 1), Rect2i(), null,
				[] as Array[StreetNetwork.Segment], Rect2i())

	## Overrides TutorialRoute.way_to_park.
	func way_to_park(_tile: Vector2i) -> Vector2i:
		return Vector2i.DOWN

	## Overrides TutorialRoute.has_in_its_park.
	func has_in_its_park(_tile: Vector2i) -> bool:
		return false

## A view that sees nothing.
class _NoView extends VisibleView:
	## Overrides VisibleView.sees_any.
	func sees_any(_rect: Rect2) -> bool:
		return false

var _pictures := _Pictures.new()
var _signs := _Signs.new()

## A watcher that applies to nothing and keeps whether each frame it was asked says she steers herself.
class _Looking extends HintWatcher:
	var walked: Array[bool] = []

	## Overrides HintWatcher.asks.
	func asks(frame: HintFrame) -> bool:
		walked.append(frame.is_walking())
		return false

func _watch(t: TestRunner, watchers: Array[HintWatcher], lines: Array[String], bubble: _Bubble,
		show_seconds := HintWatch.SHOW_SECONDS, counted_after := HintWatch.COUNTED_AFTER_SECONDS,
		ledger := HintLedger.new(), bus: _BUS = null, obsolete_seconds := HintWatch.OBSOLETE_SECONDS,
		fade_seconds := HintWatch.FADE_SECONDS) -> HintWatch:
	var watch := HintWatch.new()
	watch.name = "HintWatch"
	watch.use_bus(bus)
	watch.equip(RunTrace.new(func(kind: String, text: String) -> void:
			lines.append("%s %s" % [kind, text])))
	watch.setup(ledger, watchers, _pictures, _signs, bubble, show_seconds, counted_after,
			obsolete_seconds, fade_seconds)
	t.add_child(watch)
	return watch

func _her(t: TestRunner) -> Stroller:
	var packed: PackedScene = load("res://scenes/player/stroller.tscn")
	var her: Stroller = packed.instantiate()
	her.name = "Her"
	t.add_child(her)
	return her

func _frames(t: TestRunner, count: int) -> void:
	for i in count:
		await t.get_tree().physics_frame

func _finish(her: Stroller, watch: HintWatch) -> void:
	watch.free()
	her.free()

func _test_the_first_watcher_to_apply_wins_and_is_counted_once(t: TestRunner) -> void:
	var lines: Array[String] = []
	var bubble := _Bubble.new()
	var first := _Cue.new(HintKind.Kind.USE_ZEBRA)
	var second := _Cue.new(HintKind.Kind.WAY_TO_PARK)
	var watch := _watch(t, [first, second] as Array[HintWatcher], lines, bubble)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 5)
	t.check(lines.size() == 1 and "use_zebra" in lines[0],
			"one bubble, the higher watcher's, said once in the run log (%s)" % [lines])
	var zebra: Array[HintPicture] = [_pictures.picture_of(HintKind.Kind.USE_ZEBRA)]
	t.check(bubble.is_shown_now() and bubble.told() == zebra, "and its picture is the one up")
	_finish(her, watch)

func _test_a_higher_hint_replaces_a_lower_one_that_is_shown_now(t: TestRunner) -> void:
	var lines: Array[String] = []
	var bubble := _Bubble.new()
	var higher := _Cue.new(HintKind.Kind.BACK_TO_ROUTE, false, true)
	higher.be_urgent()
	var lower := _Cue.new(HintKind.Kind.USE_ZEBRA)
	var watch := _watch(t, [higher, lower] as Array[HintWatcher], lines, bubble)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	higher.start()
	await _frames(t, 3)
	var in_turn: Array[HintPicture] = [_pictures.picture_of(HintKind.Kind.USE_ZEBRA),
			_pictures.picture_of(HintKind.Kind.BACK_TO_ROUTE)]
	var put_up := lines.filter(func(line: String) -> bool: return "(show " in line)
	t.check(bubble.told() == in_turn and put_up.size() == 2,
			"the higher hint, coming to apply while the lower is up, takes the bubble (%s)" % [lines])
	_finish(her, watch)

func _shown_in_turn(t: TestRunner, cue: _Cue, times: int) -> void:
	for i in times:
		cue.start()
		await _frames(t, 2)
		cue.stop()
		await _frames(t, 5)

func _test_an_every_time_hint_shows_past_the_lessons_limit(t: TestRunner) -> void:
	var lines: Array[String] = []
	var bubble := _Bubble.new()
	var cue := _Cue.new(HintKind.Kind.BACK_TO_ROUTE, false, true)
	var watch := _watch(t, [cue] as Array[HintWatcher], lines, bubble, QUICK_SHOW_SECONDS)
	var her := _her(t)
	watch.use_player(her)
	var times := Tuning.HINT_SHOWS_PER_LESSON + 2
	await _shown_in_turn(t, cue, times)
	t.check(lines.size() == times, "every one of its %d moments is shown and said (%s)" % [times, lines])
	t.check(not bubble.is_shown_now(), "and its bubble comes down once its show has run")
	_finish(her, watch)

func _test_a_lesson_hint_stops_at_its_limit(t: TestRunner) -> void:
	var lines: Array[String] = []
	var bubble := _Bubble.new()
	var cue := _Cue.new(HintKind.Kind.TURN_BACK, false, false)
	var watch := _watch(t, [cue] as Array[HintWatcher], lines, bubble, QUICK_SHOW_SECONDS)
	var her := _her(t)
	watch.use_player(her)
	await _shown_in_turn(t, cue, Tuning.HINT_SHOWS_PER_LESSON + 2)
	t.check(lines.size() == Tuning.HINT_SHOWS_PER_LESSON,
			"a lesson's bubble shows its few times and no more (%s)" % [lines])
	_finish(her, watch)

func _test_a_timed_bubble_goes_after_its_show(t: TestRunner) -> void:
	var lines: Array[String] = []
	var bubble := _Bubble.new()
	var cue := _Cue.new(HintKind.Kind.WALK_WIDE)
	var watch := _watch(t, [cue] as Array[HintWatcher], lines, bubble, 0.1)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 2)
	cue.stop()
	await _frames(t, 1)
	t.check(bubble.is_shown_now(), "a timed bubble stays up after its moment has passed")
	await _frames(t, 12)
	t.check(not bubble.is_shown_now() and lines.size() == 1, "and goes once its show has run (%s)" % [lines])
	_finish(her, watch)

func _test_the_exclamation_mark_wins_the_column(t: TestRunner) -> void:
	var lines: Array[String] = []
	var bubble := _Bubble.new()
	var watch := _watch(t, [_Cue.new(HintKind.Kind.WALK_WIDE)] as Array[HintWatcher], lines, bubble)
	var her := _her(t)
	her.warn(Stroller.Alert.SOON, 5.0)
	watch.use_player(her)
	await _frames(t, 4)
	t.check(lines.is_empty() and not bubble.is_shown_now(),
			"while the mark is up no bubble goes up, and none is counted")
	her.stand_down(&"")
	await _frames(t, 3)
	t.check(lines.size() == 1 and bubble.is_shown_now(), "once the mark is down the bubble that waited goes up")
	_finish(her, watch)

## **A thought about a thing that came to nothing under the exclamation mark does not come back** (`HintWatcher.comes_back()`):
## she no longer sees its thing, or did what it asks, while the mark had the column. **One about her or the way does**, obsolete
## or not: the turn-back cloud comes back with the arrow of the press she made under the mark.
func _test_only_an_obsolete_thought_about_a_thing_stays_away_after_the_mark(t: TestRunner) -> void:
	for about_a_thing: bool in [true, false]:
		var lines: Array[String] = []
		var bubble := _Bubble.new()
		var cue := _Cue.new(HintKind.Kind.WALK_WIDE)
		var watch := _watch(t, [cue] as Array[HintWatcher], lines, bubble)
		var her := _her(t)
		watch.use_player(her)
		await _frames(t, 3)
		cue.stop()
		t.check(bubble.is_shown_now(), "the bubble is up")
		her.warn(Stroller.Alert.SOON, 5.0)
		await _frames(t, 3)
		t.check(not bubble.is_shown_now(), "the mark takes the column")
		cue.be_obsolete()
		if about_a_thing:
			cue.stay_away()
		her.stand_down(&"")
		for i in 3:
			await _frames(t, 1)
			t.check(not (about_a_thing and bubble.is_shown_now()), "one about a thing is not shown again (frame %d)" % i)
		t.check(bubble.is_shown_now() != about_a_thing, "and one about her or the way comes back (about a thing %s)" % about_a_thing)
		t.check(("its show given back" in "\n".join(lines)) == about_a_thing, "the one that stays away gives its show back")
		_finish(her, watch)

## **A walk that begins while a thought waits under the exclamation mark takes it down for good**: the mark going brings nothing back,
## and the next thought goes up as any does.
func _test_a_walk_begun_under_the_mark_brings_nothing_back(t: TestRunner) -> void:
	var bubble := _Bubble.new()
	var cue := _Cue.new(HintKind.Kind.WALK_WIDE)
	var watch := _watch(t, [cue] as Array[HintWatcher], [] as Array[String], bubble)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	t.check(bubble.is_shown_now(), "fixture: the bubble is up")
	cue.stop()
	her.warn(Stroller.Alert.SOON, 5.0)
	await _frames(t, 3)
	watch.begin_walk(null)
	her.stand_down(&"")
	await _frames(t, 3)
	t.check(not bubble.is_shown_now(), "nothing comes back on the new walk")
	cue.start()
	await _frames(t, 3)
	t.check(bubble.is_shown_now(), "and a thought asked on it goes up")
	_finish(her, watch)

## **Nor does one that could no longer go up** (`HintWatcher.comes_back()`): she faces away from its thing by then. One that had
## not stood long enough to read gives its show back.
func _test_a_thought_that_could_not_go_up_again_does_not_come_back(t: TestRunner) -> void:
	var lines: Array[String] = []
	var bubble := _Bubble.new()
	var cue := _Cue.new(HintKind.Kind.WALK_WIDE)
	var watch := _watch(t, [cue] as Array[HintWatcher], lines, bubble)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	cue.stop()
	her.warn(Stroller.Alert.SOON, 5.0)
	await _frames(t, 3)
	cue.stay_away()
	her.stand_down(&"")
	await _frames(t, 3)
	t.check(not bubble.is_shown_now(), "it is not shown again")
	t.check(cue.came_down == 1, "its watcher is told that its cloud is down")
	t.check("withheld after" in "\n".join(lines), "and the run log says that its show is given back")
	_finish(her, watch)

func _test_a_walk_starts_afresh(t: TestRunner) -> void:
	var lines: Array[String] = []
	var bubble := _Bubble.new()
	var cue := _Cue.new(HintKind.Kind.WAY_TO_PARK)
	var watch := _watch(t, [cue] as Array[HintWatcher], lines, bubble)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	cue.stop()
	var route := TutorialRoute.new(null, StreetNetwork.Segment.new(Lattices.game(), Vector2i.ZERO, true),
			[] as Array[StreetNetwork.Segment], [] as Array[Vector2i], Vector2i.ZERO, Rect2i())
	watch.begin_walk(route)
	t.check(not bubble.is_shown_now(), "a walk's start takes down the bubble the last walk left up")
	var handed: Array[TutorialRoute] = [route]
	t.check(cue.walks() == handed, "and hands every watcher the walk's route")
	await _frames(t, 3)
	t.check(not bubble.is_shown_now() and _shows_in(lines) == 1,
			"and nothing of the last walk goes up again")
	_finish(her, watch)

## How many bubbles the run log says went up in `lines`.
func _shows_in(lines: Array[String]) -> int:
	var shows := 0
	for line in lines:
		if line.begins_with("cue thought bubble:") and line.contains("(show "):
			shows += 1
	return shows

## A walk's start says in the run log how many shows each hint has left, in the watchers' order: a
## count for a hint the ledger limits, `every time` for one that shows whenever it applies, whatever
## the ledger holds for it.
func _test_a_walk_says_the_shows_each_hint_has_left(t: TestRunner) -> void:
	var lines: Array[String] = []
	var ledger := HintLedger.new()
	ledger.record_show(&"way_to_park")
	ledger.record_show(&"back_to_route")
	var per_thing := _Cue.new(HintKind.Kind.WALK_WIDE, false)
	per_thing.count_per_thing()
	var watchers: Array[HintWatcher] = [
		_Cue.new(HintKind.Kind.BACK_TO_ROUTE, false, true),
		per_thing,
		_Cue.new(HintKind.Kind.WAY_TO_PARK, false),
	]
	var watch := _watch(t, watchers, lines, _Bubble.new(), HintWatch.SHOW_SECONDS,
			HintWatch.COUNTED_AFTER_SECONDS, ledger)
	watch.begin_walk(null)
	var limit := Tuning.HINT_SHOWS_PER_LESSON
	var expected := "plan hint shows left: back_to_route every time, walk_wide spent none, way_to_park %d" % [
			limit - 1]
	t.check(lines == [expected], "a walk's start says what each hint has left (%s)" % [lines])
	lines.clear()
	ledger.record_show(&"walk_wide/dog_walker")
	watch.begin_walk(null)
	t.check(lines.size() == 1 and lines[0].contains("walk_wide spent dog_walker 1,"),
			"and says it again at the next walk's start with the things spent since (%s)" % [lines])
	watch.free()

func _test_the_bubble_is_the_watchs_and_stands_over_her_once(t: TestRunner) -> void:
	var lines: Array[String] = []
	var bubble := _Bubble.new()
	var watch := _watch(t, [] as Array[HintWatcher], lines, bubble)
	var her := _her(t)
	watch.use_player(her)
	watch.use_player(her)
	t.check(bubble.get_parent() == her and her.get_children().filter(
			func(child: Node) -> bool: return child is ThoughtBubble).size() == 1,
			"handed her twice, the watch stands its one bubble over her once")
	watch.free()
	await t.get_tree().process_frame
	t.check(not is_instance_valid(bubble), "and the bubble goes with the watch, not with her")
	her.free()

## **The bubble has no position of its own and no interpolation of its own**: she is drawn between her
## last two ticks, and a child that is drawn between its own two would leave her by a tick's walk
## on the frames between ticks, a vibration of the bubble against her. So it stands at her origin
## and takes her interpolation, whatever she does.
func _test_the_bubble_keeps_one_offset_from_her_while_she_moves(t: TestRunner) -> void:
	var lines: Array[String] = []
	var bubble := _Bubble.new()
	var watch := _watch(t, [] as Array[HintWatcher], lines, bubble)
	var her := _her(t)
	watch.use_player(her)
	var offsets: Array[Vector2] = []
	for step in 6:
		her.global_position += Vector2(3.0, 1.5)
		await _frames(t, 1)
		offsets.append(bubble.global_position - her.global_position)
	t.check(offsets.all(func(offset: Vector2) -> bool: return offset == Vector2.ZERO),
			"the bubble stands at her origin on every tick she moves")
	t.check(bubble.position == Vector2.ZERO and bubble.rotation == 0.0 and bubble.scale == Vector2.ONE,
			"with no local transform of its own to move against hers")
	t.check(bubble.physics_interpolation_mode == Node.PHYSICS_INTERPOLATION_MODE_INHERIT,
			"and it is drawn with her interpolation, not its own")
	watch.free()
	her.free()

func _test_the_bubble_is_told_the_picture_of_the_winners_kind_and_subject(t: TestRunner) -> void:
	var lines: Array[String] = []
	var bubble := _Bubble.new()
	var cue := _Cue.new(HintKind.Kind.TURN_BACK)
	var cart := ThoughtPicture.overlaid([&"events/food_cart"] as Array[StringName], Vector2(30.0, 20.0))
	cue.be_about(cart)
	var watch := _watch(t, [cue] as Array[HintWatcher], lines, bubble)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	var up: Array[HintPicture] = [_pictures.picture_of(HintKind.Kind.TURN_BACK)]
	t.check(bubble.told() == up, "the picture answered for the winner's kind is the one told")
	t.check(_pictures.subjects_asked().has(cart),
			"and the pictures were asked with the very thing the hint is about")
	_finish(her, watch)

func _test_the_pictures_are_asked_with_the_way_the_watcher_points(t: TestRunner) -> void:
	var lines: Array[String] = []
	var bubble := _Bubble.new()
	var cue := _Cue.new(HintKind.Kind.CROSS_STREET)
	cue.point(Vector2i.DOWN)
	cue.lay_the_stripes(Vector2i.RIGHT)
	var watch := _watch(t, [cue] as Array[HintWatcher], lines, bubble)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	t.check(_pictures.directions_asked().has(Vector2i.RIGHT) and not _pictures.directions_asked().has(Vector2i.DOWN),
			"the pictures are asked with the step across the street the watcher says, never with its way, so a crosswalk is laid the way its street runs")
	_finish(her, watch)

func _test_a_hint_with_no_picture_is_neither_shown_nor_counted(t: TestRunner) -> void:
	var lines: Array[String] = []
	var bubble := _Bubble.new()
	_pictures.take_away(HintKind.Kind.WALK_WIDE)
	var pictureless := _Cue.new(HintKind.Kind.WALK_WIDE)
	var below := _Cue.new(HintKind.Kind.WAY_TO_PARK)
	var watch := _watch(t, [pictureless, below] as Array[HintWatcher], lines, bubble)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 4)
	var up: Array[HintPicture] = [_pictures.picture_of(HintKind.Kind.WAY_TO_PARK)]
	t.check(bubble.told() == up and lines.size() == 1 and "way_to_park" in lines[0],
			"a hint with nothing to show leaves the bubble to the one below it, and is not counted (%s)" % [lines])
	_finish(her, watch)

func _test_the_bubble_is_told_the_winners_sign_with_its_picture(t: TestRunner) -> void:
	var lines: Array[String] = []
	var bubble := _Bubble.new()
	var higher := _Cue.new(HintKind.Kind.CHALK_MARK, false)
	var lower := _Cue.new(HintKind.Kind.WALK_THROUGH_HUT)
	var watch := _watch(t, [higher, lower] as Array[HintWatcher], lines, bubble)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	higher.start()
	await _frames(t, _frames_for(HintWatch.STAND_SECONDS + 0.2))
	var in_turn: Array[HintSign] = [_signs.sign_of(HintKind.Kind.WALK_THROUGH_HUT),
			_signs.sign_of(HintKind.Kind.CHALK_MARK)]
	t.check(bubble.told_signs() == in_turn,
			"the bubble is told each winner's own sign with its picture (%d told)" % bubble.told_signs().size())
	_finish(her, watch)

func _test_the_sign_follows_from_the_way_read_once_as_the_cloud_goes_up(t: TestRunner) -> void:
	var lines: Array[String] = []
	var bubble := _Bubble.new()
	var cue := _Cue.new(HintKind.Kind.TURN_BACK)
	cue.point(Vector2i.LEFT)
	var watch := _watch(t, [cue] as Array[HintWatcher], lines, bubble)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	var pointing_left: Array[HintSign] = [_signs.sign_of(HintKind.Kind.TURN_BACK, Vector2i.LEFT)]
	t.check(bubble.told_signs() == pointing_left,
			"the bubble is told the sign that follows from the way the watcher stated (%d told)" % bubble.told_signs().size())
	cue.stop()
	cue.point(Vector2i.UP)
	await _frames(t, 3)
	t.check(bubble.told_signs() == pointing_left and lines.size() == 1,
			"a watcher that points elsewhere while the cloud is up does not re-point it: the way is read once (%d told)" % bubble.told_signs().size())
	cue.end()
	await _frames(t, 3)
	var then_none: Array[HintSign] = [_signs.sign_of(HintKind.Kind.TURN_BACK, Vector2i.LEFT),
			_signs.sign_of(HintKind.Kind.TURN_BACK)]
	t.check(bubble.told_signs() == then_none and _shows_in(lines) == 1,
			"and the arrow comes off the same show when the watcher says it is no longer true (%d told)" % bubble.told_signs().size())
	_finish(her, watch)

## **A bubble she made obsolete before she could read it leaves the lesson its show** (judged at the moment it
## became obsolete, at the game's own numbers: its obsolete second keeps it up past the count); one that had
## stood `COUNTED_AFTER_SECONDS` first is counted.
func _test_a_bubble_obsolete_at_once_does_not_use_up_a_show(t: TestRunner) -> void:
	var id := HintKind.id_of(HintKind.Kind.USE_ZEBRA)
	var limit := Tuning.HINT_SHOWS_PER_LESSON
	var flashed: Array[String] = []
	var ledger := HintLedger.new()
	var cue := _Cue.new(HintKind.Kind.USE_ZEBRA)
	var bubble := _Bubble.new()
	var watch := _watch(t, [cue] as Array[HintWatcher], flashed, bubble, HintWatch.SHOW_SECONDS,
			HintWatch.COUNTED_AFTER_SECONDS, ledger)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	cue.stop()
	cue.be_obsolete()
	var guard := 0
	while (bubble.is_shown_now() or guard < 3) and guard < 400:
		await _frames(t, 1)
		guard += 1
	t.check(not bubble.is_shown_now() and flashed.any(func(line: String) -> bool: return "given back" in line)
			and ledger.shows_left(id, limit) == limit,
			"a bubble that was obsolete as it went up gives its show back (%s)" % [flashed])
	t.check(cue.given_back == 0,
			"but not back to its watcher: she did what it asked, so the thing it is about stays spent")
	_finish(her, watch)
	var stood: Array[String] = []
	var kept_ledger := HintLedger.new()
	var kept_cue := _Cue.new(HintKind.Kind.USE_ZEBRA)
	var kept_bubble := _Bubble.new()
	var kept := _watch(t, [kept_cue] as Array[HintWatcher], stood, kept_bubble, HintWatch.SHOW_SECONDS,
			HintWatch.COUNTED_AFTER_SECONDS, kept_ledger)
	var kept_her := _her(t)
	kept.use_player(kept_her)
	await _frames(t, ceili((HintWatch.COUNTED_AFTER_SECONDS + 0.3) * Engine.physics_ticks_per_second))
	kept_cue.stop()
	kept_cue.be_obsolete()
	guard = 0
	while (kept_bubble.is_shown_now() or guard < 3) and guard < 600:
		await _frames(t, 1)
		guard += 1
	t.check(not kept_bubble.is_shown_now() and not stood.any(func(line: String) -> bool: return "given back" in line)
			and kept_ledger.shows_left(id, limit) == limit - 1,
			"one that stood its second before it became obsolete is a show (%s)" % [stood])
	_finish(kept_her, kept)

## **Obsolete, then a second, then gone** (inbox #2043 in dappled-hawk): she does what the bubble asks, and it
## stands on a moment and then fades out, never going at once. The run log says so.
func _test_a_bubble_she_makes_obsolete_stands_its_second_and_fades_out(t: TestRunner) -> void:
	var lines: Array[String] = []
	var bubble := _Bubble.new()
	var cue := _Cue.new(HintKind.Kind.USE_ZEBRA, true, true)
	var watch := _watch(t, [cue] as Array[HintWatcher], lines, bubble, HintWatch.SHOW_SECONDS, 0.0,
			HintLedger.new(), null, OBSOLETE_FOR_TESTS, FADE_FOR_TESTS)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	t.check(bubble.is_shown_now(), "the bubble is up for its show of %s seconds" % HintWatch.SHOW_SECONDS)
	cue.stop()
	cue.be_obsolete()
	var guard := 0
	while not lines.any(func(line: String) -> bool: return "obsolete after" in line) and guard < 60:
		await _frames(t, 1)
		guard += 1
	t.check(bubble.is_shown_now() and lines.any(func(line: String) -> bool: return "obsolete after" in line),
			"she does what it asks: it stands on, and the run log says it is obsolete (%s)" % [lines])
	await _frames(t, 60)
	t.check(not bubble.is_shown_now(), "and once its obsolete second is out it is gone, long before its show's time")
	t.check(not bubble.fades().is_empty() and bubble.fades().back() < 1.0 and bubble.fades().any(
			func(share: float) -> bool: return share > 0.0 and share < 1.0),
			"it faded out over its last moment (%s)" % [bubble.fades()])
	_finish(her, watch)

## **She can win the time back until the fade begins**, and not after: stopping before the fade, the bubble stands
## its show again; stopping once it fades, it goes all the same.
func _test_an_obsolete_bubble_has_its_time_back_until_the_fade_begins(t: TestRunner) -> void:
	var bus := _BUS.new()
	var leaving: Array[float] = []
	bus.thought_leaving.connect(func(seconds: float) -> void: leaving.append(seconds))
	var cue := _Cue.new(HintKind.Kind.USE_ZEBRA, true, true)
	var bubble := _Bubble.new()
	var watch := _watch(t, [cue] as Array[HintWatcher], [], bubble, HintWatch.SHOW_SECONDS, 0.0,
			HintLedger.new(), bus, 0.4, 0.1)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	cue.stop()
	cue.be_obsolete()
	await _frames(t, 8)
	cue.be_obsolete(false)
	await _frames(t, 40)
	t.check(bubble.is_shown_now() and leaving.is_empty(),
			"she stops doing it before the fade: the bubble has its time back and never fades (%s)" % [leaving])
	cue.be_obsolete()
	await _frames(t, 20)
	cue.be_obsolete(false)
	await _frames(t, 20)
	t.check(not bubble.is_shown_now() and leaving.size() == 1,
			"she stops once it fades: it goes all the same (%s)" % [leaving])
	_finish(her, watch)
	bus.free()

## **Every bubble ends in a fade**, obsolete or timed out, said once on the bus so her words fade with it.
func _test_a_bubble_fades_over_the_last_of_its_time_and_says_so_once(t: TestRunner) -> void:
	var bus := _BUS.new()
	var leaving: Array[float] = []
	bus.thought_leaving.connect(func(seconds: float) -> void: leaving.append(seconds))
	var cue := _Cue.new(HintKind.Kind.CHALK_MARK)
	var bubble := _Bubble.new()
	var watch := _watch(t, [cue] as Array[HintWatcher], [], bubble, 0.3, 0.0, HintLedger.new(), bus,
			HintWatch.OBSOLETE_SECONDS, 0.1)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 4)
	cue.stop()
	t.check(leaving.is_empty() and bubble.fades().is_empty(), "no fade while the bubble has its time")
	await _frames(t, 30)
	t.check(not bubble.is_shown_now() and leaving.size() == 1 and leaving[0] <= 0.1 and leaving[0] > 0.0,
			"a bubble that times out says once, as its last 0.1 s begin, that it is leaving (%s)" % [leaving])
	var shares := bubble.fades()
	var falling := true
	for i in range(1, shares.size()):
		falling = falling and shares[i] <= shares[i - 1]
	t.check(shares.size() > 2 and falling and shares[0] > shares.back() and shares.back() < 0.5,
			"and the cloud faded down to nothing over it (%s)" % [shares])
	_finish(her, watch)
	bus.free()

## **An arrow is true or it is not there**: an arrow that becomes untrue comes off that tick (the cloud
## says it, the sign made is none, her words follow) and the bubble becomes obsolete: it goes after its second.
func _test_an_untrue_arrow_comes_off_at_once_and_the_bubble_goes_after_its_second(t: TestRunner) -> void:
	var told: Array[String] = []
	var bus := _BUS.new()
	_listened_to(bus, told)
	var cue := _Cue.new(HintKind.Kind.BACK_TO_ROUTE, true, true)
	cue.point(Vector2i.RIGHT)
	var bubble := _Bubble.new()
	var watch := _watch(t, [cue] as Array[HintWatcher], [], bubble, HintWatch.SHOW_SECONDS, 0.0,
			HintLedger.new(), bus, 0.3, 0.05)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	cue.stop()
	cue.end()
	await _frames(t, 3)
	t.check(bubble.is_shown_now() and bubble.told_signs().back() == _signs.sign_of(
			HintKind.Kind.BACK_TO_ROUTE, Vector2i.ZERO) and told == [_up(HintKind.Kind.BACK_TO_ROUTE,
			Vector2i.RIGHT), _up(HintKind.Kind.BACK_TO_ROUTE)],
			"the arrow is off the cloud the tick it is untrue, the bubble still up, and said so (%s)" % [told])
	await _frames(t, 30)
	t.check(not bubble.is_shown_now() and told.back() == "down",
			"and the bubble, obsolete, goes after its second (%s)" % [told])
	_finish(her, watch)
	bus.free()

## **An arrow she is following is true and stays to the end**: the bubble stands its whole show.
func _test_a_true_arrow_stays_to_the_end(t: TestRunner) -> void:
	var cue := _Cue.new(HintKind.Kind.CROSS_STREET)
	cue.point(Vector2i.RIGHT)
	var bubble := _Bubble.new()
	var watch := _watch(t, [cue] as Array[HintWatcher], [], bubble, 0.4, 0.0, HintLedger.new(), null,
			0.05, 0.05)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	cue.stop()
	await _frames(t, 10)
	var arrow: Array[HintSign] = [_signs.sign_of(HintKind.Kind.CROSS_STREET, Vector2i.RIGHT)]
	t.check(bubble.is_shown_now() and bubble.told_signs() == arrow,
			"with her still on the way the arrow points and no test saying she is done, it stays with its arrow")
	await _frames(t, 30)
	t.check(not bubble.is_shown_now(), "and goes only when its time is out")
	_finish(her, watch)

## **An arrow she is following stays to the end** (**cues**): the wrong-way arrow's watcher points nowhere once she
## stands on the route again, and says the arrow is not over, so the cloud keeps the arrow it went up with, its
## words unchanged, and the bubble stands its whole show.
func _test_an_arrow_she_follows_stays_when_the_watcher_no_longer_points(t: TestRunner) -> void:
	var told: Array[String] = []
	var bus := _BUS.new()
	_listened_to(bus, told)
	var cue := _Cue.new(HintKind.Kind.BACK_TO_ROUTE, true, true)
	cue.point(Vector2i.LEFT)
	var bubble := _Bubble.new()
	var watch := _watch(t, [cue] as Array[HintWatcher], [], bubble, 0.4, 0.0, HintLedger.new(), bus,
			0.05, 0.05)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	cue.stop()
	cue.point(Vector2i.ZERO)
	await _frames(t, 5)
	var arrow: Array[HintSign] = [_signs.sign_of(HintKind.Kind.BACK_TO_ROUTE, Vector2i.LEFT)]
	t.check(bubble.is_shown_now() and bubble.told_signs() == arrow
			and told == [_up(HintKind.Kind.BACK_TO_ROUTE, Vector2i.LEFT)],
			"a watcher that points nowhere and says her arrow is not over leaves the cloud its arrow and its words (%s)" % [told])
	await _frames(t, 30)
	t.check(not bubble.is_shown_now(), "and the bubble goes when its time is out")
	_finish(her, watch)
	bus.free()

## **The cloud follows its own watcher's new ask, and only that**: a watcher that asks again while its cloud stands
## (a second press into a barrier) is told it stands, and the cloud takes the way it states now, the same show, the same
## picture; a watcher that asks no more does not re-point the cloud.
func _test_a_watcher_that_asks_again_under_its_cloud_re_points_it(t: TestRunner) -> void:
	var lines: Array[String] = []
	var told: Array[String] = []
	var bus := _BUS.new()
	_listened_to(bus, told)
	var cue := _Cue.new(HintKind.Kind.TURN_BACK)
	cue.move_its_way()
	cue.point(Vector2i.LEFT)
	var bubble := _Bubble.new()
	var watch := _watch(t, [cue] as Array[HintWatcher], lines, bubble, HintWatch.SHOW_SECONDS,
			HintWatch.COUNTED_AFTER_SECONDS, HintLedger.new(), bus)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	cue.point(Vector2i.UP)
	await _frames(t, 3)
	t.check(told == [_up(HintKind.Kind.TURN_BACK, Vector2i.LEFT), _up(HintKind.Kind.TURN_BACK, Vector2i.UP)]
			and _shows_in(lines) == 1 and cue.stood_again > 0,
			"the watcher asks again and states another way: the cloud and her words take it, it is told it stands, and no second show is counted (%s)" % [told])
	cue.stop()
	cue.point(Vector2i.RIGHT)
	var stood := cue.stood_again
	await _frames(t, 3)
	t.check(told.size() == 2 and cue.stood_again == stood,
			"and a watcher that no longer asks leaves the cloud as it stands (%s)" % [told])
	_finish(her, watch)
	bus.free()

## **A watcher whose cloud does not move with its asking leaves the cloud its way**: the wrong-way watcher armed again
## off the route, or a seen-thing watcher asking about another thing, states a way the cloud does not carry and its
## `is_over()` does not judge. The cloud keeps the way it went up with, also after its arrow went off and came back.
func _test_a_watcher_that_asks_again_with_a_cloud_that_stays_leaves_it_its_way(t: TestRunner) -> void:
	var told: Array[String] = []
	var bus := _BUS.new()
	_listened_to(bus, told)
	var cue := _Cue.new(HintKind.Kind.BACK_TO_ROUTE)
	cue.point(Vector2i.LEFT)
	var watch := _watch(t, [cue] as Array[HintWatcher], [], _Bubble.new(), HintWatch.SHOW_SECONDS,
			HintWatch.COUNTED_AFTER_SECONDS, HintLedger.new(), bus)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	cue.point(Vector2i.RIGHT)
	await _frames(t, 3)
	cue.end()
	await _frames(t, 3)
	cue.end(false)
	await _frames(t, 3)
	var left := _up(HintKind.Kind.BACK_TO_ROUTE, Vector2i.LEFT)
	t.check(told == [left, _up(HintKind.Kind.BACK_TO_ROUTE), left],
			"it asks again stating another way and is told, and the cloud keeps its own, off and back on (%s)" % [told])
	_finish(her, watch)
	bus.free()

## **A way that changes its manner and keeps its direction is another arrow**: the walk home's thought says the way back
## while home lies behind her and the way on once she has turned toward it, the step the same all along.
func _test_an_arrow_that_changes_its_manner_alone_is_drawn_anew(t: TestRunner) -> void:
	var told: Array[String] = []
	var bus := _BUS.new()
	_listened_to(bus, told)
	var cue := _Cue.new(HintKind.Kind.HEAD_HOME)
	cue.move_its_way()
	cue.point(Vector2i.LEFT)
	var bubble := _Bubble.new()
	var watch := _watch(t, [cue] as Array[HintWatcher], [], bubble, HintWatch.SHOW_SECONDS,
			HintWatch.COUNTED_AFTER_SECONDS, HintLedger.new(), bus)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	cue.walk_on()
	await _frames(t, 3)
	cue.walk_on(false)
	await _frames(t, 3)
	var back: HintSign = _signs.sign_of(HintKind.Kind.HEAD_HOME, Vector2i.LEFT, ThoughtWay.Manner.BACK)
	var walked: HintSign = _signs.sign_of(HintKind.Kind.HEAD_HOME, Vector2i.LEFT, ThoughtWay.Manner.WALK)
	t.check(bubble.told_signs() == ([back, walked, back] as Array[HintSign]),
			"turned round, walked on and turned round again, each drawn (%d signs told)" % bubble.told_signs().size())
	t.check(told == [_up(HintKind.Kind.HEAD_HOME, Vector2i.LEFT)],
			"and her words, which name no manner, are said once (%s)" % [told])
	_finish(her, watch)
	bus.free()

func _test_a_bubble_replaced_at_once_gives_its_show_back(t: TestRunner) -> void:
	var lines: Array[String] = []
	var ledger := HintLedger.new()
	var higher := _Cue.new(HintKind.Kind.BACK_TO_ROUTE, false, true)
	higher.be_urgent()
	var lower := _Cue.new(HintKind.Kind.USE_ZEBRA)
	var watch := _watch(t, [higher, lower] as Array[HintWatcher], lines, _Bubble.new(),
			HintWatch.SHOW_SECONDS, HintWatch.COUNTED_AFTER_SECONDS, ledger)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 2)
	higher.start()
	await _frames(t, 3)
	var zebra := HintKind.id_of(HintKind.Kind.USE_ZEBRA)
	t.check(ledger.has_shows_left(zebra, 1),
			"a bubble pushed out a moment after it went up leaves its hint all its shows (%s)" % [lines])
	t.check(lines.any(func(line: String) -> bool: return "given back" in line),
			"and the run log says the show was given back (%s)" % [lines])
	_finish(her, watch)

func _test_a_bubble_replaced_after_it_stood_keeps_its_show_spent(t: TestRunner) -> void:
	var lines: Array[String] = []
	var ledger := HintLedger.new()
	var higher := _Cue.new(HintKind.Kind.BACK_TO_ROUTE, false, true)
	higher.be_urgent()
	var lower := _Cue.new(HintKind.Kind.USE_ZEBRA)
	var watch := _watch(t, [higher, lower] as Array[HintWatcher], lines, _Bubble.new(),
			HintWatch.SHOW_SECONDS, 0.05, ledger)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 10)
	higher.start()
	await _frames(t, 3)
	var zebra := HintKind.id_of(HintKind.Kind.USE_ZEBRA)
	t.check(not ledger.has_shows_left(zebra, 1),
			"a bubble that stood long enough to be read and is then replaced keeps its show spent (%s)" % [lines])
	_finish(her, watch)

# ------------------------------------------------- what a thought is counted under ---

func _test_a_hint_is_counted_under_the_id_it_names_and_the_runs_it_asks(t: TestRunner) -> void:
	var lines: Array[String] = []
	var ledger := HintLedger.new()
	var dog := _Cue.new(HintKind.Kind.CROSS_STREET, false, false)
	dog.count_as(&"cross_street/dog_walker", 1)
	var watch := _watch(t, [dog] as Array[HintWatcher], lines, _Bubble.new(), QUICK_SHOW_SECONDS,
			HintWatch.COUNTED_AFTER_SECONDS, ledger)
	var her := _her(t)
	watch.use_player(her)
	await _shown_in_turn(t, dog, 3)
	t.check(lines.size() == 1, "a thing's own row is shown once a run, however often it is asked (%s)" % [lines])
	t.check(not ledger.has_shows_left(&"cross_street/dog_walker", 1), "and is counted under the hint and the row")
	t.check(ledger.has_shows_left(&"cross_street", 1), "not under the hint's own id")
	_finish(her, watch)
	var quiet_lines: Array[String] = []
	var quiet := _Cue.new(HintKind.Kind.CHALK_MARK, false, false)
	quiet.count_as(&"chalk_mark/x")
	var again := _watch(t, [quiet] as Array[HintWatcher], quiet_lines, _Bubble.new(), QUICK_SHOW_SECONDS)
	var her_again := _her(t)
	again.use_player(her_again)
	await _shown_in_turn(t, quiet, Tuning.HINT_SHOWS_PER_LESSON + 2)
	t.check(quiet_lines.size() == Tuning.HINT_SHOWS_PER_LESSON,
			"a hint that asks for the lesson's shows gets them and no more (%s)" % [quiet_lines])
	_finish(her_again, again)

## **Two ids of one row are two counts**: a thought counted under `chalk_mark/x` and one under
## `walk_wide/x` both go up in one run, each is spent once, and the plan line lists the two apart.
func _test_a_thought_counted_under_an_id_of_its_own_and_one_under_its_row_both_go_up(t: TestRunner) -> void:
	var lines: Array[String] = []
	var ledger := HintLedger.new()
	var off_her_way := _Cue.new(HintKind.Kind.CROSS_STREET, false, false)
	off_her_way.count_as(&"chalk_mark/x", 1)
	var passing := _Cue.new(HintKind.Kind.USE_ZEBRA, false, false)
	passing.count_as(&"walk_wide/x", 1)
	var per_thing := _Cue.new(HintKind.Kind.WALK_WIDE, false)
	per_thing.count_per_thing()
	var past := _Cue.new(HintKind.Kind.CHALK_MARK, false)
	past.count_per_thing()
	var watch := _watch(t, [off_her_way, passing, per_thing, past] as Array[HintWatcher], lines, _Bubble.new(),
			QUICK_SHOW_SECONDS, HintWatch.COUNTED_AFTER_SECONDS, ledger)
	var her := _her(t)
	watch.use_player(her)
	await _shown_in_turn(t, off_her_way, 2)
	await _shown_in_turn(t, passing, 2)
	var said := lines.filter(func(line: String) -> bool: return "thought bubble" in line)
	t.check(said.size() == 2 and "chalk_mark/x" in said[0] and "walk_wide/x (" in said[1],
			"each is said once, however often it is asked (%s)" % [lines])
	t.check(not ledger.has_shows_left(&"chalk_mark/x", 1) and not ledger.has_shows_left(&"walk_wide/x", 1),
			"and each is spent under its own id")
	lines.clear()
	watch.begin_walk(null)
	t.check(lines.size() == 1 and lines[0].contains("chalk_mark spent x 1") and lines[0].contains("walk_wide spent x 1"),
			"the next walk's plan line lists the two apart (%s)" % [lines])
	_finish(her, watch)

## **A thought counted under an id of its own, replaced inside its first second, gives that id back**, so it
## is not spent by a cloud nobody read.
func _test_a_thought_of_its_own_id_replaced_in_its_first_second_gives_its_own_id_back(t: TestRunner) -> void:
	var lines: Array[String] = []
	var ledger := HintLedger.new()
	var higher := _Cue.new(HintKind.Kind.BACK_TO_ROUTE, false, true)
	higher.be_urgent()
	var lower := _Cue.new(HintKind.Kind.USE_ZEBRA)
	lower.count_as(&"chalk_mark/x", 1)
	var watch := _watch(t, [higher, lower] as Array[HintWatcher], lines, _Bubble.new(), HintWatch.SHOW_SECONDS,
			HintWatch.COUNTED_AFTER_SECONDS, ledger)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 2)
	higher.start()
	await _frames(t, 3)
	t.check(lower.given_back == 1 and ledger.has_shows_left(&"chalk_mark/x", 1),
			"the replaced thought's own id is given back (%s)" % [lines])
	_finish(her, watch)

func _test_the_report_carries_the_case_and_the_thing(t: TestRunner) -> void:
	var told: Array[String] = []
	var bus := _BUS.new()
	_listened_to(bus, told)
	var cue := _Cue.new(HintKind.Kind.CROSS_STREET)
	cue.be_about_a(&"keep_away", 77, &"yeller")
	var watch := _watch(t, [cue] as Array[HintWatcher], [], _Bubble.new(), HintWatch.SHOW_SECONDS,
			HintWatch.COUNTED_AFTER_SECONDS, HintLedger.new(), bus)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 6)
	t.check(told == ["up cross_street (0, 0) keep_away 77 yeller"],
			"the cloud going up reports its case, its thing and what she calls it (%s)" % [told])
	_finish(her, watch)
	bus.free()

func _test_a_given_back_show_is_told_to_its_watcher(t: TestRunner) -> void:
	var higher := _Cue.new(HintKind.Kind.BACK_TO_ROUTE, false, true)
	higher.be_urgent()
	var lower := _Cue.new(HintKind.Kind.USE_ZEBRA)
	var watch := _watch(t, [higher, lower] as Array[HintWatcher], [], _Bubble.new())
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 2)
	higher.start()
	await _frames(t, 3)
	t.check(lower.given_back == 1, "a bubble pushed out the moment after it went up tells its watcher it was given back")
	_finish(her, watch)

# --------------------------------------------------------------- the report ---

## A bus that writes down what it is told of the cloud: "up <hint> <direction>" and "down", in order.
func _listened_to(bus: _BUS, told: Array[String]) -> void:
	bus.thought_put_up.connect(func(hint: StringName, direction: Vector2i, about: StringName, thing: int,
			called: StringName) -> void:
			told.append("up %s %s" % [hint, direction]
					+ (" %s %d %s" % [about, thing, called] if about != &"" else "")))
	bus.thought_taken_down.connect(func() -> void: told.append("down"))

## What the report says of `kind` standing with its arrow pointing `direction`.
func _up(kind: HintKind.Kind, direction := Vector2i.ZERO) -> String:
	return "up %s %s" % [HintKind.id_of(kind), direction]

func _test_the_cloud_going_up_is_reported_once_with_its_hint_and_arrow(t: TestRunner) -> void:
	var told: Array[String] = []
	var bus := _BUS.new()
	_listened_to(bus, told)
	var cue := _Cue.new(HintKind.Kind.BACK_TO_ROUTE)
	cue.point(Vector2i.LEFT)
	var watch := _watch(t, [cue] as Array[HintWatcher], [], _Bubble.new(), HintWatch.SHOW_SECONDS,
			HintWatch.COUNTED_AFTER_SECONDS, HintLedger.new(), bus)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 8)
	t.check(told == [_up(HintKind.Kind.BACK_TO_ROUTE, Vector2i.LEFT)],
			"a bubble going up reports its hint and its arrow's way once, and the ticks it stands report nothing (%s)" % [told])
	_finish(her, watch)
	bus.free()

func _test_the_cloud_is_reported_again_when_its_arrow_comes_off(t: TestRunner) -> void:
	var told: Array[String] = []
	var bus := _BUS.new()
	_listened_to(bus, told)
	var cue := _Cue.new(HintKind.Kind.BACK_TO_ROUTE)
	cue.point(Vector2i.LEFT)
	var watch := _watch(t, [cue] as Array[HintWatcher], [], _Bubble.new(), HintWatch.SHOW_SECONDS,
			HintWatch.COUNTED_AFTER_SECONDS, HintLedger.new(), bus)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	cue.stop()
	cue.point(Vector2i.DOWN)
	cue.end()
	await _frames(t, 4)
	t.check(told == [_up(HintKind.Kind.BACK_TO_ROUTE, Vector2i.LEFT), _up(HintKind.Kind.BACK_TO_ROUTE)],
			"an arrow that is no longer true is reported off the same hint, and no coming down between (%s)" % [told])
	_finish(her, watch)
	bus.free()

func _test_the_cloud_coming_down_is_reported_however_it_comes_down(t: TestRunner) -> void:
	# Its time running out.
	var told: Array[String] = []
	var bus := _BUS.new()
	_listened_to(bus, told)
	var timed := _Cue.new(HintKind.Kind.CHALK_MARK)
	var watch := _watch(t, [timed] as Array[HintWatcher], [], _Bubble.new(), 0.1,
			HintWatch.COUNTED_AFTER_SECONDS, HintLedger.new(), bus)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 2)
	timed.stop()
	await _frames(t, 14)
	t.check(told == [_up(HintKind.Kind.CHALK_MARK), "down"],
			"a bubble whose time has run out is reported coming down once (%s)" % [told])
	_finish(her, watch)
	bus.free()

	# Its watcher ending it.
	told = []
	bus = _BUS.new()
	_listened_to(bus, told)
	var ended := _Cue.new(HintKind.Kind.TURN_BACK)
	watch = _watch(t, [ended] as Array[HintWatcher], [], _Bubble.new(), HintWatch.SHOW_SECONDS,
			0.0, HintLedger.new(), bus, 0.03, 0.01)
	her = _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	ended.be_obsolete()
	ended.stop()
	await _frames(t, 10)
	t.check(told == [_up(HintKind.Kind.TURN_BACK), "down"],
			"a bubble its watcher says is obsolete is reported coming down once its second is out (%s)" % [told])
	_finish(her, watch)
	bus.free()

	# A walk beginning.
	told = []
	bus = _BUS.new()
	_listened_to(bus, told)
	var walked := _Cue.new(HintKind.Kind.WAY_TO_PARK)
	watch = _watch(t, [walked] as Array[HintWatcher], [], _Bubble.new(), HintWatch.SHOW_SECONDS,
			HintWatch.COUNTED_AFTER_SECONDS, HintLedger.new(), bus)
	her = _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	walked.stop()
	watch.begin_walk(null)
	await _frames(t, 3)
	t.check(told == [_up(HintKind.Kind.WAY_TO_PARK), "down"],
			"a walk beginning takes the cloud down and reports it once (%s)" % [told])
	watch.begin_walk(null)
	t.check(told.size() == 2, "a walk beginning with no cloud up reports nothing")
	_finish(her, watch)
	bus.free()

func _test_a_replacing_hint_is_reported_going_up(t: TestRunner) -> void:
	var told: Array[String] = []
	var bus := _BUS.new()
	_listened_to(bus, told)
	var higher := _Cue.new(HintKind.Kind.BACK_TO_ROUTE, false, true)
	higher.be_urgent()
	higher.point(Vector2i.UP)
	var lower := _Cue.new(HintKind.Kind.USE_ZEBRA)
	var watch := _watch(t, [higher, lower] as Array[HintWatcher], [], _Bubble.new(),
			HintWatch.SHOW_SECONDS, HintWatch.COUNTED_AFTER_SECONDS, HintLedger.new(), bus)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	higher.start()
	await _frames(t, 3)
	t.check(told == [_up(HintKind.Kind.USE_ZEBRA), _up(HintKind.Kind.BACK_TO_ROUTE, Vector2i.UP)],
			"a higher hint taking the cloud is reported going up, with no coming down between (%s)" % [told])
	_finish(her, watch)
	bus.free()

func _test_the_exclamation_mark_takes_the_report_down_and_the_return_puts_it_back(t: TestRunner) -> void:
	var told: Array[String] = []
	var bus := _BUS.new()
	_listened_to(bus, told)
	var cue := _Cue.new(HintKind.Kind.BACK_TO_ROUTE)
	cue.point(Vector2i.RIGHT)
	var watch := _watch(t, [cue] as Array[HintWatcher], [], _Bubble.new(), HintWatch.SHOW_SECONDS,
			HintWatch.COUNTED_AFTER_SECONDS, HintLedger.new(), bus)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	her.warn(Stroller.Alert.SOON, 5.0)
	await _frames(t, 4)
	t.check(told == [_up(HintKind.Kind.BACK_TO_ROUTE, Vector2i.RIGHT), "down"],
			"while the exclamation mark is over her the report says the cloud is down, once (%s)" % [told])
	her.stand_down(&"")
	await _frames(t, 4)
	t.check(told == [_up(HintKind.Kind.BACK_TO_ROUTE, Vector2i.RIGHT), "down",
			_up(HintKind.Kind.BACK_TO_ROUTE, Vector2i.RIGHT)],
			"and the hint is reported again when the bubble returns (%s)" % [told])
	_finish(her, watch)
	bus.free()

## **Her first step is her own** (inbox #2045 in teal-gecko: nothing before she has walked): the frame the watch
## hands its watchers says she walks when she steers (`Stroller.steering_direction()`), not when she moves, so a
## passer-by's shove that carries her is no step.
func _test_her_own_steering_is_her_first_step_and_her_being_moved_is_not(t: TestRunner) -> void:
	var lines: Array[String] = []
	var looking := _Looking.new()
	var watch := _watch(t, [looking] as Array[HintWatcher], lines, _Bubble.new())
	var her := _her(t)
	watch.use_player(her)
	var start := her.global_position
	her.velocity = Vector2(160.0, 0.0)
	await _frames(t, 4)
	t.check(her.global_position.distance_to(start) > 1.0 and not looking.walked.is_empty(),
			"a shove moves her and the watchers are asked")
	t.check(not looking.walked.has(true), "but none of the frames says she walks herself")
	her.velocity = Vector2.ZERO
	Input.action_press("move_right")
	await _frames(t, 3)
	Input.action_release("move_right")
	t.check(looking.walked.back(), "and her own steering says she does")
	_finish(her, watch)

## How many physics frames `seconds` take.
func _frames_for(seconds: float) -> int:
	return int(ceil(seconds * float(Engine.physics_ticks_per_second)))

## **A thought, once up, stands `HintWatch.STAND_SECONDS` before another replaces it**, unless the new one pre-empts
## (`HintWatcher.pre_empts()`): a higher thought due 0.2 s in goes up at the end of the second, if it still holds,
## and an urgent one at once (inbox #2040 in dappled-hawk).
func _test_a_higher_thought_waits_out_the_standing_ones_first_second_and_an_urgent_one_does_not(t: TestRunner) -> void:
	var lines: Array[String] = []
	var bubble := _Bubble.new()
	var higher := _Cue.new(HintKind.Kind.CROSS_STREET, false, true)
	var lower := _Cue.new(HintKind.Kind.USE_ZEBRA)
	var watch := _watch(t, [higher, lower] as Array[HintWatcher], lines, bubble)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 2)
	await _frames(t, _frames_for(0.2))
	higher.start()
	await _frames(t, _frames_for(0.5))
	var only_lower: Array[HintPicture] = [_pictures.picture_of(HintKind.Kind.USE_ZEBRA)]
	t.check(bubble.told() == only_lower and bubble.is_shown_now(),
			"a higher thought due 0.2 s in waits while the standing one has not stood a second (%s)" % [lines])
	await _frames(t, _frames_for(0.5))
	var in_turn: Array[HintPicture] = [_pictures.picture_of(HintKind.Kind.USE_ZEBRA),
			_pictures.picture_of(HintKind.Kind.CROSS_STREET)]
	t.check(bubble.told() == in_turn,
			"and goes up when the second is over, the standing one's show kept (%s)" % [lines])
	_finish(her, watch)

	var quick: Array[String] = []
	var quick_bubble := _Bubble.new()
	var urgent := _Cue.new(HintKind.Kind.BACK_TO_ROUTE, false, true)
	urgent.be_urgent()
	var below := _Cue.new(HintKind.Kind.USE_ZEBRA)
	var second_watch := _watch(t, [urgent, below] as Array[HintWatcher], quick, quick_bubble)
	var second_her := _her(t)
	second_watch.use_player(second_her)
	await _frames(t, 2)
	urgent.start()
	await _frames(t, 3)
	var at_once: Array[HintPicture] = [_pictures.picture_of(HintKind.Kind.USE_ZEBRA),
			_pictures.picture_of(HintKind.Kind.BACK_TO_ROUTE)]
	t.check(quick_bubble.told() == at_once, "an urgent thought replaces the standing one at once (%s)" % [quick])
	_finish(second_her, second_watch)

	var gone_lines: Array[String] = []
	var gone_bubble := _Bubble.new()
	var fleeting := _Cue.new(HintKind.Kind.CROSS_STREET, false, true)
	var standing := _Cue.new(HintKind.Kind.USE_ZEBRA)
	var third_watch := _watch(t, [fleeting, standing] as Array[HintWatcher], gone_lines, gone_bubble)
	var third_her := _her(t)
	third_watch.use_player(third_her)
	await _frames(t, 2)
	fleeting.start()
	await _frames(t, _frames_for(0.3))
	fleeting.stop()
	await _frames(t, _frames_for(1.5))
	t.check(gone_bubble.told() == only_lower,
			"a waiting thought that no longer holds when the second is over is never put up (%s)" % [gone_lines])
	_finish(third_her, third_watch)

## **The watch tells a watcher each way its cloud comes down** (`HintWatcher.cloud_down()`): its obsolete second out,
## another thought taking its place, a walk beginning; and not while it stands or is lowered under the exclamation mark.
## Its time running out is the case below with the real watcher.
func _test_a_watcher_is_told_each_way_its_cloud_comes_down(t: TestRunner) -> void:
	var low := _Cue.new(HintKind.Kind.USE_ZEBRA)
	var high := _Cue.new(HintKind.Kind.BACK_TO_ROUTE, false, true)
	high.be_urgent()
	var bubble := _Bubble.new()
	var watch := _watch(t, [high, low] as Array[HintWatcher], [], bubble, HintWatch.SHOW_SECONDS, 0.0,
			HintLedger.new(), null, OBSOLETE_FOR_TESTS, FADE_FOR_TESTS)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	t.check(low.came_down == 0, "it is not told while its cloud stands")
	her.warn(Stroller.Alert.SOON, 5.0)
	await _frames(t, 3)
	t.check(low.came_down == 0, "nor while the exclamation mark lowers it: the cloud comes back")
	her.stand_down(&"")
	await _frames(t, 3)
	high.start()
	await _frames(t, 3)
	t.check(low.came_down == 1, "it is told when another thought takes its place (%d, shown %s)" % [low.came_down, bubble.is_shown_now()])
	high.stop()
	high.be_obsolete()
	var guard := 0
	while high.came_down == 0 and guard < 90:
		await _frames(t, 1)
		guard += 1
	t.check(high.came_down == 1, "and when its obsolete second runs out")
	await _frames(t, 100)
	var before := high.came_down + low.came_down
	t.check(bubble.is_shown_now(), "fixture: a cloud stands again")
	watch.begin_walk(null)
	t.check(high.came_down + low.came_down == before + 1, "a walk beginning says it of the standing cloud, once")
	_finish(her, watch)

## **The doorstep's cloud is not put up again when it ends early** (she waits eight seconds, the arrow shows her the way, she
## walks off): the real watcher with the real watch, the order of calls the game makes. The watcher asks nothing again after
## the cloud is down, and the one show is counted once, so day 2's thought is not left with none.
func _test_the_doorsteps_cloud_is_not_put_up_again_after_it_ends_early(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game())
	var watcher := WayToParkWatcher.new(map, _NoView.new())
	watcher.begin_walk(_DoorRoute.new())
	var ledger := HintLedger.new()
	var bubble := _Bubble.new()
	var watch := _watch(t, [watcher] as Array[HintWatcher], [], bubble, HintWatch.SHOW_SECONDS, 0.0, ledger, null,
			OBSOLETE_FOR_TESTS, FADE_FOR_TESTS)
	var her := _her(t)
	watcher.asks(HintFrame.new(her.global_position, Vector2.DOWN, WayToParkWatcher.ON_THE_DOORSTEP_SECONDS + 0.5, false, false))
	watch.use_player(her)
	await _frames(t, 3)
	t.check(bubble.is_shown_now(), "after eight seconds on the doorstep the cloud is up, with the arrow")
	var left := ledger.shows_left(&"way_to_park", Tuning.HINT_SHOWS_PER_LESSON)
	her.global_position += Vector2(Tuning.TILE_SIZE * 3, 0)
	await _frames(t, 90)
	t.check(not bubble.is_shown_now(), "she walks off and its obsolete second runs out")
	await _frames(t, 60)
	t.check(not bubble.is_shown_now(), "it does not come up again")
	t.check(ledger.shows_left(&"way_to_park", Tuning.HINT_SHOWS_PER_LESSON) == left,
			"and no second show is counted (%d left)" % ledger.shows_left(&"way_to_park", Tuning.HINT_SHOWS_PER_LESSON))
	_finish(her, watch)

## **The doorstep's cloud is not put up again when its time runs out** (she stays on the doorstep): the real watcher with the
## real watch, the way a cloud ends that the case above leaves out. Its show is short so the time runs out in a few frames;
## one show is counted, not two.
func _test_the_doorsteps_cloud_is_not_put_up_again_when_its_time_runs_out(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game())
	var watcher := WayToParkWatcher.new(map, _NoView.new())
	watcher.begin_walk(_DoorRoute.new())
	var ledger := HintLedger.new()
	var bubble := _Bubble.new()
	var watch := _watch(t, [watcher] as Array[HintWatcher], [], bubble, 0.3, 0.0, ledger, null,
			OBSOLETE_FOR_TESTS, FADE_FOR_TESTS)
	var her := _her(t)
	watcher.asks(HintFrame.new(her.global_position, Vector2.DOWN, WayToParkWatcher.ON_THE_DOORSTEP_SECONDS + 0.5, false, false))
	watch.use_player(her)
	await _frames(t, 3)
	t.check(bubble.is_shown_now(), "after eight seconds on the doorstep the cloud is up")
	var left := ledger.shows_left(&"way_to_park", Tuning.HINT_SHOWS_PER_LESSON)
	await _frames(t, 40)
	t.check(not bubble.is_shown_now(), "its time runs out and it goes")
	await _frames(t, 60)
	t.check(not bubble.is_shown_now() and ledger.shows_left(&"way_to_park", Tuning.HINT_SHOWS_PER_LESSON) == left,
			"and it is not put up again: no second show is counted (%d left)" % ledger.shows_left(&"way_to_park", Tuning.HINT_SHOWS_PER_LESSON))
	_finish(her, watch)

## A watcher of one show a run that stays counted through a lost day, as the walk home's is.
func _staying_cue() -> _Cue:
	var cue := _Cue.new(HintKind.Kind.HEAD_HOME)
	cue.count_as(HintKind.id_of(HintKind.Kind.HEAD_HOME), 1)
	cue.stay_counted()
	return cue

## The shows the walk home's hint has left in `ledger`, of its one.
func _head_home_left(ledger: HintLedger) -> int:
	return ledger.shows_left(HintKind.id_of(HintKind.Kind.HEAD_HOME), 1)

## **A show that a lost day does not give back is counted only once she has seen it**, a bubble that stood
## `COUNTED_AFTER_SECONDS`, and then a lost attempt leaves it counted.
func _test_a_show_that_stays_is_counted_only_once_seen(t: TestRunner) -> void:
	var lines: Array[String] = []
	var ledger := HintLedger.new()
	var bubble := _Bubble.new()
	var watch := _watch(t, [_staying_cue()] as Array[HintWatcher], lines, bubble, HintWatch.SHOW_SECONDS,
			HintWatch.COUNTED_AFTER_SECONDS, ledger)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	t.check(bubble.is_shown_now() and _head_home_left(ledger) == 1, "up, and not yet counted (%s)" % [lines])
	await _frames(t, _frames_for(HintWatch.COUNTED_AFTER_SECONDS + 0.2))
	t.check(_head_home_left(ledger) == 0, "counted once it has stood its second (%s)" % [lines])
	ledger.give_back()
	t.check(_head_home_left(ledger) == 0, "and still counted when the day is lost")
	_finish(her, watch)

## **It is not counted where she could not see it**: a walk that ends inside the bubble's first second, the
## exclamation mark over it, and a thought that became obsolete before it (though its obsolete second keeps it
## up past the count).
func _test_a_show_that_stays_is_not_counted_where_she_could_not_see_it(t: TestRunner) -> void:
	var ledger := HintLedger.new()
	var bubble := _Bubble.new()
	var lines: Array[String] = []
	var watch := _watch(t, [_staying_cue()] as Array[HintWatcher], lines, bubble, HintWatch.SHOW_SECONDS,
			HintWatch.COUNTED_AFTER_SECONDS, ledger)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	watch.begin_walk(null)
	t.check(_head_home_left(ledger) == 1, "a walk that ends within the first second counts nothing")
	await _frames(t, 3)
	her.warn(Stroller.Alert.SOON, 30.0)
	await _frames(t, _frames_for(HintWatch.COUNTED_AFTER_SECONDS + 0.5))
	t.check(_head_home_left(ledger) == 1, "nothing is counted while the exclamation mark hides it")
	_finish(her, watch)
	var woke_ledger := HintLedger.new()
	var woke_bubble := _Bubble.new()
	var woke_cue := _staying_cue()
	var woke_lines: Array[String] = []
	var woke := _watch(t, [woke_cue] as Array[HintWatcher], woke_lines, woke_bubble, HintWatch.SHOW_SECONDS,
			HintWatch.COUNTED_AFTER_SECONDS, woke_ledger)
	var woke_her := _her(t)
	woke.use_player(woke_her)
	await _frames(t, 3)
	woke_cue.stop()
	woke_cue.be_obsolete()
	var guard := 0
	while (woke_bubble.is_shown_now() or guard < 3) and guard < 400:
		await _frames(t, 1)
		guard += 1
	t.check(not woke_bubble.is_shown_now() and _head_home_left(woke_ledger) == 1,
			"a thought obsolete before its second is not counted, though it stands past it (%s)" % [woke_lines])
	woke_ledger.give_back()
	t.check(_head_home_left(woke_ledger) == 1, "and a lost day does not count it either")
	_finish(woke_her, woke)

## **It waits behind a higher thought and still shows**, and one a higher thought replaces inside its first
## second keeps its show for the next time.
func _test_a_show_that_stays_waits_behind_a_higher_thought(t: TestRunner) -> void:
	var ledger := HintLedger.new()
	var bubble := _Bubble.new()
	var lines: Array[String] = []
	var higher := _Cue.new(HintKind.Kind.TURN_BACK, false)
	higher.be_urgent()
	var cue := _staying_cue()
	var watch := _watch(t, [higher, cue] as Array[HintWatcher], lines, bubble, 1.5, 0.8, ledger)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	higher.start()
	await _frames(t, 3)
	higher.stop()
	t.check(_head_home_left(ledger) == 1, "replaced inside its first second, its one show is not spent")
	var up: Array[HintPicture] = [_pictures.picture_of(HintKind.Kind.HEAD_HOME),
			_pictures.picture_of(HintKind.Kind.TURN_BACK), _pictures.picture_of(HintKind.Kind.HEAD_HOME)]
	await _frames(t, _frames_for(1.5 + 1.0))
	t.check(bubble.told() == up and _head_home_left(ledger) == 0,
			"it goes up again once the higher thought has had its time, and counts when seen (%s)" % [lines])
	_finish(her, watch)
