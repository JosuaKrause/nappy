extends RefCounted
## What the game asks of the street net, the route cells, the crowd's lanes, who may stand where, the chalk marks, the
## traffic lights, the through roads and the list of moves, for `game/crates/facts/tests/old_game/streets.rs`, which draws the
## same inputs in the same order. Asked by `streets.gd`; every question's name ends with the city's seed.

const Asking := preload("../base/asking.gd")
const Inputs := Asking.Inputs
const Answers := Asking.Answers

const _NOWHERE := Vector3i(-99, -99, -99)
const _CARDINALS: Array[Vector2] = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
const _VEHICLES: Array[StringName] = [&"crowd_car", &"unmarked_van", &"army_truck", &"police_car", &"fire_truck",
	&"events_vehicle_turning"]


func ask_all(asking: Asking, map: CityMap, seed_value: int) -> void:
	var ask := func(name: String, question: Callable, rarer := 1, least := 4) -> void:
		asking.ask("%s %d" % [name, seed_value], question.bind(map), rarer, least)
	var once := func(name: String, question: Callable) -> void:
		asking.ask("%s %d" % [name, seed_value], question.bind(map), 1000000, 1)

	once.call("the net", _net)
	ask.call("a street's tile", _containing)
	ask.call("streets around blocks", _around)
	ask.call("routes", _routes, 2)
	ask.call("cells", _cells)
	ask.call("walkable lanes", _walkable)
	ask.call("a lane", _lane)
	ask.call("the way beside", _way_beside)
	ask.call("busyness", _busy)
	ask.call("a corridor picked", _pick)
	once.call("the arterial", _arterial)
	ask.call("lanes of the cars", _lanes_of_the_cars)
	ask.call("movers", _movers_made)
	ask.call("the ground's record", _record, 2)
	once.call("chalk marks", _marks)
	ask.call("a chalk mark", _a_mark)
	once.call("the lights", _lights)
	ask.call("a light's turn", _light_ops)
	once.call("through roads", _through_roads)
	ask.call("a proposal", _proposal)
	ask.call("a list of moves", _list_of_moves, 2)
	ask.call("the road shared", _road, 1)
	ask.call("keeping off", _separation, 1)
	_fill_the_day(map, seed_value)
	once.call("through roads today", _through_roads)
	# Last, since a repaint changes the ground every other question above reads.
	once.call("chalk marks of later days", _marks_later)


# ------------------------------------------------------------------------------------------------ the street net ---

func _key(o: Answers, segment: StreetNetwork.Segment) -> void:
	var key := segment.key() if segment != null else _NOWHERE
	o.cell(Vector2i(key.x, key.y))
	o.whole(key.z)


func _keys(o: Answers, segments: Array) -> void:
	o.whole(segments.size())
	for segment: StreetNetwork.Segment in segments:
		_key(o, segment)


func _cell_rect(o: Answers, rect: Rect2i) -> void:
	o.cell(rect.position)
	o.cell(rect.size)


func _cell_list(o: Answers, tiles: Array) -> void:
	o.whole(tiles.size())
	for tile: Vector2i in tiles:
		o.cell(tile)


func _net(_i: Inputs, o: Answers, map: CityMap) -> void:
	var count := StreetNetwork.junction_count()
	o.cell(count)
	o.whole(StreetNetwork.node_total())
	var network := map.street_network()
	o.whole(network.segments().size())
	for segment: StreetNetwork.Segment in network.segments():
		_key(o, segment)
		o.cell(segment.a)
		o.cell(segment.b)
		o.yes(segment.horizontal)
		_cell_rect(o, segment.tile_rect())
		_cell_rect(o, segment.run_rect())
		_cell_rect(o, segment.mouth_rect(true))
		_cell_rect(o, segment.mouth_rect(false))
		o.cell(segment.other_end(segment.a))
		o.cell(segment.other_end(segment.b))
		o.cell(segment.other_end(segment.a + segment.b))
		o.whole(segment.section().width())
	for x in range(-1, count.x + 1):
		for y in range(-1, count.y + 1):
			var junction := Vector2i(x, y)
			o.yes(StreetNetwork.in_bounds(junction))
			o.whole(StreetNetwork.node_of(junction))
			_keys(o, network.at_junction(junction))
	for x in range(-1, Tuning.CITY_BLOCKS.x + 1):
		for y in range(-1, Tuning.CITY_BLOCKS.y + 1):
			for side in 4:
				_key(o, network.beside_block(Vector2i(x, y), side))


