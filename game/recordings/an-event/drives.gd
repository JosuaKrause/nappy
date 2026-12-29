extends "res://game/recordings/an-event/lives.gd"
## Lets the vehicles of the old game drive on drawn streets, past her, round corners, at a red light, among cars and on by
## legs, and writes down what each was. `ask.gd` asks for it with the word `drives` or `drives-large`.
##
## `map` lines draw the streets. `drive` begins a life: the row, what happens, and its route. Then, each with its step and
## only where it is another than before: `h` she (place, going), `c` the crowd's cars and who holds which junction,
## `i` and `j` what the investigation says before and after the step (it runs its route, stands for her, has noticed her), `a` what the way past her answered, `b` how far
## over it is to keep, stretch by stretch, `l` a leg it was given, `x` a way out, `f` that its men are
## back, `m` where it was stopped
## as it was set on its route again, `w` that it is sent off by a way, `k` that it was saved and made anew. `s` is everything asked of it, with a sum over every step so far; in the
## large set each step has one.

const DRIVE_STEPS := 420
## The street up the map that has the lights, as the new game's test lays it.
const MAIN := 5
const SMALL_ROWS := ["police_patrol", "fire_truck", "abduction"]

## The old car, which says what it asked and was answered.
class Watched extends EventCarDriving:
	var asked := PackedStringArray()
	var answer := ""
	var berths := ""

	func _asks_its_way(at: Vector2) -> WayPastHer:
		var said := super(at)
		answer = "%s %s %d %d" % [_f(said.pace()), _f(said.room()), int(said.holds_before_the_junction()), int(said.may_set_off())]
		if _touch == null or not _known or not drives_its_route():
			return said
		var her := _where.ground()
		var street := _map.lattice().widest_street_px()
		var half := _touch.reach()
		var sees := Tuning.CAR_JUNCTION_SIGHT + street + GiveWay.CAR_ZEBRA_WAIT_RADIUS + half
		var warns := _course.speed() * _warning
		if not _touch.is_out_of_reach(at, her, sees + GiveWay.CAR_ZEBRA_WAIT_RADIUS, 0.0):
			asked.append(_said_of(_route.its_way(at, sees, street + half)))
		if _standing and not _touch.is_out_of_reach(at, her, warns, _where.going().length() * VehicleTouch.SEES_HER_COME):
			asked.append(_said_of(_route.its_way(at, warns, street + half)) + _f(warns))
		return said

	func _berth_for_her(at: Vector2) -> float:
		berths = ""
		var by := super(at)
		if by <= 0.0:
			return by
		# Every stretch before the one that answered leaves her clear.
		var sees := maxf(Tuning.CAR_JUNCTION_SIGHT + _map.lattice().widest_street_px(), _course.speed() * _warning)
		var before := 0
		for piece in _route.its_way(at, sees, 0.0).pieces():
			var heading := piece.heading()
			if maxf(absf(heading.x), absf(heading.y)) < 0.99:
				continue
			if _by(piece, heading) > 0.0:
				break
			before += 1
		berths = "%d %s" % [before, _f(by)]
		return by

	func _by(piece: DrivenWay.Piece, heading: Vector2) -> float:
		var up := absf(heading.y) > absf(heading.x)
		var street := _map.lattice().streets(up)
		var from := piece.place(0.0)
		var lane := CrowdLanes.road_lane(street, heading.y if up else heading.x)
		for offset in street.road_lanes():
			if street.lane(offset).holds(street.into_px(from.x if up else from.y)):
				lane = offset
		return LaneBerth.beside(_where.ground(), _row.vehicle_ground(), street.lane(lane), up,
				CrowdLanes.lane_centre(street, street.index_at_px(from.x if up else from.y), lane), from, heading, piece.length(), _where.going())

	func _said_of(way: DrivenWay) -> String:
		var words := PackedStringArray([_f(way.length()), _f(way.turns_after())])
		for piece in way.pieces():
			words.append("%s %s %s" % [_v(piece.place(0.0)), _v(piece.heading()), _f(piece.length())])
		return " ".join(words)

	static func _f(x: float) -> String:
		var bytes := PackedByteArray()
		bytes.resize(8)
		bytes.encode_double(0, x)
		bytes.reverse()
		return bytes.hex_encode()

	static func _v(at: Vector2) -> String:
		var bytes := PackedByteArray()
		bytes.resize(8)
		bytes.encode_float(0, at.y)
		bytes.encode_float(4, at.x)
		bytes.reverse()
		return bytes.hex_encode()

