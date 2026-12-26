extends RefCounted
## **How long the crowd's cars stand in junction boxes, and what keeping them out costs the traffic**: eight crowds of
## three minutes each on generated cities, on the physics tick, half of them with her walking over the main road at a
## crosswalk and standing six seconds in its lane, which holds a queue at a green light (the record freckled-swan). One
## `BOXES` line a crowd and one for all of them. It asks nothing a branch could have renamed, so the same file runs on
## two revisions and the lines are compared.
##
## - `in a box`: car-seconds a car slower than one that can strike stood with any part of its body in a junction box,
##   how many such stands there were, how many lasted `LONG` seconds or more and the longest; and of the car-seconds,
##   those with the whole body in the box;
## - `behind a car`: of those stands, the ones begun behind a car ahead in the lane, by what the last tick a car could
##   still stop saw: `short`, less room than its whole body and a gap past the box even with the car ahead rolling on
##   for the headway; `rolled`, room enough only by counting the car ahead rolling on; `room`, room enough as it stood;
##   and the car-seconds of each. A stand with no car ahead then, or in a turn, is `other`;
## - `standing`: car-seconds every car stood, stands of `LONG` or more and the longest, wherever they stood, and how
##   many cars stood at the end of the window for a minute or more;
## - `through`: cars that drove out of a box, on the main road, over it, and everywhere else;
## - `turned round`, turns that came out the way they came from; `put back`, jumps of more than 100 px (a recycle);
## - `overlaps`: ticks on which two cars of crossing arms were inside each other in a box.
##
## Run it with `tools/test.sh probes/pebbly_gecko_cars_in_a_box.gd`.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STEP := 1.0 / 30.0
const WARMUP := 300
const WINDOW := 5400
const LONG := 20.0
const RUN_SEED := 2
const STILL := 0.01
## A city's seed and the day of the crowd.
const CROWDS: Array[Vector2i] = [Vector2i(4242, 1), Vector2i(90210, 9), Vector2i(478156010, 13), Vector2i(31337, 5),
		Vector2i(1701, 3), Vector2i(65537, 7), Vector2i(271828, 11), Vector2i(8128, 14)]

func run(t: TestRunner) -> void:
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	her.add_child(camera)
	t.add_child(her)
	her.set_physics_process(false)
	her.set_process(false)
	var all := {}
	for i in CROWDS.size():
		var which := CROWDS[i]
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, RunCity.started_run(RUN_SEED), CityGenerator.generate(which.x, Lattices.game()))
		var counts := _three_minutes(city, her if i % 2 == 1 else null, which)
		print("BOXES %d day %d%s %s" % [which.x, which.y, " with her" if i % 2 == 1 else "", JSON.stringify(counts)])
		for key: String in counts:
			if key.begins_with("longest"):
				all[key] = maxf(all.get(key, 0.0), counts[key])
			else:
				all[key] = snappedf(all.get(key, 0.0) + counts[key], 0.1)
		RunCity.crowd(city).use_player(null)
		RunCity.crowd(city).use_focus(null)
		city.free()
	her.free()
	print("BOXES all %s" % JSON.stringify(all))
	t.check(true, "ran")

