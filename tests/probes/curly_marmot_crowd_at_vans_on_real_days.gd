extends RefCounted
## Measurement probe for walkers kept off a strip she cannot pass (curly-marmot C): **what the crowd does round the
## vehicles a real day parks on its streets running across**, so one file run on two checkouts says whether it piles up
## there. On the cities of `SEEDS` and the days of `DAYS` it builds the city, starts the day's closures and its events
## (`EventManager.start_day()`, which records every body of the day's plan), and takes up to `PER_DAY` parked bodies
## (`EventDef.Pavement.PARKED`) that stand on a sidewalk of a street across, not the first along the map's edge, on ground
## the day does not hold, and leave a strip there that holds a lane's line and is narrower than she is, so a lane is shut
## to the walkers beside it (on today's sidewalk of 64 the lanes' lines are 16px in from each edge, so a strip of 17 to
## 27px; a moving van, whose edge is on the houses' lane's line, is not taken). The strip is read from the body's own
## pieces across its middle (`StandingPiece.ground_shape()`, `GroundShape.covers()`), which main has too, so the file
## runs on both checkouts. Round each
## it starts the crowd, holds the field on it and steps it `SECONDS`. Prints, per body:
##
## `AT seed day row at floor f contacts c beside b flow n step ms`
##
## - `floor`: the crowd's mean excitement at the body's middle (`CrowdField.total_at()` of `Crowd.sources()`), what
##   `tests/crowd_rig.gd` calls a street's floor;
## - `contacts`: frames of two walkers within `Crowd.BUMP_RADIUS` of each other, both within `NEAR` of the body;
## - `beside`: walker-frames on the body's own sidewalk alongside it (within its reach along the street);
## - `flow`: how many times a walker on the street's sidewalks crossed a line every `NEAR` px along it within reach of
##   the field, the flow of people along that street;
## - `step`: the milliseconds the crowd's steps took, summed;
##
## and an `ALL` line of their sums over every body. Not a suite: it prints rather than asserts, and runs by name:
##
##     tools/test.sh probes/curly_marmot_crowd_at_vans_on_real_days.gd

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const SEEDS: Array[int] = [4242, 24757, 91117, 7]
const DAYS: Array[int] = [2, 6, 11]
const PER_DAY := 2
const SECONDS := 30.0
const TICK := 1.0 / 30.0
const NEAR := 128.0
## How far in from its sidewalk's edges a lane's line lies on today's streets, in px: a strip wider than this holds one.
const LANE_IN := 16.0

func run(t: TestRunner) -> void:
	var all := {"bodies": 0, "floor": 0.0, "contacts": 0, "beside": 0, "flow": 0, "step": 0.0}
	for city_seed in SEEDS:
		var map := CityGenerator.generate(city_seed, Lattices.game())
		var run_state := RunCity.started_run(city_seed)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, run_state, map)
		for day in DAYS:
			var state := CityState.new()
			state.begin_day(map.plans_by_block(), day)
			var closures := RandomNumberGenerator.new()
			closures.seed = hash("vans-closures:%d:%d" % [city_seed, day])
			city.start_day(state, day, closures)
			var events := RandomNumberGenerator.new()
			events.seed = hash("vans-events:%d:%d" % [city_seed, day])
			var consumed: Array[String] = []
			RunCity.events(city).start_day(DaySpec.for_day(day), events, consumed)
			var taken := 0
			for plan in RunCity.events(city).plans():
				if taken >= PER_DAY:
					break
				var stance := _parked_across(map, plan)
				if stance == null:
					continue
				taken += 1
				var line := _round(city, map, day, stance, hash("vans-crowd:%d:%d:%d" % [city_seed, day, taken]))
				print("AT seed %d day %d %s at %s floor %.2f contacts %d beside %d flow %d step %.0f" % [city_seed, day,
						plan.row_id(), stance.center(), line.floor, line.contacts, line.beside, line.flow, line.step])
				all.bodies += 1
				for key: String in ["floor", "contacts", "beside", "flow", "step"]:
					all[key] += line[key]
		city.free()
	print("ALL bodies %d floor %.2f contacts %d beside %d flow %d step %.0f" % [all.bodies, all.floor, all.contacts,
			all.beside, all.flow, all.step])

