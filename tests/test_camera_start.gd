extends RefCounted
## The map's top-left corner must never show for a moment when a run starts — PLAYTEST-76: "when
## starting the game I can briefly see the top left of the map." The world's origin is the map's
## top-left, so any frame drawn before a camera has taken her position would show that corner
## unless something else is already current and looking at where she appears by then.
##
## **Only a real boot of `scenes/main.tscn` reaches the frame that matters.** No hand-built rig
## gets there: the gap is between `City.build()` and `_player` existing at all, which is inside
## `main._ready()` itself, either side of `await _warm_the_pictures()`.
##
## `t.add_child(main)` runs `_ready()` synchronously up to its first suspension, the canvas warm-up
## that holds the boot for its drawn frames, and hands control back here exactly at that point,
## which is the state a real first frame would draw from: she does not exist yet. Real frames then
## let the boot finish, however many it holds for (`tests/booted_main.gd`), and the title's button
## is pressed through the viewport. Each boot plays a run made fresh for it, parked in a sitting
## home of the test's own (`Boot.home_playing()`).
##
## **This suite boots `main` and keeps the real city, player, camera and screens, for a stated reason**:
## its subject is `main`'s own boot, the order it builds the boot camera, the city, the title and her in
## (the frame between `City.build()` and `_player` existing), and the one thing no stand-in can hold is
## that order. The city comes from the cache of generated maps (`tests/city_map_cache.gd`) and is not
## generated for the boot. It is a generated city, not a drawn one, because day 1's opening shot plays
## the tutorial route and ground, which `DrawnStreetMap` does not lay; every generated city has them
## (`tests/test_generator.gd` sweeps it), so the fixed seed is no pick for what it lays, and a failure on
## it is investigated, never answered with another seed. It is `main`'s composition, which
## `tests/test_main.gd` also holds.
##
## **The same boot hands her camera the view** as it retires the boot camera, and one with no title
## in front of it has nothing else that starts her camera processing again, so this is the boot the
## follow is checked on, under a windowed configuration: a headless one has the steady camera, which
## processes whatever happens to it.

const Boot := preload("res://tests/booted_main.gd")
const MapCache := preload("res://tests/city_map_cache.gd")
## The game's composition root, which the boot hands its save, home, maps and configuration.
const MainScript := preload("res://src/main.gd")
## The save every boot is handed, so nothing here reaches `user://save.json`.
const _SCRATCH_SAVE := "user://test_camera_start_scratch.json"
## The seed of the boot that plays day 1's opening shot. Any city has the tutorial route it needs
## (the generator's guarantee, held by `tests/test_generator.gd`); the seed is fixed so a failure
## reproduces, and a failure is investigated, never swapped for another seed.
const _SEED := 4242

func run(t: TestRunner) -> void:
	await _test_a_boot_camera_stands_where_she_appears_before_she_exists(t)
	await _test_a_boot_camera_is_turned_for_a_portrait_phone_before_the_first_frame(t)
	await _test_her_camera_follows_her_once_the_boot_has_handed_it_the_view(t)
	await _test_a_lost_days_framing_stays_until_the_retry_and_her_camera_follows_from_there(t)

## The real `main.tscn` handed a scratch save, `config` and a run of its own (parked in a home the
## test frees), put in the tree and left at the boot's first suspension: the frame the boot camera
## draws.
func _start_a_boot(t: TestRunner, config: RunConfig) -> Array:
	var save := GameSave.new(_SCRATCH_SAVE)
	var run := RunState.new()
	var home := Boot.home_playing(t, run)
	var main: MainScript = Boot.MAIN_SCENE.instantiate()
	main.use_save(save)
	main.use_sitting_home(home)
	main.use_city_maps(MapCache.source())
	main.configure(config)
	t.add_child(main)
	return [main, save, home]

