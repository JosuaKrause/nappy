extends RefCounted
## `LossHold`: the beat a lost day holds before its summary. Its framing is pure geometry, checked
## on plain values; its timing and that nothing skips it are watched through real physics frames on a bare
## `Camera2D` standing for hers (the viewport's current camera), so the camera it makes current,
## the camera it hands back and what it says when it ends are what the game sees.

const VIEW := Vector2(1280.0, 720.0)
const ZOOM := 2.0

func run(t: TestRunner) -> void:
	await _test_a_cause_beside_her_zooms_in_and_is_centred_with_her(t)
	await _test_a_cause_on_her_screen_is_never_framed_wider_than_her_view(t)
	await _test_both_stand_in_the_clear_middle_where_they_fit(t)
	await _test_a_cause_she_could_not_see_never_zooms_the_view_out(t)
	await _test_the_view_never_zooms_out_at_any_zoom_of_hers(t)
	await _test_a_turned_view_frames_along_its_own_axes(t)
	await _test_the_beat_eases_holds_and_gives_the_view_back(t)
	await _test_a_loss_no_one_thing_caused_closes_in_on_her(t)
	await _test_the_beat_flashes_then_stills_then_shows_why(t)
	await _test_no_press_skips_the_beat(t)
	await _test_the_reason_is_up_after_the_flash_through_the_hold(t)
	await _test_a_loss_no_one_thing_caused_stands_her_below_the_words(t)

## The world point the middle of the picture shows, read off the viewport's canvas.
func _pictured(t: TestRunner) -> Vector2:
	var viewport := t.get_viewport()
	return viewport.canvas_transform.affine_inverse() * (viewport.get_visible_rect().size * 0.5)

## Where `world` falls on a screen centred on `centre` at `zoom`, turned by `turned`, in screen
## px from its middle.
func _on_screen(world: Vector2, centre: Vector2, zoom: float, turned: float) -> Vector2:
	return (world - centre).rotated(-turned) * zoom

## The framing the beat eases to for her at `her` and a cause at `cause`, read off the camera it
## makes current once the ease is over: `{"centre": Vector2, "zoom": float}`. Her own camera is
## turned by `turned` radians.
func _framed(t: TestRunner, her: Vector2, cause: Vector2, turned: float, zoom := ZOOM) -> Dictionary:
	var hers := _her_camera(t, her, zoom)
	hers.ignore_rotation = false
	hers.rotation = turned
	var hold := _hold(t)
	hold.begin(hers, her, cause, VIEW)
	var arrived := int(ceil((LossHold.STILL_SECONDS + LossHold.EASE_SECONDS)
			* float(Engine.physics_ticks_per_second))) + 2
	for _frame in arrived:
		await t.get_tree().physics_frame
	var camera := t.get_viewport().get_camera_2d()
	var framing := {"centre": camera.global_position, "zoom": camera.zoom.x}
	t.get_viewport().push_input(_press_key())
	t.get_tree().paused = false
	hold.free()
	hers.free()
	return framing

## Whether `world` stands inside the margin of a screen framed on `centre` at `zoom`.
func _inside_margin(world: Vector2, framing: Dictionary, turned: float) -> bool:
	var seen := _on_screen(world, framing["centre"], framing["zoom"], turned).abs()
	return seen.x <= VIEW.x * 0.5 - LossHold.MARGIN + 0.5 \
			and seen.y <= VIEW.y * 0.5 - LossHold.MARGIN + 0.5

func _test_a_cause_beside_her_zooms_in_and_is_centred_with_her(t: TestRunner) -> void:
	var her := Vector2(1000.0, 1000.0)
	var cause := Vector2(1100.0, 1040.0)
	var framing := await _framed(t, her, cause, 0.0)
	t.close_to(framing["zoom"], ZOOM * LossHold.ZOOM_IN, "closes in on her own zoom by the factor")
	t.check(float(framing["zoom"]) > ZOOM, "which is closer than her own view")
	var centre: Vector2 = framing["centre"]
	t.check(centre.is_equal_approx((her + cause) * 0.5), "centred halfway between them (%s)" % centre)
	t.check(_inside_margin(her, framing, 0.0) and _inside_margin(cause, framing, 0.0),
			"both stand inside the margin")

