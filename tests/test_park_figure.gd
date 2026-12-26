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
		if kind != ParkPeople.Pose.CHILD_SWINGING:
			await _test_what_stays_when_they_have_gone(t, kind)
	await _test_the_seat_swings_out_when_its_child_has_gone(t)
	await _test_who_pushes_keeps_the_time_of_who_swings(t)
	await _test_the_wait_to_get_up_ends_where_the_seat_hangs_straight(t)
	await _test_its_shadow_moves_with_it(t)
	await _test_nothing_is_drawn_once_its_pictures_are_freed(t)

func _figure(t: TestRunner, kind: ParkPeople.Pose, atlas: AtlasLibrary, view: DrawnView) -> ParkFigure:
	var who := ParkPersonLook.GROWN_UPS[0] if kind in [ParkPeople.Pose.SITTING, ParkPeople.Pose.STANDING] else ParkPersonLook.CHILDREN[0]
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
		ParkPeople.Pose.CHILD_PUSHING: [],
		ParkPeople.Pose.CHILD: ["child_south_digs_left", "park_child_south_digs_left"],
	}
	left.sort()
	_same(t, left, stays[kind], "once %s has gone, what is drawn is what stays and its shadow" % named)
	t.check(await _drawn_frames(t, atlas) == 0, "and it is not drawn again")
	figure.free()

## **The seat of a swing swings out by itself**: from the frame its child has gone, only the seat on its chains is drawn, with the
## shadow it has there, again and again until it hangs still, and then no more.
func _test_the_seat_swings_out_when_its_child_has_gone(t: TestRunner) -> void:
	var atlas := RecordingAtlas.new()
	var figure := _figure(t, ParkPeople.Pose.CHILD_SWINGING, atlas, MovedView.new())
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	atlas.pictures_asked()
	figure.step_away()
	var seats := {}
	var others: Array[String] = []
	var clock := Engine.time_scale
	Engine.time_scale = FASTER / 4.0
	var played := 0.0
	while played < PLAYED:
		await t.get_tree().process_frame
		played += t.get_process_delta_time()
		for asked in atlas.pictures_asked():
			var named := String(asked).get_file()
			if named.begins_with("seat_"):
				seats[named] = true
			elif not named.begins_with("swings_left_"):
				others.append(named)
	Engine.time_scale = clock
	t.check(seats.size() >= 5 and others.is_empty(), "the empty seat alone swings on (%s, not %s)" % [seats.keys(), others])
	t.check(await _drawn_frames(t, atlas) == 0 and not figure.is_processing(), "and once it hangs still nothing is asked of it")
	figure.free()

## **Who pushes is never out of step with who swings**, though the residency prepared the one a while before the other: the
## hands are up while the seat is the farthest back and hang while it is the farthest ahead. And once who swings has gone and
## nothing of their seat moves any more, who pushes goes on.
func _test_who_pushes_keeps_the_time_of_who_swings(t: TestRunner) -> void:
	var atlas := RecordingAtlas.new()
	var swings := _figure(t, ParkPeople.Pose.CHILD_SWINGING, atlas, MovedView.new())
	var pushes := _figure(t, ParkPeople.Pose.CHILD_PUSHING, atlas, MovedView.new())
	pushes.keep_time_with(swings)
	pushes.residence().set_resident(false)
	var clock := Engine.time_scale
	Engine.time_scale = FASTER / 10.0
	var played := 0.0
	while played < 1.3:
		await t.get_tree().process_frame
		played += t.get_process_delta_time()
	pushes.residence().set_resident(true)
	var hands := {"swings_0": [], "swings_%d" % (ParkSwing.PICTURES / 2): []}
	var seat := ""
	var pushing := ""
	while played < PLAYED * 2.0:
		await t.get_tree().process_frame
		played += t.get_process_delta_time()
		for asked in atlas.pictures_asked():
			var named := String(asked).get_file()
			if named.ends_with("_coat"):
				if named.begins_with("swings_"):
					seat = named.trim_suffix("_coat")
				else:
					pushing = named.trim_suffix("_coat")
		var seen: Array = hands.get(seat, [])
		if pushing != "" and not seen.has(pushing):
			seen.append(pushing)
	t.check(not (hands["swings_0"] as Array).is_empty() and (hands["swings_0"] as Array).all(func(pose: String) -> bool:
			return pose in ["pushes_3", "pushes_4"]), "prepared later, the hands are at the back when the seat is there (%s)" % [hands])
	_same(t, hands["swings_%d" % (ParkSwing.PICTURES / 2)], ["pushes_0"], "and hang when it is the farthest ahead")
	swings.step_away()
	Engine.time_scale = FASTER / 4.0
	var waited := 0.0
	while swings.is_processing() and waited < PLAYED:
		await t.get_tree().process_frame
		waited += t.get_process_delta_time()
	atlas.pictures_asked()
	var goes_on := {}
	var since := 0.0
	while since < ParkSwing.THERE_AND_BACK * 2.0:
		await t.get_tree().process_frame
		since += t.get_process_delta_time()
		for asked in atlas.pictures_asked():
			var named := String(asked).get_file()
			if named.begins_with("pushes_") and named.ends_with("_coat"):
				goes_on[named] = true
	t.check(not swings.is_processing() and goes_on.size() >= 3,
			"once the seat hangs still for good, who pushes goes on (%s)" % [goes_on.keys()])
	Engine.time_scale = clock
	swings.free()
	pushes.free()

## **Who swings is waited for until the seat hangs straight down** (`gets_up_in()`), from wherever it is: asked with the seat the
## farthest back, the wait is some of the swing, and the seat drawn once it has passed is the one that hangs straight.
func _test_the_wait_to_get_up_ends_where_the_seat_hangs_straight(t: TestRunner) -> void:
	var atlas := RecordingAtlas.new()
	var figure := _figure(t, ParkPeople.Pose.CHILD_SWINGING, atlas, MovedView.new())
	var clock := Engine.time_scale
	Engine.time_scale = 0.25
	var seat := ""
	var played := 0.0
	while seat != "seat_0" and played < PLAYED:
		await t.get_tree().process_frame
		played += t.get_process_delta_time()
		seat = _last_seat(atlas, seat)
	var wait := figure.gets_up_in(0.0)
	var passed := 0.0
	while passed < wait + 0.02:
		await t.get_tree().process_frame
		passed += t.get_process_delta_time()
		seat = _last_seat(atlas, seat)
	Engine.time_scale = clock
	t.check(wait > 0.3 and wait < ParkSwing.THERE_AND_BACK and seat == "seat_%d" % (ParkSwing.PICTURES / 4),
			"asked at the back, they get up %.2fs on, with the seat hanging straight (%s)" % [wait, seat])
	figure.free()

## The seat's picture asked for last since the last ask, `before` where none was.
func _last_seat(atlas: RecordingAtlas, before: String) -> String:
	var found := before
	for asked in atlas.pictures_asked():
		var named := String(asked).get_file()
		if named.begins_with("seat_"):
			found = named
	return found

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