func _any_tile(i: Inputs, map: CityMap) -> Vector2i:
	var x := i.whole(-3, map.size_in_tiles().x + 2)
	return Vector2i(x, i.whole(-3, map.size_in_tiles().y + 2))


func _containing(i: Inputs, o: Answers, map: CityMap) -> void:
	_key(o, map.street_network().segment_containing(_any_tile(i, map)))


func _around(i: Inputs, o: Answers, map: CityMap) -> void:
	var at := i.cell(-2, 10)
	var size := i.cell(0, 4)
	_keys(o, map.street_network().around_blocks(Rect2i(at, size)))


func _routes(i: Inputs, o: Answers, map: CityMap) -> void:
	var network := map.street_network()
	var segments := network.segments()
	var from: StreetNetwork.Segment = segments[i.whole(0, segments.size() - 1)]
	var access: Array[StreetNetwork.Segment] = []
	for _one in i.whole(0, 4):
		access.append(segments[i.whole(0, segments.size() - 1)])
	var share := i.whole(0, 60)
	var closed := {}
	for segment: StreetNetwork.Segment in segments:
		if i.whole(0, 99) < share:
			closed[segment.key()] = true
	o.whole(network.route_count(from, access, closed, i.whole(0, 4)))


# ------------------------------------------------------------------------------------------------ the route cells ---

func _cells(i: Inputs, o: Answers, map: CityMap) -> void:
	var cells := RouteCells.new(map.lattice())
	if i.yes():
		var wide := i.whole(1, 200)
		cells = RouteCells.new(map.lattice(), Vector2i(wide, i.whole(1, 200)))
	o.cell(cells.count())
	for _one in 6:
		var x := i.whole(-300, 400)
		o.cell(cells.cell_of(Vector2i(x, i.whole(-300, 400))))
		var column := i.whole(-40, 60)
		var cell := Vector2i(column, i.whole(-40, 60))
		_cell_rect(o, cells.rect_of(cell))
		o.place(cells.middle_of(cell))


# ----------------------------------------------------------------------------------------------- the crowd's lanes ---

func _walkable(i: Inputs, o: Answers, map: CityMap) -> void:
	var vertical := i.yes()
	var index := i.whole(0, 12)
	var offsets := CrowdLanes.walkable_offsets(map, vertical, index, i.whole(-3, 220))
	o.whole(offsets.size())
	for offset in offsets:
		o.whole(offset)


func _lane(i: Inputs, o: Answers, map: CityMap) -> void:
	var vertical := i.yes()
	var street := map.lattice().streets(vertical)
	var index := i.whole(-2, 13)
	# A tile of a wide road that names no lane has no line, and is asked only as ground a precinct's walker is on.
	var named := street.sidewalk_lanes() + street.road_lanes()
	var offset: int = named[i.whole(0, named.size() - 1)]
	var every := street.every_lane()
	var any: int = every[i.whole(0, every.size() - 1)]
	var coordinate := i.between(-300.0, 8000.0)
	var lanes := street.sidewalk_lanes()
	if i.yes():
		coordinate = (CrowdLanes.lane_centre(street, index, lanes[0]) \
				+ CrowdLanes.lane_centre(street, index, lanes[1])) * 0.5
	o.whole(CrowdLanes.corridor_count(index))
	o.number(CrowdLanes.lane_centre(street, index, offset))
	o.number(CrowdLanes.walker_lane_centre(street, index, any, every))
	if offset in lanes:
		o.number(CrowdLanes.walker_lane_centre(street, index, offset, lanes))
	o.whole(CrowdLanes.corridor_at(street, coordinate))
	o.whole(CrowdLanes.nearest_sidewalk(street, index, coordinate))
	o.number(CrowdLanes.road_direction(street, offset))
	var way := i.whole(-1, 1)
	o.whole(CrowdLanes.road_lane(street, float(way)))
	o.whole(CrowdLanes.arterial_index(i.whole(0, 30)))


