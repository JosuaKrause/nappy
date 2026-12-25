extends RefCounted
## The lane mover's recycle (`LaneMover`, which every crowd body is), for a walker, and for the car's
## record of the junction box it lands in and its keeping out of one it could not leave, and for the field's edge a car comes in at. A recycle is the
## mover asking the walker's strategy it is composed of (`WalkerStrategy`) for a lane and placing the
## body by the answer, so the two are the part under test together: the heading is the strategy's
## roll, and where it comes in is the mover's.
##
## On a hand-laid lattice of nine by nine junction boxes, laid as every city's streets are
## (`StreetLayout.lay()`), with a crowd field of its own centred on it (`CrowdField`): the ground and
## the patch the walker stands in, plain state, which a fake would only restate. The lattice is wider
## than the field, so every edge a walker comes in at is street. The walker is recycled through its
## lane's own event (`Lane.be_recycled()`, which its strategy calls when it cannot go on), so no
## crowd ticks and no frame passes.
##
## **Which questions a step asks a kind's rules** is held by counting them: the mover makes its rules itself,
## so the counting ones are taken up through its own `_install()`, the one private call this suite makes.

## Nine junction boxes along each axis: eight periods of the lattice and a street's width.
static func _size() -> Vector2i:
	return Lattices.map_of(Vector2i.ONE * 8)

## How many times the one walker is recycled.
const RECYCLES := 40
## How many times the one walker is recycled among bodies.
const RECYCLES_AMONG_BODIES := 600
## How many times the one car is recycled.
const CAR_RECYCLES := 200
const STEP := 1.0 / 30.0

func run(t: TestRunner) -> void:
	_test_a_recycled_walker_rolls_its_heading_again_and_walks_in(t)
	_test_a_recycled_walker_is_never_placed_inside_a_body(t)
	_test_a_walker_goes_round_a_body_put_down_in_the_next_tile(t)
	_test_only_a_car_is_asked_about_parked_figures_and_a_way_out(t)
	_test_a_recycled_car_records_the_box_it_holds(t)
	_test_a_seated_walker_stands_on_its_stretch_out_of_view_and_off_the_bodies(t)
	_test_a_walker_a_faster_box_leaves_stands_where_it_is(t)
	_test_a_recycled_car_is_not_put_into_a_box_behind_a_queue(t)
	_test_a_recycled_car_never_comes_in_ahead_of_the_fields_edge(t)

## **A recycled walker is a fresh person walking in from the edge of the field**: each recycle rolls
## its lane again, so over the recycles of one seeded walker it comes in along both axes and both
## ways along each, the even split a walker's choice keeps; and each time it comes in from behind the
## edge of the field it walks in through, heading into the field, not out of the patch it was just
## put in.
func _test_a_recycled_walker_rolls_its_heading_again_and_walks_in(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game(), _size())
	map.index_posts()
	StreetLayout.lay(map)
	var field := CrowdField.new(map, map.world_size() * 0.5)
	var walker := CrowdAgent.new()
	walker.setup(CrowdAgent.Kind.WALKER, map, field, 7, 0.0)
	var headings := {}
	var walking_out := 0
	for i in RECYCLES:
		walker.lane().be_recycled()
		var heading := walker.heading()
		headings[heading] = true
		var vertical := heading.y != 0.0
		var bounds := field.along_bounds(vertical)
		var along := walker.position.y if vertical else walker.position.x
		var in_from_behind := along <= bounds.x if heading.x + heading.y > 0.0 else along >= bounds.y
		walking_out += int(not in_from_behind)
	t.check(headings.size() == 4,
			"over %d recycles the walker comes in both ways along both axes (%s)"
			% [RECYCLES, headings.keys()])
	t.check(walking_out == 0,
			"and each time from behind the field's edge it walks in through (%d did not)" % walking_out)
	walker.free()

