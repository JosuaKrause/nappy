extends RefCounted
## Direction quantisation for the player rig, including its boundary hold, and the pram's own size
## against the one the rules think it is (`Tuning.PLAYER_BODY_RADIUS`).

const HeadIndicators := preload("res://tests/head_indicators.gd")
const STEP := 1.0 / 60.0
const KEYS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]
## Ticks, at `LOOK_AHEAD_SCALE` times real time, a camera takes to settle on its look-ahead (it eases
## there at `Stroller.CAMERA_LOOK_AHEAD_EASE` a second).
const LOOK_AHEAD_TICKS := 40
const LOOK_AHEAD_SCALE := 8.0
## Ticks after which the lead has grown whole a new way (`LeadGrowth`) and the camera has come to rest on it, as
## it has once she has stood that long.
const GROWN_TICKS := 180
## Directions of a whole turn she is steered in, one after the other: a tap can name any of them, and
## which of them come out a hair over a walk is the rounding's.
const DIRECTIONS := 72

## The library her pages are acquired on, handed to every rig through `Stroller.use_atlas()`.
var _library := AtlasLibrary.new()


func run(t: TestRunner) -> void:
	await _test_all_sixteen_facings(t)
	_test_every_facing_draws_its_own_pictures(t)
	await _test_she_stands_walks_and_runs_by_her_speed(t)
	await _test_a_walk_is_no_run_in_any_direction(t)
	await _test_the_running_pictures_show_exactly_where_running_costs(t)
	await _test_boundary_hysteresis(t)
	await _test_reset_settles_direction(t)
	await _test_wrap_boundary_holds(t)
	await _test_a_turn_passes_every_way_between_in_order(t)
	await _test_the_pram_stands_where_the_view_drawn_has_it_while_she_turns(t)
	await _test_the_pram_has_its_own_trailing_body(t)
	await _test_walking_every_drawn_frame_is_on_the_pictures_own_ground(t)
	_test_her_shadow_and_the_prams_are_drawn_on_the_shadow_layer(t)
	_test_what_hangs_over_her_goes_dark_with_her(t)
	_test_polygon_shadows_leave_her_no_shadow_node(t)
	await _test_her_family_comes_from_its_baked_pages(t)
	await _test_the_view_centre_is_her_camera_or_a_bodys_position(t)
	await _test_her_camera_leads_her_less_along_the_screens_up_down_axis(t)
	await _test_her_camera_leads_her_further_up_by_a_figures_height(t)
	await _test_her_view_stays_within_out_of_sight_as_she_turns_from_up(t)
	await _test_her_view_leads_further_as_she_goes_on_and_a_stop_takes_only_that(t)
	await _test_her_view_leads_no_further_while_a_wall_stops_her(t)
	await _test_her_view_leads_no_further_while_the_game_leads_her(t)
	await _test_her_view_holds_still_on_her_while_she_stands_at_the_start_of_a_day(t)
	await _test_pressing_into_a_wall_is_not_a_first_step(t)
	await _test_a_step_the_game_leads_her_is_no_first_step(t)
	await _test_she_sets_off_from_a_door_once_its_picture_is_there(t)
	_test_a_walk_the_game_leads_her_on_always_gives_her_walls_back(t)
	_test_the_pram_is_the_size_the_rules_think_it_is(t)
	_test_she_is_drawn_over_what_her_pictures_put_anything_on(t)
	await _test_she_comes_out_of_a_doorway_without_the_house_over_her(t)

## **What she is drawn over is what her pictures put anything on**, to the pixel the atlas keeps round it: standing
## and facing down the screen, the top of her head is the highest of the two, and the empty rows of her picture
## above it are not her. Read against the picture's own file, not the atlas's cut copy of it.
func _test_she_is_drawn_over_what_her_pictures_put_anything_on(t: TestRunner) -> void:
	var rig := _rig(t)
	rig.set_physics_process(false)
	rig.reset_at(Vector2(100.0, 200.0))
	var picture := Image.load_from_file(ProjectSettings.globalize_path("res://art/illustrated/mother/stand_south.png"))
	var foot := rig.global_position + Vector2(0.0, PushingFigure.PARENT_BELOW_THE_GROUND)
	var head := foot.y - picture.get_height() + picture.get_used_rect().position.y
	t.check(not rig.draws_over(Rect2(80.0, head - 21.0, 40.0, 20.0)),
			"nothing of her is drawn above the top of her head (y %.1f)" % head)
	t.check(rig.draws_over(Rect2(80.0, head - 20.0, 40.0, 20.5)), "and her head is drawn from there down")
	t.check(not rig.draws_over(Rect2(120.0, head, 40.0, 60.0)) and not rig.draws_over(Rect2(40.0, head, 40.0, 60.0)),
			"and nothing of her to either side")
	rig.teleport_to(Vector2(100.0, 240.0))
	t.check(not rig.draws_over(Rect2(80.0, head - 20.0, 40.0, 20.5)), "put down lower, she is drawn lower at once")
	rig.free()

## **Walking out of a doorway, she is drawn over the house until no picture of her can be behind its wall.** The
## engine draws her between where she was as the last tick began and where she is, so she goes among the street's
## things, where the house sorts over whatever has its feet behind the wall's foot, on the first tick both are past
## the foot, and no earlier and no later. Put down past the wall outright, she is there at once.
func _test_she_comes_out_of_a_doorway_without_the_house_over_her(t: TestRunner) -> void:
	var doorway := Rect2(90.0, 150.0, 20.0, 50.0)
	var foot := doorway.end.y
	var inside := Vector2(100.0, doorway.position.y - 32.0)
	var in_the_street := Node2D.new()
	DrawLayer.draw_on(in_the_street, DrawLayer.Layer.ENTITIES)
	var rig := _rig(t)
	rig.come_from_behind(doorway, inside)
	rig.lead(Vector2.DOWN, Tuning.WALK_SPEED)
	var was := inside
	var now := inside
	var ticks := 0
	var straddled := 0
	var wrong: Array[String] = []
	while was.y <= foot + 10.0 and ticks < 300:
		await t.get_tree().physics_frame
		ticks += 1
		was = now
		now = rig.global_position
		var clear := was.y > foot and now.y > foot
		straddled += 1 if was.y <= foot and now.y > foot else 0
		if (rig.z_index == in_the_street.z_index) != clear:
			wrong.append("drawn from %.2f to %.2f in layer %d" % [was.y, now.y, rig.z_index])
	t.check(straddled == 1 and was.y > foot, "she walks across the foot of the wall, %d tick on both sides of it" % straddled)
	t.check(wrong.is_empty(),
			"she is in the street on exactly the ticks no picture of her is behind the wall (%s)" % [wrong])
	rig.release()
	rig.come_from_behind(doorway, inside)
	rig.reset_at(Vector2(100.0, foot + 20.0))
	t.check(rig.z_index == in_the_street.z_index, "put down past the wall, she is in the street at once")
	rig.free()
	in_the_street.free()

