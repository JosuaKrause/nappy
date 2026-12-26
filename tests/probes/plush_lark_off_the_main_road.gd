extends "res://tests/crowd_street_rig.gd"
## **She crosses the main road at the corner of a side street a car turns off into** (the queue entry plush-lark): the car
## comes down the main road, goes over or stands on the main road's crosswalk and turns onto the side street's, while she
## stands within 7 px of the edge at that corner, or comes along the sidewalk to it, and sets out over the main road. She
## goes on to the other curb, whatever her crosswalk's end, and some stop half way or turn back. A line for each of her
## corners, how often she was struck there, how often by a car that had stood near her since she came, and how often a
## moving car's front or side touched her body.
##
## `OFF_LIGHT` says when she sets out: `green`, within a second and a half after her light turns green; `before`, up to the
## amber's length before it; `after`, in the second after the amber has ended her green; `dark`, with the power out.
## `OFF_CASES` cases (600), drawn from `OFF_SEED`, the first `OFF_FROM` of them skipped. `OFF_SAY=1` prints each strike.
##
## It reads nothing of how a car makes sure of her, so it runs on a tree from before as well. Run it with
## `tools/test.sh probes/plush_lark_off_the_main_road.gd`.

const BUS := preload("res://src/autoload/event_bus.gd")
const TICK := 1.0 / 30.0
const TURNS_AT := 12.0
## The third street of either direction, and the junction they make.
const HERE := 2
const BOX := Vector2i(HERE, HERE)
## A car stands below this many px/s, and is near her within so many px.
const STANDS := 1.0
const NEAR := 90.0
## How far she goes on over the sidewalk past the curb before a case is over, in px and not in seconds, so that a tree
## where she walks faster asks no further than the sidewalk either: past it she would run through houses, or out over the
## next road.
const GOES_ON := 60.0

var _map: CityMap
var _lights: TrafficSignals
var _crowd: Crowd = null
var _says_every_tick := false

func run(t: TestRunner) -> void:
	_map = StreetMap.full(HERE)
	var light := OS.get_environment("OFF_LIGHT")
	light = "green" if light == "" else light
	var rng := RandomNumberGenerator.new()
	var cells: Dictionary[String, PackedInt32Array] = {}
	var first := int(OS.get_environment("OFF_FROM"))
	var cases := int(OS.get_environment("OFF_CASES")) if OS.has_environment("OFF_CASES") else 600
	for i in range(first, cases):
		rng.seed = hash([int(OS.get_environment("OFF_SEED")), light, i])
		var case := _drawn(rng, light)
		var met := _crosses(t, case)
		var cell: String = case["cell"]
		if not cells.has(cell):
			cells[cell] = PackedInt32Array([0, 0, 0, 0, 0])
		for column in 5:
			cells[cell][column] += int(met[["ran", "stood", "struck", "struck_from_a_stand", "touched"][column]])
		if met["struck"] and OS.has_environment("OFF_SAY"):
			print("OFF struck, case %d: %s, %s" % [i, case, met])
	var all := PackedInt32Array([0, 0, 0, 0, 0])
	for cell: String in cells:
		print("OFF %s, %s: %d cases, %d with a car standing near her as she sets out, struck %d, by one that had stood %d, touched %d" \
				% ([light, cell] + Array(cells[cell])))
		for column in 5:
			all[column] += cells[cell][column]
	print("OFF %s, seed %s, all: %d cases, %d with a car standing, struck %d, by one that had stood %d, touched %d" \
			% ([light, OS.get_environment("OFF_SEED")] + Array(all)))
	_give_up_the_crowd()
	t.check(true, "ran")