func _way_beside(i: Inputs, o: Answers, map: CityMap) -> void:
	o.place(CrowdLanes.way_beside(map, _any_tile(i, map)))


func _busy(i: Inputs, o: Answers, map: CityMap) -> void:
	var vertical := i.yes()
	var index := i.whole(-1, 12)
	o.number(CrowdLanes.busyness_for(map, vertical, index, i.yes()))


func _pick(i: Inputs, o: Answers, map: CityMap) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = i.bits()
	var vertical := i.yes()
	var low := i.whole(-1, 12)
	var span := Vector2i(low, i.whole(-1, 12))
	o.whole(CrowdLanes.pick_corridor_in_range(rng, map, vertical, span, i.yes()))
	o.number(rng.randf())


func _arterial(_i: Inputs, o: Answers, map: CityMap) -> void:
	o.place(CrowdLanes.arterial_pavement(map))


func _lanes_of_the_cars(i: Inputs, o: Answers, map: CityMap) -> void:
	var vertical := i.yes()
	var from := i.between(-500.0, 8000.0)
	var to := from + i.between(-100.0, 1500.0)
	var lanes := LaneRun.of_the_cars(map.lattice(), vertical, from, to)
	o.whole(lanes.size())
	for lane in lanes:
		o.yes(lane.is_vertical())
		o.whole(lane.corridor())
		o.whole(lane.offset())
		o.number(lane.direction())
	var corridor := i.whole(-1, 20)
	var offset := i.whole(0, 10)
	var direction: float = [-1.0, 1.0, 0.0, 0.5, -2.5][i.whole(0, 4)]
	o.whole(LaneMover.make_lane_key(i.yes(), corridor, offset, direction))
	var x := i.between(-4.0, 4.0)
	var moved := Vector2(x, i.between(-4.0, 4.0))
	o.yes(Navigator.makes_ground(moved, i.between(0.0, 8.0)))


# ------------------------------------------------------------------------------------------------ who may stand ---

func _mover(o: Answers, mover: Mover, layer: int) -> void:
	o.whole(mover.layers_blocked())
	o.number(mover.body_reach())
	o.yes(mover.is_blocked_by(layer))


func _movers_made(i: Inputs, o: Answers, _map: CityMap) -> void:
	var layers := i.whole(0, 1023)
	var reach := i.between(-5.0, 40.0)
	var small: float = [0.0, 0.000001, 0.00001, 0.0001, -0.000001][i.whole(0, 4)]
	var layer := 1 << i.whole(0, 9)
	_mover(o, Mover.new(layers, reach), layer)
	_mover(o, Mover.of(layers), layer)
	_mover(o, Mover.lattice(), layer)
	_mover(o, Mover.ground(), layer)
	_mover(o, Mover.on_foot(reach), layer)
	_mover(o, Mover.on_foot(small), layer)
	_mover(o, Mover.on_foot(), layer)
	_mover(o, Mover.put_down(), layer)
	_mover(o, Mover.vehicle(reach), layer)
	_mover(o, Mover.in_a_lane(i.yes(), layers), layer)


## A few tiles of the city's north-west, where its streets cross.
func _patch_near(i: Inputs) -> Array[Vector2i]:
	var at := i.cell(-2, 24)
	var size := i.cell(1, 3)
	var tiles: Array[Vector2i] = []
	for y in range(at.y, at.y + size.y):
		for x in range(at.x, at.x + size.x):
			tiles.append(Vector2i(x, y))
	return tiles


