extends RefCounted
## `BoomLook`: the arm of a door's boom goes from lowered to raised and back one picture after the other, over the long
## shadow of the picture it shows, and on a street running across the arm stands behind the road and its fork before it.
## Drawn through a recording drawer (`DrawnEvent`) on a gate handed its shared state as a door's is.

const DrawnEvent := preload("res://tests/drawn_event.gd")
const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")
const RecordingGroundShadow := preload("res://tests/recording_ground_shadow.gd")
const STEP := 1.0 / 60.0

func run(t: TestRunner) -> void:
	for street_runs_up: bool in [false, true]:
		await _test_the_arm_goes_up_and_down_by_its_pictures(t, street_runs_up)
		await _test_a_boom_found_raised_is_raised(t, street_runs_up)
	await _test_its_lamps_go_out_with_the_power(t)
	await _test_its_upper_curb_sorts_behind_the_road_and_its_lower_one_before_it(t)

func _test_its_lamps_go_out_with_the_power(t: TestRunner) -> void:
	var atlas := _atlas()
	var surroundings := EventSurroundings.new()
	var boom := _boom(t, true, GateState.new(DrawnEvent.AT), atlas, surroundings)
	await DrawnEvent.frames(t)
	surroundings.switch_power(false)
	boom.step(STEP)
	await DrawnEvent.frames(t)
	var shown: Array = DrawnEvent.shown(boom).map(func(entry: Dictionary) -> String: return entry["picture"])
	t.check(BarrierKit.boom(true, 0, false).picture() in shown and BarrierKit.boom(true, 0).picture() not in shown,
			"with the city's power off the boom is drawn with its lamps out (%s)" % [shown])
	boom.free()
	atlas.release(BarrierKit.PAGE)

func _boom(t: TestRunner, street_runs_up: bool, gate: GateState, atlas: AtlasLibrary,
		surroundings := EventSurroundings.new()) -> EventInstance:
	var instance := EventInstance.new()
	instance.setup(Shipped.rows().by_id("checkpoint_gate"), DrawnEvent.AT, PackedVector2Array(),
			Vector2.DOWN if street_runs_up else Vector2.RIGHT,
			surroundings.reading(Shipped.rows()).on(WorldMap.open_ground()).drawn_from(atlas) \
				.drawing_through(DrawnEvent.recording(instance, RecordingEventDrawer.new(atlas))), gate)
	t.add_child(instance)
	return instance

func _atlas() -> AtlasLibrary:
	var atlas := AtlasLibrary.new()
	atlas.acquire(BarrierKit.PAGE)
	return atlas

## Which of its pictures `boom` shows, -1 for none or for two.
func _step_shown(boom: EventInstance, street_runs_up: bool) -> int:
	var shown := {}
	for entry in DrawnEvent.shown(boom):
		for step in BarrierKit.boom_steps():
			if entry["picture"] == BarrierKit.boom(street_runs_up, step).picture():
				shown[step] = true
	return shown.keys()[0] if shown.size() == 1 else -1

## The pictures `boom` shows over the next `seconds`, each once, and whether the shadow under it was always its own.
func _pictures_over(t: TestRunner, boom: EventInstance, street_runs_up: bool, seconds: float) -> Array[int]:
	var seen: Array[int] = []
	for tick in ceili(seconds / STEP):
		boom.step(STEP)
		await DrawnEvent.frames(t)
		var step := _step_shown(boom, street_runs_up)
		var shadow := DrawnEvent.drawer_of(boom).shadow_of(boom) as RecordingGroundShadow
		if step < 0 or shadow == null or shadow.picture() != BarrierKit.boom(street_runs_up, step).shadow():
			seen.append(-1)
		elif seen.is_empty() or seen[-1] != step:
			seen.append(step)
	return seen

func _test_the_arm_goes_up_and_down_by_its_pictures(t: TestRunner, street_runs_up: bool) -> void:
	var atlas := _atlas()
	var gate := GateState.new(DrawnEvent.AT)
	var boom := _boom(t, street_runs_up, gate, atlas)
	await DrawnEvent.frames(t)
	var way := "up" if street_runs_up else "across"
	var rising: Array[int] = []
	for step in range(1, BarrierKit.boom_steps()):
		rising.append(step)
	var falling: Array[int] = []
	for step in range(BarrierKit.boom_steps() - 2, -1, -1):
		falling.append(step)
	t.check(_step_shown(boom, street_runs_up) == 0, "street %s: a lowered arm is drawn lowered" % way)
	var whole := BarrierKit.BOOM_STEP_SECONDS * (BarrierKit.boom_steps() + 1)
	gate.set_boom_up(true)
	var up := await _pictures_over(t, boom, street_runs_up, whole)
	t.check(up == rising, "street %s: raised, it goes up picture after picture, each over its own shadow (%s)" % [way, up])
	gate.set_boom_up(false)
	var down := await _pictures_over(t, boom, street_runs_up, whole)
	t.check(down == falling, "street %s: and comes down the same way (%s)" % [way, down])
	boom.free()
	atlas.release(BarrierKit.PAGE)

func _test_a_boom_found_raised_is_raised(t: TestRunner, street_runs_up: bool) -> void:
	var atlas := _atlas()
	var gate := GateState.new(DrawnEvent.AT)
	gate.set_boom_up(true)
	var boom := _boom(t, street_runs_up, gate, atlas)
	await DrawnEvent.frames(t)
	t.check(_step_shown(boom, street_runs_up) == BarrierKit.boom_steps() - 1,
			"a boom that is up as it comes into the world is drawn up, not rising (street runs up: %s)" % street_runs_up)
	boom.free()
	atlas.release(BarrierKit.PAGE)

func _test_its_upper_curb_sorts_behind_the_road_and_its_lower_one_before_it(t: TestRunner) -> void:
	var atlas := _atlas()
	var boom := _boom(t, false, GateState.new(DrawnEvent.AT), atlas)
	await DrawnEvent.frames(t)
	var road := boom.row().lattice().streets(false).road_px()
	var feet: Array[float] = []
	for slice in DrawnEvent.drawer_of(boom).slices():
		feet.append(slice.global_position.y - boom.global_position.y)
	feet.sort()
	t.check(feet.size() == 2 and feet[0] <= -road * 0.5 and feet[1] >= road * 0.5,
			"whoever is on the road goes over what stands at the upper curb and under what stands at the lower (%s)" % [feet])
	boom.free()
	atlas.release(BarrierKit.PAGE)
