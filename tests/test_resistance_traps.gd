extends "res://tests/resistance_rig.gd"
## The task riding on a look-alike, the guarded targets and the handover traps: a robber or guard set on her from off screen, announced before he can catch her.
##
## **A real event is built here, and its look is made round a copy of what it answers.** The
## subject is the arrival as the game makes it (the trap the resistance director sets), so no
## hand-set fake could state what it answers.
## What a look would draw of it is asked of a look round `FakeEvent.answering_as()`, a snapshot of
## those answers. The copy leaves out a spread's points, the barrier post, the stance
## `stand_as()` hands a look and the view sector a look carries from frame to frame, none of
## which the drawn rectangle or the caret reads. A question the looks start asking must be copied
## by `answering_as()` or the arrival is under-measured; `tests/test_fake_event.gd` fails until
## it is.
##
## **A real city, for a stated reason**: the guarded targets are the director's picks over a
## day's real streets and events; what is checked about the live events they set on her is the
## arrival's as the game makes it. The two cases of the contact following her between look-alikes
## (`_test_the_contact_rides_onto_the_first_look_alike_she_reaches` and
## `_test_the_step_completes_on_the_look_alike_she_hands_it_to`) are not covered by it: what they
## check is which man shouting the director's contact rides, so they stand on the least
## (`_build_the_least_in_a_new_run()`: a cached map, `FakeEventManager` and no city), the men
## real ones made by the fake's `spawn_extra()`, on open ground with no body on it.

## Every test builds its city in a run of its own (`_build_city_in_a_new_run()`): a run with no
## step done, no alley used and no scar, the "no history, just this day" state `--day N` boots
## into, with what the day it asks about needs set on it.
func run(t: TestRunner) -> void:
	_test_a_perform_contact_is_never_relocated(t)
	await _test_the_contact_rides_onto_the_first_look_alike_she_reaches(t)
	await _test_the_step_completes_on_the_look_alike_she_hands_it_to(t)
	_test_the_contact_rides_the_nearer_of_two_look_alikes_she_reaches(t)
	_free_the_least()
	_test_a_task_that_rides_on_a_row_stands_unguarded_until_it_is_handed_over(t)
	_test_the_van_task_stands_unguarded_until_it_is_handed_over(t)
	_test_the_roadblock_keeps_a_waiting_guard(t)
	_test_a_dawn_guard_keeps_clear_of_where_she_steps_out(t)
	await _test_every_guarded_target_sends_a_robber_from_off_screen(t)
	await _test_the_handover_sets_a_robber_on_her_from_off_screen(t)
	await _test_the_van_handover_sets_a_guard_on_her_from_off_screen(t)
	await _test_no_trap_comes_from_behind_something_shut(t)
	await _test_a_director_handed_no_siting_sites_the_trap_on_the_maps_navigator(t)
	await _test_a_trap_rechecks_the_camera_when_its_warning_expires(t)
	await _test_the_robber_after_her_is_announced_before_he_can_catch_her(t)
	await _test_the_van_guard_after_her_is_announced_before_he_can_catch_her(t)
	_test_the_robber_after_her_is_never_the_schedulers(t)
	_test_the_van_guard_after_her_is_never_the_schedulers(t)
	_free_city()

## Day 7's mark, started and touched — the van's own perform step, active. Mirrors
## `_director_on_the_yeller_perform()` for the one-place task the van's chasing guard rides on.
func _director_on_the_van_perform(t: TestRunner) -> ResistanceDirector:
	var director := _director(t)
	director.start_day(7, _rng(7, "resistance"), 300.0)
	_read_the_mark(director)
	return director

## Ground a look-alike of `step`'s rider stands on, drawn by `rng`: a tile of the kinds the step's
## own task is sited on (`ResistanceSteps.Step.placement`) that is legal ground with no body on it
## (`SpawnSiting.is_legal_ground()`, on the least's map), more than `apart` from every one of
## `others` — the ground the day's scheduler could equally have placed one on. `Vector2.INF` when
## the city has none.
func _look_alike_ground(step: ResistanceSteps.Step, rng: RandomNumberGenerator,
		others: Array[Vector2], apart: float) -> Vector2:
	var walled: Array[Rect2i] = []
	var pool: Array[Vector2] = []
	for type in step.placement:
		for tile in _least_map.tiles_of_type(type as GameEnums.TileType):
			var at := _least_map.tile_to_world(tile)
			if not SpawnSiting.is_legal_ground(_least_map, tile, walled) or _least_map.is_obstructed(tile):
				continue
			var clear := true
			for other in others:
				if other.distance_to(at) <= apart:
					clear = false
			if clear:
				pool.append(at)
	return pool[rng.randi_range(0, pool.size() - 1)] if not pool.is_empty() else Vector2.INF

func _test_a_perform_contact_is_never_relocated(t: TestRunner) -> void:
	_build_city_in_a_new_run(t)
	var director := _director_on_the_yeller_perform(t)
	t.check(director.current_step() != null and not director.current_step().is_pickup,
			"the yeller perform is active, riding on it rather than sitting on a mark")
	var at := director.contact_position()

	var far_alley := _alley_farther_than(ResistanceDirector.NOTICE_RADIUS, at)
	var player := _rig_player(t, far_alley)
	director.use_player(player)

	director.tick(STEP)
	t.check(director.contact_position().distance_to(at) < 0.5,
			"a perform contact is never subject to the mark's own re-placement rule")

	player.free()
	director.free()

## Overturn, 2026-09-13 (`docs/NARRATIVE.md`, "The contact is whichever look-alike she reaches
## first"): a second live `homeless_yeller` — a look-alike the day's own scheduler could equally
## have placed, spawned directly here rather than through it — stands well clear of the seeded
## rider. She is put within reach of the *decoy* rather than the rider `_begin_step()` rolled, and
## the contact rides onto it instead of waiting for her to find the one it was seeded on.
func _test_the_contact_rides_onto_the_first_look_alike_she_reaches(t: TestRunner) -> void:
	_build_the_least_in_a_new_run(t)
	var director := _director_on_the_least_on_the_yeller_perform(t)
	var perform := director.current_step()
	t.check(perform != null and perform.index == 2, "the yeller perform is active")
	var seeded_at := director.contact_position()
	var seeded_rider := director.rider()

	var apart := ContactPoint.REACH * 4.0
	var seeded: Array[Vector2] = [seeded_at]
	var decoy_at := _look_alike_ground(perform, _rng(6, "decoy"), seeded, apart)
	t.check(decoy_at.distance_to(seeded_at) > apart,
			"the decoy lands well clear of the seeded rider, or this test checks nothing")
	var decoy := _least_events.spawn_extra(Shipped.rows().by_id("homeless_yeller"),
			decoy_at)

	var player := _rig_player(t, decoy_at)
	director.use_player(player)
	director.tick(STEP)
	t.check(director.contact_position().distance_to(decoy_at) < 0.5,
			"the contact rides onto the look-alike she actually reached, not the seeded one")
	t.check(director.rider() == decoy and director.rider() != seeded_rider,
			"and the director's own rider is now the decoy")

	var completed: Array[int] = []
	director.contact().completed.connect(func(index: int) -> void: completed.append(index))
	# Step 2's own `completes_at_inner_radius` (M205) still fires on the first frame she is
	# standing on the retargeted contact, exactly as an ordinary REACH-based step would.
	await _step_a_frame(t)
	t.check(completed == [2], "touching the retargeted contact completes step 2 itself")

	player.free()
	director.free()

