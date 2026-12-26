extends RefCounted
## What a man who comes after her is seen doing (`PursuerLook`), for each thing his
## event can say of him and each way he can face: standing, warning her, coming at her slowly,
## running, reaching for her, walking off and holding somebody. The look is made round a fake event (`FakeEvent.look_for()`) answering
## what the real one answers in each situation, and drawn through a recording drawer. That the event says it
## at the right moment is `tests/test_events_pursuit.gd`'s and `tests/test_event_views.gd`'s, and what a pose
## looks like at which ground is `tests/test_modelled_figure.gd`'s.

const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")
const ModelledPictures := preload("res://tests/modelled_pictures.gd")

## What each situation is, the answers that are not the fake's quiet ones, and the pose he is drawn in.
## First what all the men have in common, then what is an officer's own, the policeman's or the guardsman's,
## and the robber's.
var _everybodys: Array[Array] = [
	["before he has set off", {}, ModelledFigure.Pose.STANDING],
	["warning her where he stands before he charges", {"telegraphing": true, "telegraphing_still": true,
			"standing_for_its_notice": true}, ModelledFigure.Pose.ALERT],
	["chasing her", {"striding": true, "pursuing": true}, ModelledFigure.Pose.RUNNING],
	["within his lunge of her", {"striding": true, "pursuing": true, "at_her": true},
			ModelledFigure.Pose.LUNGING],
	["walking off", {"striding": true, "on_its_way_out": true}, ModelledFigure.Pose.WALKING],
]
var _officers: Array[Array] = [
	["waiting for her", {"waiting": true}, ModelledFigure.Pose.STANDING],
	["standing with her through a stop", {"striding": true, "stopped_her": true},
			ModelledFigure.Pose.STANDING],
	["walking back with somebody", {"striding": true, "on_its_way_out": true, "holding": true},
			ModelledFigure.Pose.HOLDING],
]
var _robbers: Array[Array] = [
	["waiting for her behind a corner", {"waiting": true}, ModelledFigure.Pose.STANDING],
	["waiting for her with her in sight", {"waiting": true, "facing_her": true}, ModelledFigure.Pose.STANDING],
	["noticing her, before his first step", {"telegraphing": true}, ModelledFigure.Pose.ALERT],
	["coming at her through his notice", {"telegraphing": true, "striding": true},
			ModelledFigure.Pose.CREEPING],
	["stopped at his standoff, his notice not over", {"telegraphing": true, "travelled": 60.0},
			ModelledFigure.Pose.ALERT],
]

func run(t: TestRunner) -> void:
	for situation in _everybodys + _officers:
		await _test_he_is_drawn_in_the_pose_of(t, "policeman_giving_chase", ModelledFigure.policeman(), situation)
		await _test_he_is_drawn_in_the_pose_of(t, "guardsman_giving_chase", ModelledFigure.guard(), situation)
	for id: String in ["masked_pursuer", "door_guard", "van_guard_giving_chase"]:
		for situation in _everybodys:
			await _test_he_is_drawn_in_the_pose_of(t, id, ModelledFigure.guard(), situation)
	for id: String in ["alley_robbery", "robber_giving_chase"]:
		for situation in _everybodys + (_robbers if id == "alley_robbery" else []):
			await _test_he_is_drawn_in_the_pose_of(t, id, ModelledFigure.robber(), situation)
	_test_he_is_drawn_again_when_his_picture_changes_and_only_then(t)
	_test_he_is_drawn_in_every_frame_while_he_walks_and_once_he_stops(t)
	_test_he_never_bobs(t)
	for id: String in ["alley_robbery", "masked_pursuer", "guardsman_giving_chase"]:
		await _test_he_moves_while_he_waits_and_the_warning_cuts_in(t, id)
	_test_his_head_turns_only_while_he_has_not_noticed_her(t)

func _row(id := "policeman_giving_chase") -> EventDef:
	return Shipped.rows().by_id(id)

