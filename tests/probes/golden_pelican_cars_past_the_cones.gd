extends RefCounted
## Measurement probe for golden-pelican, the parked vehicles at real size: whether the cars get past the row of cones on
## the road beside the repair van. The real game booted, the van put on a sidewalk of an ordinary street beside her, on a
## street running up and on one running across, on each sidewalk, and the game's own traffic driven for `SECONDS`.
##
## `CROWD`, a line a place: how many of the crowd's cars drove the whole stretch in the lane beside the cones, how many
## came into it and turned round, how many stood in it for more than ten seconds, and the least room between a car's side
## and the cones in px (under zero, it drove over them). `EVENT`, a line a vehicle of an event that drives: whether it
## came past, and the same room.
##
## Not a suite: `tools/test.sh probes/golden_pelican_cars_past_the_cones.gd`. `WITHOUT=1` leaves the van out,
## `PLACES` names some of `up-low,up-high,across-low,across-high`, and `AT` skips so many junctions, where no car comes
## by the first one with the van or without.

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const SEED := 4242
const SECONDS := 45
## How far before and past the van's middle a car has to have been to have driven the stretch, in px.
const STRETCH := 230.0
const DRIVEN: Array[String] = ["police_patrol", "abduction", "fire_truck", "military_convoy"]

var _city: City

func run(t: TestRunner) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var booted: Boot.Booted = await seat.boot(t, "user://golden_pelican_cars_past_the_cones.json",
			["--seed", str(SEED), "--day", "2", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	_city = Boot.city(booted.main)
	var her: Stroller = Boot.player(booted.main)
	her.set_physics_process(false)
	var asked := OS.get_environment("PLACES")
	for place in (asked if asked != "" else "up-low,up-high,across-low,across-high").split(","):
		await _at_a_place(t, her, place.begins_with("up"), place.ends_with("low"))
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _at_a_place(t: TestRunner, her: Stroller, vertical: bool, low: bool) -> void:
	var events := RunCity.events(_city)
	var crowd := RunCity.crowd(_city)
	var streets := _city.map().lattice().streets(vertical)
	var crossing := _city.map().lattice().cross_streets(vertical)
	var junction := _junction()
	var after := junction.y if vertical else junction.x
	var middle := (crossing.start_px(after) + crossing.width_px() + crossing.start_px(after + 1)) * 0.5
	var start := streets.start_px(junction.x if vertical else junction.y)
	var lane := streets.road_start() - 1 if low else streets.road_end()
	var stands := _point(vertical, middle, start + (streets.px_of(lane) + streets.px_of(lane + 1)) * 0.5)
	# She stands on the other sidewalk, off the road.
	var hers := streets.width() - 1 if low else 0
	her.reset_at(_point(vertical, middle, start + (streets.px_of(hers) + streets.px_of(hers + 1)) * 0.5), Vector2.DOWN)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	crowd.start_day(2, rng, her.global_position)
	var van: EventInstance = null
	var cones := start + streets.px_of(streets.road_start() if low else streets.road_end())
	if OS.get_environment("WITHOUT") == "":
		van = events.spawn_extra(Shipped.rows().by_id("repair_van"), stands)
		var row := van.standing_pieces()[1]
		cones = _across(vertical, row.center()) + row.ground_shape().rect_half_extents().y * (1.0 if low else -1.0)
	var road_middle := start + (streets.px_of(streets.road_start()) + streets.px_of(streets.road_end())) * 0.5
	var where := "%s %s sidewalk" % ["up" if vertical else "across", "low" if low else "high"]
	var seen: Dictionary[CrowdAgent, Vector3] = {}
	var tally := {"past": 0, "turned": 0, "stood": 0}
	var least := INF
	for tick in SECONDS * 60:
		await t.get_tree().physics_frame
		for agent in crowd.agents():
			if agent.lane().kind() != CrowdAgent.Kind.CAR:
				continue
			var along := _along(vertical, agent.global_position) - middle
			var across := _across(vertical, agent.global_position)
			var beside := absf(along) < STRETCH and absf(across - road_middle) < 64.0 and (across < road_middle) == low
			if not beside:
				if seen.has(agent):
					tally["past" if signf(along) != signf(seen[agent].x) else "turned"] += 1
					seen.erase(agent)
				continue
			var was: Vector3 = seen.get(agent, Vector3(along, 0.0, 0.0))
			was.y = was.y + 1.0 if agent.speed() < Tuning.CAR_STOPPED_SPEED else 0.0
			if was.y == 600.0:
				tally["stood"] += 1
			seen[agent] = was
			if absf(along) < 90.0 and (absf(agent.heading().y) if vertical else absf(agent.heading().x)) > 0.99:
				var half := VehicleFootprint.of(VehicleFootprint.CROWD_CAR).half_width(vertical)
				least = minf(least, absf(across - cones) - half)
	print("CROWD %s: %s, least room %.2f" % [where, tally, least])
	crowd.clear()
	# On the right-hand side of the road, the way that lane drives.
	var heading := 1.0 if (low != vertical) == false else -1.0
	for id in DRIVEN:
		await _drive_past(t, id, vertical, middle, road_middle + (-1.0 if low else 1.0) * absf(road_middle - start
				- streets.lane(streets.road_start()).line()), cones, heading, where)
	if van != null:
		events.retire(van)
	await t.get_tree().physics_frame

func _drive_past(t: TestRunner, id: String, vertical: bool, middle: float, line: float, cones: float, heading: float,
		where: String) -> void:
	var events := RunCity.events(_city)
	var path := PackedVector2Array([_point(vertical, middle - heading * 280.0, line),
			_point(vertical, middle + heading * 280.0, line)])
	var car := events.spawn_extra(Shipped.rows().by_id(id), path[0], path)
	var furthest := -INF
	var least := INF
	for tick in 60 * 15:
		await t.get_tree().physics_frame
		if not is_instance_valid(car):
			break
		var along := (_along(vertical, car.global_position) - middle) * heading
		furthest = maxf(furthest, along)
		if absf(along) < 90.0:
			least = minf(least, absf(_across(vertical, car.global_position) - cones))
	print("EVENT %s %s: came %.0f px past the middle of the van, its middle %.1f px from the cones' edge" % [where, id,
			furthest, least])
	if is_instance_valid(car):
		events.retire(car)

func _junction() -> Vector2i:
	var count := StreetNetwork.junction_count()
	var skipped := int(OS.get_environment("AT"))
	for x in range(2, count.x - 2):
		for y in range(2, count.y - 2):
			var junction := Vector2i(x, y)
			if x == _city.map().main_road_corridor() or not _is_plain(junction):
				continue
			if skipped == 0:
				return junction
			skipped -= 1
	return Vector2i(-1, -1)

func _is_plain(junction: Vector2i) -> bool:
	for vertical: bool in [true, false]:
		var key := StreetNetwork.Segment.new(_city.map().lattice(), junction, not vertical).key()
		if not _city.map().has_street(key) or _city.map().held_streets().has(key):
			return false
		var tiles := _city.map().street_network().by_key(key).tile_rect()
		if _city.map().street_kind_at(vertical, tiles.position) != GameEnums.StreetKind.ORDINARY:
			return false
	return true

func _point(vertical: bool, along: float, across: float) -> Vector2:
	return Vector2(across, along) if vertical else Vector2(along, across)

func _along(vertical: bool, at: Vector2) -> float:
	return at.y if vertical else at.x

func _across(vertical: bool, at: Vector2) -> float:
	return at.x if vertical else at.y
