extends "res://tests/resistance_rig.gd"
## The resistance subquest's step table, touch-completion, the director's seeded dawn draws, a perform step expiring, and a finished task shown by the world: the package, the yeller leaving, the sabotage.
##
## Four cases build a real city, each in a run of its own (`_build_city_in_a_new_run()`), and set on
## that run what the day it asks about needs; none reads what another left. Each has a reason.
## Placement being the same every time and the guard standing two-thirds through the mark's real
## alley are about where the director puts things in the alleys the generator draws, and a map drawn
## for the case would only restate the alley the case chose. The dawn draws ignoring where the last
## attempt left her plan each day through the real manager before the director draws, so the
## guarantee spans the dawn's plan, the city's siting and the director's draw. The sabotage ends in
## the real manager silencing every mast once she walks out of range of the station, which the
## blackout the city watches for sets off.
##
## The other cases of the director's steps stand on the least (`_build_the_least_in_a_new_run()`):
## the cached generated map of a seed, a run of its own, `FakeEventManager` for the day's events and a
## bare `WorldContext` for the contact to stand in, with no city and no day planned. The events the
## director spawns there are real ones, made by the fake's `spawn_extra()`; what the fake answers in
## place of the real manager is the manager's to test: the instances standing in
## `tests/test_event_manager.gd`, ending one in `tests/test_halo.gd`, and rigging her route's bag
## in `tests/test_walk_siting_spec.gd` (the manager's answer, `[]` for a rig that started no day,
## and the rigging itself) and `tests/test_route_bag.gd` (the director's `rig_her_route()`).

const RecordingSceneryDrawer := preload("res://tests/recording_scenery_drawer.gd")
## How many physics frames an untouched mark is given to reach its faintest: five seconds, longer
## than one whole rise and fall of its strength (PI seconds).
const FAINTEST_WITHIN_FRAMES := 300

func run(t: TestRunner) -> void:
	_test_step_table(t)
	_test_day_eights_mark_is_about_as_long_as_the_shortest_other_mark(t)
	_test_a_rigged_bag_is_two_or_three_and_the_mast_is_never_laid_just_ahead(t)
	_test_step_selection(t)
	_test_the_finale_needs_the_legwork(t)
	await _test_touching_completes_a_pickup(t)
	await _test_walking_away_leaves_it_untouched(t)
	await _test_a_mark_touched_at_its_faintest_stands_at_full_strength(t)
	_test_the_chalk_mark_pictures_are_baked_on_decoration(t)
	_test_plain_pose_on_a_mark_step(t)
	_test_pointing_pose_on_a_perform_step(t)
	await _test_a_perform_contact_rides_on_its_instance(t)
	await _test_the_notes_handover_completes_at_his_inner_radius_not_reach(t)
	_test_a_perform_contact_sees_its_rider_finish(t)
	await _test_touching_a_tasks_body_from_any_side_completes_it(t)
	_test_touching_the_mark_activates_the_same_days_task(t)
	_test_the_dawn_asks_for_the_ground_of_the_row_the_touch_rigs(t)
	_test_placement_is_deterministic(t)
	_test_the_retry_meets_the_same_mark_in_the_same_alley(t)
	_test_the_dawn_draws_ignore_where_the_last_attempt_left_her(t)
	_test_the_guard_is_seeded(t)
	_test_a_perform_step_expires_when_its_rider_is_gone(t)
	_test_a_timed_step_expires(t)
	_test_completing_the_package_makes_the_pram_heavier(t)
	_test_starting_a_day_resets_the_package_flag(t)
	_test_completing_the_yeller_step_sends_only_its_rider_away(t)
	_test_a_lost_day_still_offers_the_mark_and_then_the_yeller_on_retry(t)
	await _test_the_sabotage_silences_the_city(t)
	_free_the_least()
	_free_city()

func _test_step_table(t: TestRunner) -> void:
	var steps := ResistanceSteps.all()
	# Not `size() == 15`: `ResistanceSteps._build()` is a literal array, so a count of it is that
	# array restated and adding a task would mean editing both in lockstep. The guard here is only
	# that there is something to check, which is what stops the sweep below passing vacuously.
	t.check(not steps.is_empty(), "there is a step table to check")

	var previous_index := 0
	var previous_day := 0
	var available_performs := 0
	for step in steps:
		t.check(step.index == previous_index + 1, "step indices run consecutively from 1")
		t.check(step.day >= previous_day, "steps unlock in calendar order")
		t.check(step.placement.size() > 0 or ResistanceSteps.sits_on_a_bare_point(step),
				"step %d knows where it goes" % step.index)
		if step.is_pickup:
			t.check(not step.grants_progress, "a pickup does not grant progress")
			t.check(step.task_event_id == "", "a pickup sits on a tile, not a rider")
			# A task is one day: the entry right after a pickup is the perform it unlocks, on
			# the same day, which is what lets `ResistanceDirector._on_contact_completed()`
			# activate it by `step.index + 1` alone.
			var perform := ResistanceSteps.by_index(step.index + 1)
			t.check(perform != null and not perform.is_pickup and perform.day == step.day,
					"step %d's mark unlocks a perform step on the same day" % step.index)
		elif not step.needs_goal:
			t.check(step.task_event_id != "" or ResistanceSteps.sits_on_a_bare_point(step),
					"perform step %d names what it rides on or how it finds its own place"
					% step.index)
			available_performs += 1

		previous_index = step.index
		previous_day = step.day

	t.check(available_performs > Tuning.RESISTANCE_GOAL,
			"there are more built perform steps than the goal needs, so one task can be missed")
	t.check(steps[steps.size() - 1].needs_goal, "the finale is the last step")
	t.check(steps[steps.size() - 1].day == Tuning.RUN_LENGTH_DAYS, "and it is on the last day")

## **Every rigged bag is 2 or 3 marbles** (inbox #586 in olive-hedgehog: "each olive badger rigged
## bag should be 2 or 3"), and **day 11's mast is never laid just ahead of her**: it is laid past the
## streaming band, since laying it just ahead moves where a mast stands with no word asking for it.
func _test_a_rigged_bag_is_two_or_three_and_the_mast_is_never_laid_just_ahead(t: TestRunner) -> void:
	var rigging := 0
	for step in ResistanceSteps.all():
		if step.is_pickup or step.rigs_within <= 0:
			continue
		rigging += 1
		t.check(step.rigs_within >= 2 and step.rigs_within <= 3,
				"day %d's rigged bag holds 2 or 3 marbles (%d)" % [step.day, step.rigs_within])
		if step.target_kind == ResistanceSteps.TargetKind.MAST:
			t.check(not step.lays_its_rigged_row_just_ahead(),
					"day %d's mast is not laid just ahead of her" % step.day)
	t.check(rigging > 0, "there are rigging steps to check")

