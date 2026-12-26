extends RefCounted
## What the old game answers of the blocks and their run through the days, the parks, their playgrounds and furniture, the
## tutorial's ground and the fixtures, over cities it generates and parks drawn here.
##
## A file is a row of cases. A case starts with `= name`; its lines with `> ` are what is asked, the others what the
## old game answered. A number with a point is its bytes in hex, never decimals.

const Lattices := preload("res://tests/lattices.gd")
const PARK_STYLES: Array[ParkLayout.Style] = [ParkLayout.Style.SWINGING, ParkLayout.Style.STRAIGHT]
const BENCH := &"bench"

var _rng := RandomNumberGenerator.new()
## How many places of each kind are asked about, and how many parks of each city: fewer in the small set.
var _probes := 24
var _parks_a_city := 1000


class Lines extends RefCounted:
	var _file: FileAccess

	func _init(path: String) -> void:
		_file = FileAccess.open(path, FileAccess.WRITE)

	func put(line: String) -> void:
		_file.store_line(line)

	func close() -> void:
		_file.close()


class Trace extends RunTrace:
	var lines: Array[String] = []

	func note(kind: String, text: String) -> void:
		lines.append("trace %s %s" % [kind, text])


func record(folder: String, is_large: bool) -> void:
	var seeds := 20 if is_large else 1
	var invented := 200 if is_large else 2
	_probes = 24 if is_large else 6
	_parks_a_city = 1000 if is_large else 3
	_rng.seed = 4242
	var parks := Lines.new(folder.path_join("parks.answers"))
	var blocks := Lines.new(folder.path_join("blocks.answers"))
	var tutorial := Lines.new(folder.path_join("tutorial.answers"))
	var fixtures := Lines.new(folder.path_join("fixtures.answers"))
	var lattices: Array[StreetLattice] = [Lattices.game(), Lattices.the_players_streets()]
	for which in lattices.size():
		var lattice := lattices[which]
		var count := seeds if which == 0 else maxi(1, seeds / 5)
		for index in count:
			var city_seed := 1 + index * 7919 + which * 101
			var map := CityGenerator.generate(city_seed, lattice)
			_ask_parks_of(parks, map)
			_ask_blocks_of(blocks, map)
			_ask_tutorial(tutorial, lattice, map.main_road_corridor(), city_seed, map.home_block_coordinate())
			_ask_fixtures_of(fixtures, map)
	_ask_invented_parks(parks, invented)
	for index in invented:
		_ask_tutorial(tutorial, Lattices.game(), _rng.randi_range(0, 11), _rng.randi(), Vector2i(_rng.randi_range(2, 8),
				_rng.randi_range(2, 8)))
	# Last, so that its draws move no other file.
	for lattice in lattices:
		_ask_invented_fixtures(fixtures, lattice)
	parks.close()
	blocks.close()
	tutorial.close()
	fixtures.close()


# ------------------------------------------------------------------------------- the writing ---

static func _h(value: float) -> String:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_double(0, value)
	return bytes.hex_encode()


static func _v(value: Vector2) -> String:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_float(0, value.x)
	bytes.encode_float(4, value.y)
	return bytes.hex_encode()


static func _r(value: Rect2) -> String:
	return _v(value.position) + " " + _v(value.size)


static func _c(value: Vector2i) -> String:
	return "%d,%d" % [value.x, value.y]


static func _cr(value: Rect2i) -> String:
	return _c(value.position) + "," + _c(value.size)


static func _s(value: StringName) -> String:
	return "-" if value == &"" else String(value)


static func _list(items: Array) -> String:
	var found := PackedStringArray()
	for item: Variant in items:
		found.append(str(item))
	return "-" if found.is_empty() else " ".join(found)