## Two look-alikes both within her reach, the nearer one spawned first and the farther one after it: the
## contact rides onto the nearer, whichever the day's list holds last.
func _test_the_contact_rides_the_nearer_of_two_look_alikes_she_reaches(t: TestRunner) -> void:
	_build_the_least_in_a_new_run(t)
	var director := _director_on_the_least_on_the_yeller_perform(t)
	var perform := director.current_step()
	var apart := ContactPoint.REACH * 4.0
	var seeded: Array[Vector2] = [director.contact_position()]
	var near_at := _look_alike_ground(perform, _rng(6, "near"), seeded, apart)
	var yeller := Shipped.rows().by_id("homeless_yeller")
	var nearer := _least_events.spawn_extra(yeller, near_at)
	var farther := _least_events.spawn_extra(yeller, near_at + Vector2(8.0, 0.0))
	var player := _rig_player(t, near_at)
	director.use_player(player)
	director.tick(STEP)
	t.check(director.rider() == nearer and director.rider() != farther,
			"within reach of two, the contact rides the one she stands nearer, not the one listed last")
	player.free()
	director.free()

## *(2026-09-13, PLAYTEST-71: "not the first yeller she reaches but the first yeller she interacts
## with. so the task is always solved by going to any yeller she notices.")* Coming within the
## director's reach of one look-alike moves the contact onto him, and walking on again leaves him
## behind: the step completes on whichever one she then hands the note to. Two look-alikes besides
## the seeded rider, so the first one she comes near is a retarget rather than the rider the step
## already had — a walk that only ever touched the seeded one could pass with the rule deleted.
func _test_the_step_completes_on_the_look_alike_she_hands_it_to(t: TestRunner) -> void:
	_build_the_least_in_a_new_run(t)
	var director := _director_on_the_least_on_the_yeller_perform(t)
	var perform := director.current_step()
	t.check(perform != null and perform.index == 2, "the yeller perform is active")
	var seeded := director.rider()
	var yeller := Shipped.rows().by_id("homeless_yeller")
	var apart := ContactPoint.REACH * 4.0
	var placed: Array[Vector2] = [seeded.global_position]
	var first_at := _look_alike_ground(perform, _rng(6, "first look-alike"), placed, apart)
	placed.append(first_at)
	var second_at := _look_alike_ground(perform, _rng(6, "second look-alike"), placed, apart)
	t.check(first_at.distance_to(seeded.global_position) > apart
			and second_at.distance_to(seeded.global_position) > apart
			and first_at.distance_to(second_at) > apart,
			"the three look-alikes stand well clear of each other, or this walk checks nothing")
	var first := _least_events.spawn_extra(yeller, first_at)
	var second := _least_events.spawn_extra(yeller, second_at)
	var completed: Array[int] = []
	director.contact().completed.connect(func(index: int) -> void: completed.append(index))

	# Near the first — inside the director's reach of him, outside `ContactPoint.REACH` of the
	# note — so she has come near him without handing it over.
	# A figure with no body is touched from her own body's radius and `ContactPoint.REACH` past it.
	var near := Tuning.PLAYER_BODY_RADIUS + ContactPoint.REACH - 4.0
	t.check(near > ContactPoint.REACH, "there is ground near him that is not the handover")
	var player := _rig_player(t, first_at + Vector2(near, 0.0))
	director.use_player(player)
	director.tick(STEP)
	await _step_a_frame(t)
	t.check(director.rider() == first, "coming near the first look-alike moves the contact onto him")
	t.check(completed.is_empty(), "and nothing is handed over from where she stands")

	# Out again, well clear of all three.
	player.global_position = first_at + Vector2(ResistanceDirector.NOTICE_RADIUS, 0.0)
	director.tick(STEP)
	await _step_a_frame(t)
	t.check(completed.is_empty(), "walking on from him hands nothing over")

	# And onto the second, whom she hands it to.
	player.global_position = second_at
	director.tick(STEP)
	await _step_a_frame(t)
	t.check(completed == [2], "the step completes on the second look-alike, the one she hands it to")
	t.check(director.rider() == second, "whose contact it is")
	# He does not leave the instant she hands it over (M205): he keeps shouting, and charging
	# her, for `NOTE_HANDOVER_LINGER_SECONDS` first.
	t.check(not second.is_on_its_way_out() and not first.is_on_its_way_out() and not seeded.is_on_its_way_out(),
			"nobody leaves the instant she hands it over — he keeps shouting first")
	director.tick(ResistanceDirector.NOTE_HANDOVER_LINGER_SECONDS + STEP)
	t.check(second.is_on_its_way_out() and not first.is_on_its_way_out() and not seeded.is_on_its_way_out(),
			"and once he has lingered that long, he is the one who leaves; the one she walked " +
			"past keeps shouting")

	player.free()
	director.free()

## The man shouting's task is not guarded where it waits: activating the yeller perform stands
## no robber anywhere — the chalk mark's own guard is the only one on the street — and no robber is
## sent after her until she hands it over.
func _test_a_task_that_rides_on_a_row_stands_unguarded_until_it_is_handed_over(t: TestRunner) -> void:
	_check_a_task_stands_unguarded_until_it_is_handed_over(t, 6, "the yeller perform", "robber",
			"the chalk mark is still guarded", "the task")

## The van's task is not guarded where it waits either — the same contract as the man shouting's,
## on a one-place task rather than an any-instance one.
func _test_the_van_task_stands_unguarded_until_it_is_handed_over(t: TestRunner) -> void:
	_check_a_task_stands_unguarded_until_it_is_handed_over(t, 7, "the van perform", "guard",
			"day 7's mark is still guarded", "the van")

## Day `day`'s mark started, its guard read off the street, the mark read: the task it unlocks is
## on offer and sets its trap on her, no robber is added to the street, the one guard is still the
## mark's own and no task guard stands anywhere, and nobody is sent after her — no trap of the
## step's row is warned of or in the street.
func _check_a_task_stands_unguarded_until_it_is_handed_over(t: TestRunner, day: int, perform: String,
		who: String, mark_guarded: String, at: String) -> void:
	_build_city_in_a_new_run(t)
	var director := _director(t)
	var mark_guards := _live(Shipped.rows().mark_guard().id())
	director.start_day(day, _rng(day, "resistance"), 300.0)
	var mark_guard := _new_one(Shipped.rows().mark_guard().id(), mark_guards)
	t.check(mark_guard != null, mark_guarded)
	var robbers_before := _robbers_on_the_street()
	var task_guards := _live(Shipped.rows().task_guard().id())
	_read_the_mark(director)
	var task := director.current_step()
	t.check(task != null and task.index == 2 * (day - 6) + 2, "%s is active" % perform)
	t.check(_robbers_on_the_street() == robbers_before,
			"activating it stands no %s at %s (%d before, %d after)"
			% [who, at, robbers_before, _robbers_on_the_street()])
	t.check(mark_guard != null and not mark_guard.is_gone()
			and _new_one(Shipped.rows().task_guard().id(), task_guards) == null,
			"the only guard is still the mark's own")
	var trap_row := task.trap_row if task else "robber_giving_chase"
	t.check(_live(trap_row).is_empty() and _warning_for(RunCity.events(_city), trap_row) == null,
			"and nobody is sent after her before the handover")
	director.free()

