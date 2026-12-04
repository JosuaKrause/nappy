extends RefCounted
## `HintWatch`: asks the watchers it is handed and puts the winner up, counted, one at a time, a
## higher one replacing a lower one, and not while the exclamation mark is over her; a walk's start
## takes the bubble down and re-arms every watcher. The picture the bubble is told is the one the
## pictures answer for the winner's kind and subject, and a hint with no picture to show is neither
## shown nor counted; the sign it is told is the one the signs answer for the winner's kind and the
## direction its arrow points, made again when that direction changes; a bubble whose watcher says
## its moment is over comes down at once. Watchers,
## pictures and signs are fakes that answer on cue and the bubble is a fake
## that records what it is told; frames pass for real (the watch ticks in physics).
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
	var _subject: Array[StringName] = []
	var _tints: Array[Color] = []
	var _direction := Vector2i.ZERO
	var _over := false

	func _init(the_kind: HintKind.Kind, applies := true, every := false) -> void:
		_kind = the_kind
		_applies = applies
		_every_time = every

	func start() -> void:
		_applies = true

	func stop() -> void:
		_applies = false

	## Points the hint's arrow `direction`.
	func point(direction: Vector2i) -> void:
		_direction = direction

	## Says the hint's moment is over, or is not.
	func end(over := true) -> void:
		_over = over

	func walks() -> Array[TutorialRoute]:
		return _walks

	## Overrides HintWatcher.kind.
	func kind() -> HintKind.Kind:
		return _kind

	## Overrides HintWatcher.every_time.
	func every_time() -> bool:
		return _every_time

	## Names the thing the hint is about, as the pictures are asked, and the colours it is drawn in.
	func about(names: Array[StringName], tints: Array[Color] = []) -> void:
		_subject = names
		_tints = tints

	## Overrides HintWatcher.subject_tints.
	func subject_tints() -> Array[Color]:
		return _tints

	## Overrides HintWatcher.subject.
	func subject() -> Array[StringName]:
		return _subject

	## Overrides HintWatcher.direction.
	func direction() -> Vector2i:
		return _direction

	## Overrides HintWatcher.is_over.
	func is_over(_frame: HintFrame) -> bool:
		return _over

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
	var _asked: Array[Array] = []
	var _asked_tints: Array[Array] = []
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
	func subjects_asked() -> Array[Array]:
		return _asked

	## The colours the pictures were asked with, in order.
	func tints_asked() -> Array[Array]:
		return _asked_tints

	## The directions the pictures were asked with, in order.
	func directions_asked() -> Array[Vector2i]:
		return _asked_directions

	## Overrides HintPictures.of.
	func of(kind: HintKind.Kind, subject: Array[StringName], tints: Array[Color] = [],
			direction := Vector2i.ZERO) -> HintPicture:
		_asked.append(subject)
		_asked_tints.append(tints)
		_asked_directions.append(direction)
		if _without.has(kind):
			return null
		return picture_of(kind)

## The signs of the hints: one sign of its own per kind and direction, the same every time.
class _Signs extends HintSigns:
	var _made := {}

	## The sign the kind and direction are answered, the same one every time.
	func sign_of(kind: HintKind.Kind, direction := Vector2i.ZERO) -> HintSign:
		var key := [kind, direction]
		if not _made.has(key):
			_made[key] = HintSign.new(&"ui/hint_sign_noise", direction)
		var made: HintSign = _made[key]
		return made

	## Overrides HintSigns.of.
	func of(kind: HintKind.Kind, direction := Vector2i.ZERO) -> HintSign:
		return sign_of(kind, direction)

## A bubble that records what it is told to show and draws nothing.
class _Bubble extends ThoughtBubble:
	var _shown_now := false
	var _told: Array[HintPicture] = []
	var _told_signs: Array[HintSign] = []

	func is_shown_now() -> bool:
		return _shown_now

	func told() -> Array[HintPicture]:
		return _told

	func told_signs() -> Array[HintSign]:
		return _told_signs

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

func run(t: TestRunner) -> void:
	await _test_the_first_watcher_to_apply_wins_and_is_counted_once(t)
	await _test_a_higher_hint_replaces_a_lower_one_that_is_shown_now(t)
	await _test_an_every_time_hint_shows_past_the_lessons_limit(t)
	await _test_a_lesson_hint_stops_at_its_limit(t)
	await _test_a_timed_bubble_goes_after_its_show(t)
	await _test_the_exclamation_mark_wins_the_column(t)
	await _test_a_walk_starts_afresh(t)
	await _test_the_bubble_is_the_watchs_and_stands_over_her_once(t)
	await _test_the_bubble_keeps_one_offset_from_her_while_she_moves(t)
	await _test_the_bubble_is_told_the_picture_of_the_winners_kind_and_subject(t)
	await _test_a_hint_with_no_picture_is_neither_shown_nor_counted(t)
	await _test_the_bubble_is_told_the_winners_sign_with_its_picture(t)
	await _test_the_sign_is_made_for_the_direction_the_arrow_points_and_again_when_it_changes(t)
	await _test_the_pictures_are_asked_with_the_way_the_watcher_points(t)
	_test_a_walk_says_the_shows_each_hint_has_left(t)
	await _test_a_bubble_whose_moment_is_over_comes_down_before_its_time(t)
	await _test_a_bubble_taken_down_at_once_does_not_use_up_a_show(t)
	await _test_a_bubble_replaced_at_once_gives_its_show_back(t)
	await _test_a_bubble_replaced_after_it_stood_keeps_its_show_spent(t)
	await _test_the_cloud_going_up_is_reported_once_with_its_hint_and_arrow(t)
	await _test_the_cloud_is_reported_again_when_its_arrow_turns(t)
	await _test_the_cloud_coming_down_is_reported_however_it_comes_down(t)
	await _test_a_replacing_hint_is_reported_going_up(t)
	await _test_the_exclamation_mark_takes_the_report_down_and_the_return_puts_it_back(t)

