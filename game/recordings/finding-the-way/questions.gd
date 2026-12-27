extends RefCounted
## The questions of `finding-the-way`, each written twice: here for the old game and in
## `game/crates/finding-the-way/tests/old_game/` for the new one, under one name. Both draw a question's inputs from its
## name, and from the lists the ground file holds where a place is meant to be near something, so only answers are kept.
## **An input is drawn in a line of its own where a call hangs on another call.**

const Asking := preload("../base/asking.gd")

## The layers of the two road lanes, which no mover of these questions is stopped by: a body of a ground file holds no
## lanes.
const _LANES := Mover.LANES_UP | Mover.LANES_ACROSS
## How many tiles a swept walk and a chase are read at.
const _TILES_READ := 24

var _map: CityMap
var _navigator: Navigator
var _view: VisibleView
var _siting: SpawnSiting
## The lists a drawn place may stand by, in the order the ground file has them.
var _bodies: Array = []
var _closed: Array = []
var _soft: Array = []
var _walled: Array = []
var _walk: Array = []
var _door: Vector2


func ask_of_a_day(asking: Asking, city: City, walk: Array, label: String) -> void:
	_map = city.map()
	_navigator = Navigator.new(_map)
	_siting = SpawnSiting.new(_map, _navigator, func() -> VisibleView: return _view,
			func() -> SpawnSiting.Region: return city.streets().siting_region())
	_bodies = _map._blocked._bodies.keys()
	_closed = _map.closed_tile_set().keys()
	_soft = _map.soft_sealed_tiles().keys()
	var region := city.streets().siting_region()
	_walled = region.walled_alleys if region != null else []
	_walk = walk
	_door = _map.doorstep_world_position()

	asking.ask("passable " + label, _passable)
	asking.ask("step " + label, _step)
	asking.ask("move " + label, _move)
	asking.ask("walk " + label, _walks)
	asking.ask("line " + label, _line)
	asking.ask("open way " + label, _open_way)
	asking.ask("path " + label, _path, 6, 4)
	asking.ask("way out " + label, _way_out, 6, 4)
	asking.ask("trim " + label, _trim, 2)
	asking.ask("reaches " + label, _reaches, 2)
	asking.ask("allows " + label, _allows)
	asking.ask("open where legal " + label, _open_where_legal)
	asking.ask("comes to her " + label, _comes_to_her)
	asking.ask("start " + label, _start, 2)
	asking.ask("across " + label, _across, 8, 3)
	asking.ask("just out " + label, _just_out)
	asking.ask("sweep " + label, _sweep, 40, 3)
	asking.ask("repair " + label, _repair, 40, 6)
	asking.ask("chase " + label, _chase, 100, 3)
	asking.ask("her ways " + label, _her_ways, 1)


## What needs no city: the way past her and the berth, over ways and grounds that are drawn.
func ask_of_no_ground(asking: Asking) -> void:
	asking.ask("past her", _past_her, 1, 600)
	asking.ask("berth", _berth, 1, 600)


# ------------------------------------------------------------------ what is drawn ---

## A place near `tile`, or a little off the walk where the list is empty.
func _near(i: Asking.Inputs, list: Array) -> Vector2:
	if list.is_empty():
		return _by_her(i)
	var tile: Vector2i = list[i.whole(0, list.size() - 1)]
	tile += i.cell(-2, 2)
	var x := i.between(-16.0, 16.0)
	return _map.tile_to_world(tile) + Vector2(x, i.between(-16.0, 16.0))


func _by_her(i: Asking.Inputs) -> Vector2:
	var step: Array = _walk[i.whole(0, _walk.size() - 1)]
	var x := i.between(-48.0, 48.0)
	return step[0] + Vector2(x, i.between(-48.0, 48.0))


