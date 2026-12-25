extends RefCounted
## The crowd whose unseen walkers go on by a plan moves every agent exactly as the crowd without plans.
##
## **A combined suite on real cities, because the guarantee is the whole tick's**: a plan is a promise that none
## of the questions a walker asks on a tick can get another answer, and the questions are asked of the curbs, the
## lights, the cars, the figures of the day, the bodies on its streets and the crowd's own box. The same crowd is
## stepped twice, with plans and without (`Crowd.use_plans()`), and every agent's place, speed and velocity are
## compared on every tick, and the picture of whoever is seen: which way he faces, and at which step. On red the first agent and tick that differ are named.
##
## **What the runs hold besides walking**, all of it in one run, each checked to have happened to a walker nobody
## sees, or the comparison would say nothing of it:
##
## - the crowd's box and the picture go as she would and cut away, as the opening shot does, from walkers who wait at a
##   curb: one whom the box leaves on a tick he rests on is recycled on a later one;
## - a figure walks among the crowd, stands, and walks again; one is set down on other ground, twice; one comes new;
##   and a vehicle as long as the fire truck, which is several bodies to who walks beside it, drives, stands and drives;
## - a body is stood on the streets and taken away;
## - somebody who walks, and somebody who stands, comes into the picture off a plan.
##
## **The picture is read off the agent's private `_picture`**: it is drawn and nothing else answers it.
##
## No player walks here: what her bump does to a walker is `test_lane_mover.gd`'s.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STEP := 1.0 / 30.0
## Day 1 is the densest crowd; day 9 has the region wall, so huts for walkers and gates for cars.
const DAYS: Array[int] = [1, 9]
const SEEDS: Array[int] = [4242, 24757]
## Long enough for a walker to go over whole tiles and wait at a curb.
const TICKS := 600
## Places and speeds are read to a sixteenth of a pixel, so that the last bit of a sum a platform rounds its own way
## is no difference.
const GRAIN := 16.0
## How many numbers of each agent are kept of a tick.
const KEPT := 6
## A body is stood on the streets on each of these ticks, before walkers of that moment, and taken away again after
## `BODY_STANDS_FOR` ticks: they come to it in one second, and others are still on their way when it goes.
const BODY_AT: Array[int] = [150, 380]
const BODY_STANDS_FOR := 60
## What has to have happened to a walker nobody sees, in all the runs together, with how often it did before any.
const LEFT_RESTING := "the box left somebody on a tick he rested on at a curb, who was recycled later"
const WALKED_INTO := "the figure that walks put somebody off"
const WALKED_INTO_AGAIN := "it did again once it had stood"
const SET_DOWN := "the figure set down on other ground put somebody off"
const NEW := "the one that came new put somebody off"
const LONG := "the long vehicle put somebody off"
const SEVERAL := "somebody walked within the notice of several bodies of the long vehicle"
const ROUND_THE_BODY := "somebody went round the body on the street"
const OVER_IT_LATER := "somebody walked where the body had stood once it was gone"
const CAME_ON_WALKING := "somebody walked into the picture off a plan"
const CAME_ON_STANDING := "somebody who stood by a plan came into the picture"
const CASES: Dictionary[String, int] = {CAME_ON_WALKING: 0, CAME_ON_STANDING: 0, LEFT_RESTING: 0, WALKED_INTO: 0, WALKED_INTO_AGAIN: 0, SET_DOWN: 0, NEW: 0, LONG: 0,
		SEVERAL: 0, ROUND_THE_BODY: 0, OVER_IT_LATER: 0}
## The least share of the ticks of walkers nobody sees that has to be gone on a plan.
const LEAST_SHARE := 0.65
## From these ticks on the picture cuts to where the crowd's box has just left somebody who waits at a curb, every
## `CUTS_AGAIN_AFTER` ticks until one of them rested on that tick: her walk alone leaves one in thousands of ticks.
const CUTS_FROM: Array[int] = [100, 500]
const CUTS_AGAIN_AFTER := 3
## A step longer than this is no walk: he was recycled.
const A_RECYCLE := 40.0
## How far off his line, in px, somebody is who goes round a body: more than a curb's place is off it.
const A_LANE_OVER := 12.0