## The legs of the day, which says each it gives.
class Legs extends WayOn:
	var given: Array[PackedVector2Array] = []
	func next_leg(row: EventDef, at: Vector2, heading: Vector2, her: Vector2) -> PackedVector2Array:
		return _said(at, heading, super(row, at, heading, her))
	func leg_to_leave_by(row: EventDef, at: Vector2, heading: Vector2, her: Vector2) -> PackedVector2Array:
		return _said(at, heading, super(row, at, heading, her))
	func _said(at: Vector2, heading: Vector2, leg: PackedVector2Array) -> PackedVector2Array:
		given.append(PackedVector2Array([at, heading]) + leg)
		return leg

## The way-finder, which says each way out it gives.
class Ways extends Navigator:
	var found: Array[PackedVector2Array] = []
	func way_out(from: Vector2, her: Vector2, beyond: float, mover: Mover, avoid := Rect2i()) -> PackedVector2Array:
		found.append(super(from, her, beyond, mover, avoid))
		return found[-1]
	var stopped := Vector2.INF
	func move_to(from: Vector2, to: Vector2, mover: Mover) -> Vector2:
		var reached := super(from, to, mover)
		if reached != to:
			stopped = reached
		return reached

var _map: CityMap
var _is_large := false


func record_drives(which: String) -> PackedStringArray:
	_is_large = which == "drives-large"
	_draw_the_streets()
	for def: EventDef in Shipped.rows().all():
		if def.drives() and (_is_large or SMALL_ROWS.has(def.id())):
			_drive_all_of(def)
	for def: EventDef in Shipped.rows().all():
		if def.drives() and (_is_large or SMALL_ROWS.has(def.id())) or def.id() in ["cyclist", "street_musician_walk"]:
			_ask_for_legs(def)
	return _lines


## `leg` is one leg asked for: the row, where, the way, where she is, by which arm alone (0,0 for any), and its places.
## Before it a `turn` for each arm of the box it comes to: the arm, where the turn begins, its length and its places.
func _ask_for_legs(def: EventDef) -> void:
	var navigator := Navigator.new(_map)
	var legs := WayOn.new(_map, navigator, ThroughRoads.over(_map, Mover.vehicle()))
	var up := _map.lattice().up()
	for index: int in ([0, 2, 5] if not _is_large else range(0, 11)):
		for street: int in ([0, 1] if not _is_large else [0, 1, 2]):
			for way: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
				var across := _map.lattice().across()
				var at := Vector2(up.start_px(index) + up.width_px() + 70.0, _lane(false, street, way.x)) if way.y == 0 \
						else Vector2(_lane(true, index, way.y), across.start_px(street) + across.width_px() + 70.0)
				if not _map.in_bounds(_map.world_to_tile(at)):
					continue
				if not def.keeps_to_the_carriageway() and _is_at_the_edge(index, street, way):
					# Where the city ends the way-finder cuts it, and that is its own.
					continue
				_say_the_turns(def, at, way)
				for her: Vector2 in [at + Vector2(200.0, 150.0), at - Vector2(200.0, 150.0), Vector2.INF]:
					_lines.append("leg %s %s %s %s 0,0%s" % [def.id(), _v(at), _v(Vector2(way)), _v(her),
							_all_of(legs.next_leg(def, at, Vector2(way), her))])
				if def.keeps_to_the_carriageway():
					var out := Vector2(way.y, way.x)
					_lines.append("leg %s %s %s %s %d,%d%s" % [def.id(), _v(at), _v(Vector2(way)), _v(at), int(out.x), int(out.y),
							_all_of(legs.leg_out_by(def, at, Vector2(way), out, at))])


func _is_at_the_edge(index: int, street: int, way: Vector2i) -> bool:
	return index == 0 and way == Vector2i.LEFT or street == 0 and way == Vector2i.UP


