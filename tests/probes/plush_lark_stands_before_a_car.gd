extends "res://tests/crowd_street_rig.gd"
## **What it costs her to stand on the road in front of a car that waits for her** (the queue entry plush-lark): she walks
## out in front of the nearer of two cars and stands in the middle of its lane for half a minute. A `BEFORE` line for each
## place, on a crosswalk, in the middle of a block and on the main road: what the crowd charges her in points of the meter
## by 5, 10, 20 and 30 seconds, how long a horn sounded, and when a car struck her, if one did.
##
## It reads nothing a tree from before would miss. Run it with `tools/test.sh probes/plush_lark_stands_before_a_car.gd`.

const BUS := preload("res://src/autoload/event_bus.gd")
const TICK := 1.0 / 30.0
const HERE := 2
const SAID_AT: Array[int] = [5, 10, 20, 30]

func run(t: TestRunner) -> void:
	for place: String in ["on a crosswalk", "in mid-block", "in mid-block of the main road"]:
		_stands(t, place)
	t.check(true, "ran")

func _stands(t: TestRunner, place: String) -> void:
	var map := StreetMap.full(HERE if place.ends_with("road") else HERE + 3)
	var crowd := a_crowd(t, map)
	crowd.set_physics_process(false)
	var bus: BUS = BUS.new()
	crowd.use_bus(bus)
	var struck := [false]
	bus.hard_fail_triggered.connect(func(_why: String) -> void: struck[0] = true)
	var up := Lattices.up()
	var across := Lattices.across()
	var lane := CrowdLanes.road_lane(up, 1.0)
	var along := across.start_px(HERE) + across.sidewalk_px() * 0.5
	if place != "on a crosswalk":
		along = (across.end_px(HERE - 1) + across.start_px(HERE)) * 0.5
	var at := Vector2(CrowdLanes.lane_centre(up, HERE, lane), along)
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	her.add_child(camera)
	t.add_child(her)
	her.set_physics_process(false)
	her.reset_at(at, Vector2.RIGHT)
	her.velocity = Vector2.ZERO
	crowd.use_player(her)
	crowd.use_focus(StrollerFocus.new(her))
	for back: float in [70.0, 160.0]:
		place_on(crowd, map, CrowdAgent.Kind.CAR, HERE, lane, along - back, 1.0, true, [], Tuning.CAR_SPEED.x)
	for agent in crowd.agents():
		agent.lane().ease_speed_toward(0.0, 1000.0)
	var points := 0.0
	var sounding := 0
	var said := PackedStringArray()
	for tick in SAID_AT[-1] * 30:
		crowd._physics_process(TICK)
		points += crowd.sources().total_at(at) * TICK
		sounding += int(crowd.agents().any(func(agent: CrowdAgent) -> bool: return agent.mood().is_startled()))
		if struck[0]:
			said.append("struck after %.1f s" % (tick * TICK))
			break
		if (tick + 1) % 30 == 0 and (tick + 1) / 30 in SAID_AT:
			said.append("%.0f points by %d s" % [points, (tick + 1) / 30])
	print("BEFORE a car %s: %s, a horn for %.1f s" % [place, ", ".join(said), sounding * TICK])
	crowd.use_player(null)
	crowd.use_focus(null)
	crowd.use_bus(null)
	bus.free()
	her.free()
	free_crowd(crowd)
