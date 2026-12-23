extends RefCounted
## The street rig the crowd suites share: a straight stretch of a real city's ordinary street, and
## an agent placed on one of its lanes through the entry the game gives a task scene's pinned actors
## (`Crowd.add_recipe_actor()`). `test_crowd_bodies.gd` extends it, so the suites that reach it
## through that file keep their calls; `test_danger.gd` uses it directly.

## A straight stretch of ordinary street this city actually has, running up the screen where `vertical` and across it
## where not, as the corridor index and the first along tile of a run of `length` tiles that is street all the way
## across and all the way along. Returns `-1` for the corridor when the city has no such run, which no generated city
## does — the caller checks, so a rig that has quietly stopped testing anything says so.
func a_straight_run(map: CityMap, length: int, vertical := true) -> Vector2i:
	for corridor in range(1, CrowdLanes.corridor_count(Tuning.CITY_BLOCKS.x if vertical else Tuning.CITY_BLOCKS.y) - 1):
		if map.is_main_road(vertical, corridor):
			continue
		var tiles_along := map.size_in_tiles().y if vertical else map.size_in_tiles().x
		for start in range(4, tiles_along - length - 4):
			if _run_is_ordinary_street(map, corridor, start, length, vertical):
				return Vector2i(corridor, start)
	return Vector2i(-1, -1)

func _run_is_ordinary_street(map: CityMap, corridor: int, start: int, length: int, vertical: bool) -> bool:
	var street := Lattices.game().streets(vertical)
	for along in range(start, start + length):
		if map.street_kind(vertical, corridor, along) != GameEnums.StreetKind.ORDINARY:
			return false
		for offset in range(street.width()):
			var across := corridor * street.period() + offset
			var tile := Vector2i(across, along) if vertical else Vector2i(along, across)
			if not map.is_street(tile) or map.is_closed(tile):
				return false
	return true

## An agent on one lane of one corridor of `crowd`'s map, walking or driving at a given along position, added to the
## day's (emptied) crowd so `Crowd.step()` moves it exactly as it moves anybody. `offsets` are the lanes a walker
## keeps to, the sidewalks of the street it is on where none are given.
func place_on(crowd: Crowd, map: CityMap, kind: CrowdAgent.Kind, corridor: int, lane: int,
		along: float, direction: float, vertical := true,
		offsets: Array[int] = [], speed := -1.0,
		seed_value := 1) -> CrowdAgent:
	var street := Lattices.game().streets(vertical)
	var centre := CrowdLanes.lane_centre(street, corridor, lane) if kind == CrowdAgent.Kind.CAR \
			else CrowdLanes.walker_lane_centre(street, corridor, lane,
					street.sidewalk_lanes() if offsets.is_empty() else offsets)
	var at := Vector2(centre, along) if vertical else Vector2(along, centre)
	var heading := Vector2(0.0, direction) if vertical else Vector2(direction, 0.0)
	# The same entry the game gives a pinned actor in a task scene (`SceneRecipeRuntime`): the
	# lane, the body clearance and the pocket are checked as a rolled morning's are.
	if speed < 0.0:
		speed = 60.0 if kind == CrowdAgent.Kind.WALKER else 130.0
	var placed := crowd.add_recipe_actor("rig-%d" % crowd.agent_count(), kind, at,
			heading, speed, seed_value)
	assert(placed["error"] == "", "the rig's agent is placed: %s" % placed["error"])
	return placed.get("actor")

## `place_on()` on a built city's crowd, for the suites that still build the city around theirs.
func agent_on(city: City, map: CityMap, kind: CrowdAgent.Kind, corridor: int, lane: int,
		along: float, direction: float, vertical := true,
		offsets: Array[int] = [], speed := -1.0,
		seed_value := 1) -> CrowdAgent:
	return place_on(RunCity.crowd(city), map, kind, corridor, lane, along, direction, vertical, offsets,
			speed, seed_value)

## A crowd on `map` in a bare world held under `t`, built the way a task scene's rig builds it (the
## world, the map, the lights and the day's streets handed to `Crowd.setup()`, empty ones where none
## are given) and with no city around it, which a suite of the crowd does not test. Free it with
## `free_crowd()`.
func a_crowd(t: TestRunner, map: CityMap, streets: DayStreets = null, lights: TrafficSignals = null) -> Crowd:
	var world := WorldContext.new()
	t.add_child(world)
	var crowd := Crowd.new()
	crowd.name = "Crowd"
	world.add_child(crowd)
	crowd.setup(Shipped.rows(), world, map, lights if lights else TrafficSignals.new(map), streets if streets else DayStreets.new())
	return crowd