func run(t: TestRunner) -> void:
	var cases := CASES.duplicate()
	for city_seed in SEEDS:
		var map := CityGenerator.generate(city_seed, Lattices.game())
		var run := RunCity.started_run(city_seed)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		var view := MovingView.new()
		var builder := RunCity.new_builder(map.lattice())
		builder.use_the_crowds_screen(view, CrowdTiming.new())
		RunCity.build(city, run, map, builder)
		for day in DAYS:
			var key := "%d:%d" % [city_seed, day]
			var planned := _run_the_day(city, city_seed, day, view, true)
			var whole := _run_the_day(city, city_seed, day, view, false)
			var difference := _first_difference(planned, whole)
			t.check(planned.trace.size() == TICKS and difference == "",
					"%s: a crowd that walks on plans moves exactly as one that does not %s" % [key, difference])
			for case: String in planned.cases:
				cases[case] += planned.cases[case]
			t.check(whole.on_a_plan == 0, "%s: nobody is on a plan in a crowd that lays none" % key)
			t.check(planned.on_a_plan >= LEAST_SHARE * planned.unseen,
					"%s: of the ticks of walkers nobody sees, %.0f%% at the least are gone on a plan (%d of %d)"
					% [key, LEAST_SHARE * 100.0, planned.on_a_plan, planned.unseen])
		city.free()
	for case: String in cases:
		t.check(cases[case] > 0, "in the runs %s (%d)" % [case, cases[case]])

# ------------------------------------------------------------------ the day ---

## Starts `day` on `city` with a crowd of its own fixed seed and steps it `TICKS` ticks, the crowd's box and the
## picture going her way from her doorstep.
func _run_the_day(city: City, city_seed: int, day: int, view: MovingView, with_plans: bool) -> WhatHappened:
	var map := city.map()
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	var closures := RandomNumberGenerator.new()
	closures.seed = hash("plans-closures:%d:%d" % [city_seed, day])
	city.start_day(state, day, closures)
	var events := RandomNumberGenerator.new()
	events.seed = hash("plans-events:%d:%d" % [city_seed, day])
	var consumed: Array[String] = []
	RunCity.events(city).start_day(DaySpec.for_day(day), events, consumed)
	var crowd := RunCity.crowd(city)
	crowd.use_plans(with_plans)
	var at := map.doorstep_world_position()
	view.look_at(at)
	var focus := FakeCrowdFocus.new(at)
	crowd.use_focus(null)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("plans-crowd:%d:%d" % [city_seed, day])
	crowd.start_day(day, rng, at)
	crowd.set_gates(city.streets().region_plan().gate_states())
	crowd.use_focus(focus)
	var figures := Figures.new(map, view)
	var happened := WhatHappened.new(crowd, map, view)
	var body: Array[Vector2i] = []
	var owner := 77
	for tick in range(1, TICKS + 1):
		at = _her_next_place(at, map, tick)
		if _is_time_to_cut(tick, happened.cases[LEFT_RESTING]):
			at = _past_somebody_who_waits(crowd, map, happened, at, tick)
		view.look_at(at)
		focus.move_to(at)
		if BODY_AT.has(tick):
			body = _tiles_ahead_of_the_unseen(crowd, map, view)
			map.obstruct_tiles(owner, body)
		if BODY_AT.has(tick - BODY_STANDS_FOR):
			map.release_obstruction(owner)
		figures.step(crowd, tick)
		happened.before_the_tick()
		crowd.step(STEP)
		happened.after_the_tick(tick, figures, body, BODY_AT.any(func(at_tick: int) -> bool:
			return tick >= at_tick and tick < at_tick + BODY_STANDS_FOR))
	figures.leave()
	return happened

## Where she would be a tick after `at`: walking to the middle of the city across the screen, then up or down it.
func _her_next_place(at: Vector2, map: CityMap, tick: int) -> Vector2:
	var middle := map.world_size() * 0.5
	var pace := Tuning.WALK_SPEED * STEP
	if tick <= TICKS / 2:
		return at + Vector2(pace if at.x < middle.x or tick > 1 and at.x < middle.x + pace else -pace, 0.0)
	return at + Vector2(0.0, pace if at.y < middle.y else -pace)

## Whether the picture cuts on this tick: `left` have been left resting so far, one owed from each of `CUTS_FROM`.
func _is_time_to_cut(tick: int, left: int) -> bool:
	return left < CUTS_FROM.size() and tick >= CUTS_FROM[left] and (tick - CUTS_FROM[left]) % CUTS_AGAIN_AFTER == 0

## A centre of the crowd's box that leaves a walker nobody sees who waits at a curb just past the edge he faces, another
## one on each tick where several wait; `at` where nobody does.
func _past_somebody_who_waits(crowd: Crowd, map: CityMap, happened: WhatHappened, at: Vector2, tick: int) -> Vector2:
	var out := Tuning.CROWD_FIELD_RADIUS + float(Tuning.TILE_SIZE)
	var inside := Rect2(Vector2.ZERO, map.world_size()).grow(-out)
	var behind: Array[Vector2] = []
	for agent in crowd.agents():
		var place := agent.position - agent.heading() * out
		if happened.waits_at_a_curb(agent) and inside.has_point(place):
			behind.append(place)
	return at if behind.is_empty() else behind[tick % behind.size()]

