extends RefCounted
## What a day changes in the city: the ground a dawn paints and shuts, the calm areas' edges, what a closed street
## answers, where a road is dug up, where the bodies of a barrier stand, and the flood over a closed street.
## `game/crates/facts/tests/old_game/days.rs` reads each city this writes and gives the same.
##
## One call is one city: everything it chooses is drawn from the question's inputs and written with the answers, so
## the other side reads and never draws.

const Asking := preload("../base/asking.gd")

## How many streets of a city are asked about.
const STREETS_ASKED := 16


func record(folder: String, is_large: bool) -> void:
	var asking := Asking.new(folder.path_join("days.answers"), 40 if is_large else 8)
	asking.ask("days", _a_city)
	asking.close()


func _a_city(i: Asking.Inputs, o: Asking.Answers) -> void:
	var seed_value := i.whole(1, 1000000)
	var day := i.whole(1, 14)
	var lattice := StreetLattice.new(CitySizes.of_the_game())
	var map := CityGenerator.generate(seed_value, lattice)
	o.whole(seed_value)
	o.whole(day)
	_write_the_city(map, o)
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	var laid := map.tile_types().duplicate()
	map.repaint(state)
	_dawn(map, laid, state, day, i, o)
	_edges(map, o)
	_streets(map, i, o)
	_holds(map, i, o)
	_pits_and_seals(map, i, o)
	_bodies(map, i, o)
	_gates(map, i, o)
	_day_streets(map, i, o)


func _rect(o: Asking.Answers, rect: Rect2i) -> void:
	o.cell(rect.position)
	o.cell(rect.size)


func _rects(o: Asking.Answers, rects: Array) -> void:
	o.whole(rects.size())
	for rect: Rect2i in rects:
		_rect(o, rect)


func _cells(o: Asking.Answers, cells: Array) -> void:
	o.whole(cells.size())
	for cell: Vector2i in cells:
		o.cell(cell)


func _key(o: Asking.Answers, key: Vector3i) -> void:
	o.cell(Vector2i(key.x, key.y))
	o.whole(key.z)


## The tiles: each row that differs from every row before it once, as a text of runs (two characters a run, the type
## and how many of it), then which of those rows each row is.
func _tile_rows(o: Asking.Answers, types: PackedByteArray, width: int) -> void:
	var rows: Array[String] = []
	var which: Array[int] = []
	for y in range(0, types.size() / width):
		var runs := ""
		var type := types[y * width]
		var length := 0
		for x in width:
			if types[y * width + x] != type:
				runs += String.chr(65 + type) + String.chr(33 + length)
				type = types[y * width + x]
				length = 0
			length += 1
		runs += String.chr(65 + type) + String.chr(33 + length)
		if not rows.has(runs):
			rows.append(runs)
		which.append(rows.find(runs))
	o.whole(rows.size())
	for row in rows:
		o.text(row)
	var text := ""
	for row in which:
		text += String.chr(33 + row)
	o.text(text)