func _test_a_cause_on_her_screen_is_never_framed_wider_than_her_view(t: TestRunner) -> void:
	var her := Vector2(1000.0, 1000.0)
	# On her screen (180 px above and below her at her zoom), up to its very edge.
	for below: float in [100.0, 180.0, 230.0]:
		var cause := Vector2(1000.0, 1000.0 + below)
		var framing := await _framed(t, her, cause, 0.0)
		t.check(float(framing["zoom"]) >= ZOOM - 0.001,
				"%s px below her: no wider than her own view (%s)" % [below, framing["zoom"]])
	var apart := await _framed(t, her, Vector2(1000.0, 1000.0 + 120.0), 0.0)
	var nearer := await _framed(t, her, Vector2(1000.0, 1000.0 + 40.0), 0.0)
	t.check(float(nearer["zoom"]) > float(apart["zoom"]) - 0.001,
			"the nearer the cause, the closer the framing (%s, %s)" % [nearer["zoom"], apart["zoom"]])

func _test_both_stand_in_the_clear_middle_where_they_fit(t: TestRunner) -> void:
	var her := Vector2(1000.0, 1000.0)
	var cause := Vector2(1000.0 + 150.0, 1000.0 + 70.0)
	var framing := await _framed(t, her, cause, 0.0)
	for point: Vector2 in [her, cause]:
		var seen := _on_screen(point, framing["centre"], framing["zoom"], 0.0)
		var inside := Vector2(seen.x / (VIEW.x * 0.5 * LossHold.CLEAR_SHARE),
				seen.y / (VIEW.y * 0.5 * LossHold.CLEAR_SHARE)).length()
		t.check(inside <= 1.001, "%s stands inside the vignette's clear middle (%s)" % [point, inside])

func _test_a_cause_she_could_not_see_never_zooms_the_view_out(t: TestRunner) -> void:
	var her := Vector2(1000.0, 1000.0)
	# Just off her screen below (180 px below her at her zoom), and well off it, as an event heard
	# from beyond her view is: the view is her own, whatever the distance.
	for below: float in [181.0, 271.0, 400.0, 3000.0]:
		var framing := await _framed(t, her, Vector2(1000.0, 1000.0 + below), 0.0)
		t.close_to(framing["zoom"], ZOOM, "%s px below her: her own zoom, never below it" % below)
		t.check(_inside_margin(her, framing, 0.0), "%s px below her: she stays in the picture" % below)
	var centre: Vector2 = (await _framed(t, her, Vector2(1000.0, 1400.0), 0.0))["centre"]
	t.check(centre.y > her.y, "the picture leans toward the cause (%s)" % centre)
	t.check(not _inside_margin(Vector2(1000.0, 1400.0), {"centre": centre, "zoom": ZOOM}, 0.0),
			"and a cause farther than it can lean is not in the picture")

func _test_the_view_never_zooms_out_at_any_zoom_of_hers(t: TestRunner) -> void:
	var her := Vector2(1000.0, 1000.0)
	var framing := await _framed(t, her, Vector2(6000.0, 1000.0), 0.0, 3.0)
	t.close_to(framing["zoom"], 3.0, "a cause too far to frame leaves her own zoom of three")
	t.check(_inside_margin(her, framing, 0.0), "she stands inside the margin at a zoom of three")
	t.check(float(framing["centre"].x) > her.x, "and the picture leans toward the cause")

