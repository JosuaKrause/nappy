extends RefCounted
## `BoomLook`: the arm of a door's boom goes from lowered to raised and back one picture after the other, over the long
## shadow of the picture it shows, and on a street running across
## the cabinet it turns on stands behind the road, the arm between its two lanes and its fork before them; on one running up the
## cabinet and the counterweight stand before the booth beside them.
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
	await _test_its_arm_sorts_between_the_two_lanes(t)
	await _test_its_counterweight_stands_before_the_booth(t)
	for street_runs_up: bool in [false, true]:
		await _test_its_slices_are_the_whole_picture(t, street_runs_up)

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

func _test_its_arm_sorts_between_the_two_lanes(t: TestRunner) -> void:
	var atlas := _atlas()
	var boom := _boom(t, false, GateState.new(DrawnEvent.AT), atlas)
	await DrawnEvent.frames(t)
	var road := boom.row().lattice().streets(false).road_px()
	var feet: Array[float] = []
	for slice in DrawnEvent.drawer_of(boom).slices():
		feet.append(slice.global_position.y - boom.global_position.y)
	feet.sort()
	var lane := road * 0.25
	t.check(feet.size() == 3 and feet[0] <= -road * 0.5 and feet[2] >= road * 0.5,
			"whoever is on the road goes over what stands at the upper curb and under what stands at the lower (%s)" % [feet])
	t.check(feet.size() == 3 and feet[1] > -lane and feet[1] < lane,
			"the arm over the road hides a car of the upper lane and is hidden by one of the lower (%s)" % [feet])
	boom.free()
	atlas.release(BarrierKit.PAGE)

## On a street running up the booth beside the boom stands on the boom's own line, and is drawn over whatever of the arm reaches it
## unless that stands nearer to the viewer *(2026-12-25: "here the counterweight is behind the building")*.
func _test_its_counterweight_stands_before_the_booth(t: TestRunner) -> void:
	var atlas := _atlas()
	var boom := _boom(t, true, GateState.new(DrawnEvent.AT), atlas)
	await DrawnEvent.frames(t)
	var road := boom.row().lattice().streets(true)
	var wall := road.road_px() * 0.5
	var feet: Array[float] = []
	var nearest := -INF
	var reaches_the_booth := false
	for slice in DrawnEvent.drawer_of(boom).slices():
		var foot := slice.global_position.y - boom.global_position.y
		feet.append(foot)
		for entry in DrawnEvent.drawer_of(boom).shown_on(slice):
			var band: Rect2 = entry["band"]
			if foot > nearest:
				nearest = foot
				reaches_the_booth = band.position.x < wall and band.end.x > wall and band.end.y + foot > 0.0
	t.check(feet.size() == 2 and feet.min() > 0.0, "all of the boom is drawn over a booth on its line (%s)" % [feet])
	t.check(reaches_the_booth, "and what stands nearest to the viewer is the part from the curb to the booth")
	boom.free()
	atlas.release(BarrierKit.PAGE)

## In every step of the arm what its slices show is its picture once: no two parts overlap, none leaves it and together they fill it.
func _test_its_slices_are_the_whole_picture(t: TestRunner, street_runs_up: bool) -> void:
	var atlas := _atlas()
	var gate := GateState.new(DrawnEvent.AT)
	var boom := _boom(t, street_runs_up, gate, atlas)
	await DrawnEvent.frames(t)
	gate.set_boom_up(true)
	var torn: Array[String] = []
	var steps := {}
	for tick in ceili(BarrierKit.BOOM_STEP_SECONDS * (BarrierKit.boom_steps() + 1) / STEP):
		boom.step(STEP)
		await DrawnEvent.frames(t)
		var parts: Array[Rect2] = []
		var whole := Rect2()
		for slice in DrawnEvent.drawer_of(boom).slices():
			for entry in DrawnEvent.drawer_of(boom).shown_on(slice):
				var its: Rect2 = entry["rect"]
				var band: Rect2 = entry["band"]
				var off := slice.global_position - boom.global_position
				whole = Rect2(its.position + off, its.size)
				parts.append(Rect2(band.position + off, band.size))
		var filled := 0.0
		for i in parts.size():
			filled += parts[i].get_area()
			if not parts[i].has_area() or not whole.grow(0.01).encloses(parts[i]):
				torn.append("%s in %s" % [parts[i], whole])
			for other: Rect2 in parts.slice(i + 1):
				if parts[i].grow(-0.01).intersects(other):
					torn.append("%s over %s" % [parts[i], other])
		if parts.is_empty() or absf(filled - whole.get_area()) > 1.0:
			torn.append("%.0f of %.0f px" % [filled, whole.get_area()])
		steps[_step_shown(boom, street_runs_up)] = true
	t.check(torn.is_empty() and steps.size() > 1, "street runs up %s: its slices are its whole picture, once, in each of %d steps (%s)"
			% [street_runs_up, steps.size(), torn])
	boom.free()
	atlas.release(BarrierKit.PAGE)
