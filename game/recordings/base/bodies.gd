extends RefCounted
## What the old game's own classes answer of `Tuning`'s derived values, the vehicles, her ground and numbers, the
## crowd's numbers, colors, pursuit, the screen and the small helpers beside them.

const Asking := preload("asking.gd")
const Inputs := Asking.Inputs
const Answers := Asking.Answers

const VEHICLES: Array[StringName] = [&"crowd_car", &"unmarked_van", &"army_truck", &"riot_van", &"delivery_van",
	&"boxy_truck", &"mail_truck", &"moving_van", &"ice_cream_truck", &"repair_van", &"repair_van_cable",
	&"repair_van_power", &"repair_van_cones", &"backing_truck", &"fire_truck", &"police_car", &"burnt_out_car_shut",
	&"burnt_out_car_hood", &"burnt_out_car_trunk", &"burnt_out_car_rusted", &"events_vehicle_turning"]


## The last thing the engine was told of as an error, which is what a fairness check says it refuses.
class Heard:
	extends Logger
	var last := ""

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _backtraces: Array) -> void:
		last = rationale if rationale != "" else code


var _heard := Heard.new()


func ask_all(a: Asking) -> void:
	OS.add_logger(_heard)
	a.ask("derived values", _derived)
	a.ask("fair warnings", _warnings)
	a.ask("fair pursuits", _pursuits)
	a.ask("vehicles", _vehicles)
	a.ask("vehicles' headings", _headed)
	a.ask("vehicles and her", _there)
	a.ask("vehicles and her walking", _walking)
	a.ask("her ground", _her_ground)
	a.ask("her seconds", _her_seconds)
	a.ask("her numbers", _her_numbers)
	a.ask("the crowd's numbers", _crowd_numbers)
	a.ask("colors", _colors)
	a.ask("the screen", _screen)
	a.ask("the screen turned", _turned)
	a.ask("off screen", _offscreen)
	a.ask("the trace's words", _trace)
	a.ask("ways and squares", _ways)
	a.ask("the bag", _bag)
	a.ask("kinds in proportion, and the order drawn", _proportion)
	OS.remove_logger(_heard)


## A number from `least` to `most`, and now and then one of the ends or nothing.
func _span(i: Inputs, least: float, most: float) -> float:
	var kind := i.whole(0, 11)
	if kind == 0:
		return least
	if kind == 1:
		return most
	if kind == 2:
		return 0.0
	return i.between(least, most)


## A heading: along an axis, on a diagonal, nothing, or any at all.
func _heading(i: Inputs) -> Vector2:
	var ways: Array[Vector2] = [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP, Vector2(1, 1), Vector2.ZERO,
		Vector2(-1, 1)]
	var way := i.whole(0, 11)
	if way < 7:
		return ways[way]
	var x := i.between(-1.0, 1.0)
	var y := i.between(-1.0, 1.0)
	var heading := Vector2(x, y)
	return heading.normalized() if way < 10 else heading * 3.0


## A velocity: a heading at a pace of up to `most`.
func _going(i: Inputs, most: float) -> Vector2:
	var way := _heading(i)
	return way * _span(i, 0.0, most)


func _finite_place(i: Inputs) -> Vector2:
	var x := i.finite()
	return Vector2(x, i.finite())


func _near(i: Inputs, at: Vector2, by: float) -> Vector2:
	var x := i.between(-by, by)
	var y := i.between(-by, by)
	return at + Vector2(x, y)


func _spot(i: Inputs) -> Vector2:
	var x := i.between(0.0, 6000.0)
	var y := i.between(0.0, 6000.0)
	return Vector2(x, y)


## Her, about `at`: alone, or with a stroller some way round her.
func _her(i: Inputs, at: Vector2) -> HerGround:
	var middle := _near(i, at, 220.0)
	if i.whole(0, 3) == 0:
		return HerGround.new(middle)
	var way := _heading(i)
	var out := _span(i, 0.0, 30.0)
	var radius := 8.0 if i.yes() else _span(i, 0.0, 30.0)
	return HerGround.new(middle, middle + way * out, radius)


func _vehicle(i: Inputs) -> VehicleFootprint:
	if i.whole(0, 7) == 0:
		var long := i.between(0.0, 90.0)
		var wide := i.between(0.0, 40.0)
		return VehicleFootprint.drawn_at(GroundShape.segment(long, wide) if i.yes()
				else GroundShape.rect(Vector2(long, wide)))
	return VehicleFootprint.of(VEHICLES[i.whole(0, VEHICLES.size() - 1)])


