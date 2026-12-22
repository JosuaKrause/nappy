class_name CitySizes
extends RefCounted
## **The sizes a city is laid out by**: a block's width and depth, a tile's width and height inside a block, how wide
## the sidewalks and the road of a street of each direction are, what a building needs, and how far its roof is drawn over
## the sidewalk behind it. One object, made once from the run's settings and handed to the lattice (`StreetLattice`), which every reader of the
## city's layout is handed in turn and which hands it on (`StreetLattice.sizes()`). Nobody reads a size from anywhere
## else, so a run played on other sizes is the same code with another object.
##
## `of_the_game()` answers the sizes the game is played on, `Tuning`'s, and this file is their one reader
## (`tools/check_lattice_readers.py`). `read()` answers them with the run's settings in place of its own.
##
## **It never changes, and it holds any numbers it is given**: `refusal()` says in one line why a city cannot be laid
## out on them, and is asked before one is (`RunConfig.settings_refusal()`).
##
## Numbers only: no map, no street's arithmetic (`StreetSection`) and nothing that stands on the ground.

## The fewest and the most tiles a block may be, each way: under ten a court has no building round it at four rows, and
## over fourteen the walk to a park outlasts a day.
const BLOCK_TILES := Vector2i(10, 14)
## The least and the most px a tile inside a block may be, each way.
const TILE_PX := Vector2i(28, 48)
## The least and the most px a sidewalk may be: under the first its two tiles are too narrow to step over
## (`StreetSection.refusal_of()`), and over the second she gets past a parked van, which has to shut the sidewalk it
## stands on (`EventDef.validate()`; `tests/probes/city_sizes_rows.gd` prints which rows bind).
const SIDEWALK_PX := Vector2i(64, 96)
## The least and the most px a road may be: two lanes a car wide each, and as wide as four tiles are taken.
const ROAD_PX := Vector2i(64, 208)
## The tiles a road may have across, fewest and most: the count is worked out from its width (`_road_tiles_for()`).
const ROAD_TILES := Vector2i(2, 4)
## The least rows of a building that may be asked for, fewest and most, an even number of them: a floor is two rows.
const HOUSE_ROWS := Vector2i(2, 6)
const ARCHWAYS := Vector2i(1, 2)
## The least and the most px a roof may be drawn over the sidewalk behind its building: none, and a whole cell of a front
## (`Building.reach_over_the_sidewalk()`).
const ROOF_REACH_PX := Vector2i(0, 32)

## **How wide the streets of one direction are**: one sidewalk and the road, each in px and in the tiles that share the
## px out (`StreetSection`).
class Street extends RefCounted:
	var _sidewalk_px: int
	var _road_px: int
	var _sidewalk_tiles: int
	var _road_tiles: int

	func _init(sidewalk_wide: int, road_wide: int, sidewalk_across: int, road_across: int) -> void:
		_sidewalk_px = sidewalk_wide
		_road_px = road_wide
		_sidewalk_tiles = sidewalk_across
		_road_tiles = road_across

	## One sidewalk's width, in px.
	func sidewalk_px() -> int:
		return _sidewalk_px

	## The road's width, in px.
	func road_px() -> int:
		return _road_px

	## One sidewalk's width, in tiles.
	func sidewalk_tiles() -> int:
		return _sidewalk_tiles

	## The road's width, in tiles.
	func road_tiles() -> int:
		return _road_tiles

	## Why a street cannot be this wide, or `""` where it can.
	func refusal() -> String:
		var of_the_sidewalk := StreetSection.refusal_of(_sidewalk_px, _sidewalk_tiles)
		return of_the_sidewalk if of_the_sidewalk != "" else StreetSection.refusal_of(_road_px, _road_tiles)

	## Its widths as `--streets-up` and `--streets-across` take them.
	func words() -> String:
		return "%d,%d" % [_sidewalk_px, _road_px]

var _block: Vector2i
var _tile: Vector2i
var _up: Street
var _across: Street
var _house_rows: int
var _archways: int
var _roof_reach: int
## What a setting said that no size could be read from (`read()`), which refuses the sizes, or `""`.
var _unread := ""

## A block in tiles and a tile inside it in px, each its width and its depth; the streets running up the screen and the
## ones running across it; the fewest rows deep a building is, the archways a courtyard is cut with, and how many px a
## roof is drawn over the sidewalk behind its building.
func _init(block_tiles: Vector2i, tile_px: Vector2i, streets_up: Street, streets_across: Street, house_rows: int,
		archways: int, roof_reach: int) -> void:
	_block = block_tiles
	_tile = tile_px
	_up = streets_up
	_across = streets_across
	_house_rows = house_rows
	_archways = archways
	_roof_reach = roof_reach