## *(grassy-goose, inbox #556, asked which tasks switch to a robber arriving off screen: "Every
## guarded target (Recommended)", the option that keeps the roadblock's own guard.)* The roadblock
## is guarded exactly where it waits, like a chalk mark, and touching it sends nobody after her.
## Day 13 is planned through the real day order (`City.start_day()`, then the events), since the
## task's roadblock is one the day placed, or one of the day's events swapped for one.
func _test_the_roadblock_keeps_a_waiting_guard(t: TestRunner) -> void:
	var run := _build_city_in_a_new_run(t)
	run.header().set_day(13)
	var state := run.attempt_spend().block_arcs()
	state.reset()
	state.begin_day(_city.map().plans_by_block(), 13)
	_city.start_day(state, 13, _rng(13, "closures"))
	RunCity.events(_city).start_day(DaySpec.for_day(13), _rng(13, "events"), [],
			_city.map().doorstep_world_position())
	var mark_row := Shipped.rows().mark_guard().id()
	var task_row := Shipped.rows().task_guard().id()
	var director := _director(t)
	var mark_guards := _live(mark_row)
	director.start_day(13, _rng(13, "resistance"), 300.0)
	var mark_guard := _new_one(mark_row, mark_guards)
	var task_guards := _live(task_row)
	_read_the_mark(director)
	var task_guard := _new_one(task_row, task_guards)
	var step := director.current_step()
	t.check(step != null and step.index == 16, "the roadblock perform is active")
	# feathery-marmot: a roadblock is touched from any side of its band, so its guard's band is
	# measured from the band's own centre with the whole of that touch — never nearer it than his
	# catch past the furthest point she can touch it from.
	var robbery := Shipped.rows().by_id("alley_robbery")
	var rider := director.rider()
	if rider and task_guard:
		var touched_within := rider.solid_reach() + Tuning.PLAYER_BODY_RADIUS \
				+ ContactPoint.REACH
		var from_body := task_guard.global_position.distance_to(rider.body_position())
		t.check(from_body >= robbery.core_within() + touched_within - 0.5,
				("the roadblock's guard stands %.0fpx from its band's centre, outside his catch " +
				"of everywhere it is touched from (%.0fpx)")
				% [from_body, robbery.core_within() + touched_within])
	t.check(task_guard != null and is_instance_valid(task_guard),
			"it is guarded where it waits, like a mark, with its own fresh guard")
	if mark_guard:
		t.check(mark_guard in _live(mark_row) and not mark_guard.is_gone(),
				"and the mark's own guard stays untouched, not retired for it")
		t.check(task_guard != mark_guard,
				"the perform's own guard is a distinct instance from the mark's")
	director.contact().complete_now()
	t.check(_live(step.trap_row).is_empty() and _warning_for(RunCity.events(_city), step.trap_row) == null,
			"and touching it sends nobody after her")
	director.free()

## *(grassy-goose, inbox #556: "the robber should spawn in off-screen already pursuing when I touch
## the goal"; asked which tasks: "Every guarded target (Recommended)".)* The burnt building's door
## (day 8), the district door (day 9), a mast's foot (day 11), the swing (day 12) and the last
## night's front door: no robber waits at any of them — activating the task, or offering the last
## night's at dawn, adds none to the street — and doing it sends `robber_giving_chase` from off
## screen on the same terms as the man shouting's note, checked on each target's own ground (a
## door on a facade, a crossing in a region wall, a mast's foot, a swing in a park, the station's
## door): warned first, then just off screen, on legal ground, with a way at her that
## never runs through a district door, awake from his first frame, and catching her where she stands
## if she does nothing. Day 9's is measured from where the inspection lets her out, 54px past the
## door's line beside the gatehouse that held her, on each side in turn
## (`CheckpointController._release_finished_holds()`), since that is where she stands when it
## sends him. Planned through the real day order (`City.start_day()`, then the events), since the
## door, the mast and the station's door are today's own plans.
func _test_every_guarded_target_sends_a_robber_from_off_screen(t: TestRunner) -> void:
	for day: int in [8, 9, 11, 12, Tuning.RUN_LENGTH_DAYS]:
		var started := _start_a_guarded_target_day(t, day)
		var director: ResistanceDirector = started[0]
		var before: int = started[1]
		var mark_guard: EventInstance = started[2]
		var task := director.current_step()
		t.check(task != null and not task.is_pickup,
				"day %d: the task is on offer" % day)
		if task == null:
			director.free()
			continue
		var marks_guard := 1 if mark_guard else 0
		t.check(_live(Shipped.rows().task_guard().id()).is_empty()
				and _robbers_on_the_street() == before + marks_guard,
				"day %d: no robber waits at the task (%d before dawn, %d now, the mark's %d)"
				% [day, before, _robbers_on_the_street(), marks_guard])
		t.check(_live(task.trap_row).is_empty(), "day %d: nobody is sent before she does it" % day)

		var front_door := task.target_kind == ResistanceSteps.TargetKind.STATION_DOOR \
				or task.at_a_front_door
		if day == 9:
			await _check_day_nines_trap_from_where_she_is_let_out(t, director)
			continue
		# A door on a facade (the burnt building's, the station's) stands on the building's own
		# ground-floor tile, which nobody can stand on: she touches it from the sidewalk tile
		# straight below, inside its `door_reach()`.
		var her := director.contact_position()
		if not _city.map().is_walkable(_city.map().world_to_tile(her)):
			her += Vector2(0.0, Tuning.TILE_SIZE)
		# A mast's foot is its pole's own ground: she touches it from the first tile beside the foot,
		# left, right, up or down, that is open to her, as the task sends her
		# (`ResistanceDirector._ground_beside_a_mast()`).
		if task.target_kind == ResistanceSteps.TargetKind.MAST:
			var siting := RunCity.spawn_siting(_city)
			var foot := _city.map().world_to_tile(her)
			for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var beside := _city.map().tile_to_world(foot + side)
				if siting.allows_every(SpawnSiting.CONTACT_GROUND, siting.ask_of_ground(), beside):
					her = beside
					break
		t.check(_city.map().is_walkable(_city.map().world_to_tile(her))
				and her.distance_to(director.contact_position()) <= director.contact().touch_reach(),
				"day %d: she stands on open ground within the touch's reach" % day)
		_watch_the_screen_round(director, her)
		var player := _rig_player(t, her)
		director.use_player(player)
		director.contact().complete_now()
		await _check_the_trap_comes_from_off_screen(t, her, "robber_giving_chase",
				"day %d" % day, front_door)
		player.free()
		director.free()