## **The game's hand on her gives her walls back whatever heading it led her by.** `lead()` puts her
## collision mask away so she can be walked through the map's boundary wall, and `release()` puts it
## back: a zero heading is a led standing still, not a way to be led without a release restoring
## the mask. Asked twice, the mask put back is the one she had, not the zero the first ask left.
func _test_a_walk_the_game_leads_her_on_always_gives_her_walls_back(t: TestRunner) -> void:
	for heading: Vector2 in [Vector2.UP, Vector2.ZERO]:
		var rig := _rig(t)
		rig.collision_mask = 5
		rig.lead(heading, Tuning.RUN_SPEED)
		rig.lead(heading, Tuning.RUN_SPEED)
		t.check(rig.collision_mask == 0, "led by %s, she walks through walls" % heading)
		rig.release()
		t.check(rig.collision_mask == 5, "released from %s, she has her walls back" % heading)
		rig.release()
		t.check(rig.collision_mask == 5, "and a second release changes nothing")
		rig.free()

func _rig(t: TestRunner, carrying := false) -> Stroller:
	var rig := Stroller.new()
	if carrying:
		rig.use_carrying_rig()
	rig.use_atlas(_library)
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	rig.add_child(camera)
	t.add_child(rig)
	return rig

## The authored picture as the live drawing path actually hands it over — the region of her
## family's baked page on the suite's library, which entering the tree has already acquired by
## the time `_rig(t)` returns.
func _through_the_atlas(path: String) -> Texture2D:
	return _library.region(StringName(path))

## Every picture she draws comes from a baked region rather than a texture of its own, and every
## one of her body views comes from the *same* page — which is the whole of what the atlas
## buys for the thing that is on screen every frame of every day. Nothing has to be collected by
## hand here any more: entering the tree's `AtlasLibrary.acquire()` is a synchronous page load
## rather than a task to pump.
##
## **Her body, the pram and the marks over her head are three pages, on purpose.** The two
## parents are a page each so a run never loads the one it cannot draw, the pram is the page they
## share, and the marks ride on the UI's, which is loaded before any city exists — see
## `Stroller.MOTHER_ATLAS`'s own doc and `tests/test_atlas_loading.gd`.
func _test_her_family_comes_from_its_baked_pages(t: TestRunner) -> void:
	for carrying: bool in [false, true]:
		var atlas: Texture2D = null
		var rig := _rig(t, carrying)
		for direction in 8 if carrying else 16:
			rig.reset_at(Vector2.ZERO, Vector2.from_angle(direction * PI / (4.0 if carrying else 8.0)))
			for gait: float in [0.0, 1.0, 1.8]:
				var texture := rig.pose(gait).parent_texture()
				t.check(texture is AtlasTexture,
						"%s direction %d at %s of her walk is drawn from the atlas"
						% ["carrying" if carrying else "pushing", direction, gait])
				if not texture is AtlasTexture:
					continue
				if atlas == null:
					atlas = (texture as AtlasTexture).atlas
				t.check((texture as AtlasTexture).atlas == atlas,
						"and from the same one every other view of her is on")
				var native := AtlasTable.baked().native_size(
						StringName(rig.pose(gait).parent_source))
				t.check(texture.get_size() == Vector2(native),
						"and it is exactly the size of the picture it stands in for")
		rig.free()
	var rig := _rig(t)
	var her_page := rig.pose(1.0).parent_texture().atlas
	var pram_atlas: Texture2D = null
	for direction in SixteenDirection.COUNT:
		rig.reset_at(Vector2.ZERO, _look(direction))
		var pram := rig.pose(1.0).pram_texture()
		t.check(pram is AtlasTexture, "the pram's direction %d view is a baked region" % direction)
		if not pram is AtlasTexture:
			continue
		if pram_atlas == null:
			pram_atlas = (pram as AtlasTexture).atlas
		t.check((pram as AtlasTexture).atlas == pram_atlas,
				"and direction %d is on the same page every other pram view is on" % direction)
		t.check((pram as AtlasTexture).atlas != her_page,
				"which is the page the two parents share, not the one her body is on")
	for mark: String in HeadIndicators.ALL:
		var packed := _library.region(StringName(mark))
		t.check(packed is AtlasTexture,
				"the head indicator %s is drawn from the UI's page" % mark.get_file())
		t.check(not (packed is AtlasTexture) or (packed as AtlasTexture).atlas != her_page,
				"which is its own texture, not the one her body is on")
	rig.free()

## The look that settles her on view `direction` of the sixteen she is pushed in, handed to `reset_at()`.
func _look(direction: int) -> Vector2:
	return Vector2.from_angle(direction * PI / 8.0)

## Physics frames the tree really runs, so her own `_physics_process()` is what answers.
func _frames(t: TestRunner, count: int) -> void:
	for _i in count:
		await t.get_tree().physics_frame

## Holds the movement keys for a heading, as a player holds them: each axis pressed with the
## strength of its component, all four let go for `Vector2.ZERO`.
func _steer(heading: Vector2) -> void:
	for key in KEYS:
		Input.action_release(key)
	if heading.x != 0.0:
		Input.action_press(&"move_right" if heading.x > 0.0 else &"move_left",
				minf(1.0, absf(heading.x)))
	if heading.y != 0.0:
		Input.action_press(&"move_down" if heading.y > 0.0 else &"move_up",
				minf(1.0, absf(heading.y)))

## Steers her to `degrees` and lets real frames carry the turn into the view she draws. She turns at
## `Stroller.FACING_TURN_SPEED`, a half turn in under seventeen frames, and a steered turn ends
## exactly on the heading.
func _face(t: TestRunner, rig: Stroller, degrees: float) -> void:
	_steer(Vector2.from_angle(deg_to_rad(degrees)))
	await _frames(t, 17)

func _test_all_sixteen_facings(t: TestRunner) -> void:
	var rig := _rig(t)
	for direction in SixteenDirection.COUNT:
		await _face(t, rig, direction * 22.5)
		t.check(rig.pose(1.0).view == direction, "facing %.1f degrees selects direction %d" % [direction * 22.5, direction])
	_steer(Vector2.ZERO)
	rig.free()

## Every way she can face is drawn from a picture of its own and the stroller's with it, none
## mirrored, and **the two are drawn facing the same way**: her hands are on the bar in the pictures of
## one way and in no other pair. Which picture a gait and a step come to is
## `tests/test_pushing_figure.gd`'s.
func _test_every_facing_draws_its_own_pictures(t: TestRunner) -> void:
	var rig := _rig(t)
	var hers: Dictionary = {}
	var prams: Dictionary = {}
	for direction in SixteenDirection.COUNT:
		rig.reset_at(Vector2.ZERO, _look(direction))
		var pose := rig.pose(1.0)
		hers[pose.parent_texture()] = true
		prams[pose.pram_texture()] = true
		var way := SixteenDirection.WAYS[direction]
		t.check(pose.parent_source == "illustrated/mother/walk_%s_0" % way
				and pose.pram_source == "illustrated/stroller/%s" % way,
				"direction %d draws her and the stroller facing %s (%s, %s)"
				% [direction, way, pose.parent_source, pose.pram_source])
	t.check(hers.size() == 16, "she has a picture for each of the sixteen ways (%d)" % hers.size())
	t.check(prams.size() == 16, "and so has the stroller (%d)" % prams.size())
	rig.free()