func _write_the_city(map: CityMap, o: Asking.Answers) -> void:
	o.cell(map.size_in_tiles())
	_tile_rows(o, map.tile_types(), map.size_in_tiles().x)
	o.whole(map.main_road_corridor())
	o.cell(map.home_block_coordinate())
	_rect(o, map.home_tile_rect())
	o.whole(map.city_seed())
	var plans := map.plans_by_block()
	o.whole(plans.size())
	for block: Vector2i in plans:
		var plan: BlockPlan = plans[block]
		o.cell(block)
		o.whole(plan.step_count())
		for step in plan.steps_in_order():
			o.whole(step.becomes())
			o.whole(step.earliest_day())
			o.whole(step.needs())
		o.whole(plan.forced_open_day())
	var carved := map.blocks_with_layouts()
	o.whole(carved.size())
	for block: Vector2i in carved:
		var layout := map.layout_of(block)
		o.cell(block)
		_rect(o, layout.open_ground())
		_rect(o, layout.playground_rect())
		_rect(o, layout.square_rect())
		_rect(o, layout.alley_rect())
		_rects(o, layout.passage_rects())
		_rect(o, layout.monument_rect())
		o.whole(layout.monument())
	o.whole(map.zone_anchors().size())
	for anchor: Vector2i in map.zone_anchors():
		o.cell(anchor)
		_rect(o, map.zone_footprint(anchor))
	o.whole(map.precinct_stretches().size())
	for span in map.precinct_stretches():
		o.whole(span.x)
		o.whole(span.y)
		o.whole(span.z)
		o.whole(span.w)
	var absent: Dictionary = map.blocked_segments()
	o.whole(absent.size())
	for key: Vector3i in absent:
		_key(o, key)
	_rects(o, map.building_lots())
	_rects(o, map.front_yard_lots())
	_rects(o, map.alley_lots())
	_rects(o, map.square_lots())
	_rects(o, map.courtyard_lots())
	# A street tree is asked by where it stands, every other fixture by its foot.
	var standing: Array[Fixture] = []
	for kind: int in Fixture.Kind.values():
		for fixture in map.fixtures().of_kind(kind):
			if kind == Fixture.Kind.STREET_TREE or fixture.foot().has_area():
				standing.append(fixture)
	o.whole(standing.size())
	for fixture in standing:
		o.whole(fixture.kind())
		if fixture.kind() == Fixture.Kind.STREET_TREE:
			o.place(fixture.place())
		else:
			o.rect(fixture.foot())
	_cells(o, map.post_tiles().keys())


func _dawn(map: CityMap, laid: PackedByteArray, state: CityState, day: int, i: Asking.Inputs, o: Asking.Answers) -> void:
	var act := Tuning.act_for_day(day)
	var calm := map.calm_blocks_now().duplicate()
	var spent: Array[Vector2i] = []
	for block: Vector2i in calm:
		if i.bits() % 3 != 0:
			spent.append(block)
	var fenced := Vector2i(-1, -1)
	var fenced_act := 0
	if not calm.is_empty() and i.bits() % 4 == 0:
		fenced = calm[i.bits() % calm.size()]
		fenced_act = act if i.yes() else act - 1
	_cells(o, spent)
	o.cell(fenced)
	o.whole(fenced_act)
	o.whole(act)
	var lines: Array[String] = []
	var trace := RunTrace.new(func(kind: String, text: String) -> void: lines.append(kind + " " + text))
	map.set_spent_calm(spent)
	map.set_fenced_park_state(fenced, fenced_act, act)
	map.repaint(state, trace)
	o.whole(lines.size())
	for line in lines:
		o.text(line)
	# Today's ground as what differs from the city as laid: the tile's place in the grid, and its type.
	var today := map.tile_types()
	var changed: Array[Vector2i] = []
	for index in today.size():
		if today[index] != laid[index]:
			changed.append(Vector2i(index, today[index]))
	_cells(o, changed)
	_cells(o, map.calm_blocks_now())
	_rects(o, map.playground_rects())
	_cells(o, map.shut_calm())
	o.cell(map.fenced_park_block())
	o.whole(map.fenced_park_act())
	_cells(o, map.closed_tile_set().keys())
	o.text(map.calm_summary(state))
	var calm_tiles := map.calm_tiles()
	o.whole(calm_tiles.size())
	var sum_of_tiles := Vector2i.ZERO
	for tile in calm_tiles:
		sum_of_tiles += tile
	o.cell(sum_of_tiles)
	var home := map.world_to_tile(map.doorstep_world_position())
	var field := map.walk_field(home)
	var width := map.size_in_tiles().x
	for y in map.size_in_tiles().y:
		var sum := 0
		var reached := 0
		for x in width:
			var distance := field[y * width + x]
			sum += distance
			reached += 1 if distance >= 0 else 0
		o.cell(Vector2i(sum, reached))
	var areas := ClosurePlanner.calm_areas(map)
	o.whole(areas.size())
	for area in areas:
		o.cell(area.block)
		_rect(o, area.rect)
		o.whole(area.access.size())
		for segment in area.access:
			_key(o, segment.key())


