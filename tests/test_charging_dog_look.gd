extends RefCounted
## The dog that comes at her, as it is drawn (`ChargingDogLook`): that it comes round to her as it stands up, that it is
## drawn running from the frame it is put down, and that it leaves at a trot. Which stage of its charge shows which pose is
## `tests/test_event_views.gd`'s, and that nothing of it stands in her view as it is made `tests/test_no_pop_in.gd`'s. Asked
## of a real event drawn over real frames through a recording drawer, since the poses follow the charge itself.

const STEP := 1.0 / 60.0
const DrawnEvent := preload("res://tests/drawn_event.gd")

func run(t: TestRunner) -> void:
	await _test_it_comes_round_to_her_as_it_stands_up(t)
	await _test_one_sent_at_her_runs_from_its_first_frame(t)

## It sits facing along the street and she comes from below: standing up it faces the diagonal between, and then her.
func _test_it_comes_round_to_her_as_it_stands_up(t: TestRunner) -> void:
	var where := WhereSheIs.nowhere()
	var def := Shipped.rows().by_id("charging_dog").for_day(Tuning.RUN_TAUGHT_DAY + 1)
	var dog := DrawnEvent.build(t, def, false, null, null, Vector2.ZERO, Vector2.RIGHT, where)
	where.tell(Vector2(0.0, def.notice_within() + 60.0))
	dog.step(STEP)
	await DrawnEvent.frames(t)
	t.check(_picture(dog).contains("sit_east"), "it sits the way it was put there (%s)" % _picture(dog))
	where.tell(Vector2(0.0, def.notice_within() * 0.8))
	var ways: Array[String] = []
	for i in 24:
		dog.step(STEP)
		await DrawnEvent.frames(t)
		var way := _picture(dog).get_file().get_slice("_", 1)
		if ways.is_empty() or ways[-1] != way:
			ways.append(way)
	t.check(ways == ["east", "south-east", "south"], "and comes round to her by the way between (%s)" % [ways])
	dog.free()

func _test_one_sent_at_her_runs_from_its_first_frame(t: TestRunner) -> void:
	var where := WhereSheIs.nowhere()
	where.tell(Vector2(500.0, 0.0))
	var dog := DrawnEvent.build(t, Shipped.rows().by_id("charging_dog"), false, null, null, Vector2.ZERO, Vector2.RIGHT, where)
	await DrawnEvent.frames(t)
	t.check(_picture(dog).contains("/sprint_"), "it is drawn running before its first step (%s)" % _picture(dog))
	dog.free()

func _picture(dog: EventInstance) -> String:
	for entry in DrawnEvent.shown(dog):
		if entry.canvas == dog and entry.kind == &"stand":
			return entry.picture
	return ""
