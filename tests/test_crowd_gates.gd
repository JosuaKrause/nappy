extends RefCounted
## **The crowd's boom keeps up while she stands under the arm of the street it lies across**: a gate over
## the road of a street seven tiles wide, whose arm reaches half a road of 96px, stays up for her at a
## distance a gate over the road of a street of six tiles, whose arm reaches half of 64px, lowers at. The
## crowd is built as a task scene's rig builds it (`Crowd.setup()` handed a bare world, a hand-laid map
## and the lights) and no city is built around it: this suite tests the crowd, whose one question here is
## which row it asks the gate's reach of, the catalogue's, the widest street's, or the gate's own street's.

const STEP := 1.0 / 60.0

func run(t: TestRunner) -> void:
	var lattice := Lattices.seven_up_six_across(8, 2)
	var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice)
	var map := SpanningStreets.map_of(lattice)
	var world := WorldContext.new()
	t.add_child(world)
	var crowd := Crowd.new()
	crowd.name = "Crowd"
	world.add_child(crowd)
	crowd.setup(rows, world, map, TrafficSignals.new(map), DayStreets.new())
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	her.add_child(camera)
	world.add_child(her)
	her.set_physics_process(false)
	crowd.use_player(her)
	_test_a_boom_stays_up_for_her_by_the_arm_of_its_own_street(t, crowd, map, her, lattice)
	world.free()

## A gate on the middle of the road of the street leaving the junction `(1, 1)` of `lattice` in each
## direction, and she at `distance` from it along the street: whether its boom is still up after a tick
## of the crowd that began with it up and no car anywhere. Her rig reaches `Tuning.PLAYER_BODY_RADIUS` plus
## `Stroller.PRAM_BODY_RADIUS` from her centre, and the arm reaches half its road, so she is under the arm
## of the street of seven tiles (48 + 22) at 62px and under that of the street of six (32 + 22) at 46.
func _test_a_boom_stays_up_for_her_by_the_arm_of_its_own_street(t: TestRunner, crowd: Crowd,
		map: CityMap, her: Stroller, lattice: StreetLattice) -> void:
	var rig_reach := Tuning.PLAYER_BODY_RADIUS + Stroller.PRAM_BODY_RADIUS
	for horizontal: bool in [true, false]:
		var segment := SpanningStreets.street_of(lattice, horizontal)
		var section := segment.section()
		var rect := map.tile_rect_to_world(segment.tile_rect())
		var middle := rect.get_center()
		var across := Vector2.DOWN if horizontal else Vector2.RIGHT
		var at := middle + across * (section.middle() * Tuning.TILE_SIZE - (
				rect.size.y if horizontal else rect.size.x) * 0.5)
		var arm := section.road_px() * 0.5
		var name := "a gate over a road of %.0fpx running %s" % [section.road_px(),
				"across the screen" if horizontal else "up it"]
		# Two paces either side of the distance at which her rig just touches the arm.
		for distance: float in [arm + rig_reach - 2.0, arm + rig_reach + 2.0]:
			var under_it := distance < arm + rig_reach
			var gate := GateState.new(at, true)
			gate.set_boom_up(true)
			var gates: Array[GateState] = [gate]
			crowd.set_gates(gates)
			her.global_position = at + across * distance
			crowd.space_out_the_traffic(STEP)
			t.check(gate.is_boom_up() == under_it,
					"%s %s with her %.0fpx from it (her rig reaches %.0fpx, its arm %.0fpx)"
					% [name, "stays up" if under_it else "comes down", distance, rig_reach, arm])
	crowd.set_gates([] as Array[GateState])