func _edges(map: CityMap, o: Asking.Answers) -> void:
	var blocks := map.calm_blocks_now()
	o.whole(blocks.size())
	for block: Vector2i in blocks:
		o.cell(block)
		var edge := map.calm_edge(block)
		_cells(o, edge.cells())
		_cells(o, edge.frontage())
		o.whole(edge.streets().size())
		for key in edge.streets():
			_key(o, key)
		_cells(o, edge.junctions())
		o.whole(edge.ways_in().size())
		for way in edge.ways_in():
			for out: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var openings := way.openings_on(out)
				o.whole(openings.size())
				for opening in openings:
					_rect(o, opening.strip())
					o.yes(opening.start_turns_a_corner())
					o.yes(opening.end_turns_a_corner())
		# Where a route ends, for each junction of the city that has an end cell.
		for y in 12:
			for x in 12:
				var ends := edge.end_cells_at(Vector2i(x, y))
				if not ends.is_empty():
					o.cell(Vector2i(x, y))
					_cells(o, ends)
		o.cell(Vector2i(-1, -1))
		for cell in edge.cells():
			o.cell(edge.tile_inside_from(cell))
		for fence in ParkClosure.fence(map, block):
			o.yes(true)
			_closure(map, fence, o)
			o.places(PackedVector2Array(fence.rail_ends()))
		o.yes(false)


func _closure(map: CityMap, closure: RoadClosure, o: Asking.Answers) -> void:
	o.text(closure.summary_words())
	o.yes(closure.barrier_runs_across())
	o.whole(closure.tiles(map).size())
	for mouth in closure.mouth_rects():
		_rect(o, mouth)
	o.places(PackedVector2Array(closure.mouth_centres(map)))
	o.place(closure.cause_centre(map))
	o.number(closure.barrier_width())
	o.places(PackedVector2Array(closure.posts(map)))


func _streets(map: CityMap, i: Asking.Inputs, o: Asking.Answers) -> void:
	var all := map.street_segments()
	var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), map.lattice())
	var bodies: Array[EventDef] = []
	for row in rows.all():
		if row.body().obstructs_within() > 0.0 or row.body().loops_as() != &"":
			bodies.append(row)
	var closures: Array[RoadClosure] = []
	var dug_up: Array[RoadDugUp] = []
	o.whole(STREETS_ASKED)
	for n in STREETS_ASKED:
		var index := i.bits() % all.size()
		var segment := all[index]
		var closure := RoadClosure.new(RoadClosure.Kind.ROADWORKS, segment)
		_key(o, segment.key())
		_closure(map, closure, o)
		o.yes(RoadClosure.takes_a_crane(map, segment))
		var middle := closure.cause_centre(map)
		var doors: Array[float] = []
		for d in i.whole(0, 3):
			doors.append(middle.x + float(i.whole(-200, 200)))
		o.whole(doors.size())
		for door in doors:
			o.number(door)
		var road := RoadDugUp.in_the_street(closure, map, doors)
		o.yes(road != null)
		if road != null:
			o.place(road.middle())
			_cells(o, road.tiles())
		var world := map.tile_rect_to_world(segment.tile_rect())
		o.places(PackedVector2Array(StreetSpread.by_bands(world, segment.horizontal, segment.section())))
		for k in 3:
			var row := bodies[i.bits() % bodies.size()]
			o.text(row.id())
			o.places(PackedVector2Array(StreetSpread.of_a_row(world, segment.horizontal, row.body())))
		if n < 5:
			closures.append(closure)
			if road != null:
				dug_up.append(road)
	map.close_streets(closures, dug_up)
	_cells(o, map.closed_tile_set().keys())
	var closed := {}
	for closure in closures:
		closed[closure.street_key()] = true
	var blocked := map.blocked_segments(closed)
	o.whole(blocked.size())
	for key: Vector3i in blocked:
		_key(o, key)


## How many holds, bodies and places are asked about in a city.
const HOLDS := 14
const TILES_ASKED := 40
const BODIES := 12

const _WHYS: Array[HeldStreets.Why] = [HeldStreets.Why.CLOSURE, HeldStreets.Why.WALL, HeldStreets.Why.DOOR,
	HeldStreets.Why.HOME, HeldStreets.Why.SEAL, HeldStreets.Why.NOISE]


