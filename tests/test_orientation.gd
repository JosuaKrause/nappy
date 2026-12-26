extends RefCounted
## The rotated presentation for a portrait touch window — see `ScreenOrientation`.
##
## The one thing that can break silently: the pause button grabs a touch by comparing its position
## to a fixed constant, so a rotation that draws it in the right place while the remap it needs is
## missing, wrong, or falls out of sync with the draw transform would pass every visual screenshot
## check and still put a thumb's press under the wrong control. This suite proves the remap by
## construction: a touch sent at the exact screen position `ScreenOrientation.to_presented_space()`
## says a design-space point ends up at, while rotated, must be read back by `TouchControls` as
## that same design-space point.
##
## **What none of that can prove is a sign error the world and the drawing share** — playtest 23's
## finding, on a build this suite's earlier checks all passed. A test can assert a transform;
## it cannot look at a picture. So alongside the transform checks below, `pin_to_design_box()` and
## `apply_to_layer()` — the two `ScreenOrientation` helpers every rotating `CanvasLayer` calls — are
## checked to compose correctly, and a booted `main` in a portrait touch window is checked to turn
## every layer of screen furniture it builds, so a layer added later and forgotten there is a
## failing test rather than a picture nobody happened to take. The picture still has to be taken too — see
## `docs/evidence/` for the ones this milestone's report cites.

const TOUCH_CONTROLS := preload("res://scenes/ui/touch_controls.tscn")
const UI := preload("res://tests/ui_screens.gd")
const Boot := preload("res://tests/booted_main.gd")
const Seat := preload("res://tests/seat.gd")
const _SCRATCH_SAVE := "user://test_orientation_scratch.json"

func run(t: TestRunner) -> void:
	_test_wants_rotation_only_for_a_portrait_touch_window(t)
	_test_content_scale_size_matches_the_rotated_or_unrotated_design_box(t)
	_test_the_transform_sends_the_design_centre_to_the_rotated_centre(t)
	_test_the_transform_round_trips(t)
	await _test_a_rotated_touch_still_fires_the_pause_button(t)
	await _test_a_rotated_touch_outside_the_button_still_sets_a_direction(t)
	await _test_a_rotated_touch_still_aims_from_the_steering_focus_correctly(t)
	await _test_the_canvas_turns_with_the_camera_at_once(t)
	_test_pin_to_design_box_gives_a_fixed_rect_regardless_of_any_parent(t)
	_test_apply_to_layer_is_identity_unrotated_and_the_rotation_when_rotated(t)
	_test_a_pinned_rotated_layer_puts_a_design_point_at_its_presented_position(t)
	await _test_every_screen_furniture_layer_is_named_by_main(t)
	await _test_a_lost_days_sentence_stands_where_the_screens_title_does_in_portrait(t)
	await _test_a_phone_turned_during_the_beat_turns_the_sentence_with_it(t)
	_release_actions()

## A `TouchControls` in the tree, two frames let pass so it shows, and a probe that hears the
## `pause` action the way `main` hears it.
func _controls(t: TestRunner) -> TouchControls:
	var controls: TouchControls = TOUCH_CONTROLS.instantiate()
	t.add_child(controls)
	await UI.frames(t)
	return controls

class PauseProbe extends Node:
	var presses := 0

	func _input(event: InputEvent) -> void:
		if event is InputEventAction and (event as InputEventAction).pressed \
				and (event as InputEventAction).action == &"pause":
			presses += 1

func _held_any_move() -> bool:
	return Input.is_action_pressed("move_left") or Input.is_action_pressed("move_right") \
			or Input.is_action_pressed("move_up") or Input.is_action_pressed("move_down")

func _finger(controls: TouchControls, index: int, at: Vector2, pressed: bool) -> void:
	UI.push(controls, UI.touch_at(at, pressed, index))

