extends "res://game/recordings/crowd/day.gd"
## The old crowd with her in it, step by step for more than a minute: she walks along sidewalks with and against the
## walkers, stands in their way, runs, waits at a curb and crosses, crosses away from a crosswalk, stands before cars and
## steps out close before one, and walks far enough that the field leaves people behind. Every step writes where she was,
## what the crowd told her and said had happened, a hash of every body and a hash of what she gets from each.
##
## **Her walk is chosen from what the crowd does**, so that she meets it; her place, pace and way are written at every
## step, so the new game walks no walk of its own. `HER_FULL` names steps, `12,40`, at which every body is written too,
## to find what differs.

## A case: seed, day, what kind, and the steps.
## - `walk`: the whole walk.
## - `free`: day 1 with the car-free start on a route by her front step, which she leaves.
## - `doors`: huts and booms stand where people and cars are.
const HER_CASES: Array = [[4242, 5, "walk", 4200], [4242, 1, "free", 1500], [4245, 9, "doors", 1500]]
const LARGE_CASES: Array = [
	[4242, 1, "free", 3600], [4242, 5, "walk", 4200], [4242, 9, "walk", 4200],
	[4243, 1, "free", 3600], [4243, 5, "doors", 4200], [4243, 9, "walk", 4200],
	[4245, 1, "walk", 4200], [4245, 5, "walk", 4200], [4245, 9, "doors", 4200],
]
const WALK := 124.0
const TICK := 1.0 / 60.0
## The segments of a walk, each with its steps; they come round again where a case is longer.
const SEGMENTS: Array = [["with", 420], ["against", 420], ["stand", 360], ["run", 300], ["curb_quiet", 800],
		["curb_main", 800], ["jay", 240], ["cars", 600], ["far", 600], ["out", 240], ["strike", 120]]


## Her as the crowd sees her: a place, a pace and the ground she stands on, and what she is told written down.
class Her extends Stroller:
	var facing := Vector2.RIGHT
	var told: Array[String] = []

	## Overrides Stroller.ground.
	func ground() -> HerGround:
		return HerGround.new(global_position, global_position + facing * Tuning.PLAYER_BODY_RADIUS,
				Stroller.PRAM_BODY_RADIUS)

	## Overrides Stroller.shove.
	func shove(impulse: Vector2) -> void:
		told.append("o shove %s" % PackedVector2Array([impulse]).to_byte_array().hex_encode())

	## Overrides Stroller.warn.
	func warn(level: Alert, seconds: float, _source: StringName = &"") -> void:
		told.append("o warn %d %s" % [level, PackedFloat64Array([seconds]).to_byte_array().hex_encode()])

	## Overrides Stroller.stand_down.
	func stand_down(_source: StringName) -> void:
		told.append("o down")


## A route of her front step's street and one more, with the ground past the lesson's crossing named.
class PastRoute extends TutorialRoute:
	var _past: Rect2i

	func _init(home: StreetNetwork.Segment, streets: Array[StreetNetwork.Segment], past: Rect2i) -> void:
		super(null, home, streets, [] as Array[Vector2i], Vector2i.ZERO, Rect2i())
		_past = past

	## Overrides TutorialRoute.ground_past_the_crossing_with_no_cars.
	func ground_past_the_crossing_with_no_cars() -> Array[Rect2i]:
		var rects: Array[Rect2i] = [_past]
		return rects


var _her: Her
var _crowd: Crowd
var _map: CityMap
var _crossings: Array[Vector2i] = []
var _target: CrowdAgent = null
var _way := Vector2.ZERO
var _legs: Array = []
var _picked := 0
## Each car's number in the order the cars were made, and what was last written of what it was told of her.
var _car_numbers: Dictionary[CrowdAgent, int] = {}
var _answers: Dictionary[int, String] = {}


## Overrides the record of day.gd.
func record(root: Window, folder: String, is_large: bool) -> void:
	var out := FileAccess.open(folder.path_join("her.answers"), FileAccess.WRITE)
	var writer := CityFile.new()
	var full: Array[int] = []
	for word in OS.get_environment("HER_FULL").split(",", false):
		full.append(word.to_int())
	for case: Array in (LARGE_CASES if is_large else HER_CASES):
		var seed_value: int = case[0]
		_keep_the_city(writer, seed_value, folder)
		var day: int = case[1]
		var kind: String = case[2]
		var steps: int = case[3]
		_walk_a_case(root, out, seed_value, day, kind, steps, full)
	out.close()