## **The robber a chalk mark sets at dawn is kept out of his clearance of where she steps out**
## (`EventScheduler.clearance_around_her()`: 261px, the radius the warning is raised over her at),
## not only out of his notice radius of the doorstep tile a step below her. The case is the one
## the doorstep rule lets through: on the least, the day-6 mark's guard is found, then her door is
## laid so that she steps out 245px north of him, his notice of the doorstep (225px) clear and his
## clearance of her not. Laid with `CityMap.lay_home()` on the cached city's copy, since a
## generated city's own door puts him there on no seed (the scan of 40 cities, days 6 to 14,
## has the nearest at 293px). The same dawn is then run with her door there: his spot must be
## another, or none.
func _test_a_dawn_guard_keeps_clear_of_where_she_steps_out(t: TestRunner) -> void:
	var clearance := EventScheduler.clearance_around_her(Shipped.rows().mark_guard())
	for seed_value: int in [4242, 555555]:
		_build_the_least_in_a_new_run(t, seed_value)
		var waits_at := _dawn_guard_on_the_least(t, seed_value)
		t.check(waits_at != Vector2.INF, "seed %d: the day-6 mark has a guard at dawn" % seed_value)
		if waits_at == Vector2.INF:
			continue
		_build_the_least_in_a_new_run(t, seed_value)
		var door := waits_at + Vector2(0.0, 245.0)
		_least_map.lay_home(Rect2i(_least_map.world_to_tile(door), Vector2i(2, 2)))
		var start := _least_map.stepping_out_position()
		t.check(waits_at.distance_to(start) <= clearance
				and waits_at.distance_to(_least_map.doorstep_world_position())
				> Shipped.rows().mark_guard().notice_within(),
				"seed %d: where he stood is inside her clearance and outside the doorstep's notice (%d, %d px)"
				% [seed_value, roundi(waits_at.distance_to(start)),
				roundi(waits_at.distance_to(_least_map.doorstep_world_position()))])
		var now := _dawn_guard_on_the_least(t, seed_value)
		t.check(now == Vector2.INF or now.distance_to(start) > clearance,
				"seed %d: the guard is kept outside her %d px clearance (%d px)"
				% [seed_value, roundi(clearance), roundi(now.distance_to(start)) if now != Vector2.INF else -1])
	_free_the_least()

## Where the guard the day-6 mark sets at dawn stands on the least, `Vector2.INF` when it sets none.
func _dawn_guard_on_the_least(t: TestRunner, seed_value: int) -> Vector2:
	var director := _director_on_the_least(t)
	director.start_day(6, _rng(6, "resistance", seed_value), 300.0)
	var at := Vector2.INF
	for instance in _least_events.instances():
		if instance.row_id() == Shipped.rows().mark_guard().id():
			at = instance.global_position
	director.free()
	return at

## Day `day` of a guarded target, in a city of a run of its own, through the real day order
## (`City.start_day()`, then the events): the steps before it done (every one but the finale's on
## the last night, with the goal met), the director started, and a mark, when the day offers one,
## read with nobody in the world. `[director, the robbers in the street before it started, the
## guard the mark set or null]`.
func _start_a_guarded_target_day(t: TestRunner, day: int, city_seed := SEED) -> Array:
	var run := _build_city_in_a_new_run(t, city_seed)
	run.header().set_day(day)
	var finale := day == Tuning.RUN_LENGTH_DAYS
	GivenRun.completed_steps(run, _all_but_the_finale() if finale \
			else _completed_through(2 * (day - 6)))
	run.resistance().set_progress(Tuning.RESISTANCE_GOAL if finale else 0)
	var state := run.attempt_spend().block_arcs()
	state.reset()
	state.begin_day(_city.map().plans_by_block(), day)
	_city.start_day(state, day, _rng(day, "closures"))
	RunCity.events(_city).start_day(DaySpec.for_day(day), _rng(day, "events"), [], _city.map().doorstep_world_position())
	var before := _robbers_on_the_street()
	var director := _director(t)
	var mark_guards := _live(Shipped.rows().mark_guard().id())
	director.start_day(day, _rng(day, "resistance"), 300.0)
	var mark_guard := _new_one(Shipped.rows().mark_guard().id(), mark_guards)
	var offered := director.current_step()
	if offered and offered.is_pickup:
		_read_the_mark(director)
	return [director, before, mark_guard]

## Day 9 let through the named door: she stands where the inspection sets her down — the gatehouse
## the arrow names, `obstructs_within() + PLAYER_BODY_RADIUS + CHECKPOINT_RELEASE_MARGIN` (54px) along
## the street past the door's line — on one side on `director`'s day, and on the other on a second
## attempt at the same day, since a task is done once — and the door announces that inspected
## crossing (`EventManager.door_crossed`, as `CheckpointController` announces a release: the
## gatehouse's own position and facing) for the director to answer. From each, the trap owes
## everything `_check_the_trap_comes_from_off_screen()` asks, his run at her through the door's line
## included. Frees `director`.
func _check_day_nines_trap_from_where_she_is_let_out(t: TestRunner, first: ResistanceDirector) -> void:
	for side: float in [1.0, -1.0]:
		var director: ResistanceDirector = first if side > 0.0 \
				else _start_a_guarded_target_day(t, 9)[0]
		var hut: EventPlan = null
		for body in _city.streets().region_plan().door_plans():
			if body.detains_again() and body.placed_at().distance_to(director.red_arrow_target()) < 0.5:
				hut = body
		if side > 0.0:
			t.check(hut != null, "day 9: the arrow names a gatehouse of the named door")
		if hut == null:
			director.free()
			return
		var out := hut.obstructs_within() + Tuning.PLAYER_BODY_RADIUS \
				+ CheckpointController.CHECKPOINT_RELEASE_MARGIN
		var her := hut.placed_at() + hut.faces() * side * out
		t.check(_city.map().is_walkable(_city.map().world_to_tile(her)),
				"day 9: the ground she is let out onto is open (%s)" % _city.map().world_to_tile(her))
		var player := _rig_player(t, her)
		director.use_player(player)
		_watch_the_screen_round(director, her)
		RunCity.events(_city).door_crossed.emit(hut.placed_at(), hut.faces(), true)
		t.check(director.contact().is_finished(),
				"day 9: an inspected crossing completes the task")
		var label := "day 9, let out %.0fpx along the street from the gatehouse" % (side * out)
		if _warning_for(RunCity.events(_city), "robber_giving_chase") == null:
			_check_no_start_was_passed_over(t, her, label)
		else:
			await _check_the_trap_comes_from_off_screen(t, her, "robber_giving_chase", label)
		player.free()
		director.free()

## When a done task sends nobody (the director found no start for him), none of the fixed starts
## — just out of sight straight above, straight below, and either side along her street
## (`_fixed_starts()`) — was legal ground whose run at her is open and keeps out of the region's wall and doors,
## so the director passed over none it could have taken.
func _check_no_start_was_passed_over(t: TestRunner, her: Vector2, label: String) -> void:
	var def := Shipped.rows().by_id("robber_giving_chase")
	var siting := RunCity.spawn_siting(_city)
	var asked := siting.ask(EventFootprints.footprint_of(def), Mover.on_foot(EventInstance.FIGURE_RADIUS), her)
	for candidate in _fixed_starts(def, her):
		t.check(not (siting.allows(SpawnSiting.Rule.LEGAL_GROUND, asked, candidate)
				and siting.allows(SpawnSiting.Rule.CLEAR_OF_THE_BOUNDARY, asked, candidate)
				and siting.allows(SpawnSiting.Rule.CLEAR_RUN, asked, candidate)),
				"%s: nobody is sent, and no start %v off her was passed over" % [label, candidate - her])

## The four starts `_draw_arrival_position()` tries before any drawn bearing: just out of sight
## straight above and below her and either side along her street, with the camera on her.
static func _fixed_starts(def: EventDef, her: Vector2) -> Array[Vector2]:
	var view := VisibleView.around(her, null)
	var starts: Array[Vector2] = []
	for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		starts.append(SpawnSiting.just_out_of_sight(view, EventFootprints.footprint_of(def), her,
				way))
	return starts

