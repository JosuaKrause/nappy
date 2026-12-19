class_name BuildingFacade
extends RefCounted
## **What shows on the front of one building**, as plain numbers: how wide and how high its wall
## is, which of its bays another building's roof covers, where each window stands, where its
## entrance and its shops are, what stands out from the wall, and what stands on the roof. The
## building answers it (`Building.facade()`) and the city's fronts find the one behind a sidewalk
## (`CityFronts.facade_behind()`), for whatever is drawn over a front without being part of it: the
## burning building of day 3 (`BuildingFire`). A value: it says how the front stood when it was asked
## for, and holds no building.
##
## **Every place in it is measured from `foot()`**, the west end of the wall's ground line, x to the
## east and y down the screen, so a point of the wall has a negative y. Floors are counted from the
## ground, floor 0 the ground floor, and bays from the west; how wide a bay is and how high a floor
## is, and so how many of them the wall has, is its `FrontGrid`'s (`grid()`). The roof is not a front
## and stays in tiles: `TILE` is the width and depth of one cell of it.

const TILE := float(Tuning.TILE_SIZE)

## A picture that stands out from the wall in front of its windows (`standing_out()`): a fire
## escape's balcony, a civic front's portico.
class Overlay extends RefCounted:
	var _picture: StringName
	var _foot: Vector2

	func _init(picture: StringName, foot: Vector2) -> void:
		_picture = picture
		_foot = foot

	## The picture it is, a region of the `buildings` atlas group.
	func shows() -> StringName:
		return _picture

	## Where the middle of its bottom edge stands, from the front's `foot()`.
	func foot() -> Vector2:
		return _foot

var _foot: Vector2
var _grid := FrontGrid.new()
var _floors: int
var _roof_rows: int
var _open: Array[Vector2i] = []
var _windows: Dictionary[Vector2i, Vector2] = {}
var _tall_windows := false
var _entrance := INF
var _shops := PackedFloat32Array()
var _standing_out: Array[Overlay] = []
var _roof_units: Array[Vector2i] = []

## A front whose wall's ground line begins at `foot` in the world, `floors` floors of wall under
## `roof_rows` tiles of roof, drawn over the stretches `open` (`open_runs()`), on the grid every
## front stands on today (`FrontGrid.new()`) until `with_grid()` says another.
func _init(foot: Vector2, floors: int, roof_rows: int, open: Array[Vector2i]) -> void:
	_foot = foot
	_floors = floors
	_roof_rows = roof_rows
	_open = open

# ------------------------------------------------------------------- built with ---

## The grid its bays and floors are counted on.
func with_grid(grid: FrontGrid) -> BuildingFacade:
	_grid = grid
	return self

## The windows, each by its bay and floor with the top-left corner of its picture, and whether
## they are the tall ones. The front as it stands: only the windows that are drawn.
func with_windows(windows: Dictionary[Vector2i, Vector2], tall: bool) -> BuildingFacade:
	_windows = windows
	_tall_windows = tall
	return self

## An entrance door in the bay that begins at `west`.
func with_an_entrance(west: float) -> BuildingFacade:
	_entrance = west
	return self

## Its shops, each `FrontGrid.shop_bays()` bays wide, by where each begins.
func with_shops(wests: PackedFloat32Array) -> BuildingFacade:
	_shops = wests
	return self

## What stands out from the wall, in the order it is drawn.
func with_standing_out(overlays: Array[Overlay]) -> BuildingFacade:
	_standing_out = overlays
	return self

## The roof cells its equipment stands on, by column and by row over the wall's head.
func with_roof_units(cells: Array[Vector2i]) -> BuildingFacade:
	_roof_units = cells
	return self

# --------------------------------------------------------------------- asked for ---

## The west end of the wall's ground line, in the world.
func foot() -> Vector2:
	return _foot

## How the front is divided into bays and floors.
func grid() -> FrontGrid:
	return _grid

## The y of the wall's head, where the roof begins.
func head() -> float:
	return -_grid.height_of(_floors)

## How many rows of roof are drawn over the wall.
func roof_rows() -> int:
	return _roof_rows

## The stretches of the front that are drawn, each from its first bay to the one after its last,
## from the west: the whole width, or what another building's roof leaves of it.
func open_runs() -> Array[Vector2i]:
	return _open

## Every window drawn on the wall: its bay and floor, and the top-left corner of its picture.
func windows() -> Dictionary[Vector2i, Vector2]:
	return _windows

## Whether the windows are the tall ones, which reach lower than the others.
func has_tall_windows() -> bool:
	return _tall_windows

## Where the bay of the entrance door begins, or `INF` with none.
func entrance() -> float:
	return _entrance

## Where each shop begins, `FrontGrid.shop_bays()` bays wide.
func shops() -> PackedFloat32Array:
	return _shops

## What stands out from the wall in front of its windows, in the order it is drawn.
func standing_out() -> Array[Overlay]:
	return _standing_out

## Whether no roof equipment stands on row `row` of the roof between `west` and `east`.
func roof_is_free(row: int, west: float, east: float) -> bool:
	for cell in _roof_units:
		if cell.y == row and cell.x * TILE < east and (cell.x + 1) * TILE > west:
			return false
	return true