func _record(i: Inputs, o: Answers, map: CityMap) -> void:
	var layer := BlockedLayer.new()
	for _step in 30:
		var kind := i.whole(0, 9)
		if kind == 0:
			layer.lay_posts(_patch_near(i))
		elif kind == 1:
			var closed := {}
			for tile in _patch_near(i):
				closed[tile] = true
			layer.replace_closed_tiles(closed)
		elif kind == 2:
			layer.release(i.whole(1, 5))
		elif kind == 3:
			if i.whole(0, 3) == 0:
				layer.clear_bodies()
		elif kind == 4:
			var owner := i.whole(1, 5)
			var none: Array[Vector2i] = []
			layer.obstruct(owner, none, ShutLanes.under(map.lattice(), none))
		else:
			var owner := i.whole(1, 5)
			var tiles := _patch_near(i)
			layer.obstruct(owner, tiles, ShutLanes.under(map.lattice(), tiles), i.whole(0, 3) == 0)
		o.whole(layer.body_ground_changes())
		for _one in 4:
			var x := i.whole(-2, 27)
			var tile := Vector2i(x, i.whole(-2, 27))
			o.yes(layer.blocks(tile, i.whole(0, 1023)))
	var held := layer.todays_body_tiles()
	o.whole(held.size())
	for tile: Vector2i in held:
		o.cell(tile)
		o.whole(held[tile])
	var layers := i.whole(0, 1023)
	_cell_list(o, layer.tiles_of(layers).keys())
	var ground := PackedInt32Array()
	ground.resize(20 * 20)
	layer.lay_out(ground, 20, 20, i.whole(0, 1023), 7)
	for value in ground:
		o.yes(value != 0)


# ----------------------------------------------------------------------------------------------------- the marks ---

func _marks(_i: Inputs, o: Answers, map: CityMap) -> void:
	var marks := ChalkMarks.new(map)
	_cell_list(o, marks.tiles())
	for mouth in map.tiles_of_type(GameEnums.TileType.ALLEY):
		for tile in marks.tiles():
			if tile == mouth or (tile - mouth).length_squared() == 1:
				o.yes(marks.belongs_to(tile, mouth))


func _a_mark(i: Inputs, o: Answers, map: CityMap) -> void:
	var marks := ChalkMarks.new(map)
	var tiles := marks.tiles()
	var tile := _any_tile(i, map)
	if not tiles.is_empty() and i.yes():
		tile = tiles[i.whole(0, tiles.size() - 1)]
	o.yes(marks.may_stand_on(tile))
	var at := map.tile_to_world(tile)
	var x := i.between(-40.0, 40.0)
	var off := Vector2(x, i.between(-40.0, 40.0))
	var wide := i.between(0.0, 30.0)
	var picture := Rect2(at + off, Vector2(wide, i.between(0.0, 30.0)))
	o.yes(marks.is_hidden_by(picture))


## The marks of the ground as each day paints it, days 1 to 13 one on top of the other, as the old game makes them
## again after any tile changes. The new game has them from the city as laid, and is held to these.
func _marks_later(_i: Inputs, o: Answers, map: CityMap) -> void:
	var state := CityState.new()
	for day in range(1, 14):
		state.begin_day(map.plans_by_block(), day)
		map.repaint(state)
		_cell_list(o, ChalkMarks.new(map).tiles())
	var repainted := 0
	for block: Rect2i in map.courtyard_lots():
		for y in range(block.position.y, block.end.y):
			for x in range(block.position.x, block.end.x):
				if map.tile_at(Vector2i(x, y)) != GameEnums.TileType.COURTYARD:
					repainted += 1
	print("tiles of courtyard lots that are no courtyard on day 13: ", repainted)


# ----------------------------------------------------------------------------------------------------- the lights ---

func _lights(_i: Inputs, o: Answers, map: CityMap) -> void:
	var signals := TrafficSignals.new(map)
	var heads := signals.heads()
	o.whole(heads.size())
	for head in heads:
		o.cell(head.junction())
		o.place(head.heading())
		o.place(head.place())
	for x in range(-3, 15):
		for y in range(-3, 15):
			o.yes(signals.has_lights(Vector2i(x, y)))


func _light_ops(i: Inputs, o: Answers, map: CityMap) -> void:
	var signals := TrafficSignals.new(map)
	for _step in 20:
		var kind := i.whole(0, 9)
		if kind == 0:
			signals.use_power(i.yes())
		elif kind == 1:
			signals.restart_cycle()
		else:
			signals.advance(i.between(0.0, 25.0))
		var x := map.main_road_corridor()
		if i.whole(0, 5) == 0:
			x = i.whole(-1, 12)
		var junction := Vector2i(x, i.whole(-2, 13))
		var vertical := i.yes()
		o.yes(signals.is_powered())
		o.yes(signals.is_signalled(junction))
		o.yes(signals.main_arm_is_vertical(junction))
		o.yes(signals.green_for(junction, vertical))
		o.yes(signals.amber_for(junction, vertical))
		o.yes(signals.walk_is_open(junction))
		o.number(signals.seconds_until_green(junction, vertical))
		o.yes(GiveWay.is_red(signals, junction, vertical))