static func _lattice_line(lattice: StreetLattice) -> String:
	var sizes := lattice.sizes()
	var parts: Array = [sizes.block().x, sizes.block().y, sizes.tile().x, sizes.tile().y]
	for vertical: bool in [true, false]:
		var street := sizes.streets(vertical)
		parts.append_array([street.sidewalk_px(), street.road_px(), street.sidewalk_tiles(), street.road_tiles()])
	parts.append_array([sizes.house_rows(), sizes.archways(), sizes.roof_reach()])
	return "> lattice " + _list(parts)


func _point_in(ground: Rect2) -> Vector2:
	return Vector2(_rng.randf_range(ground.position.x, ground.end.x), _rng.randf_range(ground.position.y, ground.end.y))


func _rect_in(ground: Rect2, most: float) -> Rect2:
	var at := _point_in(ground)
	return Rect2(at, Vector2(_rng.randf_range(1.0, most), _rng.randf_range(1.0, most)))


# ----------------------------------------------------------------------------------- blocks ---

func _ask_blocks_of(out: Lines, map: CityMap) -> void:
	out.put("= blocks")
	var plans := {}
	var keys: Array[Vector2i] = []
	for block: Vector2i in map.plans_by_block():
		var plan: BlockPlan = map.plans_by_block()[block]
		plans[block] = plan
		keys.append(block)
		var steps: Array = []
		for index in plan.step_count():
			var step := plan.step_at(index)
			steps.append("%d:%d:%d" % [step.becomes(), step.earliest_day(), step.needs()])
		out.put("> plan %s %d %s" % [_c(block), plan.forced_open_day(), _list(steps)])
	var state := CityState.new()
	var trace := Trace.new()
	state.use_trace(trace)
	for day in range(1, 15):
		out.put("> begin %d" % day)
		state.begin_day(plans, day)
		_tell_state(out, state, plans, keys, trace)
		for turn in (2 if _probes < 24 else 6):
			var block := keys[_rng.randi_range(0, keys.size() - 1)]
			var cause := _rng.randi_range(0, 3) as GameEnums.BlockCause
			match _rng.randi_range(0, 2):
				0:
					out.put("> cause %s %d %d" % [_c(block), cause, day])
					out.put("told %d" % int(state.apply_cause(plans, block, cause, day)))
				1:
					var purpose := state.next_purpose(plans, block)
					if purpose < 0 or _rng.randf() < 0.3:
						purpose = _rng.randi_range(0, 11)
					out.put("> advance %s %d %d %d" % [_c(block), purpose, cause, day])
					out.put("told %d" % int(state.advance_now(plans, block, day, purpose as GameEnums.BlockPurpose, cause)))
				2:
					var open: Array[Vector2i] = []
					for key in keys:
						if state.is_forced_open(key):
							open.append(key)
					if not open.is_empty() and _rng.randf() < 0.7:
						block = open[0]
					out.put("> take %s %d" % [_c(block), day])
					out.put("told %d" % int(state.take(plans, block, day)))
			_tell_state(out, state, plans, keys, trace)
	var text := JSON.stringify(state.snapshot())
	out.put("data " + text)
	var back := CityState.new()
	back.restore(JSON.parse_string(text) as Dictionary)
	out.put("> restore " + text)
	_tell_state(out, back, plans, keys, Trace.new())
	out.put("> reset")
	back.reset()
	_tell_state(out, back, plans, keys, Trace.new())


func _tell_state(out: Lines, state: CityState, plans: Dictionary, keys: Array[Vector2i], trace: Trace) -> void:
	for line in trace.lines:
		out.put(line)
	trace.lines.clear()
	var purposes: Array = []
	for block in keys:
		purposes.append("%d.%d.%d" % [state.purpose_of(plans, block), state.next_purpose(plans, block),
				int(state.is_forced_open(block))])
	out.put("purposes " + _list(purposes))
	var calm: Array = []
	for block in state.calm_blocks(plans):
		calm.append(_c(block))
	out.put("calm " + _list(calm))


# --------------------------------------------------------------------------------- tutorial ---