func _test_a_turned_view_frames_along_its_own_axes(t: TestRunner) -> void:
	var her := Vector2(1000.0, 1000.0)
	# Apart along the world's y: with the view turned a quarter, that is the screen's long side, so
	# the picture can lean further toward the cause before she reaches the margin.
	var cause := Vector2(1000.0, 1000.0 + 500.0)
	var straight: Dictionary = await _framed(t, her, cause, 0.0)
	var turned_view: Dictionary = await _framed(t, her, cause, PI * 0.5)
	var straight_lean: float = float(straight["centre"].y) - her.y
	var turned_lean: float = float(turned_view["centre"].y) - her.y
	t.check(turned_lean > straight_lean, "a turned view has the long side to spare (%s against %s)"
			% [turned_lean, straight_lean])
	t.check(_inside_margin(her, turned_view, PI * 0.5), "and she is on screen, inside the margin, along the turned axes")

func _test_a_loss_no_one_thing_caused_closes_in_on_her(t: TestRunner) -> void:
	var at := Vector2(500.0, 500.0)
	var her := _her_camera(t, at + Vector2(0.0, 46.0))
	var hold := _hold(t)
	var ends: Array[int] = [0]
	hold.finished.connect(func() -> void: ends[0] += 1)
	hold.hold_on_her(her, at, VIEW)
	var camera := t.get_viewport().get_camera_2d()
	t.check(camera != null and camera.name == "LossCamera", "its own camera is the one drawing")
	var eased := int(ceil((LossHold.STILL_SECONDS + LossHold.EASE_SECONDS)
			* float(Engine.physics_ticks_per_second))) + 2
	for _frame in eased:
		await t.get_tree().physics_frame
	t.close_to(camera.zoom.x, ZOOM * LossHold.ZOOM_IN, "closed in on her by the same factor")
	t.check(camera.global_position.distance_to(at) < 1.0,
			"and centred on her, not where her camera led (%s)" % camera.global_position)
	var total := int(ceil((LossHold.STILL_SECONDS + LossHold.EASE_SECONDS + LossHold.HOLD_SECONDS)
			* float(Engine.physics_ticks_per_second)))
	var frames := eased + await _until(t, ends, 600)
	t.check(ends[0] == 1 and absi(frames - total) <= 6,
			"it runs the whole beat and ends once (%d frames, wanted about %d)" % [frames, total])
	var holds := t.get_viewport().get_camera_2d()
	t.check(holds != her and holds.zoom.x > ZOOM, "and stays closed in on her after it has run out")
	hold.hand_the_view_back()
	t.check(t.get_viewport().get_camera_2d() == her, "until the view is asked back, and goes to hers")
	t.get_tree().paused = false
	hold.free()
	her.free()

## How much of the colour the beat has drained from the world, read off the shader parameter of the
## rectangle its `LossDrain` draws.
func _vignette(hold: LossHold) -> float:
	var cover := hold.find_child("Cover", true, false) as ColorRect
	var material := cover.material as ShaderMaterial
	return float(material.get_shader_parameter(LossDrain.VIGNETTE))

func _drained(hold: LossHold) -> float:
	var cover := hold.find_child("Cover", true, false) as ColorRect
	var material := cover.material as ShaderMaterial
	return float(material.get_shader_parameter(LossDrain.DRAINED))

## A camera standing for hers, current in the viewport.
func _her_camera(t: TestRunner, at: Vector2, zoom := ZOOM) -> Camera2D:
	var camera := Camera2D.new()
	camera.name = "HerCamera"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.zoom = Vector2(zoom, zoom)
	camera.position = at
	t.add_child(camera)
	camera.make_current()
	return camera

## A hold that runs while the tree is paused, as it does under `Main`.
func _hold(t: TestRunner) -> LossHold:
	var hold := LossHold.new()
	hold.name = "LossHold"
	hold.process_mode = Node.PROCESS_MODE_ALWAYS
	t.add_child(hold)
	return hold