func _shape_told(o: Answers, shape: GroundShape) -> void:
	o.yes(shape.is_rect())
	o.yes(shape.is_segment())
	o.number(shape.spine_half_length())
	o.number(shape.rounding_radius())
	o.place(shape.rect_half_extents())
	o.number(shape.reach())


func _derived(i: Inputs, o: Answers) -> void:
	var going := _going(i, 240.0)
	var steered := _going(i, 240.0)
	o.number(Tuning.quickness(going, steered))
	var blocks := i.whole(-3, 40)
	o.number(Tuning.sleepiness_calm_multiplier(blocks))
	o.number(Tuning.sleepiness_gain_calm(blocks))
	o.number(Tuning.sleepiness_gain_calm())
	var day := i.whole(-5, 30)
	o.whole(Tuning.closures_for_day(day))
	o.whole(Tuning.act_for_day(day))
	o.number(Tuning.day_length(day))
	o.number(Tuning.degradation_for(day))
	var act := i.whole(-3, 9)
	o.cell(Tuning.act_days(act))
	o.whole(Tuning.crowd_pedestrians(act))
	o.whole(Tuning.crowd_cars(act))
	o.whole(Tuning.longest_act_days())
	o.whole(Tuning.calm_areas_needed())
	o.number(Tuning.pursuit_speed_floor())
	o.number(Tuning.pursuit_speed_ceiling())
	var apart := _span(i, 0.0, 3000.0)
	var box := _span(i, 0.0, 600.0)
	o.number(Tuning.signal_travel_seconds(apart))
	o.number(Tuning.signal_cycle_seconds(apart))
	o.number(Tuning.signal_main_green_seconds(apart, box))
	o.number(Tuning.signal_amber_seconds(box))
	var road := _span(i, 0.0, 600.0)
	o.number(Tuning.car_horn_time(road))
	o.number(Tuning.required_horn_time(road))
	o.number(Tuning.car_horn_watch(road))


func _warnings(i: Inputs, o: Answers) -> void:
	var inner := _span(i, 0.0, 200.0)
	var outer := _span(i, 0.0, 700.0)
	var hard := i.yes()
	var speed := _span(i, 0.0, 300.0)
	var required := Tuning.required_telegraph_time(inner, outer, hard, speed)
	o.number(required)
	o.number(Tuning.required_telegraph_time(inner, outer, hard))
	var warning := required + i.between(-0.002, 0.001) if i.yes() else _span(i, 0.0, 6.0)
	_heard.last = ""
	o.yes(Tuning.validate_event("row", warning, inner, outer, hard, speed))
	o.text(_heard.last)
	var minimum := _span(i, 0.0, 3.0)
	warning = minimum + i.between(-0.002, 0.001) if i.yes() else _span(i, 0.0, 4.0)
	_heard.last = ""
	o.yes(Tuning.validate_warning("row", warning, minimum))
	o.text(_heard.last)


## Pursuers near the fair ones, so that every clause is the first broken one now and then.
func _pursuits(i: Inputs, o: Answers) -> void:
	var speed := _span(i, 134.0, 217.0) if i.whole(0, 4) != 0 else 144.2 if i.yes() else 206.8
	var chase := _span(i, 3.0, 64.0) if i.whole(0, 5) != 0 else _span(i, -1.0, 0.5)
	var inner := _span(i, 0.0, 80.0) if i.whole(0, 9) != 0 else _span(i, 0.0, 3000.0)
	var telegraph := _span(i, 0.8, 4.0) if i.whole(0, 3) != 0 else _span(i, 0.0, 2.0)
	var notice := 0.0 if i.yes() else _span(i, 0.0, 600.0)
	var outer := 0.0 if i.whole(0, 3) == 0 else _span(i, 0.0, 600.0)
	var from := 0.0 if i.yes() else _span(i, -10.0, 90.0)
	var arrives := i.whole(0, 3) == 0
	var beside := i.whole(0, 3) == 0
	var gap := 0.0 if i.yes() else _span(i, 100.0, 400.0)
	_heard.last = ""
	o.yes(Tuning.validate_pursuit("man", speed, chase, inner, telegraph, notice, outer, from, arrives, beside, gap))
	o.text(_heard.last)
	o.number(PursuitSpec.standoff(speed, inner))
	o.number(PursuitSpec.least_gap_beside_her(from))
	o.yes(PursuitSpec.leaves_her_room_to_answer(gap, from))
	o.yes(PursuitSpec.lasts_until_she_can_run(telegraph))
	o.number(PursuitSpec.time_to_run_from_a_walk())