func _say_the_turns(def: EventDef, at: Vector2, way: Vector2i, further := true) -> void:
	if not def.keeps_to_the_carriageway():
		return
	var lattice := _map.lattice()
	var vertical := way.y != 0
	var corridor := CrowdLanes.corridor_at(lattice.streets(vertical), at.x if vertical else at.y)
	var from := JunctionBoxes.behind(lattice.cross_streets(vertical), at.y if vertical else at.x, way.x + way.y > 0)
	var box := (Vector2i(corridor, from) if vertical else Vector2i(from, corridor)) + way
	var ground := def.turns_on()
	for out: Vector2i in [Vector2i(way.y, way.x), Vector2i(-way.y, -way.x), way]:
		if out == way:
			if further:
				var edge := JunctionBoxes.exit(lattice.cross_streets(vertical), box.y if vertical else box.x, way.x + way.y > 0)
				_say_the_turns(def, Vector2(at.x, edge) if vertical else Vector2(edge, at.y), way, false)
			continue
		var turning := float(out.x + out.y)
		var direction := float(way.x + way.y)
		var out_street := lattice.streets(out.y != 0)
		var joins := CrowdLanes.road_lane(out_street, turning)
		var lane := CrowdLanes.lane_centre(out_street, box.x if out.y != 0 else box.y, joins)
		var said := "turn %s %s %s %d,%d %d,%d" % [def.id(), _v(at), _v(Vector2(way)), box.x, box.y, out.x, out.y]
		var ends := Vector2.ZERO
		if LongTurn.is_for(ground):
			var own := lattice.streets(vertical)
			var over := turning != own.lane(CrowdLanes.road_lane(own, direction)).curb_side()
			var points := LongTurn.new(lattice.ground_rule().drawn(), vertical, direction, at.x if vertical else at.y, lane,
					turning, over).points()
			said += " %s%s" % [_f(0.0), _all_of(points)]
			ends = points[-1]
		else:
			var turn := CarTurn.into_an_arm(lattice, vertical, direction, box.x if vertical else box.y, at.x if vertical else at.y,
					box.y if vertical else box.x, joins, turning, box, ground)
			said += " %s" % _f(turn.length())
			said += " " + _v(Vector2(at.x, turn.entry_point_along()) if vertical else Vector2(turn.entry_point_along(), at.y))
			for i in range(1, 5):
				said += " " + _v(turn.point_at(turn.length() * float(i) / 4.0))
		_lines.append(said)
		if further:
			var edge := JunctionBoxes.exit(lattice.cross_streets(out.y != 0), box.y if out.y != 0 else box.x, turning > 0.0)
			_say_the_turns(def, Vector2(lane if not LongTurn.is_for(ground) else ends.x, edge) if out.y != 0
					else Vector2(edge, lane if not LongTurn.is_for(ground) else ends.y), out, false)


func _draw_the_streets() -> void:
	var lattice := Lattices.game()
	var up := lattice.up()
	var across := lattice.across()
	var size := Vector2i(lattice.map_tiles().x, across.period() * 2 + across.width())
	_map = CityMap.new(lattice, size)
	_map.lay_main_road(MAIN)
	for y in size.y:
		var row := ""
		for x in size.x:
			var ox := up.offset_at(x)
			var oy := across.offset_at(y)
			var letter := "#"
			if ox >= 0 and oy >= 0:
				letter = "=" if up.is_road(ox) == across.is_road(oy) and up.is_road(ox) else ("x" if up.is_road(ox) or across.is_road(oy) else ".")
			elif oy >= 0:
				letter = "=" if across.is_road(oy) else "."
			elif ox >= 0:
				letter = "=" if up.is_road(ox) else "."
			row += letter
			# Something solid in a lane of the first street across, halfway down two of its blocks.
			if oy == across.road_lanes()[1] and y < across.period() and x in [up.start_of(3) - 5, up.start_of(6) - 5]:
				letter = "#"
				row = row.left(-1) + letter
			var kind: GameEnums.TileType = {"#": GameEnums.TileType.BUILDING, ".": GameEnums.TileType.SIDEWALK,
					"=": GameEnums.TileType.ROAD, "x": GameEnums.TileType.CROSSING}[letter]
			_map.set_tile(Vector2i(x, y), kind)
		_lines.append("map " + row)


func _lane(vertical: bool, index: int, way: float) -> float:
	var street := _map.lattice().streets(vertical)
	return CrowdLanes.lane_centre(street, index, CrowdLanes.road_lane(street, way))