## Every way he faces: his heading, or for a man who waits with her in sight, the way she is while he heads
## the other way.
func _test_he_is_drawn_in_the_pose_of(t: TestRunner, id: String, figure: ModelledFigure,
		situation: Array) -> void:
	var name: String = situation[0]
	var answers: Dictionary = situation[1]
	var pose: ModelledFigure.Pose = situation[2]
	var all_of_him := ModelledPictures.all(figure)
	var wrong: Array[String] = []
	for sector in 8:
		var event := FakeEvent.new()
		event.travelled = 30.0
		event.heading = Vector2.from_angle(deg_to_rad(sector * 45.0))
		for answer: String in answers:
			if answer == "facing_her":
				event.line_to_her = event.heading * 220.0
				event.heading = -event.heading
			else:
				event.set(answer, answers[answer])
		var drawer := RecordingEventDrawer.new()
		var look := event.look_for(_row(id), drawer)
		look.stand_as(BodyStance.new(_row(id), Vector2.ZERO, false, false, event.heading))
		var canvas := Node2D.new()
		canvas.draw.connect(func() -> void: look.draw_body(canvas))
		t.add_child(canvas)
		await t.get_tree().process_frame
		var his: Array[Dictionary] = drawer.shown_on(canvas).filter(func(drawn: Dictionary) -> bool:
				return all_of_him.has(drawn["picture"]))
		if his.size() != 1 or his[0]["picture"] != figure.picture(pose, sector, event.travelled) \
				or his[0]["mirrored"] != figure.is_mirrored(pose, sector) or his[0]["foot"] != figure.off_his_ground(pose, sector, event.travelled) + figure.foot():
			wrong.append("%s: %s" % [GroundShadow.WAYS[sector], his])
		canvas.free()
		event.free()
	t.check(wrong.is_empty(),
			"'%s' %s is drawn %s, once and on the ground, every way he faces and mirrored where he has no picture (%s)"
			% [id, name, ModelledFigure.WORDS[pose], wrong])

## The gate that spares an event a drawing (`EventLook.redraw_if_the_picture_changed()`) asks for one for
## every new picture of his run, and for none between two.
func _test_he_is_drawn_again_when_his_picture_changes_and_only_then(t: TestRunner) -> void:
	var event := FakeEvent.new()
	event.striding = true
	event.pursuing = true
	var look := event.look_for(_row())
	var figure := ModelledFigure.policeman()
	look.redraw_if_the_picture_changed()
	var before := figure.picture(ModelledFigure.Pose.RUNNING, 0, 0.0)
	var missed := 0
	var idle := 0
	var changes := 0
	for tick in 400:
		event.tick(1.0 / 60.0, 0.5)
		var now := figure.picture(ModelledFigure.Pose.RUNNING, 0, event.travelled)
		var asked := look.redraw_if_the_picture_changed()
		changes += 1 if now != before else 0
		missed += 1 if now != before and not asked else 0
		idle += 1 if now == before and asked else 0
		before = now
	t.check(changes > ModelledFigure.RUN_PICTURES and missed == 0,
			"every new picture of his run is drawn (%d of %d missed)" % [missed, changes])
	t.check(idle == 0, "and nothing between two of them (%d)" % idle)
	event.at_her = true
	t.check(look.redraw_if_the_picture_changed(), "and so is his lunge, with no ground covered")
	event.free()

## A walk has more pictures than there are ticks to show them, so it is drawn in every frame, holding somebody
## as well, and once more when he stops, where he stands; and never again until something changes.
func _test_he_is_drawn_in_every_frame_while_he_walks_and_once_he_stops(t: TestRunner) -> void:
	for holding: bool in [false, true]:
		var event := FakeEvent.new()
		event.striding = true
		event.on_its_way_out = true
		event.holding = holding
		var look := event.look_for(_row())
		event.tick(1.0 / 60.0, 1.3)
		var asked := 0
		for frame in 10:
			asked += 1 if look.redraw_if_the_picture_changed() else 0
		t.check(asked == 10, "%s, he is drawn in every frame between two ticks (%d of 10)"
				% ["holding somebody" if holding else "walking off", asked])
		event.striding = false
		event.tick(1.0 / 60.0, 0.0)
		t.check(look.redraw_if_the_picture_changed() and not look.redraw_if_the_picture_changed(),
				"and once when he stops")
		event.free()

