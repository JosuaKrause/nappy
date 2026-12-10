extends RefCounted
## `OpeningVeil`, the morning fade over the end of day 1's opening pan: its strength frame by frame
## against a real `OpeningShot` (a hand-laid line, a camera standing for hers, a door that records
## what it is told), read each physics frame of the engine's own clock so the numbers are the same on
## any machine. The shot is the veil's one collaborator and is real because the veil is a reading of
## its clock: the cases are what the veil does at the frames the shot reaches, and a stand-in would
## only hold the answers the veil is asked for.

const FakeHomeDoor := preload("res://tests/fake_home_door.gd")

func run(t: TestRunner) -> void:
	await _test_the_veil_rises_to_the_hand_over_and_is_below_its_peak_on_the_first_play_frame(t)
	await _test_a_skipped_shot_lets_the_veil_fall_from_where_it_stood(t)

func _her_camera(t: TestRunner) -> Camera2D:
	var camera := Camera2D.new()
	camera.name = "HerCamera"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.zoom = Vector2(2.0, 2.0)
	t.add_child(camera)
	camera.global_position = Vector2(900.0, 900.0)
	camera.make_current()
	camera.reset_physics_interpolation()
	return camera

func _begin(t: TestRunner) -> Array:
	var hers := _her_camera(t)
	var shot := OpeningShot.new()
	shot.name = "OpeningShot"
	t.add_child(shot)
	var door := FakeHomeDoor.new()
	door.name = "HomeDoor"
	t.add_child(door)
	var veil := OpeningVeil.new()
	t.add_child(veil)
	veil.watch(shot)
	var line: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(600.0, 0.0)]
	shot.begin(hers, line, door)
	return [hers, shot, door, veil]

## How strongly the veil's cover is drawn now.
func _alpha(veil: OpeningVeil) -> float:
	return (veil.get_node("Cover") as ColorRect).color.a

func _free(nodes: Array) -> void:
	for entry: Variant in nodes:
		if is_instance_valid(entry):
			(entry as Node).free()

## **The veil's strength by frame.** Sampled once a physics frame from the shot's first: 0 until
## its rise begins, then rising to `PEAK` on the shot's last frame, the one frame it is the
## strongest; the first frame of play (the frame after, her camera's) is below it and from there it
## falls strictly to 0 within the door's closing time, and the veil is gone by then. A veil that held
## its peak through the first play frame, that rose after the hand-over or that never fell fails
## one of these.
func _test_the_veil_rises_to_the_hand_over_and_is_below_its_peak_on_the_first_play_frame(
		t: TestRunner) -> void:
	var made := _begin(t)
	var shot: OpeningShot = made[1]
	var veil: OpeningVeil = made[3]
	var samples: Array[float] = []
	var running: Array[bool] = []
	var limit := ceili((OpeningShot.REST_SECONDS + OpeningShot.TRAVEL_SECONDS
			+ OpeningShot.DOOR_OPEN_SECONDS + OpeningShot.DOOR_CLOSE_SECONDS + 0.5)
			* float(Engine.physics_ticks_per_second))
	while limit > 0 and is_instance_valid(veil):
		limit -= 1
		await t.get_tree().physics_frame
		if not is_instance_valid(veil):
			break
		samples.append(_alpha(veil))
		running.append(shot.is_running())
	var last := running.rfind(true)
	t.check(last > 0 and last < samples.size() - 1, "the shot ran and then handed back (frame %d of %d)"
			% [last, samples.size()])
	if last <= 0 or last >= samples.size() - 1:
		_free(made)
		return
	var peak: float = samples.max()
	t.check(samples.find(peak) == last and is_equal_approx(samples[last], peak),
			"the veil is strongest on the shot's last frame, and only there (frame %d, strength %.3f)"
			% [samples.find(peak), peak])
	t.check(peak > 0.9 * OpeningVeil.PEAK and peak <= OpeningVeil.PEAK + 0.0001,
			"at about its peak on the last frame (%.3f of %.3f)" % [peak, OpeningVeil.PEAK])
	t.check(samples[last + 1] > 0.0 and samples[last + 1] < samples[last],
			"the first frame of play is already below it and still there (%.3f against %.3f)"
			% [samples[last + 1], samples[last]])
	var rising := true
	for i in range(1, last + 1):
		rising = rising and samples[i] >= samples[i - 1]
	var began := samples.find_custom(func(strength: float) -> bool: return strength > 0.0)
	var from_the_end := float(last - began) / float(Engine.physics_ticks_per_second)
	t.check(rising and began > 0 and absf(from_the_end - OpeningVeil.RISE_SECONDS) < 0.1,
			"it rises on the way to the hand-over, from %.2f s before it (a rise of %.2f s)"
			% [from_the_end, OpeningVeil.RISE_SECONDS])
	var falling := true
	for i in range(last + 2, samples.size()):
		falling = falling and samples[i] < samples[i - 1]
	t.check(falling, "and falls with every frame after the first of play")
	var door_shut_after := float(samples.size() - 1 - last) / float(Engine.physics_ticks_per_second)
	t.check(not is_instance_valid(veil) and absf(door_shut_after - OpeningShot.DOOR_CLOSE_SECONDS) < 0.15,
			"it is gone with the door's closing time (%.2f s after the hand-over)" % door_shut_after)
	_free(made)

