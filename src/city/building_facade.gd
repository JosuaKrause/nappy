class_name BuildingFacade
extends RefCounted
## **What shows on the front of one building**, as plain numbers: how wide and how high its wall
## is, where another building's roof covers all of it, where each window stands, where its
## entrance and its shops are, what stands out from the wall, and what stands on the roof. The
## building answers it (`Building.facade()`) and the city's fronts find the one behind a sidewalk
## (`CityFronts.facade_behind()`), for whatever is drawn over a front without being part of it: the
## burning building of day 3 (`BuildingFire`). A value: it says how the front stood when it was asked
## for, and holds no building.
##
## **Every place in it is measured from `foot()`**, the west end of the wall's ground line, x to the
## east and y down the screen, so a point of the wall has a negative y. The wall and the roof are
## handed in lot tiles and answered in pixels, and a picture on the front is where it is drawn: how the
## building divides its front into bays and floors (`FrontGrid`) is in none of it but the names of the
## windows, so whatever is drawn over a front asks no grid of its own.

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
var _wall_rows: int
var _roof_rows: int
var _open: Array[Vector2i] = []
var _width := INF
var _windows: Dictionary[Vector2i, Vector2] = {}
var _tall_windows := false
var _entrance := INF
var _shops := PackedFloat32Array()
var _standing_out: Array[Overlay] = []
var _roof_units: Array[Vector2i] = []

## A front whose wall's ground line begins at `foot` in the world, `wall_rows` tiles of wall under
## `roof_rows` tiles of roof, drawn over the stretches of tile columns `open`, each from its first to
## the one after its last (`open_wall()`).
func _init(foot: Vector2, wall_rows: int, roof_rows: int, open: Array[Vector2i]) -> void:
	_foot = foot
	_wall_rows = wall_rows
	_roof_rows = roof_rows
	_open = open

# ------------------------------------------------------------------- built with ---

## The windows, each by its bay and floor with the top-left corner of its picture, and whether
## they are the tall ones. The front as it stands: only the windows that are drawn.
func with_windows(windows: Dictionary[Vector2i, Vector2], tall: bool) -> BuildingFacade:
	_windows = windows
	_tall_windows = tall
	return self

## A wall that ends `width` px from its foot. A lot over a street is no whole number of columns, so its last column
## is drawn back to the lot's edge (`Building.column_span()`), and what is told in columns ends there too.
func ending_at(width: float) -> BuildingFacade:
	_width = width
	return self

## An entrance door whose picture begins at `west`.
func with_an_entrance(west: float) -> BuildingFacade:
	_entrance = west
	return self

## Its shops, by where each one's picture begins.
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

## The y of the wall's head, where the roof begins.
func head() -> float:
	return -_wall_rows * TILE

## How many rows of roof are drawn over the wall.
func roof_rows() -> int:
	return _roof_rows

## The stretches along the front whose wall shows up to its head, each as its west end and its east end, from
## the west: the whole width but where another building's roof covers all of the wall, and never past the
## wall's own end. Where a lower house's roof covers its lower floors alone, the stretch is there; which
## floors show is told by `windows()`.
func open_wall() -> Array[Vector2]:
	var stretches: Array[Vector2] = []
	for run in _open:
		stretches.append(Vector2(_west_of(run.x), minf(run.y * TILE, _width)))
	return stretches

## Every window drawn on the wall: its bay and floor, and the top-left corner of its picture.
func windows() -> Dictionary[Vector2i, Vector2]:
	return _windows

## Whether the windows are the tall ones, which reach lower than the others.
func has_tall_windows() -> bool:
	return _tall_windows

## Where the picture of the entrance door begins, or `INF` with none.
func entrance() -> float:
	return _entrance

## Where the picture of each shop begins.
func shops() -> PackedFloat32Array:
	return _shops

## What stands out from the wall in front of its windows, in the order it is drawn.
func standing_out() -> Array[Overlay]:
	return _standing_out

## Whether no roof equipment stands on row `row` of the roof between `west` and `east`.
func roof_is_free(row: int, west: float, east: float) -> bool:
	for cell in _roof_units:
		if cell.y == row and _west_of(cell.x) < east and _west_of(cell.x) + TILE > west:
			return false
	return true

## Where column `col` begins: the last one is drawn back to the wall's end.
func _west_of(col: int) -> float:
	return minf(col * TILE, _width - TILE)