var _pictures := _Pictures.new()
var _signs := _Signs.new()

func _watch(t: TestRunner, watchers: Array[HintWatcher], lines: Array[String], bubble: _Bubble,
		show_seconds := HintWatch.SHOW_SECONDS, counted_after := HintWatch.COUNTED_AFTER_SECONDS,
		ledger := HintLedger.new(), bus: _BUS = null) -> HintWatch:
	var watch := HintWatch.new()
	watch.name = "HintWatch"
	watch.use_bus(bus)
	watch.equip(RunTrace.new(func(kind: String, text: String) -> void:
			lines.append("%s %s" % [kind, text])))
	watch.setup(ledger, watchers, _pictures, _signs, bubble, show_seconds, counted_after)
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

func _test_a_walk_starts_afresh(t: TestRunner) -> void:
	var lines: Array[String] = []
	var bubble := _Bubble.new()
	var cue := _Cue.new(HintKind.Kind.WAY_TO_PARK)
	var watch := _watch(t, [cue] as Array[HintWatcher], lines, bubble)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	cue.stop()
	var route := TutorialRoute.new(null, StreetNetwork.Segment.new(Vector2i.ZERO, true),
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
	var watchers: Array[HintWatcher] = [
		_Cue.new(HintKind.Kind.BACK_TO_ROUTE, false, true),
		_Cue.new(HintKind.Kind.WALK_WIDE, false),
		_Cue.new(HintKind.Kind.WAY_TO_PARK, false),
	]
	var watch := _watch(t, watchers, lines, _Bubble.new(), HintWatch.SHOW_SECONDS,
			HintWatch.COUNTED_AFTER_SECONDS, ledger)
	watch.begin_walk(null)
	var limit := Tuning.HINT_SHOWS_PER_LESSON
	var expected := "plan hint shows left: back_to_route every time, walk_wide %d, way_to_park %d" % [
			limit, limit - 1]
	t.check(lines == [expected], "a walk's start says what each hint has left (%s)" % [lines])
	lines.clear()
	ledger.record_show(&"walk_wide")
	watch.begin_walk(null)
	t.check(lines.size() == 1 and lines[0].contains("walk_wide %d," % (limit - 1)),
			"and says it again at the next walk's start with the shows since (%s)" % [lines])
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
	var names: Array[StringName] = [&"events/skip"]
	var coat: Array[Color] = [Color.CRIMSON]
	cue.about(names, coat)
	var watch := _watch(t, [cue] as Array[HintWatcher], lines, bubble)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	var up: Array[HintPicture] = [_pictures.picture_of(HintKind.Kind.TURN_BACK)]
	t.check(bubble.told() == up, "the picture answered for the winner's kind is the one told")
	t.check(_pictures.subjects_asked().has(names as Array),
			"and the pictures were asked with the very thing the hint is about")
	t.check(_pictures.tints_asked().has(coat as Array), "and the colours the street draws it in")
	_finish(her, watch)

func _test_the_pictures_are_asked_with_the_way_the_watcher_points(t: TestRunner) -> void:
	var lines: Array[String] = []
	var bubble := _Bubble.new()
	var cue := _Cue.new(HintKind.Kind.CROSS_STREET)
	cue.point(Vector2i.DOWN)
	var watch := _watch(t, [cue] as Array[HintWatcher], lines, bubble)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	t.check(_pictures.directions_asked().has(Vector2i.DOWN),
			"the pictures are asked with the way the hint points, so a crosswalk is laid the way its street runs")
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
	await _frames(t, 3)
	var in_turn: Array[HintSign] = [_signs.sign_of(HintKind.Kind.WALK_THROUGH_HUT),
			_signs.sign_of(HintKind.Kind.CHALK_MARK)]
	t.check(bubble.told_signs() == in_turn,
			"the bubble is told each winner's own sign with its picture (%d told)" % bubble.told_signs().size())
	_finish(her, watch)

func _test_the_sign_is_made_for_the_direction_the_arrow_points_and_again_when_it_changes(t: TestRunner) -> void:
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
			"the bubble is told the sign made for the direction the watcher points (%d told)" % bubble.told_signs().size())
	cue.stop()
	cue.point(Vector2i.UP)
	await _frames(t, 3)
	var then_up: Array[HintSign] = [_signs.sign_of(HintKind.Kind.TURN_BACK, Vector2i.LEFT),
			_signs.sign_of(HintKind.Kind.TURN_BACK, Vector2i.UP)]
	t.check(bubble.told_signs() == then_up and lines.size() == 1,
			"a direction that changes while it is up makes the sign again, the same show (%d told)" % bubble.told_signs().size())
	_finish(her, watch)

