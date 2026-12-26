extends RefCounted
## Day 13's waiting guard follows her to the roadblock she approaches *(inbox #650 in mossy-beaver:
## "move the task's waiting guard to the roadblock the player approaches"; inbox #651 in
## lilac-marmot: "We can move the guard around offscreen as much as we want. If we need to move
## multiple times so be it")*, and never while he or where he goes is in her view.
##
## Holds, on a real city through the real day order: the guard placed with the task stands over the
## roadblock the task rides, in its band with a clear line to its body; walked up to another live
## roadblock, so the red arrow points there, he stays where he is while he is in her view, and while
## all the ground he may stand on round the roadblock she approaches is; while only its band is in
## her view he is re-placed on the ring past the band, with a clear line to it; once the band is out
## of her view he is re-placed in it, out of her reach, and each guard he was is gone; and he follows
## her again to the next one she approaches.
##
## **He stands on the far side of the roadblock from the way she comes** (inbox #1185 in gentle-owl), and the way
## she comes is decided once, the first frame the roadblock she approaches is on screen: walked round
## to its other side after that, he stays where he stood; before it, the side follows where she
## stands. Nothing floods for a way past him.
##
## Whichever roadblock she touches, the guard comes after her the moment she has done it *(the
## player: "as long as he starts pursuing when you hit the task it's fine")*: parked at another
## roadblock, kept there by her view, he is chasing her the moment she touches the one she
## approached, and, with her standing there, comes all the way to her, walking round the buildings
## between them; set on her with a building across his straight line, where a chase straight at her
## stalls, he walks round it to her while she stands; and a guard who already noticed her is left on her exactly as he was.
##
## And day 13's own roadblock is one the day placed, close by *(inbox #650 in mossy-beaver: "let's
## place one properly and guide to that -- just make sure it's closeby"; inbox #1185 in gentle-owl)*: on several
## cities, reading the mark takes a roadblock the day placed, or swaps one in for one of the day's
## events wholly out of her view, within the widest ring it is looked for in
## (`MarkReach.rings()`), and with it standing she can still walk home and to
## a calm area from where she read the mark.
##
## **The guard's walk round a building is drawn** (`_test_the_guard_walks_round_a_building_to_her()`, on
## `StreetMap.full()` with the manager over it and the guard's own row spawned): that case asks only the
## streets and the guard's pursuit, which the streets of the lattice hold exactly. What a drawn map
## lacks, and so what keeps every other case on a generated city, is the day the generator plans: the
## roadblocks the day places and the swap's sections, the mark and the task's rider, the arrow's choices
## over the live roadblocks and the walk to a calm area (`DrawnStreetMap` lays no calm ground and
## plans no day).
##
## **A real city on purpose**: the guarantee is the guard following her through the resistance
## director and the event manager together, so both are real here and neither is handed a stand-in,
## and the day's roadblocks, the task's guard and the arrow are what the day's order plans on a
## generated city: no drawn street holds a day 13. **No case rests on a city's luck**: the walk of a
## guard who comes round the buildings is bounded by the streets' walk to her over his speed
## (`_the_walk_between()`), and he is parked on a city where that walk outlasts his chase and on one
## where it does not (`PARKED_SEEDS`); the placement and the far side are asserted over several cities
## (`PLACEMENT_SEEDS`, and the two cities of the probes' days on which a guard once stood on her
## only way), a guarantee of every city the generator makes; a seed that fails is investigated.
##
## **Each test builds its city in a run of its own** (`_build_city()`) and plays day 13 on it through
## the real day order, so none leans on the steps, alleys or scars another left. What the director
## has put in the street is read from the street: the contact (`ResistanceDirector.contact()`), the
## roadblock the task rides (`rider()`), the task's guard among the city's live instances
## (`_task_guard()`), and what the red arrow points at from where its tip stands
## (`red_arrow_target()`) and the live roadblocks there (`ResistanceReads`). The mark and the task are
## completed as an action completes them (`ContactPoint.complete_now()`), and the arrow's choices
## and the guard's moves are the director's own ticks (`tick()`), the step `main` runs on every
## physics tick: a choice is a tick as long as the arrow's clock (`_choose_again()`), and the arrow
## is run to rest a physics tick at a time (`_settle_the_arrow()`).

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const ResistanceReads := preload("res://tests/resistance_reads.gd")
const SEED := 90210
const DAY := 13
## The cities day 13's own roadblock is placed on, each under the day's rules
## (`tests/probes/calm_pelican_day13_roadblock.gd` measures the share over more).
const PLACEMENT_SEEDS: Array[int] = [4242, 90210, 555, 271828]
## The cities a guard parked at another roadblock is set on her in: on the first every other roadblock is a
## longer walk from him than his chase lasts, on the second there is one he reaches within it, the day's own or,
## where the day placed none that near, one put across a section of hers as the task puts its own.
const PARKED_SEEDS: Array[int] = [SEED, 271828]
## The seed of the run each test's city stands in (`_build_city()`): the one the runner starts the
## live run on between suites, so the posters and everything else the run decides are what they
## were when these cities stood in that run. Nothing the director places reads it: each day's
## stream is handed in (`_rng()`).
const RUN_SEED := 2
## The block the guard walks round to her in `_test_the_guard_walks_round_a_building_to_her()`, on drawn
## streets: he stands on the sidewalk north of it and she on the sidewalk south.
const ACROSS_BLOCK := Vector2i(4, 5)

## What the test's camera shows: a `Rect2` of world ground, or an empty one for nothing at all.
## The camera's view as a test sets it: the city's one view (`_seen_through`) is looked at it, so the
## director's `set_sight()` and the siting's `DRAWING_OFF_THE_VIEW` both read it.
var _view := Rect2():
	set(value):
		_view = value
		if _seen_through:
			_seen_through.look(value, null)
var _seen_through: VisibleView
## The city the test in progress built (`_build_city()`), in a run of its own.
var _city: City
## The run `_city` stands in.
var _run: RunState
## What each day's streams are named after: this suite's own, or, empty, the day-13 probes' own
## (`tests/probes/calm_pelican_day13_guard_walk.gd`), so a day the probes measured is built again.
var _streams := "day13-guard:"

func run(t: TestRunner) -> void:
	_test_the_guard_follows_her_to_the_roadblock_she_approaches(t)
	_test_set_on_her_inside_his_stand_off_he_holds(t)
	_test_the_guards_side_is_decided_once_from_her_approach(t, true)
	_test_the_guards_side_is_decided_once_from_her_approach(t, false)
	_test_a_roadblock_streamed_out_and_in_keeps_its_side(t)
	# The probes' days on which a guard once stood on her only way.
	_streams = ""
	for seed_value: int in [1234567, 314159]:
		_test_the_guard_stands_on_the_far_side_from_her(t, seed_value)
	_streams = "day13-guard:"
	var came_all_the_way := 0
	for seed_value: int in PARKED_SEEDS:
		came_all_the_way += int(_test_the_done_task_sets_the_guard_on_her_wherever_he_stands(t, true, seed_value,
				seed_value != SEED))
	t.check(came_all_the_way > 0, "on some city a guard parked elsewhere has the time to come all the way to her")
	_test_the_done_task_sets_the_guard_on_her_wherever_he_stands(t, false, SEED)
	_test_out_of_her_view_the_done_task_sends_him_under_a_badge(t)
	_test_half_in_her_sight_the_done_task_waits(t)
	_test_a_guard_warning_her_when_the_task_is_done_still_charges(t)
	_test_the_guard_walks_round_a_building_to_her(t)
	for seed_value in PLACEMENT_SEEDS:
		_test_the_roadblock_is_placed_under_the_rules_close_by(t, seed_value)
	_test_with_none_close_by_a_section_is_taken(t)
	_test_a_section_across_the_city_is_confirmed(t)
	_test_a_swap_replaces_what_the_section_holds(t)
	_test_a_heap_keeps_him_from_no_place(t)

