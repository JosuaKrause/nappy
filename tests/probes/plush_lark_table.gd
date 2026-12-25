extends "res://tests/probes/plush_lark_off_the_main_road.gd"
## **The whole table of a car and her at one junction** (the queue entry plush-lark): the four arms a car comes from, the
## four ways it goes on (straight on, toward either end of the other street, and the half turn in the junction), the four
## crosswalks she stands at, and seven junctions: of ordinary streets, one with an arm missing, one of the main road with
## the power out, and one of it in each phase of its lights as she sets out. Every cell is asked; inside it are drawn her
## curb, how far behind its edge and along it she stands, how she comes and faces, what she does (waits, crosses at a walk
## or a run, stops half way, turns back, cuts the corner) and where the car is then.
##
## A line for each cell in which she was struck or touched, one for each strike and each touch with its case, so that two trees are
## compared case by case, and one for each junction in all. `TABLE_CASES` cases a cell (6), drawn from `TABLE_SEED`;
## `TABLE_PART=<i>/<n>` runs every n-th cell from the i-th, `TABLE_ONLY=<cell>/<case>` one case, tick by tick, and
## `TABLE_CELLS=<cell>,<cell>` those cells alone, for more cases of the ones where two trees differ. `TABLE_COMES_FROM=<px>` has
## every car come from at least that far, for as much longer: whether what a car did beside her is its own doing or comes of its
## being set down that near.
##
## Last come the same counts **by whose the crosswalk was** as she set out (`_whose()`), and for the main road's by what
## its light for people on foot showed: going over it on red or in the dark is her fault, and what drives along the main
## road owes her its horn alone there.
##
## It reads nothing of how a car makes sure of her, so it runs on a tree from before as well. Run it with
## `tools/test.sh probes/plush_lark_table.gd`.

const JUNCTIONS: Array[String] = ["ordinary", "an arm missing", "dark", "main green", "main amber", "side green", "side amber"]
const WAYS: Array[String] = ["straight on", "to the low end", "to the high end", "turns round"]
const COMES: Array[String] = ["down", "up", "to the right", "to the left"]
const CROSSWALKS: Array[String] = ["the upper", "the lower", "the left", "the right"]

## Overrides plush_lark_off_the_main_road.run.
func run(t: TestRunner) -> void:
	var part := OS.get_environment("TABLE_PART").split("/")
	var every := int(part[1]) if part.size() == 2 else 1
	var from := int(part[0]) if part.size() == 2 else 0
	var cases := int(OS.get_environment("TABLE_CASES")) if OS.has_environment("TABLE_CASES") else 6
	var only := OS.get_environment("TABLE_ONLY").split("/")
	_says_every_tick = only.size() == 2
	var cells := OS.get_environment("TABLE_CELLS").split(",", false)
	var rng := RandomNumberGenerator.new()
	var cell := -1
	var by_right: Dictionary[String, PackedInt32Array] = {}
	for junction in JUNCTIONS:
		_give_up_the_crowd()
		var precincts: Array[Vector4i] = []
		if junction == "an arm missing":
			precincts.append(Vector4i(0, HERE, HERE, HERE))
		_map = StreetMap.full(HERE if not junction in ["ordinary", "an arm missing"] else HERE + 3, precincts)
		var all := PackedInt32Array([0, 0, 0, 0, 0])
		for arm in 4:
			for way in 4:
				for crosswalk in 4:
					cell += 1
					if cell % every != from or (_says_every_tick and cell != int(only[0])) or not _is_there(arm, way, crosswalk):
						continue
					var here := PackedInt32Array([0, 0, 0, 0, 0])
					if not cells.is_empty() and not str(cell) in cells:
						continue
					for i in cases:
						if _says_every_tick and i != int(only[1]):
							continue
						rng.seed = hash([int(OS.get_environment("TABLE_SEED")), cell, i])
						var case := _case(rng, junction, arm, way, crosswalk)
						var met := _crosses(t, case)
						for column in 5:
							here[column] += int(met[["ran", "stood", "struck", "struck_from_a_stand", "touched"][column]])
						if met["touched"]:
							print("TOUCHED cell %d case %d: %s, the car %s %s, her at %s, %s %.1f px back; %s" % [cell, i, junction, COMES[arm],
									WAYS[way], CROSSWALKS[crosswalk], case["does"], case["back"], met["touch"]])
						if met["struck"]:
							print("STRUCK cell %d case %d: %s, the car %s %s, her at %s, %s; out %d, %s" % [cell, i, junction, COMES[arm], WAYS[way],
									CROSSWALKS[crosswalk], case["does"], met["ticks_out"], "from a stand" if met["struck_from_a_stand"] else met["car"]])
					var whose := "%s, a car that %s" % [_whose(junction, crosswalk), "drives along" if way == 0 else "turns"]
					if not by_right.has(whose):
						by_right[whose] = PackedInt32Array([0, 0, 0, 0, 0])
					for column in 5:
						all[column] += here[column]
						by_right[whose][column] += here[column]
					if here[2] + here[4] > 0:
						print("CELL %d %s, the car %s %s, her at %s: of %d struck %d, by one that had stood %d, touched %d" \
								% [cell, junction, COMES[arm], WAYS[way], CROSSWALKS[crosswalk], here[0], here[2], here[3], here[4]])
		print("TABLE %s: %d cases, struck %d, by one that had stood %d, touched %d" % [junction, all[0], all[2], all[3], all[4]])
	_give_up_the_crowd()
	for whose: String in by_right:
		var of_it := by_right[whose]
		print("RIGHT %s: %d cases, struck %d, by one that had stood %d, touched %d" % [whose, of_it[0], of_it[2], of_it[3], of_it[4]])
	t.check(true, "ran")