func _three_minutes(city: City, her: Stroller, which: Vector2i) -> Dictionary:
	var map := city.map()
	var crowd := RunCity.crowd(city)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("cars-in-a-box:%d:%d" % [which.x, which.y])
	var main := map.main_road_corridor()
	var up := map.lattice().up()
	var points := _over_the_main_road(map)
	var here: Vector2 = points[0]
	crowd.start_day(which.y, rng, here)
	crowd.use_player(her)
	crowd.use_focus(StrollerFocus.new(her) if her else null)
	crowd.use_bus(EventBus)
	var counts := {"box_s": 0.0, "whole_s": 0.0, "stands": 0, "long": 0, "longest": 0.0,
			"short": 0, "short_s": 0.0, "rolled": 0, "rolled_s": 0.0, "room": 0, "room_s": 0.0, "other": 0, "other_s": 0.0,
			"standing_s": 0.0, "standing_long": 0, "longest_stand": 0.0, "at_the_end": 0,
			"through_main": 0, "through_over_main": 0, "through_else": 0, "turned_round": 0, "put_back": 0, "overlaps": 0}
	var could_stop := {}
	var in_box := {}
	var stood := {}
	var was_at := {}
	var was_in := {}
	var turning_from := {}
	var at := 0
	var step_by := 1
	var waiting := 0
	for tick in WARMUP + WINDOW:
		var going := Vector2.ZERO
		if waiting > 0:
			waiting -= 1
		else:
			var left := points[at] - here
			var stride := Tuning.WALK_SPEED * STEP
			if left.length() <= stride:
				here = points[at]
				waiting = 180 if at == 1 else 30
				if at + step_by < 0 or at + step_by >= points.size():
					step_by = -step_by
				at += step_by
			else:
				going = left.normalized()
				here += going * stride
		if her:
			her.global_position = here
			her.velocity = going * Tuning.WALK_SPEED
			crowd._physics_process(STEP)
		else:
			crowd.step(STEP)
		var counting := tick >= WARMUP
		var boxes: Dictionary[Vector2i, Array] = {}
		for agent in crowd.agents():
			if agent.lane().kind() != CrowdAgent.Kind.CAR:
				continue
			var lane := agent.lane()
			var box := agent.junction_occupied()
			var speed := agent.speed()
			var place := agent.position
			var jumped: bool = place.distance_to(was_at.get(agent, place)) > 100.0
			was_at[agent] = place
			if jumped:
				could_stop.erase(agent)
				in_box.erase(agent)
				was_in.erase(agent)
				turning_from.erase(agent)
				if counting:
					counts["put_back"] += 1
			if agent.is_turning() and not turning_from.has(agent):
				turning_from[agent] = agent.heading()
			elif not agent.is_turning() and turning_from.has(agent):
				if counting and agent.heading().dot(turning_from[agent]) < -0.5:
					counts["turned_round"] += 1
				turning_from.erase(agent)
			# The last look a car takes at the car ahead while it can still stop short of the box.
			if agent.box_held().z == 0:
				var long := map.lattice().cross_streets(lane.is_vertical()).width_px()
				could_stop[agent] = [lane.gap_ahead(), lane.leader_speed(), agent.distance_to_junction() + long]
			if box.x >= 0:
				var occupants: Array = boxes.get_or_add(box, [])
				occupants.append(agent)
			var came_from: Vector2i = was_in.get(agent, Vector2i(-1, -1))
			if came_from.x >= 0 and box != came_from and counting:
				counts["through_else" if came_from.x != main else "through_main" if lane.is_vertical() \
						else "through_over_main"] += 1
			was_in[agent] = box
			# A stand in a box.
			if box.x >= 0 and speed < Tuning.CAR_STRIKE_MIN_SPEED:
				if not in_box.has(agent):
					in_box[agent] = [0.0, _why(agent, could_stop.get(agent, []))]
				if counting:
					in_box[agent][0] += STEP
					counts["box_s"] += STEP
					counts[in_box[agent][1] + "_s"] += STEP
					if _is_wholly_in(map, agent, box):
						counts["whole_s"] += STEP
			elif in_box.has(agent):
				_end_a_stand_in_a_box(counts, in_box[agent])
				in_box.erase(agent)
			if speed < STILL:
				stood[agent] = stood.get(agent, 0.0) + STEP
				counts["standing_s"] += STEP if counting else 0.0
			else:
				_end_a_stand(counts, stood.get(agent, 0.0) if counting else 0.0)
				stood.erase(agent)
		if counting:
			counts["overlaps"] += _inside_each_other(boxes)
	for ended: Array in in_box.values():
		_end_a_stand_in_a_box(counts, ended)
	for seconds: float in stood.values():
		_end_a_stand(counts, seconds)
		counts["at_the_end"] += 1 if seconds >= 60.0 else 0
	for key: String in counts:
		if counts[key] is float:
			counts[key] = snappedf(counts[key], 0.1)
	return counts

func _end_a_stand_in_a_box(counts: Dictionary, stand: Array) -> void:
	var seconds: float = stand[0]
	if seconds <= 0.0:
		return
	counts["stands"] += 1
	counts[stand[1]] += 1
	counts["long"] += 1 if seconds >= LONG else 0
	counts["longest"] = maxf(counts["longest"], seconds)

func _end_a_stand(counts: Dictionary, seconds: float) -> void:
	counts["standing_long"] += 1 if seconds >= LONG else 0
	counts["longest_stand"] = maxf(counts["longest_stand"], seconds)

## What the last look at the car ahead said about the room past the box: the gap runs from middle to middle, so a car
## clear of the box behind it needs its own length and the least gap beyond the far side.
func _why(agent: CrowdAgent, look: Array) -> String:
	if agent.is_turning() or look.is_empty() or look[0] == INF:
		return "other"
	var needed: float = look[2] + 2.0 * TheCar.half_length(Vector2.DOWN) + TheCar.least_gap(Vector2.DOWN)
	var gap: float = look[0]
	var pace: float = look[1]
	if gap >= needed:
		return "room"
	return "rolled" if gap + pace * Tuning.CAR_HEADWAY_TIME >= needed else "short"

func _is_wholly_in(map: CityMap, agent: CrowdAgent, box: Vector2i) -> bool:
	var vertical := agent.travelling_vertically()
	var crossing := map.lattice().cross_streets(vertical)
	var index := box.y if vertical else box.x
	var along := agent.position.y if vertical else agent.position.x
	return along - 26.0 >= crossing.start_px(index) and along + 26.0 <= crossing.end_px(index)

func _inside_each_other(boxes: Dictionary[Vector2i, Array]) -> int:
	var pairs := 0
	for here: Array in boxes.values():
		for a in here.size():
			for b in range(a + 1, here.size()):
				var one: CrowdAgent = here[a]
				var other: CrowdAgent = here[b]
				if one.heading().dot(other.heading()) == 0.0 and one.position.distance_to(other.position) \
						<= TheCar.half_length(Vector2.DOWN) + TheCar.half_width(Vector2.DOWN):
					pairs += 1
	return pairs

## Over the main road at a crosswalk in the middle of the map: from curb to curb, standing in the near lane between.
func _over_the_main_road(map: CityMap) -> PackedVector2Array:
	var up := map.lattice().up()
	var across := map.lattice().across()
	var street := map.main_road_corridor()
	var row := Tuning.CITY_BLOCKS.y / 2 + 1
	var column := up.start_of(street) + up.road_start()
	var y := across.start_px(row)
	for along in range(across.start_of(row), across.end_of(row)):
		if map.is_crossing(Vector2i(column, along)):
			y = across.px_of(along) + 16.0
			break
	return PackedVector2Array([Vector2(up.start_px(street) + up.sidewalk_px() - 8.0, y),
			Vector2(CrowdLanes.lane_centre(up, street, up.road_lanes()[0]), y),
			Vector2(up.end_px(street) - up.sidewalk_px() + 8.0, y)])
