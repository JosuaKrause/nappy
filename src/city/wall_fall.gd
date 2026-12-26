class_name WallFall
extends RefCounted
## **A wall of a house that can fall into the street before it**: which house, which of its walls, and where. Its heap lies on the
## ground right under the gap the wall leaves, from wall to wall of the street (*"the rubble goes where the gap would be on the
## ground"*, inbox #2800 in brisk-alpaca), in the color of that house's bricks.
##
## **Which side of the house it is decides both pictures** (`docs/VISUALS.md`, "A fallen house front"): a west or an east wall leaves
## its gap in the roof's side edge, drawn as much farther up the screen than the heap as the house is high; a south wall is the front
## itself, which stands open floor by floor over the heap at its foot; a north wall's gap is in the roof's far edge.
##
## The houses say which there are (`CityFronts.falls()`), and what shuts a street with one asks `FallPlaces`.

## The wall that fell. `NORTH` lies in the street above its house, `SOUTH` in the one below, `WEST` and `EAST` in the ones beside it.
enum Side { NORTH, SOUTH, WEST, EAST }

const _NAMES: Array[String] = ["north", "south", "west", "east"]

var _lot: Rect2i
var _side: Side
var _middle: Vector2
var _floors: int
var _bricks: int

## The `wall` of the house on `lot`, its heap's middle at `heap`, the middle of its street. The house has `floors` floors and walls
## of the color `bricks` (`Palette.building_wall()`).
func _init(lot: Rect2i, wall: Side, heap: Vector2, floors: int, bricks: int) -> void:
	_lot = lot
	_side = wall
	_middle = heap
	_floors = floors
	_bricks = bricks

## The lot of the house, in tiles.
func lot_of_the_house() -> Rect2i:
	return _lot

func side() -> Side:
	return _side

## Where the heap's middle lies: the middle of the street across, and under the gap along it.
func middle() -> Vector2:
	return _middle

func floors() -> int:
	return _floors

func bricks() -> int:
	return _bricks

## What its heap is called among the things that shut a street (`StreetLoop.of()`).
func heap() -> StringName:
	return heap_of(_side, _bricks)

static func heap_of(wall: Side, bricks_of_it: int) -> StringName:
	return StringName("fallen_front_%s_%d" % [_NAMES[wall], bricks_of_it])

## The word its pictures have for the wall that fell.
static func word_for(wall: Side) -> String:
	return _NAMES[wall]