## **A bubble taken down before she could see it leaves the lesson its show**; one that stood for
## `counted_after` seconds first is counted, and the lesson's few shows run out.
func _test_a_bubble_taken_down_at_once_does_not_use_up_a_show(t: TestRunner) -> void:
	var times := Tuning.HINT_SHOWS_PER_LESSON + 2
	var flashed: Array[String] = []
	var bubble := _Bubble.new()
	var cue := _Cue.new(HintKind.Kind.TURN_BACK, false, false)
	var watch := _watch(t, [cue] as Array[HintWatcher], flashed, bubble, 4.0, 10.0)
	var her := _her(t)
	watch.use_player(her)
	for i in times:
		cue.end(false)
		cue.start()
		await _frames(t, 2)
		cue.end()
		await _frames(t, 2)
		cue.stop()
		await _frames(t, 2)
	var given_back := flashed.filter(func(line: String) -> bool: return line.contains("given back"))
	t.check(given_back.size() >= times and not flashed.any(func(line: String) -> bool: return line.contains("(show 2)")),
			"a bubble that comes down as soon as it is up gives its show back, so each goes up as the first (%s)"
			% [flashed])
	_finish(her, watch)
	var stood: Array[String] = []
	var kept_bubble := _Bubble.new()
	var kept_cue := _Cue.new(HintKind.Kind.TURN_BACK, false, false)
	var kept := _watch(t, [kept_cue] as Array[HintWatcher], stood, kept_bubble, 4.0, 0.03)
	var kept_her := _her(t)
	kept.use_player(kept_her)
	for i in times:
		kept_cue.end(false)
		kept_cue.start()
		await _frames(t, 8)
		kept_cue.end()
		await _frames(t, 2)
		kept_cue.stop()
		await _frames(t, 2)
	t.check(stood.filter(func(line: String) -> bool: return line.contains("(show")).size()
			== Tuning.HINT_SHOWS_PER_LESSON and not stood.any(func(line: String) -> bool: return line.contains("given back")),
			"one that stood its while is a show, and the lesson's few run out (%s)" % [stood])
	_finish(kept_her, kept)

func _test_a_bubble_whose_moment_is_over_comes_down_before_its_time(t: TestRunner) -> void:
	var lines: Array[String] = []
	var bubble := _Bubble.new()
	var cue := _Cue.new(HintKind.Kind.BACK_TO_ROUTE, true, true)
	cue.point(Vector2i.RIGHT)
	var watch := _watch(t, [cue] as Array[HintWatcher], lines, bubble)
	var her := _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	t.check(bubble.is_shown_now(), "the bubble is up for its show of %s seconds" % HintWatch.SHOW_SECONDS)
	cue.stop()
	cue.end()
	await _frames(t, 2)
	t.check(not bubble.is_shown_now(),
			"a watcher saying its moment is over takes the bubble down at once, long before its time")
	_finish(her, watch)

func _test_a_bubble_replaced_at_once_gives_its_show_back(t: TestRunner) -> void:
	var lines: Array[String] = []
	var ledger := HintLedger.new()
	var higher := _Cue.new(HintKind.Kind.BACK_TO_ROUTE, false, true)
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

# --------------------------------------------------------------- the report ---

## A bus that writes down what it is told of the cloud: "up <hint> <direction>" and "down", in order.
func _listened_to(bus: _BUS, told: Array[String]) -> void:
	bus.thought_put_up.connect(func(hint: StringName, direction: Vector2i) -> void:
			told.append("up %s %s" % [hint, direction]))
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

func _test_the_cloud_is_reported_again_when_its_arrow_turns(t: TestRunner) -> void:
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
	cue.point(Vector2i.DOWN)
	await _frames(t, 4)
	t.check(told == [_up(HintKind.Kind.BACK_TO_ROUTE, Vector2i.LEFT),
			_up(HintKind.Kind.BACK_TO_ROUTE, Vector2i.DOWN)],
			"the arrow turning reports the same hint with its new way, and no coming down between (%s)" % [told])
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
			0.0, HintLedger.new(), bus)
	her = _her(t)
	watch.use_player(her)
	await _frames(t, 3)
	ended.end()
	ended.stop()
	await _frames(t, 3)
	t.check(told == [_up(HintKind.Kind.TURN_BACK), "down"],
			"a bubble its watcher says is over is reported coming down (%s)" % [told])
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
