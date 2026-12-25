extends "res://tests/probes/plush_lark_table.gd"
## **She runs along the sidewalk beside a car, from behind it, and turns onto the crosswalk ahead of both** (the queue
## entry coral-rabbit), over the crosswalks that are hers: an ordinary street, and the side street at the main road with
## the power out and in its green. The car goes straight on and is near her as she turns. A line for each strike, and one
## for each junction with how many she was struck and touched in. `TABLE_CASES` cases a junction (500), drawn from
## `TABLE_SEED`; `BESIDE_PACE=walk` has her walk; `TABLE_ONLY=<junction>/<case>` runs one case.
##
## `BESIDE_TRACE=1` follows each strike tick by tick, from her first step off her line toward the road, the first
## moment anything she does says she will be in the car's way: where she then is from the car and how fast it goes, how
## many ticks are left until she is struck, how many the car's hardest braking (`Tuning.CAR_BRAKE`) needs to bring it
## under the least speed that strikes, whether it braked that hard from then on, and its speed each tick.
##
## `BESIDE_PEOPLE=1` puts somebody of the crowd on that crosswalk as the car is put down, on his way over either way: the car
## waits for him (`PeopleOnTheRoad`), so it may not come past her as fast as it drives. In how many cases it did is counted.
##
## `BESIDE_SLANT` is how far her line over the road may lean toward the car's way, as a share of a right angle (0.6).
##
## `BESIDE_DOES=1` has her do on the road what the case drew for her, as well as go straight on (stop, turn back, wait at the
## curb), and puts a second car behind the first in half the cases.
##
## Run it with `tools/test.sh probes/coral_rabbit_beside.gd`.

const BESIDE: Array[int] = [0, 2, 5]

var _trace: Array[Dictionary] = []
## Whether the car of the case waited for somebody of the crowd, and in how many it did.
var _waited := false
var _waited_in := 0

## Overrides plush_lark_table.run.
func run(t: TestRunner) -> void:
	var rng := RandomNumberGenerator.new()
	var cases := int(OS.get_environment("TABLE_CASES")) if OS.has_environment("TABLE_CASES") else 500
	var only := OS.get_environment("TABLE_ONLY").split("/")
	var slants := float(OS.get_environment("BESIDE_SLANT")) if OS.has_environment("BESIDE_SLANT") else 0.6
	var total := PackedInt32Array([0, 0, 0])
	for j: int in BESIDE:
		var junction := JUNCTIONS[j]
		_give_up_the_crowd()
		_map = StreetMap.full(HERE if junction != "ordinary" else HERE + 3)
		var sums := PackedInt32Array([0, 0, 0])
		for i in cases:
			if only.size() == 2 and (j != int(only[0]) or i != int(only[1])):
				continue
			rng.seed = hash([int(OS.get_environment("TABLE_SEED")), j, i, "beside"])
			var arm := rng.randi() % 4 if junction == "ordinary" else 2 + rng.randi() % 2
			var case := _case(rng, junction, arm, 0, arm)
			var car_goes: Vector2 = [Vector2.DOWN, Vector2.UP, Vector2.RIGHT, Vector2.LEFT][arm]
			case["pace"] = Tuning.WALK_SPEED if OS.get_environment("BESIDE_PACE") == "walk" else Tuning.RUN_SPEED
			case["comes_from"] = -car_goes * rng.randf_range(80.0, 160.0)
			case["stood_before"] = 0.0
			var is_mixed := OS.get_environment("BESIDE_DOES") == "1"
			case["does"] = str(case["does"]) if is_mixed and case["does"] != "cuts the corner" else "goes on"
			var over: Vector2 = case["over"]
			case["turned"] = rad_to_deg(over.angle_to(car_goes)) * rng.randf_range(0.0, slants)
			case["another"] = 0.0 if not is_mixed or i % 2 == 0 else maxf(80.0, float(case["another"]))
			var from := rng.randf_range(160.0, 260.0)
			case["car_from"] = from
			# Where the car would be as she turns, driving on: from 70 px short of the junction's edge to 50 past it.
			case["car_leads"] = maxf(0.2, (from + rng.randf_range(-70.0, 50.0)) / float(case["car_speed"]))
			_trace.clear()
			_waited = false
			var met := _crosses(t, case)
			sums[0] += 1
			_waited_in += int(_waited)
			sums[1] += int(met["struck"])
			sums[2] += int(met["touched"])
			if not met["struck"]:
				continue
			var where: Vector2 = (case["at"] as Vector2) + (met["at"] as Vector2)
			print("BESIDE struck %d/%d, %s, the car %s, on the paint %s: %s" % [j, i, junction, COMES[arm],
					_map.is_crossing(_map.world_to_tile(where)), met])
			if OS.has_environment("BESIDE_TRACE"):
				_say_the_trace(over)
		print("BESIDESUM %s: %d cases, struck %d, touched %d" % [junction, sums[0], sums[1], sums[2]])
		for column in 3:
			total[column] += sums[column]
	print("BESIDESUM all: %d cases, struck %d, touched %d; the car waited for somebody in %d" % [total[0], total[1], total[2],
			_waited_in])
	_give_up_the_crowd()
	t.check(true, "ran")