func _end_the_boot(boot: Array) -> void:
	var main: MainScript = boot[0]
	main.get_tree().paused = false
	main.free()
	(boot[1] as GameSave).free()
	(boot[2] as Node).free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_SCRATCH_SAVE))

## Boots for real, checks the frame the bug lived on, then lets the boot finish and checks the two
## frames PLAYTEST-76's own entry named as candidates: the first with the run started, and the
## first after the title's disc is pressed.
func _test_a_boot_camera_stands_where_she_appears_before_she_exists(t: TestRunner) -> void:
	# A fixed seed: day 1's opening shot needs the tutorial route, which is the generator's guarantee
	# for every city (`tests/test_generator.gd` sweeps it), so no city is picked for what it lays here.
	# A failure on this city is investigated, never answered with another seed.
	var boot := _start_a_boot(t, Boot.config(["--seed", str(_SEED)]))
	var main: MainScript = boot[0]

	# The suspended point. She is only built after the canvas warm-up returns, so no camera of
	# *hers* exists yet — confirming this is really the gap the doc above describes, not a
	# coincidence of timing. The boot camera stands in for her: the viewport's own current camera
	# should already be where she appears, the same ground the title screen will show.
	t.check(Boot.player(main) == null,
			"no player camera exists yet at the point the first frame would be drawn from")
	var boot_camera := main.get_viewport().get_camera_2d()
	var city := Boot.city(main)
	t.check(boot_camera != null, "a camera is already current before she exists")
	t.check(boot_camera != null and city != null and boot_camera.get_screen_center_position()
				.distance_to(city.map().stepping_out_position()) < 1.0,
			"and it is already looking at where she appears rather than the world's default transform, "
			+ "which puts its own top-left corner on screen")

	await Boot.until_booted(t, main)
	var player := Boot.player(main)
	var her_position: Vector2 = player.global_position
	t.check(Stroller.view_centre_of(player).distance_to(her_position) < Tuning.TILE_SIZE,
			"on the first drawn frame with the run started, the camera is already within a tile "
			+ "of her")

	# Day 1's first attempt plays the opening shot from the title's press: the view is on the park, not
	# on her, until the shot is skipped, and then it is within a tile of her again.
	await Boot.press_title(t, main, "Tap", true)
	var view_during_the_shot := main.get_viewport().get_camera_2d().get_screen_center_position()
	t.check(view_during_the_shot.distance_to(player.global_position) > Tuning.TILE_SIZE * 4.0,
			"the first frame after the title's disc is pressed is the opening shot's, away from her")
	await Boot.UI.frames(t)
	await Boot.skip_the_opening_shot(main)
	# The HUD and the pause button come back together, at the moment the skip is taken, before any
	# frame of the controls' own: the press can land after their step in its frame, and a button
	# shown only by that step would follow the HUD a frame later.
	t.check(Boot.hud(main).visible and Boot.touch_controls(main).visible,
			"the pause button shows with the HUD the moment the shot is skipped (HUD %s, button %s)"
			% [Boot.hud(main).visible, Boot.touch_controls(main).visible])
	# A skip cuts from the park straight back to her: the ground her view shows is prepared by the
	# time the skip has been taken, before the frame she is shown in draws, or that frame shows it
	# black.
	var her_view := CameraView.shown_by(player.camera(), main.get_viewport().get_visible_rect().size)
	var unprepared := city.scenery_ground.keys_in(her_view).filter(func(key: Vector2i) -> bool:
			return not city.scenery_ground.chunks().has(key))
	t.check(not city.scenery_ground.keys_in(her_view).is_empty() and unprepared.is_empty(),
			"the ground her view shows is prepared when the shot is skipped (%d chunks left)"
			% unprepared.size())
	# A skip puts her where her door does, her view centred on her with no look-ahead ahead of her.
	t.check(player.global_position.distance_to(city.map().stepping_out_position()) < 3.0
			and Stroller.view_centre_of(player).distance_to(player.global_position) < 3.0,
			"and once the shot is skipped the view is centred on where she appears (%s, her view %s)"
			% [player.global_position, Stroller.view_centre_of(player)])
	await Boot.UI.frames(t)
	# A dawn after finishing far away must prepare home before the next process callback: she is
	# put far from home, the day is lost and its summary continued, and the home's ground is read
	# the moment the next attempt has been placed and its clock started — the clock's first reading
	# of a full day (`EventBus.day_time_changed`, which `DayController.start()` sends once she is
	# put down) — before any frame.
	var far := Rect2(Vector2(64, 64), Tuning.VIEW_HALF_EXTENT * 2)
	city.prepare_scenery_in(far)
	player.reset_at(far.get_center())
	var dawns: Array[int] = []
	var at_dawn := func(remaining: float, total: float) -> void:
		if remaining != total or not dawns.is_empty():
			return
		dawns.append(1)
		var home_view := Rect2(city.map().doorstep_world_position() - Tuning.VIEW_HALF_EXTENT,
				Tuning.VIEW_HALF_EXTENT * 2)
		for key in city.scenery_ground.keys_in(home_view):
			t.check(city.scenery_ground.chunks().has(key),
					"real day reset prepares the home viewport before its first frame")
	EventBus.hard_fail_triggered.emit("car_strike")
	# A lost day holds on its cause before the summary; a player's press skips that beat, so the
	# continue below reaches the summary rather than the beat.
	await Boot.wait_out_the_loss_beat(t, main)
	EventBus.day_time_changed.connect(at_dawn)
	await Boot.press_continue(t, main)
	EventBus.day_time_changed.disconnect(at_dawn)
	t.check(dawns.size() == 1, "the lost day's continue placed the next attempt (%d)" % dawns.size())

	_end_the_boot(boot)