## Frames until `ends` counts one, at most `limit`.
func _until(t: TestRunner, ends: Array[int], limit: int) -> int:
	var frames := 0
	while ends[0] == 0 and frames < limit:
		await t.get_tree().physics_frame
		frames += 1
	return frames

func _test_the_beat_eases_holds_and_gives_the_view_back(t: TestRunner) -> void:
	var her := _her_camera(t, Vector2(1000.0, 1000.0))
	var hold := _hold(t)
	var ends: Array[int] = [0]
	hold.finished.connect(func() -> void: ends[0] += 1)
	var cause := Vector2(1300.0, 1000.0)
	hold.begin(her, Vector2(1000.0, 1000.0), cause, VIEW)
	t.check(t.get_tree().paused, "the world stops on the frame of the loss")
	t.close_to(_drained(hold), 1.0, "the world is grey from the frame of the loss, under the flash")
	var camera := t.get_viewport().get_camera_2d()
	t.check(camera != null and camera.name == "LossCamera", "its own camera is the one drawing")
	var ticks := float(Engine.physics_ticks_per_second)
	var eased := int(ceil((LossHold.STILL_SECONDS + LossHold.EASE_SECONDS) * ticks)) + 2
	for _frame in eased:
		await t.get_tree().physics_frame
	var middle := (Vector2(1000.0, 1000.0) + cause) * 0.5
	t.check(camera.global_position.distance_to(middle) < 1.0,
			"the ease has arrived on her and the cause together (%s, wanted %s)"
			% [camera.global_position, middle])
	t.check(ends[0] == 0, "and it is still holding there")
	t.close_to(_drained(hold), 1.0, "and still grey when the framing has arrived")
	var frames := await _until(t, ends, 600)
	var wanted := int(ceil(LossHold.HOLD_SECONDS * ticks))
	t.check(ends[0] == 1 and absi(frames - wanted) <= 4,
			"it ends once, a hold after the ease (%d frames after, wanted about %d)" % [frames, wanted])
	t.check(t.get_viewport().get_camera_2d() == camera and camera.global_position.distance_to(middle) < 1.0
			and _pictured(t).distance_to(middle) < 1.0,
			"and the framing stays on the screen after it has run out (%s)" % _pictured(t))
	t.check(hold.find_child("LossDrain", false, false) == null, "and the colour comes back with it")
	hold.hand_the_view_back()
	t.check(t.get_viewport().get_camera_2d() == her, "the view goes back to hers when it is asked for")
	# The world plays again before the view is asked back in the game, and a paused camera moves
	# nothing.
	t.get_tree().paused = false
	her.global_position += Vector2(200.0, 0.0)
	for _frame in 5:
		await t.get_tree().physics_frame
	t.check(her.is_physics_processing_internal() and _pictured(t).distance_to(her.global_position) < 1.0,
			"and her camera processes again, the picture following where she has gone (%s, at %s)"
			% [_pictured(t), her.global_position])
	t.check(ends[0] == 1, "a finished beat says nothing more")
	t.get_tree().paused = false
	hold.free()
	her.free()

## Where the beats stand `seconds` into a beat that began on a cause beside her: the flash's opacity,
## the camera's zoom and how much colour has drained.
func _beats_at(t: TestRunner, seconds: float) -> Dictionary:
	var her := _her_camera(t, Vector2(1000.0, 1000.0))
	var hold := _hold(t)
	hold.begin(her, Vector2(1000.0, 1000.0), Vector2(1100.0, 1040.0), VIEW)
	var ticks := int(round(seconds * float(Engine.physics_ticks_per_second)))
	for _frame in ticks:
		await t.get_tree().physics_frame
	var layer := hold.find_child("LossFlash", false, false) as LossFlash
	var cover := layer.get_child(0) as ColorRect
	var beats := {"flash": cover.color.a, "zoom": t.get_viewport().get_camera_2d().zoom.x,
			"drained": _drained(hold), "vignette": _vignette(hold)}
	t.get_tree().paused = false
	hold.free()
	her.free()
	return beats