func _place(i: Asking.Inputs) -> Vector2:
	var kind := i.whole(0, 6)
	if kind <= 1:
		return _near(i, _bodies)
	if kind == 2:
		return _near(i, _closed)
	if kind == 3:
		return _near(i, _soft)
	if kind == 4:
		var mouths: Array = _walled.map(func(rect: Rect2i) -> Vector2i: return rect.position)
		return _near(i, mouths)
	if kind == 5:
		return _by_her(i)
	var size := _map.world_size()
	var x := i.between(-64.0, size.x + 64.0)
	return Vector2(x, i.between(-64.0, size.y + 64.0))


## Where something goes to from `from`: a step or two, straight along an axis, a street's length, or anywhere.
func _other(i: Asking.Inputs, from: Vector2) -> Vector2:
	var kind := i.whole(0, 3)
	if kind == 0:
		var x := i.between(-40.0, 40.0)
		return from + Vector2(x, i.between(-40.0, 40.0))
	if kind == 1:
		var far := i.between(-200.0, 200.0)
		return from + (Vector2(far, 0.0) if i.yes() else Vector2(0.0, far))
	if kind == 2:
		var x := i.between(-300.0, 300.0)
		return from + Vector2(x, i.between(-300.0, 300.0))
	return _place(i)


func _mover(i: Asking.Inputs) -> Mover:
	var kind := i.whole(0, 9)
	if kind == 0:
		return Mover.on_foot()
	if kind == 1:
		return Mover.on_foot(9.0)
	if kind == 2:
		return Mover.on_foot(i.between(0.0, 40.0))
	if kind == 3:
		return Mover.vehicle(i.between(0.0, 30.0))
	if kind == 4:
		return Mover.put_down()
	if kind == 5:
		return Mover.lattice()
	if kind == 6:
		return Mover.ground()
	if kind == 7:
		var radius := i.between(0.0, 12.0)
		return Mover.new(Mover.on_foot().layers_blocked() | Mover.STREETS, radius)
	if kind == 8:
		var layers := i.whole(0, 1023) & ~_LANES
		return Mover.new(layers, i.between(0.0, 12.0))
	return Mover.on_foot(14.0)


func _chain(i: Asking.Inputs, from: Vector2, most: int) -> PackedVector2Array:
	var places := PackedVector2Array()
	var at := from
	for _n in i.whole(1, most):
		at = _other(i, at)
		places.append(at)
	return places