## rosy-raven, "day 8's task text is short" — *"yeah, day 8th hint needs to be fixed. it's too
## long"* (olive-koala, statement 3; the same 79-character line
## `docs/todo/2026-09-09-M100/day-8s-mark-line-runs-off.md` already found running off the HUD's
## own teaching line, which does not wrap). A relationship rather than a literal, since the exact
## wording is not the player's: about as long as day 6's own mark, the item's own reference for
## "short", one sentence, and still saying where the thing is and where to take it.
func _test_day_eights_mark_is_about_as_long_as_the_shortest_other_mark(t: TestRunner) -> void:
	var day6 := ResistanceSteps.by_index(1).brief
	var day8 := ResistanceSteps.by_index(5).brief
	t.check(day8.length() <= day6.length() * 1.5,
			"day 8's mark (%d chars, %s) is about as long as day 6's (%d chars)"
			% [day8.length(), day8, day6.length()])
	t.check("burnt building" in day8, "and it still says where to take it")
	t.check("stroller" in day8, "and where what she takes is")
	t.check(day8.count(".") == 1 and day8.ends_with("."), "in one sentence")

func _test_step_selection(t: TestRunner) -> void:
	var none: Array[int] = []
	t.check(ResistanceSteps.for_day(1, none, none, false) == null,
			"nothing is on offer before the resistance exists")

	var first := ResistanceSteps.for_day(6, none, none, false)
	t.check(first != null and first.index == 1 and first.is_pickup,
			"day 6 offers the first chalk mark")

	# The perform half is never offered at dawn — only `_on_contact_completed()` activates it,
	# the same day the mark that unlocks it is touched — so `for_day()` says nothing about it
	# even once the mark is done.
	var done: Array[int] = [1]
	t.check(ResistanceSteps.for_day(6, done, none, false) == null,
			"day 6's mark done leaves nothing further for for_day() to offer that day")

	var second := ResistanceSteps.for_day(7, done, none, false)
	t.check(second != null and second.index == 3 and second.is_pickup,
			"day 7 offers its own mark")

	# A day's own mark, once failed, is gone for the rest of the run the same way a completed
	# one is — `for_day()` treats the two alike, since either way the day has nothing further
	# to offer.
	var failed: Array[int] = [3]
	t.check(ResistanceSteps.for_day(7, done, failed, false) == null,
			"a failed mark is never offered again")
	var later := ResistanceSteps.for_day(8, done, failed, false)
	t.check(later != null and later.index == 5, "but the run carries on to the next task's mark")

func _test_the_finale_needs_the_legwork(t: TestRunner) -> void:
	var done: Array[int] = []
	for step in ResistanceSteps.all():
		if not step.needs_goal:
			done.append(step.index)
	var none: Array[int] = []
	t.check(ResistanceSteps.for_day(Tuning.RUN_LENGTH_DAYS, done, none, false) == null,
			"the finale is not offered to a player who has not earned it")
	var finale := ResistanceSteps.for_day(Tuning.RUN_LENGTH_DAYS, done, none, true)
	t.check(finale != null and finale.needs_goal, "and is offered to one who has")

func _teardown_contact() -> void:
	_contact.free()
	_player.free()

func _test_touching_completes_a_pickup(t: TestRunner) -> void:
	_build_pickup(t, 1)
	var completed: Array[int] = []
	_contact.completed.connect(func(index: int) -> void: completed.append(index))

	t.check(not _contact.is_finished(), "not done before she arrives")
	await _step_a_frame(t)
	t.check(_contact.is_finished(), "touching it completes it, instantly — there is no hold")
	t.check(completed == [1], "and reports which step it was, once")
	_teardown_contact()

func _test_walking_away_leaves_it_untouched(t: TestRunner) -> void:
	_build_pickup(t, 1)
	_player.global_position = Vector2(500.0, 0.0)
	await _step_a_frame(t)
	t.check(not _contact.is_finished(), "out of reach, nothing happens")
	_teardown_contact()

## **A touched mark stands at full strength, whenever she touches it**: an untouched one rises and
## falls between half and full, and "how do I know I stepped on the chalk" (PLAYTEST-50) is answered
## by the touched picture, so it may not keep the faint strength of that moment. She waits beside the
## mark until it is drawn near its faintest, real frames passing, and steps onto it then.
func _test_a_mark_touched_at_its_faintest_stands_at_full_strength(t: TestRunner) -> void:
	var recorder := RecordingSceneryDrawer.new()
	_build_pickup(t, 1, recorder)
	_player.global_position = Vector2(500.0, 0.0)
	var strength := 1.0
	for frame in FAINTEST_WITHIN_FRAMES:
		await _step_a_frame(t)
		strength = _strength_drawn(recorder)
		if strength < 0.55:
			break
	t.check(strength < 0.55 and not _contact.is_finished(),
			"the untouched mark is drawn near its faintest (%.2f)" % strength)
	_player.global_position = Vector2.ZERO
	for frame in 3:
		await _step_a_frame(t)
	var shown := recorder.shown_on(_contact)
	var picture: AtlasTexture = shown[0].texture if shown.size() == 1 else null
	t.check(_contact.is_finished() and picture != null
			and picture.region == Rect2(AtlasTable.baked().region_rect(ContactPoint.MARK_TOUCHED)),
			"touched then, it shows the touched picture alone")
	t.check(is_equal_approx(_strength_drawn(recorder), 1.0),
			"at full strength (%.2f)" % _strength_drawn(recorder))
	_teardown_contact()

## The strength `_contact`'s mark was last drawn at; full before its first draw.
func _strength_drawn(recorder: RecordingSceneryDrawer) -> float:
	var shown := recorder.shown_on(_contact)
	if shown.is_empty():
		return 1.0
	var tint: Color = shown[0].tint
	return tint.a

