class_name PebblyNewtPanPeople
extends RefCounted
## The people of day 1's opening shot, by game seed: how many of the crowd's walkers are in the shot
## camera's view on every tick from its first frame to the hand-over and for the first seconds of play,
## beside how many a crowd in play has in view with the box standing at the same place; the walkers that
## appear or vanish in view; the ones in her door's way; the cars in view on the pan; the shot's own times
## (the picture whole, the camera's first move, the door) and the longest frame from the press to the
## shot's end, and what each physics tick of the shot costs in all. The booted day-1 shot of `tests/test_main.gd`, played on real physics frames.
##
## **"In play" is a fresh crowd of the day's own count put round the place** (`Crowd.start_day()`), counted
## in the view centred there, over `DRAWS` crowds a place; `PAN_SETTLE` steps each so many seconds first.
##
## Not a suite: it prints rather than asserts, so it lives under `tests/probes/`, and runs only by name, one
## Godot at a time:
##
##     PAN_SEEDS=4242,1:19 PAN_WAITS=30 tools/test.sh probes/pebbly_newt_pan_people.gd
##
## `PAN_SEEDS` is a comma list of seeds and ranges ("a:b", both ends in); the default is 4242. `PAN_WAITS` is
## the same kind of list of the physics ticks the city runs under the title before the press; the default is 0.
## `PAN_SKIP` skips the shot on that tick of it. Each run prints one `PEOPLE` line, a JSON object.

const MapCache := preload("res://tests/city_map_cache.gd")
const Boot := preload("res://tests/booted_main.gd")
const Seat := preload("res://tests/seat.gd")
const _SCRATCH_SAVE := "user://pebbly_newt_pan_people.json"
## How long her first picture is watched after the hand-over, in seconds.
const FIRST_SECONDS := 4.0
## How many crowds the count in play is the mean of, at each place on the way and at her home.
const DRAWS := 4
const HOME_DRAWS := 24
## The ticks between two places the count in play is taken at.
const PLACE_EVERY := 10
## The room round the view a walker's picture reaches into it from.
const PICTURE_ROOM := 24.0
## The furthest a walker moves in a tick, a push and a sidestep included: further is a jump.
const JUMP := 24.0

## Stamps the clock at one end of every physics tick: the first and the last node the tick reaches.
class Stamp extends Node:
	var _at := 0

	func _init(order: int) -> void:
		process_physics_priority = order
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _physics_process(_delta: float) -> void:
		_at = Time.get_ticks_usec()

	func at() -> int:
		return _at

func run(t: TestRunner) -> void:
	for seed_value in _numbers(OS.get_environment("PAN_SEEDS"), 4242):
		for wait in _numbers(OS.get_environment("PAN_WAITS"), 0):
			await _measure(t, seed_value, wait)

## The numbers of a comma list of numbers and ranges ("a:b", both ends in), or `otherwise` alone for none.
func _numbers(spec: String, otherwise: int) -> Array[int]:
	var found: Array[int] = []
	for part: String in (spec if spec != "" else str(otherwise)).split(","):
		var bounds := part.split(":")
		for value in range(int(bounds[0]), int(bounds[bounds.size() - 1]) + 1):
			found.append(value)
	return found

func _measure(t: TestRunner, seed_value: int, wait: int) -> void:
	var seat := Seat.new(t)
	var booted: Boot.Booted = await seat.boot(t, _SCRATCH_SAVE, ["--seed", str(seed_value)], null, false,
			MapCache.source())
	var main := booted.main
	var crowd := main.find_children("*", "Crowd", true, false)[0] as Crowd
	var city := Boot.city(main)
	for _tick in wait:
		await t.get_tree().physics_frame
	var frames: Array[float] = []
	var last_frame: Array[int] = [Time.get_ticks_usec()]
	var timing := func() -> void:
		var now := Time.get_ticks_usec()
		frames.append(float(now - last_frame[0]) / 1000.0)
		last_frame[0] = now
	t.get_tree().process_frame.connect(timing)
	await Boot.press_title_button(t, main)
	var shot: OpeningShot = null
	var first := Stamp.new(-1000000)
	var last := Stamp.new(1000000)
	t.add_child(first)
	t.add_child(last)
	var tick_ms: Array[float] = []
	var walkers: Array[int] = []
	var cars: Array[int] = []
	var at_her_door: Array[int] = []
	var looked_at: Array[Vector2] = []
	var popped := 0
	var popped_at: Array[int] = []
	var whole_at := -1
	var moves_at := -1
	var stops_at := -1
	var before: Dictionary[int, Vector2] = {}
	var before_view := Rect2()
	var door := _door_way(city.map())
	var limit := 30 * 40
	while limit > 0:
		limit -= 1
		await t.get_tree().physics_frame
		if shot == null:
			var found := main.find_children("*", "OpeningShot", false, false)
			if not found.is_empty() and (found[0] as OpeningShot).is_running():
				shot = found[0] as OpeningShot
			continue
		if not is_instance_valid(shot) or not shot.is_running() or shot.camera() == null:
			break
		tick_ms.append(float(last.at() - first.at()) / 1000.0)
		var at := shot.camera().get_screen_center_position()
		var view := _view(at)
		if whole_at < 0 and Boot.morning_fade_cover(main) <= 0.0:
			whole_at = looked_at.size()
		if not looked_at.is_empty() and at != looked_at[looked_at.size() - 1]:
			if moves_at < 0:
				moves_at = looked_at.size()
			stops_at = looked_at.size()
		looked_at.append(at)
		var now := _walkers_of(crowd)
		walkers.append(_count_in(now, view))
		cars.append(_cars_in(crowd, view))
		at_her_door.append(_count_in(now, door))
		var pops := _pops(before, now, before_view.grow(PICTURE_ROOM), view.grow(PICTURE_ROOM))
		popped += pops
		if pops > 0:
			popped_at.append(looked_at.size() - 1)
		before = now
		before_view = view
		if looked_at.size() == int(OS.get_environment("PAN_SKIP")):
			await Boot.skip_the_opening_shot(main)
			break
	t.get_tree().process_frame.disconnect(timing)
	var after: Array[int] = []
	var after_door: Array[int] = []
	var home := _view(Boot.player(main).camera().get_screen_center_position())
	for _tick in ceili(FIRST_SECONDS * float(Engine.physics_ticks_per_second)):
		await t.get_tree().physics_frame
		var now := _walkers_of(crowd)
		after.append(_count_in(now, home))
		after_door.append(_count_in(now, door))
	first.free()
	last.free()
	var home_in_play: float = _in_play(crowd, city, [home.get_center()], 0, HOME_DRAWS)[0][1]
	var in_play := _in_play(crowd, city, looked_at, maxi(moves_at, 0))
	print("PEOPLE ", JSON.stringify({"seed": seed_value, "wait": wait, "whole_at": whole_at,
			"moves_at": moves_at, "stops_at": stops_at, "ticks": looked_at.size(),
			"length": _length(looked_at), "walkers": walkers, "cars": cars, "in_play": in_play,
			"popped": popped, "popped_at": popped_at, "door": at_her_door, "after": after,
			"after_door": after_door, "home_in_play": home_in_play, "longest_ms": frames.max(), "tick_ms": tick_ms, "places": _px_of(looked_at)}))
	booted.free_all()
	seat.end()