func _some_cells(i: Asking.Inputs, at: Vector2, most: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for _n in i.whole(0, most):
		var near := i.cell(-2, 2)
		cells.append(_map.world_to_tile(at) + near)
	return cells


# ------------------------------------------------------------------ the navigator ---

func _passable(i: Asking.Inputs, o: Asking.Answers) -> void:
	var at := _place(i)
	o.yes(_navigator.passable_at(at, _mover(i)))


func _step(i: Asking.Inputs, o: Asking.Answers) -> void:
	for _n in 4:
		var from := _place(i)
		var to := _other(i, from)
		o.place(_navigator.step(from, to - from, _mover(i)))


func _move(i: Asking.Inputs, o: Asking.Answers) -> void:
	var from := _place(i)
	var to := _other(i, from)
	o.place(_navigator.move_to(from, to, _mover(i)))


func _walks(i: Asking.Inputs, o: Asking.Answers) -> void:
	var from := _place(i)
	var points := _chain(i, from, 6)
	var distance := i.between(0.0, 600.0)
	var walked := _navigator.walk(from, points, distance, _mover(i))
	o.place(walked.at)
	o.places(walked.points)
	o.place(walked.heading)
	o.place(walked.toward)
	o.number(walked.travelled)
	o.number(walked.left)
	o.yes(walked.stopped)


func _line(i: Asking.Inputs, o: Asking.Answers) -> void:
	for _n in 4:
		var from := _place(i)
		var to := _other(i, from)
		var mover := _mover(i)
		var own := {}
		for cell in _some_cells(i, to, 3):
			own[cell] = true
		o.yes(_navigator.clear_line(from, to, mover, own))


func _open_way(i: Asking.Inputs, o: Asking.Answers) -> void:
	for _n in 4:
		var from := _place(i)
		var to := _other(i, from)
		o.yes(_navigator.is_open_way(from, to, _mover(i)))


func _path(i: Asking.Inputs, o: Asking.Answers) -> void:
	var from := _place(i)
	var across := i.between(-600.0, 600.0)
	var to := from + Vector2(across, i.between(-600.0, 600.0)) if i.yes() else _place(i)
	var mover := _mover(i)
	var kind := i.whole(0, 2)
	if kind == 0:
		var near := i.between(1.0, 80.0) if i.yes() else 0.0
		o.places(_navigator.path(from, to, mover, Rect2i(), near))
		return
	var corner := _map.world_to_tile((from + to) * 0.5) - i.cell(0, 6)
	var avoid := Rect2i(corner, i.cell(3, 14))
	if kind == 1:
		var near := i.between(1.0, 80.0) if i.yes() else 0.0
		o.places(_navigator.path(from, to, mover, avoid, near))
		return
	# Along the rect's edge or round it, with the only slack the game asks.
	if i.yes():
		to = _map.tile_to_world(corner + avoid.size + i.cell(0, 3))
		from = _map.tile_to_world(corner - i.cell(1, 3))
	o.places(_navigator.path_round(from, to, mover, avoid, avoid.grow(-1), ParkCordon.EDGE_ROW_SLACK))


func _way_out(i: Asking.Inputs, o: Asking.Answers) -> void:
	var from := _place(i)
	var her := _other(i, from)
	var beyond := i.between(0.0, 500.0)
	var mover := _mover(i)
	var avoid := Rect2i()
	if i.yes():
		var corner := _map.world_to_tile(from) - i.cell(0, 8)
		avoid = Rect2i(corner, i.cell(2, 16))
	o.places(_navigator.way_out(from, her, beyond, mover, avoid))


func _trim(i: Asking.Inputs, o: Asking.Answers) -> void:
	var from := _place(i)
	var route := PackedVector2Array([from])
	route.append_array(_chain(i, from, 5))
	var mover := _mover(i)
	o.places(_navigator.trim(route, mover))
	o.yes(_navigator.keeps_whole(route, mover))


func _reaches(i: Asking.Inputs, o: Asking.Answers) -> void:
	var from := _place(i)
	var to := _other(i, from)
	var mover := _mover(i)
	var limit := i.between(0.0, 700.0)
	var avoid := _some_cells(i, to, 6)
	o.yes(_navigator.reaches(from, to, mover, limit,
			func(_a: Vector2, b: Vector2) -> bool: return avoid.has(_map.world_to_tile(b))))


# ---------------------------------------------------------------- where to start ---

## Her place, what the thing draws and how it walks; and the view of the step, which some questions have none of.
func _asker(i: Asking.Inputs) -> Array:
	var step: Array = _walk[i.whole(0, _walk.size() - 1)]
	var her: Vector2 = step[0]
	var drawing := Rect2()
	if i.whole(0, 4) != 0:
		var wide := i.between(8.0, 200.0)
		var tall := i.between(8.0, 120.0)
		drawing = Rect2(-wide * 0.5, -tall, wide, tall + i.between(0.0, 12.0))
	var mover := _mover(i)
	_view = null
	if i.whole(0, 3) != 0:
		var x := i.between(-60.0, 60.0)
		var middle := her + Vector2(x, i.between(-60.0, 60.0))
		var half := Tuning.VIEW_HALF_EXTENT
		if i.yes():
			half = half * i.between(0.6, 1.4)
		_view = VisibleView.new()
		_view.look(Rect2(middle - half, half * 2.0), null, i.between(0.0, 40.0) if i.yes() else 0.0)
	return [her, drawing, mover]


## A place to ask a rule of: about her, near the edge of what she sees, or anywhere.
func _about(i: Asking.Inputs, her: Vector2) -> Vector2:
	if i.whole(0, 3) == 0:
		return _place(i)
	var x := i.between(-560.0, 560.0)
	return her + Vector2(x, i.between(-420.0, 420.0))


func _allows(i: Asking.Inputs, o: Asking.Answers) -> void:
	var from := _asker(i)
	var asked := _siting.ask(from[1], from[2], from[0])
	for _n in 4:
		var at := _about(i, from[0])
		for rule in 9:
			o.yes(_siting.allows(rule, asked, at))


func _open_where_legal(i: Asking.Inputs, o: Asking.Answers) -> void:
	var from := _asker(i)
	var asked := _siting.ask_of_ground(from[1], from[2])
	for _n in 8:
		var at := _place(i)
		var tile := _map.world_to_tile(at)
		if _siting.allows(SpawnSiting.Rule.LEGAL_GROUND, asked, at):
			o.yes(_siting.is_open_where_legal(asked, tile))


## Along an axis, or a way that both languages make the same: no angle is taken.
func _a_way(i: Asking.Inputs) -> Vector2:
	var kind := i.whole(0, 5)
	if kind < 4:
		return [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN][kind]
	var x := i.between(-1.0, 1.0)
	return Vector2(x, i.between(-1.0, 1.0)).normalized()


func _comes_to_her(i: Asking.Inputs, o: Asking.Answers) -> void:
	var from := _asker(i)
	var her: Vector2 = from[0]
	var asked := _siting.ask_in_sight(from[1], from[2], her)
	for _n in 4:
		var at := _about(i, her)
		var way := _a_way(i)
		if i.yes():
			way = (her - at).normalized()
		o.yes(_siting.comes_to_her(asked, at, way))


func _start(i: Asking.Inputs, o: Asking.Answers) -> void:
	var from := _asker(i)
	var asked := _siting.ask(from[1], from[2], from[0])
	var bearings: Array[Vector2] = []
	for _n in i.whole(1, 5):
		bearings.append(_a_way(i))
	var start := _siting.start_out_of_sight(asked, bearings, i.yes())
	o.yes(start.at != Vector2.INF)
	if start.at != Vector2.INF:
		o.place(start.at)
		o.yes(start.clear)
		o.yes(start.beside)
		o.yes(start.across)


func _across(i: Asking.Inputs, o: Asking.Answers) -> void:
	var from := _asker(i)
	var asked := _siting.ask(from[1], from[2], from[0])
	o.place(_siting.across_the_street(asked))


func _just_out(i: Asking.Inputs, o: Asking.Answers) -> void:
	var from := _asker(i)
	var seen := SpawnSiting.seen_from(_view, from[0])
	o.place(SpawnSiting.just_out_of_sight(seen, from[1], from[0], _a_way(i)))


# ------------------------------------------------------------------- swept walks ---

func _goals(i: Asking.Inputs) -> Array[Dictionary]:
	var goals: Array[Dictionary] = []
	for n in i.whole(1, 4):
		var at := _place(i)
		var reach := i.between(0.0, 64.0)
		var beat := PackedVector2Array()
		if i.whole(0, 2) == 0:
			beat.append(at)
			for _k in i.whole(1, 3):
				var x := i.between(-200.0, 200.0)
				beat.append(beat[beat.size() - 1] + (Vector2(x, 0.0) if i.yes() else Vector2(0.0, x)))
		goals.append({"key": 7 * n + 3, "at": at, "reach": reach, "beat": beat})
	return goals


func _read_a_field(i: Asking.Inputs, o: Asking.Answers, field: WalkField) -> void:
	for _n in _TILES_READ:
		var at := _place(i)
		var tile := _map.world_to_tile(at)
		o.whole(field.length_at(tile))
		var key: Variant = field.nearest_at(tile)
		o.whole(-1 if key == null else int(key))


func _sweep(i: Asking.Inputs, o: Asking.Answers) -> void:
	var goals := _goals(i)
	var versions := Vector2i(_map.day_record_version(), _map.obstruction_version())
	var field := WalkField.start(_map, goals, versions)
	var ground := WalkField.ground_for(_map)
	for slice in 3:
		var budget := i.whole(1, 3000)
		o.whole(field.advance(_map, ground, budget))
		o.yes(field.is_done())
		_read_a_field(i, o, field)
	while not field.is_done():
		o.whole(field.advance(_map, ground, 5000))
	_read_a_field(i, o, field)
	# Whether the next sweep asked for is this one still: the same goals in another order, one moved, one gone.
	var others: Array[Dictionary] = goals.duplicate()
	others.reverse()
	var kind := i.whole(0, 2)
	if kind == 1:
		var moved: Dictionary = others[0].duplicate()
		var x := i.between(-64.0, 64.0)
		moved["at"] = moved["at"] + Vector2(x, i.between(-64.0, 64.0))
		others[0] = moved
	if kind == 2 and others.size() > 1:
		others.pop_back()
	o.yes(field.swept_for(_map, others, versions))


## A walk field from the door, repaired for more shut ground, beside the field made anew: each kind of repair in turn.
func _repair(i: Asking.Inputs, o: Asking.Answers) -> void:
	var width := _map.size_in_tiles().x
	var home := _map.world_to_tile(_door)
	var blocked := {}
	for _n in i.whole(0, 60):
		var at := _place(i)
		blocked[_map.world_to_tile(at)] = true
	blocked.erase(home)
	var field := _map.walk_field(home, blocked)
	var reached: Array[int] = []
	for index in field.size():
		if field[index] > 0:
			reached.append(index)
	for kind in 6:
		var shut: Array[Vector2i] = []
		if kind == 0:
			# Across a way: every tile within a few of one that many walk through.
			var index := reached[i.whole(0, mini(reached.size() - 1, 40))]
			var tile := Vector2i(index % width, index / width)
			for d in range(-6, 7):
				shut.append(tile + (Vector2i(d, 0) if i.yes() else Vector2i(0, d)))
		elif kind == 1:
			for _n in i.whole(1, 8):
				var index := reached[i.whole(0, reached.size() - 1)]
				shut.append(Vector2i(index % width, index / width))
		elif kind == 2:
			# Ground that no walk has: already shut, or a building.
			for _n in i.whole(1, 6):
				var at := _place(i)
				var tile := _map.world_to_tile(at)
				if not _map.in_bounds(tile) or field[tile.y * width + tile.x] >= 0:
					continue
				shut.append(tile)
		elif kind == 3:
			for _n in i.whole(100, 600):
				var index := reached[i.whole(0, reached.size() - 1)]
				shut.append(Vector2i(index % width, index / width))
		elif kind == 4:
			var index := reached[i.whole(0, reached.size() - 1)]
			var tile := Vector2i(index % width, index / width)
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				shut.append(tile + d)
		else:
			shut.append(home)
		var indices := PackedInt32Array()
		var both := blocked.duplicate()
		for tile in shut:
			if not _map.in_bounds(tile):
				continue
			indices.append(tile.y * width + tile.x)
			both[tile] = true
		var repaired := WalkFieldRepair.shut_more(field, width, indices)
		o.yes(repaired.is_empty())
		if not repaired.is_empty():
			_digest(o, repaired)
			_digest(o, _map.walk_field(home, both))


func _digest(o: Asking.Answers, field: PackedInt32Array) -> void:
	var sum := 0
	var weighed := 0
	var reached := 0
	for index in field.size():
		sum += field[index]
		weighed = (weighed * 31 + field[index] + 3) & 0x7fffffff
		reached += 1 if field[index] >= 0 else 0
	o.whole(sum)
	o.whole(weighed)
	o.whole(reached)


# ----------------------------------------------------------------------- a chase ---

## A chaser after her as she walks, with ground shut on the way and given back: what the way says each step, and where
## he comes by it.
func _chase(i: Asking.Inputs, o: Asking.Answers) -> void:
	var start := i.whole(0, _walk.size() - 1)
	var her: Vector2 = _walk[start][0]
	var mover := Mover.on_foot(9.0)
	if i.whole(0, 3) == 0:
		mover = Mover.vehicle(16.0)
	var at := _map.doorstep_world_position()
	for _try in 40:
		var far := 1800.0 if i.yes() else 300.0
		var x := i.between(-far, far)
		var there := her + Vector2(x, i.between(-far, far))
		if _map.passable(_map.world_to_tile(there), mover):
			at = there
			break
	var sight := Mover.new(mover.layers_blocked() & ~Mover.STREETS)
	var way := _navigator.way_to(mover, sight)
	var shut := false
	var shuts_at := i.whole(20, 120)
	var pace := i.between(40.0, 190.0)
	for step in 240:
		var index := mini(start + step / 12, _walk.size() - 2)
		var share := float(step % 12) / 12.0
		var from: Vector2 = _walk[index][0]
		var to: Vector2 = _walk[index + 1][0]
		her = from.lerp(to, share)
		if step == shuts_at:
			shut = true
			var middle := _map.world_to_tile((at + her) * 0.5)
			var tiles: Array[Vector2i] = []
			for d in range(-4, 5):
				tiles.append(middle + (Vector2i(d, 0) if i.yes() else Vector2i(0, d)))
			_map.obstruct_tiles(1, tiles)
		if shut and step == shuts_at + 90:
			shut = false
			_map.release_obstruction(1)
		way.keep_fresh(her, at)
		var tiles_from := way.tiles_from(at)
		var straight_tiles := way.tiles_straight_from(at)
		var straight := (her - at).normalized()
		var heading := way.toward(at, her, straight)
		at += _navigator.step(at, heading * (pace / 30.0), mover)
		if step % 4 == 0:
			o.whole(tiles_from)
			o.whole(maxi(straight_tiles, 0))
			o.place(heading)
			o.place(at)
		if step % 60 == 30:
			o.places(way.way_from(at))
	if shut:
		_map.release_obstruction(1)


# -------------------------------------------------------- the way past her in a city ---

## Cars on the streets she walks by, along their lanes and round their corners, and her crosswalks there as the game
## makes them: she walks on, and each way is asked against her.
func _her_ways(i: Asking.Inputs, o: Asking.Answers) -> void:
	var step: Array = _walk[i.whole(0, _walk.size() - 1)]
	var her: Vector2 = step[0]
	var going: Vector2 = step[1]
	var faces := Vector2.DOWN
	if going != Vector2.ZERO:
		faces = going.normalized()
	var ground := HerGround.new(her, her + faces * Tuning.PLAYER_BODY_RADIUS, Stroller.PRAM_BODY_RADIUS)
	var crossings: Array[HerCrossing] = []
	var tile := _map.world_to_tile(her)
	var zebra := Vector2i(-1, -1)
	for ring in 12:
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				var near := tile + Vector2i(dx, dy)
				if zebra.x < 0 and _map.in_bounds(near) and _map.tile_at(near) == GameEnums.TileType.CROSSING:
					zebra = near
		if zebra.x >= 0:
			break
	var middle := her if zebra.x < 0 else _map.tile_to_world(zebra)
	var runs_up := i.yes()
	var size := Vector2(96.0, 64.0)
	var x := i.between(-20.0, 20.0)
	var ground_rect := Rect2(middle - size * 0.5 + Vector2(x, i.between(-20.0, 20.0)), size if runs_up else Vector2(size.y, size.x))
	var steps_out := i.yes()
	var hers_in: float = [0.0, 0.0, 0.4, INF][i.whole(0, 3)]
	crossings.append(HerCrossing.new(ground_rect, runs_up, hers_in, steps_out or i.yes(), steps_out))
	var car := VehicleFootprint.of(VehicleFootprint.CROWD_CAR)
	var brakes := WayPastHer.Brakes.new(Tuning.CAR_BRAKE, CarStrategy.CAR_ZEBRA_APPROACH_BRAKE, CarStrategy.CRAWLS_AT)
	for _n in 8:
		var heading: Vector2 = [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN][i.whole(0, 3)]
		var way := DrivenWay.new(car)
		var off := i.between(-70.0, 70.0)
		var back := i.between(-60.0, 360.0)
		var from := middle - heading * back + heading.orthogonal() * off
		way.goes_straight(from, heading, i.between(80.0, 500.0))
		var answer := WayPastHer.of(way, brakes, ground, going, crossings)
		var road := i.between(20.0, 250.0)
		answer.ask_to_set_off(way, ground, going, road)
		o.number(answer.pace())
		o.number(answer.room())
		o.yes(answer.holds_before_the_junction())
		o.yes(answer.may_set_off())


# ----------------------------------------------------------- the way past her, drawn ---

const _MIDDLE := Vector2(3488.0, 3762.0)
const _VEHICLES: Array[StringName] = [VehicleFootprint.CROWD_CAR, &"fire_truck", &"police_car",
		VehicleFootprint.EVENTS_VEHICLE_TURNING]


## A way: straight on, over to the side in steps and on, or a stretch, an arc and what it lands in. The arc's places are
## laid by a turned sum of two ways, so that no angle is taken.
func _a_driven_way(i: Asking.Inputs, vehicle: VehicleFootprint) -> DrivenWay:
	var way := DrivenWay.new(vehicle)
	var up := i.yes()
	var heading := Vector2.UP if up else Vector2.RIGHT
	if i.yes():
		heading = -heading
	var x := i.between(-40.0, 40.0)
	var at := _MIDDLE + Vector2(x, i.between(-40.0, 40.0))
	var side := heading.orthogonal()
	var kind := i.whole(0, 3)
	if i.whole(0, 4) == 0:
		way.turns_onto(up)
	if kind == 1:
		for step in 6:
			way.goes_straight(at + heading * 16.0 * step + side * step, heading, 16.0)
		at += heading * 96.0 + side * 6.0
	if kind < 2:
		way.goes_straight(at, heading, i.between(100.0, 420.0))
		return way
	var run_up := i.between(0.0, 120.0)
	way.goes_straight(at, heading, run_up)
	at += heading * run_up
	var radius := i.between(24.0, 90.0)
	var turns := 1.0 if i.yes() else -1.0
	var middle := at + side * turns * radius
	if kind == 2:
		way.turns_onto(not up)
	var from := -side * turns
	var on := heading
	var places := ceili(PI * 0.5 * radius / DrivenWay.PLACES_EVERY)
	for step in places:
		var share := float(step) / float(places)
		var turned := (from * (1.0 - share) + on * share).normalized()
		var along := (on * (1.0 - share) - from * share).normalized()
		way.passes(middle + turned * radius, along)
	way.goes_straight(middle + on * radius, -from, 200.0)
	return way


func _a_her(i: Asking.Inputs) -> Array:
	var x := i.between(-320.0, 320.0)
	var at := _MIDDLE + Vector2(x, i.between(-320.0, 320.0))
	var faces := _a_bearing(i)
	var going := Vector2.ZERO
	var kind := i.whole(0, 3)
	if kind == 1:
		going = faces * Tuning.WALK_SPEED
	elif kind == 2:
		going = faces * Tuning.RUN_SPEED
	elif kind == 3:
		going = _a_bearing(i) * 90.0
	var stroller := Vector2.INF
	if i.whole(0, 4) != 0:
		stroller = at + faces * Tuning.PLAYER_BODY_RADIUS
	return [HerGround.new(at, stroller, Stroller.PRAM_BODY_RADIUS), going]


func _a_bearing(i: Asking.Inputs) -> Vector2:
	var x := i.between(-1.0, 1.0)
	return Vector2(x, i.between(-1.0, 1.0)).normalized()


func _a_crosswalk(i: Asking.Inputs, her: HerGround) -> HerCrossing:
	var up := i.yes()
	var wide := i.between(90.0, 130.0)
	var size := Vector2(wide, i.between(32.0, 360.0))
	var x := i.between(-140.0, 140.0)
	var from := her.middle() + Vector2(x, i.between(-140.0, 140.0)) - size * 0.5
	var steps_out := i.whole(0, 9) < 3
	var hers_in := 0.0
	var kind := i.whole(0, 3)
	if kind == 2:
		hers_in = i.between(0.0, 0.8)
	elif kind == 3:
		hers_in = INF
	var wants := steps_out or i.whole(0, 4) == 0
	return HerCrossing.new(Rect2(from, size if up else Vector2(size.y, size.x)), up, hers_in, wants, steps_out)


func _past_her(i: Asking.Inputs, o: Asking.Answers) -> void:
	var vehicle := VehicleFootprint.of(_VEHICLES[i.whole(0, _VEHICLES.size() - 1)])
	var way := _a_driven_way(i, vehicle)
	var drawn := _a_her(i)
	var her: HerGround = drawn[0]
	var going: Vector2 = drawn[1]
	var crossings: Array[HerCrossing] = []
	for _one in i.whole(0, 3):
		crossings.append(_a_crosswalk(i, her))
	var brakes := WayPastHer.Brakes.new(Tuning.CAR_BRAKE, CarStrategy.CAR_ZEBRA_APPROACH_BRAKE, CarStrategy.CRAWLS_AT)
	if i.whole(0, 9) < 4:
		var notices_in := i.between(74.0, 300.0) * WayPastHer.NOTICES_WITHIN
		if i.yes():
			brakes = WayPastHer.StandsAtOnce.new(notices_in)
		else:
			brakes = WayPastHer.StandsAtOnce.new(notices_in, CarStrategy.CAR_ZEBRA_APPROACH_BRAKE, CarStrategy.CRAWLS_AT)
	var answer := WayPastHer.of(way, brakes, her, going, crossings)
	var road := i.between(20.0, 250.0)
	answer.ask_to_set_off(way, her, going, road)
	o.number(answer.pace())
	o.number(answer.room())
	o.yes(answer.holds_before_the_junction())
	o.yes(answer.may_set_off())


func _berth(i: Asking.Inputs, o: Asking.Answers) -> void:
	var lattice := Lattices.game()
	var vehicle := VehicleFootprint.of(_VEHICLES[i.whole(0, _VEHICLES.size() - 1)])
	var up := i.yes()
	var section := lattice.streets(up)
	var lanes := section.road_lanes()
	var lane := section.lane(lanes[i.whole(0, lanes.size() - 1)])
	var line := (_MIDDLE.x if up else _MIDDLE.y) + i.between(-4.0, 4.0)
	var heading := (Vector2.DOWN if up else Vector2.RIGHT) * (1.0 if i.yes() else -1.0)
	var at := Vector2(line, _MIDDLE.y) if up else Vector2(_MIDDLE.x, line)
	var along := i.between(-120.0, 320.0)
	var off := i.between(-20.0, 90.0)
	var curb := lane.curb_side()
	var place := at + heading * along + (Vector2(off * curb, 0.0) if up else Vector2(0.0, off * curb))
	var faces := _a_bearing(i)
	var stroller := Vector2.INF
	if i.whole(0, 4) != 0:
		stroller = place + faces * Tuning.PLAYER_BODY_RADIUS
	var her := HerGround.new(place, stroller, Stroller.PRAM_BODY_RADIUS)
	var going := Vector2.ZERO
	if i.yes():
		going = _a_bearing(i) * i.between(0.0, Tuning.RUN_SPEED)
	var runs := i.between(-20.0, 250.0)
	o.number(LaneBerth.beside(her, vehicle, lane, up, line, at, heading, runs, going))
