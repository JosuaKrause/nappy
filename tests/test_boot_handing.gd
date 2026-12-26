extends RefCounted
## What `main` hands the worlds it builds, played through the real `main.tscn`: the crowd is handed
## the player only from when the old lookup by the `player` group would first have found her (not
## behind the title, where `Stroller.stand_aside()` has taken her out of every way the world can
## touch her), and every world's events are handed the cover of the on-screen controls (the day's
## city, the escape's city), so the joystick scheme's covered corners are out of sight in each, and
## the day director is handed the run's `--spawn` target and `--meters` override, which move where she
## starts and what the baby's bars hold once the first day runs, the city is handed the view the
## screen draws, which its parks' people ask before they draw a motion, and the thought bubbles are handed
## whether the baby sleeps, which the thought about the walk home asks.
##
## **Combined by composition, for this reason:** the guarantee is what `main` hands the worlds it builds
## (the crowd her, the events the controls' cover), and `main` is the composition root that does the
## handing: the crowd, the events and the screens are the real ones so that what the crowd does with
## her can be read off the crowd itself, and the flags' bound arguments are read off where she stands
## and what the baby holds after the title's press starts the day.

## **Booted and driven as a player drives it** (`tests/booted_main.gd`): the title's button pressed
## through the viewport, real frames let pass behind it, and the booted parts found in the tree. Each
## boot plays a run made fresh for it, parked in a sitting home of the test's own
## (`Boot.home_playing()`).
##
## **That the crowd has been handed her is read off what the crowd does with her.** Each of its
## ticks centres the patch of city it simulates on her (`Crowd._meet_the_player()`) when it has her,
## and leaves it where the day's start put it when it has not; a body the patch leaves behind is
## recycled into it, so every body stands within a patch's reach of wherever the patch stands. She is
## carried away from the doorstep to tell the two apart, since the patch stands on her at the
## doorstep either way.

const Boot := preload("res://tests/booted_main.gd")
const MapCache := preload("res://tests/city_map_cache.gd")
const Seat := preload("res://tests/seat.gd")
const ShadowChildren := preload("res://tests/shadow_children.gd")
const RecordingLog := preload("res://tests/recording_log.gd")
## The save every boot is handed, so nothing here reaches `user://save.json`.
const _SCRATCH_SAVE := "user://test_boot_handing_scratch.json"
## Real frames let pass behind the title, for the crowd to tick in.
const BEHIND_THE_TITLE_TICKS := 5
## How far from the doorstep she is carried: well beyond the patch the crowd simulates round her.
const CARRIED_AWAY := Vector2(600.0, 0.0)
## How much of the game a park is watched for, in seconds, longer than any of its people stays without a
## motion, and how much faster than the clock on the wall.
const PARK_WATCHED := 8.0
const FASTER := 4.0
## The run every boot here plays: the seed handed to its configuration.
const SEED := 4242
## How many physics ticks a thought is waited for, longer than any other thought holds the bubble.
const THOUGHT_TICKS := 300

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	await _test_the_crowd_does_not_meet_her_behind_the_title(t)
	await _test_the_escapes_city_is_handed_the_controls_cover(t)
	await _test_the_day_director_is_handed_the_spawn_target_and_the_meters(t)
	await _test_polygon_shadows_reaches_the_library_every_shadow_is_built_from(t)
	await _test_the_citys_people_are_handed_the_screens_view(t)
	await _test_the_thought_about_the_walk_home_is_handed_the_babys_sleep(t)

## A boot of a run made for it (`tests/seat.gd`): the seat holds the run the game plays and the node
## its sitting is parked in, and `booted` is the boot over it. Freed by `end()`.
class Played:
	var seat: Seat
	var booted: Boot.Booted

	func end() -> void:
		booted.free_all()
		seat.end()

func _boot(t: TestRunner, run_for_it: Callable, words: Array, run_log: Telemetry = null) -> Played:
	var played := Played.new()
	played.seat = Seat.new(t, run_for_it)
	played.booted = await played.seat.boot(t, _SCRATCH_SAVE, words, run_log, true, MapCache.source())
	return played

