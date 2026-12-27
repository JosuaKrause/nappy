extends "res://game/recordings/crowd/day.gd"
## The old crowd with her in it, step by step for more than a minute: she walks along sidewalks with and against the
## walkers, stands in their way, runs, waits at a curb and crosses, crosses away from a crosswalk, stands before cars and
## steps out close before one, and walks far enough that the field leaves people behind; an opening shot's camera goes
## over it before she comes; figures of events walk and drive in it.
##
## **Her walk is chosen from what the crowd does**, so that she meets it; her place, pace and way are written at every
## step, so the new game walks no walk of its own. What the crowd told her and said had happened, every body and what she
## gets from each go into one hash that runs on from step to step, written at each tenth. At a step at which something
## happened to her the lines themselves are written too, with the bodies near her. `HER_FULL` names steps, `12,40`, at
## which every line is, to find what differs.

const Figures := preload("figures.gd")
const Walks := preload("walks.gd")
## A case: seed, day, what kind, and the steps.
## - `walk`: the whole walk.
## - `free`: day 1 with the car-free start on the city's own tutorial route, which she leaves.
## - `second`: day 1's second crossing: she stands before it, at its curb and over it, turns back, leaves and comes again,
##   and goes on past its street, so that a car waits for her, comes by, the next follows and the cars are let in.
## - `doors`: huts and booms stand where people and cars are.
## - `figures`: figures of events walk, stand and drive among the crowd while she walks.
## - `shot`: day 1's opening shot, whose camera comes to her door before she walks.
## - `cut`: the same, cut to her door half way.
const HER_CASES: Array = [
	[4242, 5, "walk", 880], [4242, 1, "free", 330], [4245, 9, "doors", 330], [4242, 1, "shot", 660],
	[4245, 5, "figures", 330], [4242, 1, "second", 1500],
]
const LARGE_CASES: Array = [
	[4242, 1, "free", 3600], [4242, 5, "walk", 4200], [4242, 9, "walk", 4200],
	[4243, 1, "free", 3600], [4243, 5, "doors", 4200], [4243, 9, "walk", 4200],
	[4245, 1, "walk", 4200], [4245, 5, "walk", 4200], [4245, 9, "doors", 4200],
	[4242, 1, "shot", 1800], [4243, 1, "shot", 1800], [4245, 1, "cut", 1800],
	[4242, 5, "figures", 1500], [4243, 9, "figures", 1500], [4245, 5, "figures", 1500],
	[4242, 1, "second", 3600], [4243, 1, "second", 3600], [4245, 1, "second", 3600],
]
const WALK := 124.0
const TICK := 1.0 / 60.0
## The segments of a walk, each with its steps; they come round again where a case is longer.
const SEGMENTS: Array = [["with", 420], ["against", 420], ["stand", 360], ["run", 300], ["curb_quiet", 800],
		["curb_main", 800], ["jay", 240], ["cars", 600], ["far", 600], ["out", 240], ["strike", 120]]
## The same for the small set.
const SHORT_SEGMENTS: Array = [["with", 70], ["against", 100], ["run", 60], ["out", 80], ["curb_quiet", 220],
		["cars", 180], ["jay", 50], ["strike", 120]]
## How fast an opening shot's camera goes, in px a second, and how far from her door it sets out.
const SHOT_SPEED := 300.0
const SHOT_FROM := Vector2(2300.0, 700.0)
## How near a body is to be written where something happened to her, in px.
const NEAR := 60.0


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


## A camera that goes straight to her door.
class ShotWay extends CameraWay:
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var elapsed := 0.0

	## Overrides CameraWay.now.
	func now() -> float:
		return elapsed

	## Overrides CameraWay.ends_at.
	func ends_at() -> float:
		return from.distance_to(to) / SHOT_SPEED

	## Overrides CameraWay.point_at.
	func point_at(moment: float) -> Vector2:
		return from.lerp(to, minf(moment / ends_at(), 1.0))

	func picture() -> Rect2:
		return Rect2(to - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)

	## What the shot keeps its cars out of, as `OpeningShot._car_patch()`.
	func patch() -> HeldGround:
		return HeldGround.new(picture(), Tuning.CAR_SPEED.y * maxf(ends_at() - elapsed, 0.0) + 100.0)