func _walk_a_case(root: Window, out: FileAccess, seed_value: int, day: int, kind: String, steps: int,
		full: Array[int]) -> void:
	_map = CityGenerator.generate(seed_value, Lattices.game())
	_picked = 0
	_crossings.clear()
	for y in _map.size_in_tiles().y:
		for x in _map.size_in_tiles().x:
			if _map.tile_at(Vector2i(x, y)) == GameEnums.TileType.CROSSING:
				_crossings.append(Vector2i(x, y))
	var world := WorldContext.new()
	root.add_child(world)
	_crowd = Crowd.new()
	world.add_child(_crowd)
	var signals := TrafficSignals.new(_map)
	_crowd.setup(Shipped.rows(), world, _map, signals, DayStreets.new())
	_her = Her.new()
	var bus_script := load("res://src/autoload/event_bus.gd") as GDScript
	var bus: Node = bus_script.new()
	var heard := _her.told
	bus.connect(&"crowd_bumped", func(at: Vector2) -> void: heard.append("t bumped " + _v(at)))
	bus.connect(&"car_near_miss", func(at: Vector2) -> void: heard.append("t nearmiss " + _v(at)))
	bus.connect(&"hard_fail_triggered", func(why: String) -> void: heard.append("t hardfail " + why))
	_crowd.call("use_bus", bus)
	_her.global_position = _map.doorstep_world_position()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 1000 + day
	var route_words := ""
	if kind == "free":
		route_words = _start_car_free()
	_crowd.start_day(day, rng, _her.global_position)
	out.store_line("case %d %d %s %d %d %s" % [seed_value, day, kind, rng.seed, steps, _v(_her.global_position)])
	if route_words != "":
		out.store_line(route_words)
	if kind == "doors":
		_stand_the_doors(out)
	_car_numbers.clear()
	_answers.clear()
	for agent: CrowdAgent in _crowd.agents() + _crowd._parked:
		if agent.lane().kind() == CrowdAgent.Kind.CAR:
			_car_numbers[agent] = _car_numbers.size()
	_crowd.use_player(_her)
	var place := Place.new()
	place.at = _her.global_position
	_crowd.use_focus(place)
	_legs.clear()
	var segment := 0
	var left := 0
	var leg := 0
	var doing := ""
	for step in range(1, steps + 1):
		if left == 0:
			var entry: Array = SEGMENTS[segment % SEGMENTS.size()]
			# The strike ends what a car can do to her, so it is the last thing of a case.
			if entry[0] == "strike" and steps - step > 200:
				segment += 1
				entry = SEGMENTS[segment % SEGMENTS.size()]
			segment += 1
			if kind == "free" and step == 1:
				entry = ["home", 600]
				segment = 0
			doing = entry[0]
			left = entry[1]
			leg = 0
			_begin(doing)
		_drive(doing, leg)
		leg += 1
		left -= 1
		place.at = _her.global_position
		_her.told.clear()
		_crowd._tick_the_crowd(TICK)
		_write_step(out, step, step in full)
	_crowd.use_player(null)
	_crowd.clear()
	root.remove_child(world)
	world.free()
	_her.free()
	bus.free()


## The car-free start on a route from her front step, held at once, and the streets it was laid on.
func _start_car_free() -> String:
	var lattice := _map.lattice()
	var at := _map.world_to_tile(_her.global_position)
	var junction := Vector2i(lattice.across().coordinate_at(at.x * Tuning.TILE_SIZE),
			lattice.up().coordinate_at(at.y * Tuning.TILE_SIZE))
	junction = junction.clamp(Vector2i(1, 1), Vector2i(3, 3))
	var home := StreetNetwork.Segment.new(lattice, junction, true)
	var next := StreetNetwork.Segment.new(lattice, junction + Vector2i(1, 0), true)
	var streets: Array[StreetNetwork.Segment] = [next]
	var past: Rect2i = lattice.sidewalk_bands(next.tile_rect(), next.horizontal)[0]
	var route := PastRoute.new(home, streets, past)
	var start := CarFreeStart.for_route(route, lattice, _crowd.hold_new_cars, _crowd.let_cars_in)
	_crowd.use_car_free_start(start)
	start.hold_now()
	var key_home := home.key()
	var key_next := next.key()
	return "route %d %d %d %d %d %d" % [key_home.x, key_home.y, key_home.z, key_next.x, key_next.y, key_next.z]


## Huts on the way of eight walkers and booms on the way of six cars, the last of them one that holds no car.
func _stand_the_doors(out: FileAccess) -> void:
	var huts := 0
	var gates: Array[GateState] = []
	for agent: CrowdAgent in _nearest(_her.global_position, false):
		if huts == 8:
			break
		var at := agent.position + agent.heading() * 150.0
		var hold := WalkerDoorHold.new(_map.lattice())
		hold.stand_at(at)
		_crowd.door_holds().append(hold)
		out.store_line("hut " + _v(at))
		huts += 1
	for agent: CrowdAgent in _nearest(_her.global_position, true):
		if gates.size() == 6:
			break
		var at := agent.position + agent.heading() * 260.0
		var holds := gates.size() < 5
		gates.append(GateState.new(at, holds))
		out.store_line("gate %s %d" % [_v(at), int(holds)])
	_crowd.set_gates(gates)