## `ContactPoint._draw_chalk()` reads `MARK` untouched and `MARK_TOUCHED` once done
## (`is_finished()`) from the baked `decoration` group — a headless draw pass makes no pixels (the **verify** skill), so this is the same
## region-table check `tests/test_atlas_leaf_consumers.gd` runs for every other consumer that
## switched from code or a loaded texture to an `AtlasLibrary` region: a name the bake never wrote
## would otherwise sit silent until somebody looked at a screenshot.
func _test_the_chalk_mark_pictures_are_baked_on_decoration(t: TestRunner) -> void:
	for name: StringName in [ContactPoint.MARK, ContactPoint.MARK_TOUCHED]:
		t.check(AtlasTable.baked().has_region(name), "%s is a baked region" % name)
		t.check(AtlasTable.baked().group_of(name) == ContactPoint.ATLAS_GROUP,
				"%s is on the '%s' group" % [name, ContactPoint.ATLAS_GROUP])

## The shared plumbing every task needs: a contact that rides on a live event rather than sitting
## on a bare tile, and follows it if it moves. The rider is a `FakeEvent`: the contact asks it
## where it is and whether her touch is inside its core, and that is all this checks.
func _test_a_perform_contact_rides_on_its_instance(t: TestRunner) -> void:
	_player = Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	_player.add_child(camera)
	t.add_child(_player)
	_player.set_physics_process(false)

	var rider := FakeEvent.new()
	rider.position = Vector2(300.0, 0.0)

	var contact := ContactPoint.new()
	contact.ride(ResistanceSteps.by_index(2), rider, Vector2.ZERO)
	contact.use_player(_player)
	t.add_child(contact)

	_player.global_position = Vector2.ZERO
	await _step_a_frame(t)
	t.check(contact.global_position.is_equal_approx(Vector2(300.0, 0.0)),
			"the contact stands where the rider stands")
	t.check(not rider.core_asked.is_empty() and not contact.is_finished(),
			"out of reach of where the rider is now, which it asked of the rider")

	# The rider moves; the contact follows it rather than staying where it started. She stays put
	# at the origin, and index 2's `completes_at_inner_radius` (M205) asks the rider whether she is
	# in its core: the fake answers yes, so the contact completes on that first tick.
	rider.position = Vector2.ZERO
	rider.core_reached = true
	await _step_a_frame(t)
	t.check(contact.global_position.is_equal_approx(Vector2.ZERO),
			"the contact follows the rider to where it has gone")
	t.check(contact.is_finished(), "and completes once the rider answers that she is in its core")

	contact.free()
	rider.free()
	_player.free()

## M205, "the note costs, and the ordinary day" -- fails before the fix: the old code completed
## the instant `ContactPoint.REACH` (36px) was reached, which sits inside a rider's 45px
## inner radius, so a note handed over on the way past landed only the last few pixels of his
## full-strength field before he left. A fork proposed fixing that with a dwell -- standing
## inside inner radius for a couple of seconds before it completes -- and the player rejected
## it outright: "the player should stand for 2.5s? no way. the moment the player touches the
## inner circle it counts as delivered." So this pins the simpler fix instead: day 6's note
## completes on the very first tick the rider says she is within his inner radius, even short
## of `REACH`, while an ordinary step at the identical distance does not complete at all, and
## a rider saying she is outside his inner radius does not complete it either. The rider is a
## `FakeEvent`; the radius is the row's own (45px for the man shouting).
func _test_the_notes_handover_completes_at_his_inner_radius_not_reach(t: TestRunner) -> void:
	var player := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	player.add_child(camera)
	t.add_child(player)
	player.set_physics_process(false)

	var inner_radius := Shipped.rows().by_id("homeless_yeller").core_within()
	var rider := FakeEvent.new()

	var step := ResistanceSteps.by_index(2)
	t.check(step.completes_at_inner_radius, "day 6's note is the one step this applies to")
	t.check(ContactPoint.REACH < inner_radius,
			"the case this test distinguishes -- REACH sits inside inner_radius -- or the checks " +
			"below prove nothing")

	# Between REACH (36px) and inner radius (45px): outside the ordinary REACH check, but inside
	# the wider circle the note actually uses, which the rider answers as inside.
	var between := (ContactPoint.REACH + inner_radius) * 0.5
	player.global_position = Vector2.RIGHT * between
	rider.core_reached = true

	var note_contact := ContactPoint.new()
	note_contact.ride(step, rider, Vector2.ZERO)
	note_contact.use_player(player)
	t.add_child(note_contact)
	await _step_a_frame(t)
	t.check(note_contact.is_finished(),
			"one tick inside inner_radius completes it, even though REACH alone would not have")
	t.check(rider.core_asked.has(player.global_position),
			"which it asked of the rider, from where she stands")
	note_contact.free()

	# The identical distance, on an ordinary step that never sets `completes_at_inner_radius`:
	# REACH is what it checks, and this distance sits outside it.
	var ordinary_step := ResistanceSteps.Step.new()
	t.check(not ordinary_step.completes_at_inner_radius,
			"a bare Step defaults to the ordinary REACH check")
	var ordinary_contact := ContactPoint.new()
	ordinary_contact.ride(ordinary_step, rider, Vector2.ZERO)
	ordinary_contact.use_player(player)
	t.add_child(ordinary_contact)
	await _step_a_frame(t)
	t.check(not ordinary_contact.is_finished(),
			"the same distance does not complete an ordinary step's REACH check")
	ordinary_contact.free()

	# The rider answers that she is outside his inner radius: the note is not delivered either.
	rider.core_reached = false
	player.global_position = Vector2.RIGHT * (inner_radius + 5.0)
	var outside_contact := ContactPoint.new()
	outside_contact.ride(step, rider, Vector2.ZERO)
	outside_contact.use_player(player)
	t.add_child(outside_contact)
	await _step_a_frame(t)
	t.check(not outside_contact.is_finished(), "outside inner_radius, the note is not delivered either")
	outside_contact.free()

	rider.free()
	player.free()

func _test_a_perform_contact_sees_its_rider_finish(t: TestRunner) -> void:
	var rider := FakeEvent.new()

	var contact := ContactPoint.new()
	contact.ride(_perform_on(13), rider, Vector2(90.0, 0.0))
	t.add_child(contact)
	contact.set_physics_process(false)

	t.check(contact.rider_alive(), "the rider starts alive")
	# Its end, what a finished event answers (`EventInstance.is_gone()`).
	rider.gone = true
	t.check(not contact.rider_alive(), "and rider_alive() sees it end")

	contact.free()
	rider.free()