func _test_the_beat_flashes_then_stills_then_shows_why(t: TestRunner) -> void:
	var step := 1.0 / float(Engine.physics_ticks_per_second)
	var first := await _beats_at(t, step)
	t.check(float(first["flash"]) > LossHold.FLASH_STRENGTH * 0.5, "the beat opens on the flash (%s)" % first["flash"])
	t.close_to(first["zoom"], ZOOM, "on the frame as it was")
	t.close_to(first["drained"], 1.0, "the world cut to grey under it, not eased")
	var still := await _beats_at(t, LossHold.STILL_SECONDS * 0.8)
	t.close_to(still["flash"], 0.0, "the flash has faded out by the still moment")
	t.close_to(still["zoom"], ZOOM, "the still moment holds the frame at her own zoom")
	t.close_to(still["drained"], 1.0, "still grey, with no fade")
	t.close_to(still["vignette"], 0.0, "and the corners are not dark yet")
	t.check(LossHold.STILL_SECONDS >= LossHold.FLASH_SECONDS, "the flash has faded out inside the still moment")
	var held := await _beats_at(t, LossHold.STILL_SECONDS + LossHold.EASE_SECONDS + 0.1)
	t.close_to(held["vignette"], LossHold.VIGNETTE_STRENGTH, "the corners are dark once the framing has arrived")
	var halfway := await _beats_at(t, LossHold.STILL_SECONDS + LossHold.EASE_SECONDS * 0.5)
	t.check(float(halfway["vignette"]) > 0.0 and float(halfway["vignette"]) < LossHold.VIGNETTE_STRENGTH,
			"and they darken in with the zoom (%s)" % halfway["vignette"])
	var after := await _beats_at(t, LossHold.STILL_SECONDS + LossHold.EASE_SECONDS * 0.5)
	t.check(float(after["zoom"]) > ZOOM, "then the zoom begins (%s)" % after["zoom"])
	t.close_to(after["flash"], 0.0, "with no second flash")

## **Nothing skips the beat**: a tap, a touch, a key, Esc, a key held across the loss (its repeats are
## echoes) and a release each leave it running, the camera eased and holding, until its own length has
## passed, and it ends once, then.
func _test_no_press_skips_the_beat(t: TestRunner) -> void:
	var her := _her_camera(t, Vector2.ZERO)
	var hold := _hold(t)
	var ends: Array[int] = [0]
	hold.finished.connect(func() -> void: ends[0] += 1)
	hold.begin(her, Vector2.ZERO, Vector2(200.0, 0.0), VIEW, null, _fake_reason())
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	var repeat := InputEventKey.new()
	repeat.keycode = KEY_RIGHT
	repeat.pressed = true
	repeat.echo = true
	var release := InputEventKey.new()
	release.keycode = KEY_RIGHT
	var presses: Array[InputEvent] = [_press_mouse(), _press_touch(), _press_key(), escape, repeat, release]
	var ticks := LossHold.STILL_SECONDS + LossHold.EASE_SECONDS + LossHold.HOLD_SECONDS
	var total := int(ceil(ticks * Engine.physics_ticks_per_second))
	var pressed_at := 0
	for frame in total - 6:
		if frame % 7 == 0:
			t.get_viewport().push_input(presses[pressed_at % presses.size()])
			pressed_at += 1
		await t.get_tree().physics_frame
	t.check(pressed_at >= presses.size(), "every kind of press landed in the beat (%d)" % pressed_at)
	t.check(ends[0] == 0 and hold.is_running(),
			"after taps, keys, Esc and a held key's repeats the beat is still running")
	var frames := await _until(t, ends, 60)
	t.check(ends[0] == 1 and not hold.is_running(), "it ends once, on its own length (%d frames later)" % frames)
	t.get_tree().paused = false
	hold.free()
	her.free()