## **A recycled walker is never placed inside a body, however many of its rolls land in one**
## (quiet-squirrel: a walker that came in on a body's tile kept it until it walked out). Half the
## street ground is covered in three-tile squares of bodies, so a roll misses about half the time
## and a recycle that settled for its sixth roll would come in inside a body now and then.
func _test_a_recycled_walker_is_never_placed_inside_a_body(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game(), _size())
	map.index_posts()
	StreetLayout.lay(map)
	var covered: Array[Vector2i] = []
	var size := map.size_in_tiles()
	for y in size.y:
		for x in size.x:
			if ((x / 3) + (y / 3)) % 2 == 0:
				covered.append(Vector2i(x, y))
	map.obstruct_tiles(1, covered)
	var field := CrowdField.new(map, map.world_size() * 0.5)
	var walker := CrowdAgent.new()
	walker.setup(CrowdAgent.Kind.WALKER, map, field, 7, 0.0)
	var inside := 0
	for i in RECYCLES_AMONG_BODIES:
		walker.lane().be_recycled()
		if map.is_obstructed(map.world_to_tile(walker.position)):
			inside += 1
	t.check(inside == 0,
			"over %d recycles among bodies the walker is never placed in one (%d were)"
			% [RECYCLES_AMONG_BODIES, inside])
	walker.free()

## **A recycled car tells the day's traffic index which box it holds**, as the morning's draw does, so
## that the next car placed in the same frame, whose index predates both, sees a box a crossing car
## holds and keeps clear of it (the cars that cannot stop short of a box are counted in it). Over a run
## of recycles, each in a frame of its own with the index emptied before it, every one that comes in
## standing in a box or too close to stop short of one is held across the other arm.
func _test_a_recycled_car_records_the_box_it_holds(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game(), _size())
	map.index_posts()
	StreetLayout.lay(map)
	var field := CrowdField.new(map, map.world_size() * 0.5)
	var index := TrafficIndex.new()
	var car := CrowdAgent.new()
	car.setup(CrowdAgent.Kind.CAR, map, field, 7, 0.0)
	car.use_crowd_parts(index, null, null, null)
	var in_a_box := 0
	var unrecorded := 0
	for i in CAR_RECYCLES:
		index.rebuild({})
		index.rebuild_boxes({})
		car.lane().be_recycled()
		var held := car.box_held()
		if held.z == 0:
			continue
		in_a_box += 1
		var arm := held.z & 3
		if not index.box_is_held_across(Vector2i(held.x, held.y), 3 - arm):
			unrecorded += 1
	t.check(in_a_box > 0, "some of the recycles put the car in a box or at its edge (%d)" % in_a_box)
	t.check(unrecorded == 0,
			"each of them records the box the car holds for the next placement (%d of %d did not)"
			% [unrecorded, in_a_box])
	car.free()

## **A walker who has already looked ahead goes round a body put down in the next tile**, on the lane beside it, as
## one goes who meets it standing: he looks once a tile, and the guard that keeps him out of the body lets him come
## to no other. The body lies across his own lane alone, and he is asked from every place along a tile.
func _test_a_walker_goes_round_a_body_put_down_in_the_next_tile(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game(), _size())
	map.index_posts()
	StreetLayout.lay(map)
	var field := CrowdField.new(map, map.world_size() * 0.5)
	var corridor := field.corridor_range(true).x + 1
	# Between two junctions, a tile and more clear of either.
	var across := map.lattice().across()
	var row := across.index_at_px(field.centre_point().y) + 1
	var block := Vector2(across.end_px(row) + 80.0, across.start_px(row + 1) - 80.0)
	var met := 0
	var held := 0
	for walker_seed in 24:
		var walker := CrowdAgent.new()
		walker.setup(CrowdAgent.Kind.WALKER, map, field, walker_seed, 0.0)
		if not walker.seat_on(true, corridor, block):
			walker.free()
			continue
		walker.step(STEP)
		var ahead := map.world_to_tile(walker.position) + Vector2i(walker.heading())
		met += 1
		map.obstruct_tiles(1, [ahead] as Array[Vector2i])
		var way := walker.heading()
		for _tick in 120:
			walker.step(STEP)
		held += int((walker.position - map.tile_to_world(ahead)).dot(way) <= 0.0)
		map.release_obstruction(1)
		walker.free()
	t.check(met >= 8 and held == 0,
			"everybody with a body put down in the next tile has gone round it four seconds later (%d of %d not)"
			% [held, met])

## A car's rules, counting how often the mover asks them the two questions only a car's step has.
class _AskedCarRules extends CarStrategy:
	var about_figures := 0
	var about_turning := 0

	## Overrides CarStrategy.blocked_by_a_figure.
	func blocked_by_a_figure() -> bool:
		about_figures += 1
		return super()

	## Overrides LaneStrategy.has_nowhere_to_turn.
	func has_nowhere_to_turn() -> bool:
		about_turning += 1
		return super()