func _ask_tutorial(out: Lines, lattice: StreetLattice, main_road: int, city_seed: int, home: Vector2i) -> void:
	out.put("= tutorial")
	out.put(_lattice_line(lattice))
	out.put("> for %d %d %s" % [main_road, city_seed, _c(home)])
	var ground := TutorialGround.for_city(main_road, city_seed, home, lattice)
	for walk in ground.walks():
		out.put("junctions " + _list(walk.junctions().map(func(at: Vector2i) -> String: return _c(at))))
		out.put("lessons " + _list(walk.lesson_street_keys().map(func(k: Vector3i) -> String: return "%d,%d,%d" % [k.x, k.y, k.z])))
		var street := walk.park_street_key()
		out.put("park %s %d,%d,%d %s %d" % [_c(walk.park_block()), street.x, street.y, street.z,
				_c(walk.park_street_far_junction()), int(walk.walked_before() != null)])
	out.put("parks " + _list(ground.park_blocks().map(func(at: Vector2i) -> String: return _c(at))))
	out.put("plain " + _list(ground.plain_blocks().map(func(at: Vector2i) -> String: return _c(at))))
	out.put("marked " + _list(ground.marked_streets().map(func(k: Vector3i) -> String: return "%d,%d,%d" % [k.x, k.y, k.z])))
	out.put("paving " + _list(ground.paving_kept_off().map(func(r: Rect2i) -> String: return _cr(r))))
	var claims := ""
	var marks := ""
	for y in range(-1, 12):
		for x in range(-1, 12):
			claims += str(int(ground.claims(Vector2i(x, y))))
			for z in 2:
				marks += str(int(ground.marks(Vector3i(x, y, z))))
	out.put("claims " + claims)
	out.put("marks " + marks)


# ------------------------------------------------------------------------------------ parks ---

func _ask_parks_of(out: Lines, map: CityMap) -> void:
	var asked := 0
	for block: Vector2i in map.blocks_with_layouts():
		var layout := map.layout_of(block)
		if not layout.has_open_ground() or asked == _parks_a_city:
			continue
		asked += 1
		var number := hash("park_layout:%d:%d:%d" % [map.city_seed(), block.x, block.y])
		var open := layout.open_ground()
		var size := map.lattice().block_size()
		var furniture_number := hash("park_furniture:%d:%d:%d" % [map.city_seed(), block.x, block.y])
		var lots := float(open.get_area()) / float(size.x * size.y)
		_ask_park(out, map.lattice(), open, number, [] as Array[ParkLayout.Entrance], ParkLayout.Style.SWINGING,
				layout.playground_rect(), map._middle_of_the_park(block), furniture_number, lots,
				layout.has_playground())


func _ask_invented_parks(out: Lines, count: int) -> void:
	var lattice := Lattices.game()
	var middles: Array[StringName] = [&"fountain", &"statue", &"round_bed", &""]
	for index in count:
		var open := Rect2i(_rng.randi_range(0, 60), _rng.randi_range(0, 60), _rng.randi_range(3, 30), _rng.randi_range(3, 30))
		var ways: Array[ParkLayout.Entrance] = []
		var ground := lattice.grid().rect_of(open)
		if _rng.randf() < 0.7:
			for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if _rng.randf() < 0.5:
					var at := INF
					if _rng.randf() < 0.5:
						var from := ground.position.x if side.x == 0 else ground.position.y
						var to := ground.end.x if side.x == 0 else ground.end.y
						at = _rng.randf_range(from, to)
					ways.append(ParkLayout.Entrance.new(side, at))
		var lies := Rect2i()
		if _rng.randf() < 0.2:
			lies = Rect2i(open.position + Vector2i.ONE, Vector2i(_rng.randi_range(3, 8), _rng.randi_range(3, 6)))
		_ask_park(out, lattice, open, _rng.randi(), ways, PARK_STYLES[_rng.randi_range(0, 1)], lies,
				middles[_rng.randi_range(0, 3)], _rng.randi(), _rng.randf_range(0.2, 4.0), _rng.randf() < 0.7)