## A tile of the map, of one of `segments` two times in three, so that a held street is often asked.
func _a_tile(map: CityMap, i: Asking.Inputs, segments: Array) -> Vector2i:
	var size := map.size_in_tiles()
	if segments.is_empty() or i.bits() % 3 == 0:
		return Vector2i(i.whole(0, size.x - 1), i.whole(0, size.y - 1))
	var segment: StreetNetwork.Segment = segments[i.bits() % segments.size()]
	var rect := segment.tile_rect()
	return rect.position + Vector2i(i.whole(0, rect.size.x - 1), i.whole(0, rect.size.y - 1))


func _holds(map: CityMap, i: Asking.Inputs, o: Asking.Answers) -> void:
	var all := map.street_segments()
	var version := map.day_record_version()
	map.clear_day_holds()
	var held: Array[StreetNetwork.Segment] = []
	o.whole(HOLDS)
	for n in HOLDS:
		var segment: StreetNetwork.Segment = held[i.bits() % held.size()] \
				if not held.is_empty() and i.bits() % 3 == 0 else all[i.bits() % all.size()]
		var why := i.bits() % _WHYS.size()
		_key(o, segment.key())
		o.whole(why)
		map.hold_segment(segment.key(), _WHYS[why])
		held.append(segment)
		var holds := map.held_streets()
		var keys := holds.keys()
		o.whole(holds.size())
		for key: Vector3i in keys:
			_key(o, key)
		var asked: Vector3i = held[i.bits() % held.size()].key() if i.yes() else all[i.bits() % all.size()].key()
		_key(o, asked)
		o.yes(holds.has(asked))
		for reason in _WHYS:
			o.yes(holds.is_for(asked, reason))
		o.yes(holds.has_a_body_across(asked))
		o.yes(holds.is_shut_by_noise(asked))
		o.yes(holds.is_crossable(asked))
	for n in TILES_ASKED:
		var tile := _a_tile(map, i, held)
		o.cell(tile)
		o.yes(map.is_held_at(tile))
		o.yes(map.is_barred_at(tile))
	var walled: Array[Rect2i] = []
	for n in i.whole(0, 3):
		walled.append(Rect2i(_a_tile(map, i, held), Vector2i(i.whole(1, 5), i.whole(1, 8))))
	_rects(o, walled)
	for n in TILES_ASKED:
		var tile := _a_tile(map, i, held)
		if not walled.is_empty() and i.yes():
			var rect: Rect2i = walled[i.bits() % walled.size()]
			tile = rect.position + Vector2i(i.whole(-1, rect.size.x), i.whole(-1, rect.size.y))
		o.cell(tile)
		o.yes(map.is_in_walled_alley(tile, walled))
	o.whole(map.day_record_version() - version)


func _some_tiles(map: CityMap, i: Asking.Inputs, o: Asking.Answers, most: int) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	for n in i.whole(0, most):
		tiles.append(_a_tile(map, i, map.street_segments()))
	_cells(o, tiles)
	return tiles


func _pits_and_seals(map: CityMap, i: Asking.Inputs, o: Asking.Answers) -> void:
	var version := map.day_record_version()
	o.whole(6)
	for n in 6:
		var closure_pits := _some_tiles(map, i, o, 4)
		var seal_pits := _some_tiles(map, i, o, 4)
		map.set_closure_tree_pits(closure_pits)
		map.set_seal_tree_pits(seal_pits)
		var asked: Array[Vector2i] = closure_pits + seal_pits
		asked.append(_a_tile(map, i, []))
		_cells(o, asked)
		for tile in asked:
			o.yes(map.is_tree_pit_emptied(tile))
		var clear := i.bits() % 4 == 0
		o.yes(clear)
		if clear:
			map.clear_day_soft_seals()
		for tile in _some_tiles(map, i, o, 4):
			map.seal_soft_tile(tile)
		_cells(o, map.soft_sealed_tiles().keys())
	o.whole(map.day_record_version() - version)