## The city's navigator, which writes down every step that the ground does not let a pushed walker take whole.
class Slides extends Navigator:
	var _told: Array[String]

	func _init(map: WorldMap, told: Array[String]) -> void:
		super(map)
		_told = told

	## Overrides Navigator.step.
	func step(from: Vector2, delta: Vector2, mover: Mover) -> Vector2:
		var taken := super(from, delta, mover)
		if taken != delta:
			_told.append("n " + PackedVector2Array([from, delta, taken]).to_byte_array().hex_encode())
		return taken


var _her: Her
## The kind of the case under way, the route its cars were held on, and her legs at its second crossing: each a place, the
## steps she stands there, and whether she is put there rather than walking to it.
var _kind := ""
var _route: TutorialRoute = null
var _stops: Array = []
var _crowd: Crowd
var _map: CityMap
var _crossings: Array[Vector2i] = []
var _target: CrowdAgent = null
var _way := Vector2.ZERO
var _legs: Array = []
var _picked := 0
## Each car's number in the order the cars were made, and what was last written of what it was told of her.
var _car_numbers: Dictionary[CrowdAgent, int] = {}
var _answers: Dictionary[int, PackedStringArray] = {}
var _segments: Array = SEGMENTS
var _view: Walks.MovingView
var _figures: Figures = null
var _figures_said: Dictionary[int, String] = {}
var _sum := 0
## Her place, velocity and way as last written.
var _was: Array[Vector2] = []


## Overrides the record of day.gd.
func record(root: Window, folder: String, is_large: bool) -> void:
	var out := FileAccess.open(folder.path_join("her.answers"), FileAccess.WRITE)
	var writer := CityFile.new()
	var full: Array[int] = []
	for word in OS.get_environment("HER_FULL").split(",", false):
		full.append(word.to_int())
	_segments = SEGMENTS if is_large else SHORT_SEGMENTS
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
	_view = Walks.MovingView.new()
	_crowd.equip(_view, CrowdTiming.new(), null)
	world.add_child(_crowd)
	var signals := TrafficSignals.new(_map)
	_her = Her.new()
	_crowd.setup(Shipped.rows(), world, _map, signals, DayStreets.new(), Slides.new(_map, _her.told))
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
	_kind = kind
	if kind in ["free", "second"]:
		route_words = _start_car_free()
	_view.look_at(_her.global_position)
	_crowd.start_day(day, rng, _her.global_position)
	_sum = 0
	_was = [_her.global_position, Vector2.ZERO, _her.facing]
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
	var place := Place.new()
	place.at = _her.global_position
	var shot: ShotWay = null
	if kind in ["shot", "cut"]:
		shot = _begin_a_shot(out, place)
	else:
		_crowd.use_player(_her)
		_crowd.use_focus(place)
	_figures = Figures.new(_map, _view) if kind == "figures" else null
	_figures_said.clear()
	_legs.clear()
	var segment := 0
	var left := 0
	var leg := 0
	var doing := ""
	for step in range(1, steps + 1):
		if shot != null:
			if shot.elapsed >= shot.ends_at():
				_end_the_shot(out, place)
				shot = null
			else:
				shot.elapsed = shot.ends_at() if kind == "cut" and step == 200 else shot.elapsed + TICK
				place.at = shot.point_at(shot.elapsed)
				_view.look_at(place.at)
				_her.told.clear()
				_crowd.hold_new_cars_in(shot.patch())
				_crowd._tick_the_crowd(TICK)
				_write_step(out, step, step in full)
				if kind == "cut" and step == 200:
					out.store_line("cut")
					_crowd.park_cars_in(shot.picture())
					_crowd.place_the_walkers_anew()
				continue
		if kind in ["shot", "cut"] and step % 400 == 0:
			out.store_line("let")
			_crowd.let_cars_in()
		if kind == "second":
			if step == 1:
				_begin_the_second_crossing(steps)
			_drive_to_the_stop()
		elif left == 0:
			var entry: Array = _segments[segment % _segments.size()]
			# The strike ends what a car can do to her, so it is the last thing of a case.
			if entry[0] == "strike" and steps - step > 200:
				segment += 1
				entry = _segments[segment % _segments.size()]
			segment += 1
			if kind == "free" and step == 1:
				entry = ["home", 600 if _segments == SEGMENTS else 200]
				segment = 0
			doing = entry[0]
			left = entry[1]
			leg = 0
			_begin(doing)
		if kind != "second":
			_drive(doing, leg)
			leg += 1
			left -= 1
		place.at = _her.global_position
		_view.look_at(place.at)
		_her.told.clear()
		if _figures != null:
			_figures.step(_crowd, step)
		_crowd._tick_the_crowd(TICK)
		_write_step(out, step, step in full)
	if _figures != null:
		_figures.leave()
	_crowd.use_player(null)
	_crowd.clear()
	root.remove_child(world)
	world.free()
	_her.free()
	bus.free()