## A tile two ahead of each of the first twenty walkers nobody sees, along the way each is walking.
func _tiles_ahead_of_the_unseen(crowd: Crowd, map: CityMap, view: MovingView) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	for agent in crowd.agents():
		if agent.lane().kind() != CrowdAgent.Kind.WALKER or view.sees(agent):
			continue
		var tile := map.world_to_tile(agent.position + agent.heading() * 2.0 * float(Tuning.TILE_SIZE))
		if map.in_bounds(tile) and map.is_street(tile) and not tiles.has(tile):
			tiles.append(tile)
			if tiles.size() == 20:
				break
	return tiles

## Says which agent's which tick is the first to differ between the two runs, or nothing where none does.
func _first_difference(one: WhatHappened, other: WhatHappened) -> String:
	for tick in mini(one.trace.size(), other.trace.size()):
		if one.trace[tick] == other.trace[tick]:
			continue
		var here := one.trace[tick]
		var there := other.trace[tick]
		for i in mini(here.size(), there.size()):
			if here[i] != there[i]:
				var agent := i / KEPT
				return "(tick %d, agent %d, a %s: %s against %s)" % [tick + 1, agent, one.kind_of(agent),
						_said(here, agent), _said(there, agent)]
		return "(tick %d: %d numbers against %d)" % [tick + 1, here.size(), there.size()]
	return ""

func _said(kept: PackedInt32Array, agent: int) -> String:
	var at := agent * KEPT
	return "at (%.2f, %.2f), speed %.2f, going (%.2f, %.2f), picture %d" % [kept[at] / GRAIN, kept[at + 1] / GRAIN,
			kept[at + 2] / GRAIN, kept[at + 3] / GRAIN, kept[at + 4] / GRAIN, kept[at + 5]]

# -------------------------------------------------------------- what is handed in ---

## The picture the crowd is handed, centred where the case says: what a phone or a desktop shows, no more.
class MovingView extends CrowdView:
	const SHOWN := Vector2(640.0, 360.0)
	var _at := Vector2.ZERO

	func look_at(at: Vector2) -> void:
		_at = at

	## Overrides CrowdView.drawn_box.
	func drawn_box() -> Rect2:
		return Rect2(_at - SHOWN * 0.5, SHOWN).grow(DrawnView.MARGIN)

	## Overrides CrowdView.camera_square.
	func camera_square() -> Rect2:
		return Rect2(_at - Vector2(SHOWN.x, SHOWN.x) * 0.5, Vector2(SHOWN.x, SHOWN.x))

	## Whether any of `agent` may be in the picture, as the agent itself asks it.
	func sees(agent: CrowdAgent) -> bool:
		return drawn_box().intersects(Rect2(agent.position + CrowdAgent.DRAWN_REACH.position,
				CrowdAgent.DRAWN_REACH.size))