func _test_the_guard_follows_her_to_the_roadblock_she_approaches(t: TestRunner) -> void:
	var city := _build_city(t, SEED)
	var director := _start_the_day(t, city, SEED)
	var player := _rig_player(t, director, director.contact_position())
	_view = Rect2(player.global_position - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
	var mark := director.current_step()
	t.check(mark != null and mark.is_pickup and mark.day == DAY, "day %d opens on its mark" % DAY)
	if mark:
		director.contact().complete_now()
	var step := director.current_step()
	t.check(step != null and step.task_event_id == "roadblock", "reading it offers the roadblock")
	var first: EventInstance = _task_guard()
	t.check(first != null and director.rider() != null,
			"the task's guard stands in the street with the roadblock the task rides")
	if first != null and director.rider() != null:
		_check_he_guards(t, director, director.rider(), player, null, "the task's own roadblock")
	if step == null or first == null:
		_tear_down(player, director, city)
		return
	var where := first.global_position
	# Her view on him while she looks for another roadblock, so the arrow's own choices on the way
	# (`tick()`) cannot move him before the test asks.
	_view = Rect2(where - Vector2(64.0, 64.0), Vector2(128.0, 128.0))
	_settle_the_arrow(director)

	# The case needs a roadblock whose ground all round, out to where its guard may stand, lies
	# clear of the guard where he stands now (the square the view below is set to): one that close
	# to the task's own would put him in that view before he moved.
	var everywhere := Vector2.ONE * (ResistanceDirector.task_guard_farthest(Shipped.rows(),
			ContactPoint.body_reach(director.rider())) + 64.0)
	var clear_of_him := func(roadblock: EventInstance) -> bool:
		var square := Rect2(roadblock.body_position() - everywhere, everywhere * 2.0)
		return not square.intersects(Rect2(where + Vector2(-14.0, -48.0), Vector2(28.0, 52.0)))
	var other := _her_way_to_another_roadblock(director, player, director.rider(), clear_of_him)
	t.check(other != null, ("there is another live roadblock she can walk up to whose ground round " +
			"it is clear of where the guard stands (%d live)")
			% ResistanceReads.answering(RunCity.events(city), step).size())
	if other == null:
		_tear_down(player, director, city)
		return

	# He is in her view: he stays, choice after choice.
	_choose_again(director)
	t.check(_task_guard() == first and first.global_position == where
			and not first.is_gone(),
			"the guard does not move while he is in her view")

	# Everywhere he may stand round the roadblock she approaches is in her view: he stays.
	var around := other.body_position()
	# He stands out of that view himself: the premise the other roadblock was chosen by
	# (`clear_of_him` above, the same square and his same rect) holds it.
	_view = Rect2(around - everywhere, everywhere * 2.0)
	_choose_again(director)
	t.check(_task_guard() == first and first.global_position == where,
			"the guard does not move while all the ground round the roadblock she approaches is in view")

	# Only its band is in her view: he goes to the ring just past it, out of her view. The view
	# changes here with her neither moving nor turning, as the camera does easing on after she stops
	# or the joystick scheme's corners switching, so the search the choice before found nothing for
	# stands until `TASK_GUARD_RETRY_SECONDS` have passed, and is then made again: counted in the
	# director's own ticks, one `ARROW_RETARGET_SECONDS` choice at a time.
	var robbery := Shipped.rows().by_id("alley_robbery")
	var band_edge := robbery.notice_within() + ContactPoint.body_reach(other)
	var band_seen := Vector2.ONE * band_edge
	_view = Rect2(around - band_seen, band_seen * 2.0)
	t.check(not _guard_in_view(where), "he stands out of the band's view himself")
	_choose_again(director)
	t.check(_task_guard() == first and first.global_position == where,
			"the search that found him nowhere better is remembered: not searched again at once")
	var waited := ResistanceDirector.ARROW_RETARGET_SECONDS
	while first.global_position == where and waited < ResistanceDirector.TASK_GUARD_RETRY_SECONDS * 2.0:
		_choose_again(director)
		waited += ResistanceDirector.ARROW_RETARGET_SECONDS
	t.check(waited >= ResistanceDirector.TASK_GUARD_RETRY_SECONDS - 0.001
			and first.global_position != where,
			"it is searched again once %.1fs have passed since it found nothing (moved after %.1fs)"
			% [ResistanceDirector.TASK_GUARD_RETRY_SECONDS, waited])
	var ringed: EventInstance = _task_guard()
	var ring_at := ringed.global_position if ringed else Vector2.INF
	t.check(ringed != null and ringed == first and not first.is_gone()
			and ring_at.distance_to(around) > band_edge
			and ring_at.distance_to(around)
					<= ResistanceDirector.task_guard_farthest(Shipped.rows(),
							ContactPoint.body_reach(other))
			and not _guard_in_view(ring_at) and _a_clear_line(city.map(), ring_at, around),
			("while its band is in her view he goes past it, %.0fpx from its body, out of her view, " +
			"with a clear line to it") % ring_at.distance_to(around))
	# The band out of her view: on the arrow's next choice he is in it, which he is only if the
	# director knows he stands over it outside its band.
	_view = Rect2()
	_choose_again(director)
	_check_he_guards(t, director, other, player, ringed, "the roadblock she approaches")

	# And again, however often she changes target: here she walks up to the next one with nothing in
	# her view, and the arrow's own choices on the way (`tick()`) take him there.
	var second: EventInstance = _task_guard()
	var next := _her_way_to_another_roadblock(director, player, other)
	if next != null:
		_check_he_guards(t, director, next, player, second, "the next roadblock she approaches")

	_tear_down(player, director, city)

## That the task's guard guards `roadblock`: in its band, with a clear line to its body, out of his
## trigger range of her, and left there on the arrow's next choice, since he guards the roadblock it
## points at. With `before` given, he is `before` himself, moved with everything he was in the middle
## of (`EventManager.move_extra()`).
func _check_he_guards(t: TestRunner, director: ResistanceDirector, roadblock: EventInstance, player: Stroller,
		before: EventInstance, what: String) -> void:
	var guard: EventInstance = _task_guard()
	if before != null:
		t.check(guard != null and guard == before and not before.is_gone(),
				"the guard is moved to %s, the same man rather than a new one" % what)
	if guard == null:
		return
	var robbery := Shipped.rows().by_id("alley_robbery")
	var reach := ContactPoint.body_reach(roadblock)
	var from_body := guard.global_position.distance_to(roadblock.body_position())
	t.check(from_body >= robbery.core_within() + reach - 0.5
			and from_body <= robbery.notice_within() + reach + 0.5,
			"at %s he stands in its band, %.0fpx from its body (%.0f-%.0fpx)"
			% [what, from_body, robbery.core_within() + reach, robbery.notice_within() + reach])
	t.check(_a_clear_line(_city.map(), guard.global_position, roadblock.body_position()),
			"at %s he has a clear line to its body, so he can notice her there" % what)
	t.check(guard.global_position.distance_to(player.global_position) > robbery.notice_within(),
			"and out of his own trigger range of her (%.0fpx)"
			% guard.global_position.distance_to(player.global_position))
	var stood := guard.global_position
	_choose_again(director)
	t.check(ResistanceReads.pointed_at(director, ResistanceReads.answering(RunCity.events(_city), director.current_step())) == roadblock
			and _task_guard() == guard and guard.global_position == stood,
			"at %s the arrow still points at it and the next choice leaves him there" % what)
	t.check(_on_the_far_side(guard.global_position, roadblock.body_position(),
			player.global_position),
			"at %s he stands on the far side of it from her" % what)

## Whether `guard` stands on the far side of the roadblock at `body` from `her`: not toward her
## across the body.
static func _on_the_far_side(guard: Vector2, body: Vector2, her: Vector2) -> bool:
	return (guard - body).dot(her - body) <= 0.0

## Whether every point of the straight line from `from` to `to`, a pixel apart, is on walkable
## ground: the line a waiting guard notices her along, asked here by sampling rather than through
## the director's own tile walk.
static func _a_clear_line(map: CityMap, from: Vector2, to: Vector2) -> bool:
	var steps := ceili(from.distance_to(to))
	for i in steps + 1:
		var point := from.lerp(to, float(i) / float(maxi(steps, 1)))
		if not map.is_walkable(map.world_to_tile(point)):
			return false
	return true

## Whether any part of a waiting robber standing at `feet` (22 by 44px above his feet, a few px to
## spare) is in the test's view.
func _guard_in_view(feet: Vector2) -> bool:
	return _view.has_area() and _view.intersects(Rect2(feet + Vector2(-14.0, -48.0),
			Vector2(28.0, 52.0)))

## **The guard stands on the far side of the roadblock from her** (inbox #1185 in gentle-owl): wherever she
## approaches a live roadblock of the day from, open ground 8 to 14 tiles out from it in each of four
## directions, the spot the task's guard is moved to when the arrow turns to it (`tick()`, as
## `_move_the_task_guard_to_her_target()` moves him, read off the street) is on the far side of it
## from her, and so is the spot he is placed on with the task, from where she read the mark. Her view
## is empty, so no roadblock comes on screen and the side follows where she stands. The places are
## taken roadblock by roadblock in turn, so each is approached while he stands over another and the
## arrow's turn moves him; a place whose arrow turns to a roadblock he already guards moves nobody.
## No reachability is asked, by the director or here: the side is the rule.
func _test_the_guard_stands_on_the_far_side_from_her(t: TestRunner, seed_value: int) -> void:
	var city := _build_city(t, seed_value)
	var director := _start_the_day(t, city, seed_value)
	var player := _rig_player(t, director, director.contact_position())
	_view = Rect2()
	var mark := director.current_step()
	if mark:
		director.contact().complete_now()
	var map := city.map()
	var moved := 0
	var near_side: Array[String] = []
	var first := _task_guard()
	var roadblocks := ResistanceReads.answering(RunCity.events(city), director.current_step())
	if first != null and director.rider() != null:
		var rider := director.rider()
		if not _on_the_far_side(first.global_position, rider.body_position(), player.global_position):
			near_side.append("%s from where she read the mark" % map.world_to_tile(rider.body_position()))
	# Her view on him while the arrow settles, so its choices on the way leave him where he stands:
	# on his own figure and no wider, so the roadblock he guards, its rider's box reaching
	# `ResistanceDirector.TASK_BOX` about its body, does not come on screen and decide its side
	# from where she read the mark.
	if first != null:
		_view = Rect2(first.global_position + Vector2(-16.0, -50.0), Vector2(32.0, 56.0))
	_settle_the_arrow(director)
	_view = Rect2()
	for out: int in [8, 11, 14]:
		for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			for roadblock in roadblocks:
				var tile: Vector2i = map.world_to_tile(roadblock.body_position()) + direction * out
				if not map.in_bounds(tile) or not map.is_walkable(tile) or map.is_obstructed(tile) \
						or map.is_closed(tile):
					continue
				var guard := _task_guard()
				if guard == null:
					continue
				player.global_position = map.tile_to_world(tile)
				if not _follows_the_arrow(director, guard):
					continue
				var to := ResistanceReads.pointed_at(director, roadblocks)
				if to == null:
					continue
				moved += 1
				if not _on_the_far_side(guard.global_position, to.body_position(),
						player.global_position):
					near_side.append("%s from %s" % [map.world_to_tile(to.body_position()), tile])
	t.check(moved > 20 and near_side.is_empty(),
			"seed %d: wherever he is put, he stands on the far side of the roadblock from her (%d moves, on her side %s)"
			% [seed_value, moved, near_side.slice(0, 4)])
	_tear_down(player, director, city)

## **The guard's side is decided once, the first frame the roadblock is on screen, from her
## approach** (inbox #1185 in gentle-owl): with the day's other roadblocks finished, so the arrow keeps to the
## task's own, she stands on one side of it, out along a street, and the guard is moved to its far
## side. With `seen`, the roadblock then comes into her view as she stands there, which decides its
## side, and she walks round to the opposite side, the roadblock out of view again: through the
## arrow's choices he stays where he stood, on the side away from where she first came. Without it
## the roadblock never came on screen, so the side was never decided: the same walk round moves him
## to the far side from where she stands now, which is the move the decided side holds back. Seen,
## the roadblock then comes into her view again from the second side, and he still stays: the side
## is decided once, not each time she sees it.
func _test_the_guards_side_is_decided_once_from_her_approach(t: TestRunner, seen: bool) -> void:
	var city := _build_city(t, SEED)
	var director := _start_the_day(t, city, SEED)
	var player := _rig_player(t, director, director.contact_position())
	_view = Rect2()
	if director.contact():
		director.contact().complete_now()
	var roadblock := director.rider()
	var guard := _task_guard()
	var what := "seen" if seen else "never seen"
	t.check(roadblock != null and guard != null, "(%s) the task rides a roadblock, guarded" % what)
	if roadblock == null or guard == null:
		_tear_down(player, director, city)
		return
	for live in ResistanceReads.answering(RunCity.events(city), director.current_step()):
		if live != roadblock:
			RunCity.events(city).retire(live)
	var body := roadblock.body_position()
	var sides := _either_side_of(city.map(), body)
	t.check(not sides.is_empty(), "(%s) there is open ground on either side of it" % what)
	if sides.is_empty():
		_tear_down(player, director, city)
		return
	var first: Vector2 = sides[0]
	var second: Vector2 = sides[1]
	player.global_position = first
	for i in 4:
		_choose_again(director)
	t.check(_on_the_far_side(guard.global_position, body, first),
			"(%s) she out on one side of it, he stands on its far side" % what)
	if seen:
		_view = Rect2(first - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
		_choose_again(director)
		_view = Rect2()
	var stood := guard.global_position
	player.global_position = second
	for i in 8:
		_choose_again(director)
	if seen:
		t.check(_task_guard() == guard and guard.global_position == stood
				and _on_the_far_side(guard.global_position, body, first),
				"seen from one side, its side is kept: she walks round to the other and he stays")
		# Seen again from the other side: the side stays the one decided first.
		_view = Rect2(second - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
		_choose_again(director)
		_view = Rect2()
		for i in 8:
			_choose_again(director)
		t.check(_task_guard() == guard and guard.global_position == stood,
				"seen again from the other side, the side is not decided again: he stays")
	else:
		t.check(_task_guard() == guard and _on_the_far_side(guard.global_position, body, second),
				"never seen, the side follows her: walked round, he is moved to the far side from her")
	_tear_down(player, director, city)

## **A roadblock that streams out and back in keeps its side**: its side is the plan's, not the
## instance's. She walks up to another live roadblock of the day than the task's own (which the task
## keeps in the world), and the guard follows her there; the day's others are finished, so the arrow
## chooses between those two. She stands on one side of it, it comes into her view, which decides
## its side, and the view goes. She walks back to the task's own, and the other is streamed out of
## the world and back in
## (`EventManager.stream_around()`), a new instance of the same plan, and she stands on its other
## side: through the arrow's choices the guard stays on the side away from where she first came (he
## may still be moved within it, from the ring past the band into the band).
func _test_a_roadblock_streamed_out_and_in_keeps_its_side(t: TestRunner) -> void:
	var city := _build_city(t, SEED)
	var director := _start_the_day(t, city, SEED)
	var player := _rig_player(t, director, director.contact_position())
	_view = Rect2()
	if director.contact():
		director.contact().complete_now()
	var rider := director.rider()
	var guard := _task_guard()
	# One other roadblock is kept, the first with open ground on either side of it away from the
	# task's own, off the task's own street line (from out along one line, one stands behind the
	# other) and with somewhere she may walk up to it from (`_spots_to_walk_up_from()`); the day's
	# others are finished first, so the contact, which follows her between look-alikes, never rides
	# one taken away under it.
	var kept: EventInstance = null
	for live in ResistanceReads.answering(RunCity.events(city), director.current_step()):
		if rider and live != rider and kept == null \
				and not _either_side_of(city.map(), live.body_position(), rider.body_position()).is_empty() \
				and not _on_one_street_line(city.map(), live.body_position(), rider.body_position()) \
				and not _spots_to_walk_up_from(city.map(), live).is_empty():
			kept = live
	for live in ResistanceReads.answering(RunCity.events(city), director.current_step()):
		if live != rider and live != kept:
			RunCity.events(city).retire(live)
	var other := _her_way_to_another_roadblock(director, player, rider) if rider else null
	t.check(other != null and guard != null, "(streamed) she walks up to another live roadblock")
	if other == null or guard == null:
		_tear_down(player, director, city)
		return
	var body := other.body_position()
	var sides := _either_side_of(city.map(), body, rider.body_position())
	t.check(not sides.is_empty(), "(streamed) there is open ground on either side of it")
	if sides.is_empty():
		_tear_down(player, director, city)
		return
	var first: Vector2 = sides[0]
	var second: Vector2 = sides[1]
	player.global_position = first
	for i in 4:
		_choose_again(director)
	_view = Rect2(first - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
	_choose_again(director)
	_view = Rect2()
	var stood := guard.global_position
	t.check(_on_the_far_side(stood, body, first),
			"(streamed) seen from one side, he stands on its far side")
	# She walks back to the task's own roadblock, so the contact, which follows her between
	# look-alikes, rides it again rather than the one about to stream out under it.
	var by_the_rider := _either_side_of(city.map(), rider.body_position(), body)
	if not by_the_rider.is_empty():
		player.global_position = by_the_rider[0]
		_settle_the_arrow(director)
	t.check(not by_the_rider.is_empty()
			and ResistanceReads.pointed_at(director, [rider] as Array[EventInstance]) != null,
			"(streamed) she walks back to the task's own roadblock")
	var away := body + Vector2(Tuning.EVENT_STREAM_RADIUS * 4.0, 0.0)
	RunCity.events(city).stream_around(away)
	RunCity.events(city).stream_around(second)
	var again: EventInstance = null
	for live in ResistanceReads.answering(RunCity.events(city), director.current_step()):
		if live != rider and live.body_position().distance_to(body) < 1.0:
			again = live
	t.check(again != null and again != other,
			"it streams out and back in as a new instance of the same roadblock")
	player.global_position = second
	# The new instance's walk is swept a slice a tick before the arrow can turn back to it, so the
	# arrow's choices run until it does, and a few after.
	for i in _arrow_turn_choices():
		_choose_again(director)
	t.check(again != null
			and ResistanceReads.pointed_at(director, [again] as Array[EventInstance]) != null,
			"(streamed) the arrow turns back to it")
	t.check(_task_guard() == guard and (guard.global_position - body).dot(first - body) < 0.0,
			"walked round to its other side, the side decided before it streamed out is kept: he stays on the side away from where she first came")
	_tear_down(player, director, city)

## Two open places on opposite sides of the roadblock at `body`, out along one axis 9 to 12 tiles
## from it — near enough that, standing at the first, the roadblock is in a view round her
## (`Tuning.VIEW_HALF_EXTENT`) — or empty when no axis has both. With `away_from`, neither is within
## `AWAY_FROM_THE_OTHER` of it: another roadblock of the day, so standing there touches neither
## that roadblock nor its band, which would complete the task.
static func _either_side_of(map: CityMap, body: Vector2,
		away_from := Vector2.INF) -> Array[Vector2]:
	var centre := map.world_to_tile(body)
	for axis: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
		var reach := 9 if axis == Vector2i.RIGHT else 5
		for out in range(reach, reach + 4):
			var a := centre + axis * out
			var b := centre - axis * out
			if away_from != Vector2.INF and (map.tile_to_world(a).distance_to(away_from)
					< AWAY_FROM_THE_OTHER or map.tile_to_world(b).distance_to(away_from)
					< AWAY_FROM_THE_OTHER):
				continue
			if _open(map, a) and _open(map, b):
				return [map.tile_to_world(a), map.tile_to_world(b)] as Array[Vector2]
	return [] as Array[Vector2]

## How far from another roadblock the places `_either_side_of()` picks stand: past any touch of it and
## past its guard's band (`notice_within()` + 110px touch reach), with a tile to spare.
const AWAY_FROM_THE_OTHER := 448.0

## Whether `tile` is ground she can stand on: in the city, walkable, open and unobstructed.
static func _open(map: CityMap, tile: Vector2i) -> bool:
	return map.in_bounds(tile) and map.is_walkable(tile) and not map.is_obstructed(tile) \
			and not map.is_closed(tile)

## **Set on her already inside his stand-off, he holds it** (`EventInstance.notice_her_at()`; the
## events skill: "the chase starts at the stand-off however she came"). A waiting robber with her
## 60px off along a clear line — inside his stand-off, outside his catch — is set on her: while she
## stands there he neither lunges nor can end her day, however long; when she walks away he lunges
## only once she is back at the full stand-off. Without the hold he would lunge from 60px on his
## first tick.
func _test_set_on_her_inside_his_stand_off_he_holds(t: TestRunner) -> void:
	var robbery := Shipped.rows().by_id("alley_robbery")
	var guard_where := WhereSheIs.nowhere()
	var guard := EventInstance.new()
	guard.setup(robbery, Vector2.ZERO, PackedVector2Array(), Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).hearing(guard_where))
	t.add_child(guard)
	guard.set_process(false)
	var standoff := PursuitSpec.standoff(robbery.chase_speed(), robbery.standoff_reach())
	var her := Vector2(60.0, 0.0)
	t.check(her.length() < standoff and her.length() > robbery.lethal_reach(),
			"she stands inside his %.0fpx stand-off and outside his catch" % standoff)
	guard.notice_her_at(her)
	t.check(not guard.is_waiting(), "set on her, he has noticed her")
	var lunged_standing := false
	var lethal_standing := false
	for i in 60:
		guard_where.tell(her)
		guard.step(0.1)
		lunged_standing = lunged_standing or guard.is_past_its_warning()
		lethal_standing = lethal_standing or guard.is_lethal_at(her)
	t.check(not lunged_standing and not lethal_standing,
			"while she stands 60px off for 6s he holds: no lunge, and he cannot end her day")
	var lunged_at := -1.0
	for i in 60:
		her += Vector2(Tuning.WALK_SPEED * 0.1, 0.0)
		guard_where.tell(her)
		guard.step(0.1)
		if guard.is_past_its_warning():
			lunged_at = guard.global_position.distance_to(her)
			break
	t.check(lunged_at >= standoff - Tuning.WALK_SPEED * 0.1,
			"walking away, he lunges only once she is back at his stand-off (%.0fpx, stand-off %.0fpx)"
			% [lunged_at, standoff])
	guard.free()

## The arrow's choices, as `main`'s ticks make them (`_choose_again()`), until `guard` is moved or
## `_arrow_turn_choices()` have been made: whether he was. The arrow turns to another roadblock only
## once the walk to the one it points at is swept, a slice a tick, so a turn takes several choices;
## the move follows the turn on the same tick.
func _follows_the_arrow(director: ResistanceDirector, guard: EventInstance) -> bool:
	var was := guard.global_position
	for i in _arrow_turn_choices():
		_choose_again(director)
		if guard.global_position != was:
			return true
	return false

## How many of the arrow's choices `_follows_the_arrow()` waits through for a move: more than the
## slices the walk to a roadblock is swept in on the test city, one slice
## (`ResistanceDirector.ARROW_SWEEP_TILES_PER_TICK` tiles) a choice over every tile she may walk, and
## `ARROW_SPARE_CHOICES` more.
func _arrow_turn_choices() -> int:
	var map := _city.map()
	var walkable := 0
	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			if map.is_walkable(Vector2i(x, y)):
				walkable += 1
	return ceili(float(walkable) / ResistanceDirector.ARROW_SWEEP_TILES_PER_TICK) + ARROW_SPARE_CHOICES

## The arrow's choices `_arrow_turn_choices()` waits through past the sweep's own slices.
const ARROW_SPARE_CHOICES := 4

## How far in px she would walk from `from` to `to` on foot, round the buildings, as the sweep the guard's
## way round is made from reads it (`WalkField` over `WalkField.ground_for()`, the four-way walk of the
## city's streets): its tiles walked down the field one step nearer at a time, each step as long as the
## lattice lays the two tiles apart, or `INF` where she cannot walk there. The length of the way the guard's walk follows, at most, since he cuts
## the corners it takes. The case bounds his time by this length over his chase speed.
func _the_walk_between(map: CityMap, from: Vector2, to: Vector2) -> float:
	var target: Array[Dictionary] = [{"key": 0, "at": to, "reach": 0.0, "beat": PackedVector2Array()}]
	var field := WalkField.start(map, target, Vector2i(map.day_record_version(), map.obstruction_version()))
	var ground := WalkField.ground_for(map)
	while not field.is_done():
		field.advance(map, ground, 5000)
	var tile := map.world_to_tile(from)
	var left := field.length_at(tile)
	if left < 0:
		return INF
	var walked := 0.0
	while left > 0:
		var next := tile
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if field.length_at(tile + step) == left - 1:
				next = tile + step
				break
		if next == tile:
			break
		walked += map.tile_to_world(tile).distance_to(map.tile_to_world(next))
		tile = next
		left -= 1
	return walked

## **The done task sets the guard on her, wherever he stands.** With `parked`, she touches another
## live roadblock while the guard is held at the task's own by her view on him; without, he has
## already noticed her at the task's own before she touches it, and is warning her by sight in her
## view: the task's own second of warning replaces his. He comes all the way to her where his
## chase (`EventDef.lasts_for()`) outlasts the walk to her, and she touches a roadblock that near him
## where the city has one; where it has none, he walks her way until his chase ends. Answers whether
## he came all the way.
func _test_the_done_task_sets_the_guard_on_her_wherever_he_stands(t: TestRunner, parked: bool,
		seed_value: int, needs_one_in_time := false) -> bool:
	var city := _build_city(t, seed_value)
	var director := _start_the_day(t, city, seed_value)
	var player := _rig_player(t, director, director.contact_position())
	_view = Rect2()
	var mark := director.current_step()
	if mark:
		director.contact().complete_now()
	var step := director.current_step()
	var guard: EventInstance = _task_guard()
	var what := ("parked at another roadblock" if parked else "already after her") + ", seed %d" % seed_value
	t.check(step != null and guard != null and guard.is_waiting(),
			"(%s) the task offers a roadblock, guarded by a waiting guard" % what)
	if step == null or guard == null:
		_tear_down(player, director, city)
		return false
	var map := city.map()
	var touched: EventInstance = director.rider()
	if parked:
		# Her view on him from here on, so he cannot be moved to the one she approaches.
		var held := guard.global_position
		_view = Rect2(held - Vector2(64.0, 64.0), Vector2(128.0, 128.0))
		_settle_the_arrow(director)
		var in_his_time := func(roadblock: EventInstance) -> bool:
			var beside := _beside(map, roadblock.body_position(), ContactPoint.body_reach(roadblock))
			return beside != Vector2.INF and _seconds_to_walk(map, guard, beside) <= guard.row().lasts_for()
		touched = _her_way_to_another_roadblock(director, player, director.rider(), in_his_time)
		if touched == null and needs_one_in_time:
			touched = _stand_a_roadblock_within_his_time(director, player, guard, in_his_time)
		if touched == null:
			touched = _her_way_to_another_roadblock(director, player, director.rider())
		t.check(touched != null, "(%s) there is another live roadblock to touch" % what)
		if touched == null:
			_tear_down(player, director, city)
			return false
		_choose_again(director)
		t.check(_task_guard() == guard and guard.global_position == held
				and guard.is_waiting()
				and guard.global_position.distance_to(touched.body_position())
				> Shipped.rows().by_id("alley_robbery").notice_within()
				+ ContactPoint.body_reach(touched),
				"(%s) the guard is still at the task's own roadblock, out of the band of the one she touches (%.0fpx from it)"
				% [what, guard.global_position.distance_to(touched.body_position())])
	var at := _beside(map, touched.body_position(), ContactPoint.body_reach(touched))
	t.check(at != Vector2.INF, "(%s) there is ground to touch the roadblock from" % what)
	player.global_position = at
	if not parked:
		# He notices her the ordinary way: she comes within his reach along a clear line, here a
		# step from him on his own tile.
		RunCity.events(city).world.where_she_is().tell(guard.global_position + Vector2(4.0, 0.0))
		guard.step(0.1)
		t.check(not guard.is_waiting(), "(%s) he noticed her the ordinary way" % what)
		_view = Rect2(guard.global_position - Vector2(64.0, 64.0), Vector2(128.0, 128.0))
	director.contact().complete_now()
	t.check(not guard.is_gone() and not guard.is_waiting(),
			"(%s) the moment she has done the task, he is after her" % what)
	if parked:
		# In her sight his warning is a second, standing with it up *(inbox #764 in minty-lemur, the player: "yes,
		# we can do a 1s on screen and 1s off-screen warning if they were not visible")*.
		t.check(guard.is_standing_for_its_notice(), "(%s) in her view he stands with his warning up" % what)
		var held_at := guard.global_position
		RunCity.events(city).world.where_she_is().tell(at)
		guard.step(Tuning.WARNING_ALONE_MAX - 0.1)
		t.check(guard.is_telegraphing() and guard.global_position == held_at,
				"(%s) still standing just short of that second" % what)
		guard.step(0.2)
		t.check(not guard.is_telegraphing(), "(%s) and then he charges" % what)
	if not parked:
		t.check(guard.is_standing_for_its_notice(),
				"(%s) a guard already warning her by sight is set on her, standing for his notice" % what)
		var held_at := guard.global_position
		RunCity.events(city).world.where_she_is().tell(at)
		guard.step(Tuning.WARNING_ALONE_MAX - 0.1)
		t.check(guard.is_telegraphing() and guard.global_position == held_at,
				"(%s) he stands just short of the task's second" % what)
		guard.step(0.2)
		t.check(not guard.is_telegraphing(), "(%s) and charges once it has run" % what)
		_tear_down(player, director, city)
		return false
	var start := guard.global_position.distance_to(at)
	var standoff := PursuitSpec.standoff(guard.row().chase_speed(), guard.row().standoff_reach())
	var nearest := start
	var walked := 0.0
	var lethal := false
	# The walk of the streets between them, at his speed, and a second for the tenth-second steps.
	var street_walk := _the_walk_between(map, guard.global_position, at)
	var walk_for := _seconds_to_walk(map, guard, at)
	var last_at := guard.global_position
	while walked < walk_for and not lethal and not guard.is_gone():
		RunCity.events(city).world.where_she_is().tell(at)
		last_at = guard.global_position
		guard.step(0.1)
		walked += 0.1
		nearest = minf(nearest, guard.global_position.distance_to(at))
		lethal = guard.is_lethal_at(at)
	# He walks round the buildings between them (`EventInstance._chase_way`), so he comes all
	# the way to her stand-off however many blocks stood between them, within his chase.
	var has_the_time := walk_for <= guard.row().lasts_for()
	if has_the_time:
		t.check(lethal or nearest <= standoff + 1.0,
				"(%s) he comes from %.0fpx away to her (nearest %.0fpx, stand-off %.0fpx, caught %s, %.1fs)"
				% [what, start, nearest, standoff, lethal, walked])
	else:
		# Her way is longer than his chase: by its end he has walked more than half the way to her.
		var left := _the_walk_between(map, last_at, at)
		t.check(guard.is_gone() and left < street_walk * 0.5,
				"(%s) his chase ends on the way to her, %.0fpx of the %.0fpx walk still to go (%.1fs, gone %s)"
				% [what, left, street_walk, walked, guard.is_gone()])
	_tear_down(player, director, city)
	return has_the_time

## Puts one more roadblock across a route-adjacent section, as day 13's task puts its own across one
## (`EventManager.swap_in_a_section()`), over the sections nearest `guard` first whose roadblock is past his band and a
## walk his chase lasts for, until the arrow points at one `accept` takes. That one, or null.
func _stand_a_roadblock_within_his_time(director: ResistanceDirector, player: Stroller, guard: EventInstance,
		accept: Callable) -> EventInstance:
	var city := _city
	var map := city.map()
	var def := Shipped.rows().by_id("roadblock").for_day(DAY)
	var sections := RunCity.events(city).walk_events().locations().sections_in(PlacementView.View.ROUTE_ADJACENT)
	sections.sort_custom(func(a: Location, b: Location) -> bool:
		return a.centre().distance_to(guard.global_position) < b.centre().distance_to(guard.global_position))
	var band := Shipped.rows().by_id("alley_robbery").notice_within() + map.lattice().longest_period_px() * 0.25
	for section in sections:
		var across := EventScheduler.across_the_section(def, GamePlanBuilder.over(map), map, section,
				RandomNumberGenerator.new())
		if across == null or across.body_at().distance_to(guard.global_position) <= band \
				or _the_walk_between(map, guard.global_position, across.body_at()) \
				> guard.row().chase_speed() * guard.row().lasts_for() * 0.75:
			continue
		if RunCity.events(city).swap_in_a_section(section, across) == null:
			continue
		var touched := _her_way_to_another_roadblock(director, player, director.rider(), accept)
		if touched != null:
			return touched
	return null

## How long `guard` takes to walk the streets from where he stands to `at` at his chase's speed, and a
## second for the tenth-second steps he is walked in.
func _seconds_to_walk(map: CityMap, guard: EventInstance, at: Vector2) -> float:
	return _the_walk_between(map, guard.global_position, at) / guard.row().chase_speed() + 1.0

## **Out of her view, the done task sends him at her under a badge** *(inbox #764 in minty-lemur, the player: "yes,
## we can do a 1s on screen and 1s off-screen warning if they were not visible")*: the waiting guard
## is taken out of the world unseen and sent as a task's robber is
## (`ResistanceDirector._send_at_her()`): the screen-edge badge alone for `Tuning.WARNING_ALONE_MAX`,
## then he arrives charging (`EventCatalogue.task_guard_sent()`).
func _test_out_of_her_view_the_done_task_sends_him_under_a_badge(t: TestRunner) -> void:
	var city := _build_city(t, SEED)
	var director := _start_the_day(t, city, SEED)
	var player := _rig_player(t, director, director.contact_position())
	_view = Rect2()
	var mark := director.current_step()
	if mark:
		director.contact().complete_now()
	var step := director.current_step()
	var guard: EventInstance = _task_guard()
	t.check(step != null and guard != null and guard.is_waiting(),
			"the task offers a roadblock, guarded by a waiting guard")
	if step == null or guard == null:
		_tear_down(player, director, city)
		return
	var touched: EventInstance = director.rider()
	var at := _beside(city.map(), touched.body_position(), ContactPoint.body_reach(touched))
	player.global_position = at
	director.contact().complete_now()
	t.check(_task_guard() == null and guard.is_gone(),
			"out of her view the waiting guard is taken out of the world")
	var warning: PendingWarning = null
	for pending in RunCity.events(city).pending_warnings():
		if pending.row() == Shipped.rows().task_guard_sent():
			warning = pending
	t.check(warning != null and is_equal_approx(warning.row().warned_for(), Tuning.WARNING_ALONE_MAX)
			and warning.row().starts_by(PursuitSpec.Start.ARRIVES_CHASING),
			"and sent at her under a %.1fs badge, to arrive charging"
			% (warning.row().warned_for() if warning else -1.0))
	_tear_down(player, director, city)

## **Half in her sight, the done task's order waits** (feathery-lynx #581: the bottom corners
## the joystick's controls cover are not in sight; bouncy-owl #1774: a charger already in the
## world warns her where she can see him; inbox #764 in minty-lemur: a second's warning in
## sight, or a second's badge when he is not visible; olive-hedgehog #598: nothing vanishes
## while any of it is drawn). She touches the roadblock with the waiting guard's warning picture
## (`EventInstance.warning_rect()`) inside the camera's view, 10px into its bottom-left corner:
## in the joystick scheme, whose controls cover that corner, he is neither set on her nor taken
## away, and the order is asked again each tick (`ResistanceDirector.tick()`), so once the view
## moves to have all of his warning in sight he warns her standing where he is. In the tap
## scheme, under the same view, he warns her at once. And with his warning picture 10px past the
## view's left side, in either scheme, he waits too, until the view has left all of him behind,
## when he is sent at her under a badge.
func _test_half_in_her_sight_the_done_task_waits(t: TestRunner) -> void:
	for case: String in ["joystick corner", "tap corner", "past the edge"]:
		var city := _build_city(t, SEED)
		var director := _start_the_day(t, city, SEED)
		var player := _rig_player(t, director, director.contact_position())
		_view = Rect2()
		var mark := director.current_step()
		if mark:
			director.contact().complete_now()
		var step := director.current_step()
		var guard: EventInstance = _task_guard()
		t.check(step != null and guard != null and guard.is_waiting(),
				"(%s) the task offers a roadblock, guarded by a waiting guard" % case)
		if step == null or guard == null:
			_tear_down(player, director, city)
			return
		var touched: EventInstance = director.rider()
		player.global_position = _beside(city.map(), touched.body_position(),
				ContactPoint.body_reach(touched))
		var cover := TouchCover.joystick()
		var joystick := case == "joystick corner"
		var warning := guard.warning_rect()
		var size := Tuning.VIEW_HALF_EXTENT * 2.0
		var corner_width := cover.left_corner().end.x * size.x / cover.design_box().x
		var camera := Rect2(Vector2(warning.position.x + 10.0 - corner_width,
				warning.end.y + 2.0 - size.y), size)
		if case == "past the edge":
			camera = Rect2(Vector2(warning.position.x + 10.0, warning.get_center().y - size.y * 0.5),
					size)
		_seen_through.look(camera, cover if joystick else null)
		t.check(camera.intersects(warning) and not camera.encloses(warning) \
				if case == "past the edge" else camera.encloses(warning),
				"(%s) his warning picture is on the camera's view (%s in %s)" % [case, warning, camera])
		director.contact().complete_now()
		if case == "tap corner":
			t.check(not guard.is_gone() and guard.is_standing_for_its_notice(),
					"(tap corner) under the same view, he warns her at once, standing where he is")
			_tear_down(player, director, city)
			continue
		t.check(_task_guard() == guard and not guard.is_gone() and guard.is_waiting()
				and _sent_guards_warning(city) == null,
				"(%s) not all of his warning in her sight, he is neither set on her nor sent" % case)
		director.tick(STEP)
		t.check(guard.is_waiting() and not guard.is_gone(), "(%s) and goes on waiting a tick on" % case)
		if joystick:
			_seen_through.look(Rect2(camera.position - Vector2(20.0, 0.0), size), cover)
			director.tick(STEP)
			t.check(not guard.is_gone() and guard.is_standing_for_its_notice(),
					"(joystick corner) once all of his warning is in sight, he warns her standing where he is")
		else:
			_seen_through.look(Rect2(warning.end + Vector2(400.0, 400.0), size), null)
			director.tick(STEP)
			t.check(guard.is_gone() and _sent_guards_warning(city) != null,
					"(past the edge) once the view has left all of him, he is sent at her under a badge")
		_tear_down(player, director, city)

## How long one of this suite's hand-stepped director ticks is, in seconds.
const STEP := 1.0 / 60.0

## The badge day 13's sent task guard comes under
## (`EventCatalogue.task_guard_sent()`), or null.
static func _sent_guards_warning(city: City) -> PendingWarning:
	for pending in RunCity.events(city).pending_warnings():
		if pending.row() == Shipped.rows().task_guard_sent():
			return pending
	return null

## **A guard already warning her when she finishes the task is set on her too** — left to his own
## warning by radius, she could walk out of it and he would never come *(inbox #651 follow-up, the
## player: "as long as he starts pursuing when you hit the task it's fine")*. She comes inside his
## radius and outside his stand-off along a clear line, so he warns; the task is done; she walks
## straight away from him, and he still charges.
func _test_a_guard_warning_her_when_the_task_is_done_still_charges(t: TestRunner) -> void:
	var city := _build_city(t, SEED)
	var director := _start_the_day(t, city, SEED)
	var player := _rig_player(t, director, director.contact_position())
	var mark := director.current_step()
	if mark:
		director.contact().complete_now()
	var step := director.current_step()
	var guard: EventInstance = _task_guard()
	t.check(step != null and guard != null and guard.is_waiting(), "a waiting guard at the roadblock")
	if step == null or guard == null:
		_tear_down(player, director, city)
		return
	var map := city.map()
	var standoff := PursuitSpec.standoff(guard.row().chase_speed(), guard.row().standoff_reach())
	var away := Vector2.ZERO
	var her := Vector2.INF
	var where := RunCity.events(city).world.where_she_is()
	var told_before := where.at()
	for i in 16:
		var dir := Vector2.RIGHT.rotated(TAU * i / 16.0)
		var at := guard.global_position + dir * 150.0
		var far := guard.global_position + dir * 1200.0
		# Clear as he sees it (his notice asks `EventInstance._clear_line_to()`, and
		# `sight_line_to_her()` answers along the same line), the band and the bodies round it in the
		# way included, which the map's own line does not know of.
		where.tell(at)
		if map.is_walkable(map.world_to_tile(at)) and guard.sight_line_to_her() != Vector2.ZERO:
			her = at
			away = dir
			break
	where.tell(told_before)
	t.check(her != Vector2.INF, "there is open ground 150px from him to warn her on")
	if her == Vector2.INF:
		_tear_down(player, director, city)
		return
	_view = Rect2(guard.global_position - Vector2(64.0, 64.0), Vector2(128.0, 128.0))
	RunCity.events(city).world.where_she_is().tell(her)
	guard.step(0.1)
	t.check(guard.is_telegraphing() and guard.warns_by_radius(),
			"150px from him, outside his %.0fpx stand-off, he warns her" % standoff)
	player.global_position = her
	director.contact().complete_now()
	var charged := false
	var walked := 0.0
	while walked < 10.0 and not charged and not guard.is_gone():
		her += away * Tuning.WALK_SPEED * 0.05
		RunCity.events(city).world.where_she_is().tell(her)
		guard.step(0.05)
		walked += 0.05
		charged = not guard.is_waiting() and not guard.is_telegraphing()
	t.check(charged, "the task done, he charges her even as she walks away (after %.1fs)" % walked)
	_tear_down(player, director, city)

## **With a building between them, he walks round it to her.** On drawn streets (`StreetMap.full()`,
## the guard stood on by the event manager over them, `StreetEvents.over()`), the task's guard
## (`spawn_extra()`) stands on the sidewalk north of `ACROSS_BLOCK` and she on the sidewalk south of it,
## the block's building across his straight line, and he is set on her (`notice_her_at()`): a spot
## from which a chase straight at her, sliding along walls (`Navigator.step()`, as a man on foot), never
## comes within his stand-off of her, and which she could walk to from him (both premises are checked),
## and he reaches her stand-off within the time his walk to her takes at his speed, his notice and a
## margin on top. Nothing of the day is asked of the city, so no seed is pinned.
func _test_the_guard_walks_round_a_building_to_her(t: TestRunner) -> void:
	var map := StreetMap.full()
	var run := RunCity.started_run(RUN_SEED)
	var events := StreetEvents.over(t, map, run, DayStreets.new())
	var block := Lattices.game().block_rect(ACROSS_BLOCK)
	var from := map.tile_to_world(Vector2i(block.position.x + block.size.x / 2, block.position.y - 2))
	var at := map.tile_to_world(Vector2i(block.position.x + block.size.x / 2, block.end.y + 1))
	var guard := events.spawn_extra(Shipped.rows().task_guard(), from)
	var standoff := PursuitSpec.standoff(guard.row().chase_speed(), guard.row().standoff_reach())
	# His walk to her goes round what stops a figure on foot today, as his sweep does.
	var walk := map.walk_field(map.world_to_tile(from), map.tiles_shut_to(Mover.TODAY))
	var tiles_to_her := map.distance_at(walk, map.world_to_tile(at))
	t.check(map.is_walkable(map.world_to_tile(from)) and map.reaches(walk, map.world_to_tile(at))
			and not map.clear_line(from, at)
			and not _a_straight_chase_reaches(map, from, at, standoff, guard.row().chase_speed()),
			"(round a building) she can walk to a spot with a building across his straight line, where a straight chase stalls")
	guard.notice_her_at(at)
	var allowed := guard.telegraphs_for() + tiles_to_her * Tuning.TILE_SIZE \
			/ guard.row().chase_speed() * 1.5 + 2.0
	var start := from.distance_to(at)
	var nearest := start
	var walked := 0.0
	var lethal := false
	while walked < allowed and not lethal and not guard.is_gone():
		events.world.where_she_is().tell(at)
		guard.step(0.1)
		walked += 0.1
		nearest = minf(nearest, guard.global_position.distance_to(at))
		lethal = guard.is_lethal_at(at)
	t.check(lethal or nearest <= standoff + 1.0,
			("(round a building) he walks round it from %.0fpx away to her stand-off within %.1fs " +
			"(a walk of %d tiles; nearest %.0fpx, stand-off %.0fpx, caught %s, %.1fs)")
			% [start, allowed, tiles_to_her, nearest, standoff, lethal, walked])
	events.free()

## Whether a chase straight at `to` from `from`, sliding along walls as every pursuer's step does
## (`Navigator.step()`, a man on foot), ever comes within `standoff` of it in 30s at `speed`, in
## steps of a tenth of a second.
static func _a_straight_chase_reaches(map: CityMap, from: Vector2, to: Vector2,
		standoff: float, speed: float) -> bool:
	var at := from
	var navigator := Navigator.new(map)
	var chaser := Mover.on_foot(EventInstance.FIGURE_RADIUS)
	for i in 300:
		var toward := to - at
		if toward.length() <= standoff:
			return true
		var step := toward.normalized() * minf(speed * 0.1, toward.length())
		at += navigator.step(at, step, chaser)
	return false

## Walkable, open, unobstructed ground within `reach` of `body`, nearest the reach's edge first —
## where she stands to touch it — or `Vector2.INF`.
static func _beside(map: CityMap, body: Vector2, reach: float) -> Vector2:
	var centre := map.world_to_tile(body)
	var best := Vector2.INF
	var best_distance := -1.0
	for dy in range(-5, 6):
		for dx in range(-5, 6):
			var tile := centre + Vector2i(dx, dy)
			var spot := map.tile_to_world(tile)
			var distance := spot.distance_to(body)
			if distance > reach - 4.0 or distance <= best_distance or not map.is_walkable(tile) \
					or map.is_closed(tile) or map.is_obstructed(tile):
				continue
			best = spot
			best_distance = distance
	return best

## **Day 13's own roadblock is one the day placed, close by** (inbox #1185 in gentle-owl), or one of the day's
## events swapped for one out of her sight. She reads the mark where it stands, with the 640x360
## view round her answering what is on screen.
func _test_the_roadblock_is_placed_under_the_rules_close_by(t: TestRunner, seed_value: int) -> void:
	var city := _build_city(t, seed_value)
	var director := _start_the_day(t, city, seed_value)
	var player := _rig_player(t, director, director.contact_position())
	var her := player.global_position
	_view = Rect2(her - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
	var map := city.map()
	var mark := director.current_step()
	var plans_before := RunCity.events(city).plans().size()
	if mark:
		director.contact().complete_now()
	var roadblock: EventInstance = director.rider()
	t.check(roadblock != null and roadblock.row_id() == "roadblock",
			"seed %d: reading the mark offers a roadblock" % seed_value)
	if roadblock == null:
		_tear_down(player, director, city)
		return
	var plans := RunCity.events(city).plans()
	# Found: one of the day's own roadblocks, placed and unspent and not the wall's or a door's, is
	# what the task rides. Swapped: a plan the walk gained as she read the mark is the roadblock,
	# across a section whose content, if it held any, is spent; the units drawn round where she
	# read it and round the section add their own plans beside it. Neither holds for a roadblock
	# added outside the day's plan, which is no plan at all.
	var found := false
	for index in plans_before:
		var plan := plans[index]
		found = found or (plan.is_placed() and not plan.is_spent() and not plan.is_in_the_wall()
				and not plan.is_door() and RunCity.events(city).event_of(plan) == roadblock)
	var swapped := false
	for index in range(plans_before, plans.size()):
		swapped = swapped or RunCity.events(city).event_of(plans[index]) == roadblock
	t.check(found or swapped,
			"seed %d: it is a roadblock the day placed, or one put across a section in place of what it held"
			% seed_value)
	var away := roadblock.global_position.distance_to(her)
	# A found one she touches from ground her paths reach within the widest ring, a tile and a half
	# from its body at most; a section the swap takes is the nearest along her paths, however far.
	var widest: float = MarkReach.widest(Lattices.game())
	var touch := EventPlan.new(roadblock.row(), Vector2.ZERO).blocking_radius() \
			+ Tuning.TILE_SIZE * 2.0
	t.check(swapped or away <= widest + touch,
			"seed %d: a found one is close by, %.0fpx from where she read the mark (within %.0fpx)"
			% [seed_value, away, widest + touch])
	if swapped:
		var box := EventFootprints.footprint_of(roadblock.row())
		t.check(not _view.intersects(Rect2(roadblock.global_position + box.position, box.size)),
				"seed %d: no part of a swapped one is in her view when it is put there"
				% seed_value)
	var guard := _task_guard()
	t.check(guard != null and not _guard_in_view(guard.global_position),
			"seed %d: nor any part of the guard set with it" % seed_value)
	t.check(map.is_obstructed(map.world_to_tile(roadblock.body_position())),
			"seed %d: its body stands in the way of a walker" % seed_value)
	var reached := _walkable_from(map, her)
	t.check(reached.has(map.world_to_tile(map.doorstep_world_position())),
			"seed %d: with it standing she can still walk home from where she read the mark"
			% seed_value)
	var calm_reached := false
	for tile in map.calm_tiles():
		if reached.has(tile):
			calm_reached = true
			break
	t.check(calm_reached, "seed %d: and to a calm area" % seed_value)
	_tear_down(player, director, city)

## **With no roadblock close by, the nearest off-screen route-adjacent section takes one, its whole
## content replaced** (inbox #1185 in gentle-owl: "if we don't find one closeby we swap one off screen route
## adjacent event with a roadblock", "it replaces the content of the section with the roadblock"):
## every roadblock the day placed is spent before she reads the mark, so the task can only swap. The
## roadblock stands across a route-adjacent section of the day's locations, out of her view, and the
## section is taken (what it held is `_test_a_swap_replaces_what_the_section_holds`'s). The view is
## `SWAP_VIEW_HALF_EXTENT` each way, so the nearest sections along her paths are in it.
const SWAP_VIEW_HALF_EXTENT := Vector2(900.0, 900.0)

func _test_with_none_close_by_a_section_is_taken(t: TestRunner) -> void:
	var city := _build_city(t, SEED)
	var director := _start_the_day(t, city, SEED)
	var player := _rig_player(t, director, director.contact_position())
	var her := player.global_position
	# A view wider than the screen, so the sections nearest her are in it and the one taken has to
	# be found past them.
	_view = Rect2(her - SWAP_VIEW_HALF_EXTENT, SWAP_VIEW_HALF_EXTENT * 2.0)
	var map := city.map()
	for plan in RunCity.events(city).plans():
		if plan.row_id() == "roadblock" and not plan.is_door() and not plan.is_in_the_wall():
			plan.spend()
	var locations := RunCity.events(city).walk_events().locations()
	t.check(locations != null, "(swap) the walk has the day's locations")
	if locations == null:
		_tear_down(player, director, city)
		return
	var open_before := locations.sections_in(PlacementView.View.ROUTE_ADJACENT)
	if director.current_step():
		director.contact().complete_now()
	var roadblock: EventInstance = director.rider()
	t.check(roadblock != null and roadblock.row_id() == "roadblock",
			"(swap) with none close by, reading the mark still offers a roadblock")
	if roadblock == null:
		_tear_down(player, director, city)
		return
	var taken: Location = null
	for section in open_before:
		if section.is_taken() and section.tiles().has_point(map.world_to_tile(roadblock.body_position())):
			taken = section
	t.check(taken != null, "(swap) it stands across a route-adjacent section, which is taken for the day")
	var box := EventFootprints.footprint_of(roadblock.row())
	t.check(not _view.intersects(Rect2(roadblock.global_position + box.position, box.size)),
			"(swap) no part of it is in her view when it is put there")
	_tear_down(player, director, city)

## **A section taken across the city is confirmed** (`ResistanceDirector._section_to_swap()`,
## `WayConfirmation`): every roadblock the day placed is spent and every route-adjacent section but
## one far from her and from her door is taken already, so the task takes that one, over the whole
## city. The dawn draws no unit, so the ground between home and that section has not drawn when
## she reads the mark; by the time the roadblock stands across it, the units along a way from home
## to ground she touches the section from have drawn (a tile of the section the walk's reach
## reaches), so no unit drawn later can shut the way.
func _test_a_section_across_the_city_is_confirmed(t: TestRunner) -> void:
	var city := _build_city(t, SEED)
	var director := _start_the_day(t, city, SEED)
	var player := _rig_player(t, director, director.contact_position())
	var her := player.global_position
	_view = Rect2(her - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
	var map := city.map()
	for plan in RunCity.events(city).plans():
		if plan.row_id() == "roadblock" and not plan.is_door() and not plan.is_in_the_wall():
			plan.spend()
	var walk := RunCity.events(city).walk_events()
	var units := walk.unit_draw().units()
	var locations := walk.locations()
	var def := Shipped.rows().by_id("roadblock").for_day(DAY)
	var home := map.doorstep_world_position()
	# The route-adjacent section a roadblock stands across that is farthest from her and from her
	# door, on ground whose unit has not drawn and the walk's reach reaches.
	var chosen: Location = null
	var chosen_distance := 0.0
	for section in locations.sections_in(PlacementView.View.ROUTE_ADJACENT):
		var centre := section.centre()
		var distance := minf(centre.distance_to(her), centre.distance_to(home))
		if distance <= chosen_distance or units.undrawn_within(centre, 1.0).is_empty() \
				or not walk.reach().reaches(map.world_to_tile(centre)) \
				or EventScheduler.across_the_section(def, GamePlanBuilder.over(map), map, section,
						RandomNumberGenerator.new()) == null:
			continue
		chosen = section
		chosen_distance = distance
	t.check(chosen != null and chosen_distance > MarkReach.widest(Lattices.game()),
			"(across) a route-adjacent section on undrawn ground stands %.0fpx from her and "
			% chosen_distance + "from her door, past the widest ring a roadblock is looked for in")
	if chosen == null:
		_tear_down(player, director, city)
		return
	for section in locations.sections_in(PlacementView.View.ROUTE_ADJACENT):
		if section != chosen:
			locations.assign(section, EventPlan.new(def, section.centre()))
	if director.current_step():
		director.contact().complete_now()
	var roadblock: EventInstance = director.rider()
	t.check(roadblock != null and chosen.tiles().has_point(map.world_to_tile(roadblock.body_position())),
			"(across) the roadblock stands across that section")
	var confirmed := false
	var tiles := chosen.tiles()
	for y in range(tiles.position.y, tiles.end.y):
		for x in range(tiles.position.x, tiles.end.x):
			confirmed = confirmed or _the_way_has_drawn(city, Vector2i(x, y))
	t.check(confirmed,
			"(across) and the units along a way from home to ground she touches it from have drawn")
	_tear_down(player, director, city)

## Whether the ground along a way from home to `tile` has drawn, as a place the director confirmed
## has it (`WayConfirmation`): no undrawn unit of the day lies within `UnitDraw.draw_ahead()` of
## every `WayConfirmation.STEP`th tile of a shortest way from home over the walk's reach
## (`DayReach.way_from_home()`), nor of `tile` itself. False where the walk's reach has no way.
static func _the_way_has_drawn(city: City, tile: Vector2i) -> bool:
	var walk := RunCity.events(city).walk_events()
	var units := walk.unit_draw().units()
	var way := walk.reach().way_from_home(tile)
	if way.is_empty():
		return false
	var asked: Array[Vector2i] = [tile]
	for k in range(0, way.size(), WayConfirmation.STEP):
		asked.append(way[k])
	for at in asked:
		if not units.undrawn_within(city.map().tile_to_world(at), UnitDraw.draw_ahead(Lattices.game())) \
				.is_empty():
			return false
	return true

## **A swap replaces what the section holds, and leaves no mark of it on the map** (inbox #1185 in gentle-owl: "it
## replaces the content of the section with the roadblock"): every roadblock the day placed is spent,
## and she reads the mark where it stands, her screen round her. A route-adjacent section out of
## that view holds one of the day's solid bodies and none of the city's fixed parts, and every other
## route-adjacent section is taken already, as the roadblock phase takes its own, so it is the
## section the task takes, however far. Everything it held is spent, and the map's record of what
## stands is the record from before with the held plans' bodies given back and the roadblock's own
## body laid: no tile left shut or obstructed by anything that is gone.
func _test_a_swap_replaces_what_the_section_holds(t: TestRunner) -> void:
	var city := _build_city(t, SEED)
	var director := _start_the_day(t, city, SEED)
	var player := _rig_player(t, director, director.contact_position())
	var her := player.global_position
	_view = Rect2(her - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
	var map := city.map()
	# Every unit drawn first, as a walk that came near each would have drawn it: the section is
	# chosen by what it holds, and the swap draws the section's surroundings before it stands its
	# roadblock (`EventsAhead.swap_in_a_section()`), which this way draws nothing the record from
	# before would not have.
	RunCity.events(city).draw_the_ground_round(Vector2.ZERO, INF)
	for plan in RunCity.events(city).plans():
		if plan.row_id() == "roadblock" and not plan.is_door() and not plan.is_in_the_wall():
			plan.spend()
	var walk := RunCity.events(city).walk_events()
	var def := Shipped.rows().by_id("roadblock").for_day(DAY)
	var chosen: Location = null
	var held: Array[EventPlan] = []
	# Well clear of her screen, the section and anything standing in it.
	var seen := _view.grow(Tuning.TILE_SIZE * 4.0)
	for section in walk.locations().sections_in(PlacementView.View.ROUTE_ADJACENT):
		if seen.intersects(map.tile_rect_to_world(section.tiles())) \
				or EventScheduler.across_the_section(def, GamePlanBuilder.over(map), map, section,
						RandomNumberGenerator.new()) == null:
			continue
		var holds := walk.placed_within(map.tile_rect_to_world(section.tiles()))
		var solid := false
		var fixed := false
		for plan in holds:
			solid = solid or plan.obstructs()
			fixed = fixed or plan.is_a_fixed_part()
		if not solid or fixed:
			continue
		chosen = section
		held = holds
		break
	t.check(chosen != null and not held.is_empty(),
			"(content) a route-adjacent section holds one of the day's solid bodies (%d held)"
			% held.size())
	if chosen == null:
		_tear_down(player, director, city)
		return
	# Every other route-adjacent section is taken already, as dawn's roadblocks take theirs, so the
	# one chosen is the only section the task can put its roadblock across.
	var locations := walk.locations()
	for section in locations.sections_in(PlacementView.View.ROUTE_ADJACENT):
		if section != chosen:
			locations.assign(section, EventPlan.new(def, section.centre()))
	# A body is recorded under its plan and, while it is in the world, under its instance too.
	var expected := map.copy()
	for plan in held:
		expected.release_obstruction(plan.get_instance_id())
		var instance := RunCity.events(city).event_of(plan)
		if instance:
			expected.release_obstruction(instance.get_instance_id())
	if director.current_step():
		director.contact().complete_now()
	var roadblock: EventInstance = director.rider()
	t.check(roadblock != null and chosen.tiles().has_point(map.world_to_tile(roadblock.body_position())),
			"(content) the roadblock stands across that section")
	var all_spent := true
	for plan in held:
		all_spent = all_spent and plan.is_spent()
	t.check(all_spent, "(content) everything the section held is spent (%d)" % held.size())
	var actual := map.copy()
	for plan in RunCity.events(city).plans():
		if roadblock != null and RunCity.events(city).event_of(plan) == roadblock:
			actual.release_obstruction(plan.get_instance_id())
			actual.release_obstruction(roadblock.get_instance_id())
	t.check(actual.obstructed_tiles() == expected.obstructed_tiles() \
			and actual.soft_sealed_tiles() == expected.soft_sealed_tiles(),
			"(content) the map keeps no body or shut tile of anything the section held")
	_tear_down(player, director, city)

## **A garbage heap keeps him from no place** (`Mover.put_down()`): the same city's day 13 twice, the second time with a
## body that gives way on the tile he stood on and one across his line to the roadblock, recorded before she reads the
## mark as a large heap's tiles are (`City._add_garbage()`). He stands where he stood.
func _test_a_heap_keeps_him_from_no_place(t: TestRunner) -> void:
	var stood := Vector2i.ZERO
	var across := Vector2i.ZERO
	var rode := Vector2.INF
	for heaped: bool in [false, true]:
		var city := _build_city(t, SEED)
		var director := _start_the_day(t, city, SEED)
		var player := _rig_player(t, director, director.contact_position())
		_view = Rect2(player.global_position - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
		var map := city.map()
		if heaped:
			var under: Array[Vector2i] = [stood]
			var between: Array[Vector2i] = [across]
			map.obstruct_tiles(1, under, true)
			map.obstruct_tiles(2, between, true)
		if director.contact():
			director.contact().complete_now()
		var guard := _task_guard()
		var rider := director.rider()
		t.check(guard != null and rider != null, "(heap) the task rides a roadblock, guarded")
		if guard == null or rider == null:
			_tear_down(player, director, city)
			return
		if not heaped:
			stood = map.world_to_tile(guard.global_position)
			rode = rider.body_position()
			across = map.world_to_tile(rode.lerp(guard.global_position, 0.75))
			t.check(across != stood and not map.is_obstructed(across) and not map.is_obstructed(stood),
					"(heap) there is open ground for one under him and one across his line (%s, %s)" % [stood, across])
		else:
			t.check(rider.body_position() == rode and map.world_to_tile(guard.global_position) == stood,
					"(heap) with a heap under him and one across his line he stands where he stood (%s, without %s)"
					% [map.world_to_tile(guard.global_position), stood])
		_tear_down(player, director, city)

## Every tile she can walk to from `from` today, around every closure, sealed way and standing body.
static func _walkable_from(map: CityMap, from: Vector2) -> Dictionary:
	var start := map.world_to_tile(from)
	var reached := {start: true}
	var queue: Array[Vector2i] = [start]
	var head := 0
	while head < queue.size():
		var tile: Vector2i = queue[head]
		head += 1
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := tile + side
			if reached.has(next) or not map.in_bounds(next) or not map.is_walkable(next) \
					or map.is_closed(next) or map.soft_sealed_tiles().has(next) \
					or map.is_obstructed(next):
				continue
			reached[next] = true
			queue.append(next)
	return reached

## Stands her beside a live roadblock other than `guarded`, the one the guard stands over, where
## the red arrow points at it once it has settled from there, and answers it; null when no live
## roadblock has such a spot. Only where the street runs on past the roadblock on its far side from
## her (`_a_street_beyond()`), where its guard stands. Each try settles the arrow the way `main`'s ticks do
## (`_settle_the_arrow()`), so whatever the arrow's choices do to the guard on the way, they do here.
## `accept`, when given, is the premise the caller's case needs of the roadblock (it is handed the
## roadblock and answers whether it will do): a roadblock it refuses is passed over.
func _her_way_to_another_roadblock(director: ResistanceDirector, player: Stroller,
		guarded: EventInstance, accept := Callable()) -> EventInstance:
	var map := _city.map()
	for roadblock in ResistanceReads.answering(RunCity.events(_city), director.current_step()):
		if roadblock == guarded or (accept.is_valid() and not accept.call(roadblock)):
			continue
		for tile in _spots_to_walk_up_from(map, roadblock):
			player.global_position = map.tile_to_world(tile)
			_settle_the_arrow(director)
			if ResistanceReads.pointed_at(director, [roadblock] as Array[EventInstance]) == roadblock:
				return roadblock
	return null

## Where she may stand to walk up to `roadblock`, nearest the try order first: open ground out along
## the streets from it, far enough out that the band round it is mostly out of his trigger range of
## her, so a spot for him is found at once when nothing is in view, and only where the street runs on
## past it on its far side from her (`_a_street_beyond()`), where its guard stands.
func _spots_to_walk_up_from(map: CityMap, roadblock: EventInstance) -> Array[Vector2i]:
	var centre := map.world_to_tile(roadblock.body_position())
	var spots: Array[Vector2i] = []
	for radius: int in [12, 10, 14, 8, 16, 6]:
		for offset: Vector2i in [Vector2i(radius, 0), Vector2i(-radius, 0), Vector2i(0, radius),
				Vector2i(0, -radius)]:
			var tile := centre + offset
			if not map.is_walkable(tile) or map.is_obstructed(tile) or map.is_closed(tile) \
					or not _a_street_beyond(map, centre, -offset / radius):
				continue
			spots.append(tile)
	return spots

## Whether two roadblocks stand on one street line: their streets run the same way along the same
## line of the lattice, so from out along it one stands behind the other.
static func _on_one_street_line(map: CityMap, a: Vector2, b: Vector2) -> bool:
	var first := map.street_network().segment_containing(map.world_to_tile(a))
	var second := map.street_network().segment_containing(map.world_to_tile(b))
	if first == null or second == null or first.horizontal != second.horizontal:
		return false
	return first.a.y == second.a.y if first.horizontal else first.a.x == second.a.x

## Whether the street through a roadblock at `centre` runs on in `direction` to ground a guard may
## stand on past its band, out to `ResistanceDirector.task_guard_farthest()`, with a clear line back
## to it: a far side with room for him on the ring a move takes while the band is in her view. Asked
## of the city's siting (`SpawnSiting.CONTACT_GROUND`), the ground a guard's spot is asked of, and
## of the line his notice takes (`CityMap.clear_line()`, which anything standing between hides). And ground in the
## band itself on that side, where he stands once nothing is in her view: a street held for the day right behind
## the roadblock has none, and he stands on the ring there.
func _a_street_beyond(map: CityMap, centre: Vector2i, direction: Vector2i) -> bool:
	var siting: SpawnSiting = RunCity.spawn_siting(_city)
	var ground := siting.ask_of_ground(ResistanceDirector.GUARD_BOX)
	var body := map.tile_to_world(centre)
	var across := Vector2i(direction.y, direction.x)
	# Past the view a move's band test sets (the band's edge) and the guard's own half-width.
	var reach := ContactPoint.REACH + 110.0
	var robbery := Shipped.rows().by_id("alley_robbery")
	var nearest := robbery.notice_within() + reach + 14.0
	var in_the_band := false
	var reaches := ResistanceDirector.task_guard_farthest(Shipped.rows(), reach)
	var k := 1
	while map.in_bounds(centre + direction * k) \
			and map.tile_to_world(centre + direction * k).distance_to(body) <= reaches:
		# The whole tile past that, as wide along the street as the lattice lays it.
		var out_tile := map.tile_rect_to_world(Rect2i(centre + direction * k, Vector2i.ONE))
		var near_edge := map.tile_to_world(centre + direction * k).distance_to(body) \
				- absf(Vector2(direction).dot(out_tile.size)) * 0.5
		k += 1
		var off := map.tile_to_world(centre + direction * (k - 1)).distance_to(body)
		if off >= robbery.core_within() + reach and off <= robbery.notice_within():
			in_the_band = in_the_band or siting.allows_every(SpawnSiting.CONTACT_GROUND, ground,
					map.tile_to_world(centre + direction * (k - 1)))
		if near_edge < nearest or not in_the_band:
			continue
		for side in range(-3, 4):
			var tile := centre + direction * (k - 1) + across * side
			var spot := map.tile_to_world(tile)
			if map.in_bounds(tile) and spot.distance_to(body) <= reaches \
					and siting.allows_every(SpawnSiting.CONTACT_GROUND, ground, spot) \
					and map.clear_line(body, spot, Mover.on_foot()):
				return true
	return false

## Runs the arrow to rest the way the game does: the
## physics ticks `main` runs (`ResistanceDirector.tick()`) sweep the walking fields a slice at a time,
## choosing again as each finishes (`ResistanceReads.settle()`).
func _settle_the_arrow(director: ResistanceDirector) -> void:
	ResistanceReads.settle(director, 1.0 / Engine.physics_ticks_per_second)

## One of the arrow's choices, as `main`'s ticks make them: a tick of the director as long as the
## arrow's clock (`ResistanceDirector.ARROW_RETARGET_SECONDS`), which chooses again and asks the
## task's guard to follow it (`tick()`), and sweeps a slice of any field under way.
static func _choose_again(director: ResistanceDirector) -> void:
	director.tick(ResistanceDirector.ARROW_RETARGET_SECONDS)

## The task's guard as the street has him: the live `task_guard` among the city's instances
## (`EventManager.instances()`), or null once he is gone.
func _task_guard() -> EventInstance:
	for instance in RunCity.events(_city).instances():
		if instance.row_id() == Shipped.rows().task_guard() \
				.id() and not instance.is_gone():
			return instance
	return null

## The city of `seed_value` in a run of its own (`RunCity.started_run()`), so
## the steps done and the alleys used are this test's and gone with it.
func _build_city(t: TestRunner, seed_value: int) -> City:
	_run = RunCity.started_run(RUN_SEED)
	_city = RunCity.new_city(CITY_SCENE)
	t.add_child(_city)
	RunCity.build(_city, _run, CityGenerator.generate(seed_value, Lattices.game()))
	return _city

func _start_the_day(t: TestRunner, city: City, seed_value: int) -> ResistanceDirector:
	var done: Array[int] = []
	for step in ResistanceSteps.all():
		if step.day < DAY:
			done.append(step.index)
	var run: RunState = _run
	GivenRun.completed_steps(run, done)
	var state := run.attempt_spend().block_arcs()
	state.reset()
	state.begin_day(city.map().plans_by_block(), DAY)
	city.start_day(state, DAY, _rng(seed_value, "closures"))
	RunCity.events(city).start_day(DaySpec.for_day(DAY), _rng(seed_value, "events"), [], city.map().doorstep_world_position())
	var director := ResistanceDirector.new()
	t.add_child(director)
	director.set_process(false)
	director.setup(Shipped.rows(), city.map(), run, RunCity.events(city),
			city.streets(), city.fronts(), city, null,
			RunCity.spawn_siting(city))
	_seen_through = RunCity.events(city).visible_view()
	_seen_through.look(_view, null)
	director.set_sight(RunCity.events(city).visible_view())
	director.start_day(DAY, _rng(seed_value, "resistance"), 300.0)
	return director

## A Stroller at `at`, in the tree, its physics stepped by nobody, handed to `director` and the
## test city's events as `main` hands her (`ResistanceDirector.use_player()`,
## `EventManager.use_player()`).
func _rig_player(t: TestRunner, director: ResistanceDirector, at: Vector2) -> Stroller:
	var player := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	player.add_child(camera)
	t.add_child(player)
	player.set_physics_process(false)
	player.global_position = at
	director.use_player(player)
	RunCity.events(_city).use_player(player)
	return player

func _rng(seed_value: int, stream: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s%d:%d:%s" % [_streams, seed_value, DAY, stream])
	return rng

func _tear_down(player: Stroller, director: ResistanceDirector, city: City) -> void:
	player.free()
	director.free()
	city.free()
	_city = null
	_seen_through = null