func _ask_park(out: Lines, lattice: StreetLattice, open: Rect2i, number: int, ways_in: Array[ParkLayout.Entrance],
		style: ParkLayout.Style, lies: Rect2i, middle: StringName, furniture_number: int, lots: float,
		with_playground: bool) -> void:
	out.put("= park")
	out.put(_lattice_line(lattice))
	out.put("> ground %s %d %d %s %s" % [_cr(open), number, style, _cr(lies), _s(middle)])
	for way in ways_in:
		out.put("> way_in %s %s" % [_c(way.side()), _h(way.at())])
	out.put("> furniture %d %s %d" % [furniture_number, _h(lots), int(with_playground)])
	var park := ParkLayout.new(lattice.grid(), open, number, ways_in, style, lies, middle)
	var around := park.lawn().grow(40.0)
	var probe_rects: Array[Rect2] = []
	var probe_points: Array[Vector2] = []
	var probe_walks: Array[PackedVector2Array] = []
	var probe_figures: Array[PackedVector2Array] = []
	var probe_reaches: Array = []
	for _i in _probes:
		probe_rects.append(_rect_in(around, 64.0))
		probe_points.append(_point_in(around))
		probe_figures.append(PackedVector2Array([_point_in(around), Vector2(_rng.randf_range(10.0, 40.0),
				_rng.randf_range(20.0, 64.0))]))
		probe_reaches.append([_point_in(around), [0.0, 8.0, 14.0, 22.0][_rng.randi_range(0, 3)]])
	for _i in _probes / 2:
		probe_walks.append(PackedVector2Array([_point_in(park.lawn()), _point_in(park.lawn())]))
	for rect in probe_rects:
		out.put("> rect " + _r(rect))
	for point in probe_points:
		out.put("> point " + _v(point))
	for walk in probe_walks:
		out.put("> walk %s %s" % [_v(walk[0]), _v(walk[1])])
	for figure in probe_figures:
		out.put("> figure %s %s" % [_v(figure[0]), _v(figure[1])])
	for reach: Array in probe_reaches:
		out.put("> reach %s %s" % [_v(reach[0]), _h(reach[1])])

	var paths := park.paths()
	out.put("paths %s %s %d %s" % [_s(paths.place()), _v(paths.meets()), paths.runs().size(), _list(paths.openings().map(
			func(at: Vector2i) -> String: return _c(at)))])
	for way in paths.runs():
		out.put("points " + _list(Array(way.points()).map(func(p: Vector2) -> String: return _v(p))))
		out.put("toward " + _c(way.toward()))
		out.put("straights " + _list(way.straights().map(func(r: Rect2) -> String: return _r(r))))
		out.put("way_ground " + _list(way.ground().map(func(r: Rect2) -> String: return _r(r))))
	out.put("path_ground " + _list(paths.ground().map(func(r: Rect2) -> String: return _r(r))))
	out.put("layout %s %s %s %s %s %s" % [_cr(park.playground()), _r(park.way_in()), _c(park.path_side()),
			_s(park.middle()), _r(park.lawn()), _r(park.play_ground())])
	_tell_playground(out, park.laid_out())
	var spots: Array = []
	for spot in park.bench_spots():
		spots.append("%s:%s:%d:%d" % [_v(spot.at()), spot.way(), int(spot.is_by_the_place()),
				int(spot.looks_at_the_playground())])
	out.put("spots " + _list(spots))
	for way in paths.runs():
		for thing: StringName in [&"park_lamp", &"round_bed", &"long_bed"]:
			var foot: Rect2 = ParkThings.FEET[thing]
			out.put("beside " + _list(park.beside(way, foot, 6.0).map(func(p: Vector2) -> String: return _v(p))))
	if park.way_in().has_area():
		out.put("beside_way_in " + _list(park.beside_the_way_in(ParkThings.FEET[&"park_lamp"]).map(
				func(p: Vector2) -> String: return _v(p))))
	out.put("clear " + _list(probe_rects.map(func(r: Rect2) -> int: return int(park.is_clear(r)))))
	out.put("round " + _list(probe_points.map(func(p: Vector2) -> String: return _h(park.clear_round(p)))))

	var furniture := ParkFurniture.new(park, furniture_number, lots, park.laid_out() if with_playground else null)
	var others := furniture.others()
	_tell_standing(out, lattice.grid(), "bench", furniture.benches())
	_tell_standing(out, lattice.grid(), "tree", furniture.trees())
	_tell_standing(out, lattice.grid(), "piece", furniture.pieces())
	_tell_standing(out, lattice.grid(), "other", others)
	_tell_standing(out, lattice.grid(), "solid", furniture.solids())
	out.put("pictures " + _list(furniture.pictures().map(func(r: Rect2) -> String: return _r(r))))
	for depth: float in [0.0, 12.0, 30.0]:
		out.put("fenced " + _list(furniture.trees_within_a_fence(depth).map(
				func(t: ParkFurniture.Planted) -> String: return _v(t.at()))))
	out.put("free " + _list(probe_rects.map(func(r: Rect2) -> int: return int(furniture.is_free(r)))))
	out.put("open_lawn " + _list(probe_rects.map(func(r: Rect2) -> int: return int(furniture.is_on_the_open_lawn(r)))))
	out.put("her_way " + _list(probe_reaches.map(
			func(pair: Array) -> int: return int(furniture.leaves_her_way(pair[0], pair[1])))))
	out.put("hidden " + _list(probe_figures.map(
			func(pair: PackedVector2Array) -> String: return _h(furniture.share_hidden(pair[0], pair[1])))))
	for walk in probe_walks:
		out.put("walked " + _list(Array(furniture.way_round_what_stands(walk[0], walk[1])).map(
				func(p: Vector2) -> String: return _v(p))))
	# Walks from a bench's seat and past it, where the way round is used.
	for bench in furniture.benches():
		var ahead: Vector2 = ParkSeat.FACES[bench.way()]
		var from := bench.at() - ahead * 2.0
		for to: Vector2 in [bench.at() - ahead * 60.0, bench.at() + ahead * 60.0, furniture._layout.lawn().get_center()]:
			out.put("> walk_from %s %s" % [_v(from), _v(to)])
			out.put("walked " + _list(Array(furniture.way_round_what_stands(from, to)).map(
					func(p: Vector2) -> String: return _v(p))))