## The stance of `plan`'s body when it is a parked one placed on a sidewalk of a street running across, off a junction,
## not on the first street along the map's edge, on ground the day does not hold and leaving a strip that shuts a lane, or
## null.
static func _parked_across(map: CityMap, plan: EventPlan) -> BodyStance:
	if not plan.is_placed() or plan.row() == null or plan.row().sidewalk_lane() != EventDef.Pavement.PARKED \
			or not plan.row().stands_as_a_fixed_body():
		return null
	var stance := BodyStance.of_plan(map, plan)
	var tile := map.world_to_tile(stance.center())
	var across := map.lattice().across()
	if map.lattice().up().offset_at(tile.x) >= 0 or not across.sidewalk_lanes().has(across.offset_at(tile.y)) \
			or across.index_at(tile.y) == 0 or map.is_held_at(tile):
		return null
	var low_edge := stance.center().y - across.into_px(stance.center().y) \
			+ across.sidewalk_middle_px(across.offset_at(tile.y)) - across.sidewalk_px() * 0.5
	var high_edge := low_edge + across.sidewalk_px()
	# A lane's line clear of the body, with the body within her width of the sidewalk's edge beyond it.
	if (not _covered(stance, low_edge + LANE_IN) and _covered(stance, low_edge + SidewalkStance.HER_WIDTH - 0.5)) \
			or (not _covered(stance, high_edge - LANE_IN) and _covered(stance, high_edge - SidewalkStance.HER_WIDTH + 0.5)):
		return stance
	return null

## Whether a piece of `stance`'s body covers the point at `y` across its middle.
static func _covered(stance: BodyStance, y: float) -> bool:
	var point := Vector2(stance.center().x, y)
	for piece in stance.pieces():
		if piece.ground_shape().covers(point, piece.center(), piece.axis()):
			return true
	return false

## The crowd's day started round `stance` and stepped `SECONDS` with the field held on it, read as the header says.
static func _round(city: City, map: CityMap, day: int, stance: BodyStance, seed_value: int) -> Dictionary:
	var crowd := RunCity.crowd(city)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var center := stance.center()
	crowd.use_focus(FakeCrowdFocus.new(center))
	crowd.start_day(day, rng, center)
	crowd.set_gates(city.streets().region_plan().gate_states())
	var across := map.lattice().across()
	var index := across.index_at_px(center.y)
	var low_edge := across.sidewalk_middle_px(across.offset_at(map.world_to_tile(center).y)) - across.sidewalk_px() * 0.5
	var reach := stance.row().ground_shape().reach()
	var line := {"floor": 0.0, "contacts": 0, "beside": 0, "flow": 0, "step": 0.0}
	var side := {}
	var frames := roundi(SECONDS / TICK)
	for frame in frames:
		var started := Time.get_ticks_usec()
		crowd.step(TICK)
		line.step += float(Time.get_ticks_usec() - started) / 1000.0
		line.floor += crowd.sources().total_at(center) / float(frames)
		var near: Array[Vector2] = []
		for agent in crowd.agents():
			if agent.is_car():
				continue
			var place := agent.position
			var off := place.x - center.x
			var into := across.into_px(place.y)
			var on_street := across.index_at_px(place.y) == index
			if on_street and (into < across.sidewalk_px() or into > across.sidewalk_px() + across.road_px()):
				var now := floori(off / NEAR)
				if side.has(agent) and side[agent] != now:
					line.flow += 1
				side[agent] = now
			else:
				side.erase(agent)
			if absf(off) > NEAR or absf(place.y - center.y) > NEAR:
				continue
			near.append(place)
			if on_street and absf(off) < reach and into >= low_edge and into <= low_edge + across.sidewalk_px():
				line.beside += 1
		for i in near.size():
			for j in range(i + 1, near.size()):
				if near[i].distance_to(near[j]) < Crowd.BUMP_RADIUS:
					line.contacts += 1
	crowd.use_focus(null)
	return line