## **A skipped shot makes no veil of its own, and ends none in one frame**: a press at the first frame
## leaves the very call that hands the view back with no veil at all; a press in the rise and in the
## door's beat lets the veil fall from the strength it stood at, never above it, evenly, to nothing in
## no more than the door's closing time.
func _test_a_skipped_shot_lets_the_veil_fall_from_where_it_stood(t: TestRunner) -> void:
	var press_at: Array[float] = [0.0, OpeningShot.REST_SECONDS + OpeningShot.TRAVEL_SECONDS
			- OpeningVeil.RISE_SECONDS * 0.5, OpeningShot.REST_SECONDS
			+ OpeningShot.TRAVEL_SECONDS + OpeningShot.DOOR_OPEN_SECONDS * 0.5]
	for seconds in press_at:
		var made := _begin(t)
		var shot: OpeningShot = made[1]
		var veil: OpeningVeil = made[3]
		for _tick in ceili(seconds * float(Engine.physics_ticks_per_second)):
			await t.get_tree().physics_frame
		var before := _alpha(veil)
		var key := InputEventKey.new()
		key.keycode = KEY_SPACE
		key.pressed = true
		t.get_viewport().push_input(key)
		t.check(shot.was_skipped() and not shot.is_running(),
				"a press at %.2f s skips the shot" % seconds)
		if before <= 0.0:
			t.check(not is_instance_valid(veil) or _alpha(veil) == 0.0,
					"a press before the rise leaves no veil (cover %.3f)" % before)
			await t.get_tree().process_frame
			t.check(not is_instance_valid(veil), "which is freed after it")
			_free(made)
			continue
		var previous := before
		var never_above := true
		var strictly_falling := true
		var ticks := 0
		while is_instance_valid(veil) and ticks < 60:
			await t.get_tree().physics_frame
			ticks += 1
			if not is_instance_valid(veil):
				break
			var now := _alpha(veil)
			never_above = never_above and now <= before + 0.0001
			strictly_falling = strictly_falling and now < previous
			previous = now
		t.check(never_above and strictly_falling,
				"a press at %.2f s (cover %.3f) lets it fall from there, never above, every frame lower"
				% [seconds, before])
		var gone_after := float(ticks) / float(Engine.physics_ticks_per_second)
		t.check(not is_instance_valid(veil) and gone_after <= OpeningShot.DOOR_CLOSE_SECONDS + 0.1
				and ticks > 1, "and it is gone within the door's closing time, not at once (%.2f s)" % gone_after)
		_free(made)