## feathery-marmot, "touching the van completes the task" — *"the arrow correctly points to the van
## but touching the van doesn't solve the task"* (minty-hedgehog, statement 3). The contact rides
## the van and a roadblock, here at an offset to the east of the body, which a touch of a body does
## not read — `ContactPoint.touches_the_body()` measures from the body's own centre — and she walks
## up to the body from sixteen bearings until she is pressed against it, her edge a pixel off its
## outline, found from the row's own `GroundShape` along the instance's own axis: every bearing
## completes the task. A touch counted only within `ContactPoint.REACH` of one point beside the body
## would leave pressing against its far side completing nothing. Standing halfway between the touch
## circle without her body radius (its furthest reach plus `ContactPoint.REACH`) and the one with it
## completes the task too, so a touch circle that leaves her body radius out fails here; the ring
## lies outside the body on every bearing, so she can stand on it. And standing two
## pixels past `ContactPoint.REACH` beyond the farthest she can be stopped from its centre (its
## furthest reach and her own body), on any side, completes nothing. The rider is a `FakeEvent`
## standing at the origin, its outline and reach those of the row's.
func _test_touching_a_tasks_body_from_any_side_completes_it(t: TestRunner) -> void:
	for id: String in ["delivery_van", "roadblock"]:
		var step := _perform_on(7 if id == "delivery_van" else 13)
		var row := Shipped.rows().by_id(id)
		var instance := FakeEvent.new()
		instance.shape = row.ground_shape()
		instance.solid_extent = row.solid_reach()
		var player := _rig_player(t, Vector2.ZERO)
		var shape := instance.ground_shape()
		var axis := instance.solid_axis()
		var offset := Vector2.RIGHT * (instance.solid_reach() + Tuning.PLAYER_BODY_RADIUS
				+ ContactPoint.REACH * 0.5)
		var pressed_done := 0
		var between_done := 0
		var far_done := 0
		var bearings := 16
		var without_radius := instance.solid_reach() + ContactPoint.REACH
		var with_radius := without_radius + Tuning.PLAYER_BODY_RADIUS
		var between := (without_radius + with_radius) * 0.5
		t.check(without_radius < between and between < with_radius,
				"%s: the between ring lies strictly between the touch circles without and with her body radius"
				% id)
		for i in bearings:
			var bearing := Vector2.RIGHT.rotated(TAU * float(i) / float(bearings))
			# Out along the bearing until her centre is a pixel past being stopped by the body.
			var pressed := 0.0
			while shape.distance_to_spine((bearing * pressed).rotated(-axis.angle())) \
					- shape.rounding_radius() < Tuning.PLAYER_BODY_RADIUS + 1.0:
				pressed += 0.5
			var far := instance.solid_reach() + Tuning.PLAYER_BODY_RADIUS \
					+ ContactPoint.REACH + 2.0
			t.check(pressed < between,
					"%s: bearing %d: the between ring lies out past where the body stops her" % [id, i])
			for r: float in [pressed, between, far]:
				var contact := ContactPoint.new()
				contact.ride(step, instance, offset)
				contact.use_player(player)
				player.global_position = bearing * r
				t.add_child(contact)
				await _step_a_frame(t)
				if contact.is_finished() and r == pressed:
					pressed_done += 1
				elif contact.is_finished() and r == between:
					between_done += 1
				elif contact.is_finished():
					far_done += 1
				contact.free()
		t.check(pressed_done == bearings,
				"%s: pressed against its body from any side completes the task (%d of %d bearings)"
				% [id, pressed_done, bearings])
		t.check(between_done == bearings,
				"%s: between the touch circles with and without her body radius completes the task (%d of %d bearings)"
				% [id, between_done, bearings])
		t.check(far_done == 0,
				"%s: and a step more than a reach off its body completes nothing (%d of %d bearings)"
				% [id, far_done, bearings])
		player.free()
		instance.free()

## "Deterministic from the run seed and the day" (`ResistanceDirector`'s class doc) holds on a
## retry too: `main.gd` starts the resistance before it resets her, so at dawn her position and the
## camera are still the previous attempt's. Each day is started twice on the same city — once with
## her at the doorstep and nothing on screen, once with her standing on the first attempt's own
## contact, where a lost day often leaves her, and everything on screen — and the dawn guard, and
## the task that reading the mark then places with her at the same spot both times, come out the
## same. Day 9's door stands unguarded behind a mark's own guard; day 13's roadblock is the one task
## with a guard of its own; day 14's front door is the one task offered at dawn, and stands
## unguarded, since its trap comes to her once she has handed the key over.
func _test_the_dawn_draws_ignore_where_the_last_attempt_left_her(t: TestRunner) -> void:
	var run := _build_city_in_a_new_run(t)
	run.resistance().set_progress(Tuning.RESISTANCE_GOAL)
	for day: int in [9, 13, Tuning.RUN_LENGTH_DAYS]:
		var first := _attempt_the_day(t, day, _city.map().doorstep_world_position(), false)
		var retry := _attempt_the_day(t, day, first[0], true)
		var dawn_guarded: bool = day != Tuning.RUN_LENGTH_DAYS
		t.check(first[0] != Vector2.INF and (first[1] != Vector2.INF) == dawn_guarded,
				"day %d: the contact is placed, %s (%s, %s)" % [day,
				"and its guard" if dawn_guarded else "with no guard", first[0], first[1]])
		if day == 13:
			t.check(first.size() == 4 and first[2] != Vector2.INF and first[3] != Vector2.INF,
					"day 13: the roadblock and its own guard are placed once the mark is read")
		elif day == 9:
			t.check(first.size() == 4 and first[2] != Vector2.INF and first[3] == Vector2.INF,
					"day 9: the door is placed once the mark is read, with no guard of its own")
		for i in first.size():
			t.check(first[i].distance_to(retry[i]) < 0.5 or first[i] == retry[i],
					"day %d: draw %d comes out the same wherever the last attempt left her (%s, %s)"
					% [day, i, first[i], retry[i]])