## PLAYTEST-140, statement 5: "when you lose with game over the title screen is sideways", and
## PLAYTEST-144's still after a held restart, "This is the screen when resetting" — both on a
## portrait phone, both right after a scene reload. The frames `_warm_the_canvas_shaders()` draws
## before she exists are the boot camera's, and they stay on screen through the rest of `_ready()`
## until the title is drawn, so the boot camera and the window's box have to be turned for the
## phone before the first of them, not only once she and the HUD exist.
##
## The window is made portrait and the boot told it is on a touch screen, which is the one shape
## that wants rotation; the box is left at the unrotated 1280x720 a first boot starts in, so both
## halves — the box and the camera — have something to correct. After a reload the box would
## already be the rotated one, which leaves only the camera wrong; the camera's assertion is that
## case.
func _test_a_boot_camera_is_turned_for_a_portrait_phone_before_the_first_frame(t: TestRunner) -> void:
	var window: Window = t.get_tree().root
	var saved_size := window.size
	var saved_box := window.content_scale_size
	window.size = Vector2i(ScreenOrientation.ROTATED_SIZE)
	window.content_scale_size = Vector2i(ScreenOrientation.DESIGN_SIZE)
	t.check(ScreenOrientation.wants_rotation(window.size, true),
			"the window this test boots into is one that wants rotation on a touch screen")

	var boot := _start_a_boot(t, Boot.config(["--touch"]))
	var main: MainScript = boot[0]

	# The suspended point, before her camera exists: the frame the boot camera draws.
	t.check(Boot.player(main) == null, "suspended before she exists, where the boot camera draws")
	t.check(window.content_scale_size == ScreenOrientation.content_scale_size(true),
			"the window already presents in the rotated box before the first frame")
	var boot_camera := main.get_viewport().get_camera_2d()
	t.check(boot_camera != null and not boot_camera.ignore_rotation
				and is_equal_approx(boot_camera.rotation, -deg_to_rad(90.0)),
			"and the boot camera is turned with it, so the city it shows is not drawn upright")

	await Boot.until_booted(t, main)
	var her := Boot.player(main)
	t.check(her != null and not her.camera().ignore_rotation
			and is_equal_approx(her.camera().rotation, -deg_to_rad(90.0)),
			"the finished boot has turned the whole presentation, her camera with it")
	t.check(Boot.carries_the_rotation(Boot.title(main)),
			"including the title it opens on")

	_end_the_boot(boot)
	window.size = saved_size
	window.content_scale_size = saved_box