## The charging dog, who is drawn by hand, is asked the same over the same ground, and is lifted.
func _test_he_never_bobs(t: TestRunner) -> void:
	var highest := {}
	for row: EventDef in [_row(), _row("alley_robbery"), _row("guardsman_giving_chase"),
			_row("charging_dog")]:
		var event := FakeEvent.new()
		event.striding = true
		event.pursuing = true
		var look := event.look_for(row)
		highest[row.id()] = 0.0
		for ground in 100:
			event.travelled = ground
			highest[row.id()] = minf(highest[row.id()], look.current_bob())
		event.free()
	t.check(highest["charging_dog"] < 0.0 and is_zero_approx(highest["policeman_giving_chase"])
			and is_zero_approx(highest["alley_robbery"]) and is_zero_approx(highest["guardsman_giving_chase"]),
			"his legs carry him, so nothing lifts him over his stride, as it does the dog (%s)" % highest)

## What the look draws now on a canvas of its own.
func _drawn(t: TestRunner, look: EventLook, drawer: RecordingEventDrawer) -> String:
	var canvas := Node2D.new()
	canvas.draw.connect(func() -> void: look.draw_body(canvas))
	t.add_child(canvas)
	await t.get_tree().process_frame
	var pictures := drawer.shown_on(canvas)
	canvas.free()
	return pictures[0]["picture"] if not pictures.is_empty() else ""

## **Waiting, he is no statue** (inbox #2880: "it's a general rule that living entities should have some form of movement or
## animation"), **and what he does next cuts in at once from whatever he was at**: his warning is drawn in the frame it
## begins, from any of the pictures he waits in.
func _test_he_moves_while_he_waits_and_the_warning_cuts_in(t: TestRunner, id: String) -> void:
	var event := FakeEvent.new()
	event.waiting = true
	# Seen at a slant, where his weight shows.
	event.heading = EightDirection.way(1)
	var drawer := RecordingEventDrawer.new()
	var look := event.look_for(_row(id), drawer)
	look.stand_as(BodyStance.new(_row(id), Vector2.ZERO, false, false, event.heading))
	var warns := EventPictures.modelled(_row(id).look().picture())[0].picture(ModelledFigure.Pose.ALERT, 1, 0.0)
	var waited_in := {}
	var late := 0
	look.redraw_if_the_picture_changed()
	for second in 40:
		event.tick(1.0, 0.0)
		look.redraw_if_the_picture_changed()
		waited_in[await _drawn(t, look, drawer)] = true
		event.waiting = false
		event.telegraphing = true
		event.telegraphing_still = true
		event.standing_for_its_notice = true
		late += int(not look.redraw_if_the_picture_changed() or await _drawn(t, look, drawer) != warns)
		event.waiting = true
		event.telegraphing = false
		event.telegraphing_still = false
		event.standing_for_its_notice = false
		# As long again as it takes him to come to any of his pictures.
		look.redraw_if_the_picture_changed()
		event.tick(0.37 * second, 0.0)
	t.check(waited_in.size() > 3, "'%s' waits in more than one picture (%s)" % [id, waited_in.keys()])
	t.check(late == 0, "and his warning is drawn in the frame it begins, whatever he was at (%d times it is not)" % late)
	event.free()

## A man with nobody to watch looks aside now and then; one who stands with her looks nowhere else, and the robber, who faces
## her while he waits, never does.
func _test_his_head_turns_only_while_he_has_not_noticed_her(t: TestRunner) -> void:
	var looked := {}
	for who: Array in [["guardsman_giving_chase", "waiting"], ["guardsman_giving_chase", "stopped_her"], ["alley_robbery", "waiting"]]:
		var id: String = who[0]
		var event := FakeEvent.new()
		event.set(who[1] as StringName, true)
		var drawer := RecordingEventDrawer.new()
		var look := event.look_for(_row(id), drawer)
		look.stand_as(BodyStance.new(_row(id), Vector2.ZERO, false, false, event.heading))
		var canvas := Node2D.new()
		t.add_child(canvas)
		var aside := false
		for step in 120:
			event.tick(0.5, 0.0)
			look.redraw_if_the_picture_changed()
			look.draw_body(canvas)
			for drawn in drawer.shown_on(canvas):
				aside = aside or String(drawn["picture"]).contains("_looks_")
		looked[" ".join(who)] = aside
		canvas.free()
		event.free()
	t.check(looked.values() == [true, false, false], "the head turns only while he has not noticed her (%s)" % looked)