## What `trap` draws on this frame, in its own space: asked of a look made round a fake that answers
## what the trap answers.
func _drawing_of(trap: EventInstance) -> Rect2:
	var fake := FakeEvent.answering_as(trap)
	var rect := fake.look_for(trap.row()).drawn_rect_now()
	fake.free()
	return rect

## Camera smoothing can move the view while she stands still through a badge. The actual
## warning callback must place the entire drawing outside that new view in either input scheme.
func _test_a_trap_rechecks_the_camera_when_its_warning_expires(t: TestRunner) -> void:
	for joystick: bool in [false, true]:
		_build_city_in_a_new_run(t)
		var director := _director_on_the_yeller_perform(t)
		var her := director.contact_position()
		var player := _her_for_the_events(t, her)
		RunCity.events(_city).use_player(player)
		RunCity.events(_city).use_controls(TouchCover.joystick() if joystick else null)
		# Her camera is the one the tick looks through, so it is the camera that moves, not her.
		var camera: Camera2D = player.get_node("Camera2D")
		camera.global_position = her
		var view := RunCity.events(_city).visible_view()
		view.look(Rect2(her - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0), TouchCover.joystick() if joystick else null)
		director.set_sight(RunCity.events(_city).visible_view())
		# The note handed over where the contact stands: its trap is sent at her from there.
		director.contact().complete_now()
		var warning := _warning_for(RunCity.events(_city), "robber_giving_chase")
		t.check(warning != null and _live("robber_giving_chase").is_empty(),
				"camera-only movement starts with a real warning and no trap")
		if warning != null:
			var initial := warning.points_at()
			var bearing := (initial - her).normalized()
			camera.global_position = her + bearing * 30.0
			await _let_the_events_tick(warning.seconds_left() * 0.5)
			t.check(warning.points_at() == initial and _live("robber_giving_chase").is_empty(),
					"camera movement neither moves the badge nor creates its trap early")
			await _let_the_events_tick(warning.seconds_left() + STEP)
			var sent := _live("robber_giving_chase")
			var trap: EventInstance = sent[0] if sent.size() == 1 else null
			t.check(trap != null, "the shifted camera still leaves legal ground for the trap")
			if trap != null:
				RunCity.events(_city).world.where_she_is().tell(her)
				var drawing := _drawing_of(trap)
				t.check(view.camera_view().intersects(
						Rect2(initial + drawing.position, drawing.size)),
						"the camera moved far enough to expose a trap at the initial badge position")
				t.check(not view.camera_view().intersects(Rect2(trap.position + drawing.position, drawing.size)),
						"warning expiry keeps the actual drawing outside the moved WHOLE camera")
				t.check((trap.position - her).normalized().is_equal_approx(bearing),
						"the trap keeps the badge's bearing when the camera moves")
		_let_her_go(player)
		director.free()

## What every trap owes from the moment it is sent, on the real city. **Warned first**: the moment she
## does it a warning for `row_id` is up with nothing in the world, and stays up alone for the row's own
## `EventDef.warned_for()`, at most `Tuning.WARNING_ALONE_MAX`; run out with her standing where she
## did it, the one `row_id` in the street is then started **just off screen** (everything he draws
## outside the camera's view about her) — above or below her, or beside her along her street, or at a
## front door from across the street, below her — on legal ground, never waiting, already chasing
## (amendment 7: "the proximity rule is only for standing robbers"), and coming at her from his first
## frame. **His run at her never crosses a
## district door's line**, asked here of each door body the way
## `CheckpointController.watch_the_door_lines()` asks it of her own steps
## (`CheckpointController._where_she_crossed()`), not through the director's own refusal. **A
## straight walkable run at her is a preference, not a guarantee** (`_draw_arrival_position()`'s
## own doc: with none from any start, the first legal one stands in): so with one — or from
## across the street, with his own walk at her (`SpawnSiting.Rule.REACHES_HER`) — he catches her
## where she stands, and without one none of the fixed starts (`_fixed_starts()`) had one on
## legal ground either, so the director passed over no clear start it could have taken. Measured
## per target by `tests/probes/grassy_goose_target_traps.gd`. Returns where he started, or `INF`.
func _check_the_trap_comes_from_off_screen(t: TestRunner, her: Vector2, row_id: String, label: String,
		front_door := false) -> Vector2:
	var warning := _warning_for(RunCity.events(_city), row_id)
	t.check(warning != null and _live(row_id).is_empty(),
			"%s: the moment she does it, %s's warning is up with nothing in the world" % [label, row_id])
	if warning == null:
		return Vector2.INF
	t.check(warning.seconds_left() <= Tuning.WARNING_ALONE_MAX + 0.001,
			"%s: for %.2fs alone, at most a second" % [label, warning.seconds_left()])
	var shown := await _run_the_traps_warning(row_id, her)
	var sent := _live(row_id)
	var chaser: EventInstance = sent[0] if sent.size() == 1 else null
	t.check(chaser != null and chaser.row_id() == row_id,
			"%s: %s is sent after her once it is over (%.2fs)" % [label, row_id, shown])
	if chaser == null:
		return Vector2.INF
	# Where he was made: the tick that makes him steps him once as well, like every event.
	var start := chaser.walks()[0] if chaser.walks().size() > 0 else chaser.global_position
	var view := VisibleView.around(her, null)
	var siting := RunCity.spawn_siting(_city)
	var asked := siting.ask(EventFootprints.footprint_of(chaser.row()), Mover.on_foot(EventInstance.FIGURE_RADIUS),
			her)
	var beside := asked.beside
	var dist := start.distance_to(her)
	var sideways := absf(start.y - her.y) < 0.5
	var across := front_door and start.y > her.y and dist <= beside + 0.5 \
			and siting.allows(SpawnSiting.Rule.REACHES_HER, asked, start)
	var cone := absf(absf((start - her).angle()) - PI / 2.0) <= ResistanceDirector.ARRIVAL_CONE + 0.01
	t.check(cone or sideways or across,
			"%s: above or below her within the cone, beside her, or across the street (%.1fpx, at %v)"
			% [label, dist, start - her])
	t.check(not chaser.is_telegraphing(), "%s: already chasing, with no closing-in first" % label)
	t.check(SpawnSiting.is_out_of_sight(view, EventFootprints.footprint_of(chaser.row()), her, start),
			"%s: wholly out of sight the frame he exists" % label)
	var through_a_door := false
	var plan := _city.streets().region_plan()
	for body: EventPlan in plan.door_plans() if plan else []:
		if DoorLine.crossed_by(body.placed_at(), body.faces(), body.obstructs_within(),
				start, her):
			through_a_door = true
	t.check(not through_a_door,
			"%s: his run at her from %s never crosses a district door's line"
			% [label, _city.map().world_to_tile(start)])
	t.check(siting.allows(SpawnSiting.Rule.LEGAL_GROUND, asked, start),
			"%s: on walkable ground nothing refuses" % label)
	var clear := siting.allows(SpawnSiting.Rule.CLEAR_RUN, asked, start)
	t.check(clear or across, "%s: from %s his way to her is open" % [label, _city.map().world_to_tile(start)])
	t.check(not chaser.is_waiting(), "%s: never waiting, even before his first frame" % label)
	# The tick that made him stepped him once: that step is his first frame.
	var closed := start.distance_to(her) - chaser.global_position.distance_to(her)
	t.check(closed > chaser.row().chase_speed() * STEP * 0.9 or (across and closed > 0.0),
			"%s: and coming at her%s from his first frame" % [label,
			"" if across else " at his own speed"])
	RunCity.events(_city).world.where_she_is().tell(her)
	chaser.step(STEP)
	if not clear and not across:
		return start
	var caught := false
	var elapsed := 0.0
	while elapsed < chaser.telegraphs_for() + chaser.row().lasts_for() \
			and not chaser.is_gone() and not caught:
		RunCity.events(_city).world.where_she_is().tell(her)
		chaser.step(STEP)
		elapsed += STEP
		caught = chaser.is_lethal_at(her)
	t.check(caught, "%s: and, with a %s, reaches her where she stands (%.1fs)"
			% [label, "walk from across the street" if across and not clear else "clear run",
			elapsed])
	return start