## Where the camera looked on every tick, in whole px.
func _px_of(places: Array[Vector2]) -> Array[Array]:
	var found: Array[Array] = []
	for place in places:
		found.append([roundi(place.x), roundi(place.y)])
	return found

func _length(places: Array[Vector2]) -> float:
	var way := 0.0
	for i in range(1, places.size()):
		way += places[i - 1].distance_to(places[i])
	return way

func _view(at: Vector2) -> Rect2:
	return Rect2(at - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)

## The ground she comes out over: from where she is put down to where the game's walk leaves her, a
## contact's reach either side and past its end.
func _door_way(map: CityMap) -> Rect2:
	var from := map.stepping_out_position()
	return Rect2(from, Vector2(0.0, map.doorstep_world_position().y - from.y)).grow(Crowd.BUMP_RADIUS)

## The walkers of `crowd` anybody could see, by instance id.
func _walkers_of(crowd: Crowd) -> Dictionary[int, Vector2]:
	var found: Dictionary[int, Vector2] = {}
	for agent in crowd.agents():
		if agent.lane().kind() == CrowdAgent.Kind.WALKER and agent.visible:
			found[agent.get_instance_id()] = agent.position
	return found

func _cars_in(crowd: Crowd, view: Rect2) -> int:
	var found := 0
	for agent in crowd.agents():
		found += int(agent.lane().kind() == CrowdAgent.Kind.CAR and view.has_point(agent.position))
	return found

func _count_in(those: Dictionary[int, Vector2], area: Rect2) -> int:
	var found := 0
	for id: int in those:
		found += int(area.has_point(those[id]))
	return found

## The walkers that appeared in `view` or vanished from `last_view` between two ticks without walking.
func _pops(before: Dictionary[int, Vector2], now: Dictionary[int, Vector2], last_view: Rect2,
		view: Rect2) -> int:
	if before.is_empty():
		return 0
	var found := 0
	for id: int in now:
		if before.has(id) and before[id].distance_to(now[id]) <= JUMP:
			continue
		found += int(view.has_point(now[id])) + int(before.has(id) and last_view.has_point(before[id]))
	for id: int in before:
		found += int(not now.has(id) and last_view.has_point(before[id]))
	return found

## The mean number of walkers a crowd in play has in view at the shot's places, one every
## `PLACE_EVERY` ticks from the camera's first move on: pairs of a tick and a mean.
func _in_play(crowd: Crowd, city: City, places: Array[Vector2], from: int, draws := DRAWS) -> Array[Array]:
	var found: Array[Array] = []
	var settle := float(OS.get_environment("PAN_SETTLE"))
	city.process_mode = Node.PROCESS_MODE_DISABLED
	crowd.use_player(null)
	crowd.use_focus(null)
	var rng := RandomNumberGenerator.new()
	# Of the city's own, or every city's crowds are rolled alike and twenty cities say no more than one.
	rng.seed = hash("in_play:%d" % city.map().city_seed())
	for tick in range(from, places.size(), PLACE_EVERY):
		var seen := 0
		for _draw in draws:
			crowd.start_day(1, rng, places[tick])
			for _step in roundi(settle * 30.0):
				crowd.step(1.0 / 30.0)
			seen += _count_in(_walkers_of(crowd), _view(places[tick]))
		found.append([tick, float(seen) / float(draws)])
	return found
