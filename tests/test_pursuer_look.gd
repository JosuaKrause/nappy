extends RefCounted
## What a man who comes after her and is drawn from a model is seen doing (`PursuerLook`), for each thing his
## event can say of him and each way he can face: standing, his hand raised, running, reaching for her,
## walking off and holding somebody. The look is made round a fake event (`FakeEvent.look_for()`) answering
## what the real one answers in each situation, and drawn through a recording drawer. That the event says it
## at the right moment is `tests/test_events_pursuit.gd`'s and `tests/test_event_views.gd`'s, and what a pose
## looks like at which ground is `tests/test_modelled_figure.gd`'s.

const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")
const ModelledPictures := preload("res://tests/modelled_pictures.gd")

## What each situation is, the answers that are not the fake's quiet ones, and the pose he is drawn in.
var _situations: Array[Array] = [
	["before he has set off", {}, ModelledFigure.Pose.STANDING],
	["waiting for her", {"waiting": true}, ModelledFigure.Pose.STANDING],
	["his hand up before he charges", {"telegraphing": true, "telegraphing_still": true,
			"standing_for_its_notice": true}, ModelledFigure.Pose.ALERT],
	["chasing her", {"striding": true, "pursuing": true}, ModelledFigure.Pose.RUNNING],
	["within his lunge of her", {"striding": true, "pursuing": true, "at_her": true},
			ModelledFigure.Pose.LUNGING],
	["standing with her through a stop", {"striding": true, "stopped_her": true},
			ModelledFigure.Pose.STANDING],
	["walking off", {"striding": true, "on_its_way_out": true}, ModelledFigure.Pose.WALKING],
	["walking back with somebody", {"striding": true, "on_its_way_out": true, "holding": true},
			ModelledFigure.Pose.HOLDING],
]

func run(t: TestRunner) -> void:
	for situation in _situations:
		await _test_he_is_drawn_in_the_pose_of(t, situation)
	_test_he_is_drawn_again_when_his_picture_changes_and_only_then(t)
	_test_he_never_bobs(t)

func _row() -> EventDef:
	return Shipped.rows().by_id("policeman_giving_chase")

func _test_he_is_drawn_in_the_pose_of(t: TestRunner, situation: Array) -> void:
	var name: String = situation[0]
	var answers: Dictionary = situation[1]
	var pose: ModelledFigure.Pose = situation[2]
	var figure := ModelledFigure.policeman()
	var all_of_him := ModelledPictures.all(figure)
	var wrong: Array[String] = []
	for sector in 8:
		var event := FakeEvent.new()
		for answer: String in answers:
			event.set(answer, answers[answer])
		event.heading = Vector2.from_angle(deg_to_rad(sector * 45.0))
		event.travelled = 30.0
		var drawer := RecordingEventDrawer.new()
		var look := event.look_for(_row(), drawer)
		look.stand_as(BodyStance.new(_row(), Vector2.ZERO, false, false, event.heading))
		var canvas := Node2D.new()
		canvas.draw.connect(func() -> void: look.draw_body(canvas))
		t.add_child(canvas)
		await t.get_tree().process_frame
		var his: Array[Dictionary] = drawer.shown_on(canvas).filter(func(drawn: Dictionary) -> bool:
				return all_of_him.has(drawn["picture"]))
		if his.size() != 1 or his[0]["picture"] != figure.picture(pose, sector, 30.0) \
				or his[0]["mirrored"] or his[0]["foot"] != figure.foot():
			wrong.append("%s: %s" % [GroundShadow.WAYS[sector], his])
		canvas.free()
		event.free()
	t.check(wrong.is_empty(), "%s he is drawn %s, once, unmirrored and on the ground, every way he faces (%s)"
			% [name, ModelledFigure.WORDS[pose], wrong])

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
	t.check(changes > ModelledFigure.FRAMES and missed == 0,
			"every new picture of his run is drawn (%d of %d missed)" % [missed, changes])
	t.check(idle == 0, "and nothing between two of them (%d)" % idle)
	event.at_her = true
	t.check(look.redraw_if_the_picture_changed(), "and so is his lunge, with no ground covered")
	event.free()

## The guardsman, who is drawn by hand, is asked the same over the same ground, and is lifted.
func _test_he_never_bobs(t: TestRunner) -> void:
	var highest := {}
	for row: EventDef in [_row(), Shipped.rows().by_id("guardsman_giving_chase")]:
		var event := FakeEvent.new()
		event.striding = true
		event.pursuing = true
		var look := event.look_for(row)
		highest[row.id()] = 0.0
		for ground in 100:
			event.travelled = ground
			highest[row.id()] = minf(highest[row.id()], look.current_bob())
		event.free()
	t.check(highest["guardsman_giving_chase"] < 0.0 and is_zero_approx(highest["policeman_giving_chase"]),
			"his legs carry him, so nothing lifts him over his stride, as it does the guardsman (%s)" % highest)
