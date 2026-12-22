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
## **A sidewalk and a road are each so many px wide, and their tiles share that out** (`_share()`): a tile of a
## street need not be as wide as a block's (`CitySizes.tile()`). Where they lie is the section's own axis
## (`TileAxis`: the tiles of one period, repeated along the map), which the lattice joins with the other direction's
## into the map's grid (`StreetLattice.grid()`); every width, edge and place in px below is asked of it. **Half a
## street's tile is not half of `Tuning.TILE_SIZE`**, so a middle, a curb and a lane's line are asked here too.
##
## Numbers and arithmetic only: it names no map, and what stands on a street is the map's answer.

## What the share of a tile inside its band is a multiple of, in px, so that its half and its quarter are whole px
## too. The two outer tiles take what that leaves over as well, so theirs need not be: 110 px in two tiles are 55 and 55.
const GRAIN := 4
## **The widest a street's tile may be, and one px more**: from here on she and a body beside her fit in one tile
## (`2 * Tuning.PLAYER_BODY_RADIUS` each), and "this tile is shut" stops saying that there is no way past. The least is
## `Tuning.TILE_SIZE`, the step a search takes: under it the step passes a tile over.
const TOO_WIDE_PX := 4.0 * Tuning.PLAYER_BODY_RADIUS

var _runs_up: bool
var _block: int
var _sidewalk: int
var _road: int
var _width: int
var _period: int
## The tiles of one period along the axis the width lies on, a street's first and then a block's.
var _axis: TileAxis
## The widths that never change, in px, held so a reader that asks every tick is not made to sum tiles.
var _width_px: float
var _sidewalk_px: float
var _road_px: float
var _period_px: float
## How big every tile is where they are all one size, else zero: asked of the axis only where they differ.
var _even_px: float
var _sidewalk_lanes: Array[int] = []
var _road_lanes: Array[int] = []
var _curb_lanes: Array[int] = []
var _every_lane: Array[int] = []
## The lane each tile across names, `null` for a tile that names none.
var _lanes: Array[StreetLane] = []

## Not made by a reader: `StreetLattice` makes its two. Whether these streets run up the screen and how wide
## they are, then the block between two of them in tiles along the same axis and how big each of those tiles is
## along it, in px. The lattice refuses a width whose tiles could not be walked on (`refusal_of()`).
func _init(runs_up: bool, widths: CitySizes.Street, block_tiles: int, block_tile_px: int) -> void:
	_runs_up = runs_up
	_block = block_tiles
	_sidewalk = widths.sidewalk_tiles()
	_road = widths.road_tiles()
	_width = 2 * _sidewalk + _road
	_period = _block + _width
	var in_the_block: Array[int] = []
	in_the_block.resize(_block)
	in_the_block.fill(block_tile_px)
	var of_a_sidewalk := _share(widths.sidewalk_px(), _sidewalk)
	_axis = TileAxis.new(of_a_sidewalk + _share(widths.road_px(), _road) + of_a_sidewalk + in_the_block)
	_width_px = _axis.start_of(_width)
	_sidewalk_px = _axis.start_of(_sidewalk)
	_road_px = _axis.start_of(_width - _sidewalk) - _axis.start_of(_sidewalk)
	_period_px = _axis.start_of(_period)
	_even_px = _axis.uniform_size()
	_lanes.resize(_width)
	for offset in _width:
		_every_lane.append(offset)
		if not is_road(offset):
			_take(_sidewalk_lane(offset))
	var low_curb := px_of(road_start())
	var high_curb := px_of(road_end())
	var between := (low_curb + high_curb) * 0.5
	_take(StreetLane.new(road_start(), low_curb, between, true, -1.0))
	_take(StreetLane.new(road_end() - 1, between, high_curb, true, 1.0))

## **Why a band `wide` px across is refused in `tiles` tiles**, in words, or `""` where it is not: a tile of it
## would be under `Tuning.TILE_SIZE` or as wide as `TOO_WIDE_PX`, or its two halves would not be alike.
static func refusal_of(wide: int, tiles: int) -> String:
	var sizes := _share(wide, tiles)
	var sum := 0
	for size in sizes:
		sum += size
		if size < Tuning.TILE_SIZE:
			return "%d px in %d tiles makes one of %d px, and a search that steps %d px passes it over" \
					% [wide, tiles, size, Tuning.TILE_SIZE]
		if size >= TOO_WIDE_PX:
			return "%d px in %d tiles makes one of %d px, and from %d px she fits beside a body in one tile" \
					% [wide, tiles, size, int(TOO_WIDE_PX)]
	if sum != wide:
		return "%d px cannot be shared out among %d tiles alike on both sides of the middle" % [wide, tiles]
	return ""