## Standing, walking and running are three sets of pictures, and her own speed says which: the walk
## all the way up to her walking speed, the run only while she runs, and the standing picture again
## once she has come to rest. **The step goes on with her**: walking and running, the ground she covers
## takes her through every picture of the gait, and the stroller's wheels through theirs.
func _test_she_stands_walks_and_runs_by_her_speed(t: TestRunner) -> void:
	var rig := _rig(t)
	rig.reset_at(Vector2.ZERO, Vector2.RIGHT)
	t.check(_drawn(rig).begins_with("illustrated/mother/stand_"), "put down, she stands (%s)" % _drawn(rig))
	_steer(Vector2.RIGHT)
	var never_ran := true
	var steps: Dictionary = {}
	var wheels: Dictionary = {}
	for _i in 100:
		await _frames(t, 1)
		wheels[rig.pose(1.0).pram_source] = true
		if _drawn(rig).begins_with("illustrated/mother/walk_"):
			steps[_drawn(rig)] = true
		never_ran = never_ran and not _drawn(rig).begins_with("illustrated/mother/run_")
	t.check(_drawn(rig).begins_with("illustrated/mother/walk_") and never_ran,
			"at her walking speed she walks, and no tick of it is drawn running (%s)" % _drawn(rig))
	t.check(steps.size() == PushingFigure.WALK_PICTURES,
			"and the ground takes her through every picture of the walk (%d)" % steps.size())
	t.check(wheels.size() == RollingWheels.PICTURES,
			"and rolls the stroller's wheels through all of theirs (%d)" % wheels.size())
	Input.action_press(&"run")
	steps.clear()
	for _i in 40:
		await _frames(t, 1)
		if _drawn(rig).begins_with("illustrated/mother/run_"):
			steps[_drawn(rig)] = true
	t.check(steps.size() == PushingFigure.RUN_PICTURES,
			"and running through every picture of the run (%d)" % steps.size())
	t.check(_drawn(rig).begins_with("illustrated/mother/run_"), "running, she runs (%s)" % _drawn(rig))
	Input.action_release(&"run")
	_steer(Vector2.ZERO)
	await _frames(t, 40)
	t.check(_drawn(rig).begins_with("illustrated/mother/stand_"), "stopped, she stands (%s)" % _drawn(rig))
	rig.free()

## **A walk reads as exactly no run whichever way she goes, and a run as one from its first tick.** At a
## slant her velocity's length is a rounded number that lands to either side of her walking speed, so
## she is steered all the way round, as a tap steers her, and asked in every direction, walking at
## her full walking speed and then running. What the baby makes of the answer is
## `tests/test_meters.gd`'s.
func _test_a_walk_is_no_run_in_any_direction(t: TestRunner) -> void:
	var rig := _rig(t)
	var turn := TAU / DIRECTIONS
	_steer(Vector2.RIGHT)
	await PhysicsTicks.pass_ticks_faster(t, 10, PhysicsTicks.FASTER)
	var slow: Array[int] = []
	var read_as_runs: Array[int] = []
	var drawn_running: Array[int] = []
	for i in DIRECTIONS:
		_steer(Vector2.from_angle(turn * i))
		await PhysicsTicks.pass_ticks_faster(t, 2, PhysicsTicks.FASTER)
		if not is_equal_approx(rig.current_speed(), Tuning.WALK_SPEED):
			slow.append(i)
		if rig.run_excess_ratio() != 0.0:
			read_as_runs.append(i)
		if not _drawn(rig).begins_with("illustrated/mother/walk_"):
			drawn_running.append(i)
	t.check(slow.is_empty(), "she walks at her full walking speed in every direction (not in %s)" % [slow])
	t.check(read_as_runs.is_empty(),
			"and in none of %d directions does the walk read as a run (it does in %s)"
			% [DIRECTIONS, read_as_runs])
	t.check(drawn_running.is_empty(), "nor is drawn as anything but a walk (%s)" % [drawn_running])
	Input.action_press(&"run")
	await PhysicsTicks.pass_ticks_faster(t, 1, PhysicsTicks.FASTER)
	t.check(rig.run_excess_ratio() > 0.0, "the first tick of a run reads as one")
	var no_runs: Array[int] = []
	for i in DIRECTIONS:
		_steer(Vector2.from_angle(turn * i))
		await PhysicsTicks.pass_ticks_faster(t, 2, PhysicsTicks.FASTER)
		if rig.run_excess_ratio() <= 0.0 or not _drawn(rig).begins_with("illustrated/mother/run_"):
			no_runs.append(i)
	t.check(no_runs.is_empty(), "and running reads and is drawn as a run in every direction (not in %s)"
			% [no_runs])
	Input.action_release(&"run")
	_steer(Vector2.ZERO)
	rig.free()

## **The running pictures are drawn on exactly the ticks that running costs**, setting off at a run and slowing
## from one: a speed only a little over a walk is a run in the meter and in the picture alike, and she is then
## drawn where she is, since only the walk is drawn on its picture's ground.
func _test_the_running_pictures_show_exactly_where_running_costs(t: TestRunner) -> void:
	var rig := _rig(t)
	rig.reset_at(Vector2.ZERO, Vector2.RIGHT)
	var ran := 0
	var walked := 0
	var slowest_run := INF
	var apart: Array[float] = []
	_steer(Vector2.RIGHT)
	for running: bool in [true, false, true, false]:
		if running:
			Input.action_press(&"run")
		else:
			Input.action_release(&"run")
		for _i in 10:
			await PhysicsTicks.pass_ticks_faster(t, 1, PhysicsTicks.FASTER)
			var costs := rig.run_excess_ratio() > 0.0
			var pose := rig.pose(rig.current_speed() / Tuning.WALK_SPEED)
			ran += 1 if costs else 0
			walked += 0 if costs else 1
			if costs:
				slowest_run = minf(slowest_run, rig.current_speed())
			if pose.parent_source.contains("/run_") != costs or (costs
					and pose.parent_foot != Vector2(0.0, PushingFigure.PARENT_BELOW_THE_GROUND)):
				apart.append(rig.current_speed())
	Input.action_release(&"run")
	_steer(Vector2.ZERO)
	t.check(ran > 0 and walked > 0 and slowest_run < Tuning.WALK_SPEED * 1.1,
			"she ran on %d ticks and walked on %d, her slowest run a little over a walk (%.1f px/s)"
			% [ran, walked, slowest_run])
	t.check(apart.is_empty(), "and the picture says so on every one of them (not at %s px/s)" % [apart])
	rig.free()

## The picture of her that is drawn at the speed she has now.
func _drawn(rig: Stroller) -> String:
	return rig.pose(rig.velocity.length() / Tuning.WALK_SPEED).parent_source