## A walker's rules, counting the same two.
class _AskedWalkerRules extends WalkerStrategy:
	var about_figures := 0
	var about_turning := 0

	## Overrides LaneStrategy.blocked_by_a_figure.
	func blocked_by_a_figure() -> bool:
		about_figures += 1
		return super()

	## Overrides LaneStrategy.has_nowhere_to_turn.
	func has_nowhere_to_turn() -> bool:
		about_turning += 1
		return super()

## A crowd body that takes up rules the test hands it, in place of those of its kind, through the mover's
## one way of taking rules up.
class _AskedAgent extends CrowdAgent:
	func take_up(rules: LaneStrategy) -> void:
		_install(rules)

## **Only a car is asked about figures parked in the road and about having no way to turn**: a walker turns
## round at no figure and never runs out of road, and there are several walkers to each car, so its step asks
## neither.
func _test_only_a_car_is_asked_about_parked_figures_and_a_way_out(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game(), _size())
	map.index_posts()
	StreetLayout.lay(map)
	var field := CrowdField.new(map, map.world_size() * 0.5)
	var car := _AskedAgent.new(CrowdAgent.Kind.CAR)
	var car_rules := _AskedCarRules.new(car)
	car.take_up(car_rules)
	car.setup(CrowdAgent.Kind.CAR, map, field, 7, 0.0)
	var walker := _AskedAgent.new(CrowdAgent.Kind.WALKER)
	var walker_rules := _AskedWalkerRules.new(walker)
	walker.take_up(walker_rules)
	walker.setup(CrowdAgent.Kind.WALKER, map, field, 7, 0.0)
	for _tick in 10:
		car.step(STEP)
		walker.step(STEP)
	t.check(car_rules.about_figures > 0 and car_rules.about_turning > 0,
			"ten steps of a car ask it about parked figures %d times and about a way to turn %d times"
			% [car_rules.about_figures, car_rules.about_turning])
	t.check(walker_rules.about_figures == 0 and walker_rules.about_turning == 0,
			"ten steps of a walker ask it neither (%d about parked figures, %d about a way to turn)"
			% [walker_rules.about_figures, walker_rules.about_turning])
	car.free()
	walker.free()

## **A walker seated on a stretch of street stands on it, where nobody can see it and off every body**, and
## one whose stretch holds no such spot stands where it stood (`LaneMover.seat_on()`).
func _test_a_seated_walker_stands_on_its_stretch_out_of_view_and_off_the_bodies(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game(), _size())
	map.index_posts()
	StreetLayout.lay(map)
	var field := CrowdField.new(map, map.world_size() * 0.5)
	var centre := field.centre_point()
	var walker := CrowdAgent.new()
	walker.setup(CrowdAgent.Kind.WALKER, map, field, 7, 0.0)
	var corridor := field.corridor_range(true).x + 1
	var across := map.lattice().up().middle_px(corridor)
	var shut := map.world_to_tile(Vector2(across, centre.y + 700.0))
	var covered: Array[Vector2i] = []
	for x in range(-6, 7):
		covered.append(shut + Vector2i(x, 0))
	map.obstruct_tiles(1, covered)
	var wrong := 0
	var seated := 0
	for _seat in 200:
		if not walker.seat_on(true, corridor, Vector2(centre.y + 500.0, centre.y + 790.0)):
			continue
		seated += 1
		wrong += int(walker.position.y < centre.y + 500.0 or walker.position.y > centre.y + 790.0
				or absf(walker.position.x - across) > map.lattice().widest_street_px() * 0.5
				or not walker.is_out_of_sight() or map.world_to_tile(walker.position).y == shut.y)
	t.check(seated > 150 and wrong == 0,
			"a walker is seated on its stretch, out of view and off the body there (%d of %d not)" % [wrong, seated])
	var here := map.lattice().up().index_at_px(centre.x)
	var stood := walker.position
	t.check(not walker.seat_on(true, here, Vector2(centre.y - 20.0, centre.y + 20.0))
			and walker.position == stood, "and one with no spot out of view stands where it stood")
	walker.free()