## The bodies of the day stood and released, with what the layer of the blocked ground answers after each.
func _bodies(map: CityMap, i: Asking.Inputs, o: Asking.Answers) -> void:
	var lattice := map.lattice()
	map.clear_day_obstructions()
	var version := map.obstruction_version()
	o.whole(BODIES)
	for n in BODIES:
		var owner := i.whole(0, 4)
		var what := i.bits() % 8
		o.whole(owner)
		o.whole(what)
		if what == 0:
			map.release_obstruction(owner)
		elif what == 1 and i.yes():
			map.clear_day_obstructions()
			o.yes(true)
		else:
			if what == 1:
				o.yes(false)
			var corner := _a_tile(map, i, map.street_segments())
			var tiles: Array[Vector2i] = []
			var wide := i.whole(0, 3)
			var deep := i.whole(1, 3)
			for y in deep:
				for x in wide:
					tiles.append(corner + Vector2i(x, y))
			_cells(o, tiles)
			var gives_way := i.yes()
			var with_lanes := i.bits() % 3 == 0
			o.yes(gives_way)
			o.yes(with_lanes)
			if with_lanes:
				var shut := _some_tiles(map, i, o, 4)
				map.obstruct_body(owner, tiles, ShutLanes.under(lattice, shut))
			else:
				map.obstruct_tiles(owner, tiles, gives_way)
		var bodies := map.obstructed_tiles()
		o.whole(bodies.size())
		for tile: Vector2i in bodies:
			o.cell(tile)
			o.whole(bodies[tile])
		o.yes(map.has_solid_bodies())
		o.whole(map.obstruction_version() - version)
		for k in 6:
			var tile: Vector2i = _a_tile(map, i, []) if bodies.is_empty() or i.bits() % 4 == 0 \
					else bodies.keys()[i.bits() % bodies.size()]
			var layers := i.whole(0, 1023)
			o.cell(tile)
			o.whole(layers)
			o.yes(map._blocked.blocks(tile, layers))


## The gates and the plan of the regions, told what a day would tell them.
func _gates(map: CityMap, i: Asking.Inputs, o: Asking.Answers) -> void:
	var all := map.street_segments()
	var plan := RegionPlan.new()
	o.whole(20)
	for n in 20:
		var what := i.bits() % 6
		o.whole(what)
		if what < 2:
			var segment := all[i.bits() % all.size()]
			_key(o, segment.key())
			if what == 0:
				plan.add_wall(segment)
			else:
				plan.add_door(segment)
		elif what == 2:
			var rect := Rect2i(_a_tile(map, i, []), Vector2i(i.whole(1, 2), i.whole(1, 8)))
			_rect(o, rect)
			plan.add_walled_alley(rect)
		elif what == 3:
			var places: Array[Vector2] = []
			for k in i.whole(0, 3):
				places.append(map.tile_to_world(_a_tile(map, i, [])))
			o.places(PackedVector2Array(places))
			plan.take_down_lights(places)
		else:
			var at := map.tile_to_world(_a_tile(map, i, []))
			var holds_cars := i.yes()
			o.place(at)
			o.yes(holds_cars)
			plan.add_gate(GateState.new(at, holds_cars))
	o.whole(plan.wall_segments().size())
	for segment in plan.wall_segments():
		_key(o, segment.key())
	o.whole(plan.door_segments().size())
	for segment in plan.door_segments():
		_key(o, segment.key())
	_rects(o, plan.walled_alleys())
	o.places(PackedVector2Array(plan.lights_taken_down()))
	var gates := plan.gate_states()
	o.whole(gates.size())
	for gate in gates:
		o.place(gate.ground_point())
		o.yes(gate.holds_cars())
		o.yes(gate.is_boom_up())
		o.whole(8)
		for k in 8:
			var what := i.bits() % 4
			o.whole(what)
			if what == 0:
				var up := i.yes()
				o.yes(up)
				gate.set_boom_up(up)
			elif what == 1:
				gate.release_hold()
			else:
				var seconds := float(i.whole(1, 100000)) / 60000.0
				o.number(seconds)
				gate.hold_for(seconds)
			o.yes(gate.is_boom_up())
			o.number(gate.held_for())