## One attempt at `day` for the test above, with her standing at `her` and both of the director's
## views (the day's, which the siting and `ResistanceDirector.set_sight()` both read) answering `seen` for every point when the
## day starts: `[contact, its guard]` at dawn, then on a mark's day
## `[task contact, task guard]` once she reads it from the mark's own spot with nothing on screen.
## `Vector2.INF` for a guard that was not placed. A guard is the one of his row the step put in the
## street (`_new_one()`): the mark's (`EventCatalogue.mark_guard()`) or a task's
## (`EventCatalogue.task_guard()`).
func _attempt_the_day(t: TestRunner, day: int, her: Vector2, seen: bool) -> Array[Vector2]:
	var run: RunState = _run
	GivenRun.completed_steps(run, _completed_through(2 * (day - 6)) \
			if day < Tuning.RUN_LENGTH_DAYS else _all_but_the_finale())
	# A lost day gives back what the attempt recorded (`RunCalendar.begin_day()`), the alley it read
	# its mark in included.
	GivenRun.alley_tiles(run, [])
	var state := run.attempt_spend().block_arcs()
	state.reset()
	state.begin_day(_city.map().plans_by_block(), day)
	_city.start_day(state, day, _rng(day, "closures"))
	RunCity.events(_city).start_day(DaySpec.for_day(day), _rng(day, "events"), [], _city.map().doorstep_world_position())
	var player := _rig_player(t, her)
	var director := _director(t)
	director.use_player(player)
	_look_at(Rect2(-1.0e6, -1.0e6, 2.0e6, 2.0e6) if seen else Rect2())
	director.set_sight(RunCity.events(_city).visible_view())
	var mark_guard := Shipped.rows().mark_guard().id()
	var task_guard := Shipped.rows().task_guard().id()
	var marks_before := _live(mark_guard)
	var tasks_before := _live(task_guard)
	director.start_day(day, _rng(day, "resistance"), 300.0)
	var step := director.current_step()
	var drawn: Array[Vector2] = [director.contact_position()]
	var guard := _new_one(mark_guard, marks_before) if step and step.is_pickup \
			else _new_one(task_guard, tasks_before)
	drawn.append(guard.global_position if guard else Vector2.INF)
	if step and step.is_pickup:
		player.global_position = director.contact_position()
		_look_at(Rect2())
		var tasks_at_the_read := _live(task_guard)
		_read_the_mark(director)
		drawn.append(director.contact_position())
		var its_guard := _new_one(task_guard, tasks_at_the_read)
		drawn.append(its_guard.global_position if its_guard else Vector2.INF)
	player.free()
	director.free()
	return drawn

## The whole design rests on the run being learnable: the alley that was safe on day 9 has
## to be safe on day 9 every time you replay that run — and the same is true of a perform
## step's own placement.
func _test_placement_is_deterministic(t: TestRunner) -> void:
	_build_city_in_a_new_run(t)
	var first := _director(t)
	first.start_day(6, _rng(6, "resistance"), 300.0)
	var where := first.contact_position()
	t.check(where != Vector2.INF, "day 6 puts a mark somewhere")
	t.check(_city.map().tile_type_at_world(where) == GameEnums.TileType.ALLEY,
			"and the chalk mark is in an alley")

	var second := _director(t)
	second.start_day(6, _rng(6, "resistance"), 300.0)
	t.close_to(second.contact_position().distance_to(where), 0.0,
			"and it is in the same alley every time", 0.01)

	first.free()
	second.free()

## A task is one day: touching the mark activates the perform it unlocks in the same
## `start_day()`'s own RNG and guard state, without waiting for a `start_day()` that would not
## come until tomorrow.
func _test_touching_the_mark_activates_the_same_days_task(t: TestRunner) -> void:
	_build_the_least_in_a_new_run(t)
	var director := _director_on_the_least(t)
	director.start_day(6, _rng(6, "resistance"), 300.0)
	t.check(director.current_step() != null and director.current_step().index == 1,
			"day 6 starts on the mark")
	_read_the_mark(director)
	t.check(director.current_step() != null and director.current_step().index == 2,
			"touching it activates the yeller perform the same day")
	t.check(director.contact_position() != Vector2.INF,
			"and it rides on a live instance rather than a bare tile")
	director.free()

## **The dawn asks ahead for the ground of the row the mark's touch rigs onto her route**
## (`EventManager.prepare_her_route_for()`): the man shouting for day 6's task, the loudspeaker mast
## for day 11's whatever its row, and nothing for a day whose task rigs nothing (day 8's burnt
## building). What the ask is made for is the director's; that the ask warms what the touch reads is
## the events' (the man shouting's and the van's rigged copy asks the catalogue row's question, the
## mast's does not, so day 11's touch still scans).
func _test_the_dawn_asks_for_the_ground_of_the_row_the_touch_rigs(t: TestRunner) -> void:
	_build_the_least_in_a_new_run(t)
	var director := _director_on_the_least(t)
	director.start_day(6, _rng(6, "resistance"), 300.0)
	var yeller: Array[Array] = [["homeless_yeller"]]
	t.check(_least_events.prepared_routes == yeller,
			"day 6's dawn asks for the man shouting's ground (%s)" % [_least_events.prepared_routes])
	director.start_day(11, _rng(11, "resistance"), 300.0)
	var mast: Array[Array] = [["homeless_yeller"], [Shipped.rows().mast().id()]]
	t.check(_least_events.prepared_routes == mast,
			"day 11's dawn asks for the mast's (%s)" % [_least_events.prepared_routes])
	director.start_day(8, _rng(8, "resistance"), 300.0)
	t.check(_least_events.prepared_routes == mast,
			"day 8's task rigs nothing, so the dawn asks for nothing (%s)" % [_least_events.prepared_routes])
	director.free()

## The half a test of the run alone cannot see: that the *director* re-offers what the restored
## state says is untouched, in the place the day first put it. Its placement is drawn from
## `run.calendar().day_rng(day, "resistance")`, so a retry of the same day with the same run seed and an
## untouched step is the same alley — the mark is not merely on offer again, it is where she
## already knows to look.
func _test_the_retry_meets_the_same_mark_in_the_same_alley(t: TestRunner) -> void:
	var run := _build_the_least_in_a_new_run(t)
	run.header().set_day(6)

	run.calendar().begin_day()
	var first := _director_on_the_least(t)
	first.start_day(run.header().day(), run.calendar().day_rng(run.header().day(), "resistance"), 300.0)
	var step := first.current_step()
	t.check(step != null and step.is_pickup, "day 6 puts the first chalk mark on offer")
	var where := first.contact_position()
	t.check(where != Vector2.INF, "and the rig knows where it is")
	run.complete_resistance_step(step.index, step.grants_progress)
	run.calendar().finish_day(GameEnums.DayResult.LOST_CRYING)

	run.calendar().begin_day()
	var retry := _director_on_the_least(t)
	retry.start_day(run.header().day(), run.calendar().day_rng(run.header().day(), "resistance"), 300.0)
	t.check(retry.current_step() != null and retry.current_step().index == step.index,
			"the retry is offered the same step the lost attempt was")
	t.close_to(retry.contact_position().distance_to(where), 0.0,
			"in the same alley, from the same seed", 0.01)

	first.free()
	retry.free()

