class_name FrontGrid
extends RefCounted
## **How a building's front is divided**: a **bay** is one window's width of it and a **floor** is one
## level of wall, each a whole number of lot tiles. Everything drawn on or against a front asks this
## what a bay's width is, how high a floor is, where the window of a bay on a floor stands and how many
## bays and floors a front has, so none of them takes a tile for a bay or a row for a floor: a bay and
## a floor are one tile each today, and what changes when they are not is these two numbers.
##
## **A front's places are measured from its foot**, the west end of the wall's ground line, x to the
## east and y down the screen, so a point on the wall has a negative y. Bays are counted from the west
## and floors from the ground, floor 0 the ground floor. A lot's tiles are counted the same way
## (`bay_of_tile()`, `floor_of_tile()`), and a roof is not a front: it stays in tiles.
##
## A value, handed to whatever reads a front (`Building.use_front_grid()`, `BuildingFacade`), which
## holds no building. Its numbers are `BAY_TILES` and `FLOOR_TILES`, and a reader that is handed none
## asks the grid with those.

const TILE := float(Tuning.TILE_SIZE)

## How many tiles wide a bay is, and how many tiles high a floor is.
const BAY_TILES := 1
const FLOOR_TILES := 1

## How many bays a shop is wide.
const SHOP_BAYS := 2

var _bay_tiles: int
var _floor_tiles: int

## A grid whose bay is `bay_tiles` tiles wide and whose floor is `floor_tiles` tiles high.
func _init(bay_tiles: int = BAY_TILES, floor_tiles: int = FLOOR_TILES) -> void:
	assert(bay_tiles >= 1 and floor_tiles >= 1, "a bay and a floor are at least one tile")
	_bay_tiles = maxi(1, bay_tiles)
	_floor_tiles = maxi(1, floor_tiles)

# ------------------------------------------------------------------------- sizes ---

## How wide a bay is, in pixels.
func bay_width() -> float:
	return _bay_tiles * TILE

## How high a floor is, in pixels.
func floor_height() -> float:
	return _floor_tiles * TILE

## How many bays a shop is wide.
func shop_bays() -> int:
	return SHOP_BAYS

## How wide `bays` bays are, in pixels.
func width_of(bays: int) -> float:
	return bays * bay_width()

## How high `floors` floors are, in pixels.
func height_of(floors: int) -> float:
	return floors * floor_height()

# ------------------------------------------------------------------------- counts ---

## How many bays a lot `tiles` tiles wide has: at least one, a part of a bay counting as one.
func bays_in(tiles: int) -> int:
	return maxi(1, ceili(float(tiles) / _bay_tiles))

## How many floors a wall `rows` tiles high has: at least one, a part of a floor counting as one.
func floors_in(rows: int) -> int:
	return maxi(1, ceili(float(rows) / _floor_tiles))

## How many tiles `bays` bays span.
func tiles_of_bays(bays: int) -> int:
	return bays * _bay_tiles

## How many tiles `floors` floors span.
func tiles_of_floors(floors: int) -> int:
	return floors * _floor_tiles

## How many whole bays reach over a width of `width` pixels.
func bays_covering(width: float) -> int:
	return ceili(width / bay_width() - 0.0001)

# ---------------------------------------------------------------------- the tiles ---

## The bay that tile column `column` of the lot, from its west edge, is in.
func bay_of_tile(column: int) -> int:
	return floori(float(column) / _bay_tiles)

## The floor that tile row `row` of the wall, from the ground, is in.
func floor_of_tile(row: int) -> int:
	return floori(float(row) / _floor_tiles)

## Whether tile column `column` is the first of its bay.
func starts_a_bay(column: int) -> bool:
	return column % _bay_tiles == 0

## Whether tile row `row` is the first of its floor.
func starts_a_floor(row: int) -> bool:
	return row % _floor_tiles == 0

## The bay that the pixel `x`, measured from the west end of the wall, is in.
func bay_at(x: float) -> int:
	return floori(x / bay_width())

# ------------------------------------------------------------------------ places ---

## The cell a window of `bay` on floor `level` stands in, from the front's foot: a bay wide and a floor high,
## on the wall.
func window_rect(bay: int, level: int) -> Rect2:
	return Rect2(Vector2(bay * bay_width(), -(level + 1) * floor_height()),
			Vector2(bay_width(), floor_height()))

## The cell a door of `bay` stands in, from the front's foot: the ground floor's cell of that bay.
func door_rect(bay: int) -> Rect2:
	return window_rect(bay, 0)