## The table of the kinds of closure, the closures in words, the streets a fire may be on, the walk of an escape and
## the ground the bodies of the regions cover for a thing coming from out of sight.
func _day_streets(map: CityMap, i: Asking.Inputs, o: Asking.Answers) -> void:
	var all := map.street_segments()
	for kind: int in RoadClosure.Kind.values():
		var row: Dictionary = RoadClosure.KINDS.get(kind, {})
		o.yes(not row.is_empty())
		if not row.is_empty():
			o.text(RoadClosure.display_name(kind))
			o.whole(row["first_day"])
			o.number(row["weight"])
			o.yes(RoadClosure.offered_by_street(kind))
			o.yes(RoadClosure.a_crane_may_take(kind))
	for day in range(1, 15):
		var kinds := RoadClosure.kinds_on(day)
		o.whole(kinds.size())
		for kind in kinds:
			o.whole(kind)
	var streets := DayStreets.new()
	var closures: Array[RoadClosure] = []
	var count_1 := i.whole(0, 4)
	o.whole(count_1)
	for n in count_1:
		var segment := all[i.bits() % all.size()]
		var kind: int = i.bits() % 5
		if i.bits() % 8 == 0:
			kind = RoadClosure.Kind.CRANE
		_key(o, segment.key())
		o.whole(kind)
		closures.append(RoadClosure.new(kind, segment))
	var fires := FireStreets.new()
	for held: Dictionary in [fires._burn, fires._open]:
		var count_2 := i.whole(0, 4)
		o.whole(count_2)
		for n in count_2:
			var key := all[i.bits() % all.size()].key()
			_key(o, key)
			held[key] = true
	streets.begin_day(null, null, closures, null, fires)
	o.text(streets.closure_summary())
	o.text(fires.summary_words())
	o.yes(fires.is_empty())
	for n in 12:
		var key := all[i.bits() % all.size()].key()
		_key(o, key)
		o.yes(fires.may_burn_on(key))
		o.yes(fires.keeps_open(key))
	_escape_walk(map, i, o)
	_siting(map, i, o)


func _escape_walk(map: CityMap, i: Asking.Inputs, o: Asking.Answers) -> void:
	var all := map.street_segments()
	var cells := map.route_cells()
	var open_cells := {}
	var ground: Array[Rect2i] = []
	for n in i.whole(1, 60):
		var tile := _a_tile(map, i, all.slice(0, 8))
		var cell := cells.cell_of(tile)
		if not open_cells.has(cell):
			open_cells[cell] = true
			ground.append(cells.rect_of(cell))
	_rects(o, ground)
	o.whole(24)
	for n in 24:
		var segment := all[i.bits() % (8 if i.bits() % 3 != 0 else all.size())]
		var rect := segment.tile_rect()
		var along := -1
		if i.yes():
			along = i.whole(rect.position.x, rect.end.x - 1) if segment.horizontal \
					else i.whole(rect.position.y, rect.end.y - 1)
		_key(o, segment.key())
		o.whole(along)
		o.yes(SealPlanner.runs_through(segment, cells, open_cells, along))


func _siting(map: CityMap, i: Asking.Inputs, o: Asking.Answers) -> void:
	var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), map.lattice())
	var solid: Array[EventDef] = []
	for row in rows.all():
		if row.body().obstructs_within() > 0.0:
			solid.append(row)
	var all := map.street_segments()
	var walled: Array[Rect2i] = []
	for n in i.whole(0, 2):
		walled.append(Rect2i(_a_tile(map, i, []), Vector2i(2, i.whole(1, 8))))
	_rects(o, walled)
	var plan := RegionPlan.new()
	for rect in walled:
		plan.add_walled_alley(rect)
	for wall in 2:
		var count_3 := i.whole(0, 4)
		o.whole(count_3)
		for n in count_3:
			var row := solid[i.bits() % solid.size()]
			var segment := all[i.bits() % all.size()]
			var rect := map.tile_rect_to_world(segment.tile_rect())
			var at := rect.position + Vector2(i.whole(0, int(rect.size.x)), i.whole(0, int(rect.size.y)))
			o.text(row.id())
			o.place(at)
			if wall == 0:
				plan.add_wall_plan(EventPlan.new(row, at))
			else:
				plan.add_door_plan(EventPlan.new(row, at))
	var streets := DayStreets.new()
	streets.begin_day(null, plan, [], null, null)
	var region := streets.siting_region().laid_on(map)
	_rects(o, region.walled_alleys)
	o.places(region.centres)
	o.whole(region.radii.size())
	for radius in region.radii:
		o.number(radius)
