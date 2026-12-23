class_name HouseFront
extends RefCounted
## **The front of one house, put together from the kit's parts** (`CityKit`): which part is laid where, in
## the order they cover each other (`laid()`). `Building` chooses what its front has (its windows, its door,
## its shops, its fire escapes, what is pasted on it) and hands it over; this knows how a front is laid and
## nothing of why a house has what it has. A value: made for one drawing of the front, with no scene.
##
## **Places are measured from the front's foot**, the west end of the wall's ground line, x to the east and
## y down the screen, as `FrontGrid`'s are.
##
## **The order** (docs/todo/2026-12-14-sandy-penguin/plan.md, section 13): the bricks, the stone at the foot,
## a band at each floor's line, the rain pipes, the dark line down each side, the whole windows, what is carved in a public
## building's wall, the roof's ledge with its shade on them; then what stands out farther than the ledge or stains it, from the burnt
## windows to the ground floor's doors and shops; what is pasted and sprayed on the ground floor; and the
## fire escapes before all of it. **A public building's smooth stone** (`PublicFront`) lies on the bricks, with its own foot
## and its own line over it in place of the band there, and the stone round a window right after that window.

## How many bays and floors the bricks' picture covers.
const _BRICK_BAYS := 4
const _BRICK_FLOORS := 3

## One part of the front: which, where its ground point lies, in what color, and what of it shows.
class Laid extends RefCounted:
	var _part: CityKit.Part
	var _at: Vector2
	var _color: Color
	var _between := Vector2.ZERO
	var _height := INF

	func _init(which: CityKit.Part, ground_point: Vector2, between: Vector2, tint := Color.WHITE,
			height := INF) -> void:
		_part = which
		_at = ground_point
		_between = between
		_color = tint
		_height = height

	## The kit's part.
	func part() -> CityKit.Part:
		return _part

	## Where its ground point lies, from the front's foot.
	func at() -> Vector2:
		return _at

	## The color its picture is multiplied by.
	func color() -> Color:
		return _color

	## The piece of its picture, `size` px large, that shows: no more than lies on the wall between the two
	## ends it is cut at, and of the bricks no more than the wall's height.
	func piece(size: Vector2) -> Rect2:
		var shown := _part.piece_on_a_house(size, _at.x - _between.x, _between.y - _between.x)
		var top := maxf(shown.position.y, _part.ground_point().y - _height)
		return Rect2(shown.position.x, top, shown.size.x, size.y - top)

var _grid: FrontGrid
var _width: float
var _floors: int
var _from_floor := 0
var _color := Color.WHITE
var _burnt := false
var _ledge: Array[Vector2] = []
var _pipes: Array[bool] = []
var _windows: Dictionary[Vector2i, CityKit.Part] = {}
var _ground_floor: Dictionary[int, CityKit.Part] = {}
var _stone: PublicFront = null
var _on_the_wall: Array[Laid] = []
var _escapes: Dictionary[int, Array] = {}

## A front `width` px wide and `floors` floors high, divided by `grid`, its bricks in `color`.
func _init(grid: FrontGrid, width: float, floors: int, color: Color) -> void:
	_grid = grid
	_width = width
	_floors = floors
	_color = color
	_ledge = [Vector2(0.0, width)]

# ------------------------------------------------------------------- built with ---

## The front after a fire: its stone, its pipes and its ledge burnt.
func after_a_fire() -> HouseFront:
	_burnt = true
	return self

## A front whose floors under `level` lie behind another house's roof, so no wall is laid there.
func seen_from_floor(level: int) -> HouseFront:
	_from_floor = level
	return self

## The stretches of the wall's head with a ledge, each its west and its east end: all of it unless told.
func with_a_ledge_along(stretches: Array[Vector2]) -> HouseFront:
	_ledge = stretches
	return self

## The ends with a rain pipe down them, false for the west one and true for the east one.
func with_pipes(ends: Array[bool]) -> HouseFront:
	_pipes = ends
	return self

## The windows, each by its bay and its floor.
func with_windows(windows: Dictionary[Vector2i, CityKit.Part]) -> HouseFront:
	_windows = windows
	return self

## What the ground floor has besides windows, each by its first bay.
func with_a_ground_floor(parts: Dictionary[int, CityKit.Part]) -> HouseFront:
	_ground_floor = parts
	return self

## What of stone a public building wears, null for a house.
func wearing(stone: PublicFront) -> HouseFront:
	_stone = stone
	return self

## What is pasted and sprayed on the ground floor, in the order it is laid.
func with_on_the_wall(laid_there: Array[Laid]) -> HouseFront:
	_on_the_wall = laid_there
	return self

## The fire escapes, each by its first bay with its pieces from the lowest landing up.
func with_escapes(escapes: Dictionary[int, Array]) -> HouseFront:
	_escapes = escapes
	return self

# --------------------------------------------------------------------- asked for ---

## Every part of the front, in the order it is laid.
func laid() -> Array[Laid]:
	var found: Array[Laid] = []
	_lay_the_wall(found)
	_lay_the_windows(found, false)
	if _stone != null:
		found.append_array(_stone.in_the_wall(_burnt))
	var edge := CityKit.Strip.NOTCHED if _stone != null and _stone.is_notched() else CityKit.Strip.LEDGE
	for stretch in _ledge:
		for bay in ceili(_width / _grid.bay_width()):
			var west := bay * _grid.bay_width()
			if west < stretch.y and west + _grid.bay_width() > stretch.x:
				found.append(Laid.new(CityKit.strip(edge, _burnt, bay), _on_floor(bay, _floors), stretch))
	_lay_the_windows(found, true)
	if _stone != null:
		found.append_array(_stone.on_the_ledge(_burnt))
	for bay in _ground_floor:
		found.append(_one(_ground_floor[bay], _on_floor(bay, 0)))
	found.append_array(_on_the_wall)
	found.append_array(standing_out())
	return found

