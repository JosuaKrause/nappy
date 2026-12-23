extends RefCounted
## **How often the yellow runs past a courtyard's archway**, over 26 cities and days 2 to 14, read off
## the day's own route tree. A measurement and no test: `tools/test.sh probes/yellow_past_the_archway.gd`
## (`ARCHWAY_FROM` and `ARCHWAY_COUNT` take a slice of the cities).
##
## For every route that starts in a courtyard's archway partway along a street it says whether a route
## (another, or this one coming back after a junction) walks the street beyond the archway, each route
## judged by its own walk (`_walked()`), whether that stretch only leads on to other yellow streets, or
## leads nowhere; and whether the curb past the archway's far jamb is marked, both as the whole street
## would be (`is_on_the_tree()`) and as the tree marks it under the trial of inbox #2690
## (`marks_the_kerb_at()`). It counts too the kerb tiles of the day's streets that a route walks and the
## tree leaves plain, which is to be none. Beside it: the routes to any other calm area whose first street begins
## partway along it, and the marked streets of the escape's chains that hold an archway.

func run(t: TestRunner) -> void:
	var from := _env_int("ARCHWAY_FROM", 0)
	var seeds := _seeds().slice(from, from + _env_int("ARCHWAY_COUNT", 26))
	var totals := {}
	var made := 0
	for seed_value: int in seeds:
		var map := CityGenerator.generate(seed_value, Lattices.game())
		made += 1
		var walks := TutorialWalks.on(map)
		var fenced := Vector2i(-1, -1)
		var fenced_act := 0
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			var spec := DaySpec.for_day(day)
			var walked := walks.route_for(spec.tutorial_walk())
			var state := CityState.new()
			state.begin_day(map.plans_by_block(), day)
			map.set_spent_calm([] as Array[Vector2i])
			map.set_fenced_park_state(fenced, fenced_act, Tuning.act_for_day(day))
			map.repaint(state)
			var used := _used_by(map, day)
			if walked != null and spec.tutorial_walk() == DaySpec.TutorialWalk.SECOND:
				var first := walks.route_for(DaySpec.TutorialWalk.FIRST)
				used.clear()
				if first != null:
					used.append(first.park_block())
			map.set_spent_calm(used)
			map.set_fenced_park_state(fenced, fenced_act, Tuning.act_for_day(day))
			map.repaint(state)
			fenced = map.fenced_park_block()
			fenced_act = map.fenced_park_act()
			if day >= 2:
				var no_closures: Array[RoadClosure] = []
				map.close_streets(no_closures)
				_measure(map, RouteTree.for_day(map, day, walked), day, totals)
		map.set_spent_calm([] as Array[Vector2i])
		_measure_the_escape(map, totals)
		print("city %d done" % seed_value)
	var names := totals.keys()
	names.sort()
	for name: String in names:
		print("TOTAL %s: %d" % [name, totals[name]])
	t.check(made > 0, "cities measured (%d)" % made)

static func _seeds() -> Array[int]:
	var found: Array[int] = []
	for i in 6:
		found.append(4400 + i * 31)
	for i in 12:
		found.append(5150 + i * 13)
	for i in 6:
		found.append(71717 + i * 91)
	found.append(4042)
	found.append(4242)
	return found

static func _env_int(name: String, otherwise: int) -> int:
	var text := OS.get_environment(name)
	return otherwise if text == "" else text.to_int()

## The calm areas the measured run has settled in this act before `day`, in a drawn order.
static func _used_by(map: CityMap, day: int) -> Array[Vector2i]:
	var order: Array[Vector2i] = map.calm_blocks_now().duplicate()
	var act_start := 1
	for start: int in Tuning.ACT_START_DAYS:
		if start <= day:
			act_start = start
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("spent:%d:%d" % [map.city_seed(), act_start])
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held := order[i]
		order[i] = order[j]
		order[j] = held
	var used: Array[Vector2i] = []
	for i in mini(day - act_start, order.size()):
		used.push_front(order[i])
	return used

static func _add(totals: Dictionary, name: String, by := 1) -> void:
	totals[name] = int(totals.get(name, 0)) + by