# ----------------------------------------------------------------------------------------------- the through roads ---

func _through_roads(_i: Inputs, o: Answers, map: CityMap) -> void:
	var boxes := map.lattice().block_of(map.size_in_tiles()) + Vector2i.ONE
	o.cell(boxes)
	for mover: Mover in [Mover.vehicle(), Mover.vehicle(10.0), Mover.lattice(), Mover.ground(), Mover.on_foot()]:
		var roads := ThroughRoads.over(map, mover)
		for y in range(-1, boxes.y + 1):
			for x in range(-1, boxes.x + 1):
				for toward: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					o.yes(roads.goes_on(Vector2i(x, y), toward))


## Shuts ground for the day: bodies, most of them on the carriageways, one in six of which gives way.
func _fill_the_day(map: CityMap, seed_value: int) -> void:
	var i := Inputs.new("the streets' day %d" % seed_value)
	for number in 400:
		var tile := _any_tile(i, map)
		var size := i.cell(1, 3)
		if i.yes():
			var street := map.lattice().up()
			tile.x = street.start_of(i.whole(0, 11)) + street.road_start() + i.whole(-1, 3)
		var tiles := map.rect_tiles(Rect2i(tile, size))
		map.obstruct_tiles(number + 1, tiles, i.whole(0, 5) == 0)
	for _one in 60:
		map.release_obstruction(i.whole(1, 400))


# ----------------------------------------------------------------------------------------------------- a proposal ---

func _place_near(i: Inputs) -> Vector2:
	var x := i.between(-300.0, 300.0)
	return Vector2(x, i.between(-300.0, 300.0))


func _small(i: Inputs) -> Vector2:
	var x := i.between(-6.0, 6.0)
	return Vector2(x, i.between(-6.0, 6.0))


func _facing(i: Inputs) -> Vector2:
	if i.yes():
		return _CARDINALS[i.whole(0, 3)]
	var x := i.between(-1.0, 1.0)
	return Vector2(x, i.between(-1.0, 1.0))


func _pose(o: Answers, move: MoveProposal) -> void:
	o.place(move.stands_at())
	o.place(move.steps_to())
	o.number(move.body_radius())
	o.places(move.body_places())
	o.yes(move.gives_way())
	o.yes(move.is_on_the_list())
	o.yes(move.is_walked_round())
	o.yes(move.has_parked())
	o.yes(move.is_mid_step())


func _proposal(i: Inputs, o: Answers, _map: CityMap) -> void:
	var move := MoveProposal.new(i.yes())
	for _step in 24:
		var kind := i.whole(0, 9)
		if kind == 0:
			move.propose(_place_near(i))
		elif kind == 1:
			var at := _place_near(i)
			move.propose_to(at, _place_near(i))
		elif kind == 2:
			o.place(move.commit())
		elif kind == 3:
			move.step_to(_place_near(i))
		elif kind == 4:
			move.use_body_radius(i.between(0.0, 40.0))
		elif kind == 5:
			var long := i.between(1.0, 130.0)
			var half := Vector2(long, i.between(1.0, 40.0))
			move.use_a_long_body(half, _facing(i))
		elif kind == 6:
			move.be_walked_round(i.yes())
		elif kind == 7:
			move.be_parked(i.yes())
		elif kind == 8:
			move.stand_on_the_list(i.yes())
		else:
			move.place(_place_near(i))
		_pose(o, move)


func _list_of_moves(i: Inputs, o: Answers, _map: CityMap) -> void:
	var list := ProposedMoves.new()
	# Every move that was ever joined, by the number of its joining.
	var joined: Array[MoveProposal] = []
	for _step in 30:
		var kind := i.whole(0, 9)
		if kind < 4 or joined.is_empty():
			var move := MoveProposal.new(i.yes())
			list.join(move, _place_near(i))
			joined.append(move)
		else:
			var move := joined[i.whole(0, joined.size() - 1)]
			if kind < 6:
				list.leave(move)
			elif kind == 6:
				move.step_to(_place_near(i))
			elif kind == 7:
				move.commit()
			else:
				move.use_body_radius(i.between(0.0, 40.0))
		o.whole(list.size())
		var probe := joined[i.whole(0, joined.size() - 1)]
		o.yes(list.has(probe))
		var all := list.all()
		for move in all:
			o.whole(joined.find(move))
			o.place(move.stands_at())
			o.place(move.steps_to())
		o.whole(list.keeping_their_course().size())
		for move in list.keeping_their_course():
			o.whole(joined.find(move))


