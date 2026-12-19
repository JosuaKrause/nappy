class_name StreetSection
extends RefCounted
## **The streets of one direction, cut across**: how wide such a street is and where its two
## sidewalks and its road lie, and where each of them starts along the map's axis its width lies on.
## Every street of a direction is alike, so one section answers for all of them; the two directions'
## are handed out by the `StreetLattice` that makes them, and a reader says which it means.
##
## A street is sidewalk | road | sidewalk across, from its low edge (west or north) to its high one.
## An **offset** is a tile counted from the low edge, `0` to `width() - 1`. An **index** counts the
## streets of the direction from the map's low edge, so street `index` is the one before the block
## of that column or row. A **coordinate** is a tile on the axis the street's width lies along:
## `x` for a street running up the screen, `y` for one running across it.
##
## **A lane is a record** (`StreetLane`: its line, its band, road or sidewalk) and is named by one tile
## across: the lists of lanes are those tiles' offsets, and `lane()` is the record of the one a tile
## names. A road has two lanes whatever its width, each half of it, named by the tile against its own
## curb, so on a road three tiles wide the middle tile names none.
##
## Numbers and arithmetic only: it names no map, and what stands on a street is the map's answer.

var _runs_up: bool
var _block: int
var _sidewalk: int
var _road: int
var _width: int
var _period: int
var _sidewalk_lanes: Array[int] = []
var _road_lanes: Array[int] = []
var _curb_lanes: Array[int] = []
var _every_lane: Array[int] = []
## The lane each tile across names, `null` for a tile that names none.
var _lanes: Array[StreetLane] = []

## Not made by a reader: `StreetLattice` makes its two. Whether these streets run up the screen,
## then in tiles the block between two of them, one sidewalk and the road.
func _init(runs_up: bool, block: int, sidewalk_tiles: int, road_tiles: int) -> void:
	_runs_up = runs_up
	_block = block
	_sidewalk = sidewalk_tiles
	_road = road_tiles
	_width = 2 * sidewalk_tiles + road_tiles
	_period = block + _width
	_lanes.resize(_width)
	for offset in _width:
		_every_lane.append(offset)
		if not is_road(offset):
			_take(_sidewalk_lane(offset))
	var low_curb := float(road_start() * Tuning.TILE_SIZE)
	var high_curb := float(road_end() * Tuning.TILE_SIZE)
	var between := (low_curb + high_curb) * 0.5
	_take(StreetLane.new(road_start(), low_curb, between, true, -1.0))
	_take(StreetLane.new(road_end() - 1, between, high_curb, true, 1.0))

## The lane a sidewalk's tile is: the tile's own width, the one against the curb the inner one.
func _sidewalk_lane(offset: int) -> StreetLane:
	var on_the_low_side := offset < road_start()
	return StreetLane.new(offset, float(offset * Tuning.TILE_SIZE), float((offset + 1) * Tuning.TILE_SIZE), false,
			1.0 if on_the_low_side else -1.0, offset == (road_start() - 1 if on_the_low_side else road_end()))

## Takes `new_lane` in under the tile it is named by.
func _take(new_lane: StreetLane) -> void:
	_lanes[new_lane.tile()] = new_lane
	if new_lane.is_road():
		_road_lanes.append(new_lane.tile())
	else:
		_sidewalk_lanes.append(new_lane.tile())
	if new_lane.is_inner():
		_curb_lanes.append(new_lane.tile())

## Whether these streets run up the screen, so that their width lies along `x`.
func runs_up() -> bool:
	return _runs_up

# ------------------------------------------------------------- across a street ---

## How wide a street is, in tiles.
func width() -> int:
	return _width

## How wide a street is, in px.
func width_px() -> float:
	return float(_width * Tuning.TILE_SIZE)

## How wide its road is, in tiles.
func road() -> int:
	return _road

## How wide its road is, in px: what she has to clear when a horn goes.
func road_px() -> float:
	return float(_road * Tuning.TILE_SIZE)

## The offset of the first tile of the road.
func road_start() -> int:
	return _sidewalk

## The offset past the last tile of the road: the first of the high sidewalk.
func road_end() -> int:
	return _width - _sidewalk

## Whether `offset` is on the road rather than on a sidewalk; false for `-1`, off the street.
func is_road(offset: int) -> bool:
	return offset >= _sidewalk and offset < _width - _sidewalk

## How far into its own sidewalk `offset`, a sidewalk's tile, lies: `0` for the low tile of either.
func into_sidewalk(offset: int) -> int:
	return offset if offset < _sidewalk else offset - road_end()

## The lane the tile at `offset` names, `null` for a road's tile that names none.
func lane(offset: int) -> StreetLane:
	return _lanes[offset]

## The inner sidewalk lane of each side, the one against its curb, the low sidewalk's first. Read
## only: the list is the section's own.
func curb_lanes() -> Array[int]:
	return _curb_lanes

## Where the middle of a street runs, in tiles from its low edge.
func middle() -> float:
	return _width * 0.5

## Where the middle of the sidewalk that `offset` is on runs, in tiles from the street's low edge.
func sidewalk_middle(offset: int) -> float:
	return _sidewalk * 0.5 if offset < _sidewalk else float(_width) - _sidewalk * 0.5

## The sidewalk tiles across a street, each a lane a walker keeps to, the low sidewalk's first.
## Read only: the list is the section's own.
func sidewalk_lanes() -> Array[int]:
	return _sidewalk_lanes

## The two lanes a car keeps to, each half of the road and named by the road's tile against its own
## curb: the road's first and its last. Read only: the list is the section's own.
func road_lanes() -> Array[int]:
	return _road_lanes

## Every tile across a street, each a lane where the whole street is paved for walkers (a
## precinct). Read only: the list is the section's own.
func every_lane() -> Array[int]:
	return _every_lane

# ---------------------------------------------------------- where the streets lie ---

## Tiles between the start of one street and the start of the next: a street and a block.
func period() -> int:
	return _period

## The same in px.
func period_px() -> float:
	return float(_period * Tuning.TILE_SIZE)

## The coordinate street `index` starts at, its low edge.
func start_of(index: int) -> int:
	return index * _period

## The coordinate of the middle tile of the block after street `index`.
func block_middle(index: int) -> int:
	return end_of(index) + _block / 2

## Where street `index` starts, in px.
func start_px(index: int) -> float:
	return float(index * _period * Tuning.TILE_SIZE)

## The coordinate past street `index`, which is the first of the block after it.
func end_of(index: int) -> int:
	return index * _period + _width

## Where street `index` ends, in px.
func end_px(index: int) -> float:
	return float((index * _period + _width) * Tuning.TILE_SIZE)

## Where the middle of street `index` runs, in px.
func middle_px(index: int) -> float:
	return (start_px(index) + end_px(index)) * 0.5

## How far into its street `coordinate` lies, or `-1` where it lies in a block.
func offset_at(coordinate: int) -> int:
	var offset := posmod(coordinate, _period)
	return offset if offset < _width else -1

## The street `coordinate` lies in, or the one before its block. Floored rather than divided, so a
## coordinate just outside the map answers `-1` and not the first street.
func index_at(coordinate: int) -> int:
	return floori(float(coordinate) / float(_period))

## The street `coordinate` lies in, or `-1` where it lies in a block: `offset_at()` and `index_at()` in
## one ask.
func street_at(coordinate: int) -> int:
	return floori(float(coordinate) / float(_period)) if posmod(coordinate, _period) < _width else -1

## `index_at()` for a place in px.
func index_at_px(place: float) -> int:
	return floori(place / float(_period * Tuning.TILE_SIZE))