func _test_boundary_hysteresis(t: TestRunner) -> void:
	var rig := _rig(t)
	await _face(t, rig, 0.0)
	await _face(t, rig, 14.0)
	t.check(rig.pose(1.0).view == 0, "five degree hold keeps east just past the 11.25 degree boundary")
	await _face(t, rig, 18.0)
	t.check(rig.pose(1.0).view == 1, "east changes to the way beside it after the hysteresis margin")
	await _face(t, rig, 9.0)
	t.check(rig.pose(1.0).view == 1, "which holds while turning back inside the margin")
	await _face(t, rig, 4.0)
	t.check(rig.pose(1.0).view == 0, "and returns to east below the margin")
	_steer(Vector2.ZERO)
	rig.free()

func _test_reset_settles_direction(t: TestRunner) -> void:
	var rig := _rig(t)
	await _face(t, rig, 0.0)
	rig.reset_at(Vector2.ZERO)
	t.check(rig.pose(1.0).view == 4, "default reset look settles south")
	rig.reset_at(Vector2.ZERO, Vector2.LEFT)
	t.check(rig.pose(1.0).view == 8, "explicit reset look settles west")
	for look: Array in [[78.0, 3], [102.0, 5]]:
		var degrees: float = look[0]
		rig.reset_at(Vector2.ZERO)
		rig.reset_at(Vector2.ZERO, Vector2.from_angle(deg_to_rad(degrees)))
		t.check(rig.pose(1.0).view == look[1], "reset at %d degrees after south chooses the way beside it, not held" % degrees)
	_steer(Vector2.ZERO)
	rig.free()

func _test_wrap_boundary_holds(t: TestRunner) -> void:
	var rig := _rig(t)
	await _face(t, rig, 330.0)
	await _face(t, rig, 350.0)
	t.check(rig.pose(1.0).view == 15, "the last way holds through the zero degree wrap")
	await _face(t, rig, 355.0)
	t.check(rig.pose(1.0).view == 0, "east wins after crossing the wrapped boundary")
	_steer(Vector2.ZERO)
	rig.free()

## **A turn passes every way between, in its order**, by 45, 90 and 180 degrees and to either side, and the stroller's
## picture is the parent's own way in each: what she is drawn as goes one way on at a time.
func _test_a_turn_passes_every_way_between_in_order(t: TestRunner) -> void:
	var rig := _rig(t)
	for degrees: float in [45.0, 90.0, 180.0, -45.0, -90.0]:
		await _face(t, rig, 0.0)
		var shown: Array[int] = [rig.pose(1.0).view]
		var as_one := true
		_steer(Vector2.from_angle(deg_to_rad(degrees)))
		for _i in 20:
			await _frames(t, 1)
			var pose := rig.pose(1.0)
			var way := SixteenDirection.WAYS[pose.view]
			as_one = as_one and pose.parent_source.contains("_%s_" % way) \
					and pose.pram_source.get_slice("_", 0).get_file() == way
			if pose.view != shown[-1]:
				shown.append(pose.view)
		var in_order := shown.size() == int(absf(degrees) / 22.5) + 1
		var step := posmod(shown[1] - shown[0], 16) if shown.size() > 1 else 0
		in_order = in_order and (step == 1 or step == 15)
		for i in range(1, shown.size()):
			in_order = in_order and posmod(shown[i] - shown[i - 1], 16) == step
		t.check(in_order, "a turn by %d degrees shows each way between in order (%s)" % [degrees, shown])
		t.check(as_one, "and the stroller faces hers in every one of them")
	# Begun 12 degrees off the middle of a way, as a thumb may, a quarter turn passes a way by twice: the hold
	# keeps her in a way until she is 16.25 degrees off it, and a tick turns her by nearly 23.
	await _face(t, rig, 0.0)
	await _face(t, rig, 12.0)
	var held: Array[int] = [rig.pose(1.0).view]
	_steer(Vector2.from_angle(deg_to_rad(102.0)))
	for _i in 20:
		await _frames(t, 1)
		if rig.pose(1.0).view != held[-1]:
			held.append(rig.pose(1.0).view)
	t.check(held == [0, 2, 4], "a turn begun off a way's middle steps by 45 degrees (%s)" % [held])
	_steer(Vector2.ZERO)
	rig.free()

## **The bar stays in her hands through a turn**: at every tick of one the stroller stands at the place
## of the view that is drawn, never at one between two of them, since her hands are on the bar in the
## pictures of a view and nowhere else. Its art and its shadow ask the one `pram_draw_offset()`. And
## each of the two pictures is put down by the ground in it, the few rows over its lower edge, so that
## her shoes and its wheels stand on one ground. Both are drawn as far off her own ground as the other, to
## where the picture of her step belongs, and both shadows with them.
func _test_the_pram_stands_where_the_view_drawn_has_it_while_she_turns(t: TestRunner) -> void:
	var rig := _rig(t)
	rig.reset_at(Vector2.ZERO, Vector2.RIGHT)
	var seen: Dictionary = {}
	var together := true
	var furthest := 0.0
	for heading: float in [PI * 0.9, PI * 1.8, PI * 0.7]:
		_steer(Vector2.from_angle(heading))
		for _i in 20:
			await _frames(t, 1)
			var pose := rig.pose(1.0)
			var place := PushingFigure.stroller_place(pose.view)
			seen[pose.view] = true
			var off := pose.parent_foot - Vector2(0.0, PushingFigure.PARENT_BELOW_THE_GROUND)
			furthest = maxf(furthest, off.length())
			together = together and rig.pram_draw_offset() == place \
					and pose.pram_foot.is_equal_approx(
							off + place + Vector2(0.0, PushingFigure.STROLLER_BELOW_THE_GROUND))
			for shadow in _shadows_of(rig):
				together = together and shadow.position.is_equal_approx(off)
	t.check(together, "on every tick of a turn the stroller stands at the place of the view drawn from her, "
			+ "and both shadows under them")
	t.check(furthest > 0.0 and furthest <= PushingFigure.MOTHERS_WALK_CYCLE / PushingFigure.WALK_PICTURES * 0.5 + 0.001,
			"and she no further off her own ground than half a picture's (%.2f px)" % furthest)
	t.check(seen.size() >= 6, "and the turns went through %d views" % seen.size())
	_steer(Vector2.ZERO)
	rig.free()

## The factor her ticks are slowed by for `_test_walking_every_drawn_frame_is_on_the_pictures_own_ground()`,
## each still a tick's own length of the game, so that several frames are drawn in one.
const TICKS_APART := 4