## **Only a touch device in a portrait window rotates.** A narrow desktop window is portrait too,
## and `export_presets.cfg`'s own retired rotate overlay used to gate its message on
## `(hover: none) and (pointer: coarse)` alongside `(orientation: portrait)` for exactly the
## reason repeated here: nobody resizing a desktop window narrower than it is tall asked for a
## sideways game.
func _test_wants_rotation_only_for_a_portrait_touch_window(t: TestRunner) -> void:
	t.check(not ScreenOrientation.wants_rotation(Vector2(1280.0, 720.0), true),
			"a landscape window does not rotate even on a touch device")
	t.check(not ScreenOrientation.wants_rotation(Vector2(400.0, 900.0), false),
			"a narrow window with no touch hardware is left alone")
	t.check(ScreenOrientation.wants_rotation(Vector2(400.0, 900.0), true),
			"a portrait window on a touch device rotates")

func _test_content_scale_size_matches_the_rotated_or_unrotated_design_box(t: TestRunner) -> void:
	t.check(Vector2(ScreenOrientation.content_scale_size(false)) == ScreenOrientation.DESIGN_SIZE,
			"unrotated presents at the project's own 1280x720")
	t.check(Vector2(ScreenOrientation.content_scale_size(true)) == ScreenOrientation.ROTATED_SIZE,
			"rotated presents at the swapped 720x1280 -- the box a real touch then arrives in")

## Rotating about the centre of one box onto the centre of the other is the simplest thing that
## can be wrong in either direction (swapped axes, a stray translation) and still look plausible,
## so it is worth its own check before the round trip below is trusted.
func _test_the_transform_sends_the_design_centre_to_the_rotated_centre(t: TestRunner) -> void:
	var mapped := ScreenOrientation.to_presented_space(ScreenOrientation.DESIGN_SIZE * 0.5, true)
	t.check(mapped.is_equal_approx(ScreenOrientation.ROTATED_SIZE * 0.5),
			"the centre of the 1280x720 box lands on the centre of the 720x1280 one")

## **A relationship, not a value**: whatever the rotation actually is, going out and
## back must be the identity, for several points including ones outside the design box (where a
## touch on the letterboxed edge of a non-16:9 window would land).
func _test_the_transform_round_trips(t: TestRunner) -> void:
	for point: Vector2 in [TouchControls.PAUSE_CENTRE, Vector2.ZERO, Vector2(-40.0, 800.0)]:
		var there := ScreenOrientation.to_presented_space(point, true)
		var back := ScreenOrientation.to_design_space(there, true)
		t.check(back.is_equal_approx(point),
				"round-tripping %s through the rotation lands back on itself" % point)

func _test_a_rotated_touch_still_fires_the_pause_button(t: TestRunner) -> void:
	var rig := Node2D.new()
	rig.add_to_group("player")
	t.add_child(rig)
	var controls := await _controls(t)
	var probe := PauseProbe.new()
	t.add_child(probe)
	controls.use_rotated(true)

	var screen_pause := ScreenOrientation.to_presented_space(TouchControls.PAUSE_CENTRE, true)
	_finger(controls, 0, screen_pause, true)
	t.check(not _held_any_move(),
			"a rotated touch at the pause button's own screen position is caught by the button "
			+ "rather than also locking in a direction toward the corner")

	_finger(controls, 0, screen_pause, false)
	Input.flush_buffered_events()
	t.check(probe.presses == 1, "and releasing there fires it: the index it grabbed is let go again")

	# The geometry the release itself asks is answered in design space -- the remap above is what
	# has to hand it the right point, which is exactly what this whole suite is checking. Unrotated,
	# the same press and lift at the unrotated position fires too.
	controls.use_rotated(false)
	_finger(controls, 0, TouchControls.PAUSE_CENTRE, true)
	_finger(controls, 0, TouchControls.PAUSE_CENTRE, false)
	Input.flush_buffered_events()
	t.check(probe.presses == 2, "the geometry underneath is untouched by rotation")

	probe.free()
	controls.free()
	rig.free()
	_release_actions()

