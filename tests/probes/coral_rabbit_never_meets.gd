extends "res://tests/probes/coral_rabbit_beside.gd"
## **What a car loses to somebody it would never meet** (the queue entry coral-rabbit): she goes along the sidewalk beside a
## car that drives straight on over the junction, from behind it or level with it, and never sets foot on its road. At the
## corner she goes on over the other street, turns away round it, or stops at the curb. Every case is driven twice, with her
## and with nobody there, and what the car took longer is what she cost it.
##
## A line for each thing she does and pace: the cases, in how many the car lost more than a quarter of a second, the mean
## and the most it lost, in how many it stood, and the longest it stood. `TABLE_CASES` cases a junction (500), drawn from
## `TABLE_SEED`; `TABLE_ONLY=<junction>/<case>` runs one case, tick by tick. `NEVER_EDGE=1` has her
## stop at the corner in every case, no more than 12 px from the car's own road, where a car that has not kept over for her
## cannot go on past her: how many still stand for her after half a minute is counted. It reads nothing of how a car makes sure of her, so it runs on a tree from before as well.
##
## Run it with `tools/test.sh probes/coral_rabbit_never_meets.gd`.

const DOES: Array[String] = ["goes on over the other street", "turns away round the corner", "stops at the corner"]
## How far past the junction the car is timed to, in px, and the ticks a case has at the most.
const TIMED_TO := 150.0
const AT_MOST := 900

## Overrides coral_rabbit_beside.run.
func run(t: TestRunner) -> void:
	var rng := RandomNumberGenerator.new()
	var cases := int(OS.get_environment("TABLE_CASES")) if OS.has_environment("TABLE_CASES") else 500
	var only := OS.get_environment("TABLE_ONLY").split("/")
	_says_every_tick = only.size() == 2
	var lost: Dictionary[String, PackedFloat32Array] = {}
	var stood: Dictionary[String, PackedFloat32Array] = {}
	for j: int in BESIDE:
		var junction := JUNCTIONS[j]
		_give_up_the_crowd()
		_map = StreetMap.full(HERE if junction != "ordinary" else HERE + 3)
		for i in cases:
			if _says_every_tick and (j != int(only[0]) or i != int(only[1])):
				continue
			rng.seed = hash([int(OS.get_environment("TABLE_SEED")), j, i, "never meets"])
			var arm := rng.randi() % 4 if junction == "ordinary" else 2 + rng.randi() % 2
			var case := _case(rng, junction, arm, 0, arm)
			case["another"] = 0.0
			case["behind"] = rng.randf_range(-40.0, 160.0)
			case["from_the_curb"] = rng.randf_range(4.0, 40.0)
			case["near_side"] = rng.randf() < 0.7
			case["turns_at"] = rng.randf_range(0.2, 0.9)
			case["does"] = DOES[rng.randi() % DOES.size()]
			if OS.get_environment("NEVER_EDGE") == "1":
				case["from_the_curb"] = rng.randf_range(0.5, 12.0)
				case["near_side"] = true
				case["does"] = DOES[2]
				# In half of them she comes farther from the road and only then to the curb.
				case["drifts"] = rng.randf_range(5.0, 30.0) if i % 2 == 1 else 0.0
			var alone := _drives(t, case, false)
			var with_her := _drives(t, case, true)
			var key := "%s, she %s, %s" % [junction, "runs" if case["pace"] == Tuning.RUN_SPEED else "walks", case["does"]]
			if not lost.has(key):
				lost[key] = PackedFloat32Array()
				stood[key] = PackedFloat32Array()
			lost[key].append(with_her.x - alone.x)
			stood[key].append(with_her.y - alone.y)
			if OS.has_environment("NEVER_SAYS") and with_her.x - alone.x > 1.0:
				print("NEVER %d/%d %s: %.2f s, stood %.2f; car from %.0f at %.0f px/s, she %.0f behind it, %.0f from the curb, near side %s" \
						% [j, i, key, with_her.x - alone.x, with_her.y, case["car_from"], case["car_speed"], case["behind"],
						case["from_the_curb"], case["near_side"]])
	var keys := lost.keys()
	keys.sort()
	for key: String in keys:
		_say(key, lost[key], stood[key])
	for pace: String in ["runs", "walks"]:
		var of_it := PackedFloat32Array()
		var its_stands := PackedFloat32Array()
		for key: String in keys:
			if pace in key:
				of_it.append_array(lost[key])
				its_stands.append_array(stood[key])
		_say("all, she " + pace, of_it, its_stands)
	_give_up_the_crowd()
	t.check(true, "ran")

