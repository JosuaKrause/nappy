extends RefCounted
## `ParkFigure`, one of a park's people as a node: when it draws itself anew, and what is left of it once the
## person has gone. Handed an atlas that remembers what it was asked for, and a drawn view a case moves. When
## each motion is due is `tests/test_park_person_clock.gd`'s.

const RecordingAtlas := preload("res://tests/recording_atlas.gd")
## Where the figure is, the ground a screen shows with it in the middle, and one far away.
const PLACE := Vector2(400.0, 300.0)
const ON_IT := Rect2(80.0, 120.0, 640.0, 360.0)
const ELSEWHERE := Rect2(4000.0, 4000.0, 640.0, 360.0)
## Game seconds a case plays, and how much faster than the clock on the wall.
const PLAYED := 15.0
const FASTER := 40.0

## A screen with no viewport behind it, whose box a case moves.
class MovedView extends DrawnView:
	var _shown := ON_IT

	func look_at(shown: Rect2) -> void:
		_shown = shown

	## Overrides DrawnView.has_screen.
	func has_screen() -> bool:
		return true

	## Overrides DrawnView.box.
	func box() -> Rect2:
		return _shown

func run(t: TestRunner) -> void:
	for kind: ParkPeople.Pose in ParkPeople.Pose.values():
		await _test_it_moves_only_where_it_is_seen(t, kind)
		await _test_what_stays_when_they_have_gone(t, kind)
	await _test_its_shadow_moves_with_it(t)
	await _test_nothing_is_drawn_once_its_pictures_are_freed(t)

func _figure(t: TestRunner, kind: ParkPeople.Pose, atlas: AtlasLibrary, view: DrawnView) -> ParkFigure:
	var who := ParkPersonLook.CHILDREN[0] if kind in [ParkPeople.Pose.CHILD, ParkPeople.Pose.CHILD_ON_FOOT] else ParkPersonLook.GROWN_UPS[0]
	var figure := ParkFigure.new()
	figure.dress(atlas, ParkPeople.Placed.new(PLACE, Color.WHITE,
			ParkPersonLook.new(kind, who, ParkPersonLook.SOUTH), 7), view)
	t.add_child(figure)
	return figure

## Plays `PLAYED` seconds of the game and answers on how many of its frames the figure drew itself: it asks
## for its own pictures on no other.
func _drawn_frames(t: TestRunner, atlas: RecordingAtlas) -> int:
	var clock := Engine.time_scale
	Engine.time_scale = FASTER
	var played := 0.0
	var drawn := 0
	while played < PLAYED:
		await t.get_tree().process_frame
		played += t.get_process_delta_time()
		if not atlas.pictures_asked().is_empty():
			drawn += 1
	Engine.time_scale = clock
	return drawn

## **Off the screen nothing of it is drawn, and it comes back as it would have been**: on the screen it
## draws itself again and again, off it not once, and on the first frame back it is drawn anew, and only once
## for all it missed.
func _test_it_moves_only_where_it_is_seen(t: TestRunner, kind: ParkPeople.Pose) -> void:
	var named: String = ParkPeople.Pose.find_key(kind)
	var atlas := RecordingAtlas.new()
	var view := MovedView.new()
	var figure := _figure(t, kind, atlas, view)
	await t.get_tree().process_frame
	t.check(not atlas.pictures_asked().is_empty(), "%s is drawn on its first frame" % named)
	var seen := await _drawn_frames(t, atlas)
	t.check(seen >= 5, "on the screen it draws itself again as it moves (%d times in %.0fs)" % [seen, PLAYED])
	view.look_at(ELSEWHERE)
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	atlas.pictures_asked()
	var unseen := await _drawn_frames(t, atlas)
	t.check(unseen == 0, "off the screen not once (%d)" % unseen)
	view.look_at(ON_IT)
	# The game's time stands still meanwhile, or a blink due just then is a second drawing of its own.
	var clock := Engine.time_scale
	Engine.time_scale = 0.0
	var back := 0
	for _frame in 2:
		await t.get_tree().process_frame
		if not atlas.pictures_asked().is_empty():
			back += 1
	Engine.time_scale = clock
	t.check(back == 1, "back on it, it is drawn once for all it missed, and at once (%d times in 2 frames)" % back)
	var again := await _drawn_frames(t, atlas)
	t.check(again >= 5, "and it goes on moving (%d times in %.0fs)" % [again, PLAYED])
	figure.free()

## **Only the person goes**: the bench, or the pail and the sand, is drawn on with its shadow, nobody's coat
## or head is, and nothing moves there any more.
func _test_what_stays_when_they_have_gone(t: TestRunner, kind: ParkPeople.Pose) -> void:
	var named: String = ParkPeople.Pose.find_key(kind)
	var atlas := RecordingAtlas.new()
	var figure := _figure(t, kind, atlas, MovedView.new())
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	atlas.pictures_asked()
	figure.step_away()
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	var left := atlas.pictures_asked().map(func(name: StringName) -> String: return String(name).get_file())
	var stays := {
		ParkPeople.Pose.SITTING: ["bench_south", "bench_south"],
		ParkPeople.Pose.STANDING: [],
		ParkPeople.Pose.CHILD_ON_FOOT: [],
		ParkPeople.Pose.CHILD: ["child_south_digs_left", "park_child_south_digs_left"],
	}
	left.sort()
	_same(t, left, stays[kind], "once %s has gone, what is drawn is what stays and its shadow" % named)
	t.check(await _drawn_frames(t, atlas) == 0, "and it is not drawn again")
	figure.free()

## **The shadow is the one of the pose**: as somebody standing moves their weight from one leg to the other, the
## shadow of either is cast.
func _test_its_shadow_moves_with_it(t: TestRunner) -> void:
	var atlas := RecordingAtlas.new()
	var figure := _figure(t, ParkPeople.Pose.STANDING, atlas, MovedView.new())
	var cast := {}
	var clock := Engine.time_scale
	Engine.time_scale = FASTER
	var played := 0.0
	while played < PLAYED:
		await t.get_tree().process_frame
		played += t.get_process_delta_time()
		for asked in atlas.pictures_asked():
			if String(asked).contains("long-shadows"):
				cast[String(asked).get_file()] = true
	Engine.time_scale = clock
	for leg in ParkPersonClock.ON_A_LEG:
		t.check(cast.has("park_stander_south_%s_loose" % leg), "the shadow with the %s is cast (%s)"
				% [leg, cast.keys()])
	figure.free()

## **A figure whose pictures the residency has freed asks for none**, and has them again when it is prepared.
func _test_nothing_is_drawn_once_its_pictures_are_freed(t: TestRunner) -> void:
	var atlas := RecordingAtlas.new()
	var figure := _figure(t, ParkPeople.Pose.STANDING, atlas, MovedView.new())
	figure.residence().set_resident(false)
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	atlas.pictures_asked()
	t.check(await _drawn_frames(t, atlas) == 0, "freed, it draws nothing")
	figure.residence().set_resident(true)
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	t.check(not atlas.pictures_asked().is_empty(), "and prepared again it is drawn")
	figure.free()

func _same(t: TestRunner, got: Variant, wanted: Variant, what: String) -> void:
	t.check(got == wanted, "%s (%s, wanted %s)" % [what, got, wanted])