func _drive_all_of(def: EventDef) -> void:
	var up := _map.lattice().up()
	var y := _lane(false, 1, 1.0)
	var start := up.start_px(1) + up.width_px() + 40.0
	var from := Vector2(start, y)
	var straight := PackedVector2Array([from, from + Vector2(1500.0, 0.0)])
	var curb := _map.lattice().across().start_px(1) + _map.lattice().across().width_px()
	var aside := Vector2(start + 520.0, curb - 6.0)
	_drive(def, "away", straight, [[0, aside, 0.0]])
	_drive(def, "ahead", straight, [[0, Vector2(start + 330.0, y), 0.0], [150, aside, 60.0]])
	_drive(def, "steps-out", straight, [[0, Vector2(start + 260.0, y + 62.0), 0.0], [70, Vector2(start + 260.0, y - 10.0), 90.0],
			[260, Vector2(start + 260.0, y + 90.0), 90.0]])
	for off: float in [22.0, 30.0, 38.0]:
		_drive(def, "curb-%d" % int(off), straight, [[0, Vector2(start + 300.0, y + off), 0.0]])
	_drive(def, "saved", straight, [[0, Vector2(start + 330.0, y + 30.0), 0.0]], {"saved": 97})
	_drive(def, "for-its-men", straight, [[0, Vector2(start + 360.0, y), 0.0], [250, aside, 60.0]], {"back": 200})
	var before := Vector2(up.start_px(MAIN) - 330.0, y)
	for late: float in [0.0, 9.0]:
		_drive(def, "light-%d" % int(late), PackedVector2Array([before, before + Vector2(1100.0, 0.0)]),
				[[0, before + Vector2(60.0, 200.0), 0.0]], {"late": late})
	for out: Vector2i in [Vector2i.DOWN, Vector2i.UP]:
		var turn := WayOn.through(_map, from, Vector2i.RIGHT, Vector2i(2, 1), out, def.turns_on())
		if turn.size() < 2:
			continue
		var on := turn.duplicate()
		on.append(turn[-1] + Vector2(out) * 260.0)
		var box := Vector2(up.start_px(2), _map.lattice().across().start_px(1))
		_drive(def, "corner-%d" % out.y, on, [[0, box + Vector2(-60.0, -90.0), 0.0]])
		_drive(def, "corner-saved-%d" % out.y, on, [[0, box + Vector2(-60.0, -90.0), 0.0]], {"saved": 210})
		_drive(def, "corner-crossed-%d" % out.y, on, [[0, box + Vector2(-20.0, 100.0 * out.y + 80.0), 0.0],
				[60, box + Vector2(240.0, 100.0 * out.y + 80.0), 60.0]])
	_drive(def, "legs", PackedVector2Array([from, from + Vector2(260.0, 0.0)]), [[0, aside, 0.0], [120, aside + Vector2(900.0, 0.0), 80.0]],
			{"legs": true})
	_drive(def, "sent-off", straight, [[0, aside, 0.0]], {"way": PackedVector2Array([from + Vector2(160.0, 0.0), from + Vector2(300.0, 0.0)])})
	_drive(def, "sent-nowhere", straight, [[0, aside, 0.0]], {"way": PackedVector2Array()})
	if def.vehicle_ground() != null and LongTurn.is_for(def.vehicle_ground()) and def.drives_at_its_real_size():
		var queue := [[from + Vector2(300.0, 0.0), Vector2.RIGHT, 30.0]]
		_drive(def, "queue", straight, [[0, aside, 0.0]], {"cars": queue})
		var crossing := [[Vector2(_lane(true, 2, 1.0), y - 20.0), Vector2.DOWN, 4.0]]
		_drive(def, "crossed-by-a-car", straight, [[0, aside, 0.0]], {"cars": crossing})


