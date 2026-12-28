class_name RoomRunner
extends Node
## **Runs what moves behind the windows in view**: the one owner of it for the whole city. Each such window has a node of its
## own over its front (`MovingWindow`), taken from one that has left the view, so the front is not drawn again for it and
## nothing runs or is drawn out of view. What is seen when is the house's (`Building.seen_moving_in()`), asked every frame
## for the few windows in view, after everything else has had its say: a window that goes dark is dark and still in the same
## frame.
##
## **Its time stands still with the game**, in the pause and behind the title, whatever the city does there.

## How often it looks which windows are in view, in seconds, and how far past the view it reaches so that none is late:
## she covers no such distance in that time.
const LOOKS_EVERY := 0.4
const BEYOND_THE_VIEW := 160.0
const _WINDOW := Vector2(64.0, 64.0)
## The most rooms with a loop that run at once, where more houses than usual are in view.
const MOST_ROOMS := 6
## Within how many seconds a city's time begins.
const _BEGINS_WITHIN := 3600.0

## One room near the view: its windows there, each with its picture's corner on its building, and how much it matters that it
## runs.
class RoomInView extends RefCounted:
	var building: Building
	var windows: Dictionary[Vector2i, Vector2] = {}
	var rank := 0

	func _init(of_the_building: Building) -> void:
		building = of_the_building

	func add(cell: Vector2i, corner: Vector2, matters: int) -> void:
		windows[cell] = corner
		rank = maxi(rank, matters)

## One window in which something moves, on the front it belongs to: a child of its building, drawn right over the front.
class MovingWindow extends Node2D:
	var _drawer: FrontDrawer
	var _building: Building
	var _cell: Vector2i
	var _piece: RoomMoves.Piece = null
	var _glass: WindowGlass = null
	var _shine: WindowShine = null

	## With `glass` what it shows shines as the front's lit windows do (`--window-shine`).
	func _init(drawer: FrontDrawer, glass: WindowGlass = null) -> void:
		name = "MovingWindow"
		_drawer = drawer
		_glass = glass
		if glass != null:
			_shine = WindowShine.new(glass.strength())
			add_child(_shine)

	## Puts it on the window at `cell` of `building`, whose picture has its corner at `corner` there.
	func stand_at(building: Building, cell: Vector2i, corner: Vector2) -> void:
		_building = building
		_cell = cell
		if get_parent() != building:
			if get_parent() != null:
				get_parent().remove_child(self)
			building.add_child(self)
		position = corner
		reset_physics_interpolation()
		if _shine != null:
			_piece = null
			_shine.lay([] as Array[WindowGlass.Pane])
			queue_redraw()

	func is_at(building: Building, cell: Vector2i) -> bool:
		return _building == building and _cell == cell

	## Shows what is seen there at `seconds`: drawn again only when that is another picture.
	func show_at(seconds: float) -> void:
		var piece := _building.seen_moving_in(_cell, seconds)
		var picture := piece.picture() if piece != null else &""
		if picture != shown():
			_piece = piece
			queue_redraw()
			if _shine != null:
				_shine_on(piece)

	func _shine_on(piece: RoomMoves.Piece) -> void:
		var panes: Array[WindowGlass.Pane] = []
		if piece != null:
			var pane := _glass.of_a_piece(_building.lit_window_at(_cell), piece)
			if pane != null:
				panes.append(pane)
		_shine.lay(panes)

	## The picture it shows, or none where the front shows through.
	func shown() -> StringName:
		return _piece.picture() if _piece != null else &""

	func _draw() -> void:
		if _piece != null:
			_drawer.lay_in_a_window(self, _piece, Vector2.ZERO)

var _buildings: Array[Building]
var _view: Callable
var _drawer: FrontDrawer
var _glass: WindowGlass
var _in_view: Array[MovingWindow] = []
var _spare: Array[MovingWindow] = []
var _seconds := 0.0
var _looks_in := 0.0

## `buildings` are the city's, `view` answers the world rectangle on the screen (`func() -> Rect2`), and `drawer` is what the
## fronts are painted through. Its time begins at `began` seconds (`begins_in()`). `glass` is handed where lit
## windows shine, so that what moves behind one shines with it.
func _init(buildings: Array[Building], view: Callable, drawer: FrontDrawer, began := 0.0,
		glass: WindowGlass = null) -> void:
	name = "RoomRunner"
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_priority = 100
	_buildings = buildings
	_view = view
	_drawer = drawer
	_glass = glass
	_seconds = began

## When the time of the city of `city_seed` begins. The houses round her home are the same in every run, so with one
## beginning for all their lights would go on in the same second each time.
static func begins_in(city_seed: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("rooms:%d" % city_seed)
	return rng.randf() * _BEGINS_WITHIN

func _exit_tree() -> void:
	for window in _spare:
		window.queue_free()
	_spare.clear()

func _process(delta: float) -> void:
	_seconds += delta
	_looks_in -= delta
	if _looks_in <= 0.0:
		_looks_in = LOOKS_EVERY
		var view: Rect2 = _view.call()
		_follow(view.grow(BEYOND_THE_VIEW), view)
	for window in _in_view:
		window.show_at(_seconds)

func _follow(area: Rect2, view: Rect2) -> void:
	var stay: Array[MovingWindow] = []
	var come: Array[Callable] = []
	for seen in _rooms_to_run(area, view):
		for cell in seen.windows:
			var at := _in_view.find_custom(func(window: MovingWindow) -> bool: return window.is_at(seen.building, cell))
			if at >= 0:
				stay.append(_in_view[at])
			else:
				come.append(func(window: MovingWindow) -> void: window.stand_at(seen.building, cell, seen.windows[cell]))
	for window in _in_view:
		if window not in stay:
			window.get_parent().remove_child(window)
			_spare.append(window)
	for take in come:
		var window: MovingWindow = _spare.pop_back() if not _spare.is_empty() else MovingWindow.new(_drawer, _glass)
		take.call(window)
		stay.append(window)
	_in_view = stay

## The rooms with a window in `area`, at most `MOST_ROOMS` of those with a loop: first the ones already running in `view`,
## then the others in it, then those round it. A room that is left out is as the front has it.
func _rooms_to_run(area: Rect2, view: Rect2) -> Array[RoomInView]:
	var found: Array[RoomInView] = []
	for building in _buildings:
		var windows := building.windows_that_may_move()
		var rooms: Dictionary[Vector2i, RoomInView] = {}
		for cell in windows:
			var place := Rect2(building.global_position + windows[cell], _WINDOW)
			if not area.intersects(place):
				continue
			var first := building.first_window_of_the_room_at(cell)
			if not rooms.has(first):
				rooms[first] = RoomInView.new(building)
				found.append(rooms[first])
			var runs := _in_view.any(func(window: MovingWindow) -> bool: return window.is_at(building, cell))
			rooms[first].add(cell, windows[cell], 0 if not view.intersects(place) else 2 if runs else 1)
	found.sort_custom(func(one: RoomInView, other: RoomInView) -> bool: return one.rank > other.rank)
	var running: Array[RoomInView] = []
	var loops := 0
	for room in found:
		if not room.building.is_only_a_light(room.windows.keys()[0]):
			loops += 1
			if loops > MOST_ROOMS:
				continue
		running.append(room)
	return running
