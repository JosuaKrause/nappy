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

## One window in which something moves, on the front it belongs to: a child of its building, drawn right over the front.
class MovingWindow extends Node2D:
	var _drawer: FrontDrawer
	var _building: Building
	var _cell: Vector2i
	var _piece: RoomMoves.Piece = null

	func _init(drawer: FrontDrawer) -> void:
		name = "MovingWindow"
		_drawer = drawer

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

	func is_at(building: Building, cell: Vector2i) -> bool:
		return _building == building and _cell == cell

	## Shows what is seen there at `seconds`: drawn again only when that is another picture.
	func show_at(seconds: float) -> void:
		var piece := _building.seen_moving_in(_cell, seconds)
		var picture := piece.picture() if piece != null else &""
		if picture != shown():
			_piece = piece
			queue_redraw()

	## The picture it shows, or none where the front shows through.
	func shown() -> StringName:
		return _piece.picture() if _piece != null else &""

	func _draw() -> void:
		if _piece != null:
			_drawer.lay_in_a_window(self, _piece, Vector2.ZERO)

var _buildings: Array[Building]
var _view: Callable
var _drawer: FrontDrawer
var _in_view: Array[MovingWindow] = []
var _spare: Array[MovingWindow] = []
var _seconds := 0.0
var _looks_in := 0.0

## `buildings` are the city's, `view` answers the world rectangle on the screen (`func() -> Rect2`), and `drawer` is what the
## fronts are painted through.
func _init(buildings: Array[Building], view: Callable, drawer: FrontDrawer) -> void:
	name = "RoomRunner"
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_priority = 100
	_buildings = buildings
	_view = view
	_drawer = drawer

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
		_follow(view.grow(BEYOND_THE_VIEW))
	for window in _in_view:
		window.show_at(_seconds)

## The windows it runs now.
func running() -> Array[MovingWindow]:
	return _in_view

func _follow(area: Rect2) -> void:
	var stay: Array[MovingWindow] = []
	var come: Array[Callable] = []
	for building in _buildings:
		var windows := building.windows_that_may_move()
		for cell in windows:
			if not area.intersects(Rect2(building.global_position + windows[cell], _WINDOW)):
				continue
			var at := _in_view.find_custom(func(window: MovingWindow) -> bool: return window.is_at(building, cell))
			if at >= 0:
				stay.append(_in_view[at])
			else:
				come.append(func(window: MovingWindow) -> void: window.stand_at(building, cell, windows[cell]))
	for window in _in_view:
		if window not in stay:
			window.get_parent().remove_child(window)
			_spare.append(window)
	for take in come:
		var window: MovingWindow = _spare.pop_back() if not _spare.is_empty() else MovingWindow.new(_drawer)
		take.call(window)
		stay.append(window)
	_in_view = stay