## **A box that outruns its walkers re-enters none of them at its edge**: one it has left waits where it is
## for a street the box comes to, and re-enters again once the box is hers.
func _test_a_walker_a_faster_box_leaves_stands_where_it_is(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game(), _size())
	map.index_posts()
	StreetLayout.lay(map)
	var field := CrowdField.new(map, map.world_size() * 0.5 - Vector2(900.0, 0.0))
	var walker := CrowdAgent.new()
	walker.setup(CrowdAgent.Kind.WALKER, map, field, 7, 0.0)
	field.outrun_the_walkers(true)
	field.centre_on(map.world_size() * 0.5 + Vector2(1200.0, 0.0))
	var stood := walker.position
	walker.step(1.0 / 30.0)
	t.check(walker.position.distance_to(stood) < 5.0, "a walker the box has left walks on where it is")
	field.outrun_the_walkers(false)
	walker.step(1.0 / 30.0)
	t.check(walker.position.distance_to(stood) > 100.0 and walker.is_out_of_sight(),
			"and comes in at the box's edge once it no longer outruns them")
	walker.free()

## **A recycled car is not put down in a box it could not leave**: with a car standing 50 px past the far side of every
## box in every lane, too near for another to stand clear of the box behind it, each recycle comes in outside the boxes
## and where it can still stop at the line of the next.
func _test_a_recycled_car_is_not_put_into_a_box_behind_a_queue(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game(), _size())
	map.index_posts()
	StreetLayout.lay(map)
	var queues := {}
	for vertical: bool in [true, false]:
		var street := Lattices.game().streets(vertical)
		var crossing := Lattices.game().cross_streets(vertical)
		for corridor in 9:
			for direction: float in [1.0, -1.0]:
				var stands := PackedFloat32Array()
				# The boxes at the map's edge have no line in front of them to come in at.
				for box in range(1, 8):
					stands.append((crossing.end_px(box) if direction > 0.0 else -crossing.start_px(box)) + 50.0)
				queues[LaneMover.make_lane_key(vertical, corridor, CrowdLanes.road_lane(street, direction), direction)] = stands
	var index := TrafficIndex.new()
	var car := CrowdAgent.new()
	car.setup(CrowdAgent.Kind.CAR, map, CrowdField.new(map, map.world_size() * 0.5), 7, 0.0)
	car.use_crowd_parts(index, null, null, null)
	var in_a_box := 0
	for i in CAR_RECYCLES:
		index.rebuild(queues.duplicate(true))
		index.rebuild_boxes({})
		car.lane().be_recycled()
		in_a_box += int(car.box_held().z != 0)
	t.check(in_a_box == 0, "over %d recycles behind queues none comes in holding a box (%d did)"
			% [CAR_RECYCLES, in_a_box])
	car.free()

## **A recycled car never comes in ahead of the edge of the field**, which is out of her view: with one car in the
## middle of every lane, far ahead of that edge, and every box held by a crossing car, the roll can be refused while
## the place behind that car is on her screen. Each recycle comes in at the edge or behind it.
func _test_a_recycled_car_never_comes_in_ahead_of_the_fields_edge(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game(), _size())
	map.index_posts()
	StreetLayout.lay(map)
	var middle := map.world_size() * 0.5
	var one_each := {}
	var held := {}
	for vertical: bool in [true, false]:
		for corridor in 9:
			for box in 9:
				held[Vector2i(corridor, box)] = LaneMover.HOLDS_NORTH_SOUTH | LaneMover.HOLDS_EAST_WEST
			for direction: float in [1.0, -1.0]:
				var lane := CrowdLanes.road_lane(Lattices.game().streets(vertical), direction)
				one_each[LaneMover.make_lane_key(vertical, corridor, lane, direction)] = \
						PackedFloat32Array([(middle.y if vertical else middle.x) * direction])
	var index := TrafficIndex.new()
	var field := CrowdField.new(map, middle)
	var car := CrowdAgent.new()
	car.setup(CrowdAgent.Kind.CAR, map, field, 7, 0.0)
	car.use_crowd_parts(index, null, null, null)
	var ahead := 0
	var furthest := -INF
	for i in CAR_RECYCLES:
		index.rebuild(one_each.duplicate(true))
		index.rebuild_boxes(held)
		car.lane().be_recycled()
		var bounds := field.along_bounds(car.lane().is_vertical())
		var edge := bounds.x if car.lane().direction() > 0.0 else -bounds.y
		var past := car.queue_position() - edge
		ahead += int(past > 0.5)
		furthest = maxf(furthest, past)
	t.check(ahead == 0, "over %d recycles none comes in ahead of the field's edge (%d did, the furthest by %.0f px)"
			% [CAR_RECYCLES, ahead, furthest])
	car.free()