## The camera sets out to her door, over streets that have their people and cars from the first picture on, as `Main`
## has it: the cars of its way are written down in the order they are laid out in, with how many numbers of the shot's own
## draws that took.
func _begin_a_shot(out: FileAccess, place: Place) -> ShotWay:
	var shot := ShotWay.new()
	shot.to = _her.global_position
	var middle := _map.world_size() * 0.5
	shot.from = shot.to + SHOT_FROM * Vector2(1.0 if shot.to.x < middle.x else -1.0, 1.0 if shot.to.y < middle.y else -1.0)
	place.at = shot.from
	_view.look_at(place.at)
	_crowd.use_focus(place)
	var walkers := RandomNumberGenerator.new()
	walkers.seed = hash("opening_shot_walkers:%d" % _map.city_seed())
	_crowd.seat_walkers_for_the_shot(walkers)
	var cars := RandomNumberGenerator.new()
	cars.seed = hash("opening_shot_cars:%d" % _map.city_seed())
	var planned := RandomNumberGenerator.new()
	planned.seed = cars.seed
	var counted := RandomNumberGenerator.new()
	counted.seed = cars.seed
	var surveyor := _crowd._make_an_agent(CrowdAgent.Kind.CAR)
	surveyor.take_a_survey(CrowdAgent.Kind.CAR, _map, _crowd._field)
	var timetable := PanTimetable.new(_map.lattice(), LanePlaces.new(_map, surveyor), shot, _crowd._shot_car_room, planned)
	var drawn := 0
	while counted.state != planned.state:
		counted.randi()
		drawn += 1
	out.store_line("shot %s %d %d %d" % [_v(shot.from), walkers.seed, cars.seed, drawn])
	for entry in timetable._entries:
		var lane := entry.lane()
		out.store_line("car %d %d %d %d %s" % [int(lane.is_vertical()), lane.corridor(), lane.offset(), int(lane.direction()),
				PackedFloat64Array([entry._across, entry._speed, entry._along, entry._since, entry._enters, entry._leaves])
						.to_byte_array().hex_encode()])
	_crowd.seat_cars_for_the_shot(shot, cars)
	_crowd.hold_new_cars_in(shot.patch())
	return shot


## The view is hers again, and she is there.
func _end_the_shot(out: FileAccess, place: Place) -> void:
	out.store_line("hers")
	_crowd.let_go_of_the_shot_cars()
	_crowd.hold_new_cars()
	_crowd.let_go_of_the_shot_walkers()
	place.at = _her.global_position
	_crowd.use_player(_her)
	_crowd.use_focus(place)


