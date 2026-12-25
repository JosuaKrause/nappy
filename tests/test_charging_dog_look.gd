extends RefCounted
## The dog that comes at her, as it is drawn (`ChargingDogLook`): that it comes round to her as it stands up, that it is
## drawn running from the frame it is put down, that it leaves at a trot, and that it barks while it warns and never once it
## has given up. Which stage of its charge shows which pose is
## `tests/test_event_views.gd`'s, and that nothing of it stands in her view as it is made `tests/test_no_pop_in.gd`'s. Asked
## of a real event drawn over real frames through a recording drawer, since the poses follow the charge itself.

const STEP := 1.0 / 60.0
const DrawnEvent := preload("res://tests/drawn_event.gd")
## A dog that covers less than this gets nowhere, in px/s, and what nobody sees it hang for, in seconds.
const GETS_NOWHERE := 25.0
const A_BLINK := 0.07

func run(t: TestRunner) -> void:
	await _test_it_comes_round_to_her_as_it_stands_up(t)
	await _test_one_sent_at_her_runs_from_its_first_frame(t)
	await _test_stopped_in_its_run_it_stands(t)
	await _test_waiting_it_barks_and_given_up_it_does_not(t)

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

## Sent at her against a barrier across the whole street, it runs up to it, is held there, straight before her or pushed
## slowly along it toward her row: nowhere is it drawn in a bound, which has it in the air, for longer than a blink while it
## gets nowhere, and it stands on its feet for the rest. The barrier stands on a real map's record of what is shut, since what
## holds the dog is the chase's own step.
func _test_stopped_in_its_run_it_stands(t: TestRunner) -> void:
	for row: int in [12, 15]:
		var map := CityMap.new(Lattices.game(), Vector2i(40, 24))
		map.fill_rect(Rect2i(0, 0, 40, 24), GameEnums.TileType.SIDEWALK)
		var across: Array[Vector2i] = []
		for y in 24:
			across.append(Vector2i(20, y))
		map.obstruct_tiles(1, across)
		var where := WhereSheIs.nowhere()
		where.tell(map.tile_to_world(Vector2i(26, row)))
		var dog := DrawnEvent.build(t, Shipped.rows().by_id("charging_dog"), false, null, map,
				map.tile_to_world(Vector2i(14, 12)), Vector2.RIGHT, where)
		await DrawnEvent.frames(t)
		var ran := 0
		var stood := 0
		var hangs := 0
		var longest := 0
		for i in 240:
			dog.step(STEP)
			if dog.is_gone() or dog.is_on_its_way_out():
				break
			await DrawnEvent.frames(t)
			var bounds := _picture(dog).contains("/sprint_")
			var gets_on := dog.covered_in_the_last_tick() > GETS_NOWHERE * STEP
			ran += 1 if bounds and gets_on else 0
			stood += 1 if not gets_on and _picture(dog).contains("/alert") else 0
			hangs = hangs + 1 if bounds and not gets_on else 0
			longest = maxi(longest, hangs)
		t.check(ran > 10, "it ran up to the barrier (%d ticks)" % ran)
		t.check(stood > 10 and longest * STEP < A_BLINK,
				"and held there it stands (%d ticks) and never hangs in a bound (%.2f s)" % [stood, longest * STEP])
		dog.free()

## A dog whose chase is over makes no noise, so none is drawn: sent against a barrier across the whole street it gives up,
## and through its stand facing her and all its way off not one picture of it barks. One that waits for her barks as it warns.
func _test_waiting_it_barks_and_given_up_it_does_not(t: TestRunner) -> void:
	var here := WhereSheIs.nowhere()
	var def := Shipped.rows().by_id("charging_dog").for_day(Tuning.RUN_TAUGHT_DAY + 1)
	var waiting := DrawnEvent.build(t, def, false, null, null, Vector2.ZERO, Vector2.RIGHT, here)
	here.tell(Vector2(0.0, def.notice_within() * 0.8))
	var warned := 0
	for i in 90:
		waiting.step(STEP)
		await DrawnEvent.frames(t)
		warned += 1 if _picture(waiting).contains("/alert-bark_") else 0
	t.check(warned > 0, "warning her it barks (%d ticks)" % warned)
	waiting.free()

	var map := CityMap.new(Lattices.game(), Vector2i(40, 24))
	map.fill_rect(Rect2i(0, 0, 40, 24), GameEnums.TileType.SIDEWALK)
	var across: Array[Vector2i] = []
	for y in 24:
		across.append(Vector2i(20, y))
	map.obstruct_tiles(1, across)
	var where := WhereSheIs.nowhere()
	where.tell(map.tile_to_world(Vector2i(26, 12)))
	var dog := DrawnEvent.build(t, Shipped.rows().by_id("charging_dog"), false, null, map,
			map.tile_to_world(Vector2i(14, 12)), Vector2.RIGHT, where)
	await DrawnEvent.frames(t)
	var stood := 0
	var barked := 0
	for i in 600:
		dog.step(STEP)
		if dog.is_gone():
			break
		await DrawnEvent.frames(t)
		if dog.is_on_its_way_out():
			stood += 1 if dog.is_facing_her_shut_off() else 0
			barked += 1 if _picture(dog).contains("bark") else 0
	t.check(stood * STEP > 1.0, "shut off it gives up and stands facing her (%.2f s)" % (stood * STEP))
	t.check(barked == 0, "and given up it never barks (%d ticks)" % barked)
	dog.free()

func _picture(dog: EventInstance) -> String:
	for entry in DrawnEvent.shown(dog):
		if entry.canvas == dog and entry.kind == &"stand":
			return entry.picture
	return ""