func _say(what: String, lost: PackedFloat32Array, stood: PackedFloat32Array) -> void:
	var sum := 0.0
	var most := 0.0
	var slowed := 0
	var stands := 0
	var for_good := 0
	var longest := 0.0
	for i in lost.size():
		sum += lost[i]
		most = maxf(most, lost[i])
		slowed += int(lost[i] > 0.25)
		stands += int(stood[i] > 0.0)
		for_good += int(stood[i] > 15.0)
		longest = maxf(longest, stood[i])
	print("NEVERSUM %s: %d cases, slowed %d, mean %.3f s, most %.2f; stood in %d, longest %.2f, for good in %d" \
			% [what, lost.size(), slowed, sum / maxf(1.0, lost.size()), most, stands, longest, for_good])

## The seconds the car takes to `TIMED_TO` past the junction, and those it stood for on the way, with her beside it or
## nobody.
func _drives(t: TestRunner, case: Dictionary, with_her: bool) -> Vector2:
	var arm: int = case["arm"]
	var vertical := arm < 2
	var goes := 1.0 if arm % 2 == 0 else -1.0
	var along := Vector2(0.0, goes) if vertical else Vector2(goes, 0.0)
	var street := Lattices.game().streets(vertical)
	var crossing := Lattices.game().cross_streets(vertical)
	var low := street.start_px(HERE) + street.sidewalk_px()
	var its_lane_is_low := CrowdLanes.lane_centre(street, HERE, CrowdLanes.road_lane(street, goes)) < street.middle_px(HERE)
	var is_low := its_lane_is_low == bool(case["near_side"])
	# How much farther from its road she comes from, to the line she stops on.
	var drifts := float(case.get("drifts", 0.0))
	var line := low - float(case["from_the_curb"]) if is_low else low + street.road_px() + float(case["from_the_curb"])
	var away := (Vector2.LEFT if vertical else Vector2.UP) * (1.0 if is_low else -1.0)
	var edge := crossing.start_px(HERE) if goes > 0.0 else crossing.end_px(HERE)
	var beyond := crossing.end_px(HERE) if goes > 0.0 else crossing.start_px(HERE)
	var crowd := _the_crowd(t)
	var bus: BUS = BUS.new()
	crowd.use_bus(bus)
	var starts := edge - goes * (float(case["car_from"]) + float(case["behind"]))
	var at := Vector2(line, starts) if vertical else Vector2(starts, line)
	var her := _her(t, at + away * drifts, along)
	# The crowd's box goes with her either way, so the same streets are driven; no car is told of her where she is nobody.
	if with_her:
		crowd.use_player(her)
	crowd.use_focus(StrollerFocus.new(her))
	_lights.use_power(case["light"] != "dark")
	_set_the_lights(case["light"], 0.0)
	var car := _place_the_cars(crowd, case)[0]
	var pace: float = case["pace"]
	var going := along * pace
	var faces := along
	# Where she leaves the street she came along, or stands: in the corner, on the near side of the other street's road.
	var turns_at := edge + goes * crossing.sidewalk_px() * (float(case["turns_at"]) if case["does"] != DOES[2] else 1.0) \
			- (goes * 6.0 if case["does"] == DOES[2] else 0.0)
	var stood := 0.0
	var ticks := 0
	while ticks < AT_MOST:
		ticks += 1
		var on := her.global_position.y if vertical else her.global_position.x
		var wants := along
		if drifts > 0.0 and (her.global_position - at).dot(away) > 1.0:
			wants = (Vector2(line, turns_at) if vertical else Vector2(turns_at, line)) - her.global_position
			wants = wants.normalized()
		# She stops a whole step short of the line: over it she would stand on the other street's road, where a car waits for her.
		var next := on + (goes * pace * TICK if case["does"] == DOES[2] else 0.0)
		if (next - turns_at) * goes >= 0.0:
			wants = along if case["does"] == DOES[0] else away if case["does"] == DOES[1] else Vector2.ZERO
		if wants == Vector2.ZERO:
			going = Vector2.ZERO
		else:
			going = Stroller.eased(_map.ground_rule().travel(), going, wants, pace, TICK)
			faces = faces.rotated(clampf(faces.angle_to(wants), -TURNS_AT * TICK, TURNS_AT * TICK))
		her.reset_at(her.global_position + going * TICK, faces)
		her.velocity = going
		crowd._physics_process(TICK)
		if not is_instance_valid(car):
			break
		if _says_every_tick:
			var past := car.lane().strategy().past_her()
			print("TICK %d: her %s, going %s, from the car, which goes %.0f px/s; for her %.0f px/s, %.0f px, %s%s; green along it %s" % [ticks,
					(her.global_position - car.position).round(), going.round(), car.speed(), past.pace(), past.room(),
					"holds" if past.holds_before_the_junction() else "-", "" if past.may_set_off() else ", stays",
					_lights.green_for(BOX, vertical)])
		stood += TICK if car.speed() < STANDS else 0.0
		var its := car.position.y if vertical else car.position.x
		if (its - beyond) * goes > TIMED_TO:
			break
	crowd.use_player(null)
	crowd.use_focus(null)
	crowd.use_bus(null)
	bus.free()
	her.free()
	crowd.clear()
	return Vector2(ticks * TICK, stood)
