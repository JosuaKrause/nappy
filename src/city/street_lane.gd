class_name StreetLane
extends RefCounted
## **One lane of a street, a strip of it somebody travels down**: the line it is travelled along, the band
## it takes of the street's width and whether it is road or sidewalk. A `StreetSection` makes its
## streets' lanes and hands them out, so a lane is as wide as its street makes it: a road's two lanes
## share the road between them whatever its width, and a sidewalk's are a tile each.
##
## Every place here is in px **from the street's low edge** (west or north), so one lane stands for
## that lane of every street of its direction; `StreetSection.start_px()` is what makes it a place on
## the map.
##
## **A lane has a tile it is named by** (`tile()`), the offset a lane key and the day's records look it
## up by: the sidewalk tile it is, or the road tile against its curb.

var _tile: int
var _low: float
var _high: float
var _road: bool
var _curb_side: float
var _inner: bool

## Not made by a reader: `StreetSection` makes its own. The tile it is named by, its band from `low` to
## `high`, whether it is road, which way across the street its curb lies (`-1.0` toward the low edge,
## `1.0` toward the high one) and, for a sidewalk lane, whether it is the one against the curb.
func _init(tile_offset: int, low: float, high: float, road: bool, curb: float, inner := false) -> void:
	_tile = tile_offset
	_low = low
	_high = high
	_road = road
	_curb_side = curb
	_inner = inner

## The offset of the tile it is named by.
func tile() -> int:
	return _tile

## How far from the middle of its half of the road a car drives, away from the curb, in px: the widest car of the
## traffic then passes the curb further off than her body reaches past her middle, so nobody whose middle is on the
## sidewalk is touched by one (`VehicleTouch`).
const OFF_THE_CURB := 5.0

## Where its line runs, which is where a car drives and where a sidewalk lane's walkers are laid out from: the middle of
## its band, for a lane of the road `OFF_THE_CURB` further from its curb.
func line() -> float:
	var middle := (_low + _high) * 0.5
	return middle - _curb_side * OFF_THE_CURB if _road else middle

## The low and the high edge of its band.
func band() -> Vector2:
	return Vector2(_low, _high)

## Whether `across` is in its band, the low edge in it and the high one the next lane's.
func holds(across: float) -> bool:
	return across >= _low and across < _high

## Whether it is a lane of the road rather than of a sidewalk.
func is_road() -> bool:
	return _road

## Whether it is the sidewalk lane against the curb, rather than one along the building fronts.
func is_inner() -> bool:
	return _inner

## Which way across the street its curb lies from its line: `-1.0` toward the street's low edge, `1.0`
## toward its high one.
func curb_side() -> float:
	return _curb_side
