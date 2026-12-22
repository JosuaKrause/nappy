extends "res://tests/crowd_street_rig.gd"
## By hand.
const STEP := 1.0 / 30.0

func run(t: TestRunner) -> void:
	for vertical: bool in [true, false]:
		for spacing: float in [0.0, 80.0, 140.0, 200.0]:
			var line := "%s spacing %3.0f:" % ["down" if vertical else "right", spacing]
			for p in range(0, 131, 10):
				line += " %d>%s" % [p, _case(t, vertical, float(p), spacing)]
			print(line)
	t.check(true, "ran")

## The leader ends `p` px (its centre) past the box; spacing 0: it already stands there.
func _case(t: TestRunner, vertical: bool, p: float, spacing: float) -> String:
	var lattice := Lattices.game()
	var map := StreetMap.full(StreetMap.MAIN_ROAD, [], lattice)
	var crowd := a_crowd(t, map)
	var crossing := lattice.cross_streets(vertical)
	var street := lattice.streets(vertical)
	var way := Vector2.DOWN if vertical else Vector2.RIGHT
	var lane := street.road_lanes()[0 if vertical else street.road_lanes().size() - 1]
	var across := CrowdLanes.lane_centre(street, 3, lane)
	var near := crossing.start_px(3)
	var far := crossing.end_px(3)
	var at := func(along: float) -> Vector2: return Vector2(across, along) if vertical else Vector2(along, across)
	var figure := MoveProposal.new()
	figure.use_body_radius(12.0)
	figure.be_walked_round(true)
	var stands: float = far + p + 26.0 + 6.0 + 12.0
	map.list_move(figure, at.call(stands + 6.0))
	var start := near - 330.0
	var leader := an_actor(crowd, CrowdAgent.Kind.CAR, at.call(far + p if spacing == 0.0 else start + spacing), way, 150.0)
	var car := an_actor(crowd, CrowdAgent.Kind.CAR, at.call(start), way, 170.0)
	crowd.use_focus(FakeCrowdFocus.new(at.call(near)))
	for frame in 450:
		crowd.step(STEP)
		if frame == 1:
			figure.place(at.call(stands))
	var along := car.position.dot(way)
	var led := leader.position.dot(way)
	var tail := along - 26.0
	var nose := along + 26.0
	var inside := nose > near and tail < far
	var out := "%s(%.0f,%.0f)" % ["IN" if inside else ("line" if nose <= near else "past"), along - far, led - far]
	free_crowd(crowd)
	return out