## Every robber or guard standing or running in the test city: the alley robber and the two the
## director can send after her.
func _robbers_on_the_street() -> int:
	var count := 0
	var ids := ["alley_robbery", "robber_giving_chase", "van_guard_giving_chase"]
	for instance in RunCity.events(_city).instances():
		if instance.row_id() in ids and not instance.is_gone():
			count += 1
	return count

## *(PLAYTEST-71: "maybe spawn the robber in pursuing mode offscreen when she interacts with the
## yeller so it runs towards her from offscreen"; "we need a version of the robber that is not
## frozen when spawned"; M226: warned first, "1s warning should be enough".)* Handing the note over
## puts up one `robber_giving_chase`'s warning with nothing in the world, and once it is over sets
## him on her just out of sight, on legal ground, never waiting, and coming at her from the first
## frame he is stepped — everything `_check_the_trap_comes_from_off_screen()` asks.
##
## **Swept over `RULE_SEEDS` cities rather than trusted on one.** Every seed's handover replays to
## the same place, and the man she handed it to keeps shouting rather than leaving at once (M205).
func _test_the_handover_sets_a_robber_on_her_from_off_screen(t: TestRunner) -> void:
	var seeds: Array[int] = [4242, 90210, 2295276695, 291862120, 314159, 555555]
	for seed_value: int in seeds.slice(0, RULE_SEEDS):
		# Each attempt is the same day of a fresh run: the mark's own alley is recorded as used when
		# it is touched, and a used alley is avoided on the next draw, so a second attempt in the
		# same run would be a different day.
		var starts: Array[Vector2] = []
		for attempt in 2:
			_build_city_in_a_new_run(t, seed_value)
			var director := _director_on_the_yeller_perform(t, seed_value)
			var rider := director.rider()
			var her := director.contact_position()
			_watch_the_screen_round(director, her)
			var player := _rig_player(t, her)
			director.use_player(player)
			await _step_a_frame(t)
			t.check(director.contact().is_finished(),
					"seed %d: she hands the note over" % seed_value)
			var start := await _check_the_trap_comes_from_off_screen(t, her,
					"robber_giving_chase", "seed %d" % seed_value)
			if start != Vector2.INF:
				if not starts.is_empty():
					t.close_to(start.distance_to(starts[0]), 0.0,
							"seed %d: the same handover sends him from the same place"
							% seed_value, 0.01)
				starts.append(start)
			# He does not leave the instant she hands it over (M205): he keeps shouting, and
			# charging her, for `NOTE_HANDOVER_LINGER_SECONDS` first — unaffected by the
			# robber's own clock, which is all this loop has advanced.
			t.check(not rider.is_on_its_way_out(),
					"seed %d: the man she handed it to keeps shouting, not leaving instantly"
					% seed_value)
			player.free()
			director.free()

## Mirrors `_test_the_handover_sets_a_robber_on_her_from_off_screen` for the van: handing the
## package over puts up one `van_guard_giving_chase`'s warning and then sets him on her, on the same
## terms as the robber. The van itself is a one-place task's own rider and never leaves when the
## package is picked up — the director only sends the man shouting's own rider away by name.
func _test_the_van_handover_sets_a_guard_on_her_from_off_screen(t: TestRunner) -> void:
	var starts: Array[Vector2] = []
	for attempt in 2:
		_build_city_in_a_new_run(t)
		var director := _director_on_the_van_perform(t)
		var her := _beside_the_van(director.rider())
		t.check(her != Vector2.INF, "there is ground beside the van to hand it over from")
		_watch_the_screen_round(director, her)
		var player := _rig_player(t, her)
		director.use_player(player)
		await _step_a_frame(t)
		t.check(director.contact().is_finished(), "she hands the package over")
		var start := await _check_the_trap_comes_from_off_screen(t, her,
				"van_guard_giving_chase", "the van")
		if start != Vector2.INF:
			if not starts.is_empty():
				t.close_to(start.distance_to(starts[0]), 0.0,
						"the same handover sends him from the same place", 0.01)
			starts.append(start)
		player.free()
		director.free()

## Ground she can stand on against a side of `van`'s body, at the middle of that side, where she hands
## the package over: the contact is at the middle of the van, under its body, where she never stands.
## `Vector2.INF` when none of its four sides has walkable ground.
func _beside_the_van(van: EventInstance) -> Vector2:
	var box := van.solid_box()
	var round_it := box.grow(Tuning.PLAYER_BODY_RADIUS + 2.0)
	var middle := box.get_center()
	for at: Vector2 in [Vector2(round_it.position.x, middle.y), Vector2(round_it.end.x, middle.y),
			Vector2(middle.x, round_it.position.y), Vector2(middle.x, round_it.end.y)]:
		if _city.map().is_walkable(_city.map().world_to_tile(at)):
			return at
	return Vector2.INF

## The robber and the van's guard with something shut all round her as she hands it over: no badge and nobody, and once it
## is open and she has walked a tile, the badge, since the trap is owed and not lost.
func _test_no_trap_comes_from_behind_something_shut(t: TestRunner) -> void:
	for row_id: String in ["robber_giving_chase", "van_guard_giving_chase"]:
		_build_city_in_a_new_run(t)
		var director := _director_on_the_yeller_perform(t) if row_id == "robber_giving_chase" \
				else _director_on_the_van_perform(t)
		var her := director.contact_position() if row_id == "robber_giving_chase" else _beside_the_van(director.rider())
		_watch_the_screen_round(director, her)
		var player := _rig_player(t, her)
		director.use_player(player)
		var events := RunCity.events(_city)
		RingedIn.shut(_city.map(), her)
		await _step_a_frame(t)
		t.check(director.contact().is_finished(), "%s: she hands it over" % row_id)
		t.check(_warning_for(events, row_id) == null and _live(row_id).is_empty(),
				"%s: with every way to her shut, no badge goes up and nobody is sent" % row_id)
		RingedIn.open(_city.map())
		var on := her
		for way: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
			var there := her + way * Tuning.TILE_SIZE * 2.0
			if on == her and _city.map().passable(_city.map().world_to_tile(there), Mover.on_foot()):
				on = there
		var body := _her_for_the_events(_city, on)
		events.use_player(body)
		await _let_the_events_tick(AskedAgain.AFTER * 3.0, func(_ticks: int) -> bool:
			return _warning_for(events, row_id) != null)
		t.check(_warning_for(events, row_id) != null, "%s: opened, he is still owed and his badge goes up" % row_id)
		_let_her_go(body)
		player.free()
		director.free()