## *Always guarded* has to mean a survivable placement, not a guaranteed lost day: a robber
## stands at least 62px (26 + `ContactPoint.REACH`) from every mark, in the mark's own alley —
## within 96px of where the map's alley puts him, two-thirds through it or
## at a courtyard's inner end — and the distance is the same every time this day is replayed. On a
## city of its own with no day started, so every guard is a dawn guard.
func _test_the_guard_is_seeded(t: TestRunner) -> void:
	var run := _build_city_in_a_new_run(t)
	_seen_guard_distances = []
	var before := _director(t)
	before.start_day(1, _rng(1, "resistance"), 300.0)
	t.check(before.current_step() == null, "nothing is offered before day 6")
	before.free()

	var robbery := Shipped.rows().by_id("alley_robbery")
	var min_distance: float = robbery.core_within() + ContactPoint.REACH

	for day: int in [6, 7, 8, 9]:
		GivenRun.completed_steps(run, _completed_through(2 * (day - 6)))
		var director := _director(t)
		# The robber this day's mark set, not a proximity search over the street: this loop never
		# retires a day's guard before the next iteration spawns another, so a search by distance
		# alone can pick up an earlier day's stale robber instead of the one this day's trap set.
		# The one that was not in the street before this day started is his.
		var guards_before := _live(robbery.id())
		director.start_day(day, _rng(day, "resistance"), 300.0)
		var at := director.contact_position()
		var guard := _new_one(robbery.id(), guards_before)
		t.check(guard != null and is_instance_valid(guard), "day %d's mark is guarded" % day)
		var distance := guard.global_position.distance_to(at) if guard else -1.0
		if guard:
			t.check(distance >= min_distance - 0.5,
					"day %d's guard stands at least 62px from the mark" % day)
			var spot := _guard_spot_of(_city.map(), at)
			t.check(spot == Vector2.INF or guard.global_position.distance_to(spot) <= ResistanceDirector.FAR_END_REACH_IN + 0.5,
					"day %d's guard stands two-thirds through the mark's alley, or at its courtyard's inner end" % day)
			_seen_guard_distances.append(distance)
		director.free()

		var replay := _director(t)
		var replays_before := _live(robbery.id())
		replay.start_day(day, _rng(day, "resistance"), 300.0)
		var replay_guard := _new_one(robbery.id(), replays_before)
		if guard and replay_guard and is_instance_valid(replay_guard):
			t.close_to(replay_guard.global_position.distance_to(replay.contact_position()),
					distance, "day %d's guard distance replays the same way" % day, 0.5)
		replay.free()

	# Not "the distance differs from day to day": a mark stands at its alley's mouth and its guard
	# two-thirds through the alley ("Mouth only"; "Two-thirds wins"), so every one-block alley puts
	# him the same distance from the mark by design. What is checked is that each day placed one.
	t.check(_seen_guard_distances.size() >= 2,
			"the guard was placed on more than one day (%d)" % _seen_guard_distances.size())

var _seen_guard_distances: Array[float] = []

# Playtest 19 finding 6, in the player's own words: "if it was placed but never on screen it
# should count as not placed and be placed on the next alley the player comes close to."

func _test_a_perform_step_expires_when_its_rider_is_gone(t: TestRunner) -> void:
	var run := _build_the_least_in_a_new_run(t)
	var director := _director_on_the_least_on_the_yeller_perform(t)
	t.check(director.current_step() != null and director.current_step().index == 2,
			"the yeller perform is active")
	var rider := director.rider()
	t.check(rider != null, "the perform step rides on a live instance")

	_least_events.retire(rider)
	director.tick(0.1)
	t.check(director.current_step() == null, "and it is gone once the rider is")
	t.check(2 in run.resistance().failed_steps(), "recorded as failed for the run")
	director.free()

## No task built this slice carries a deadline — the two that do, warning the neighbor and
## silencing a mast, wait on a later slice (`ResistanceSteps._build()`'s own comment says why) —
## so the director is handed a calendar of its own (`ResistanceDirector.use_steps()`): day 6's
## mark, and behind it a task built for the test alone, riding on a man shouting like day 6's,
## that must be done by half the day. The mark is read, the task goes on offer, and the day's own
## ticks (`tick()`) run its deadline out, to prove the mechanism a later slice's tasks will use
## still works.
func _test_a_timed_step_expires(t: TestRunner) -> void:
	var run := _build_the_least_in_a_new_run(t)
	var mark := ResistanceSteps.by_index(1)
	var timed := ResistanceSteps.Step.new()
	timed.index = mark.index + 1
	timed.day = mark.day
	timed.title = "A timed step, for this test alone"
	timed.task_event_id = "homeless_yeller"
	timed.placement = ResistanceSteps.by_index(2).placement
	timed.deadline_fraction = 0.5
	var calendar: Array[ResistanceSteps.Step] = [mark, timed]

	var director := _director_on_the_least(t)
	director.use_steps(calendar)
	director.start_day(timed.day, _rng(timed.day, "resistance"), 100.0)
	_read_the_mark(director)

	director.tick(100.0 * timed.deadline_fraction * 0.5)
	t.check(director.current_step() == timed, "on offer before the deadline")
	t.check(timed.index not in run.resistance().failed_steps(), "nothing has failed yet")

	director.tick(100.0 * timed.deadline_fraction)
	t.check(director.current_step() == null, "past the deadline it is gone")
	t.check(timed.index in run.resistance().failed_steps(), "and recorded as failed for the run")
	director.free()

## Step 4's cost is deferred and total rather than local: picking the package up does not cost the
## street it happened on, it makes every street after it dearer for the rest of the day. Day 7's
## mark is read and the van's task it unlocks is done, the package handed over, and the run says she
## carries it; what the carried package does to the ground's decay is the city's
## (`tests/test_city_world.gd`).
func _test_completing_the_package_makes_the_pram_heavier(t: TestRunner) -> void:
	var run := _build_the_least_in_a_new_run(t)
	t.check(not run.resistance().is_carrying_package(), "she carries nothing at the start")
	var director := _director_on_the_least(t)
	director.start_day(7, _rng(7, "resistance"), 300.0)
	_read_the_mark(director)
	director.contact().complete_now()
	t.check(run.resistance().is_carrying_package(), "picking up the package sets the flag")
	director.free()

