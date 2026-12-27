extends "res://game/recordings/an-event/drives.gd"
## Lets the morning neighbor of the old game walk to the power station's door on the drawn streets, has tiles shut on his
## way and a checkpoint hut stand in it, and writes down what he was at each step. `ask.gd` asks for it with the word `walks`.
##
## `map` lines draw the streets and `station` names the door's tiles. `walk` begins a life: its name and the first way the
## old game laid. `hut` names where a hut stands and how far off he sees it, `q` somebody already in its line and `r` the step
## he leaves it, `z` the tiles shut before a step, `h` she, `x` a way out, `m` where he was stopped, `g` his way when it is
## another than before. `s` is everything asked of him, with a sum over every step so far.

const WALK_STEPS := 1200
const EVERY := 40
## A walk that ends with him leaving is followed this far into it: how he leaves is the drives' and the lives' to hold.
const LEAVING_STEPS := 20


## The way-finder, which says where a step was stopped as well as a move.
class Stepped extends Ways:
	func step(from: Vector2, by: Vector2, mover: Mover) -> Vector2:
		var moved := super(from, by, mover)
		if moved != by:
			stopped = from + moved
		return moved


func record_walks() -> PackedStringArray:
	_draw_the_streets()
	var up := _map.lattice().up()
	var across := _map.lattice().across()
	var door := Rect2i(up.end_of(1) + 3, across.start_of(1), 2, 1)
	_map.record_power_station(Rect2i(1, 0, 2, 1), Vector3i(1, 0, 0), door)
	_lines.append("station %d %d %d %d" % [door.position.x, door.position.y, door.size.x, door.size.y])
	var x := door.position.x
	var y := door.position.y
	var wide := across.width()
	var high := _map.size_in_tiles().y
	var west := Vector2i(x - 10, y)
	var sidewalk: Array[Vector2i] = [Vector2i(x - 6, y), Vector2i(x - 6, y + 1)]
	var column: Array[Vector2i] = []
	var all_but_the_far_street: Array[Vector2i] = []
	for row in high:
		column.append(Vector2i(x - 6, row))
		if row < high - wide:
			all_but_the_far_street.append(Vector2i(x - 6, row))
	var one: Array[Vector2i] = [Vector2i(x - 6, y)]
	_walk("straight", west, {})
	_walk("one-tile", west, {30: one})
	_walk("sidewalk", west, {30: sidewalk})
	_walk("no-way", west, {30: column})
	_walk("far-round", west, {30: all_but_the_far_street})
	_walk("far-start", Vector2i(3, y), {30: sidewalk})
	# A tile two ahead of him, again and again, so that he is stopped more often than he is given a way.
	_walk("again-and-again", Vector2i(x - 14, y), {}, {"shut_ahead": 45})
	_walk("other-side", Vector2i(x - 9, y + wide - 1), {})
	_walk("other-side-shut", Vector2i(x - 9, y + wide - 1), {60: [Vector2i(x - 3, y + 1), Vector2i(x - 2, y + 1)] as Array[Vector2i]})
	_walk("corner", Vector2i(up.start_px(1) / Tuning.TILE_SIZE, y + wide + 3), {})
	_walk("hut", west, {}, {"hut": Vector2i(x - 4, y)})
	_walk("hut-in-line", west, {}, {"hut": Vector2i(x - 4, y), "ahead": 420})
	_walk("hut-then-shut", west, {200: [Vector2i(x - 1, y)] as Array[Vector2i]}, {"hut": Vector2i(x - 4, y)})
	return _lines


func _walk(what: String, from: Vector2i, shut: Dictionary, more := {}) -> void:
	_last = ""
	_step = 0
	_map.clear_day_obstructions()
	var def: EventDef = Shipped.rows().by_id("neighbor")
	var where := WhereSheIs.new()
	var navigator := Stepped.new(_map)
	var surroundings := EventSurroundings.new().reading(Shipped.rows()).hearing(where).on(_map)
	surroundings.moving_by(navigator)
	var start := _map.tile_to_world(from)
	var station := StationWay.new(_map, EventInstance.mover_for(def))
	var first := station.lay_the_way(start)
	if first.size() < 2:
		printerr("walks.gd: %s has no way to begin with" % what)
		return
	_lines.append("walk %s%s" % [what, _all_of(first)])
	var holds := DoorHolds.new()
	var hut: WalkerDoorHold = null
	var other: Node2D = null
	if more.has("hut"):
		hut = WalkerDoorHold.new(_map.lattice())
		hut.stand_at(_map.tile_to_world(more["hut"]))
		var huts: Array[WalkerDoorHold] = [hut]
		holds.use(func() -> Array[WalkerDoorHold]: return huts)
		_lines.append("hut %s %s %s" % [_v(hut.stands_at()), _f(hut.seen_from()), _f(WalkerDoorHold.LANE_TOLERANCE)])
		if more.has("ahead"):
			other = Node2D.new()
			hut.join(other)
			_lines.append("q")
	var event := _made(def, start, first, surroundings)
	event.go_in_at(station, holds)
	var told := {}
	var sum := 0
	var way := first
	var her := _map.tile_to_world(from + Vector2i(4, -3))
	var leaving := 0
	for n in WALK_STEPS:
		if event.is_gone() or leaving > LEAVING_STEPS:
			break
		if event.is_on_its_way_out():
			leaving += 1
		if other != null and n == more["ahead"]:
			hut.release(other)
			_lines.append("r %d" % n)
		var tiles: Array[Vector2i] = []
		if shut.has(n):
			tiles.assign(shut[n])
		elif more.has("shut_ahead") and n % int(more["shut_ahead"]) == 30:
			tiles = [_map.world_to_tile(event.position + event._heading * 2.0 * Tuning.TILE_SIZE)]
		if not tiles.is_empty():
			_map.obstruct_tiles(1000 + n, tiles)
			var said := ""
			for tile in tiles:
				said += " %d,%d" % [tile.x, tile.y]
			_lines.append("z %d%s" % [n, said])
		_say(told, "h", n, "%s %s" % [_v(her), _v(Vector2.ZERO)])
		where.tell(her, Vector2.INF, VisibleView.around(her, null), false, true, false, null, Vector2.ZERO)
		event.source().set_her_motion(Vector2.ZERO, 0.0, 1.0)
		_step = n + 1
		navigator.found.clear()
		navigator.stopped = Vector2.INF
		event.step(STEP)
		for out in navigator.found:
			_lines.append("x %d%s" % [n, _all_of(out)])
		if navigator.stopped != Vector2.INF:
			_lines.append("m %d %s" % [n, _v(navigator.stopped)])
		var walks: PackedVector2Array = event._path.duplicate()
		if walks != way:
			way = walks
			_lines.append("g %d%s" % [n, _all_of(way)])
		var state := "%s %d" % [_state(event, her), int(event.closes_on(her))]
		sum = (str(sum) + state).hash()
		if n % EVERY == 0 or event.is_gone() or leaving == LEAVING_STEPS:
			_lines.append("s %d %d %s" % [n, sum, state])
	event.free()
	if other != null:
		other.free()
