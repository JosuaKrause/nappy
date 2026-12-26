extends RefCounted
## Figures that walk, stand and drive among the crowd: moves put on the map's list by hand, since a walker reads the
## move and never the event behind it. Somebody who walks and stands and walks again; an object set down before others,
## new and moved; one that comes new later; and a vehicle as long as the fire truck.

## The person walks from the first of these steps, stands from the second and walks on from the third.
const WALKS_FROM := 40
const STANDS_FROM := 240
const WALKS_AGAIN_FROM := 275
## The object is set down before somebody else on each of these, the first time new.
const SET_DOWN_AT: Array[int] = [20, 200, 400]
const COMES_NEW_AT := 260
## The long vehicle comes behind somebody on each of these, drives his way for `DRIVES_FOR` steps and stands.
const LONG_AT: Array[int] = [60, 340]
const DRIVES_FOR := 120
const DRIVES_AT := 90.0
## How far before somebody a figure is put, in px, and how fast the person walks.
const BEFORE_HIM := 44.0
const PACE := 160.0
const STEP := 1.0 / 30.0

var person := MoveProposal.new()
var object := MoveProposal.new()
var newcomer := MoveProposal.new()
var long := MoveProposal.new()
var _drives := Vector2.ZERO
var _half := Vector2.ZERO
var _map: CityMap
var _view: CrowdView
var _met := {}
var _put_before := 0


func _init(map: CityMap, view: CrowdView) -> void:
	_map = map
	_view = view
	for move: MoveProposal in [person, object, newcomer]:
		move.use_body_radius(EventInstance.FIGURE_RADIUS)
		move.be_walked_round(move != person)
	long.be_walked_round(true)


## Those on the map's list, in its order of coming.
func there() -> Array[MoveProposal]:
	var found: Array[MoveProposal] = []
	for move in _all():
		if move.is_on_the_list():
			found.append(move)
	return found


func number_of(move: MoveProposal) -> int:
	return _all().find(move)


func half_of(move: MoveProposal) -> Vector2:
	return _half if move == long else Vector2.ZERO


func drives() -> Vector2:
	return _drives


func leave() -> void:
	for move in _all():
		_map.unlist_move(move)


func _all() -> Array[MoveProposal]:
	return [person, object, newcomer, long]


## Their own step, before the crowd's, as the events step in the game.
func step(crowd: Crowd, step_now: int) -> void:
	if step_now == WALKS_AGAIN_FROM:
		_met.clear()
	if step_now == WALKS_FROM:
		_map.list_move(person, _before_somebody(crowd))
	elif step_now > WALKS_FROM and step_now < STANDS_FROM or step_now >= WALKS_AGAIN_FROM:
		person.place(person.stands_at().move_toward(_next_to_meet(crowd), PACE * STEP))
	if step_now == SET_DOWN_AT[0]:
		_map.list_move(object, _before_somebody(crowd))
	elif SET_DOWN_AT.has(step_now):
		object.place(_before_somebody(crowd))
	if step_now == COMES_NEW_AT:
		_map.list_move(newcomer, _before_somebody(crowd))
	if LONG_AT.has(step_now):
		_come_behind_somebody(crowd)
	elif LONG_AT.any(func(at: int) -> bool: return step_now > at and step_now < at + DRIVES_FOR):
		long.place(long.stands_at() + _drives * DRIVES_AT * STEP)


## Puts the long vehicle behind a walker, facing his way, its nose a stride from him.
func _come_behind_somebody(crowd: Crowd) -> void:
	var before := _before_somebody(crowd)
	for agent in crowd.agents():
		if _is_out_walking(agent) and before == agent.position + agent.heading() * BEFORE_HIM:
			_drives = agent.heading()
			_half = VehicleFootprint.of(&"fire_truck").half_extents(_drives)
			long.use_a_long_body(_half, _drives)
			var at := agent.position - _drives * (_half.x + BEFORE_HIM)
			if long.is_on_the_list():
				long.place(at)
			else:
				_map.list_move(long, at)
			return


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


## Whoever is nearest of those the person has not met, who counts as met once the person is there.
func _next_to_meet(crowd: Crowd) -> Vector2:
	var nearest := INF
	var at := person.stands_at()
	var who := -1
	var agents := crowd.agents()
	for i in agents.size():
		if _met.has(i) or not _is_out_walking(agents[i]):
			continue
		var far := agents[i].position.distance_to(person.stands_at())
		if far < nearest:
			nearest = far
			at = agents[i].position
			who = i
	if who >= 0 and nearest < BEFORE_HIM:
		_met[who] = true
	return at


func _is_out_walking(agent: CrowdAgent) -> bool:
	var drawn := _view.drawn_box().intersects(Rect2(agent.position + CrowdAgent.DRAWN_REACH.position,
			CrowdAgent.DRAWN_REACH.size))
	return agent.lane().kind() == CrowdAgent.Kind.WALKER and not drawn and agent.velocity() != Vector2.ZERO