func _drawn(rng: RandomNumberGenerator, light: String) -> Dictionary:
	var up := Lattices.up()
	var across := Lattices.across()
	var goes := 1.0 if rng.randf() < 0.5 else -1.0
	# Every second one is the case a review found: a car that turns toward its own curb, and her at that corner, near the
	# side street's road, where she comes to the edge as the car comes over the paint and stands in its way.
	var is_the_corner := rng.randf() < 0.5
	var turns := -goes if is_the_corner or rng.randf() < 0.5 else goes
	# The crosswalk the car comes to first, three times in four, and the curb on the side it turns to as often.
	var is_near := is_the_corner or rng.randf() < 0.6
	var is_that_side := is_the_corner or rng.randf() < 0.6
	var low_end := (goes > 0.0) == is_near
	var on_the_high_side := (turns > 0.0) == is_that_side
	var depth := across.sidewalk_px()
	# Measured from the side street's road.
	var off_the_corner := depth * rng.randf() * (0.4 if is_the_corner else 1.0)
	var along := across.start_px(HERE) + depth - off_the_corner if low_end \
			else across.end_px(HERE) - depth + off_the_corner
	var back := rng.randf_range(0.5, 7.0)
	var road_low := up.start_px(HERE) + up.sidewalk_px()
	var over := -1.0 if on_the_high_side else 1.0
	var at := Vector2(road_low + up.road_px() + back if on_the_high_side else road_low - back, along)
	var faces: Vector2 = [Vector2(over, 0.0), Vector2(over, 0.0), Vector2.UP, Vector2.DOWN][rng.randi() % 4]
	# On foot she comes along the main road's sidewalk or the side street's, away from the junction.
	var comes_from := Vector2.ZERO
	if is_the_corner or rng.randf() < 0.5:
		comes_from = Vector2(0.0, -1.0 if low_end else 1.0) if rng.randf() < 0.5 else Vector2(-over, 0.0)
		comes_from *= rng.randf_range(40.0, 160.0)
	# It comes to its line while the main road still has its green, so that it can be on the paint when her light changes.
	var from := rng.randf_range(60.0, 240.0)
	var fast := rng.randf_range(Tuning.CAR_SPEED.x, Tuning.CAR_SPEED.y)
	var amber := Tuning.signal_amber_seconds(across.width_px())
	var clears_before := 0.0 if light == "dark" else amber if light != "after" \
			else 2.0 * amber + Tuning.SIGNAL_SIDE_GREEN_SECONDS
	var after_it := rng.randf_range(0.3, 4.0)
	return {
		"cell": "the corner a car turns round close by" if is_the_corner else "%s crosswalk, curb %s" % ["near" if is_near else "far",
				"it turns to" if is_that_side else "it turns from"],
		"goes": goes, "turns": turns, "at": at, "over": Vector2(over, 0.0), "road": up.road_px(), "faces": faces, "comes_from": comes_from,
		# At the corner she comes to the edge as the car comes over the paint, and waits there; elsewhere she walks on.
		"waits": maxf(0.0, clears_before + after_it + rng.randf_range(-1.0, 0.5)) if is_the_corner else 0.0,
		# Whoever waits there has stood some time as the car comes: cars wait for the first seconds of it and then go.
		"stood_before": rng.randf_range(0.0, 7.0) if comes_from == Vector2.ZERO else 0.0,
		"pace": Tuning.WALK_SPEED if rng.randf() < 0.5 else Tuning.RUN_SPEED,
		"turned": rng.randf_range(-35.0, 35.0),
		"does": ["goes on", "goes on", "goes on", "stops half way", "turns back"][rng.randi() % 5],
		"half": rng.randf_range(0.15, 0.8), "stops_for": rng.randf_range(0.4, 2.0),
		"sets_out": rng.randf_range(-amber, 0.0) if light == "before" \
				else rng.randf_range(0.0, 1.0) if light == "after" else rng.randf_range(0.0, 1.5),
		"light": light, "car_leads": from / fast + clears_before + after_it, "car_from": from,
		"car_speed": fast,
		"another": rng.randf_range(80.0, 150.0) if rng.randf() < 0.4 else 0.0,
	}

