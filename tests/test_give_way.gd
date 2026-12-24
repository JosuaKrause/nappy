extends RefCounted
## `GiveWay`, the street rules a crowd car and an event car both give way by: the box ahead and the red
## light. The two drivers' own tests
## (`test_police_car.gd`, `test_crowd_traffic.gd`, `test_turns.gd`) hold what each does with the answer; this
## holds the answers themselves, asked of a real map in plain values.

const TILE := float(Tuning.TILE_SIZE)

func run(t: TestRunner) -> void:
	var map: CityMap = CityGenerator.generate(4242, Lattices.game())
	_test_the_box_ahead(t, map)
	_test_the_stop_line_is_a_setback_short(t)
	_test_a_light_is_red_only_where_it_is_signalled_and_not_green(t, map)

func _test_the_box_ahead(t: TestRunner, map: CityMap) -> void:
	var low := Lattices.up().start_px(2)
	# In the block band before box 2, going up the axis: that box. Going down: the one behind. A block's
	# tiles are `TILE` each.
	var before := low - 3.0 * TILE
	t.check(GiveWay.box_index(Lattices.up(), before, 1.0) == 2, "up the axis, the block band's box is the next")
	t.check(GiveWay.box_index(Lattices.up(), before, -1.0) == 1, "down the axis, it is the one behind")
	t.check(GiveWay.box_near_edge(Lattices.up(), 2, 1.0) == low, "its near edge going up is its low edge")
	t.check(GiveWay.box_near_edge(Lattices.up(), 2, -1.0) == low + Lattices.up().width_px(),
			"and going down its high edge")
	t.check(is_equal_approx(GiveWay.distance_to_box(Lattices.up(), before, 1.0, 10.0), 3.0 * TILE - 10.0),
			"the distance is from the nose, not the centre")
	t.check(GiveWay.distance_to_box(Lattices.up(), low + TILE, 1.0, 10.0) < 0.0, "negative once inside")
	t.check(GiveWay.junction_at(2, 5, true) == Vector2i(5, 2) and GiveWay.junction_at(2, 5, false)
			== Vector2i(2, 5), "a junction is keyed (column, row) whichever way it is driven")

func _test_the_stop_line_is_a_setback_short(t: TestRunner) -> void:
	t.check(GiveWay.stop_line(1.0, 8.0) < 0.0, "one inside the setback is a negative room")

func _test_a_light_is_red_only_where_it_is_signalled_and_not_green(t: TestRunner, map: CityMap) -> void:
	t.check(not GiveWay.is_red(null, Vector2i.ZERO, true), "no signals, no red")
	var signals := TrafficSignals.new(map)
	var junction := Vector2i(map.main_road_corridor(), 1)
	signals.restart_cycle()
	while not signals.green_for(junction, true):
		signals.advance(0.25)
	t.check(signals.is_signalled(junction), "the main road's junctions are signalled")
	var vertical_green := signals.green_for(junction, true)
	t.check(GiveWay.is_red(signals, junction, not vertical_green) \
			and not GiveWay.is_red(signals, junction, vertical_green),
			"red is the arm that is not green")