func _tell_standing(out: Lines, grid: TileGrid, name: String, standing: Array) -> void:
	for thing: ParkFurniture.Standing in standing:
		var way := ""
		if thing is ParkFurniture.Bench:
			way = (thing as ParkFurniture.Bench).way()
		out.put("%s %s %s %s %s %s %s %d %s" % [name, thing.thing(), _v(thing.at()), _s(way), _r(thing.foot()),
				_r(thing.walked_round()), _r(thing.drawn()), int(thing.stops_a_chaser()),
				_list(thing.tiles_under(grid).map(func(c: Vector2i) -> String: return _c(c)))])


func _tell_playground(out: Lines, ground: Playground) -> void:
	if ground == null:
		out.put("playground none")
		return
	var pieces: Array = []
	for piece in ground.pieces():
		pieces.append("%s:%s:%s" % [piece.thing(), _v(piece.at()), _r(piece.foot()).replace(" ", "")])
	out.put("playground " + _list(pieces))
	out.put("places %s %s %s %s %s %s" % [_v(ground.place_of(&"swing")), _v(ground.place_of(&"slide")),
			_v(ground.place_of(&"seesaw")), _v(ground.place_of(&"sandbox")), _v(ground.mat()), _v(Playground.swing_reach())])
	out.put("opens " + _list([Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].map(
			func(side: Vector2i) -> String: return _h(ground.open_at(side)))))
	var children: Array = []
	for spot in ground.children() + ground.at_the_swings():
		children.append("%s:%s:%d:%s" % [_v(spot.at()), spot.way(), spot.play(),
				_r(spot.room()).replace(" ", "")])
	out.put("children " + _list(children))