## The sizes the game is played on, as `Tuning` has them.
static func of_the_game() -> CitySizes:
	return CitySizes.new(Vector2i(Tuning.BLOCK_TILES_WIDE, Tuning.BLOCK_TILES_DEEP),
			Vector2i.ONE * Tuning.TILE_SIZE,
			Street.new(Tuning.SIDEWALK_PX_UP, Tuning.ROAD_PX_UP, Tuning.SIDEWALK_WIDTH, Tuning.ROAD_TILES_UP),
			Street.new(Tuning.SIDEWALK_PX_ACROSS, Tuning.ROAD_PX_ACROSS, Tuning.SIDEWALK_WIDTH,
					Tuning.ROAD_TILES_ACROSS),
			Tuning.MIN_BUILDING_ROWS, Tuning.COURTYARD_ARCHWAYS, Tuning.ROOF_REACH_PX)

# --------------------------------------------------------------------- as they are asked for ---

## **The names of the settings**, which are the flags' own without their dashes (`--block`) and the page's query
## parameters (`?block=`), each with how its value is written.
const SETTINGS := {
	"block": "two whole numbers of tiles, wide and deep, as 10x13",
	"tile": "two whole numbers of px, wide and high, as 32x32",
	"streets-up": "two whole numbers of px, a sidewalk and the road, as 80,128",
	"streets-across": "two whole numbers of px, a sidewalk and the road, as 72,96",
	"house-rows": "a whole number, as 4",
	"archways": "a whole number, as 2",
	"roof-reach": "a whole number of px, as 16",
}

## **The game's sizes with every setting of `asked` in place of its own**: `asked` maps a name of `SETTINGS` to the
## words it was given. A value that cannot be read changes nothing and refuses the sizes, naming the setting.
static func read(asked: Dictionary) -> CitySizes:
	var sizes := of_the_game()
	var unread := ""
	for setting: String in SETTINGS:
		if not asked.has(setting):
			continue
		var said: String = asked[setting]
		var numbers := _numbers_in(said, "," if setting.begins_with("streets") else "x")
		if numbers.size() != (1 if setting in ["house-rows", "archways", "roof-reach"] else 2):
			unread = "%s '%s' is not %s" % [setting, said, SETTINGS[setting]]
			break
		match setting:
			"block": sizes = sizes._with_block(Vector2i(numbers[0], numbers[1]))
			"tile": sizes = sizes._with_tile(Vector2i(numbers[0], numbers[1]))
			"streets-up": sizes = sizes._with_streets(true, numbers[0], numbers[1])
			"streets-across": sizes = sizes._with_streets(false, numbers[0], numbers[1])
			"house-rows": sizes = sizes._with_house_rows(numbers[0])
			"archways": sizes = sizes._with_archways(numbers[0])
			"roof-reach": sizes = sizes._with_roof_reach(numbers[0])
	sizes._unread = unread
	return sizes

static func _numbers_in(said: String, between: String) -> Array[int]:
	var numbers: Array[int] = []
	for word in said.split(between):
		if not word.is_valid_int():
			return []
		numbers.append(int(word))
	return numbers

# --------------------------------------------------------------- one of them changed ---

## These sizes on blocks of `tiles`, wide and deep.
func _with_block(tiles: Vector2i) -> CitySizes:
	return CitySizes.new(tiles, _tile, _up, _across, _house_rows, _archways, _roof_reach)

## These sizes with a tile inside a block of `px`, wide and high.
func _with_tile(px: Vector2i) -> CitySizes:
	return CitySizes.new(_block, px, _up, _across, _house_rows, _archways, _roof_reach)

## These sizes with the streets running up the screen (`runs_up`) or across it given a sidewalk and a road of that many
## px. The road's tiles are as many as before where they can share the new width out, and else the fewest that can.
func _with_streets(runs_up: bool, sidewalk_px: int, road_px: int) -> CitySizes:
	var was := _up if runs_up else _across
	var now := Street.new(sidewalk_px, road_px, was.sidewalk_tiles(), _road_tiles_for(road_px, was.road_tiles()))
	return CitySizes.new(_block, _tile, now if runs_up else _up, _across if runs_up else now, _house_rows, _archways,
			_roof_reach)

## These sizes with buildings at least `rows` rows deep.
func _with_house_rows(rows: int) -> CitySizes:
	return CitySizes.new(_block, _tile, _up, _across, rows, _archways, _roof_reach)