func _drive(def: EventDef, what: String, route: PackedVector2Array, walk: Array, more := {}) -> void:
	_last = ""
	_step = 0
	var where := WhereSheIs.new()
	var lights := TrafficSignals.new(_map)
	lights.advance(more.get("late", 0.0))
	var share := _map.road_share()
	share.boxes_taken()
	share.boxes_cleared()
	var none: Array[RoadShare.Car] = []
	share.tell(none, {})
	var navigator := Ways.new(_map)
	var surroundings := EventSurroundings.new().reading(Shipped.rows()).hearing(where).on(_map).stopping_at(lights)
	surroundings.moving_by(navigator)
	var legs := Legs.new(_map, navigator, ThroughRoads.over(_map, Mover.vehicle()))
	var event := _made(def, route[0], route, surroundings)
	var car := _watch(event)
	if more.has("legs"):
		event.go_on_by(legs)
	var words := PackedStringArray()
	for at in route:
		words.append(_v(at))
	_lines.append("drive %s %s %s %d %s" % [def.id(), what, _f(more.get("late", 0.0)), int(more.has("legs")), " ".join(words)])
	var told := {}
	var sum := 0
	var her: Vector2 = walk[0][1]
	for n in DRIVE_STEPS:
		if event.is_gone():
			break
		if n == more.get("saved", -1):
			var saved := event.save()
			_lines.append("k %d %s %s" % [n, _f(saved.age()), _f(saved.travelled())])
			event.free()
			event = _made(def, route[0], route, surroundings)
			car = _watch(event)
			navigator.stopped = Vector2.INF
			event.restore(saved)
			if navigator.stopped != Vector2.INF:
				# It is set on its route from where that begins, and round a corner a house lies between.
				_lines.append("m %d %s" % [n, _v(navigator.stopped)])
		var it := event._composed.investigation()
		if n == more.get("back", -1) and it:
			it._officers_owed = 0
		if more.has("way") and n == 60:
			event.leave_along(more["way"])
			_lines.append("w %d%s" % [n, _all_of(more["way"])])
		var before := her
		for leg: Array in walk:
			if n >= leg[0]:
				her = before.move_toward(leg[1], float(leg[2]) * STEP) if leg[2] > 0.0 else leg[1]
		var going := Vector2.ZERO if n == 0 else (her - before) / STEP
		_say(told, "h", n, "%s %s" % [_v(her), _v(going)])
		var cars: Array[RoadShare.Car] = []
		var held := {}
		var line := ""
		for one: Array in more.get("cars", []):
			var place: Vector2 = one[0] + one[1] * float(one[2]) * STEP * n
			var half := VehicleFootprint.of(VehicleFootprint.CROWD_CAR).half_extents(one[1])
			cars.append(RoadShare.Car.new(place, one[1], half))
			line += " %s %s %s" % [_v(place), _v(one[1]), _v(half)]
			var box := _map.lattice().junction_at(_map.world_to_tile(place))
			if box.x >= 0:
				held[box] = RoadShare.HELD_UP if absf(one[1].y) > 0.5 else RoadShare.HELD_ACROSS
				line += " %d,%d,%d" % [box.x, box.y, held[box]]
		share.tell(cars, held)
		_say(told, "c", n, line.strip_edges())
		where.tell(her, Vector2.INF, VisibleView.around(her, null), false, true, false, null, going)
		event.source().set_her_motion(going, 0.0, 1.0)
		var stood := it != null and it._investigated
		if it:
			_say(told, "i", n, "%d %d" % [int(it.runs_its_route()), int(it.stands_for_her())])
		lights.advance(STEP)
		_step = n + 1
		legs.given.clear()
		navigator.found.clear()
		car.asked.clear()
		car.answer = _f(INF)
		event.step(STEP)
		_say(told, "a", n, car.answer)
		_say(told, "b", n, car.berths)
		for leg in legs.given:
			_lines.append("l %d%s" % [n, _all_of(leg)])
		for way in navigator.found:
			_lines.append("x %d%s" % [n, _all_of(way)])
		if it:
			_say(told, "j", n, "%d %d %d" % [int(it.runs_its_route()), int(it.stands_for_her()), int(not event.is_waiting())])
			if it._investigated and not stood:
				_lines.append("f %d %s" % [n, _f(def.notice_within())])
		var state := "%s %d %s %s %s" % [_state(event, her), int(event.closes_on(her)), str("|".join(car.asked).hash()),
				str(share.boxes_taken()).replace(" ", ""), _cleared(share)]
		sum = (str(sum) + state).hash()
		if _is_large or n % 60 == 0 or n == DRIVE_STEPS - 1:
			_lines.append("s %d %d %s" % [n, sum, state])
	event.free()


func _cleared(share: RoadShare) -> String:
	var said := PackedStringArray()
	var cleared := share.boxes_cleared()
	for box: Vector2i in cleared:
		said.append("%d,%d:%s" % [box.x, box.y, _v(cleared[box])])
	return "[" + ";".join(said) + "]"


func _all_of(places: PackedVector2Array) -> String:
	var said := ""
	for at in places:
		said += " " + _v(at)
	return said


func _say(told: Dictionary, sort: String, step: int, what: String) -> void:
	if told.get(sort, "") != what:
		told[sort] = what
		_lines.append(("%s %d %s" % [sort, step, what]).strip_edges())


## Puts the car that tells in the place of the event's own, as it is.
func _watch(event: EventInstance) -> Watched:
	var old := event._composed._car
	var car := Watched.new(old._figure, old._where, old._row, old._course, old._map, old._route, old._investigation,
			old._move, old._lights)
	if old._berth != null:
		car._berth = old._berth
		car._route.keep_over_by(old._berth)
	event._composed._car = car
	event._composed._ticking[event._composed._ticking.find(old)] = car
	if event._composed._investigation != null:
		event._composed._investigation.take_its_car(car)
	return car


## Nothing is a turn of its own here: what the investigation made of it is said by `i`, `j` and `f`.
func _listen(_event: EventInstance) -> void:
	pass
