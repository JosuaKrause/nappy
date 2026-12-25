class_name CraneLoadSprite
extends ScenerySprite
## One of the two loops of what hangs from the crane of a closed street (`CraneLoad`): the tank, which stands right behind the
## crane, whose arm is before it, or its shadow, which lies with every other on the street. It turns its pictures only while the
## scenery holds it and it is in view.

var _loop: CraneLoad.Loop
var _tint: Color
## How far below the middle of the street its node stands, in px.
var _foot: float
var _atlas: AtlasLibrary
var _drawer: SceneryDrawer
var _view: DrawnView
## Its own clock, and the number of the picture it shows.
var _now: float
var _number := 0

## Handed the loop, how far below the middle of the street it stands, what its pictures are dyed with, the seconds its clock
## begins at, the library its pictures are read from, what they are laid through and what tells whether it is in view.
func _init(loop: CraneLoad.Loop, foot: float, tint: Color, begins_at: float, library: AtlasLibrary, drawer: SceneryDrawer,
		view: DrawnView) -> void:
	_loop = loop
	_foot = foot
	_tint = tint
	_now = begins_at
	_number = loop.number_at(begins_at)
	_atlas = library
	_drawer = drawer
	_view = view

func _enter_tree() -> void:
	_atlas.acquire(_loop.page())
	material = _atlas.material_of(_loop.picture(0))

func _exit_tree() -> void:
	material = null
	_atlas.release(_loop.page())

func _process(delta: float) -> void:
	_now = fposmod(_now + delta, CraneLoad.lasts())
	var number := _loop.number_at(_now)
	if number == _number or not _view.shows(self, _reach()):
		return
	_number = number
	queue_redraw()

## Overrides ScenerySprite._apply_residence.
func _apply_residence(resident: bool) -> void:
	super(resident)
	set_process(resident)

func _draw() -> void:
	if not residence().is_resident():
		return
	_drawer.draw(self, _atlas.region_by_number(_loop.picture(_number), self), _reach(), Rect2(), _tint)

## Overrides ScenerySprite._scenery_bounds.
func _scenery_bounds() -> Rect2:
	var reach := _reach()
	return Rect2(global_position + reach.position, reach.size)

## Where its pictures lie from its own place.
func _reach() -> Rect2:
	return Rect2(-_loop.middle() - Vector2(0.0, _foot), AtlasTable.baked().native_size(_loop.picture(0)))