## The sizes of the `tiles` tiles a band `wide` px across is shared out among, low edge first: alike on both sides of its
## middle, each a multiple of `GRAIN`, and what that leaves over on the two outer ones, so 128 px are three tiles of 44,
## 40 and 44.
static func _share(wide: int, tiles: int) -> Array[int]:
	var sizes: Array[int] = []
	sizes.resize(tiles)
	if tiles == 1:
		sizes[0] = wide
		return sizes
	var each := wide / tiles / GRAIN * GRAIN
	sizes.fill(each)
	var over := (wide - each * tiles) / 2
	sizes[0] += over
	sizes[tiles - 1] += over
	return sizes

## The lane a sidewalk's tile is: the tile's own width, the one against the curb the inner one.
func _sidewalk_lane(offset: int) -> StreetLane:
	var on_the_low_side := offset < road_start()
	return StreetLane.new(offset, px_of(offset), px_of(offset + 1), false,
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

## The tiles of one period along the axis the width lies on, which the lattice lays out the map's grid with.
func axis() -> TileAxis:
	return _axis

## Whether these streets run up the screen, so that their width lies along `x`.
func runs_up() -> bool:
	return _runs_up

# ------------------------------------------------------------- across a street ---

## How wide a street is, in tiles.
func width() -> int:
	return _width

## How wide a street is, in px.
func width_px() -> float:
	return _width_px

## How wide one of its two sidewalks is, in px.
func sidewalk_px() -> float:
	return _sidewalk_px

## How far apart the two outer lanes of one sidewalk run, in px: from the middle of the tile against the
## buildings to the middle of the tile at the curb.
func far_lane_px() -> float:
	return _axis.middle_of(_sidewalk - 1) - _axis.middle_of(0)

## How wide the sidewalk's tile against the buildings is, in px: what a front's door stands over, and half of
## it what lies between the line of the buildings and the middle of the lane along them.
func frontage_tile_px() -> float:
	return _axis.size_of(0)

## How wide its road is, in tiles.
func road() -> int:
	return _road

## How wide its road is, in px: what she has to clear when a horn goes.
func road_px() -> float:
	return _road_px

## The offset of the first tile of the road.
func road_start() -> int:
	return _sidewalk

## The offset past the last tile of the road: the first of the high sidewalk.
func road_end() -> int:
	return _width - _sidewalk

## Whether `offset` is on the road rather than on a sidewalk; false for `-1`, off the street.
func is_road(offset: int) -> bool:
	return offset >= _sidewalk and offset < _width - _sidewalk

## **Whether the road of a street lies between the sidewalk tile `one` and `other`**, two coordinates across the
## streets: `other` on that street's far sidewalk or further off that way. False where `one` is on no sidewalk (on a
## road, in a block), since it then has no side of a road to be on.
func is_across_the_road(one: int, other: int) -> bool:
	var offset := offset_at(one)
	if offset < 0 or is_road(offset):
		return false
	return other - one >= road_end() - offset if offset < road_start() else one - other > offset - road_start()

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

## How many tiles the block between two of these streets is along the axis their width lies on: its width between two
## streets running up, its depth between two running across.
func block() -> int:
	return _block

## Tiles between the start of one street and the start of the next: a street and a block.
func period() -> int:
	return _period

## The same in px.
func period_px() -> float:
	return _period_px

## The coordinate street `index` starts at, its low edge.
func start_of(index: int) -> int:
	return index * _period

## The coordinate of the middle tile of the block after street `index`.
func block_middle(index: int) -> int:
	return end_of(index) + _block / 2

## Where street `index` starts, in px.
func start_px(index: int) -> float:
	return float(index) * _period_px

## The coordinate past street `index`, which is the first of the block after it.
func end_of(index: int) -> int:
	return index * _period + _width

## Where street `index` ends, in px.
func end_px(index: int) -> float:
	return float(index) * _period_px + _width_px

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
	return floori(place / _period_px)

## The coordinate (the tile on the axis the width lies along) a place lies in: `x` for a street running up the
## screen, `y` for one running across it.
func coordinate_at(place: float) -> int:
	if _even_px > 0.0:
		return floori(place / _even_px)
	return _axis.index_at(place)

## Where the tile at `coordinate` starts on that axis, in px: from the map's low edge, or from a street's where
## `coordinate` is an offset (`0` to `width()`), since every street starts at a whole period.
func px_of(coordinate: int) -> float:
	return _axis.start_of(coordinate)

## How far into its street a place lies, in px, from the street's low edge to `place` on the axis the width lies
## along; for a place in a street, and a distance past the block's edge for one in a block.
func into_px(place: float) -> float:
	return place - start_px(index_at_px(place))

## Where the middle of the sidewalk that `offset` is on runs, in px from the street's low edge.
func sidewalk_middle_px(offset: int) -> float:
	return px_of(_sidewalk) * 0.5 if offset < _sidewalk else (px_of(road_end()) + px_of(_width)) * 0.5