## Whose the crosswalk is as she sets out over it: hers over any street but the main road, and over that one while its light
## for people on foot is green, which is in the side street's green (`TrafficSignals.walk_is_open()`).
func _whose(junction: String, crosswalk: int) -> String:
	if junction in ["ordinary", "an arm missing"]:
		return "an ordinary street"
	if crosswalk >= 2:
		return "the side street at the main road"
	if junction == "dark":
		return "the main road in the dark"
	return "the main road on green" if junction == "side green" else "the main road on red"

## The crossing's place, along the street it goes over, `into` px from the junction's corner into its sidewalk.
func _paint_at(crosswalk: int, into: float) -> float:
	var crossing := Lattices.game().cross_streets(crosswalk < 2)
	return crossing.start_px(HERE) + crossing.sidewalk_px() - into if crosswalk % 2 == 0 \
			else crossing.end_px(HERE) - crossing.sidewalk_px() + into

## Whether the junction has the arm the car comes by, the one it goes on by and the crosswalk.
func _is_there(arm: int, way: int, crosswalk: int) -> bool:
	return _has_the_crosswalk(_side_it_comes_by(arm)) and _has_the_crosswalk(_side_it_leaves_by(arm, way)) and _has_the_crosswalk(crosswalk)

func _side_it_comes_by(arm: int) -> int:
	return arm

func _side_it_leaves_by(arm: int, way: int) -> int:
	match WAYS[way]:
		"straight on":
			return arm / 2 * 2 + 1 - arm % 2
		"turns round":
			return arm
	return (1 - arm / 2) * 2 + way - 1

func _has_the_crosswalk(crosswalk: int) -> bool:
	var over_up := crosswalk < 2
	var middle := Lattices.game().streets(over_up).middle_px(HERE)
	var along := _paint_at(crosswalk, 20.0)
	return _map.is_crossing(_map.world_to_tile(Vector2(middle, along) if over_up else Vector2(along, middle)))