## **A direction press needs no remap of its own** — see `TouchControls`'s own
## class doc for why — but the pause corner it must *not* be read as still does, so a touch well
## away from the button, at its own rotated screen position, must still set a direction rather
## than being swallowed by a stale, unrotated comparison to `PAUSE_CENTRE`.
func _test_a_rotated_touch_outside_the_button_still_sets_a_direction(t: TestRunner) -> void:
	var rig := Node2D.new()
	rig.add_to_group("player")
	t.add_child(rig)
	var controls := await _controls(t)
	controls.use_rotated(true)

	var screen_point := ScreenOrientation.to_presented_space(Vector2(400.0, 400.0), true)
	_finger(controls, 0, screen_point, true)
	t.check(_held_any_move(), "a rotated touch well clear of the button sets a direction")

	controls.free()
	rig.free()
	_release_actions()

## What is drawn for the frame's view, the harbor's water among it, asks the canvas on the frame the phone is turned. The camera is eased and
## interpolated between ticks as hers is in the game, and some ticks have passed over it.
func _test_the_canvas_turns_with_the_camera_at_once(t: TestRunner) -> void:
	var camera := Camera2D.new()
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.position_smoothing_enabled = true
	t.add_child(camera)
	camera.make_current()
	for tick in 3:
		await t.get_tree().physics_frame
	t.check(camera.is_physics_interpolated_and_enabled(), "the camera is drawn between two ticks")
	ScreenOrientation.apply_to_camera(camera, true)
	t.close_to(t.get_viewport().get_canvas_transform().get_rotation(), PI / 2.0, "the canvas is turned with the camera, no frame later")
	ScreenOrientation.apply_to_camera(camera, false)
	t.close_to(t.get_viewport().get_canvas_transform().get_rotation(), 0.0, "and back")
	camera.free()

## **The one hard part of the two-focus scheme, proven under actual rotation.** *(Playtest 29
## finding 6: "the focal points are in design space and the heading has to end up in world space
## ... the presentation rotates on a portrait phone".)* `main._apply_orientation()` rotates the
## camera the opposite way `ScreenOrientation.apply_to_layer()` rotates the presentation
## (`ScreenOrientation.apply_to_camera()`: `camera.rotation = -90°`), so the two cancel and a
## design-space direction survives the round trip unchanged. Proven here by giving a bare rig the
## same compensating camera rotation `main.gd` would, rather than assuming `canvas_transform` is
## identity the way this suite's other rotation tests can — neither of those ever touches a focus.
func _test_a_rotated_touch_still_aims_from_the_steering_focus_correctly(t: TestRunner) -> void:
	var rig := Node2D.new()
	rig.add_to_group("player")
	t.add_child(rig)
	var camera := Camera2D.new()
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	# `Camera2D.ignore_rotation` defaults to `true` — see `ScreenOrientation.apply_to_camera()`'s
	# own doc for why a camera's own rotation does nothing to the canvas transform unless this is
	# turned off.
	camera.ignore_rotation = false
	camera.rotation = -deg_to_rad(90.0)
	rig.add_child(camera)
	# docs/DECISIONS.md, M141, the physics tick at thirty: physics interpolation forces a
	# Camera2D onto the physics tick, and the viewport's canvas transform this test reads through
	# `TouchControls` follows that interpolated transform — whose previous and current tick poses
	# are never filled in a rig that runs no physics tick, so it stays unrotated at the origin.
	# `reset_physics_interpolation()` alone did not take without one; there is no tick here for it
	# to matter to, so the camera opts out the same way an untouched `_process`-driven node does.
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# With interpolation off, `_update_scroll()` still only reads the fresh transform once asked.
	camera.force_update_scroll()

	var controls := await _controls(t)
	controls.use_rotated(true)
	controls.set_mode(ControlsMode.Mode.JOYSTICK)

	# West of the left focus, in design space -- the same offset `test_touch.gd`'s own (unrotated)
	# equivalent test uses.
	var design_press := TouchControls.FOCUS_LEFT + Vector2(-150.0, 0.0)
	var screen_point := ScreenOrientation.to_presented_space(design_press, true)
	_finger(controls, 0, screen_point, true)
	t.check(Input.is_action_pressed("move_left") and not Input.is_action_pressed("move_right"),
			"a rotated touch west of the left focus still walks west")
	t.check(not Input.is_action_pressed("move_up") and not Input.is_action_pressed("move_down"),
			"and not north or south")

	controls.free()
	rig.free()
	_release_actions()

