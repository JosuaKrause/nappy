extends RefCounted
## What a day changes in the city: the ground a dawn paints and shuts, the calm areas' edges, what a closed street
## answers, where a road is dug up, where the bodies of a barrier stand, and the flood over a closed street.
## `game/crates/facts/tests/days_of_the_old_game` reads each city this writes and gives the same.
##
## One call is one city: everything it chooses is drawn from the question's inputs and written with the answers, so
## the other side reads and never draws.

const Asking := preload("../base/asking.gd")

## How many streets of a city are asked about.
const STREETS_ASKED := 16


func ask_all(asking: Asking) -> void:
	asking.ask("days", _a_city)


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