## A director handed no siting and no navigator builds its own siting on the map's navigator
## (`ResistanceDirector.setup()`), over the events' view and the streets' region, and the one start
## it sites that way is a trap sent at her. Handing the note over still puts the robber's warning
## up and once it is over he stands just out of her sight; and he stands exactly where the city's own
## siting, built on that same navigator, puts him for the same note: a start has a fallback of its
## own, so only the place itself says which navigator decided it. The city-sited start has a clear
## run at her, which a navigator that refuses every line would not have given, so the two agreeing
## is not the fallback's doing.
func _test_a_director_handed_no_siting_sites_the_trap_on_the_maps_navigator(t: TestRunner) -> void:
	var fallback := await _the_robber_start_of_a_handover(t, false)
	var cities := await _the_robber_start_of_a_handover(t, true)
	t.check(fallback != Vector2.INF and cities != Vector2.INF,
			"both handovers send the robber, or this test checks nothing")
	t.close_to(fallback.distance_to(cities), 0.0,
			"a director handed no siting sites him where the city's own siting does", 0.01)

## Where the yeller's handover on day 6 starts the robber sent after her (`INF` when none), in a
## fresh city: by a director handed the city's own siting, or one handed none and no navigator.
func _the_robber_start_of_a_handover(t: TestRunner, city_siting: bool) -> Vector2:
	_build_city_in_a_new_run(t)
	var director: ResistanceDirector
	if city_siting:
		director = _director(t)
	else:
		director = ResistanceDirector.new()
		director.use_bus(EventBus)
		t.add_child(director)
		director.set_process(false)
		director.setup(Shipped.rows(), _city.map(), _run, RunCity.events(_city),
				_city.streets(), _city.fronts(), _city)
	var label := "the city's siting" if city_siting else "no siting handed"
	director.start_day(6, _rng(6, "resistance"), 300.0)
	_read_the_mark(director)
	var her := director.contact_position()
	_watch_the_screen_round(director, her)
	var player := _rig_player(t, her)
	director.use_player(player)
	await _step_a_frame(t)
	t.check(director.contact().is_finished(), "%s: she hands the note over" % label)
	var start := await _check_the_trap_comes_from_off_screen(t, her, "robber_giving_chase",
			label)
	if city_siting and start != Vector2.INF:
		var siting := RunCity.spawn_siting(_city)
		var asked := siting.ask(EventFootprints.footprint_of(Shipped.rows()
				.by_id("robber_giving_chase")),
				Mover.on_foot(EventInstance.FIGURE_RADIUS), her)
		t.check(siting.allows(SpawnSiting.Rule.CLEAR_RUN, asked, start),
				"the city-sited start has a clear run at her, or the two starts cannot tell the navigators apart")
	player.free()
	director.free()
	return start

## **He is warned of before he exists, the warning is short, and he arrives chasing.** *(Amendment 7
## of M226, the player: "why would the robber walk towards her when it spawns as pursuing robber? the
## proximity rule is only for standing robbers.")* A bare robber walked from each start the director
## draws — just off screen straight above and below her and at the edges of
## `ResistanceDirector.ARRIVAL_CONE`, and the along-her-street start beside her — the moment he is
## created there, his badge already spent and his telegraph with it:
##
## - **standing where she did it**, she is caught;
## - **walking into him**, she is caught, and turning to run `PursuitSpec.PURSUIT_REACTION` after his badge
##   rises gets her away;
## - **walking away** is caught from every start, beside her included — no pursuer gives up on a
##   walker (amendment 8: `Tuning.PURSUIT_TIME` is a long cap), so walking has to lose;
## - **running** shakes him off while still unseen, before its cost can make an awake baby cry.
##
## The tall-osprey floor (standing still, a robber lunges no sooner than `Tuning.PURSUIT_MIN_NOTICE`
## after he appears) is a standing robber's, a mark's guard waiting in his alley, whom this build does
## not touch; a sent one has no closing-in for it to bound.
func _test_the_robber_after_her_is_announced_before_he_can_catch_her(t: TestRunner) -> void:
	await _assert_a_trap_row_is_announced_before_it_can_catch_her(t, "robber_giving_chase")

## The same contract for the van's own guard: walks the guard's own row and asserts the same
## relationships rather than assuming the robber's numbers carry over unchecked.
func _test_the_van_guard_after_her_is_announced_before_he_can_catch_her(t: TestRunner) -> void:
	await _assert_a_trap_row_is_announced_before_it_can_catch_her(t, "van_guard_giving_chase")

## Shared between the man shouting's row and the van's: each of this suite's two callers passes
## its own catalogue id, since the contract this checks is the same row-independent relationship
## for both.
func _assert_a_trap_row_is_announced_before_it_can_catch_her(t: TestRunner, id: String) -> void:
	# No city of an earlier test stands in the tree while the walks tick the engine faster.
	_free_city()
	var def := Shipped.rows().by_id(id)
	t.check(def.warns_before_it_exists() and def.warned_for() <= Tuning.WARNING_ALONE_MAX
			and def.starts_by(PursuitSpec.Start.ARRIVES_CHASING),
			"he is warned of before he exists, for %.2fs alone, and arrives chasing" % def.warned_for())
	var her := Vector2.ZERO
	var view_on_her := VisibleView.around(her, null)
	var edge_of_cone := ResistanceDirector.ARRIVAL_CONE - 0.001
	var box := EventFootprints.footprint_of(def)
	var starts: Array[Vector2] = [
			SpawnSiting.just_out_of_sight(view_on_her, box, her, Vector2.DOWN),
			SpawnSiting.just_out_of_sight(view_on_her, box, her, Vector2.UP),
			SpawnSiting.just_out_of_sight(view_on_her, box, her,
					Vector2.DOWN.rotated(edge_of_cone)),
			SpawnSiting.just_out_of_sight(view_on_her, box, her,
					Vector2.UP.rotated(-edge_of_cone)),
			SpawnSiting.just_out_of_sight(view_on_her, box, her, Vector2.RIGHT)]
	for start in starts:
		t.check(SpawnSiting.is_out_of_sight(view_on_her, box, her, start),
				"from %v: wholly off screen the frame he exists" % start)
		var stood: Dictionary = await _walk_the_trap(t, def, start, 0.0)
		t.check(stood["caught_at"] < INF,
				"from %v: standing still is caught (%.2fs)" % [start, stood["caught_at"]])
		var into: Dictionary = await _walk_the_trap(t, def, start, Tuning.WALK_SPEED)
		t.check(into["caught_at"] < INF, "from %v: walking into him is caught" % start)
		# The badge went up `warned_for()` before he exists, so a turn `PURSUIT_REACTION` after the
		# badge is that much less after he appears.
		var turned: Dictionary = await _walk_the_trap(t, def, start, Tuning.WALK_SPEED,
				maxf(0.0, PursuitSpec.PURSUIT_REACTION - def.warned_for()))
		t.check(turned["caught_at"] == INF and turned["gave_up"],
				"from %v: walking into him and turning to run %.1fs after the badge gets away"
				% [start, PursuitSpec.PURSUIT_REACTION])
		var away: Dictionary = await _walk_the_trap(t, def, start, -Tuning.WALK_SPEED)
		t.check(away["caught_at"] < INF,
				"from %v (%.0fpx): walking straight away is caught (%.2fs)"
				% [start, start.length(), away["caught_at"]])
		var ran: Dictionary = await _walk_the_trap(t, def, start, -Tuning.RUN_SPEED)
		t.check(ran["caught_at"] == INF and ran["gave_up"] and not ran["cried"],
				"from %v: running shakes him off before either catch or crying" % start)
		if is_zero_approx(start.x):
			t.check(ran["first_seen"] == INF,
					"from %v: the immediate run escapes while he remains offscreen" % start)
		t.check(ran["excitement"] > 0.0 and ran["excitement"] < Tuning.METER_MAX * 0.3,
				"from %v: the actual awake Baby pays an affordable %.2f points for running"
				% [start, ran["excitement"]])

