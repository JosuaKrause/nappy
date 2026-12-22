extends RefCounted
## The barrier's loose tape (`CordonRibbon`): where it runs, and where it sorts while it is up and on the ground.
## What it looks like is judged by eye.

const RecordingAtlas := preload("res://tests/recording_atlas.gd")
const HERE := Vector2(100, 60)
const THERE := Vector2(133, 60)

func run(t: TestRunner) -> void:
	await _test_it_is_seen_while_it_runs(t)
	await _test_where_somebody_crosses_it_lies_under_her_wheels(t)
	await _test_handed_across_it_lies_on_the_ground_from_the_first(t)

static func _a_pole(t: TestRunner, at: Vector2) -> CordonPole:
	var pole := CordonPole.new()
	pole.use_atlas(RecordingAtlas.new())
	pole.position = at
	t.add_child(pole)
	return pole

static func _a_ribbon(t: TestRunner) -> CordonRibbon:
	var ribbon := CordonRibbon.new()
	ribbon.use_atlas(RecordingAtlas.new())
	t.add_child(ribbon)
	return ribbon

static func _pass(t: TestRunner, seconds: float) -> void:
	await t.get_tree().create_timer(seconds).timeout
	await t.get_tree().process_frame

func _test_it_is_seen_while_it_runs(t: TestRunner) -> void:
	var here := _a_pole(t, HERE)
	var there := _a_pole(t, THERE)
	var ribbon := _a_ribbon(t)
	await _pass(t, 0.05)
	t.check(not ribbon.visible, "with no pole to run from it is not seen")
	ribbon.run_to_pole(here, there, false)
	await _pass(t, 0.05)
	t.check(ribbon.visible and ribbon.runs_from(here), "it is there at once between two poles")
	t.check(ribbon.position.y > HERE.y - 1.0 and ribbon.position.y < HERE.y,
			"over what is behind its line and under what is before it (%.2f)" % ribbon.position.y)
	ribbon.take_in()
	await _pass(t, 0.05)
	t.check(not ribbon.visible, "and gone at once where the closed stretch takes its place")
	for node: Node in [ribbon, here, there]:
		node.free()

## The pram's wheels are past the line while she has still to come to it: anybody within her reach of it is drawn
## over tape that lies on the ground.
func _test_where_somebody_crosses_it_lies_under_her_wheels(t: TestRunner) -> void:
	var here := _a_pole(t, HERE)
	var there := _a_pole(t, THERE)
	var ribbon := _a_ribbon(t)
	ribbon.run_to_pole(here, there, true)
	await _pass(t, 0.4)
	t.check(ribbon.visible and ribbon.position.y <= HERE.y - ParkCordon.HER_REACH,
			"sunk, it sorts behind her as she comes to it (%.1f)" % (ribbon.position.y - HERE.y))
	ribbon.run_to_pole(here, there, false)
	await _pass(t, 0.4)
	t.check(ribbon.position.y > HERE.y - 1.0, "and it comes up again behind her")
	for node: Node in [ribbon, here, there]:
		node.free()

func _test_handed_across_it_lies_on_the_ground_from_the_first(t: TestRunner) -> void:
	var here := _a_pole(t, HERE)
	var there := _a_pole(t, HERE + Vector2(66, 0))
	var ribbon := _a_ribbon(t)
	ribbon.lie_across(here, there)
	await _pass(t, 0.02)
	t.check(ribbon.visible and ribbon.position.y <= HERE.y - ParkCordon.HER_REACH,
			"it goes across the open gap along the ground")
	for node: Node in [ribbon, here, there]:
		node.free()