func _case(rng: RandomNumberGenerator, junction: String, arm: int, way: int, crosswalk: int) -> Dictionary:
	var over_up := crosswalk < 2
	var street := Lattices.game().streets(over_up)
	var into := Lattices.game().cross_streets(over_up).sidewalk_px() * rng.randf()
	var along := _paint_at(crosswalk, into)
	var on_the_high_side := rng.randf() < 0.5
	var back := rng.randf_range(0.5, 25.0) if rng.randf() < 0.4 else rng.randf_range(0.5, 7.0)
	var low := street.start_px(HERE) + street.sidewalk_px()
	var across := low + street.road_px() + back if on_the_high_side else low - back
	var over := (Vector2.LEFT if on_the_high_side else Vector2.RIGHT) if over_up else (Vector2.UP if on_the_high_side else Vector2.DOWN)
	var away := (Vector2.UP if crosswalk % 2 == 0 else Vector2.DOWN) if over_up else (Vector2.LEFT if crosswalk % 2 == 0 else Vector2.RIGHT)
	var comes_from := Vector2.ZERO
	if rng.randf() < 0.5:
		comes_from = (away if rng.randf() < 0.6 else -over) * rng.randf_range(40.0, 160.0)
	var does: String = ["goes on", "goes on", "goes on", "goes on", "stops half way", "turns back", "waits", "cuts the corner"][rng.randi() % 8]
	var turned := rng.randf_range(-35.0, 35.0)
	if does == "cuts the corner":
		turned = rad_to_deg(over.angle_to(-away)) * rng.randf_range(0.4, 0.75)
	var from := rng.randf_range(60.0, 240.0)
	var fast := rng.randf_range(Tuning.CAR_SPEED.x, Tuning.CAR_SPEED.y)
	var farther := maxf(0.0, float(OS.get_environment("TABLE_COMES_FROM")) - from)
	return {
		"at": Vector2(across, along) if over_up else Vector2(along, across), "over": over, "road": street.road_px(),
		"back": back, "faces": over if rng.randf() < 0.5 else away if rng.randf() < 0.5 else -away, "comes_from": comes_from, "waits": 0.0,
		"stood_before": rng.randf_range(0.0, 9.0) if comes_from == Vector2.ZERO else 0.0,
		"pace": Tuning.WALK_SPEED if rng.randf() < 0.5 else Tuning.RUN_SPEED, "turned": turned, "does": does,
		"half": rng.randf_range(0.15, 0.8), "stops_for": rng.randf_range(0.4, 2.0), "light": junction,
		"sets_out": rng.randf() * _seconds_of(junction), "car_leads": rng.randf_range(0.2, from / fast + 4.0) + farther / fast, "car_from": from + farther, "car_speed": fast,
		"another": rng.randf_range(80.0, 150.0) if rng.randf() < 0.4 else 0.0, "arm": arm, "way": way,
	}

func _seconds_of(junction: String) -> float:
	match junction:
		"side green":
			return Tuning.SIGNAL_SIDE_GREEN_SECONDS
		"main amber":
			return Tuning.signal_amber_seconds(Lattices.across().width_px())
		"side amber":
			return Tuning.signal_amber_seconds(Lattices.across().width_px())
	return Tuning.signal_cycle_seconds(Lattices.across().period_px()) - Tuning.SIGNAL_SIDE_GREEN_SECONDS \
			- 2.0 * Tuning.signal_amber_seconds(Lattices.across().width_px())

## Runs the lights to `after` seconds from the start of the phase the junction is named for.
##
## Overrides plush_lark_off_the_main_road._set_the_lights.
func _set_the_lights(light: String, after: float) -> void:
	_lights.restart_cycle()
	if not light in ["main green", "main amber", "side green", "side amber"]:
		return
	while _is_in(light):
		_lights.advance(TICK)
	while not _is_in(light):
		_lights.advance(TICK)
	_lights.advance(Tuning.signal_cycle_seconds(Lattices.across().period_px()) * 2.0 + after)

func _is_in(light: String) -> bool:
	var is_main := light.begins_with("main")
	return _lights.green_for(BOX, is_main) if light.ends_with("green") else _lights.amber_for(BOX, is_main)

## Overrides plush_lark_off_the_main_road._place_the_cars.
func _place_the_cars(crowd: Crowd, case: Dictionary) -> Array[CrowdAgent]:
	var arm: int = case["arm"]
	var way: int = case["way"]
	var vertical := arm < 2
	var goes := 1.0 if arm % 2 == 0 else -1.0
	var lattice := Lattices.game()
	var street := lattice.streets(vertical)
	var crossing := lattice.cross_streets(vertical)
	var edge := crossing.start_px(HERE) if goes > 0.0 else crossing.end_px(HERE)
	var cars: Array[CrowdAgent] = []
	for back: float in [0.0, case["another"]] if case["another"] > 0.0 else [0.0]:
		var lane := CrowdLanes.road_lane(street, goes)
		var car := place_on(crowd, _map, CrowdAgent.Kind.CAR, HERE, lane, edge - goes * (float(case["car_from"]) + _room_behind(back, vertical)), goes, vertical, [], case["car_speed"])
		cars.append(car)
		if WAYS[way] == "straight on":
			continue
		var along := car.position.y if vertical else car.position.x
		var across := car.position.x if vertical else car.position.y
		var turns := -1.0 if way == 1 else 1.0
		var turn := CarTurn.about_face(lattice, vertical, goes, HERE, lane, across, crossing.middle_px(HERE), CrowdLanes.road_lane(street, -goes), BOX, TheCar.footprint()) \
				if WAYS[way] == "turns round" \
				else CarTurn.into_an_arm(lattice, vertical, goes, HERE, across, HERE, CrowdLanes.road_lane(crossing, turns), turns, BOX, TheCar.footprint())
		car.take_the_turn(turn, maxf(0.0, (turn.entry_point_along() - along) * goes))
	return cars
