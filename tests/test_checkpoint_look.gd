extends RefCounted
## What the guard at a checkpoint's booth is seen doing (`CheckpointLook`): standing with a small motion of his own,
## his hand raised while he warns her of a crossing of his door, not drawn while he is inside with her, and standing
## anew once he is out. The look is made round a fake event (`FakeEvent.look_for()`) and drawn through a recording
## drawer, and it is drawn only when it says its picture has changed, as the game draws it. Where he stands and when
## his hand goes up are `tests/test_day_reach.gd`'s and the checkpoint controller's suites'.

const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")

## How long a booth's hold takes her, in seconds of the guard being inside.
const INSIDE_FOR := 2.0

var _guard := ModelledFigure.guard()
var _toward_the_viewer := EightDirection.nearest(Vector2.DOWN)

func run(t: TestRunner) -> void:
	await _test_he_moves_while_he_stands(t)
	await _test_his_hand_is_up_in_the_frame_the_warning_begins(t)
	await _test_he_stands_anew_when_he_comes_back_out(t)

## One booth, its event and the canvas its look draws on.
class Booth extends RefCounted:
	var event := FakeEvent.new()
	var drawer := RecordingEventDrawer.new()
	var look: EventLook
	## The guard's picture on the canvas the last time it was drawn, "" where he is not on it.
	var shown := ""

	func _init(t: TestRunner) -> void:
		var row := Shipped.rows().by_id("checkpoint_hut")
		look = event.look_for(row, drawer)
		look.stand_as(BodyStance.new(row, Vector2.ZERO, false, false, event.heading))

	## One frame of the game: the look says whether it is to be drawn anew, and only then is it. Answers whether it was.
	func frame(t: TestRunner) -> bool:
		if not look.redraw_if_the_picture_changed():
			return false
		# A canvas of its own for each drawing, so that what the drawer holds of it is this one.
		var canvas := Node2D.new()
		canvas.draw.connect(func() -> void: look.draw_body(canvas))
		t.add_child(canvas)
		await t.get_tree().process_frame
		var men := drawer.shown_on(canvas).filter(func(entry: Dictionary) -> bool: return entry["kind"] == &"stand")
		shown = men[0]["picture"] if not men.is_empty() else ""
		canvas.free()
		return true

	func free_it() -> void:
		event.free()

func _plain() -> String:
	return _guard.picture(ModelledFigure.Pose.STANDING, _toward_the_viewer, 0.0)

## **The man at the booth is no statue** (inbox #2880: "it's a general rule that living entities should have some form of
## movement or animation").
func _test_he_moves_while_he_stands(t: TestRunner) -> void:
	var booth := Booth.new(t)
	var stood_in := {}
	for step in 120:
		booth.event.tick(0.5, 0.0)
		await booth.frame(t)
		stood_in[booth.shown] = true
	t.check(stood_in.size() > 3, "the guard is seen in one picture after another while he stands (%s)" % [stood_in.keys()])
	booth.free_it()

## His warning does not wait for a motion to end: it is drawn in the frame it begins, whichever way he stood.
func _test_his_hand_is_up_in_the_frame_the_warning_begins(t: TestRunner) -> void:
	var booth := Booth.new(t)
	var raised := _guard.picture(ModelledFigure.Pose.ALERT, _toward_the_viewer, 0.0)
	var stood_in := {}
	var late := 0
	for second in 40:
		booth.event.tick(1.0, 0.0)
		await booth.frame(t)
		stood_in[booth.shown] = true
		booth.event.guard_warning = true
		late += int(not await booth.frame(t) or booth.shown != raised)
		booth.event.guard_warning = false
		await booth.frame(t)
		booth.event.tick(0.37 * second, 0.0)
	t.check(stood_in.size() > 3, "the warning comes on him in more than one picture (%s)" % [stood_in.keys()])
	t.check(late == 0, "and his hand is up in the frame it begins (%d times it is not)" % late)
	booth.free_it()

## **Inside with her he is not drawn, and out again he stands as if he had just come to a stop**, in the plain picture,
## rather than going on from where his motion was.
func _test_he_stands_anew_when_he_comes_back_out(t: TestRunner) -> void:
	var booth := Booth.new(t)
	var drawn_inside := 0
	var went_on := 0
	for round in 20:
		# Out of the plain picture when she is taken in.
		for step in 200:
			booth.event.tick(0.25, 0.0)
			await booth.frame(t)
			if booth.shown != _plain():
				break
		booth.event.guard_inside = true
		booth.event.chatting = true
		await booth.frame(t)
		drawn_inside += int(booth.shown != "")
		for step in int(INSIDE_FOR / 0.25):
			booth.event.tick(0.25, 0.0)
			await booth.frame(t)
		booth.event.guard_inside = false
		booth.event.chatting = false
		went_on += int(not await booth.frame(t) or booth.shown != _plain())
	t.check(drawn_inside == 0, "the guard is not drawn while he is inside (%d times he is)" % drawn_inside)
	t.check(went_on == 0, "and he comes out standing plainly (%d of 20 times he does not)" % went_on)
	booth.free_it()