# --------------------------------------------------------------------------------- fixtures ---

func _ask_fixtures_of(out: Lines, map: CityMap) -> void:
	var lattice := map.lattice()
	var grid := map.grid()
	var planted := StreetTrees.planted(map)
	var standing: Array[Fixture] = []
	var kinds := FixtureKinds.laid()
	if kinds.has(Fixture.Kind.STREET_TREE):
		standing.append_array(planted)
	standing.append_array(StreetFixturePlan.laid_on(map, planted, kinds))
	_ask_fixtures(out, lattice, grid, standing)


## Two streets with every kind of fixture on both sides, a tree and a lamp in a crossing. The placers lay no fixture
## with a body, so what a walker goes round, a figure steps aside for and a body may stand beside is asked of these.
func _ask_invented_fixtures(out: Lines, lattice: StreetLattice) -> void:
	var grid := lattice.grid()
	var standing: Array[Fixture] = []
	for runs_up: bool in [false, true]:
		var key := Vector3i(4, 3, int(runs_up))
		for lane in 2:
			var side := StreetSide.new(lattice, key, lattice.streets(runs_up).curb_lanes()[lane])
			var ground := side.ground()
			var start := ground.position.y if runs_up else ground.position.x
			var length := ground.size.y if runs_up else ground.size.x
			for kind: Fixture.Kind in Fixture.Kind.values():
				var along := start + _rng.randf_range(0.0, length - 40.0)
				if kind == Fixture.Kind.STREET_TREE:
					var at := ground.position + Vector2(_rng.randf(), _rng.randf()) * ground.size
					standing.append(Fixture.new(kind, at, grid.tile_at(at), key, Vector2.ONE * _rng.randf_range(0.0, 40.0)))
					continue
				var row := FixtureKinds.of(kind)
				var foot := side.foot_at(along, row.foot(runs_up), row.behind_the_road(runs_up))
				standing.append(Fixture.on_a_side(kind, foot, side, side.toward_the_road()))
	var crossing := Vector2(_rng.randf_range(100.0, 600.0), _rng.randf_range(100.0, 600.0))
	standing.append(Fixture.in_a_crossing(Fixture.Kind.STREET_LAMP, crossing, grid.tile_at(crossing), Vector2i.LEFT))
	_ask_fixtures(out, lattice, grid, standing)