## `pin_to_design_box()` has to give the same fixed rect whatever it is asked to pin — that is the
## whole point of using fixed (rather than fractional) anchors: a `Control`'s own offsets then
## decide its rect independently of any parent's size. Checked by pinning one under a parent whose
## own size is nothing like 1280x720, which a fractional anchor would have picked up and a fixed
## one must not.
func _test_pin_to_design_box_gives_a_fixed_rect_regardless_of_any_parent(t: TestRunner) -> void:
	var parent := Control.new()
	parent.size = Vector2(50.0, 4000.0)
	t.add_child(parent)
	var control := Control.new()
	parent.add_child(control)

	ScreenOrientation.pin_to_design_box(control)

	t.check(control.position.is_equal_approx(Vector2.ZERO),
			"pinned to the design box starts at the origin")
	t.check(control.size.is_equal_approx(ScreenOrientation.DESIGN_SIZE),
			"pinned to the design box is exactly 1280x720, not the parent's own 50x4000")

	control.free()
	parent.free()

## The not-rotated case is exactly identity — no rotation and no recentring — and the rotated case
## is exactly the rotation every layer shares, so `main._apply_orientation()` reads as the one call
## `apply_to_layer()` is for rather than an `if rotate: ... else: IDENTITY` at every layer.
func _test_apply_to_layer_is_identity_unrotated_and_the_rotation_when_rotated(t: TestRunner) -> void:
	var layer := CanvasLayer.new()

	ScreenOrientation.apply_to_layer(layer, false)
	t.check(layer.transform == Transform2D.IDENTITY,
			"not rotated is exactly identity, nothing partial")

	ScreenOrientation.apply_to_layer(layer, true)
	t.check(Boot.carries_the_rotation(layer),
			"rotated is the one rotation every layer of screen furniture shares")

	layer.free()

## **The test a screenshot cannot be**: proves the two halves of the mechanism compose. A `Control`
## pinned to the design box and parented under a layer carrying the rotation must put a
## design-space point at exactly the screen position `ScreenOrientation.to_presented_space()` says
## that point belongs at — the same relationship `TouchControls`' own tests hold its input remap
## to, checked here for the drawing side every other layer of screen furniture relies on instead.
func _test_a_pinned_rotated_layer_puts_a_design_point_at_its_presented_position(t: TestRunner) -> void:
	var layer := CanvasLayer.new()
	var control := Control.new()
	layer.add_child(control)
	ScreenOrientation.pin_to_design_box(control)
	ScreenOrientation.apply_to_layer(layer, true)

	for point: Vector2 in [Vector2(130.0, 500.0), Vector2(1150.0, 500.0), Vector2(640.0, 360.0)]:
		# The control's own transform is identity (fixed anchors, no rotation or scale of its
		# own), so a point local to it is a point in the layer's local space too -- what is left
		# to check is that the layer's transform alone carries it the rest of the way.
		var presented: Vector2 = layer.transform * (control.get_transform() * point)
		t.check(presented.is_equal_approx(ScreenOrientation.to_presented_space(point, true)),
				"design point %s lands where to_presented_space says it should" % point)

	control.free()
	layer.free()