## What each drawn frame shows of her, read after her own `_process()` by running later than she does.
class DrawnFrames extends Node:
	var rig: Stroller
	## Ticks passed, and where she was at the last two.
	var ticks := 0
	var previous := Vector2.ZERO
	var current := Vector2.ZERO
	## One entry a drawn frame: the tick it is drawn after, how far into the next one, where she is
	## drawn, how far off her own ground that is, the picture that shows and whether the shadows are there.
	var drawn_after: Array[int] = []
	var into: Array[float] = []
	var places: Array[Vector2] = []
	var offs: Array[Vector2] = []
	var pictures: Array[int] = []
	var only_walked := true
	var shadows_with_her := true

	func _init(of: Stroller) -> void:
		rig = of
		current = of.global_position
		process_priority = 1
		process_physics_priority = 1

	func _physics_process(_delta: float) -> void:
		ticks += 1
		previous = current
		current = rig.global_position

	func _process(_delta: float) -> void:
		if ticks < 2:
			return
		var fraction := Engine.get_physics_interpolation_fraction()
		var pose := rig.pose(rig.velocity.length() / Tuning.WALK_SPEED)
		var off := pose.parent_foot - Vector2(0.0, PushingFigure.PARENT_BELOW_THE_GROUND)
		drawn_after.append(ticks)
		into.append(fraction)
		places.append(previous.lerp(current, fraction) + off)
		offs.append(off)
		only_walked = only_walked and pose.parent_source.contains("/walk_")
		pictures.append(pose.parent_source.get_slice("_", pose.parent_source.get_slice_count("_") - 1).to_int())
		for child in rig.get_children():
			if child is GroundShadow:
				shadows_with_her = shadows_with_her and (child as GroundShadow).position.is_equal_approx(off)

## **A foot stays put in every frame that is drawn, and not only on the ticks**: the engine draws her
## between her last two ticks, and more than one picture of the walk goes by in a tick. Walking at her full
## speed, in every drawn frame the place she is drawn, between those two ticks and as far off it as her
## pose says, is the same place in the picture that shows: that picture's own ground, a picture's ground
## on from the one before. Both shadows are where she is. **One way is a slant on which the length of her
## velocity comes out a hair over her walking speed**, which is a walk like the others.
func _test_walking_every_drawn_frame_is_on_the_pictures_own_ground(t: TestRunner) -> void:
	var hair_over := _a_slant_a_hair_over_a_walk()
	var cases: Array[Array] = [[false, Vector2.RIGHT], [false, Vector2.ONE.normalized()],
			[false, hair_over], [true, Vector2.LEFT], [true, Vector2.UP]]
	for case: Array in cases:
		var father: bool = case[0]
		var way: Vector2 = case[1]
		var rig := Stroller.new()
		rig.draw_as_father(father)
		rig.use_atlas(_library)
		var camera := Camera2D.new()
		camera.name = "Camera2D"
		camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
		rig.add_child(camera)
		t.add_child(rig)
		rig.reset_at(Vector2.ZERO, way)
		_steer(way)
		await _frames(t, 12)
		var rate := Engine.physics_ticks_per_second
		var scale := Engine.time_scale
		var steps := Engine.max_physics_steps_per_frame
		Engine.physics_ticks_per_second = floori(rate / float(TICKS_APART))
		Engine.time_scale = scale * Engine.physics_ticks_per_second / rate
		Engine.max_physics_steps_per_frame = 1
		var frames := DrawnFrames.new(rig)
		t.add_child(frames)
		while frames.ticks < 6:
			await t.get_tree().process_frame
		Engine.physics_ticks_per_second = rate
		Engine.time_scale = scale
		Engine.max_physics_steps_per_frame = steps
		var who := "%s going %s" % ["the father" if father else "the mother", way]
		t.check(way != hair_over or rig.current_speed() > Tuning.WALK_SPEED,
				"%s: her speed is a hair over a walk" % who)
		t.check(frames.only_walked, "%s: only the walk's pictures show" % who)
		var cycle := PushingFigure.FATHERS_WALK_CYCLE if father else PushingFigure.MOTHERS_WALK_CYCLE
		var a_picture := cycle / PushingFigure.WALK_PICTURES
		var astray := 0.0
		var first := 0.0
		var within_a_tick := 0.0
		var earliest: Dictionary[int, float] = {}
		for i in frames.places.size():
			var on_the_picture := frames.places[i].dot(way) - frames.pictures[i] * a_picture
			if i == 0:
				first = on_the_picture
			astray = maxf(astray, absf(wrapf(on_the_picture - first, -cycle * 0.5, cycle * 0.5)))
			astray = maxf(astray, absf(frames.places[i].cross(way) - frames.places[0].cross(way)))
			var tick := frames.drawn_after[i]
			earliest[tick] = minf(earliest.get(tick, 1.0), frames.into[i])
			within_a_tick = maxf(within_a_tick, frames.into[i] - earliest[tick])
		t.check(within_a_tick > 0.4, "%s: frames are drawn well apart within one tick (%.2f of it)"
				% [who, within_a_tick])
		t.check(astray < 0.05, "%s: every one of %d drawn frames is on its picture's own ground (%.3f px off)"
				% [who, frames.places.size(), astray])
		t.check(frames.shadows_with_her, "%s: and both shadows are where she is drawn" % who)
		_steer(Vector2.ZERO)
		frames.free()
		rig.free()

## The first of `DIRECTIONS` ways a steady walk has a length over `Tuning.WALK_SPEED`, by its rounding.
func _a_slant_a_hair_over_a_walk() -> Vector2:
	for i in DIRECTIONS:
		var way := Vector2.from_angle(TAU / DIRECTIONS * i)
		if (way * Tuning.WALK_SPEED).length() > Tuning.WALK_SPEED:
			return way
	return Vector2.ZERO

## In the dark of the tunnel what is drawn over her on the warning layer goes dark, her thought with her own marks, and
## nothing else of hers does; a day begun again has it whole.
func _test_what_hangs_over_her_goes_dark_with_her(t: TestRunner) -> void:
	var scene: PackedScene = load("res://scenes/player/stroller.tscn")
	var rig: Stroller = scene.instantiate()
	t.add_child(rig)
	var thought := ThoughtBubble.new()
	rig.add_child(thought)
	var lit := func() -> Array: return rig.get_children().filter(func(child: Node) -> bool:
			return child is CanvasItem and (child as CanvasItem).self_modulate == Color.WHITE)
	var whole: int = (lit.call() as Array).size()
	rig.go_into_the_dark(0.5)
	t.check(thought.self_modulate.is_equal_approx(Color(0.5, 0.5, 0.5, 0.5)) and rig.self_modulate == Color.WHITE,
			"half way in her thought is half dark, and she is left to the dark that lies over her")
	t.check((lit.call() as Array).size() == whole - 2, "with it her own marks alone (%d of %d stay)"
			% [(lit.call() as Array).size(), whole])
	rig.go_into_the_dark(1.0)
	t.check(thought.self_modulate.a == 0.0, "and all the way in nothing of it is seen")
	rig.reset_at(Vector2.ZERO)
	t.check((lit.call() as Array).size() == whole, "put down for a day she has all of it again")
	rig.free()