func _vehicles(i: Inputs, o: Answers) -> void:
	var vehicle := _vehicle(i)
	var vertical := i.yes()
	o.place(vehicle.on_the_ground())
	o.number(vehicle.high())
	o.number(vehicle.high_as_seen())
	o.place(VehicleFootprint.seen_from_the_side(VEHICLES[i.whole(0, VEHICLES.size() - 1)]))
	o.number(vehicle.rounding())
	o.number(vehicle.half_length(vertical))
	o.number(vehicle.half_width(vertical))
	o.number(vehicle.reach())
	o.number(vehicle.least_gap(vertical))
	o.number(vehicle.stop_line_setback(vertical))
	_shape_told(o, vehicle.shape(vertical))
	o.yes(VehicleTouch.moves(_span(i, -2.0, 2.0) if i.yes() else 1.0 + i.between(-0.000001, 0.000001)))
	o.number(VehicleTouch.new(vehicle).reach())


func _headed(i: Inputs, o: Answers) -> void:
	var vehicle := _vehicle(i)
	var heading := _heading(i)
	var at := _spot(i)
	var here := _near(i, at, 140.0)
	o.number(vehicle.heading_up(heading))
	o.place(vehicle.half_extents(heading))
	o.place(vehicle.core_extents(heading))
	o.number(vehicle.southern_reach(heading))
	_shape_told(o, vehicle.shape_along(heading))
	var x := i.between(-1.0, 1.0)
	var y := i.between(-1.0, 1.0)
	o.place(vehicle.place_in_it(heading, Vector2(x, y)))
	o.number(vehicle.distance_to(at, heading, here))
	var widths := _span(i, 0.0, 3.0)
	o.yes(vehicle.front_covers(at, heading, here, widths))
	o.yes(vehicle.front_comes_over(at, heading, here, _span(i, 0.0, 200.0)))


func _there(i: Inputs, o: Answers) -> void:
	var vehicle := _vehicle(i)
	var heading := _heading(i)
	var at := _spot(i)
	var her := _her(i, at)
	var touch := VehicleTouch.new(vehicle)
	var there := touch.there(at, heading)
	o.place(there.half_extents())
	o.number(there.gap(her))
	o.whole(there.side_touched(her))
	var going := _going(i, 240.0)
	o.yes(there.stays_clear_of_its_band(her, going))
	o.number(there.straight_on_until(her))
	var on := 0.0 if i.yes() else _span(i, -50.0, 300.0)
	o.yes(there.is_past(her, on))
	o.number(there.clear_beside(her))
	var way := _span(i, 0.0, 300.0)
	var within := _span(i, 0.0, 60.0)
	o.yes(there.is_out_of_reach(her, way, within))
	o.number(touch.gap_in_a_turn(at, heading, her))
	o.yes(touch.is_out_of_reach(at, her, way, within))
	var from := _near(i, at, 300.0)
	var x := _span(i, 0.0, 400.0)
	var ground := Rect2(from, Vector2(x, _span(i, 0.0, 400.0)))
	o.place(there.over(ground, _span(i, 0.0, 600.0)))


func _walking(i: Inputs, o: Answers) -> void:
	var vehicle := _vehicle(i)
	var heading := _heading(i)
	var at := _spot(i)
	var her := _her(i, at)
	var there := VehicleTouch.new(vehicle).there(at, heading)
	var going := _going(i, 240.0)
	o.places(there.where_she_walks(her, going))
	var on := 0.0 if i.yes() else _span(i, -50.0, 300.0)
	o.number(there.seconds_until_touched(her, going, on))
	o.number(there.seconds_until_in_front(her, going, on))


func _her_ground(i: Inputs, o: Answers) -> void:
	var at := _spot(i)
	var her := _her(i, at)
	var circles := her.circles()
	o.whole(circles.size())
	for circle in circles:
		o.place(Vector2(circle.x, circle.y))
		o.place(Vector2(circle.z, 0.0))
	o.place(her.middle())
	o.yes(her.has_stroller())
	o.place(her.stroller())
	o.number(her.stroller_radius())
	o.number(her.reach())
	var of := _near(i, at, 300.0)
	var px := _span(i, 0.0, 200.0)
	o.yes(her.is_within(px, of, _span(i, 0.0, 60.0)))
	var turned := her.turned_every_way()
	o.place(turned.stroller())
	o.number(turned.stroller_radius())
	o.number(turned.reach())
	var moved := her.moved_to(of)
	o.place(moved.middle())
	o.place(moved.stroller())
	o.number(moved.reach())