## The fire escapes' pieces, in the order they are laid: what a fire in the windows burns behind.
func standing_out() -> Array[Laid]:
	var found: Array[Laid] = []
	for bay in _escapes:
		var level := 1
		var pieces: Array[CityKit.Part] = []
		pieces.assign(_escapes[bay])
		for piece in pieces:
			found.append(_one(piece, _on_floor(bay, level)))
			level = mini(level + 1, _floors - 1)
	return found

# ------------------------------------------------------------------------- parts ---

func _lay_the_wall(found: Array[Laid]) -> void:
	var bays := ceili(_width / _grid.bay_width())
	for level in range(_from_floor, _floors, _BRICK_FLOORS):
		for bay in range(0, bays, _BRICK_BAYS):
			found.append(Laid.new(CityKit.bricks(), _on_floor(bay, level), _ends(), _color,
					mini(_BRICK_FLOORS, _floors - level) * _grid.floor_height()))
	_lay_smooth_stone(found, bays)
	for bay in bays:
		if _from_floor == 0:
			_on_bricks(found, CityKit.strip(CityKit.Strip.FOOT, _burnt), bay, 0)
		for level in range(maxi(1, _from_floor), _floors):
			_on_bricks(found, CityKit.strip(CityKit.Strip.BAND, _burnt, bay + level), bay, level - 1)
	for level in range(_from_floor, _floors):
		for east in _pipes:
			if level > 0 or not _a_shop_is_at_the_end(east):
				_lay_at_the_end(found, CityKit.pipe(level == 0, _burnt), east, level)
		for east: bool in [false, true]:
			_lay_at_the_end(found, CityKit.edge(), east, level)
	_lay_the_stones_foot(found, bays)

## The floors of smooth stone, and at the uppermost of them the line where the brick begins.
func _lay_smooth_stone(found: Array[Laid], bays: int) -> void:
	for stretch in _stone_stretches():
		for level in _stone.stone_floors():
			for bay in range(0, bays, _BRICK_BAYS):
				_on_stone(found, CityKit.smooth_stone(_burnt), bay, level, stretch)
		for bay in bays:
			_on_stone(found, CityKit.stone_strip(_stone.line_over_the_stone(), _burnt), bay, _stone.stone_floors() - 1, stretch)

## The stones of its corners and, after them, its round foot, which stands out farther and runs on under them.
func _lay_the_stones_foot(found: Array[Laid], bays: int) -> void:
	for stretch in _stone_stretches():
		if _stone.has_corner_stones():
			for level in _stone.stone_floors():
				for east: bool in [false, true]:
					_lay_at_the_end(found, CityKit.corner_stones(east, _burnt), east, level)
		for bay in bays:
			_on_stone(found, CityKit.stone_strip(CityKit.StoneStrip.ROUND_FOOT, _burnt), bay, 0, stretch)

func _stone_stretches() -> Array[Vector2]:
	return _stone.stone_stretches() if _stone != null and _stone.stone_floors() > 0 else [] as Array[Vector2]

## Lays `part` from `bay` on, on floor `level`, as much of it as lies in `stretch`.
func _on_stone(found: Array[Laid], part: CityKit.Part, bay: int, level: int, stretch: Vector2) -> void:
	var at := _on_floor(bay, level)
	if at.x < stretch.y and at.x + part.bays() * _grid.bay_width() > stretch.x:
		found.append(Laid.new(part, at, stretch))

## Lays `part` in `bay` on floor `level`, but where the wall there is smooth stone.
func _on_bricks(found: Array[Laid], part: CityKit.Part, bay: int, level: int) -> void:
	if _stone != null and level < _stone.stone_floors():
		var middle := _grid.width_of(bay) + 1.0
		for stretch in _stone.stone_stretches():
			if middle > stretch.x and middle < stretch.y:
				return
	found.append(_one(part, _on_floor(bay, level)))

func _lay_at_the_end(found: Array[Laid], part: CityKit.Part, east: bool, level: int) -> void:
	found.append(_one(part, Vector2(part.at_the_end(east, _width), -level * _grid.floor_height())))

## Whether the ground floor's part at one end of the house is two bays wide: a pipe ends on its roof.
func _a_shop_is_at_the_end(east: bool) -> bool:
	for bay in _ground_floor:
		var bays := _ground_floor[bay].bays()
		if bays > 1 and (_grid.width_of(bay + bays) >= _width if east else bay == 0):
			return true
	return false

func _lay_the_windows(found: Array[Laid], over_the_ledge: bool) -> void:
	for cell in _windows:
		if _windows[cell].goes_over_the_ledge() == over_the_ledge:
			var by := _stone.shift_of_a_window(cell) if _stone != null else Vector2.ZERO
			found.append(_one(_windows[cell], _on_floor(cell.x, cell.y) + by))
			var round_it := _stone.surround_at(cell, _burnt) if _stone != null else null
			if round_it != null:
				found.append(_one(round_it, _on_floor(cell.x, cell.y) + by))

func _one(part: CityKit.Part, at: Vector2) -> Laid:
	return Laid.new(part, at, _ends())

func _ends() -> Vector2:
	return Vector2(0.0, _width)

## Where the west end of bay `bay` meets the line of floor `level`.
func _on_floor(bay: int, level: int) -> Vector2:
	return Vector2(bay * _grid.bay_width(), -level * _grid.floor_height())
