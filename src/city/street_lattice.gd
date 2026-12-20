class_name StreetLattice
extends RefCounted
## **The layout of the city's streets and blocks**, the one object that owns its arithmetic: a
## block is so many tiles on a side, every street has two sidewalks of one width, and a street's road
## is as wide as its direction says. Streets and blocks alternate from the map's corner, with a
## street on every side of every block:
##
##     |<- street ->|<--- block --->|<- street ->|<--- block --->| ...
##
## so a tile's place within its period says which it is in.
##
## **A street has one of two directions, and a reader says which it means.** A street running
## **up** the screen is north to south and its width lies along `x`; one running **across** it is
## east to west and its width lies along `y`. `vertical` is true of the first wherever a direction is
## a flag, as the crowd's code has it. `streets()` answers the section of the streets running that
## way, and `cross_streets()` of the ones a street running that way meets, which is where its
## junctions lie along it.
##
## **The two directions need not be alike**, so nothing here answers "a street's width": a reader
## with a street asks that street's direction, one keeping a promise on whatever street it is kept
## asks the street that binds (`widest_street()`, `narrowest_street_px()`).
##
## Numbers and arithmetic only: no map, no node and nothing that stands on the ground. A `CityMap`
## is built with one and answers it (`WorldMap.lattice()`); a caller with no map is handed it. The
## game's is made once by the composition root, from `Tuning` (`of_the_game()`), and this file is the
## only reader of the four numbers there (`tools/check_lattice_readers.py`). A suite makes another to
## ask about streets of another width (`tests/lattices.gd`).

var _block: int
var _sidewalk: int
var _up: StreetSection
var _across: StreetSection
# The sections' widths and periods, held here as well because the questions about a tile are asked
# tile by tile over the whole map and of every body of the crowd each tick.
var _up_width: int
var _up_period: int
var _across_width: int
var _across_period: int
# The street that binds each way, held beside them for the same reason.
var _widest: int
# The same in px, which never change either.
var _sidewalk_px: float
var _far_lane_px: float
var _widest_px: float
var _narrowest_px: float
var _longest_period_px: float
## Where every tile of a map laid out on these streets lies, in px.
var _grid: TileGrid

## The lattice the game is played on, as `Tuning` has it.
static func of_the_game() -> StreetLattice:
	return StreetLattice.new(Tuning.BLOCK_SIZE, Tuning.SIDEWALK_WIDTH, Tuning.ROAD_TILES_ACROSS,
			Tuning.ROAD_TILES_UP)

## In tiles: a block's side, one sidewalk, the road of a street running across the screen and the
## road of one running up it.
func _init(block_tiles: int, sidewalk_tiles: int, road_across: int, road_up: int) -> void:
	_block = block_tiles
	_sidewalk = sidewalk_tiles
	_up = StreetSection.new(true, block_tiles, sidewalk_tiles, road_up)
	_across = StreetSection.new(false, block_tiles, sidewalk_tiles, road_across)
	_up_width = _up.width()
	_up_period = _up.period()
	_across_width = _across.width()
	_across_period = _across.period()
	_widest = maxi(_up_width, _across_width)
	_grid = TileGrid.new(_up.axis(), _across.axis())
	_sidewalk_px = minf(_up.px_of(_sidewalk), _across.px_of(_sidewalk))
	_far_lane_px = minf(_up.px_of(_sidewalk - 1), _across.px_of(_sidewalk - 1))
	_widest_px = maxf(_up.width_px(), _across.width_px())
	_narrowest_px = minf(_up.width_px(), _across.width_px())
	_longest_period_px = maxf(_up.period_px(), _across.period_px())

## **Where every tile of a map on these streets lies, in px**: the streets running up lay the columns out and the
## ones running across the rows, each as its section has them. A map hands it out as its own (`WorldMap.grid()`).
func grid() -> TileGrid:
	return _grid

# ----------------------------------------------------------------- the two directions ---

## The streets running up the screen.
func up() -> StreetSection:
	return _up

## The streets running across the screen.
func across() -> StreetSection:
	return _across

## The streets running up the screen where `vertical`, and across it where not.
func streets(vertical: bool) -> StreetSection:
	return _up if vertical else _across

## The streets one running up the screen meets where `vertical`, and one running across it where
## not: where its junctions lie along it.
func cross_streets(vertical: bool) -> StreetSection:
	return _across if vertical else _up

# ------------------------------------------------------------------ on every street ---

## A block's side, in tiles.
func block() -> int:
	return _block

## One sidewalk's width, in tiles: the same on every street.
func sidewalk() -> int:
	return _sidewalk

## One sidewalk's width, in px: the narrower of the two directions', which is the one that binds.
func sidewalk_px() -> float:
	return _sidewalk_px

## How far apart the two outer lanes of one sidewalk run, in px: from the middle of the tile
## against the buildings to the middle of the tile at the curb.
func far_lane_px() -> float:
	return _far_lane_px