func _test_the_crowd_does_not_meet_her_behind_the_title(t: TestRunner) -> void:
	var played := await _boot(t, Callable(), ["--seed", str(SEED)])
	var main := played.booted.main
	var city := Boot.city(main)
	var player := Boot.player(main)
	t.check(Boot.title(main).is_open(), "the boot opens on the title")
	var doorstep: Vector2 = player.global_position
	# Behind the title she is carried off, and the crowd, if it had her, would follow her there.
	var carried := doorstep + CARRIED_AWAY
	player.global_position = carried
	await PhysicsTicks.pass_ticks(t, BEHIND_THE_TITLE_TICKS)
	t.check(_all_round(city, doorstep),
			"behind the title the crowd's patch has not followed her: its bodies all stand round the "
			+ "doorstep")
	t.check(player.global_position == carried,
			"and its ticks do not touch her")
	await Boot.press_title(t, main, "Tap")
	await PhysicsTicks.pass_ticks(t, BEHIND_THE_TITLE_TICKS)
	t.check(_all_round(city, player.global_position),
			"the day's start hands the crowd her: its patch stands on her wherever she is, its bodies "
			+ "all round her")
	played.end()

## Whether every body of the city's crowd stands within a patch's reach of `at`: the half extent a
## patch over the city's map has there (`CrowdField.half_extent()`), plus the depth of the band bodies
## enter it through, plus a tile of slack, as `tests/crowd_rig.gd` measures the patch she walks.
static func _all_round(city: City, at: Vector2) -> bool:
	var reach := CrowdField.new(city.map(), at).half_extent() + CrowdAgent.ENTRY_SPREAD \
			+ Tuning.TILE_SIZE
	for agent in RunCity.crowd(city).agents():
		var away := agent.global_position - at
		if maxf(absf(away.x), absf(away.y)) > reach:
			return false
	return not RunCity.crowd(city).agents().is_empty()

func _test_the_escapes_city_is_handed_the_controls_cover(t: TestRunner) -> void:
	var played := await _boot(t, func(run: RunState) -> void:
				run.start_run(SEED)
				run.header().set_day(Tuning.RUN_LENGTH_DAYS)
				run.facts().set_escape_section(DaySpec.Section.CITY), [])
	var main := played.booted.main
	var city := Boot.city(main)
	t.check(city != null and city.is_ancestor_of(Boot.player(main)),
			"the escape's city is built, and she stands in it")
	var controls := Boot.touch_controls(main)
	var visible: VisibleView = RunCity.events(city).world.visible_view()
	t.check(visible.screen_cover() == controls.covering(),
			"and its events hold the controls' cover")
	controls.set_mode(ControlsMode.Mode.JOYSTICK)
	visible.look_from(Stroller.view_centre_of(Boot.player(main)))
	var corner := visible.camera_view().position \
			+ TouchCover.joystick().left_corner().get_center() \
			* (visible.camera_view().size / ScreenOrientation.DESIGN_SIZE)
	t.check(not visible.sees(corner),
			"in the joystick scheme its covered corner is not in sight")
	controls.set_mode(ControlsMode.Mode.TAP)
	visible.look_from(Stroller.view_centre_of(Boot.player(main)))
	t.check(visible.sees(corner),
			"and in the tap scheme it is")
	played.end()

## `--spawn` and `--meters` reach where they act: `main._new_director()` binds the run's spawn target
## and meters override into the day director's flag callables, and the first day's start applies
## them. Read off the booted game: she stands away from her doorstep, where `--spawn arterial` sent
## her, and the baby holds the bars the flag gave (a dropped argument leaves her on the doorstep and
## the bars at the day's own start). The boot is held still, so the bars have not drifted.
func _test_the_day_director_is_handed_the_spawn_target_and_the_meters(t: TestRunner) -> void:
	var played := await _boot(t, Callable(),
			["--seed", str(SEED), "--spawn", "arterial", "--meters", "30", "60"])
	var main := played.booted.main
	var doorstep := Boot.city(main).map().doorstep_world_position()
	await Boot.press_title(t, main, "Tap")
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(Boot.player(main).global_position.distance_to(doorstep) > Tuning.TILE_SIZE,
			"the day starts her away from her doorstep, where --spawn sent her")
	var baby := Boot.baby(main)
	t.check(absf(baby.sleepiness_level() - 30.0) < 1.0 and absf(baby.excitement_level() - 60.0) < 1.0,
			"and the baby starts on the bars --meters gave (sleepiness %.1f, excitement %.1f)"
			% [baby.sleepiness_level(), baby.excitement_level()])
	played.end()