# ----------------------------------------------------------------------------------------------- the road shared ---

func _a_way(i: Inputs) -> DrivenWay:
	var way := DrivenWay.new(VehicleFootprint.of(_VEHICLES[i.whole(0, _VEHICLES.size() - 1)]))
	var at := _place_near(i)
	var heading: Vector2 = _CARDINALS[i.whole(0, 3)]
	for _piece in i.whole(0, 4):
		var kind := i.whole(0, 3)
		if kind == 0:
			for _place in i.whole(1, 5):
				at += heading * 4.0
				way.passes(at, _facing(i))
		elif kind == 1:
			way.turns_onto(i.yes())
		else:
			var length := i.between(0.0, 250.0)
			way.goes_straight(at, heading, length)
			at += heading * length
	return way


func _a_car(i: Inputs) -> RoadShare.Car:
	var at := _place_near(i)
	var heading: Vector2 = _CARDINALS[i.whole(0, 3)] if i.whole(0, 4) != 0 else _facing(i)
	var long := i.between(20.0, 70.0)
	return RoadShare.Car.new(at, heading, Vector2(long, i.between(10.0, 30.0)))


func _way_asked(i: Inputs, o: Answers, way: DrivenWay) -> void:
	o.number(way.length())
	o.number(way.turns_after())
	o.yes(way.is_turning_onto(true))
	o.yes(way.is_turning_onto(false))
	o.whole(way.pieces().size())
	for piece in way.pieces():
		o.number(piece.begins_after())
		o.number(piece.length())
		o.place(piece.heading())
		o.place(piece.place(17.5))
	var at := _place_near(i)
	var wide := i.between(0.0, 200.0)
	o.whole(way.pieces_near(Rect2(at, Vector2(wide, i.between(0.0, 200.0)))).size())
	var her_at := _place_near(i)
	var her := HerGround.new(her_at)
	if i.yes():
		var pram := her_at + _small(i) * 5.0
		her = HerGround.new(her_at, pram, i.between(4.0, 14.0))
	var road := i.between(-20.0, 500.0)
	o.yes(way.touches(her, road))
	var middle := her_at + _small(i) * 8.0
	o.yes(way.touches(her, road, middle, middle + _small(i) * 4.0))
	var going := _small(i)
	o.yes(way.stays_clear_of(her, going, road))


func _road(i: Inputs, o: Answers, _map: CityMap) -> void:
	var share := RoadShare.new()
	var way := _a_way(i)
	var car := _a_car(i)
	_way_asked(i, o, way)
	for _step in 14:
		var kind := i.whole(0, 8)
		if kind == 0:
			car = _a_car(i)
			way = _a_way(i)
			share.asks(car, way)
		elif kind == 1:
			share.is_held(i.yes())
		elif kind == 2:
			share.takes(i.cell(0, 3))
		elif kind == 3:
			var box := i.cell(0, 3)
			share.clears(box, _CARDINALS[i.whole(0, 3)])
		elif kind == 4:
			var cars: Array[RoadShare.Car] = []
			for _one in i.whole(0, 5):
				cars.append(_a_car(i))
			var held := {}
			for _one in i.whole(0, 4):
				var box := i.cell(0, 3)
				held[box] = i.whole(1, 3)
			share.tell(cars, held)
		elif kind == 5:
			var sees := i.between(0.0, 600.0)
			o.number(share.room_along(_a_way(i), sees))
			o.number(share.room_along(way, sees))
		elif kind == 6:
			var at := _place_near(i)
			var heading: Vector2 = _CARDINALS[i.whole(0, 3)]
			var long := i.between(20.0, 70.0)
			var half := Vector2(long, i.between(10.0, 30.0))
			o.yes(share.is_clear_of_it(at, heading, half, i.between(0.0, 40.0)))
		elif kind == 7:
			var from := _place_near(i)
			o.yes(share.comes_over(from, _CARDINALS[i.whole(0, 3)]))
			o.number(car.overlap(from, _facing(i), Vector2(30.0, 14.0)))
		else:
			o.yes(share.is_asked())
			var box := i.cell(0, 3)
			var vertical := i.yes()
			o.yes(share.is_in_the_way_in(box, vertical, i.yes()))
			_cell_list(o, share.boxes_taken())
			var cleared := share.boxes_cleared()
			o.whole(cleared.size())
			for one: Vector2i in cleared:
				o.cell(one)
				o.place(cleared[one])