func _crosses(t: TestRunner, case: Dictionary) -> Dictionary:
	var crowd := _the_crowd(t)
	var bus: BUS = BUS.new()
	crowd.use_bus(bus)
	var at: Vector2 = case["at"]
	var comes_from: Vector2 = case["comes_from"]
	var faces: Vector2 = case["faces"] if comes_from == Vector2.ZERO else -comes_from.normalized()
	var her := _her(t, at + comes_from, faces)
	crowd.use_player(her)
	crowd.use_focus(StrollerFocus.new(her))
	var light: String = case["light"]
	_lights.use_power(light != "dark")
	# Before she sets out: the car's lead, and her own way along the sidewalk.
	var pace: float = case["pace"]
	var comes_for := comes_from.length() / pace
	var waits: float = case["waits"]
	var lead := maxf(float(case["car_leads"]) + float(case["stood_before"]), comes_for + waits + 0.1)
	var is_there := roundi((lead - waits) / TICK)
	_set_the_lights(light, float(case["sets_out"]) - lead)
	var struck := [false]
	bus.hard_fail_triggered.connect(func(_why: String) -> void: struck[0] = true)
	var cars: Array[CrowdAgent] = []
	var released := maxi(0, roundi((lead - float(case["car_leads"])) / TICK))
	var going := Vector2.ZERO
	var over: Vector2 = case["over"]
	var heading := over.rotated(deg_to_rad(case["turned"]))
	var road: float = case["road"]
	var sets_out := roundi(lead / TICK)
	var stops_until := -1
	var turned_back := false
	var stood: Dictionary[CrowdAgent, bool] = {}
	var met := {"ran": 1, "stood": false, "struck": false, "struck_from_a_stand": false, "touched": false}
	for ran in sets_out + 420:
		if ran == released:
			cars = _place_the_cars(crowd, case)
		var wants := Vector2.ZERO
		var done := (her.global_position - at).dot(over)
		if ran >= sets_out:
			if done > road * float(case["half"]) and stops_until < 0 and case["does"] != "goes on":
				turned_back = case["does"] == "turns back"
				stops_until = ran + (0 if turned_back else roundi(float(case["stops_for"]) / TICK))
			wants = Vector2.ZERO if ran < stops_until or case["does"] == "waits" else -heading if turned_back else heading
		elif comes_from != Vector2.ZERO and ran < is_there and (is_there - ran) * TICK <= comes_for:
			wants = -comes_from.normalized()
		if ran == sets_out:
			for car in cars:
				met["stood"] = met["stood"] or (_is_near(car, her) and car.speed() < STANDS)
		if wants != Vector2.ZERO:
			going = Stroller.eased(_map.ground_rule().travel(), going, wants, pace, TICK)
			faces = faces.rotated(clampf(faces.angle_to(wants), -TURNS_AT * TICK, TURNS_AT * TICK))
		else:
			going = Vector2.ZERO
			faces = faces.rotated(clampf(faces.angle_to(case["faces"]), -TURNS_AT * TICK, TURNS_AT * TICK)) if ran < sets_out else faces
		her.reset_at(her.global_position + going * TICK, faces)
		her.velocity = going
		crowd._physics_process(TICK)
		for car in cars:
			if _is_near(car, her) and car.speed() < STANDS:
				stood[car] = true
			if not met["touched"] and _drives_into(car, her.global_position):
				met["touched"] = true
				met["touch"] = "%d ticks out, her at %s going %s, the car at %s heading %s at %.0f px/s" % [ran - sets_out,
						her.global_position - at, going.round(), car.position - her.global_position, car.heading(), car.speed()]
		if _says_every_tick and ran >= sets_out - 5:
			for car in cars:
				var way := "turning" if car.is_turning() else "straight"
				var past := car.lane().strategy().past_her()
				print("TICK %d: her at %s going %s, a car at %s, %.0f px/s, %s%s, may go %.0f px/s and %.0f px for her%s" % [ran - sets_out,
						(her.global_position - at).round(), going.round(), (car.position - her.global_position).round(), car.speed(), way,
						", sounding" if car.mood().is_startled() else "", past.pace(), past.room(), "" if past.may_set_off() else ", stays"])
		if struck[0]:
			var by := crowd.car_that_struck_her()
			met["struck"] = true
			met["struck_from_a_stand"] = stood.has(by)
			met["at"] = her.global_position - at
			met["ticks_out"] = ran - sets_out
			met["car"] = "%s at %.0f px/s, turning %s" % [by.position - at, by.speed(), by.is_turning()]
			break
		if ran > sets_out and (done > road + 12.0 + GOES_ON or (turned_back and done < -8.0 - GOES_ON)):
			break
	crowd.use_player(null)
	crowd.use_focus(null)
	crowd.use_bus(null)
	bus.free()
	her.free()
	crowd.clear()
	if met["struck"]:
		# A crowd strikes her once a day.
		_give_up_the_crowd()
	return met