## The figures of the case, moves put on the map's list by hand: the crowd reads the move and never the event behind it.
class Figures extends RefCounted:
	## The person walks from the first of these ticks, stands from the second and walks on from the third.
	const WALKS_FROM := 40
	const STANDS_FROM := 240
	const WALKS_AGAIN_FROM := 275
	## The object is set down before somebody else on each of these, the first time new.
	const SET_DOWN_AT: Array[int] = [20, 200, 400]
	const COMES_NEW_AT := 260
	## The long vehicle comes behind somebody on each of these, drives his way at `DRIVES_AT` px a second for
	## `DRIVES_FOR` ticks and stands until the next.
	const LONG_AT: Array[int] = [60, 340]
	const DRIVES_FOR := 120
	const DRIVES_AT := 90.0
	## How far before somebody a figure is put, in px, and how fast the person walks.
	const BEFORE_HIM := 44.0
	const PACE := 160.0

	var person := MoveProposal.new()
	var object := MoveProposal.new()
	var newcomer := MoveProposal.new()
	var long := MoveProposal.new()
	var _drives := Vector2.ZERO
	var _map: CityMap
	var _view: MovingView
	## Whom the person has already met, by their place in the crowd, so that it goes on to the next one.
	var _met := {}
	var _put_before := 0

	func _init(map: CityMap, view: MovingView) -> void:
		_map = map
		_view = view
		for move: MoveProposal in [person, object, newcomer]:
			move.use_body_radius(EventInstance.FIGURE_RADIUS)
			move.be_walked_round(move != person)
		long.be_walked_round(true)

	func is_walking(tick: int) -> bool:
		return tick >= WALKS_FROM and tick < STANDS_FROM or tick >= WALKS_AGAIN_FROM

	## The figures' own step, before the crowd's, as the events step in the game.
	func step(crowd: Crowd, tick: int) -> void:
		if tick == WALKS_AGAIN_FROM:
			_met.clear()
		if tick == WALKS_FROM:
			_map.list_move(person, _before_somebody(crowd))
		elif is_walking(tick):
			person.place(person.stands_at().move_toward(_next_to_meet(crowd), PACE * STEP))
		if tick == SET_DOWN_AT[0]:
			_map.list_move(object, _before_somebody(crowd))
		elif SET_DOWN_AT.has(tick):
			object.place(_before_somebody(crowd))
		if tick == COMES_NEW_AT:
			_map.list_move(newcomer, _before_somebody(crowd))
		if LONG_AT.has(tick):
			_come_behind_somebody(crowd)
		elif LONG_AT.any(func(at: int) -> bool: return tick > at and tick < at + DRIVES_FOR):
			long.place(long.stands_at() + _drives * DRIVES_AT * STEP)

	## Puts the long vehicle behind a walker, facing his way, its nose a stride from him.
	func _come_behind_somebody(crowd: Crowd) -> void:
		var before := _before_somebody(crowd)
		for agent in crowd.agents():
			if _is_out_walking(agent) and before == agent.position + agent.heading() * BEFORE_HIM:
				_drives = agent.heading()
				var half := VehicleFootprint.of(&"fire_truck").half_extents(_drives)
				long.use_a_long_body(half, _drives)
				var at := agent.position - _drives * (half.x + BEFORE_HIM)
				if long.is_on_the_list():
					long.place(at)
				else:
					_map.list_move(long, at)
				return

	func leave() -> void:
		for move: MoveProposal in [person, object, newcomer, long]:
			_map.unlist_move(move)

	func has_met(index: int) -> void:
		_met[index] = true

	## A place on the way of a walker nobody sees who is walking, another one each time.
	func _before_somebody(crowd: Crowd) -> Vector2:
		_put_before += 1
		var left := _put_before * 7
		var at := Vector2.ZERO
		for agent in crowd.agents():
			if not _is_out_walking(agent):
				continue
			at = agent.position + agent.heading() * BEFORE_HIM
			left -= 1
			if left == 0:
				break
		return at

	func _next_to_meet(crowd: Crowd) -> Vector2:
		var nearest := INF
		var at := person.stands_at()
		var agents := crowd.agents()
		for i in agents.size():
			if _met.has(i) or not _is_out_walking(agents[i]):
				continue
			var far := agents[i].position.distance_to(person.stands_at())
			if far < nearest:
				nearest = far
				at = agents[i].position
		return at

	func _is_out_walking(agent: CrowdAgent) -> bool:
		return agent.lane().kind() == CrowdAgent.Kind.WALKER and not _view.sees(agent) \
				and agent.velocity() != Vector2.ZERO

# -------------------------------------------------------------- what is kept ---