func _ask_fixtures(out: Lines, lattice: StreetLattice, grid: TileGrid, standing: Array[Fixture]) -> void:
	var fixtures := CityFixtures.new(standing, grid)
	out.put("= fixtures")
	out.put(_lattice_line(lattice))
	for one in standing:
		var side := one.side()
		var side_text := "-"
		if side != null:
			side_text = "%d,%d,%d,%d" % [side.street().x, side.street().y, side.street().z, side.lane()]
		out.put("> fixture %d %s %s %s %s %s" % [one.kind(), _v(one.place()), _c(one.tile()), _fixture_street(one),
				_v(one.refused_extent()), side_text])
		out.put("> ground " + _r(one.foot()) + " " + _r(one.hides()) + " " + _c(one.faces()))
	# What is asked: bodies, rects, points near what stands, and the streets.
	var around: Array[Rect2] = []
	for _i in _probes * 5:
		var one := standing[_rng.randi_range(0, standing.size() - 1)]
		around.append(Rect2(one.place(), Vector2.ZERO).grow(_rng.randf_range(4.0, 120.0)))
	var bodies: Array = []
	for index in around.size():
		var pieces: Array[StandingPiece] = []
		var told := PackedStringArray()
		for _j in _rng.randi_range(1, 3):
			var at := _point_in(around[index])
			var axis: Vector2 = [Vector2.RIGHT, Vector2.DOWN, Vector2(0.6, 0.8)][_rng.randi_range(0, 2)]
			var shape: GroundShape
			var a := _rng.randf_range(1.0, 40.0)
			var b := _rng.randf_range(1.0, 24.0)
			var is_rect := _rng.randi_range(0, 1)
			shape = GroundShape.rect(Vector2(a, b)) if is_rect == 1 else GroundShape.segment(a, b)
			pieces.append(StandingPiece.new(at, shape, axis, grid))
			told.append("%s:%s:%d:%s:%s" % [_v(at), _v(axis), is_rect, _h(a), _h(b)])
		bodies.append(pieces)
		out.put("> body " + " ".join(told))
	var rects: Array[Rect2] = []
	var points: Array[Vector2] = []
	for area in around:
		rects.append(_rect_in(area, 200.0))
		points.append(_point_in(area))
	for rect in rects:
		out.put("> rect " + _r(rect))
	for point in points:
		out.put("> point " + _v(point))
	for index in points.size():
		var one := standing[_rng.randi_range(0, standing.size() - 1)]
		var street := Vector3i.ZERO
		if one.is_on_a_street():
			street = one.street()
		out.put("> street %d %d,%d,%d" % [one.kind(), street.x, street.y, street.z])
		_tell_nearest(out, fixtures, one.kind(), street, points[index])
	var index_of := {}
	for index in standing.size():
		index_of[standing[index]] = index
	out.put("refused " + _list(fixtures.refused_tiles().keys().map(func(c: Vector2i) -> String: return _c(c))))
	out.put("walked_round " + _list(fixtures.tiles_walked_round().keys().map(func(c: Vector2i) -> String: return _c(c))))
	for kind: Fixture.Kind in Fixture.Kind.values():
		out.put("kind %d %s" % [kind, _list(fixtures.of_kind(kind).map(func(f: Fixture) -> int: return index_of[f]))])
		out.put("streets %d %s" % [kind, _list(fixtures.streets_with(kind).keys().map(
				func(k: Vector3i) -> String: return "%d,%d,%d" % [k.x, k.y, k.z]))])
	for pieces: Array[StandingPiece] in bodies:
		var under: Array = []
		for kind: Fixture.Kind in Fixture.Kind.values():
			for one in fixtures.under(kind, pieces):
				under.append(index_of[one])
		out.put("feet %d %d %d %s" % [int(fixtures.has_a_foot_under(pieces)), int(fixtures.may_stand(pieces, false)),
				int(fixtures.may_stand(pieces, true)), _list(under)])
	out.put("pits " + _list(rects.map(func(r: Rect2) -> int: return int(fixtures.has_a_pit_under(r)))))
	out.put("stand_on " + _list(rects.map(func(r: Rect2) -> int: return int(fixtures.stand_on(r, grid)))))
	out.put("hides " + _list(points.map(func(p: Vector2) -> int: return int(fixtures.hides(p)))))
	for radius: float in [0.0, 8.0, 14.0]:
		out.put("aside " + _list(points.map(func(p: Vector2) -> String: return _v(fixtures.step_aside(p, radius)))))


static func _fixture_street(one: Fixture) -> String:
	if not one.is_on_a_street():
		return "-"
	var street := one.street()
	return "%d,%d,%d" % [street.x, street.y, street.z]


func _tell_nearest(out: Lines, fixtures: CityFixtures, kind: Fixture.Kind, street: Vector3i, to: Vector2) -> void:
	var found := fixtures.nearest_first(kind, street, to)
	out.put("near " + _list(found.map(func(f: Fixture) -> String: return _v(f.place()))))
	var first := fixtures.nearest(kind, street, to)
	out.put("nearest " + ("-" if first == null else _v(first.place())))
