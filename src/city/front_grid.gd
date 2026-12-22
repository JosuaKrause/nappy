class_name FrontGrid
extends RefCounted
## **How a building's front is divided**: a **bay** is one window's width of it and a **floor** is one
## level of wall, each a whole number of lot tiles. `Building` asks this how wide a bay and how high a
## floor is, which bay a tile is in, how many whole ones a front holds and where the window of a bay on
## a floor stands, so nothing on a front takes a tile for a bay or a row for a floor: a bay and a floor
## are one tile each today, and what changes when they are not is these two numbers.
##
## **What is a tile stays one, and is not asked here**: the wall and its plinth, which fill the lot's
## own tiles; the sidewalk before it, and so the cell a poster hangs on, which is the tile she tears it
## from (`Building.blank_ground_floor_cells()`); and the roof, with whatever stands on it or over it.
##
## **A front's places are measured from its foot**, the west end of the wall's ground line, x to the
## east and y down the screen, so a point on the wall has a negative y. Bays are counted from the west
## and floors from the ground, floor 0 the ground floor. A lot's tiles are counted the same way
## (`bay_of_tile()`, `floor_of_tile()`).
##
## **Only whole bays and whole floors count** (`bays_in()`, `floors_in()`): what is left of a front at
## its east end, or of a wall under its head, is blank wall, as the plan of the city at people's scale
## asks (docs/todo/2026-12-14-sandy-penguin/plan.md, 3.3: "Every odd width takes one half bay of blank
## wall"). So no window, door or shop reaches past the wall it is in, and a front narrower than a bay is
## blank.
##
## A value the city makes once and hands to every building it stands (`Building._init()`); no building
## makes one of its own, so a city has one.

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

# ------------------------------------------------------------------------- counts ---

## How many bays a lot `tiles` tiles wide has: the whole ones, none on a lot narrower than a bay.
func bays_in(tiles: int) -> int:
	return floori(float(tiles) / _bay_tiles)

## How many floors a wall `rows` tiles high has: the whole ones, none under a wall lower than a floor.
func floors_in(rows: int) -> int:
	return floori(float(rows) / _floor_tiles)

## How many tiles `bays` bays span.
func tiles_of_bays(bays: int) -> int:
	return bays * _bay_tiles

## How many tiles `floors` floors stand on each other.
func tiles_of_floors(floors: int) -> int:
	return floors * _floor_tiles

## The fewest whole bays that are `width` pixels or more: how many bays apart two things stand that
## keep a distance given in pixels, which is a size of their pictures and not of a bay.
func bays_covering(width: float) -> int:
	return ceili(width / bay_width() - 0.0001)

# ---------------------------------------------------------------------- the tiles ---

## The bay that tile column `column` of the lot, from its west edge, is in. On a front that does not
## come out even, the blank tiles at its east end answer the number after its last bay's.
func bay_of_tile(column: int) -> int:
	return floori(float(column) / _bay_tiles)

## The floor that tile row `row` of the wall, from the ground, is in.
func floor_of_tile(row: int) -> int:
	return floori(float(row) / _floor_tiles)

## Whether tile row `row` is the last of its floor: the whole floor's wall stands once it does.
func ends_a_floor(row: int) -> bool:
	return (row + 1) % _floor_tiles == 0

# ------------------------------------------------------------------------ places ---

## The cell a window of `bay` on floor `level` stands in, from the front's foot: a bay wide and a floor
## high, on the wall.
func window_rect(bay: int, level: int) -> Rect2:
	return Rect2(Vector2(bay * bay_width(), -(level + 1) * floor_height()),
			Vector2(bay_width(), floor_height()))