## **So an eighth layer cannot be added and forgotten.** `main._screen_furniture_layers()` is the
## one list `_apply_orientation()` walks; this pins down exactly what it names today, so a name
## quietly dropped from it — the failure mode a screenshot of a *different* screen would never
## catch — is a red test rather than a rotation nobody happened to look at.
##
## `main.gd` is never instantiated as a scene in this suite — see `tests/test_main.gd`'s own doc
## for why — so this is the same script-only instance, its handful of dependencies wired by hand.
func _test_every_screen_furniture_layer_is_named_by_main(t: TestRunner) -> void:
	var window: Window = t.get_window()
	var original_size: Vector2i = window.size
	var original_scale: Vector2i = window.content_scale_size
	var seat := Seat.new(t)
	var booted: Boot.Booted = await seat.boot(t, _SCRATCH_SAVE, ["--touch"])
	var main := booted.main

	# Every layer `main` builds for the HUD, the screens, the controls, the edge badge and the
	# status line is a `CanvasLayer` child of it.
	var layers: Array[CanvasLayer] = []
	for child in main.get_children():
		if child is CanvasLayer:
			layers.append(child)
	t.check(not layers.is_empty(), "the screen furniture is built in layers, so the sweep below sees some")
	for layer in layers:
		t.check(layer.transform == Transform2D.IDENTITY,
				"before the window turns portrait, '%s' is not rotated" % layer.name)

	# A portrait touch window: `main` asks every frame whether the presentation should rotate and
	# turns every layer it names.
	window.size = Vector2i(400, 900)
	await UI.frames(t, 4)
	for layer in layers:
		t.check(Boot.carries_the_rotation(layer),
				"once the window turns portrait, '%s' carries the one rotation every layer of "
				% layer.name + "screen furniture shares")
	for expected: CanvasLayer in [Boot.hud(main), Boot.summary(main), Boot.pause(main), Boot.title(main)]:
		t.check(expected in layers, "'%s' is among them" % expected.name)

	window.size = original_size
	window.content_scale_size = original_scale
	booted.free_all()
	seat.end()


## **The loss's sentence the beat puts up stands in the design box and turns with the screens**: in a
## portrait touch window the beat's layer carries the rotation every screen's layer does, and its
## words stand at the place the day-over screen's title takes, so they neither lie across the screen
## nor jump when the screen comes up.
func _test_a_lost_days_sentence_stands_where_the_screens_title_does_in_portrait(t: TestRunner) -> void:
	var window: Window = t.get_window()
	var original_size: Vector2i = window.size
	var original_scale: Vector2i = window.content_scale_size
	var seat := Seat.new(t)
	var booted: Boot.Booted = await seat.boot(t, _SCRATCH_SAVE, ["--touch"])
	var main := booted.main
	window.size = Vector2i(400, 900)
	await UI.frames(t, 4)
	Boot.day(main).day_finished.emit(GameEnums.DayResult.LOST_CRYING)
	await t.get_tree().physics_frame
	var found: Array[Node] = main.find_children("LossReason", "", true, false)
	t.check(found.size() == 1, "a portrait day lost to crying puts the loss's sentence up")
	if found.size() == 1:
		var layer := found[0] as CanvasLayer
		var sentence := layer.find_child("Sentence", false, false) as Label
		t.check(Boot.carries_the_rotation(layer),
				"in portrait the sentence's layer carries the rotation every screen's layer does")
		var echoed := sentence.get_rect()
		var said := sentence.text
		await Boot.wait_out_the_loss_beat(t, main)
		await UI.frames(t, 2)
		var title: Label = Boot.summary(main).get_node("Root/Center/Lines/Title")
		t.check(title.text == said, "the screen says the same words ('%s')" % said)
		var shown := title.get_global_rect()
		t.check(absf(shown.position.x - echoed.position.x) <= 1.5
				and absf(shown.position.y - echoed.position.y) <= 1.5,
				"and its title stands where the sentence stood, in the design box (%s, then %s)"
				% [echoed, shown])
	window.size = original_size
	window.content_scale_size = original_scale
	booted.free_all()
	seat.end()
	_release_actions()