func _her_seconds(i: Inputs, o: Answers) -> void:
	var at := _spot(i)
	var her := _her(i, at)
	var way := _span(i, -20.0, 300.0)
	var toward := _heading(i).normalized()
	var going := _going(i, 260.0)
	o.number(her.seconds_to_reach(way, toward, going))
	o.number(her.seconds_to_reach(way, toward))


func _her_numbers(i: Inputs, o: Answers) -> void:
	var way := _heading(i)
	var up := _span(i, -50.0, 200.0)
	o.place(Stroller.lead_for(way, up))
	o.place(Stroller.lead_for(way))
	o.place(Stroller.longest_lead_for(way))
	o.place(LeadGrowth.furthest_for(way))
	var distance := _span(i, 0.0, 900.0)
	o.number(ViewShake.share_at(distance, _span(i, -10.0, 800.0)))


func _crowd_numbers(i: Inputs, o: Answers) -> void:
	var lattice := StreetLattice.new(_sizes(i))
	var vertical := i.yes()
	var crossing := lattice.streets(vertical)
	var along := _span(i, -200.0, 8000.0)
	var direction := 1.0 if i.yes() else -1.0
	var index := i.whole(-1, 12)
	o.whole(GiveWay.box_index(crossing, along, direction))
	o.number(GiveWay.box_near_edge(crossing, index, direction))
	o.number(GiveWay.distance_to_box(crossing, along, direction, _span(i, 0.0, 60.0)))
	o.cell(GiveWay.junction_at(index, i.whole(-1, 12), vertical))
	var distance := _span(i, -50.0, 500.0)
	o.number(GiveWay.stop_line(distance, _span(i, 0.0, 30.0)))
	o.number(CarStrategy.braking_distance(_span(i, 0.0, 200.0)))
	var far := _span(i, 0.0, 300.0)
	var gap := INF if i.whole(0, 5) == 0 else _span(i, 0.0, 500.0)
	o.yes(CarStrategy.has_room_past_a_box(vertical, far, gap, _span(i, 0.0, 200.0)))
	o.yes(CarStrategy.has_room_past_a_box(vertical, far, gap))
	o.yes(LongTurn.is_for(_vehicle(i)))
	var x := _span(i, -500.0, 500.0)
	o.place(CarTurn.world(vertical, x, _span(i, -500.0, 500.0)))
	var at := _spot(i)
	var heading := _heading(i)
	var speed := _span(i, 0.0, 200.0)
	o.yes(CarStrike.hits(at, heading, speed, _near(i, at, 80.0)))


## The city's sizes: the game's, or others a city stands on.
func _sizes(i: Inputs) -> CitySizes:
	var asked := {}
	var tiles: Array[String] = ["32x32", "28x48", "48x30", "40x44"]
	if i.yes():
		asked["tile"] = tiles[i.whole(0, tiles.size() - 1)]
	for way: String in ["up", "across"]:
		if i.yes():
			var streets: Array[String] = ["64,64", "72,96", "80,128", "96,208", "64,144"]
			asked["streets-" + way] = streets[i.whole(0, streets.size() - 1)]
	return CitySizes.read(asked)


func _color(i: Inputs) -> Color:
	var r := i.share()
	var g := i.share()
	var b := i.share()
	return Color(r, g, b, i.share())


func _colors(i: Inputs, o: Answers) -> void:
	var n := i.whole(-40, 40)
	o.color(Palette.act_tint(n))
	o.color(Palette.building_roof(n))
	o.color(Palette.building_wall(n))
	o.whole(Palette.color_of_brick(n))
	o.whole(Palette.colors_of_brick())
	o.color(Palette.her_wall(n))
	var color := _color(i)
	o.color(Palette.burnt(color))
	o.color(Palette.burnt_wall(color))
	var other := _color(i)
	var share := _span(i, -1.0, 2.0)
	o.color(color.lerp(other, share))
	o.color(color.darkened(share))


func _screen(i: Inputs, o: Answers) -> void:
	var size := i.place()
	o.yes(ScreenOrientation.wants_rotation(size, i.yes()))
	var drawn := i.rect()
	o.rect(ButtonGeometry.margin_rect(drawn))
	var center := _spot(i)
	var radius := _span(i, 0.0, 120.0)
	var way := _heading(i).normalized()
	# On the rim of the catch now and then, where a last bit says which side.
	var out := radius * 1.05 + i.between(-0.001, 0.001) if i.yes() else _span(i, 0.0, 150.0)
	o.yes(ButtonGeometry.contains(center + way * out, center, radius))