## One run: every agent's place, speed and velocity on every tick, and how often each case came up for a walker nobody sees.
class WhatHappened extends RefCounted:
	var trace: Array[PackedInt32Array] = []
	## Ticks of walkers nobody sees, and how many of them were gone on a plan.
	var unseen := 0
	var on_a_plan := 0
	var cases: Dictionary[String, int] = CASES.duplicate()

	var _crowd: Crowd
	var _map: CityMap
	var _view: MovingView
	var _stood_at := PackedVector2Array()
	## Who the box had left at the end of the tick before, resting.
	var _left_resting := {}
	## Who was on a plan at the end of the tick before.
	var _by_a_plan := {}

	func _init(crowd: Crowd, map: CityMap, view: MovingView) -> void:
		_crowd = crowd
		_map = map
		_view = view

	func kind_of(index: int) -> String:
		return "walker" if _crowd.agents()[index].lane().kind() == CrowdAgent.Kind.WALKER else "car"

	func before_the_tick() -> void:
		_stood_at.clear()
		for agent in _crowd.agents():
			_stood_at.append(agent.position)

	func after_the_tick(tick: int, figures: Figures, body: Array[Vector2i], it_stands: bool) -> void:
		var kept := PackedInt32Array()
		var agents := _crowd.agents()
		for i in agents.size():
			var agent := agents[i]
			var going := agent.velocity()
			for number: float in [agent.position.x, agent.position.y, agent.speed(), going.x, going.y]:
				kept.append(roundi(number * GRAIN))
			kept.append(_shown(agent) if _view.sees(agent) else 0)
			_note_the_picture(i, agent)
			if agent.lane().kind() != CrowdAgent.Kind.WALKER or _view.sees(agent):
				_left_resting.erase(i)
				continue
			unseen += 1
			on_a_plan += int(agent.is_on_a_plan())
			_note_the_curb(i, agent)
			_note_the_figures(i, agent, tick, figures)
			_note_the_body(agent, body, it_stands)
		trace.append(kept)

	## The sector, the mirror and the frame an agent shows, as one number.
	func _shown(agent: CrowdAgent) -> int:
		return (agent._picture.x * 2 + agent._picture.y) * 1000 + agent._picture.z + 1

	func _note_the_picture(index: int, agent: CrowdAgent) -> void:
		if _by_a_plan.has(index) and _view.sees(agent) and agent.position.distance_to(_stood_at[index]) < A_RECYCLE:
			cases[CAME_ON_STANDING if agent.position == _stood_at[index] else CAME_ON_WALKING] += 1
		if agent.is_on_a_plan():
			_by_a_plan[index] = true
		else:
			_by_a_plan.erase(index)

	## The box has left him and he stands before a road where he stood: he rested on this tick, or he would be gone.
	func _note_the_curb(index: int, agent: CrowdAgent) -> void:
		if _left_resting.has(index) and agent.position.distance_to(_stood_at[index]) > A_RECYCLE:
			cases[LEFT_RESTING] += 1
		_left_resting.erase(index)
		if agent.position == _stood_at[index] and waits_at_a_curb(agent) and agent.lane().has_left_the_field():
			_left_resting[index] = true

	## Whether a walker nobody sees stands before a road, held at no door.
	func waits_at_a_curb(agent: CrowdAgent) -> bool:
		return agent.lane().kind() == CrowdAgent.Kind.WALKER and agent.velocity() == Vector2.ZERO \
				and not agent.lane().strategy().is_held_at_a_door() and not _view.sees(agent) and _comes_to_a_road(agent)

	func _comes_to_a_road(agent: CrowdAgent) -> bool:
		for tiles: int in [1, 2]:
			var ahead := agent.position + agent.heading() * float(tiles * Tuning.TILE_SIZE)
			if _map.tile_type_at_world(ahead) in [GameEnums.TileType.CROSSING, GameEnums.TileType.ROAD]:
				return true
		return false

	## A walker whom a figure has put off stands where the two bodies touch, to a hair: nothing else puts him there.
	func _note_the_figures(index: int, agent: CrowdAgent, tick: int, figures: Figures) -> void:
		for move: MoveProposal in [figures.person, figures.object, figures.newcomer, figures.long]:
			if not move.is_on_the_list():
				continue
			var touching := false
			var noticed := 0
			for place in move.body_places():
				var apart := agent.position.distance_to(move.stands_at() + place)
				noticed += int(apart < SeparationPass.NOTICE_REACH)
				touching = touching or absf(apart - agent.lane().shape().reach() - move.body_radius()) < 0.01
			cases[SEVERAL] += int(noticed > 1)
			if not touching:
				continue
			if move == figures.object:
				cases[SET_DOWN] += 1
			elif move == figures.newcomer:
				cases[NEW] += 1
			elif move == figures.long:
				cases[LONG] += 1
			elif figures.is_walking(tick):
				figures.has_met(index)
				if tick < Figures.STANDS_FROM:
					cases[WALKED_INTO] += 1
				else:
					cases[WALKED_INTO_AGAIN] += 1

	## One who goes round the body is off his own line, which the body stands on before him.
	func _note_the_body(agent: CrowdAgent, body: Array[Vector2i], it_stands: bool) -> void:
		if not it_stands:
			if body.has(_map.world_to_tile(agent.position)):
				cases[OVER_IT_LATER] += 1
			return
		var lane := agent.lane()
		if absf(lane.detour()) < A_LANE_OVER:
			return
		var on_his_line := Vector2(lane.lane_centre(), lane.position_along()) if lane.is_vertical() \
				else Vector2(lane.position_along(), lane.lane_centre())
		for tiles: int in [0, 1, 2, 3, 4]:
			if body.has(_map.world_to_tile(on_his_line + agent.heading() * float(tiles * Tuning.TILE_SIZE))):
				cases[ROUND_THE_BODY] += 1
				return
