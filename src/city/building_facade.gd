class_name BuildingFacade
extends RefCounted
## **What shows on the front of one building**, as plain numbers: how wide and how high its wall
## is, where another building's roof covers all of it, where each window, its door, its shops and its
## portico stand, what stands out from the wall, and what stands on the roof. The
## building answers it (`Building.facade()`) and the city's fronts find the one behind a sidewalk
## (`CityFronts.facade_behind()`), for whatever is drawn over a front without being part of it: the
## burning building of day 3 (`BuildingFire`). A value: it says how the front stood when it was asked
## for, and holds no building.
##
## **Every place in it is measured from `foot()`**, the west end of the wall's ground line, x to the
## east and y down the screen, so a point of the wall has a negative y. The wall and the roof are
## handed in lot tiles and answered in pixels, and a part of the front (`CityKit`) is told by where its ground
## point lies: how the building divides its front into bays and floors (`FrontGrid`) is in none of it but the
## names of the windows, so whatever is drawn over a front asks no grid of its own.

const TILE := float(Tuning.TILE_SIZE)

var _foot: Vector2
var _wall_rows: int
var _roof_rows: int
var _open: Array[Vector2i] = []
var _width := INF
var _windows: Dictionary[Vector2i, Vector2] = {}
var _tall: Array[Vector2i] = []
var _left_out: Array[Vector2i] = []
var _entrance := Vector2.INF
var _portico := Vector2.INF
var _in_stone: Array[Vector2i] = []
var _stone_entrance := Vector2.INF
var _which_entrance := CityKit.Entrance.WITH_A_VASE
var _shops: Array[Vector2] = []
var _standing_out: Array[HouseFront.Laid] = []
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

## The windows, each by its bay and floor with its ground point, which of them are `tall`, and which are
## `left_out` of a fire (`KitFire.leaves_out()`). The front as it stands: only the windows that are drawn.
func with_windows(windows: Dictionary[Vector2i, Vector2], tall: Array[Vector2i],
		left_out: Array[Vector2i]) -> BuildingFacade:
	_windows = windows
	_tall = tall
	_left_out = left_out
	return self

## A wall that ends `width` px from its foot. A lot over a street is no whole number of columns, so its last column
## is drawn back to the lot's edge (`Building.column_span()`), and what is told in columns ends there too.
func ending_at(width: float) -> BuildingFacade:
	_width = width
	return self

## An entrance door, by its ground point.
func with_an_entrance(door: Vector2) -> BuildingFacade:
	_entrance = door
	return self

## A public building's portico, by its ground point.
func with_a_portico(portico_at: Vector2) -> BuildingFacade:
	_portico = portico_at
	return self

## A public building's entrance `which`, by its ground point, in the place of a portico.
func with_a_stone_entrance(which: CityKit.Entrance, entrance_at: Vector2) -> BuildingFacade:
	_which_entrance = which
	_stone_entrance = entrance_at
	return self

## Which of its windows have heavy stone round them or an entrance under them, by bay and floor.
func with_windows_in_stone(cells: Array[Vector2i]) -> BuildingFacade:
	_in_stone = cells
	return self

## Its shops, by the ground point of each.
func with_shops(shops_at: Array[Vector2]) -> BuildingFacade:
	_shops = shops_at
	return self

## What stands out from the wall, in the order it is drawn.
func with_standing_out(pieces: Array[HouseFront.Laid]) -> BuildingFacade:
	_standing_out = pieces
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

## Every window drawn on the wall: its bay and floor, the ground floor's floor being 0, and its ground point.
func windows() -> Dictionary[Vector2i, Vector2]:
	return _windows

## Whether the window at `cell`, its bay and floor, is a tall one, which reaches lower than the others.
func has_a_tall_window(cell: Vector2i) -> bool:
	return cell in _tall

## Whether a fire leaves the window at `cell` out: it stays on the wall as it is.
func leaves_out_of_a_fire(cell: Vector2i) -> bool:
	return cell in _left_out

## The entrance door's ground point, `INF` with none.
func entrance() -> Vector2:
	return _entrance

## The portico's ground point, `INF` with none.
func portico() -> Vector2:
	return _portico

## The ground point of a public building's entrance of stone, `INF` with none, and which it is (`which_entrance()`).
func stone_entrance() -> Vector2:
	return _stone_entrance

func which_entrance() -> CityKit.Entrance:
	return _which_entrance

## Whether the window at `cell` has stone round it that stays whole while it burns.
func has_a_window_in_stone(cell: Vector2i) -> bool:
	return cell in _in_stone

## The ground point of each shop.
func shops() -> Array[Vector2]:
	return _shops

## What stands out from the wall in front of its windows, in the order it is drawn.
func standing_out() -> Array[HouseFront.Laid]:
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