## Her shadow and the pram's are children drawn on the shadow layer, and the pram's goes when the
## pram does: she carries the baby in her arms instead.
func _test_her_shadow_and_the_prams_are_drawn_on_the_shadow_layer(t: TestRunner) -> void:
	var scene: PackedScene = load("res://scenes/player/stroller.tscn")
	var rig: Stroller = scene.instantiate()
	t.add_child(rig)
	var shadows: Array[GroundShadow] = _shadows_of(rig)
	t.check(shadows.size() == 2, "she has two shadows, her own and the pram's (%d)" % shadows.size())
	var reference := Node2D.new()
	DrawLayer.draw_on(reference, DrawLayer.Layer.SHADOWS)
	for shadow in shadows:
		t.check(shadow.z_index == reference.z_index and shadow.visible,
				"%s is drawn on the shadow layer while she pushes the pram" % shadow.name)
	reference.free()
	rig.free()
	var carrying_rig: Stroller = scene.instantiate()
	carrying_rig.use_carrying_rig()
	t.add_child(carrying_rig)
	var visible_count := 0
	for shadow in _shadows_of(carrying_rig):
		visible_count += 1 if shadow.visible else 0
	t.check(visible_count == 1, "carrying the baby she casts her own shadow alone (%d)" % visible_count)
	carrying_rig.free()

## `--polygon-shadows` hands her the old way of drawing her shadow and the pram's: filled polygons
## inside her own drawing, with no shadow node of either on the shadow layer.
func _test_polygon_shadows_leave_her_no_shadow_node(t: TestRunner) -> void:
	var scene: PackedScene = load("res://scenes/player/stroller.tscn")
	var rig: Stroller = scene.instantiate()
	var library := AtlasLibrary.new()
	library.use_polygon_shadows(true)
	rig.use_atlas(library)
	t.add_child(rig)
	t.check(_shadows_of(rig).is_empty(), "drawn as polygons she has no shadow node, hers or the pram's")
	rig.free()

func _shadows_of(rig: Stroller) -> Array[GroundShadow]:
	var shadows: Array[GroundShadow] = []
	for child in rig.get_children():
		if child is GroundShadow:
			shadows.append(child)
	return shadows

## The pram's physical body and visible position are separate contracts. The body stays on the
## circumference of her own circle, unsquashed in the ground plane, while its art, shadow, cue and
## field follow the authored presentation offset. Checked at the wiring level, by
## choice: a wall collision is `test_bollards`' and `test_interior`'s business.
func _test_the_pram_has_its_own_trailing_body(t: TestRunner) -> void:
	var scene: PackedScene = load("res://scenes/player/stroller.tscn")
	var rig: Stroller = scene.instantiate()
	t.add_child(rig)

	var pram_collision := rig.get_node_or_null("PramCollisionShape2D") as CollisionShape2D
	t.check(pram_collision != null,
			"the real stroller scene carries a second collision shape for the pram")
	var circle := pram_collision.shape as CircleShape2D
	t.check(circle != null and is_equal_approx(circle.radius, Stroller.PRAM_BODY_RADIUS),
			("sized to PRAM_BODY_RADIUS, smaller than the 12px `_pram_shape` still draws the shadow "
			+ "with (%.1f in the scene, %.1f pinned)")
			% [circle.radius if circle else -1.0, Stroller.PRAM_BODY_RADIUS])
	t.check(not pram_collision.disabled, "and enabled while she is pushing the pram")

	# On the circumference of her own circle, whichever way she is facing, never at the pram's own
	# drawn distance. No input is pressed, so `_turn_toward()` never runs and her facing stays exactly
	# what `reset_at()` sets before each step.
	for facing: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT,
			Vector2(1.0, 1.0).normalized()]:
		rig.reset_at(rig.global_position, facing)
		await _frames(t, 2)
		var visible_offset: Vector2 = rig.pram_draw_offset()
		var expected: Vector2 = facing * Tuning.PLAYER_BODY_RADIUS
		t.check(pram_collision.position.is_equal_approx(expected),
				"the pram's own body sits PLAYER_BODY_RADIUS out along facing %s (%s, want %s)"
				% [facing, pram_collision.position, expected])
		t.close_to(pram_collision.position.length(), Tuning.PLAYER_BODY_RADIUS,
				"which is 14px from her own centre on every facing, not only the axes", 0.01)
		t.check(not pram_collision.position.is_equal_approx(visible_offset),
				"and changing the visible hand-to-handle placement does not move that body")
	rig.free()

	# Carrying her in arms rather than pushing the pram: there is no pram to collide with either.
	var carrying_rig: Stroller = scene.instantiate()
	carrying_rig.use_carrying_rig()
	t.add_child(carrying_rig)
	var carrying_collision := carrying_rig.get_node("PramCollisionShape2D") as CollisionShape2D
	t.check(carrying_collision.disabled, "and disabled for the carrying rig, which has no pram")
	carrying_rig.free()

## `view_centre_of()` answers the body's own position for a node with no camera, and for her where
## her current camera is drawing from, which the limits, the smoothing and the look-ahead move off
## her: a rig whose camera is current, limited to a rectangle and standing in its corner is seen
## from the camera's centre, not from her.
func _test_the_view_centre_is_her_camera_or_a_bodys_position(t: TestRunner) -> void:
	var body := Node2D.new()
	t.add_child(body)
	body.global_position = Vector2(500.0, 300.0)
	t.check(Stroller.view_centre_of(body) == body.global_position,
			"a body with no camera is viewed from where it stands")
	body.free()
	var rig := _rig(t)
	var camera := rig.get_node("Camera2D") as Camera2D
	camera.make_current()
	rig.set_camera_limits(Rect2(0.0, 0.0, 4000.0, 4000.0))
	rig.reset_at(Vector2(100.0, 100.0), Vector2.RIGHT)
	camera.reset_smoothing()
	camera.force_update_scroll()
	t.check(Stroller.view_centre_of(rig).distance_to(rig.global_position) > 100.0,
			"she is viewed from her current camera's centre, which the limits hold off her")
	rig.free()

## **Her camera leads her less up and down the screen than across it**, as the ground is squashed on that
## axis (`Stroller.OBLIQUE_Y`): standing and facing south, the look-ahead the camera settles on
## is the squash of the one it settles on facing east. The siting of what is placed out of her sight
## reads her view's reach with the same squash (`WalkSiting`), so a camera that led her the full
## distance both ways would show a thing the siting believed out of sight.
func _test_her_camera_leads_her_less_along_the_screens_up_down_axis(t: TestRunner) -> void:
	var rig := _rig(t)
	var camera := rig.get_node("Camera2D") as Camera2D
	camera.make_current()
	rig.reset_at(Vector2(2000.0, 2000.0), Vector2.RIGHT)
	_steer(Vector2.RIGHT)
	await PhysicsTicks.pass_ticks(t, LOOK_AHEAD_TICKS, Callable(), LOOK_AHEAD_SCALE)
	var across := camera.offset.x
	rig.reset_at(Vector2(2000.0, 2000.0), Vector2.DOWN)
	_steer(Vector2.DOWN)
	await PhysicsTicks.pass_ticks(t, LOOK_AHEAD_TICKS, Callable(), LOOK_AHEAD_SCALE)
	var down := camera.offset.y
	_steer(Vector2.ZERO)
	t.check(across > 0.0 and down > 0.0,
			"her camera leads her along the way she faces (%.1f across, %.1f down)" % [across, down])
	t.close_to(down, across * Stroller.OBLIQUE_Y,
			"and down the screen by the squash the ground has, not the full distance", 0.01)
	rig.free()