func _test_starting_a_day_resets_the_package_flag(t: TestRunner) -> void:
	var run := _build_the_least_in_a_new_run(t)
	run.resistance().pick_up_package()
	var director := _director_on_the_least(t)
	director.start_day(1, _rng(1, "resistance"), 300.0)
	t.check(not run.resistance().is_carrying_package(),
			"a fresh attempt at a day has not picked it up yet")
	director.free()

# A finished task is shown by the world and never by text: the man shouting she actually reached
# stops shouting and walks off screen, the same departure `EventInstance._be_done()` gives any
# finished event. `EventInstance.leave_for_a_completed_task()` is the wrapper the director calls.

## The nearest open tile centre to `near` (within twelve tiles), or the home's position when none is.
func _open_ground_near(near: Vector2) -> Vector2:
	var start := _least_map.world_to_tile(near)
	for radius in 12:
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				var tile := start + Vector2i(dx, dy)
				if _least_map.is_walkable(tile):
					return _least_map.tile_to_world(tile)
	return _least_map.home_world_position()

## The look-alike she never reached is a second live `homeless_yeller`, spawned directly rather
## than waiting for the scheduler to place one, so the test does not depend on the seed placing a
## second one that day. It stands on the open tile nearest 600px east of the rider, never inside
## a building: a source deep in a building is shut out by the wall even at its own position
## (`CityMap.wall_between()`), and nothing the city places ever stands there.
## Split into two moments (M205, "he keeps shouting for a bit"): the instant the note changes
## hands, and once `ResistanceDirector.NOTE_HANDOVER_LINGER_SECONDS` has actually elapsed. He does
## not leave the first moment — he stays and keeps shouting, still charging her, until the second.
func _test_completing_the_yeller_step_sends_only_its_rider_away(t: TestRunner) -> void:
	_build_the_least_in_a_new_run(t)
	var director := _director_on_the_least_on_the_yeller_perform(t)
	t.check(director.current_step() != null and director.current_step().index == 2,
			"the yeller perform is active")
	var rider := director.rider()
	t.check(rider != null and not rider.is_on_its_way_out(), "the seeded rider is shouting, not leaving")

	var decoy := _least_events.spawn_extra(Shipped.rows().by_id("homeless_yeller"),
			_open_ground_near(rider.global_position + Vector2(600.0, 0.0)))
	t.check(_least_map.is_walkable(_least_map.world_to_tile(decoy.global_position))
			and decoy.global_position.distance_to(rider.global_position) > 400.0,
			"the look-alike stands on open ground, well away from the one she reached")

	director.contact().complete_now()

	t.check(not rider.is_on_its_way_out(),
			"the one she reached keeps shouting the instant the note is handed over")
	t.check(rider.source().contribution_at(rider.global_position) > 0.0,
			"and still charges her, since he has not started leaving yet")
	t.check(not decoy.is_on_its_way_out() and decoy.source().contribution_at(decoy.global_position) > 0.0,
			"a look-alike she never reached is left exactly alone, still shouting")

	director.tick(ResistanceDirector.NOTE_HANDOVER_LINGER_SECONDS - STEP)
	t.check(not rider.is_on_its_way_out(),
			"and still hasn't, a frame short of the full linger")

	director.tick(2.0 * STEP)
	t.check(rider.is_on_its_way_out(),
			"and stops shouting and leaves once he has lingered that long")
	t.close_to(rider.source().contribution_at(rider.global_position), 0.0,
			"and contributes nothing to the meter the same frame", 0.001)
	t.check(not decoy.is_on_its_way_out(), "a look-alike she never reached is still left exactly alone")
	t.check(decoy.source().contribution_at(decoy.global_position) > 0.0,
			"still shouting, still emitting")

	director.free()

## "A task is only complete if it is done on the day that won" — the run's `calendar.finish_day()` gives
## a lost day's resistance work back, and the retry starts at the mark again, not straight at the
## task: a task is one day, so there is no dawn shortcut into the middle of it the way the old
## two-beat design had.
func _test_a_lost_day_still_offers_the_mark_and_then_the_yeller_on_retry(t: TestRunner) -> void:
	var run := _build_the_least_in_a_new_run(t)
	run.header().use_seed(SEED)
	run.header().set_day(6)
	run.header().set_nerves(Tuning.STARTING_NERVES)
	run.calendar().begin_day()

	var attempt := _director_on_the_least(t)
	attempt.start_day(6, _rng(6, "resistance"), 300.0)
	t.check(attempt.current_step() != null and attempt.current_step().index == 1,
			"the first attempt starts at the mark")
	_read_the_mark(attempt)
	t.check(attempt.current_step() != null and attempt.current_step().index == 2,
			"touching it activates the yeller perform the same day")
	var rider := attempt.rider()
	attempt.contact().complete_now()
	t.check(rider != null and not rider.is_on_its_way_out(),
			"completing it keeps him shouting first, not sent away yet")
	attempt.tick(ResistanceDirector.NOTE_HANDOVER_LINGER_SECONDS + STEP)
	t.check(rider != null and rider.is_on_its_way_out(),
			"and sends him away once he has lingered that long")
	attempt.free()

	t.check(run.calendar().finish_day(GameEnums.DayResult.LOST_CRYING),
			"losing the day continues the run")
	t.check(1 not in run.resistance().completed_steps()
			and 2 not in run.resistance().completed_steps(),
			"and gives both halves of the day's task back")
	t.check(run.header().day() == 6, "and the retry is the same day")

	var retry := _director_on_the_least(t)
	retry.start_day(6, _rng(6, "resistance"), 300.0)
	t.check(retry.current_step() != null and retry.current_step().index == 1,
			"the retry starts at the mark again, not straight at the task")
	_read_the_mark(retry)
	t.check(retry.rider() != null and retry.rider() != rider,
			"and once touched again it rides a fresh rider, not the one that already walked off")
	t.check(not retry.rider().is_on_its_way_out(), "and it is shouting, not leaving")
	retry.free()

