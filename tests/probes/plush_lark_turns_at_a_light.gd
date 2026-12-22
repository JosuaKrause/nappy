extends "res://tests/step_out_rig.gd"
## **How many cars a side street's green lets through where every one of them turns onto the main road over the crosswalk
## she is at** (the queue entry plush-lark), since a car that turns off gives way to her there: `QUEUE` cars standing at the
## red, and two greens of it, each with the amber after. A `LIGHT` line for each thing she does there: nobody there; over the road
## once at each, from half a tile behind the curb and on to the wall, setting out so many seconds into it; to and fro over it the whole time; and standing at the curb's edge
## turned to the road, or along it.
##
## Run it with `tools/test.sh probes/plush_lark_turns_at_a_light.gd`.

const QUEUE := 7
const PLACES: Array[String] = ["nobody", "over once", "to and fro", "at the edge, facing the road", "at the edge, along it",
		"half a tile back, facing the road"]

func run(t: TestRunner) -> void:
	var map := StreetMap.full(2)
	for turning: float in [-1.0, 1.0]:
		for from_the_low_curb: bool in [true, false]:
			for place in PLACES:
				var through: Array[PackedInt32Array] = []
				for sets_out: float in [0.0, 1.0, 2.0, 3.0] if place == "over once" else [0.0]:
					through.append(_two_greens(t, map, turning, from_the_low_curb, place, sets_out))
				print("LIGHT turning %s, her %s, from the %s curb: %s of %d cars through" % ["down" if turning > 0.0 else "up", place,
						"low" if from_the_low_curb else "high", through, QUEUE])
	give_up_the_crowd()
	t.check(true, "ran")

func _two_greens(t: TestRunner, map: CityMap, turning: float, from_the_low_curb: bool, place: String,
		sets_out: float) -> PackedInt32Array:
	var crowd := _the_crowd(t, map)
	var main := Lattices.up()
	var side := Lattices.across()
	var low := main.start_px(2) + main.sidewalk_px()
	var high := low + main.road_px()
	var back := 1.0 if place.contains("edge") else 17.0
	var at := Vector2(low - back if from_the_low_curb else high + back,
			side.end_px(2) - side.sidewalk_px() * 0.5 if turning > 0.0 else side.start_px(2) + side.sidewalk_px() * 0.5)
	var over := 1.0 if from_the_low_curb else -1.0
	var her: Stroller = null
	if place != "nobody":
		her = Stroller.new()
		var camera := Camera2D.new()
		camera.name = "Camera2D"
		camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
		her.add_child(camera)
		t.add_child(her)
		her.set_physics_process(false)
		her.reset_at(at, Vector2.DOWN if place.contains("along") else Vector2(over, 0.0))
	crowd.use_player(her)
	crowd.use_focus(StrollerFocus.new(her) if her else null)
	start_the_side_green()
	# Back to two seconds before it, for the queue to come to its line.
	_lights.advance(Tuning.signal_cycle_seconds(side.period_px()) - 2.0)
	for i in QUEUE:
		place_on(crowd, map, CrowdAgent.Kind.CAR, 2, CrowdLanes.road_lane(side, 1.0), main.start_px(2) - 40.0 - 90.0 * i, 1.0,
				false, [], 130.0)
	var walks := false
	var through: Array[CrowdAgent] = []
	var box := Vector2i(2, 2)
	var green_for := 0.0
	var by_green := PackedInt32Array([0, 0])
	var green := 0
	var cycle := Tuning.signal_cycle_seconds(side.period_px())
	for tick in roundi((2.0 + cycle + Tuning.SIGNAL_SIDE_GREEN_SECONDS + Tuning.signal_amber_seconds(side.width_px())) / TICK):
		green = int(tick * TICK > cycle)
		if _lights.green_for(box, false):
			walks = walks or (green_for == 0.0 and place in ["over once", "to and fro"])
			green_for += TICK
		else:
			green_for = 0.0
		if walks and (green_for > sets_out or green_for == 0.0):
			at.x += over * Tuning.WALK_SPEED * TICK
			var goes_on := 40.0 if place == "over once" else back
			if at.x > high + goes_on or at.x < low - goes_on:
				over = -over
				walks = place == "to and fro" and green_for > 0.0
			her.reset_at(at, Vector2(over, 0.0))
			her.velocity = Vector2(over * Tuning.WALK_SPEED, 0.0) if walks else Vector2.ZERO
		for car in crowd.agents():
			if through.has(car):
				continue
			if not car.is_turning() and not car.travelling_vertically() and car.position.x > main.start_px(2) - 60.0:
				_have_it_turn(car, false, 1.0, turning)
			if car.travelling_vertically() and car.heading().dot(Vector2(0.0, turning)) > 0.99:
				through.append(car)
				by_green[green] += 1
		crowd._physics_process(TICK)
	crowd.use_player(null)
	crowd.use_focus(null)
	if her:
		her.free()
	crowd.clear()
	return by_green
