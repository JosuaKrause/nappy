extends RefCounted
## **What the old planner is asked beside a walk**: with her put to a drawn place, where each word is, what ground is kept
## off, and the way to drawn tiles and round drawn ground. It asks a planner of its own, over a stand-in for her, so that the
## walk's planner knows nothing of it.

const Asking := preload("res://game/recordings/base/asking.gd")
const Book := preload("res://game/recordings/rigs/book.gd")
## In how many places she is put each time, and how many ways are asked for from each.
const PLACES := 6
const WAYS := 4
const WORDS: Array[String] = ["mark", "task", "calm", "calm:home", "home", "tunnel", "nowhere"]

var _planner: RouteRigPlanner
var _her := Stroller.new()
var _draws: Asking.Inputs
var _map: CityMap


func _init(rig: RouteRig) -> void:
	_map = rig.get("_map") as CityMap
	_draws = Asking.Inputs.new("rigs %d" % _map.city_seed())
	var day := rig.get("_day") as DayController
	_planner = RouteRigPlanner.new(_map, rig.get("_events") as EventManager, Callable(), _her,
			rig.get("_resistance") as ResistanceDirector, day)
	_planner.start_day()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_her.free()


func ask(rig: RouteRig) -> void:
	for k in PLACES:
		var at := _a_place(k, rig)
		_her.global_position = at
		Book.say("ask", ["at", Book.place(at)])
		for word in WORDS:
			_answer(Book.place(_planner.resolve(word)))
		var away := Vector2.ZERO if _draws.bits() % 3 == 0 \
				else Vector2(_draws.between(-1.0, 1.0), _draws.between(-1.0, 1.0)).normalized()
		Book.say("ask", ["unstick", Book.place(away)])
		_answer(_places(_planner.unstick_order(away, 48.0)))
		if _draws.yes():
			Book.say("ask", ["latch"])
			_planner.latch_the_doors_round_her()
		Book.say("ask", ["ground"])
		_answer(_sum(_planner.body_clear_tiles()))
		_answer(_sum(_planner.door_tiles()))
		_answer(_circles())
		for i in WAYS:
			_ask_a_way(rig)


## Near her, near a door or a body of the day, or anywhere; not always on open ground.
func _a_place(k: int, rig: RouteRig) -> Vector2:
	var off := Vector2(_draws.between(-90.0, 90.0), _draws.between(-90.0, 90.0))
	if k == 0:
		return (rig.get("_player") as Stroller).global_position
	var plans := (rig.get("_events") as EventManager).plans()
	if k < 4 and not plans.is_empty():
		var doors := plans.filter(func(plan: EventPlan) -> bool: return plan.detains_again() and plan.is_placed())
		var from: Array = doors if k < 3 and not doors.is_empty() else plans
		var plan: EventPlan = from[_draws.whole(0, from.size() - 1)]
		if plan.is_placed():
			return plan.placed_at() + off
	return _map.tile_to_world(_a_tile()) + off * 0.2


func _a_tile() -> Vector2i:
	var size := _map.size_in_tiles()
	var tile := Vector2i.ZERO
	for i in 40:
		tile = Vector2i(_draws.whole(0, size.x - 1), _draws.whole(0, size.y - 1))
		if _map.is_open(tile):
			break
	return tile


func _ask_a_way(rig: RouteRig) -> void:
	var from := _planner.standing_tile()
	var to := _a_tile()
	if _draws.yes():
		var near := Vector2i(_draws.whole(-14, 14), _draws.whole(-14, 14))
		to = from + near
	var avoid := {}
	var round_it := "-"
	var kind := _draws.whole(0, 3)
	var events := (rig.get("_events") as EventManager).instances()
	if kind == 0 and not events.is_empty():
		var event: EventInstance = events[_draws.whole(0, events.size() - 1)]
		if not event.is_gone() and event.stance() != null:
			avoid = _planner.ground_round_body(event)
			round_it = str(Book.id_of(event))
	elif kind == 1:
		var point := _her.global_position + Vector2(_draws.between(-60.0, 60.0), _draws.between(-60.0, 60.0))
		avoid = _planner.ground_round_point(point)
		round_it = Book.place(point)
	Book.say("ask", ["way", "%d %d" % [to.x, to.y], round_it])
	_answer(Book.cells([from]))
	_answer(_sum(avoid))
	var path := _planner.plan(from, to, avoid)
	_answer(Book.cells(path))
	_answer(_places(_planner.to_world(path)))
	_answer(_sum(_planner.crossed()))


func _answer(said: String) -> void:
	Book.say("answer", [said])


func _places(of: Array[Vector2]) -> String:
	var parts := PackedStringArray()
	for point in of:
		parts.append(Book.place(point))
	return " ".join(parts)


func _circles() -> String:
	var parts := PackedStringArray()
	for circle in _planner.hazard_circles():
		parts.append("%s %s" % [Book.place(circle[0] as Vector2), Book.num(circle[1] as float)])
	return " ".join(parts)


## How many tiles there are, and one number of them all that does not go by their order.
func _sum(tiles: Dictionary) -> String:
	var sum := 0
	for tile: Vector2i in tiles:
		sum += (tile.y * 1000 + tile.x) * (tile.y * 1000 + tile.x)
	return "%d %d" % [tiles.size(), sum]