# -------------------------------------------------------------------------------------------- keeping off the rest ---

func _a_figure(i: Inputs) -> MoveProposal:
	var move := MoveProposal.new(false)
	if i.whole(0, 7) != 0:
		move.use_body_radius(i.between(1.0, 30.0))
	if i.whole(0, 5) == 0:
		var long := i.between(20.0, 100.0)
		move.use_a_long_body(Vector2(long, i.between(8.0, 30.0)), _CARDINALS[i.whole(0, 3)])
	move.be_walked_round(i.whole(0, 3) == 0)
	return move


func _separation(i: Inputs, o: Answers, _map: CityMap) -> void:
	var list := ProposedMoves.new()
	var pass_over := SeparationPass.new(list)
	var figures: Array[MoveProposal] = []
	var walker := MoveProposal.new(true)
	walker.use_body_radius(i.between(3.0, 12.0))
	list.join(walker, _place_near(i))
	for _one in i.whole(1, 7):
		var figure := _a_figure(i)
		list.join(figure, _place_near(i))
		figures.append(figure)
	for _tick in 16:
		for figure in figures:
			var kind := i.whole(0, 11)
			if kind < 6:
				figure.place(figure.stands_at() + _small(i))
			elif kind == 6:
				figure.place(_place_near(i))
			elif kind == 7:
				figure.be_parked(i.yes())
			elif kind == 8:
				figure.be_walked_round(i.yes())
			elif kind == 9:
				figure.use_body_radius(i.between(1.0, 30.0))
		if i.whole(0, 9) == 0:
			var figure := _a_figure(i)
			list.join(figure, _place_near(i))
			figures.append(figure)
		if i.whole(0, 9) == 0 and not figures.is_empty():
			var gone := i.whole(0, figures.size() - 1)
			list.leave(figures[gone])
			figures.remove_at(gone)
		pass_over.gather()
		o.yes(pass_over.has_any())
		o.yes(pass_over.has_keepers_for_cars())
		var at := _place_near(i)
		if not figures.is_empty() and i.whole(0, 2) != 0:
			at = figures[i.whole(0, figures.size() - 1)].stands_at() + _small(i) * 8.0
		var near := pass_over.walker_keepers_near(at)
		o.whole(near.size())
		for keeper in near:
			o.place(keeper.at)
			o.place(keeper.step)
		o.yes(pass_over.has_a_changed_one_near(at))
		var step := _small(i)
		var radius := i.between(3.0, 12.0)
		o.whole(pass_over.steps_before_a_touch(at, step, radius, i.whole(0, 40)))
		walker.place(at)
		walker.step_to(at + _small(i) * 4.0)
		o.yes(pass_over.touches_one_of(near, walker))
		o.place(pass_over.clear_of_the_keepers(walker, _facing(i)))
		o.place(pass_over.clear_along(walker, _CARDINALS[i.whole(0, 3)]))
		o.yes(pass_over.overlaps_one_standing(walker))
		var from := at - _small(i) * 30.0
		var forward: Vector2 = _CARDINALS[i.whole(0, 3)]
		var half_width := i.between(4.0, 40.0)
		var widest := i.between(4.0, 40.0)
		var reach := i.between(0.0, 500.0)
		var lead := i.between(0.0, 20.0)
		o.number(pass_over.edge_ahead(from, forward, half_width, widest, reach, lead, i.whole(0, 4) == 0))
		var long := i.between(10.0, 80.0)
		o.number(pass_over.room_ahead(from, forward, Vector2(long, i.between(5.0, 30.0))))