func _turned(i: Inputs, o: Answers) -> void:
	var position := i.place()
	o.place(ScreenOrientation.to_design_space(position, true))
	o.place(ScreenOrientation.to_design_space(position, false))
	var x := i.between(0.0, 720.0)
	o.place(ScreenOrientation.to_design_space(Vector2(x, i.between(0.0, 1280.0)), true))


func _offscreen(i: Inputs, o: Answers) -> void:
	var heading := _heading(i) if i.yes() else i.place()
	var speed := _span(i, 0.0, 400.0)
	var notice := _span(i, 0.0, 3.0)
	o.number(Offscreen.boundary(heading))
	o.number(Offscreen.min_boundary())
	o.number(Offscreen.lead(heading, speed, notice))
	o.number(Offscreen.lead(heading, speed))
	o.number(Offscreen.min_lead(speed, notice))
	o.number(Offscreen.min_lead(speed))


func _trace(i: Inputs, o: Answers) -> void:
	o.text(RunTrace.tile(i.cell(-300, 300)))
	# Finite, since what a whole number of no number is is the machine's own (`roundi()`).
	var way := _heading(i) if i.yes() else _finite_place(i)
	if i.whole(0, 9) == 0:
		way *= 0.01
	o.text(RunTrace.compass(way))
	o.text(RunTrace.purpose(i.whole(0, GameEnums.BlockPurpose.size() - 1) as GameEnums.BlockPurpose))
	o.text(RunTrace.tile_type(i.whole(0, GameEnums.TileType.size() - 1) as GameEnums.TileType))


func _ways(i: Inputs, o: Answers) -> void:
	var way := _heading(i) if i.yes() else i.place()
	o.text(CheckpointController.heading_name(way))
	var sector := i.whole(0, 15)
	var heading := _heading(i)
	o.whole(SixteenDirection.nearest(heading))
	o.whole(SixteenDirection.update(sector, heading))
	var tile := i.cell(-300, 300)
	o.cell(SceneryGround.key_for(tile))
	o.rect(SceneryGround.bounds(i.cell(-20, 40), TileGrid.even()))


func _marble(o: Answers, marble: Variant) -> void:
	o.yes(marble != null)
	if marble != null:
		o.whole(marble as int)


func _some(i: Inputs, most: int) -> Array:
	var marbles: Array = []
	for _nth in i.whole(0, most):
		marbles.append(i.whole(0, 9))
	return marbles


## A bag asked, drawn from, rigged and skipped, told after each step what it holds.
func _bag(i: Inputs, o: Answers) -> void:
	var before := _some(i, 4)
	var ordinary := _some(i, 9)
	var bag := MarbleBag.new(before, ordinary, i.whole(-1000000, 1000000))
	for _step in 30:
		var kind := i.whole(0, 5)
		if kind == 0:
			_marble(o, bag.peek())
		elif kind == 1 or kind == 5:
			_marble(o, bag.draw())
		elif kind == 2:
			var ensured := _some(i, 3)
			bag.rig(ensured, i.whole(0, 14))
		elif kind == 3:
			bag.skip(i.whole(0, 7))
		o.whole(bag.draws_made())
		o.yes(bag.ran_empty())
		o.whole(bag.left())
		for marble: int in bag.bag_in_front():
			o.whole(marble)


func _proportion(i: Inputs, o: Answers) -> void:
	var weights := {}
	var counts := {}
	for _nth in i.whole(0, 6):
		var kind := i.whole(0, 9)
		# Eighths now and then, so that a half is rounded.
		weights[kind] = i.between(0.0, 3.0) if i.yes() else i.whole(0, 24) / 8.0
	for _nth in i.whole(0, 2):
		var kind := i.whole(0, 9)
		counts[kind] = i.whole(0, 4)
	var per := i.between(0.0, 8.0) if i.yes() else float(i.whole(0, 8))
	var marbles := MarbleBag.in_proportion(weights, per, counts)
	o.whole(marbles.size())
	for marble: int in marbles:
		o.whole(marble)
	var known: Array[String] = ["a", "b", "ab", "ba", "park", "Park", "Zoë", "zoo", "über", "uber", "", "🍼"]
	var names: Array[String] = []
	for _nth in i.whole(0, 12):
		names.append(known[i.whole(0, known.size() - 1)])
	for place in SeededOrder.of(names):
		o.whole(place)