## **Something coming down the screen at her is whole in the picture as far off as something coming up
## at her**: a figure stands upward from its feet, so the camera leads her up the screen further than
## down by at least what the man with the dog stands above his feet, less what he draws below them.
func _test_her_camera_leads_her_further_up_by_a_figures_height(t: TestRunner) -> void:
	var box := EventFootprints.drawn_box_of(Shipped.rows().by_id("dog_walker"), true)
	var height := -box.position.y - box.end.y
	var rig := _rig(t)
	var camera := rig.get_node("Camera2D") as Camera2D
	camera.make_current()
	var lead := {}
	for way: Vector2 in [Vector2.UP, Vector2.DOWN]:
		rig.reset_at(Vector2(2000.0, 2000.0), way)
		_steer(way)
		await PhysicsTicks.pass_ticks(t, LOOK_AHEAD_TICKS, Callable(), LOOK_AHEAD_SCALE)
		lead[way] = camera.offset.dot(way)
		_steer(Vector2.ZERO)
	var further: float = float(lead[Vector2.UP]) - float(lead[Vector2.DOWN])
	t.check(height > 0.0 and further >= height - 0.1,
			"she is led %.1f px further up than down, a figure standing %.1f px" % [further, height])
	rig.free()

## **No turn takes a corner of her view past `Tuning.OUT_OF_SIGHT` from her**, the distance past which
## things are taken out of the world, with an explosion's shake on top and the lead grown to the longest a run
## may ask for. Turned aside from a walk up the screen, the lead across comes out while the further reach up is
## still going, which is where the view's far corner is furthest off.
func _test_her_view_stays_within_out_of_sight_as_she_turns_from_up(t: TestRunner) -> void:
	var rig := _rig(t)
	rig.use_lead_growth(Vector2(Tuning.CAMERA_LEAD_GROWS_ACROSS_MOST, Tuning.CAMERA_LEAD_GROWS_DOWN))
	var camera := rig.get_node("Camera2D") as Camera2D
	camera.make_current()
	rig.reset_at(Vector2(2000.0, 2000.0), Vector2.UP)
	var furthest: Array[float] = [0.0]
	var watch := func(_ran: int) -> void:
		var shaken := camera.offset.abs() + Vector2.ONE * Tuning.VIEW_SHAKE_PX
		furthest[0] = maxf(furthest[0], (shaken + Tuning.VIEW_HALF_EXTENT).length())
	for way: Vector2 in [Vector2.RIGHT, Vector2(1.0, -1.0).normalized(), Vector2.DOWN]:
		_steer(Vector2.UP)
		await PhysicsTicks.pass_ticks(t, LOOK_AHEAD_TICKS, Callable(), LOOK_AHEAD_SCALE)
		_steer(way)
		await PhysicsTicks.pass_ticks_faster(t, GROWN_TICKS, PhysicsTicks.FASTER, watch)
	_steer(Vector2.ZERO)
	t.check(furthest[0] > Tuning.VIEW_HALF_EXTENT.length() + Tuning.CAMERA_LEAD_GROWS_ACROSS_MOST * 0.5
			and furthest[0] < Tuning.OUT_OF_SIGHT,
			"her view's far corner gets %.1f px from her at most, shake and all, within %.1f" % [furthest[0],
			Tuning.OUT_OF_SIGHT])
	rig.free()

## **Her view leads her further the longer she walks one way, and a stop takes only that away**: whole at the
## reach she was handed, then back to the lead she has had from her first steps, which she keeps standing.
func _test_her_view_leads_further_as_she_goes_on_and_a_stop_takes_only_that(t: TestRunner) -> void:
	var rig := _rig(t)
	var reach := Vector2(80.0, 40.0)
	rig.use_lead_growth(reach)
	var camera := rig.get_node("Camera2D") as Camera2D
	camera.make_current()
	for way: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
		rig.reset_at(Vector2(2000.0, 2000.0), way)
		t.check(camera.offset == Vector2.ZERO, "put down, she stands in the middle of the view")
		var first_lead := Stroller.lead_for(way)
		_steer(way)
		await PhysicsTicks.pass_ticks_faster(t, GROWN_TICKS, PhysicsTicks.FASTER)
		var grown := camera.offset
		_steer(Vector2.ZERO)
		await PhysicsTicks.pass_ticks_faster(t, GROWN_TICKS, PhysicsTicks.FASTER)
		t.check(grown.distance_to(first_lead + way * reach) < 0.5,
				"walking %s her view comes to lead her by %v, %v of it grown" % [way, grown, grown - first_lead])
		t.check(camera.offset.distance_to(first_lead) < 0.5,
				"and once she has stood it leads her by %v, as from her first steps" % camera.offset)
	rig.free()

## **Led by the game, as out of her door, nothing grows in her view's lead however long it goes on**: with no step of
## her own yet it leads her by nothing at all.
func _test_her_view_leads_no_further_while_the_game_leads_her(t: TestRunner) -> void:
	var rig := _rig(t)
	rig.use_lead_growth(Vector2(80.0, 40.0))
	var camera := rig.get_node("Camera2D") as Camera2D
	camera.make_current()
	rig.reset_at(Vector2(2000.0, 2000.0), Vector2.DOWN)
	rig.lead(Vector2.DOWN, Tuning.WALK_SPEED)
	await PhysicsTicks.pass_ticks_faster(t, GROWN_TICKS, PhysicsTicks.FASTER)
	t.check(rig.global_position.y > 2100.0, "the game walks her on (%v)" % rig.global_position)
	t.check(camera.offset == Vector2.ZERO, "led, her view stays centred on her (%v)" % camera.offset)
	rig.release()
	rig.free()

## **Steered at a wall she does not get on, and her view leads her no further for it**; nor is she drawn off her place by
## the steps she takes against it.
func _test_her_view_leads_no_further_while_a_wall_stops_her(t: TestRunner) -> void:
	# The scene's own rig, which has the body a wall stops.
	var scene: PackedScene = load("res://scenes/player/stroller.tscn")
	var rig: Stroller = scene.instantiate()
	(rig.get_node("Baby") as Baby).use_bus(EventBus)
	t.add_child(rig)
	rig.use_lead_growth(Vector2(80.0, 40.0))
	var camera := rig.get_node("Camera2D") as Camera2D
	camera.make_current()
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(40.0, 400.0)
	shape.shape = box
	wall.add_child(shape)
	wall.collision_layer = rig.collision_mask
	t.add_child(wall)
	wall.global_position = Vector2(2070.0, 2000.0)
	rig.reset_at(Vector2(2000.0, 2000.0), Vector2.RIGHT)
	_steer(Vector2.RIGHT)
	await PhysicsTicks.pass_ticks_faster(t, GROWN_TICKS, PhysicsTicks.FASTER)
	var feet := {}
	for _tick in 6:
		await PhysicsTicks.pass_ticks(t, 1)
		feet[rig.pose(rig.current_speed() / Tuning.WALK_SPEED).parent_foot.x] = true
	t.check(rig.current_speed() > 0.9 * Tuning.WALK_SPEED and feet.keys() == [0.0],
			"her legs go on and she is drawn where she stands (%s)" % [feet.keys()])
	_steer(Vector2.ZERO)
	t.check(rig.global_position.x < 2050.0 and rig.global_position.x > 2000.0, "the wall stops her (%v)" % rig.global_position)
	t.check(camera.offset.distance_to(Stroller.lead_for(Vector2.RIGHT)) < 0.5,
			"steered at a wall her view leads her as from her first steps (%v)" % camera.offset)
	wall.free()
	rig.free()