# ----------------------------------------------------------------- the street that binds ---

## The widest a street is, in tiles: for a lead or a look ahead, which has to be long enough
## whichever street it is kept on.
func widest_street() -> int:
	return _widest

## The same in px.
func widest_street_px() -> float:
	return _widest_px

## The narrowest a street is, in px: for a bound a reach has to stay under on every street.
func narrowest_street_px() -> float:
	return _narrowest_px

## The longer of the two periods, in px: no street and block of the map are longer.
func longest_period_px() -> float:
	return _longest_period_px

# --------------------------------------------------------------------- on the map ---

## The whole map in tiles: a street on every side of every block.
func map_tiles() -> Vector2i:
	return Vector2i(_up.end_of(Tuning.CITY_BLOCKS.x), _across.end_of(Tuning.CITY_BLOCKS.y))

## The tiles of one block, without the streets round it.
func block_rect(which: Vector2i) -> Rect2i:
	return Rect2i(which.x * _up_period + _up_width, which.y * _across_period + _across_width,
			_block, _block)

## The tiles a rect of blocks spans, **the streets between them included**.
##
## For one block that is `block_rect()`. For a 2x2 zone it is two blocks and the street between them
## on each side, because the block interiors and the streets between them are contiguous, which is
## the whole reason a four-block calm zone can be one rect of grass rather than four with roads
## through it.
func blocks_rect(blocks: Rect2i) -> Rect2i:
	var first := block_rect(blocks.position)
	var last := block_rect(blocks.end - Vector2i.ONE)
	return Rect2i(first.position, last.end - first.position)

## The block a tile is in, or the one before the street it is in.
func block_of(tile: Vector2i) -> Vector2i:
	return streets_before(tile - box_size())

## The first tile of the junction box of `junction`.
func box_origin(junction: Vector2i) -> Vector2i:
	return Vector2i(junction.x * _up_period, junction.y * _across_period)

## A junction box's size, in tiles.
func box_size() -> Vector2i:
	return Vector2i(_up_width, _across_width)

## The tiles of the junction box of `junction`: as wide as the street running up and as high as the
## one running across.
func box_rect(junction: Vector2i) -> Rect2i:
	return Rect2i(junction.x * _up_period, junction.y * _across_period, _up_width, _across_width)

## The middle of the junction box of `junction`, in tiles.
func box_middle(junction: Vector2i) -> Vector2:
	return Vector2(box_origin(junction)) + Vector2(box_size()) * 0.5

## The square of sidewalk at one corner of the junction box of `junction`, where the sidewalks of its two
## streets meet. `corner` is `Vector2i(0 west or 1 east, 0 north or 1 south)`.
func corner_rect(junction: Vector2i, corner: Vector2i) -> Rect2i:
	var past_the_road := Vector2i(_up.road_end(), _across.road_end())
	return Rect2i(box_origin(junction) + corner * past_the_road, Vector2i(_sidewalk, _sidewalk))

## The point of that corner nearest the middle of the box, in px, where the edges of its two roads meet:
## the sidewalk of the corner lies away from it on both axes. `corner` is `corner_rect()`'s.
func curb_corner(junction: Vector2i, corner: Vector2i) -> Vector2:
	return Vector2(
			_up.start_px(junction.x) + _up.px_of(_up.road_end() if corner.x == 1 else _up.road_start()),
			_across.start_px(junction.y) + _across.px_of(_across.road_end() if corner.y == 1 else _across.road_start()))

## The junction a tile stands in, the pair of streets that cross there, or `(-1, -1)` where it is not
## inside one.
##
## A junction is the one piece of street that belongs to two streets at once, which is why it
## needs a name of its own: a lane is a queue and a junction is a **box**, and two cars on
## crossing arms can each have a clear lane ahead while both are about to be in the same box.
func junction_at(tile: Vector2i) -> Vector2i:
	if posmod(tile.x, _up_period) >= _up_width or posmod(tile.y, _across_period) >= _across_width:
		return Vector2i(-1, -1)
	return streets_before(tile)

## How far into a street a tile lies on each axis: `x` across the street running up it is in, `y`
## across the one running across, `-1` where it is in none. A tile in both is in a junction.
func offsets_at(tile: Vector2i) -> Vector2i:
	var x := posmod(tile.x, _up_period)
	var y := posmod(tile.y, _across_period)
	return Vector2i(x if x < _up_width else -1, y if y < _across_width else -1)

## The street running up the screen where `vertical`, and across it where not, that `coordinate` lies
## in, or `-1` where it lies in a block (`StreetSection.street_at()`).
func street_at(vertical: bool, coordinate: int) -> int:
	var period := _up_period if vertical else _across_period
	if posmod(coordinate, period) >= (_up_width if vertical else _across_width):
		return -1
	return floori(float(coordinate) / float(period))