## Booted as a windowed run with no title, then walked straight along the sidewalk from her door.
func _test_her_camera_follows_her_once_the_boot_has_handed_it_the_view(t: TestRunner) -> void:
	var home := Boot.home_playing(t, RunState.new())
	var booted: Boot.Booted = await _boot_windowed(t, home, ["--invincible"])
	var camera := Boot.player(booted.main).camera()
	t.check(camera.is_current() and camera.is_physics_processing_internal(),
			"after the boot her camera holds the view and processes (%s, %s)"
			% [camera.is_current(), camera.is_physics_processing_internal()])
	await _check_the_picture_follows_a_walk(t, booted.main)
	booted.free_all()
	home.free()

## **A lost day's screen keeps the loss beat's framing**, closer than her own view, and the retry
## is where her camera takes the view back and follows her again.
func _test_a_lost_days_framing_stays_until_the_retry_and_her_camera_follows_from_there(
		t: TestRunner) -> void:
	var home := Boot.home_playing(t, RunState.new())
	var booted: Boot.Booted = await _boot_windowed(t, home, [])
	var main := booted.main
	var camera := Boot.player(main).camera()
	EventBus.hard_fail_triggered.emit("car_strike")
	await Boot.wait_out_the_loss_beat(t, main)
	await t.get_tree().process_frame
	var zoom := main.get_viewport().canvas_transform.get_scale().x
	t.check(Boot.summary(main).is_showing() and not camera.is_current() and zoom > camera.zoom.x,
			"behind the lost day's screen the picture is still framed closer than hers (%.2f)" % zoom)
	await Boot.press_continue(t, main)
	t.check(camera.is_current() and camera.is_physics_processing_internal(),
			"the retry's start hands her camera the view, processing (%s, %s)"
			% [camera.is_current(), camera.is_physics_processing_internal()])
	await _check_the_picture_follows_a_walk(t, main)
	booted.free_all()
	home.free()

## The boot of a run with no title and a screen: a headless one has the steady camera.
func _boot_windowed(t: TestRunner, home: Node, more: Array) -> Boot.Booted:
	var words := PackedStringArray(["--no-save", "--no-telemetry", "--no-title", "--seed", str(_SEED)])
	words.append_array(PackedStringArray(more))
	return await Boot.boot(t, _SCRATCH_SAVE, RunConfig.parse(words, "", true, false, {}, false),
			func(main: MainScript) -> void: main.use_sitting_home(home), false, MapCache.source())

## Walks her straight for three seconds and asks whether the picture came with her.
func _check_the_picture_follows_a_walk(t: TestRunner, main: MainScript) -> void:
	var her := Boot.player(main)
	var from := her.global_position
	Input.action_press("move_right")
	for _tick in Engine.physics_ticks_per_second * 3:
		await t.get_tree().physics_frame
	Input.action_release("move_right")
	var walked := from.distance_to(her.global_position)
	# The picture, read off the viewport's canvas: a camera that has stopped processing still works
	# its screen centre out as she moves, without drawing it.
	var viewport := main.get_viewport()
	var pictured := viewport.canvas_transform.affine_inverse() * (viewport.get_visible_rect().size * 0.5)
	var off := her.global_position.distance_to(pictured)
	t.check(walked > Stroller.CAMERA_LOOK_AHEAD * 3.0, "she walked on (%.0f px)" % walked)
	# Her look-ahead, plus less than as much again for the smoothing's trail.
	t.check(off < Stroller.CAMERA_LOOK_AHEAD * 2.0,
			"and her picture followed her (%.0f px off her)" % off)