## The loss's sentence is up once the flash has gone, through the hold, and gone with the beat.
func _test_the_reason_is_up_after_the_flash_through_the_hold(t: TestRunner) -> void:
	var her := _her_camera(t, Vector2.ZERO)
	var hold := _hold(t)
	var given := _fake_reason()
	hold.hold_on_her(her, Vector2.ZERO, VIEW, null, given)
	var reason := hold.find_child("LossReason", false, false) as CanvasLayer
	t.check(reason == given, "the beat carries the layer it was handed")
	var ticks := float(Engine.physics_ticks_per_second)
	await t.get_tree().physics_frame
	t.check(not reason.visible, "hidden under the flash")
	for _frame in int(ceil(LossHold.STILL_SECONDS * ticks)):
		await t.get_tree().physics_frame
	t.check(reason.visible, "up once the flash has faded")
	for _frame in int(ceil((LossHold.EASE_SECONDS + LossHold.HOLD_SECONDS * 0.5) * ticks)):
		await t.get_tree().physics_frame
	t.check(reason.visible and hold.is_running(), "and up through the hold")
	var ends: Array[int] = [0]
	hold.finished.connect(func() -> void: ends[0] += 1)
	await _until(t, ends, 600)
	t.check(hold.find_child("LossReason", false, false) == null, "and gone when the beat ends")
	t.get_tree().paused = false
	hold.free()
	her.free()

## When no one thing is framed, her thought bubble stands below the sentence: the cloud over her head
## (`ThoughtBubble.CLOUD`) is on screen, whole, under the row the sentence ends at, and she is inside
## the margin. Without the drop (`words_end` 0) her bubble's top stands inside the sentence's band.
func _test_a_loss_no_one_thing_caused_stands_her_below_the_words(t: TestRunner) -> void:
	var words_end := 215.0
	var her_at := Vector2(1000.0, 1000.0)
	var tops: Array[float] = []
	var screen_ys: Array[float] = []
	for ends_at: float in [0.0, words_end]:
		var hers := _her_camera(t, her_at)
		var hold := _hold(t)
		hold.hold_on_her(hers, her_at, VIEW, null, _fake_reason(), ends_at)
		var arrived := int(ceil((LossHold.STILL_SECONDS + LossHold.EASE_SECONDS)
				* float(Engine.physics_ticks_per_second))) + 2
		for _frame in arrived:
			await t.get_tree().physics_frame
		var camera := t.get_viewport().get_camera_2d()
		var her_on_screen := VIEW * 0.5 + _on_screen(her_at, camera.global_position, camera.zoom.x, 0.0)
		tops.append(her_on_screen.y + ThoughtBubble.CLOUD.position.y * camera.zoom.x)
		screen_ys.append(her_on_screen.y)
		t.get_tree().paused = false
		hold.free()
		hers.free()
	t.check(tops[0] < words_end, "framed at the middle, her bubble would stand in the sentence's band (%.0f)" % tops[0])
	t.check(tops[1] >= words_end, "framed below the sentence, her bubble's top clears it (%.0f)" % tops[1])
	t.check(screen_ys[1] <= VIEW.y - LossHold.MARGIN + 0.5, "and she stays inside the margin (%.0f)" % screen_ys[1])

func _press_mouse() -> InputEvent:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	return press

## A finger on the phone's screen, the tap the beat names.
func _press_touch() -> InputEvent:
	var press := InputEventScreenTouch.new()
	press.position = VIEW * 0.5
	press.pressed = true
	return press

func _press_key() -> InputEvent:
	var press := InputEventKey.new()
	press.keycode = KEY_SPACE
	press.pressed = true
	return press

## A layer standing for the reason the day-over screen builds (`DaySummary.echo_the_title()`, tested
## with the screen), hidden as it is when handed over.
func _fake_reason() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.name = "LossReason"
	layer.visible = false
	return layer