## These sizes with `count` archways to a courtyard.
func _with_archways(count: int) -> CitySizes:
	return CitySizes.new(_block, _tile, _up, _across, _house_rows, count, _roof_reach)

## These sizes with a roof drawn `px` over the sidewalk behind its building.
func _with_roof_reach(px: int) -> CitySizes:
	return CitySizes.new(_block, _tile, _up, _across, _house_rows, _archways, px)

static func _road_tiles_for(px: int, before: int) -> int:
	if StreetSection.refusal_of(px, before) == "":
		return before
	for tiles in range(ROAD_TILES.x, ROAD_TILES.y + 1):
		if StreetSection.refusal_of(px, tiles) == "":
			return tiles
	return before

# --------------------------------------------------------------------- what they are ---

## A block's size in tiles: `x` its width across the screen, `y` its depth up it.
func block() -> Vector2i:
	return _block

## A tile's size in px inside a block: `x` its width, `y` its height.
func tile() -> Vector2i:
	return _tile

## A tile inside a block as long as it is on average over both ways, in px: what a walk that goes both ways is counted
## in tiles by.
func mean_tile_px() -> float:
	return (_tile.x + _tile.y) * 0.5

## The streets running up the screen where `runs_up`, and across it where not.
func streets(runs_up: bool) -> Street:
	return _up if runs_up else _across

## The fewest rows deep a building is, every one a row of wall and the rest roof.
func house_rows() -> int:
	return _house_rows

## How many archways a courtyard is cut with, each onto a street of its own.
func archways() -> int:
	return _archways

## How many px a roof is drawn over the sidewalk behind its building.
func roof_reach() -> int:
	return _roof_reach

## The sizes in one line, in the words the flags take (`DevFlags`), for the readout and the run log.
func words() -> String:
	return "block %dx%d  tile %dx%d  streets-up %s  streets-across %s  house-rows %d  archways %d  roof-reach %d" % [
			_block.x, _block.y, _tile.x, _tile.y, _up.words(), _across.words(), _house_rows, _archways,
			_roof_reach]

## **Why no city is laid out on these sizes**, in one line, or `""` where one is.
func refusal() -> String:
	if _unread != "":
		return _unread
	for axis in 2:
		if _block[axis] < BLOCK_TILES.x or _block[axis] > BLOCK_TILES.y:
			return "a block of %dx%d tiles: each way it is %d to %d" % [_block.x, _block.y, BLOCK_TILES.x, BLOCK_TILES.y]
		if _tile[axis] < TILE_PX.x or _tile[axis] > TILE_PX.y or _tile[axis] % 2 != 0:
			return "a tile of %dx%d px: each way it is an even number, %d to %d" % [_tile.x, _tile.y, TILE_PX.x, TILE_PX.y]
	for street: Street in [_up, _across]:
		var which := "streets running up" if street == _up else "streets running across"
		if street.sidewalk_px() < SIDEWALK_PX.x or street.sidewalk_px() > SIDEWALK_PX.y:
			return "%s: a sidewalk is %d to %d px, not %d" % [which, SIDEWALK_PX.x, SIDEWALK_PX.y, street.sidewalk_px()]
		if street.road_px() < ROAD_PX.x or street.road_px() > ROAD_PX.y:
			return "%s: a road is %d to %d px, not %d" % [which, ROAD_PX.x, ROAD_PX.y, street.road_px()]
		if street.refusal() != "":
			return "%s: %s" % [which, street.refusal()]
	if _house_rows < HOUSE_ROWS.x or _house_rows > HOUSE_ROWS.y or _house_rows % 2 != 0:
		return "buildings of %d rows: the least is an even number, %d to %d" % [_house_rows, HOUSE_ROWS.x, HOUSE_ROWS.y]
	if _archways < ARCHWAYS.x or _archways > ARCHWAYS.y:
		return "%d archways to a courtyard: it has %d or %d" % [_archways, ARCHWAYS.x, ARCHWAYS.y]
	if _roof_reach < ROOF_REACH_PX.x or _roof_reach > ROOF_REACH_PX.y:
		return "a roof %d px over the sidewalk behind it: it is %d to %d" % [_roof_reach, ROOF_REACH_PX.x, ROOF_REACH_PX.y]
	if _block.y < 2 * _house_rows + Tuning.ALLEY_WIDTH_TILES:
		return "a block %d tiles deep holds no two buildings of %d rows with an alley between them, %d tiles do" \
				% [_block.y, _house_rows, 2 * _house_rows + Tuning.ALLEY_WIDTH_TILES]
	return ""