static func _rect_of(map: CityMap, cell: Vector2i) -> Rect2i:
	return map.route_cells().rect_of(cell)

static func _street_under(map: CityMap, cell: Vector2i) -> StreetNetwork.Segment:
	return map.street_network().segment_containing(_rect_of(map, cell).position)

static func _is_on(map: CityMap, cell: Vector2i, segment: StreetNetwork.Segment) -> bool:
	var street := _street_under(map, cell)
	return street != null and street.key() == segment.key()

static func _archways_of(map: CityMap) -> Array[Rect2i]:
	var found: Array[Rect2i] = []
	for block: Vector2i in map.blocks_with_layouts():
		found.append_array(map.layout_of(block).passage_rects())
	return found

static func _archway_under(archways: Array[Rect2i], rect: Rect2i) -> Rect2i:
	for archway in archways:
		if archway.intersects(rect):
			return archway
	return Rect2i()

## The first index of `route` on a street, or -1 where a junction's box comes first.
static func _first_street(map: CityMap, route: Array) -> int:
	for i in route.size():
		var cell: Vector2i = route[i]
		if map.lattice().junction_at(_rect_of(map, cell).position) != Vector2i(-1, -1):
			return -1
		if _street_under(map, cell) != null:
			return i
	return -1

func _measure(map: CityMap, tree: RouteTree, day: int, totals: Dictionary) -> void:
	_add(totals, "city-days")
	var archways := _archways_of(map)
	var walked := _walked(map, tree, archways)
	_count_walked_and_plain(map, tree, walked, day, totals)
	var day_has_one := false
	for branch in tree.branches():
		var layout := map.layout_of(branch.area)
		var is_court := layout != null and not layout.passage_rects().is_empty()
		for route: Array in branch.routes:
			var i := _first_street(map, route)
			if i <= 0:
				continue
			var segment := _street_under(map, route[i])
			if not tree.is_on_the_tree(segment.key()):
				continue
			if not is_court:
				_add(totals, "other calm (purpose %d): routes whose first street begins partway along it"
						% map.starting_purpose(branch.area))
				continue
			var archway := _archway_under(archways, _rect_of(map, route[0]))
			var past := i
			while past < route.size() and _is_on(map, route[past], segment):
				past += 1
			if not archway.has_area() or past == route.size():
				_add(totals, "court routes not judged")
				continue
			_add(totals, "court routes")
			day_has_one = true
			var axis := 0 if segment.horizontal else 1
			var next := _rect_of(map, route[past])
			var toward_low := next.get_center()[axis] < archway.get_center()[axis]
			_judge(map, tree, segment, archway, toward_low, walked, totals, day)
	if day_has_one:
		_add(totals, "city-days with a court route")

## The cells some way walks other than to turn in at an archway by: every route's cells but its own
## turn-in ones (`_turned_in_by()`), and the trunk's and the spur's, which are the tree's cells no
## branch's route holds. A cell a way only ends at is none of them.
static func _walked(map: CityMap, tree: RouteTree, archways: Array[Rect2i]) -> Dictionary:
	var in_a_branch := {}
	var found := {}
	for branch in tree.branches():
		for route: Array in branch.routes:
			var excused := _turned_in_by(map, archways, route)
			for cell: Vector2i in route:
				in_a_branch[cell] = true
				if not excused.has(cell):
					found[cell] = true
	for cell in tree.cells():
		if not in_a_branch.has(cell):
			found[cell] = true
	var ends := tree.end_tiles()
	for cell: Vector2i in found.keys():
		if ends.has(_rect_of(map, cell).position):
			found.erase(cell)
	return found

## The cells `route` turns in by, as a set: where it begins in an archway, those of the first street
## it takes that lie abreast of the archway.
static func _turned_in_by(map: CityMap, archways: Array[Rect2i], route: Array) -> Dictionary:
	var found := {}
	var archway := _archway_under(archways, _rect_of(map, route[0]))
	if not archway.has_area():
		return found
	var segment: StreetNetwork.Segment = null
	for cell: Vector2i in route:
		if segment == null:
			segment = _street_under(map, cell)
			if segment == null:
				continue
		elif not _is_on(map, cell, segment):
			break
		var axis := 0 if segment.horizontal else 1
		var rect := _rect_of(map, cell)
		if rect.position[axis] < archway.end[axis] and rect.end[axis] > archway.position[axis]:
			found[cell] = true
	return found