## The car-free start on the city's tutorial route, held at once, as `DayDirector` begins it; and what the route says of
## its streets: the doorstep's street, which lesson street she crosses with cars about, each lesson street with her side of
## it, and the junctions.
func _start_car_free() -> String:
	var lattice := _map.lattice()
	_route = TutorialWalks.on(_map).route_for(DaySpec.TutorialWalk.FIRST)
	var route := _route
	var wait_with_one := func() -> void:
		var street := route.street_crossed_with_cars()
		_crowd.wait_with_a_car_at(street, route.arrives_at(street))
	var start := CarFreeStart.for_route(route, lattice, _crowd.hold_new_cars, _crowd.let_cars_in, wait_with_one,
			_crowd.send_cars_by)
	_crowd.use_car_free_start(start)
	start.hold_now()
	var streets := route.lesson_streets()
	var crossed := route.street_crossed_with_cars()
	var words: Array[int] = []
	var home := route.doorstep_street().key()
	words.append_array([home.x, home.y, home.z])
	var at := -1
	for index in streets.size():
		if streets[index].key() == crossed.key():
			at = index
	words.append_array([at, streets.size()])
	var sides := route._line()
	for index in streets.size():
		var key := streets[index].key()
		words.append_array([key.x, key.y, key.z, sides[index]])
	for junction in route.junctions():
		words.append_array([junction.x, junction.y])
	return "route " + " ".join(words.map(func(word: int) -> String: return str(word)))


## Her stops at the second crossing, on the ground the car-free start asks of, fitted to a case of `steps`.
func _begin_the_second_crossing(steps: int) -> void:
	var grid := _map.lattice().grid()
	var streets := _route.lesson_streets()
	var at := -1
	for index in streets.size():
		if streets[index].key() == _route.street_crossed_with_cars().key():
			at = index
	var third := grid.rect_of(_route.ground_before_the_crossing_with_cars()[0])
	var curb := grid.rect_of(_route.ground_before_the_crossing_with_cars()[1]).get_center()
	var whole := grid.rect_of(_route.line_sidewalk(streets[at - 1]))
	# The end of the street before that is away from the crossing: as far from its middle as the nearer third, the other way.
	var along := whole.get_center() * 2.0 - third.get_center()
	var far := Vector2(along.x, whole.get_center().y) if streets[at - 1].horizontal \
			else Vector2(whole.get_center().x, along.y)
	var over := grid.rect_of(_route.line_sidewalk(streets[at])).get_center()
	var home := grid.rect_of(_route.line_sidewalk(_route.doorstep_street())).get_center()
	var past := grid.rect_of(_route.ground_where_the_cars_come_in()[0]).get_center()
	var share := float(steps) / 3600.0
	_stops = []
	for stop: Array in [[far, 300, true], [curb, 900, false], [over, 300, false], [far, 240, true], [curb, 600, false],
			[home, 200, true], [far, 200, true], [curb, 300, false], [past, 600, true]]:
		var length: int = stop[1]
		_stops.append([stop[0], maxi(1, roundi(length * share)), stop[2]])


## Sets her pace for this step toward the stop she is on and moves her by it; a stop's steps count once she is there.
func _drive_to_the_stop() -> void:
	var stop: Array = _stops[0]
	var to: Vector2 = stop[0]
	var is_put: bool = stop[2]
	if is_put:
		_her.global_position = to
		stop[2] = false
	var pace := Vector2.ZERO
	if _her.global_position.distance_to(to) > WALK * TICK:
		pace = _her.global_position.direction_to(to) * WALK
	else:
		var left: int = stop[1]
		stop[1] = left - 1
		if left <= 1 and _stops.size() > 1:
			_stops.remove_at(0)
	_her.velocity = pace
	if pace != Vector2.ZERO:
		_her.facing = pace.normalized()
		_her.global_position += pace * TICK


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
				_legs = [[420 if _segments == SEGMENTS else 60, Vector2.ZERO], [across, _way * WALK], [30, Vector2.ZERO], [across, -_way * WALK]]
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