# ------------------------------------------------------------------ her walk ---

func _nearest(to: Vector2, cars: bool) -> Array[CrowdAgent]:
	var found: Array[CrowdAgent] = []
	for agent: CrowdAgent in _crowd.agents():
		if (agent.lane().kind() == CrowdAgent.Kind.CAR) == cars:
			found.append(agent)
	found.sort_custom(func(one: CrowdAgent, two: CrowdAgent) -> bool:
		return one.position.distance_squared_to(to) < two.position.distance_squared_to(to))
	return found


func _is_road(at: Vector2) -> bool:
	return Tile.is_road(_map.tile_at(_map.world_to_tile(at)))


## A walker near her, another each time.
func _a_walker() -> CrowdAgent:
	var found := _nearest(_her.global_position, false)
	_picked += 1
	return found[_picked % mini(found.size(), 4)] if not found.is_empty() else null


## A car that drives, with road `ahead` px before it.
func _a_car(ahead: float, least_speed: float) -> CrowdAgent:
	for agent: CrowdAgent in _nearest(_her.global_position, true):
		if agent.speed() >= least_speed and _is_road(agent.position + agent.heading() * ahead):
			return agent
	return null


## The crosswalk nearest the city's middle on the widest road, or on the narrowest: the sidewalk tile before it, the way
## across it and the road's width. Empty where there is none.
func _a_crossing(widest: bool) -> Array:
	var middle := _map.world_size() * 0.5
	var best: Array = []
	var best_width := 0.0
	var best_off := INF
	for tile in _crossings:
		var width := float(_map.road_px_at(tile))
		var off := _map.tile_to_world(tile).distance_squared_to(middle)
		if not best.is_empty() and (width < best_width if widest else width > best_width):
			continue
		if width == best_width and off >= best_off:
			continue
		for way: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
			if _map.tile_at(tile - way) == GameEnums.TileType.SIDEWALK:
				best = [_map.tile_to_world(tile - way), Vector2(way), width]
				best_width = width
				best_off = off
				break
	return best


func _begin(what: String) -> void:
	_target = null
	_way = Vector2.ZERO
	_legs.clear()
	match what:
		"with", "against", "stand", "run":
			_target = _a_walker()
			if _target != null:
				var ahead := -45.0 if what == "with" else 70.0
				_her.global_position = _target.position + _target.heading() * ahead
		"curb_quiet", "curb_main":
			var found := _a_crossing(what == "curb_main")
			if not found.is_empty():
				var curb: Vector2 = found[0]
				var width: float = found[2]
				_way = found[1]
				_her.global_position = curb
				var across := int((width + 2.0 * Tuning.TILE_SIZE) / WALK * 60.0)
				_legs = [[420, Vector2.ZERO], [across, _way * WALK], [30, Vector2.ZERO], [across, -_way * WALK]]
		"jay":
			_begin_jay()
		"far":
			_way = Vector2.RIGHT if _her.global_position.x < _map.world_size().x * 0.5 else Vector2.LEFT
		"home":
			_way = Vector2.RIGHT


## From the sidewalk straight over a road where no crosswalk is.
func _begin_jay() -> void:
	var from := _map.world_to_tile(_her.global_position)
	for reach in range(1, 40):
		for y in range(-reach, reach + 1):
			for x in range(-reach, reach + 1):
				var tile := from + Vector2i(x, y)
				if _map.tile_at(tile) != GameEnums.TileType.ROAD:
					continue
				for way: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
					if _map.tile_at(tile - way) == GameEnums.TileType.SIDEWALK:
						_her.global_position = _map.tile_to_world(tile - way)
						_way = Vector2(way)
						return