## Every tick is asked of every car whether it is near her (the one question that is never skipped), and the trace is
## taken there.
##
## Overrides plush_lark_off_the_main_road._is_near.
func _is_near(car: CrowdAgent, her: Stroller) -> bool:
	if is_instance_valid(car):
		_waited = _waited or car.lane().strategy().waits_for_people()
		var here := {"her": her.global_position, "car": car.position, "speed": car.speed(), "heading": car.heading()}
		if _trace.is_empty() or here["her"] != _trace.back()["her"] or here["car"] != _trace.back()["car"]:
			_trace.append(here)
	return super(car, her)

func _say_the_trace(over: Vector2) -> void:
	var turns_at := -1
	for index in range(1, _trace.size()):
		var step: Vector2 = (_trace[index]["her"] as Vector2) - (_trace[index - 1]["her"] as Vector2)
		if step.dot(over) > 0.05:
			turns_at = index
			break
	if turns_at < 0:
		print("BESIDETRACE she never turned")
		return
	# The tick before her first step toward the road: what the car has as that step is taken.
	var from := _trace[turns_at - 1]
	var heading: Vector2 = from["heading"]
	var speed: float = from["speed"]
	var beside := (from["her"] as Vector2) - (from["car"] as Vector2)
	var ticks := _trace.size() - turns_at
	# The ticks of its hardest braking until it is too slow to strike (`Tuning.CAR_STRIKE_MIN_SPEED`).
	var a_tick := Tuning.CAR_BRAKE * TICK
	var needs := maxi(0, floori((speed - Tuning.CAR_STRIKE_MIN_SPEED) / a_tick) + 1)
	var braked_hardest := true
	var speeds: Array[String] = []
	for index in range(maxi(0, turns_at - 10), _trace.size()):
		if index >= turns_at:
			var was: float = _trace[index - 1]["speed"]
			var is_now: float = _trace[index]["speed"]
			braked_hardest = braked_hardest and is_now <= maxf(was - a_tick, 0.0) + 0.5
		speeds.append("%s%.0f" % ["| " if index == turns_at else "", _trace[index]["speed"]])
	print("BESIDETRACE as she turns: her middle %.0f px %s the car's and %.0f px to its side, the car at %.0f px/s; %d ticks until she is struck, it needs %d to be too slow to strike; %s as hard as it can after she turns; speeds %s" \
			% [absf(beside.dot(heading)), "behind" if beside.dot(heading) < 0.0 else "ahead of",
			absf(beside.dot(heading.orthogonal())), speed, ticks, needs, "braked" if braked_hardest else "did not brake",
			" ".join(speeds)])

## Overrides plush_lark_table._place_the_cars.
func _place_the_cars(crowd: Crowd, case: Dictionary) -> Array[CrowdAgent]:
	var cars := super(crowd, case)
	if OS.get_environment("BESIDE_PEOPLE") == "1":
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([case["at"], case["car_from"], case["car_leads"]])
		var over: Vector2 = case["over"]
		var road: float = case["road"]
		var goes := over if rng.randf() < 0.5 else -over
		var at: Vector2 = case["at"]
		var on := at + over * road * rng.randf_range(0.1, 0.9)
		var pace := rng.randf_range(50.0, 70.0)
		var his := rng.randi()
		var placed := crowd.add_recipe_actor("somebody", CrowdAgent.Kind.WALKER, on, goes, pace, his)
		if (placed["error"] as String).contains("lane center"):
			# He is told which line of the sidewalk is nearest: he goes over on that.
			var line := (placed["error"] as String).get_slice("lane center ", 1).to_float()
			placed = crowd.add_recipe_actor("somebody", CrowdAgent.Kind.WALKER,
					Vector2(on.x, line) if absf(goes.x) > 0.5 else Vector2(line, on.y), goes, pace, his)
		if placed["error"] != "":
			print("BESIDE nobody there: %s" % placed["error"])
	return cars