## One step: a line with what she did, where it is not what follows from the last (`_what_she_did()`), and with the sum;
## what she met of the ground, the figures and the cars' answers; and the lines themselves where they are asked for.
func _write_step(out: FileAccess, step: int, is_full: bool) -> void:
	var here := _her.global_position
	var bodies: Array[String] = []
	var given: Array[String] = []
	var near: Array[int] = []
	var index := 0
	for agent: CrowdAgent in _crowd.agents():
		bodies.append(_body(agent))
		if agent.position.distance_squared_to(here) <= NEAR * NEAR:
			near.append(index)
		# A fixed reach, so that both games ask the same bodies what she gets of them.
		if agent.position.distance_squared_to(here) <= 600.0 * 600.0:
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
	# What she is told first, and then what is said to have happened: the new game has a list of each.
	var told: Array[String] = _her.told.filter(func(line: String) -> bool: return line.begins_with("o "))
	var happened: Array[String] = _her.told.filter(func(line: String) -> bool: return line.begins_with("t "))
	var slides: Array[String] = _her.told.filter(func(line: String) -> bool: return line.begins_with("n "))
	var something := not happened.is_empty()
	told.append_array(happened)
	_sum = "\n".join([str(_sum)] + told + bodies + given).hash()
	var words := "s" + _what_she_did()
	if step % 10 == 0 or something or is_full:
		words += " h%d" % _sum
	out.store_line(words)
	for line in slides:
		out.store_line(line)
	_write_the_figures(out)
	_write_what_cars_were_told(out)
	if not something and not is_full:
		return
	for line in told:
		out.store_line(line)
	for i in bodies.size():
		if is_full or i in near:
			out.store_line("b %d %s" % [i, bodies[i]])
	if is_full:
		for line in given:
			out.store_line("x " + line)


## Her velocity where it is another, her way where she does not look where she goes, and her place where it is not the
## last with a step of that velocity.
func _what_she_did() -> String:
	var at := _her.global_position
	var velocity := _her.velocity
	var words := ""
	if velocity != _was[1]:
		words += " v" + _place(velocity)
	if _her.facing != (_was[2] if velocity == Vector2.ZERO else velocity.normalized()):
		words += " f" + _place(_her.facing)
	if at != _was[0] + velocity * TICK:
		words += " p" + _place(at)
	_was = [at, velocity, _her.facing]
	return words


func _place(at: Vector2) -> String:
	return PackedVector2Array([at]).to_byte_array().hex_encode()


## The figures of events on the map's list, where they are not as they were.
func _write_the_figures(out: FileAccess) -> void:
	if _figures == null:
		return
	for move in _figures.there():
		var half := _figures.half_of(move)
		var words := "%s %s %d %s %s" % [_place(move.stands_at()), _f64(move.body_radius()), int(move.is_walked_round()),
				_place(half), _place(_figures.drives() if half != Vector2.ZERO else Vector2.ZERO)]
		var number := _figures.number_of(move)
		if words != _figures_said.get(number, ""):
			_figures_said[number] = words
			out.store_line("m %d %s" % [number, words])


## What each car holds of her after the step, where it changed: how it goes past her is another part's answer in the new
## game (`finding-the-way`), so the new crowd is handed the old one's.
func _write_what_cars_were_told(out: FileAccess) -> void:
	# A car brought to the second crossing is made after the day's start and takes the next number, as the new game
	# numbers it, also one that is held aside again in the step that made it. The cars of an opening shot take none.
	if _kind in ["free", "second"]:
		for agent: CrowdAgent in _crowd.agents() + _crowd._parked:
			if agent.lane().kind() == CrowdAgent.Kind.CAR and not _car_numbers.has(agent):
				_car_numbers[agent] = _car_numbers.size()
	for agent: CrowdAgent in _crowd.agents():
		if agent.lane().kind() != CrowdAgent.Kind.CAR:
			continue
		if not _car_numbers.has(agent):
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
		var words := PackedStringArray(["p" + _f64(told.pace()), "r" + _f64(told.room()), "f%d" % flags,
				"o" + _f64(strategy._over_for_her), "t" + _f64(off), "l" + _place(lands)])
		var number: int = _car_numbers[agent]
		var were: PackedStringArray = _answers.get(number, PackedStringArray(["", "", "", "", "", ""]))
		var line := ""
		for i in words.size():
			if words[i] != were[i]:
				line += " " + words[i]
		if line != "":
			_answers[number] = words
			out.store_line("a %d%s" % [number, line])