## **A phone turned while the beat runs turns the sentence with the other screens**: the layer is
## handed the orientation the window has when the beat begins and follows each change after it, as
## every layer `main` names does, so it neither lies sideways nor stands in the wrong box. The world
## behind them turns too, during the beat and behind the screen that follows it.
func _test_a_phone_turned_during_the_beat_turns_the_sentence_with_it(t: TestRunner) -> void:
	var window: Window = t.get_window()
	var original_size: Vector2i = window.size
	var original_scale: Vector2i = window.content_scale_size
	var seat := Seat.new(t)
	var booted: Boot.Booted = await seat.boot(t, _SCRATCH_SAVE, ["--touch"])
	var main := booted.main
	window.size = Vector2i(900, 400)
	await UI.frames(t, 4)
	Boot.day(main).day_finished.emit(GameEnums.DayResult.LOST_CRYING)
	await t.get_tree().physics_frame
	var found: Array[Node] = main.find_children("LossReason", "", true, false)
	t.check(found.size() == 1, "a landscape day lost to crying puts the loss's sentence up")
	if found.size() == 1:
		var layer := found[0] as CanvasLayer
		t.check(layer.transform == Transform2D.IDENTITY, "upright while the window is landscape")
		window.size = Vector2i(400, 900)
		await UI.frames(t, 4)
		t.check(is_instance_valid(layer) and Boot.carries_the_rotation(layer),
				"turned to portrait during the beat, the sentence takes the rotation the screens take")
		# The world turns with it: the beat's own camera takes her camera's rotation, and once the ease
		# has carried on she stands inside the design box below the sentence's band, her thought
		# bubble's cloud under the row the sentence ends at.
		for _frame in 40:
			await t.get_tree().physics_frame
		var hers := Boot.player(main).camera()
		var beat_camera := main.find_child("LossCamera", true, false) as Camera2D
		t.check(beat_camera != null and beat_camera.is_current() and not beat_camera.ignore_rotation
				and is_equal_approx(beat_camera.rotation, hers.rotation),
				"the beat's camera is turned the way her camera is, so the world stands with the sentence")
		if beat_camera != null:
			var presented := main.get_viewport().get_canvas_transform() * Boot.player(main).global_position
			var her_in_box := ScreenOrientation.to_design_space(presented, true)
			var sentence_box := (layer.find_child("Sentence", false, false) as Label).get_rect()
			var box := ScreenOrientation.DESIGN_SIZE
			t.check(her_in_box.x > 0.0 and her_in_box.x < box.x and her_in_box.y < box.y - LossHold.MARGIN + 1.0,
					"after the turn she stands inside the design box (%s)" % her_in_box)
			t.check(her_in_box.y + ThoughtBubble.CLOUD.position.y * beat_camera.zoom.x >= sentence_box.end.y,
					"and her thought bubble's cloud stands under the sentence (her %s, sentence ends %.0f)"
					% [her_in_box, sentence_box.end.y])
		window.size = Vector2i(900, 400)
		await UI.frames(t, 4)
		t.check(is_instance_valid(layer) and layer.transform == Transform2D.IDENTITY,
				"and turned back, it stands upright again")
	await Boot.wait_out_the_loss_beat(t, main)
	# The beat's camera keeps the view behind the lost day's screen, so a turn there turns it too.
	window.size = Vector2i(400, 900)
	await UI.frames(t, 4)
	var hers := Boot.player(main).camera()
	var holds := main.get_viewport().get_camera_2d()
	t.check(holds != hers and holds.name == &"LossCamera" and not holds.ignore_rotation
			and is_equal_approx(holds.rotation, hers.rotation),
			"turned to portrait behind the lost day's screen, the camera holding the view is the beat's, "
			+ "turned as hers is (%s at %.2f, hers %.2f)" % [holds.name, holds.rotation, hers.rotation])
	window.size = original_size
	window.content_scale_size = original_scale
	booted.free_all()
	seat.end()
	_release_actions()

## Global `Input` state, same reason `test_touch.gd` cleans it up: nothing here is scoped to this
## suite's own nodes.
## A touch fed through `_input` presses the pause action through buffered input, which the engine
## applies at the next frame; the buffer is flushed first so that the release is the last word and
## the press does not land after the suite is over.
func _release_actions() -> void:
	Input.flush_buffered_events()
	Input.action_release(&"move_left")
	Input.action_release(&"move_right")
	Input.action_release(&"move_up")
	Input.action_release(&"move_down")
	Input.action_release(&"run")
	Input.action_release(&"pause")