## Walks her at `speed` along the line to `start` — positive toward him, negative away — against a
## bare instance of `def` (`robber_giving_chase` or `van_guard_giving_chase`) created at `start`
## from her, the moment his warning is over, as `EventManager.spawn_warned()` creates him: already
## chasing. A walk is under way when he appears (the handover does not stop her); a run
## gets up to speed at `Tuning.quickness()`. `turn_to_run_after`, if given, reverses her into a run
## away from him that many seconds after he appears. The real Baby charges this run, awake at zero
## excitement with no world noise or recovery; crying ends the attempt rather than counting as escape.
##
## **Her meter runs on the engine's own ticks**: the baby rides a real `Stroller` in the tree and her
## `_physics_process()` takes each tick. The walk is driven tick by tick on the engine's
## `physics_frame`, which is sent before the nodes take that tick: her state for a tick is set, the
## next `physics_frame` comes once the baby has stepped on it, and the robber then takes the same
## tick's step, however many ticks a frame runs. The ticks are `STEP` of game time each
## (`_walk_ticks()`).
func _walk_the_trap(t: TestRunner, def: EventDef, start: Vector2, speed: float,
		turn_to_run_after := INF) -> Dictionary:
	var bearing := start.normalized()
	var robber_where := WhereSheIs.nowhere()
	var robber := EventInstance.new()
	robber.setup(def, start, PackedVector2Array(), Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).hearing(robber_where))
	robber.arrive_from_its_warning()
	if def.starts_by(PursuitSpec.Start.ARRIVES_CHASING):
		robber.restore(EventSave.new(EventSpawner.age_when_warned(def), 0.0))
	var stroller := _rig_player(t, Vector2.ZERO)
	var baby := Baby.new()
	baby.name = "Baby"
	stroller.add_child(baby)
	var held := _walk_ticks()
	var tree := t.get_tree() as SceneTree
	# The tick the walk starts on: the baby takes its step after this, with what is set below.
	await tree.physics_frame
	var result := {"caught_at": INF, "at_the_lunge": INF, "lunged_at": INF, "gave_up": false,
			"ended": false, "first_seen": INF, "cried": false, "excitement": 0.0}
	var her := Vector2.ZERO
	var velocity := speed if absf(speed) <= Tuning.WALK_SPEED else 0.0
	var elapsed := 0.0
	var was_telegraphing := true
	while elapsed < def.telegraphs_for() + def.lasts_for() + 1.0:
		var wanted := speed
		if elapsed >= turn_to_run_after:
			wanted = -Tuning.RUN_SPEED
		velocity = move_toward(velocity, wanted, Tuning.quickness(Vector2(velocity, 0.0), Vector2(wanted, 0.0)) * STEP)
		her += bearing * velocity * STEP
		stroller.position = her
		stroller.velocity = bearing * velocity
		await tree.physics_frame
		robber_where.tell(her, Vector2.INF, null, absf(velocity) > Tuning.WALK_SPEED)
		var box := robber.drawn_box()
		var in_sight := VisibleView.around(her, null).sees_any(
				Rect2(robber.global_position + box.position, box.size))
		if in_sight and result["first_seen"] == INF:
			result["first_seen"] = elapsed
		robber.step(STEP)
		elapsed += STEP
		var offset := robber.global_position - her
		if was_telegraphing and not robber.is_telegraphing():
			result["at_the_lunge"] = offset.length()
			result["lunged_at"] = elapsed
			was_telegraphing = false
		if robber.is_lethal_at(her):
			result["caught_at"] = elapsed
			break
		if baby.condition() == GameEnums.BabyState.CRYING:
			result["cried"] = true
			break
		if robber.has_given_up() or robber.is_gone() or robber.is_on_its_way_out():
			result["gave_up"] = robber.has_given_up()
			result["ended"] = true
			break
	result["excitement"] = baby.excitement_level()
	_give_the_ticks_back(held)
	stroller.free()
	robber.free()
	return result

## How many times faster than the wall clock a trap walk runs its ticks (`_walk_ticks()`), at most:
## a slow frame runs no more than `WALK_TICKS_A_FRAME` of them, which only slows the
## walk, never changes it.
const WALK_SPEED_UP := 60.0
## More than a frame of the game runs, so that a walk is over sooner.
const WALK_TICKS_A_FRAME := 8

## Sets the engine's ticks to `STEP` of game time each, `WALK_SPEED_UP` times as many a second:
## `Engine.time_scale` times the tick's length is the delta every `_physics_process()` is handed.
## Answers what it changed, for `_give_the_ticks_back()`.
func _walk_ticks() -> Array:
	var held := [Engine.physics_ticks_per_second, Engine.time_scale, Engine.max_physics_steps_per_frame]
	Engine.physics_ticks_per_second = int(round(WALK_SPEED_UP / STEP))
	Engine.time_scale = WALK_SPEED_UP
	Engine.max_physics_steps_per_frame = WALK_TICKS_A_FRAME
	return held

## Puts back the ticks `_walk_ticks()` changed.
func _give_the_ticks_back(held: Array) -> void:
	Engine.physics_ticks_per_second = held[0]
	Engine.time_scale = held[1]
	Engine.max_physics_steps_per_frame = held[2]

## Spawned only by the director: no day of the run, at any heat, offers the row to the scheduler's
## roll, its stream or its budget — `EventCatalogue.available_on()` is the pool all
## three draw from — and a day the scheduler actually plans, on the first day a task can be
## handed over, carries none.
func _test_the_robber_after_her_is_never_the_schedulers(t: TestRunner) -> void:
	_assert_a_trap_row_is_never_the_schedulers(t, "robber_giving_chase")

## The same guarantee for the van's own guard: a second `SCRIPTED`/`scripted_day 0` row director-
## spawned at the handover, so it needs the same "the roll, the stream and the budget never reach
## it" check the robber's own row gets, rather than assuming a second row of the same shape is
## automatically exempt.
func _test_the_van_guard_after_her_is_never_the_schedulers(t: TestRunner) -> void:
	_assert_a_trap_row_is_never_the_schedulers(t, "van_guard_giving_chase")

func _assert_a_trap_row_is_never_the_schedulers(t: TestRunner, id: String) -> void:
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		for heat in EventCatalogue.heat_levels():
			for def in Shipped.rows().available_on(day, heat):
				t.check(def.id() != id,
						"day %d at heat %d does not offer '%s'" % [day, heat, id])
	var map := CityGenerator.generate(SEED, Lattices.game())
	var consumed: Array[String] = []
	var plans := GameDawn.of(DaySpec.for_day(ResistanceDirector.TRAP_FIRST_DAY),
			_rng(ResistanceDirector.TRAP_FIRST_DAY, "events"), map).spent(consumed) \
			.plan().placements()
	t.check(not plans.is_empty(), "the day planned something to look through (%d)" % plans.size())
	for plan in plans:
		t.check(plan.row_id() != id,
				"day %d's own plan places no '%s'" % [ResistanceDirector.TRAP_FIRST_DAY, id])