## The kerb tiles of the day's streets in a walked cell that the tree does not mark.
func _count_walked_and_plain(map: CityMap, tree: RouteTree, walked: Dictionary, day: int,
		totals: Dictionary) -> void:
	_add(totals, "walked kerb tiles left plain", 0)
	for cell: Vector2i in walked:
		var segment := _street_under(map, cell)
		if segment == null or not tree.is_on_the_tree(segment.key()):
			continue
		for tile in map.rect_tiles(_rect_of(map, cell)):
			if not GroundTiles.source_for(map, tile, day) in GroundTiles.ROUTE_KERB_SOURCES:
				continue
			_add(totals, "walked kerb tiles")
			if not tree.marks_the_kerb_at(tile):
				_add(totals, "walked kerb tiles left plain")

func _judge(map: CityMap, tree: RouteTree, segment: StreetNetwork.Segment, archway: Rect2i,
		toward_low: bool, walked: Dictionary, totals: Dictionary, day: int) -> void:
	var axis := 0 if segment.horizontal else 1
	var jamb := archway.end[axis] if toward_low else archway.position[axis]
	var beyond := func(at: int) -> bool: return at >= jamb if toward_low else at < jamb
	var walked_on := false
	for cell: Vector2i in walked:
		if not _is_on(map, cell, segment):
			continue
		var cell_rect := _rect_of(map, cell)
		var far_tile := cell_rect.end[axis] - 1 if toward_low else cell_rect.position[axis]
		walked_on = walked_on or beyond.call(far_tile)
	var rows_past := {}
	var marked_past := 0
	for tile in map.rect_tiles(segment.tile_rect()):
		if not GroundTiles.source_for(map, tile, day) in GroundTiles.ROUTE_KERB_SOURCES:
			continue
		if not beyond.call(tile[axis]):
			continue
		rows_past[tile[axis]] = true
		if tree.marks_the_kerb_at(tile):
			marked_past += 1
	if rows_past.is_empty():
		_add(totals, "court routes whose archway ends the street")
		return
	var far := segment.b if toward_low else segment.a
	var leads := false
	for arm in map.street_network().at_junction(far):
		leads = leads or (arm.key() != segment.key() and tree.is_on_the_tree(arm.key()))
	var kind := "a route walks on past it" if walked_on else (
			"leads on to other yellow streets" if leads else "leads nowhere")
	_add(totals, "%s: yellow past the archway as a whole street" % kind)
	_add(totals, "%s: yellow past the archway as marked" % kind, 1 if marked_past > 0 else 0)
	var side := map.lattice().sizes().tile().x if segment.horizontal else map.lattice().sizes().tile().y
	_add(totals, "%s: px of street past the archway, summed" % kind, roundi(rows_past.size() * side))

## The escape's chains: the marked streets an archway a chain walks opens onto, and whether the chains
## walk that street on both sides of the archway.
func _measure_the_escape(map: CityMap, totals: Dictionary) -> void:
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), Tuning.RUN_LENGTH_DAYS)
	map.repaint(state)
	var plan := FinalePlanner.route(map)
	var seen := {}
	for archway in _archways_of(map):
		var walked := false
		for tile in map.rect_tiles(archway):
			walked = walked or plan.carries_a_route(tile)
		if not walked:
			continue
		for segment in plan.streets_on_the_walk():
			if not segment.tile_rect().grow(1).intersects(archway) or seen.has(segment.key()):
				continue
			seen[segment.key()] = true
			var axis := 0 if segment.horizontal else 1
			var below := false
			var above := false
			for other: Vector2i in plan.open_cells:
				if not _is_on(map, other, segment):
					continue
				below = below or _rect_of(map, other).position[axis] < archway.position[axis] - 2
				above = above or _rect_of(map, other).end[axis] > archway.end[axis] + 2
			_add(totals, "escape: marked streets at a walked archway, walked on both sides of it"
					if below and above
					else "escape: marked streets at a walked archway, walked on one side of it only")
