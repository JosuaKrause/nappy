extends "res://tests/step_out_rig.gd"
## **She steps off the curb of a crosswalk in every way there is** (`tests/step_out_rig.gd`), on both streets, in front of
## each lane from either curb, a car setting off and one coming at full speed. What `tests/test_crosswalk_step_out.gd`
## asks a part of. Two sweeps, a `STEP` line a way each: how often she was struck on the crosswalk, and how often a car
## that still moved touched some of her ground, in front, at its side and before she stepped, with the fastest.
##
## - **Drawn**, the ordinary one: `STEP_CASES=<n>` cases a way (400), each with the car at a drawn place near her, at a walk
##   or a run, turned up to 75 degrees either way from straight across, from 1 to 60 px behind the curb, anywhere along the
##   crosswalk, facing the road or along it. `STEP_SEED=<n>` draws others.
## - **`STEP_GRID=1`**, the lane beside her alone, from the curb's edge at the middle of the crosswalk: straight across and
##   15, 30 and 45 degrees to either side, at a walk and a run, on every second tick.
##
## - **`STEP_OVER=1`**, drawn steps at the crosswalk past a junction (`ways_over_a_junction()`): a car that goes straight over
##   and one that turns onto it, while she is still waited for and in the traffic's turn.
## - **`STEP_LIGHTS=1`**, the same and the crosswalk before the junction, at one with traffic lights: a line for the steps
##   while the car's light is green and one for those while it is not. The main road, which is the street up there, gives
##   way to nobody at its own crosswalks: what keeps her there is its light.
##
## Run it with `tools/test.sh probes/plush_lark_step_out.gd`; `STEP_ONLY=<words>` runs the ways whose line has them,
## `STEP_BACK=<px>` has her stand that far behind the curb in the grid.

const TICKS := 150

func run(t: TestRunner) -> void:
	var lights := OS.has_environment("STEP_LIGHTS")
	var map := StreetMap.full(2) if lights else StreetMap.full()
	var grid := OS.has_environment("STEP_GRID")
	var only := OS.get_environment("STEP_ONLY")
	var over := OS.has_environment("STEP_OVER")
	var all := ways() + ways_over_a_junction() if lights else ways_over_a_junction() if over else ways()
	for way in all:
		if (only != "" and not in_words(way).contains(only)) or (grid and not over and not is_beside_her(way)):
			continue
		_sweep(t, map, way, _the_grid() if grid else _drawn(way.size() > 4))
	give_up_the_crowd()
	t.check(true, "ran")

## Pairs of a tick and a step.
func _the_grid() -> Array[Array]:
	var cases: Array[Array] = []
	for pace: float in [Tuning.WALK_SPEED, Tuning.RUN_SPEED]:
		for turned in ANGLES:
			for after in range(0, TICKS, 2):
				var step := Step.new()
				step.pace = pace
				step.turned = turned
				if OS.has_environment("STEP_BACK"):
					step.back_by = float(OS.get_environment("STEP_BACK"))
				cases.append([after, step])
	return cases

func _drawn(over: bool) -> Array[Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(OS.get_environment("STEP_SEED"))
	var cases: Array[Array] = []
	for i in int(OS.get_environment("STEP_CASES")) if OS.has_environment("STEP_CASES") else 400:
		var step := Step.new()
		step.pace = Tuning.WALK_SPEED if rng.randf() < 0.5 else Tuning.RUN_SPEED
		step.turned = rng.randf_range(-75.0, 75.0)
		step.back_by = 1.0 + 59.0 * pow(rng.randf(), 2.0)
		step.along = rng.randf_range(0.0, 1.0)
		step.faces_the_road = rng.randf() < 0.5
		if over:
			cases.append([rng.randi_range(4, TICKS), step])
			continue
		step.once_ahead = rng.randf_range(-50.0, 150.0)
		cases.append([rng.randi_range(TICKS / 2, TICKS - 1), step])
	return cases

func _sweep(t: TestRunner, map: CityMap, way: Array, cases: Array[Array]) -> void:
	var by_light := {}
	for one in cases:
		var met := stepped_out(t, map, way, one[0], one[1])
		if not by_light.has(met["light"]):
			by_light[met["light"]] = [] as Array[Array]
		(by_light[met["light"]] as Array).append(one + [met])
	for light: String in by_light:
		_say(way, light, by_light[light])

func _say(way: Array, light: String, cases: Array[Array]) -> void:
	var struck: Array[String] = []
	var touched: Array[String] = []
	var front := 0
	var side := 0
	var waiting := 0
	var fastest := 0.0
	for one in cases:
		var after: int = one[0]
		var step: Step = one[1]
		var met: Dictionary = one[2]
		var said := "%d ticks in %s, %.0f px ahead of a car at %.0f px/s" % [after, step.in_words(), met["ahead"], met["speed"]]
		if met["struck"]:
			struck.append(said)
		if met["touched"] == 0.0:
			continue
		touched.append("%s: at %.0f" % [said, met["touched"]])
		fastest = maxf(fastest, met["touched"])
		if met["waiting"]:
			waiting += 1
		elif met["at_its_side"]:
			side += 1
		else:
			front += 1
	print("STEP %s%s: of %d struck %d, touched by a moving front %d, side %d, before her step %d, fastest %.0f%s%s" % [in_words(way), "" if light == "none" else ", the car's light %s" % light,
			cases.size(), struck.size(), front, side, waiting, fastest,
			"".join(struck.slice(0, 3).map(func(line: String) -> String: return "\n  struck " + line)),
			"".join(touched.slice(0, 4).map(func(line: String) -> String: return "\n  touched " + line))])