## Which side of its street's road a tile's sidewalk lies on, as a step across the street away from the road:
## zero on the road, in a junction box, which has sidewalks of two streets, and off the streets.
func sidewalk_side_at(tile: Vector2i) -> Vector2i:
	var x := posmod(tile.x, _up_period)
	var y := posmod(tile.y, _across_period)
	if (x < _up_width) == (y < _across_width):
		return Vector2i.ZERO
	if x < _up_width:
		return Vector2i.LEFT if x < _sidewalk \
				else Vector2i.RIGHT if x >= _up_width - _sidewalk else Vector2i.ZERO
	return Vector2i.UP if y < _sidewalk \
			else Vector2i.DOWN if y >= _across_width - _sidewalk else Vector2i.ZERO

## The street running up and the one running across that a tile is in or past (`StreetSection.index_at()`
## on each axis): the junction its block or its box is counted from.
func streets_before(tile: Vector2i) -> Vector2i:
	return Vector2i(floori(float(tile.x) / float(_up_period)), floori(float(tile.y) / float(_across_period)))

## The tiles of the street leaving `junction` east where `horizontal` and south where not, between its
## two junction boxes: one block long and one street wide.
func street_rect(junction: Vector2i, horizontal: bool) -> Rect2i:
	var origin := box_origin(junction)
	if horizontal:
		return Rect2i(origin.x + _up_width, origin.y, _block, _across_width)
	return Rect2i(origin.x, origin.y + _across_width, _up_width, _block)

## The two sidewalks along `rect`, a stretch of street as wide as the street is and running across
## the screen where `horizontal`: the low one first.
func sidewalk_bands(rect: Rect2i, horizontal: bool) -> Array[Rect2i]:
	var across_it := Vector2i.DOWN if horizontal else Vector2i.RIGHT
	var size := Vector2i(rect.size.x, _sidewalk) if horizontal else Vector2i(_sidewalk, rect.size.y)
	var far := across_it * streets(not horizontal).road_end()
	return [Rect2i(rect.position, size), Rect2i(rect.position + far, size)]

## `rect`, a block's or a lot's tiles, with the streets round it and their junction boxes.
func with_the_streets_round(rect: Rect2i) -> Rect2i:
	return rect.grow_individual(_up_width, _across_width, _up_width, _across_width)

## **The radius of the tightest circle a car turns on anywhere on these streets**, on the ground before the camera
## shortens it (`UnshortenedGround`): the nearer of the two directions' lanes to its own curb, which is the circle
## that fits the corner of a junction box between the lane a car leaves and the one it joins.
func tightest_turn() -> float:
	return minf(_lane_from_its_curb(_up), _lane_from_its_curb(_across))

static func _lane_from_its_curb(street: StreetSection) -> float:
	var lane := street.lane(street.road_start())
	return UnshortenedGround.length_of_seen(not street.runs_up(), lane.line() - lane.band().x)

# ------------------------------------------------------------ a point across its street ---

## **Where the curb runs beside the road lane `at` stands in**: `at` moved across its street onto
## the line between that lane and the sidewalk on the lane's own side, kept where it is along the
## street.
##
## **`at` itself where it is on no one street's road**: a junction box, which is in two streets at
## once and has no one curb beside it, a sidewalk, or ground off the streets. A point already on a curb
## line is kept, so asking twice answers what asking once did: the low curb is the lane's own edge, and
## the high one is the edge of the sidewalk beyond it. Geometry alone: what is painted on the ground is
## not read, and the one caller places only on a carriageway (`EventDef.stands_at_its_kerb()`, the
## roadblock).
func curb_beside(at: Vector2) -> Vector2:
	return _across_its_street(at, false)

## **Where the middle of the street runs that the road lane `at` stands in**: `at` moved across its
## street onto the line halfway between its two curbs, kept where it is along the street. `at` itself
## where `curb_beside()` finds no one street's road (`EventDef.stands_mid_street()`, the closing
## roadblock).
func street_middle_beside(at: Vector2) -> Vector2:
	return _across_its_street(at, true)

## Shared by `curb_beside()` and `street_middle_beside()`: `at` moved across its street to the
## street's middle line, or to the curb on its own side.
func _across_its_street(at: Vector2, to_the_middle: bool) -> Vector2:
	var offsets := offsets_at(_grid.tile_at(at))
	if (offsets.x >= 0) == (offsets.y >= 0):
		return at
	var vertical := offsets.x >= 0
	var street := streets(vertical)
	var offset := offsets.x if vertical else offsets.y
	if not street.is_road(offset):
		return at
	var coordinate := at.x if vertical else at.y
	var into := street.into_px(coordinate)
	var line := street.width_px() * 0.5 if to_the_middle \
			else street.px_of(street.road_start()) if into < street.width_px() * 0.5 \
			else street.px_of(street.road_end())
	return at + (Vector2.RIGHT if vertical else Vector2.DOWN) * (line - into)