## `--polygon-shadows` reaches what draws shadows: `main` hands it to the sitting's library, so her
## shadow and the pram's, which she builds from it, are children of her in an ordinary boot and are
## gone in one given the switch (a boot that never hands the library the switch leaves them).
func _test_polygon_shadows_reaches_the_library_every_shadow_is_built_from(t: TestRunner) -> void:
	var ordinary := await _boot(t, Callable(), ["--seed", str(SEED)])
	t.check(ShadowChildren.of(Boot.player(ordinary.booted.main)).size() == 2,
			"an ordinary boot gives her her shadow and the pram's")
	ordinary.end()
	var polygons := await _boot(t, Callable(), ["--seed", str(SEED), "--polygon-shadows"])
	t.check(ShadowChildren.of(Boot.player(polygons.booted.main)).is_empty(),
			"a boot given --polygon-shadows leaves her no shadow node")
	polygons.end()

## **The thought about the walk home is handed the baby's sleep** (`SimulationBuilder.use_the_babys_sleep()`): in
## the booted game, in a park away from the doorstep, the baby put to sleep brings the thought up, which the run
## log says. A game that hands over no reader keeps the builder's, which answers awake, and never says it.
func _test_the_thought_about_the_walk_home_is_handed_the_babys_sleep(t: TestRunner) -> void:
	var run_log := RecordingLog.new()
	run_log.begin_run(SEED)
	var played := await _boot(t, Callable(),
			["--seed", str(SEED), "--day", "4", "--spawn", "zone", "--invincible"], run_log)
	var main := played.booted.main
	await Boot.press_title(t, main, "Tap")
	# The walk's first question, asked while she is awake.
	await PhysicsTicks.pass_ticks(t, 3)
	Boot.baby(main).force_sleep()
	var said := false
	var ticks := 0
	while ticks < THOUGHT_TICKS and not said:
		await PhysicsTicks.pass_ticks(t, 5)
		ticks += 5
		said = run_log.lines.any(func(line: String) -> bool: return "thought bubble: head_home" in line)
	t.check(said, "the baby asleep away from the doorstep brings the walk home's thought up")
	played.end()
	run_log.free()

## **The city is handed the one view the game draws with** (`City.use_the_drawn_view()`): in a large park, beside the one of its
## people nearest its corner, those on the screen are drawn as they move, and those prepared round it and off it not once, where a
## person whose view is no screen's moves everywhere. Read off the figures' own drawing in the booted game.
func _test_the_citys_people_are_handed_the_screens_view(t: TestRunner) -> void:
	var played := await _boot(t, Callable(), ["--seed", str(SEED), "--day", "3", "--spawn", "zone", "--invincible"])
	var main := played.booted.main
	await Boot.press_title(t, main, "Tap")
	# From the corner of the park, where the start puts her, to the nearest of its people.
	var everyone := Boot.city(main).park_people_within(Rect2(Vector2.ZERO, Boot.city(main).map().world_size()))
	var her := Boot.player(main)
	everyone.sort_custom(func(a: ParkFigure, b: ParkFigure) -> bool:
		return a.position.distance_squared_to(her.position) < b.position.distance_squared_to(her.position))
	her.global_position = everyone[0].position
	her.reset_physics_interpolation()
	for _frame in 60:
		await t.get_tree().physics_frame
	var viewport := main.get_viewport()
	var shown := viewport.get_canvas_transform().affine_inverse() * viewport.get_visible_rect()
	var beyond := shown.grow(DrawnView.MARGIN + maxf(ParkPersonLook.REACH.size.x, ParkPersonLook.REACH.size.y))
	var city := Boot.city(main)
	var on_it := [0, 0]
	var off_it := [0, 0]
	for figure in city.park_people_within(Rect2(Vector2.ZERO, city.map().world_size())):
		if not figure.residence().is_resident():
			continue
		if shown.has_point(figure.position):
			on_it[0] += 1
			figure.draw.connect(func() -> void: on_it[1] += 1)
		elif not beyond.has_point(figure.position):
			off_it[0] += 1
			figure.draw.connect(func() -> void: off_it[1] += 1)
	var clock := Engine.time_scale
	Engine.time_scale = FASTER
	var watched := 0.0
	while watched < PARK_WATCHED:
		await t.get_tree().process_frame
		watched += t.get_process_delta_time()
	Engine.time_scale = clock
	t.check(on_it[0] > 0 and on_it[1] > 0, "the %d people on the screen are drawn as they move (%d times)"
			% [on_it[0], on_it[1]])
	t.check(off_it[0] > 0 and off_it[1] == 0, "the %d prepared off it are not (%d times)"
			% [off_it[0], off_it[1]])
	played.end()