func _her(t: TestRunner, at: Vector2, faces: Vector2) -> Stroller:
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	her.add_child(camera)
	t.add_child(her)
	her.set_physics_process(false)
	her.reset_at(at, faces)
	return her

## Runs the lights to `after` seconds from the moment `light` is about: her green, or the end of it.
func _set_the_lights(light: String, after: float) -> void:
	_lights.restart_cycle()
	if light == "dark":
		return
	var cycle := Tuning.signal_cycle_seconds(Lattices.across().period_px())
	while _lights.green_for(BOX, false):
		_lights.advance(TICK)
	while not _lights.green_for(BOX, false):
		_lights.advance(TICK)
	if light == "after":
		while _lights.green_for(BOX, false) or _lights.amber_for(BOX, false):
			_lights.advance(TICK)
	_lights.advance(cycle * 2.0 + after)

## The car that turns off, and the one behind it where there is one, which turns too.
func _place_the_cars(crowd: Crowd, case: Dictionary) -> Array[CrowdAgent]:
	var lattice := Lattices.game()
	var up := Lattices.up()
	var across := Lattices.across()
	var goes: float = case["goes"]
	var turns: float = case["turns"]
	var edge := across.start_px(HERE) if goes > 0.0 else across.end_px(HERE)
	var cars: Array[CrowdAgent] = []
	for back: float in [0.0, case["another"]] if case["another"] > 0.0 else [0.0]:
		var car := place_on(crowd, _map, CrowdAgent.Kind.CAR, HERE, CrowdLanes.road_lane(up, goes),
				edge - goes * (float(case["car_from"]) + _room_behind(back, true)), goes, true, [], case["car_speed"])
		var turn := CarTurn.into_an_arm(lattice, true, goes, HERE, car.position.x, HERE, CrowdLanes.road_lane(across, turns),
				turns, BOX, TheCar.footprint())
		car.take_the_turn(turn, maxf(0.0, (turn.entry_point_along() - car.position.y) * goes))
		cars.append(car)
	return cars

func _is_near(car: CrowdAgent, her: Stroller) -> bool:
	return is_instance_valid(car) and car.position.distance_to(her.global_position) < NEAR

## Whether a car fast enough to strike has her body against its front or its side.
func _drives_into(car: CrowdAgent, at: Vector2) -> bool:
	if not is_instance_valid(car) or car.speed() < Tuning.CAR_STRIKE_MIN_SPEED:
		return false
	var local := (at - car.position).rotated(-car.heading().angle())
	var half := Vector2(TheCar.half_length(car.heading()), TheCar.half_width(car.heading()))
	return local.x > -half.x and local.distance_to(local.clamp(-half, half)) < Tuning.PLAYER_BODY_RADIUS

## How far behind the first car another is placed that is to be `behind` px behind it: no nearer than a queue stands.
func _room_behind(behind: float, vertical: bool) -> float:
	return maxf(behind, TheCar.footprint().least_gap(vertical) + 1.0) if behind > 0.0 else 0.0

func _the_crowd(t: TestRunner) -> Crowd:
	if _crowd == null:
		_lights = TrafficSignals.new(_map)
		_crowd = a_crowd(t, _map, null, _lights)
		_crowd.set_physics_process(false)
	return _crowd

func _give_up_the_crowd() -> void:
	if _crowd != null:
		free_crowd(_crowd)
		_crowd = null