## **The view stays centred on her while she stands at the start of a day**: put down facing south
## (`reset_at()`, as the day does from its third on), with nothing pressed, the camera's look-ahead
## is still nothing after the ticks it takes to settle, so nothing but her own step moves the view.
## Turning her on the spot (another look handed to `reset_at()`) leads nowhere either.
func _test_her_view_holds_still_on_her_while_she_stands_at_the_start_of_a_day(t: TestRunner) -> void:
	var rig := _rig(t)
	var camera := rig.get_node("Camera2D") as Camera2D
	camera.make_current()
	rig.reset_at(Vector2(2000.0, 2000.0), Vector2.DOWN)
	await PhysicsTicks.pass_ticks(t, LOOK_AHEAD_TICKS, Callable(), LOOK_AHEAD_SCALE)
	t.check(camera.offset == Vector2.ZERO,
			"she stands facing south and the view stays centred on her (offset %s)" % camera.offset)
	rig.reset_at(Vector2(2000.0, 2000.0), Vector2.RIGHT)
	await PhysicsTicks.pass_ticks(t, LOOK_AHEAD_TICKS, Callable(), LOOK_AHEAD_SCALE)
	t.check(camera.offset == Vector2.ZERO,
			"and put down facing another way it stays centred (offset %s)" % camera.offset)
	rig.free()

## **Pressing into a wall turns her and does not move her, so it is no first step**: stood against a
## wall that blocks her, with the right key held, the view stays centred on her.
func _test_pressing_into_a_wall_is_not_a_first_step(t: TestRunner) -> void:
	var scene: PackedScene = load("res://scenes/player/stroller.tscn")
	var rig: Stroller = scene.instantiate()
	(rig.get_node("Baby") as Baby).use_bus(EventBus)
	t.add_child(rig)
	var camera := rig.get_node("Camera2D") as Camera2D
	camera.make_current()
	var wall := StaticBody2D.new()
	wall.name = "Wall"
	wall.collision_layer = rig.collision_mask
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(100.0, 400.0)
	shape.shape = box
	wall.add_child(shape)
	t.add_child(wall)
	var at := Vector2(2000.0, 2000.0)
	# Her front, the pram's body on her circle's edge, touches the wall's face.
	var face := at.x + Tuning.PLAYER_BODY_RADIUS + Stroller.PRAM_BODY_RADIUS + 0.02
	wall.global_position = Vector2(face + 50.0, at.y)
	rig.reset_at(at, Vector2.RIGHT)
	_steer(Vector2.RIGHT)
	await PhysicsTicks.pass_ticks(t, LOOK_AHEAD_TICKS, Callable(), LOOK_AHEAD_SCALE)
	_steer(Vector2.ZERO)
	t.check(rig.global_position.distance_to(at) < 0.1,
			"she is held against the wall and has not moved (%s)" % rig.global_position)
	t.check(camera.offset == Vector2.ZERO,
			"and the view stays centred on her (offset %s)" % camera.offset)
	wall.free()
	rig.free()

## **A step the game leads her brings no look-ahead** (her walk out of her door): she is moved and the view
## stays centred on her, both while she is led and after she is given back, until a step of her own.
func _test_a_step_the_game_leads_her_is_no_first_step(t: TestRunner) -> void:
	var scene: PackedScene = load("res://scenes/player/stroller.tscn")
	var rig: Stroller = scene.instantiate()
	(rig.get_node("Baby") as Baby).use_bus(EventBus)
	t.add_child(rig)
	var camera := rig.get_node("Camera2D") as Camera2D
	camera.make_current()
	var at := Vector2(2000.0, 2000.0)
	rig.reset_at(at, Vector2.RIGHT)
	rig.lead(Vector2.RIGHT, Tuning.WALK_SPEED)
	await PhysicsTicks.pass_ticks(t, LOOK_AHEAD_TICKS, Callable(), LOOK_AHEAD_SCALE)
	t.check(rig.global_position.x > at.x + 10.0, "the game has led her on (%s)" % rig.global_position)
	t.check(camera.offset == Vector2.ZERO, "and the view stays centred on her (offset %s)" % camera.offset)
	rig.release()
	await PhysicsTicks.pass_ticks(t, 2)
	t.check(camera.offset == Vector2.ZERO, "given back, it still does (offset %s)" % camera.offset)
	rig.free()

## **Out of one of the escape's doors she stands until its picture is there, and the stick held through it takes
## her on from then** (`Stroller.come_out_of_a_door()`): nothing moves her in the dark, and she need not press again.
func _test_she_sets_off_from_a_door_once_its_picture_is_there(t: TestRunner) -> void:
	const BLACK := 0.35
	var rig := _rig(t)
	var at := Vector2(2000.0, 2000.0)
	var dark := PhysicsTicks.ticks_for(BLACK)
	_steer(Vector2.RIGHT)
	rig.come_out_of_a_door(at, Vector2.UP, BLACK)
	await PhysicsTicks.pass_ticks(t, dark)
	t.check(rig.global_position == at, "with the stick held she is where the door put her down while it is dark (%s)"
			% rig.global_position)
	await PhysicsTicks.pass_ticks(t, 3)
	t.check(rig.global_position.x > at.x + 1.0, "and walks on the same press once it is not (%s)" % rig.global_position)
	_steer(Vector2.ZERO)
	rig.come_out_of_a_door(at, Vector2.UP, BLACK)
	await PhysicsTicks.pass_ticks(t, dark + 3)
	t.check(rig.global_position == at, "with nothing pressed she goes on standing (%s)" % rig.global_position)
	rig.free()

## `Tuning.PLAYER_BODY_RADIUS` is a copy of a number authored in the player's scene, and the rule
## that a lethal thing can still be reached (`tests/test_events_solid.gd`) is arithmetic on it. A
## copy nothing checks is a lie waiting to happen.
func _test_the_pram_is_the_size_the_rules_think_it_is(t: TestRunner) -> void:
	var scene: PackedScene = load("res://scenes/player/stroller.tscn")
	var stroller: Node = scene.instantiate()
	var shape := (stroller.get_node("CollisionShape2D") as CollisionShape2D).shape as CircleShape2D
	t.check(shape != null and is_equal_approx(shape.radius, Tuning.PLAYER_BODY_RADIUS),
			"the pram's own body is PLAYER_BODY_RADIUS (%.1f in the scene, %.1f in Tuning)"
			% [shape.radius if shape else -1.0, Tuning.PLAYER_BODY_RADIUS])
	stroller.free()