## The sabotage is what puts the city's power out, and the masts go with it. Not at the door she
## touched: the hand-over takes minutes, so every mast is still speaking until the blackout, which
## comes once she is far enough from the station (`Blackout`) — and then the field each one has been
## holding near itself since day 5 goes with it, `EventManager.silence_all_masts()`: a mast has an
## edge like any other row's, so what stops is everywhere a mast actually stands, not the whole map.
func _test_the_sabotage_silences_the_city(t: TestRunner) -> void:
	var run := _build_city_in_a_new_run(t)
	GivenRun.completed_steps(run, _completed_through(8))
	run.resistance().set_progress(Tuning.RESISTANCE_GOAL)
	t.check(run.sabotage_available(), "the finale is on offer")

	# A live mast, the way day 5 onwards leaves one — planned for real, at one of
	# `MastSites.compute()`'s own sites, rather than a `spawn_extra` stand-in: the blackout the
	# city watches for silences the masts of the day's real plans.
	var site := MastSites.compute(Shipped.rows(), _city.map())[0]
	# The real day order, `City.start_day()` first: it is what holds today's region plan and
	# closures, which the walk is planned and the day's reach (`DayReach`) worked out over, and
	# without it the station's front door — and everything else outside the home's region — is
	# measured against a day the game never starts.
	var state := CityState.new()
	state.begin_day(_city.map().plans_by_block(), Tuning.RUN_LENGTH_DAYS)
	_city.start_day(state, Tuning.RUN_LENGTH_DAYS, _rng(Tuning.RUN_LENGTH_DAYS, "closures"))
	RunCity.events(_city).stream_within(INF)
	RunCity.events(_city).start_day(DaySpec.for_day(Tuning.RUN_LENGTH_DAYS),
			_rng(Tuning.RUN_LENGTH_DAYS, "events"), [], site.foot())
	var mast_plan: EventPlan = null
	for plan in RunCity.events(_city).plans():
		if plan.mast_id() == site.id() and plan.row_id() == "loudspeaker":
			mast_plan = plan
	t.check(mast_plan != null and mast_plan.is_in_the_world(),
			"the mast at her focus is live from the day it was started")
	var mast := RunCity.events(_city).event_of(mast_plan)
	for i in int(round((mast.telegraphs_for() + 0.2) / STEP)):
		mast.step(STEP)
	var nearby := site.foot() + Vector2(50.0, 0.0)
	t.check(mast.source().contribution_at(nearby) > 0.0,
			"the mast reaches its own nearby sidewalk while it is on")

	var quiet: Array[bool] = []
	var handler := func() -> void: quiet.append(true)
	EventBus.city_went_quiet.connect(handler)

	var director := _director(t)
	director.start_day(Tuning.RUN_LENGTH_DAYS,
			_rng(Tuning.RUN_LENGTH_DAYS, "resistance"), 300.0)
	var finale := director.current_step()
	t.check(finale != null, "the last night has a contact")
	t.check(finale != null and finale.needs_goal, "and it is the finale's own")
	var door := _city.map().power_station_door_position()
	var apart := _city.map().world_to_tile(director.contact_position()) - _city.map().world_to_tile(door)
	t.check(absi(apart.x) + absi(apart.y) <= 1,
			"the contact stands on the pavement in front of the power station's front door, its tile or the next (%s and %s)"
			% [director.contact_position(), door])
	t.check(director.red_arrow_target() == director.contact_position(),
			"and the red arrow points at it")
	if finale:
		director.contact().complete_now()

	t.check(run.resistance().sabotage_went_through(), "completing it does the sabotage")
	t.check(quiet.is_empty() and not mast.is_silenced(),
			"and the masts are still speaking at the door: they stop with the power")
	var lot := _city.map().tile_rect_to_world(Lattices.game().blocks_rect(
			_city.map().power_station_blocks()))
	# She walks far enough from the station, a physics tick or two (the blackout watches her there).
	var she := _rig_player(t, Vector2(lot.get_center().x, lot.end.y + Blackout.BLACKOUT_DISTANCE + 8.0))
	await PhysicsTicks.pass_ticks(t, 2)
	she.free()
	t.check(quiet.size() == 1, "far enough away, the city goes quiet, once")
	t.check(mast.is_silenced(), "the mast is marked silenced")
	t.close_to(mast.source().contribution_at(nearby), 0.0,
			"the mast contributes nothing afterwards")

	EventBus.city_went_quiet.disconnect(handler)
	director.free()

# Day 8's burnt shell (`TargetKind.SCAR`), day 9's crossing (`TargetKind.DOOR`) and day 12's
# swing (`TargetKind.PARK_SWING`) each find their own place rather than riding a freshly spawned
# `EventInstance` the way an ordinary perform step does.

## *(2026-09-11, the player: "the mark is findable now -- I don't think we need pointing for
## that.")* A pickup gives the protests' pointing hand-in (`EventManager.use_protest_target()`) nothing to hand back.
func _test_plain_pose_on_a_mark_step(t: TestRunner) -> void:
	_build_the_least_in_a_new_run(t)
	var director := _director_on_the_least(t)
	director.start_day(6, _rng(6, "resistance"), 300.0)
	var step := director.current_step()
	t.check(step != null and step.is_pickup, "day 6 offers the first chalk mark")
	t.check(_least_events.world.surroundings().where_protests_point() == Vector2.INF,
			"a mark step gives a protester nothing to point at")
	t.check(EventPictures.protester_texture(Vector2.ZERO, _least_events.world.surroundings().where_protests_point())
			== EventPictures.PROTESTER,
			"...so a protester anywhere in the city draws the plain rank")
	director.free()

## *(2026-09-11, the player: "but the other tasks are not as easy and need pointing.")* A perform
## step activates the protester's objective the moment the mark it belongs to is touched rather
## than waiting for a `start_day()` that does not come until tomorrow. Before the first arrow field
## settles, that objective is the contact `_begin_step()` already placed.
func _test_pointing_pose_on_a_perform_step(t: TestRunner) -> void:
	_build_the_least_in_a_new_run(t)
	var director := _director_on_the_least(t)
	director.start_day(6, _rng(6, "resistance"), 300.0)
	director.contact().complete_now()
	var step := director.current_step()
	t.check(step != null and not step.is_pickup, "the yeller perform is active")

	var objective: Vector2 = _least_events.world.surroundings().where_protests_point()
	t.check(objective != Vector2.INF, "a perform step gives a protester somewhere to point")
	t.check(objective == director.contact_position(),
			"before its first arrow choice, it is the step's own contact")

	var texture := EventPictures.protester_texture(objective + Vector2(0.0, 300.0), objective)
	t.check(texture != EventPictures.PROTESTER,
			"a protester standing away from the objective points rather than standing plain")
	director.free()