## Frees the world `a_crowd()` made, and the crowd and every agent in it with it.
func free_crowd(crowd: Crowd) -> void:
	crowd.get_parent().free()

## An agent of `crowd` placed at a point written out by hand, as a task scene's is.
func an_actor(crowd: Crowd, kind: CrowdAgent.Kind, at: Vector2, way: Vector2, speed: float,
		seed_value := 7) -> CrowdAgent:
	var placed := crowd.add_recipe_actor("rig-%d" % crowd.agent_count(), kind, at, way, speed, seed_value)
	assert(placed["error"] == "", "the rig's agent is placed: %s" % placed["error"])
	return placed["actor"]

## A car placed the same way, at the slowest a car drives.
func a_car_at(crowd: Crowd, at: Vector2, way: Vector2) -> CrowdAgent:
	return an_actor(crowd, CrowdAgent.Kind.CAR, at, way, Tuning.CAR_SPEED.x)

## The streets leaving the junction of the third street up and the fourth across, by the way out.
const ARMS := {Vector2.DOWN: Vector3i(2, 3, 1), Vector2.UP: Vector3i(2, 2, 1), Vector2.RIGHT: Vector3i(2, 3, 0),
		Vector2.LEFT: Vector3i(1, 3, 0)}

## A car placed at `from` on the way to that junction, driving `way`, with every arm but `open` and the one it comes by
## held for the day, driven until it has made one turn or twelve seconds are up: where it stands then and which way it
## points.
func turned_out_by(t: TestRunner, map: CityMap, from: Vector2, way: Vector2, open: Array[Vector2]) -> PackedVector2Array:
	for out: Vector2 in ARMS:
		if out != -way and not out in open:
			map.hold_segment(ARMS[out], HeldStreets.Why.SEAL)
	var crowd := a_crowd(t, map)
	var car := a_car_at(crowd, from, way)
	var turning := false
	var off_the_road := 0
	for frame in 720:
		crowd.use_focus(FakeCrowdFocus.new(car.position))
		crowd.step(1.0 / 60.0)
		if car.is_turning():
			turning = true
			off_the_road += int(not body_is_on_the_road(map, car))
		elif turning:
			break
	t.check(turning and not car.is_turning(), "driving %s it turns and comes out" % way)
	t.check(off_the_road == 0, "driving %s its body keeps to the road (%d frames off it)" % [way, off_the_road])
	var stands := PackedVector2Array([car.position, car.heading()])
	free_crowd(crowd)
	return stands

## Whether every part of a car's body, the ground it stands on (`VehicleFootprint`), is over a road or a crosswalk. **In a
## half turn in the street, and in no other turn, a corner may be past the curb**, by what its circle between the two lanes
## leaves no room for (`_half_turn_passes_the_curb_by()`): the last resort before a barrier, which no road holds whole.
static func body_is_on_the_road(map: CityMap, car: CrowdAgent) -> bool:
	var turn := car.lane().turn()
	var vertical := car.lane().is_vertical()
	var middle := car.lane().street().middle_px(car.lane().corridor_index())
	var passes := _half_turn_passes_the_curb_by(map, car.lane().street()) \
			if turn != null and turn.is_about_face() and turn.junction_box().x < 0 else 0.0
	for along: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		for across: float in [-1.0, 0.0, 1.0]:
			var place := car.position + TheCar.footprint().place_in_it(car.heading(), Vector2(along, across))
			if Tile.is_road(map.tile_at(map.world_to_tile(place))):
				continue
			var toward_the_middle := passes * signf(middle - (place.x if vertical else place.y))
			if passes == 0.0 or not Tile.is_road(map.tile_at(map.world_to_tile(
					place + CarTurn.world(vertical, 0.0, toward_the_middle)))):
				return false
	return true

## How far past the curb of `street` the furthest corner of a car comes in a half turn between its two lanes: 6.8 px on
## the game's streets running up the screen, 0.3 on those running across.
static func _half_turn_passes_the_curb_by(map: CityMap, street: StreetSection) -> float:
	var ground := map.ground_rule().drawn()
	var vertical := street.runs_up()
	var lanes := street.road_lanes()
	var radius := ground.length_of_seen(not vertical, street.lane(lanes[1]).line() - street.lane(lanes[0]).line()) * 0.5
	var corner := Vector2(TheCar.footprint().half_length(false), radius + TheCar.footprint().half_width(true)).length()
	return maxf(0.0, ground.seen_length(not vertical, corner) - street.road_px() * 0.5)