## Sets her pace for this step and moves her by it.
func _drive(what: String, leg: int) -> void:
	var pace := Vector2.ZERO
	match what:
		"with", "against", "run":
			if leg % 90 == 0:
				_target = _a_walker()
			if _target != null and is_instance_valid(_target):
				var ahead := 30.0 if what == "with" else 0.0
				var aim := _target.position + _target.heading() * ahead
				pace = _her.global_position.direction_to(aim) * (Tuning.RUN_SPEED if what == "run" else WALK)
				# Up to him, and then along his line, so that the two meet from behind or head on.
				if _her.global_position.distance_to(_target.position) < 6.0:
					pace = _target.heading() * (WALK if what == "with" else -WALK)
		"curb_quiet", "curb_main":
			var at := leg
			for part: Array in _legs:
				var length: int = part[0]
				if at < length:
					pace = part[1]
					break
				at -= length
			if _way != Vector2.ZERO and pace == Vector2.ZERO:
				_her.facing = _way
		"jay":
			pace = _way * WALK
		"far":
			pace = _way * (Tuning.RUN_SPEED if leg >= 300 else WALK)
			# A step round now and then, so that the field moves across the streets too.
			if leg % 200 >= 150:
				pace = Vector2.DOWN * WALK
		"home":
			if leg >= 120:
				pace = _way * WALK if leg < 360 else Vector2.DOWN * Tuning.RUN_SPEED
		"cars":
			if leg % 200 == 0:
				var car := _a_car(380.0, 40.0)
				if car != null:
					_way = car.heading()
					_her.global_position = car.position + _way * 380.0
					_her.facing = Vector2(-_way.y, _way.x)
			# She stands in its way, then steps out of its lane.
			elif leg % 200 >= 150:
				pace = Vector2(-_way.y, _way.x) * WALK
		"out":
			var round_of := floori(leg / 80.0)
			if leg % 80 == 0:
				var car := _a_car(130.0, 80.0)
				if car != null:
					_way = car.heading()
					var side := Vector2(-_way.y, _way.x)
					_her.global_position = car.position + _way * (110.0 + 40.0 * round_of) + side * 48.0
			pace = Vector2(_way.y, -_way.x) * (Tuning.RUN_SPEED if round_of == 2 else WALK)
		"strike":
			if leg % 40 == 0:
				var car := _a_car(60.0, 90.0)
				if car != null:
					_way = car.heading()
					_her.global_position = car.position + _way * 62.0
	_her.velocity = pace
	if pace != Vector2.ZERO:
		_her.facing = pace.normalized()
		_her.global_position += pace * TICK


# ------------------------------------------------------------------ what is written ---

func _v(at: Vector2) -> String:
	return _f32(at.x) + " " + _f32(at.y)


func _write_step(out: FileAccess, step: int, is_full: bool) -> void:
	var here := _her.global_position
	var bodies: Array[String] = []
	var given: Array[String] = []
	# A fixed reach, so that both games ask the same bodies what she gets of them.
	var reach := 600.0
	var index := 0
	for agent: CrowdAgent in _crowd.agents():
		bodies.append(_body(agent))
		if agent.position.distance_squared_to(here) <= reach * reach:
			var mood := agent.mood()
			var gives := mood.contribution_at(here)
			if gives > 0.0:
				given.append("%d g %s" % [index, _f64(gives)])
			if step % 10 == 0:
				var impact := mood.expected_impact_at(here)
				if impact != 0.0:
					given.append("%d e %s" % [index, _f64(impact)])
				if mood.will_be_lethal(here):
					given.append("%d l" % index)
		index += 1
	for gate: GateState in _crowd._gates:
		bodies.append("g %d %s" % [int(gate.is_boom_up()), _f64(gate.held_for())])
	for hold: WalkerDoorHold in _crowd.door_holds():
		bodies.append("h %d" % hold.committed())
	out.store_line("s %d %s %s %s %d %d" % [step, _v(here), _v(_her.velocity), _v(_her.facing),
			"\n".join(bodies).hash(), "\n".join(given).hash()])
	_write_what_cars_were_told(out)
	for line in _her.told:
		out.store_line(line)
	if is_full:
		for line in bodies:
			out.store_line("b " + line)
		for line in given:
			out.store_line("x " + line)


## What each car holds of her after the step, where it changed: how it goes past her is another part's answer in the new
## game (`finding-the-way`), so the new crowd is handed the old one's.
func _write_what_cars_were_told(out: FileAccess) -> void:
	for agent: CrowdAgent in _crowd.agents():
		if agent.lane().kind() != CrowdAgent.Kind.CAR:
			continue
		var strategy := agent.lane().strategy() as CarStrategy
		var told := strategy._past_her
		var turn := agent.lane().turn()
		var off := 0.0
		var lands := Vector2.ZERO
		if turn != null:
			off = turn.off_its_line()
			lands = turn.lands_at()
		var flags := int(told.is_worked_out()) + 2 * int(told.holds_before_the_junction()) + 4 * int(told.may_set_off())
		var words := "%s %s %d %s %s %s" % [_f64(told.pace()), _f64(told.room()), flags,
				_f64(strategy._over_for_her), _f64(off), _v(lands)]
		var number: int = _car_numbers[agent]
		if words != _answers.get(number, ""):
			_answers[number] = words
			out.store_line("a %d %s" % [number, words])
