class_name Lattices
extends RefCounted
## **The street lattices a suite stands its ground on** (`StreetLattice`): the game's own, and one
## whose two directions differ. A helper, not a suite: the runner loads only `test_*.gd`.

static var _game: StreetLattice = null

## The lattice the game lays its cities out on, made once a process and never written to.
static func game() -> StreetLattice:
	if _game == null:
		_game = StreetLattice.new(CitySizes.of_the_game())
	return _game

## The streets and blocks of `lattice`, the game's where none is named, played by the ground rule `rule`.
static func under(rule: GroundRule, lattice: StreetLattice = null) -> StreetLattice:
	return StreetLattice.new((lattice if lattice != null else game()).sizes(), rule)

## **A lattice of square blocks and streets counted in tiles**: a block's side, one sidewalk, the road of a street
## running across the screen and of one running up it, and then in px the sidewalk and the road of one running across
## and of one running up, each left out (`0`) where its tiles are 32 px. A court's archways are the
## game's, and so are a building's least rows where the block holds two such buildings and an alley between them, else the
## most even count it does: two on a block of eight, where no city could be laid out on the game's four (`housed()`).
static func of(block: int, sidewalk: int, road_across: int, road_up: int, sidewalk_px_across := 0,
		road_px_across := 0, sidewalk_px_up := 0, road_px_up := 0) -> StreetLattice:
	var game_sizes := CitySizes.of_the_game()
	var rows := mini(game_sizes.house_rows(), (block - Tuning.ALLEY_WIDTH_TILES) / 4 * 2)
	return StreetLattice.new(CitySizes.new(Vector2i.ONE * block, Vector2i.ONE * 32,
			_street(sidewalk, road_up, sidewalk_px_up, road_px_up),
			_street(sidewalk, road_across, sidewalk_px_across, road_px_across),
			rows, game_sizes.archways(), game_sizes.roof_reach()))

## **The streets and blocks of a run started on other sizes**: `asked` in the words of the flags, each setting left out
## the game's (`CitySizes.read()`).
static func asked_for(asked: Dictionary) -> StreetLattice:
	return StreetLattice.new(CitySizes.read(asked))

static func _street(sidewalk: int, road: int, sidewalk_px: int, road_px: int) -> CitySizes.Street:
	return CitySizes.Street.new(sidewalk_px if sidewalk_px != 0 else sidewalk * 32,
			road_px if road_px != 0 else road * 32, sidewalk, road)

## The streets and blocks of `lattice` with buildings at least `rows` rows deep and `archways` ways into a court.
static func housed(lattice: StreetLattice, rows: int, archways := 1) -> StreetLattice:
	var sizes := lattice.sizes()
	return StreetLattice.new(CitySizes.new(sizes.block(), sizes.tile(), sizes.streets(true), sizes.streets(false), rows,
			archways, sizes.roof_reach()))

## The game's streets running up the screen.
static func up() -> StreetSection:
	return game().up()

## The game's streets running across the screen.
static func across() -> StreetSection:
	return game().across()

## **Where `tile` lies in px on `lattice`'s grid** (the game's where none is named), counted in tiles and their
## fractions: the start of the tile its whole part names and that tile's own size again times its fraction, so
## `x + 0.5` is the middle of tile `x` and `x + 1.0` the line between it and the next, whatever the two tiles' sizes.
## What a suite writes in place of a tile count times 32.
static func px_at(tile: Vector2, lattice: StreetLattice = null) -> Vector2:
	var grid := (lattice if lattice != null else game()).grid()
	var whole := Vector2i(tile.floor())
	return grid.start_of(whole) + (tile - Vector2(whole)) * grid.size_of(whole)

## The tiles of a map of the game's streets with `blocks` blocks along each axis and a street on every side of
## each: a hand-drawn lattice of a few junction boxes, where the game's own map has `Tuning.CITY_BLOCKS`.
static func map_of(blocks: Vector2i) -> Vector2i:
	return Vector2i(up().end_of(blocks.x), across().end_of(blocks.y))

## The tiles of `junction`'s box in the row that touches the street leaving it toward `step`: as many as that street is
## wide.
static func box_edge(junction: Vector2i, step: Vector2i) -> Array[Vector2i]:
	var box := game().box_rect(junction)
	var unit := Vector2i(signi(step.x), signi(step.y))
	var tiles: Array[Vector2i] = []
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			if not box.has_point(Vector2i(x, y) + unit):
				tiles.append(Vector2i(x, y))
	return tiles

## The paving of the precinct `span` (`CityMap.precinct_stretches()`: its direction, its street and its first and last
## block), from the box before its first block to the box past its last, as wide as its street.
static func precinct_paving(span: Vector4i, lattice: StreetLattice = null) -> Rect2i:
	lattice = lattice if lattice != null else game()
	var vertical := span.x == 1
	var street := lattice.streets(vertical)
	var crossing := lattice.cross_streets(vertical)
	var from := crossing.end_of(span.z)
	var length := crossing.start_of(span.w + 1) - from
	return Rect2i(street.start_of(span.y), from, street.width(), length) if vertical \
			else Rect2i(from, street.start_of(span.y), length, street.width())

## Lays a street of `map`'s lattice on it, sidewalk, road and sidewalk across, `length` tiles long from `from` and
## running up the screen where `vertical`, across it where not: the ground of a hand-drawn map that is not laid by
## `StreetLayout`.
static func lay_a_street(map: CityMap, from: Vector2i, length: int, vertical: bool) -> void:
	var street := map.lattice().streets(vertical)
	for offset in street.width():
		map.fill_rect(Rect2i(from + Vector2i(offset, 0), Vector2i(1, length)) if vertical
				else Rect2i(from + Vector2i(0, offset), Vector2i(length, 1)),
				GameEnums.TileType.ROAD if street.is_road(offset) else GameEnums.TileType.SIDEWALK)

## The wider of the game's two roads, in px: what a horn has to leave her time to cross whichever street
## the car is on.
static func widest_road_px() -> float:
	return game().widest_road_px()

## **A lattice whose streets are seven tiles wide up the screen and six across it**, on blocks of
## `block` tiles with sidewalks of `sidewalk`: what holds a reader to asking for the street it
## means, since one that takes the other direction's number is right on the game's lattice and wrong
## on this one. The road is what is left between the sidewalks.
static func seven_up_six_across(block: int, sidewalk: int) -> StreetLattice:
	return of(block, sidewalk, 6 - 2 * sidewalk, 7 - 2 * sidewalk)

## **A lattice wider than the game's will be**: streets nine tiles wide up the screen and eight across it,
## on blocks of `block` tiles with sidewalks of `sidewalk`, the road what is left between the sidewalks.
static func nine_up_eight_across(block: int, sidewalk: int) -> StreetLattice:
	return of(block, sidewalk, 8 - 2 * sidewalk, 9 - 2 * sidewalk)

## **A lattice of square tiles**: every tile 32 px a side, so a sidewalk and a road of two tiles are 64 px each, on blocks
## of eight tiles. What a case worked out by hand in px of such a street stands on, whatever widths the game's streets have.
static func square_tiles() -> StreetLattice:
	return of(8, 2, 2, 2)

## **A lattice of the widths the player chose by eye for the city's streets** (inbox #2425 and #2427 in speckled-marmot;
## inbox #2434 in bouncy-llama): a street running up the screen has sidewalks of 80 px and a road of 128, one running
## across it 72 and 96, on blocks of ten tiles. Their tiles across are 40 40, 44 40 44, 40 40 and 36 36, 48 48,
## 36 36, so a reader that takes a tile across a street for 32 px is wrong on this one. The game's own lattice is
## made of the same numbers (`game()`); this one is built from them as written, so a case that names the player's
## streets says so.
static func the_players_streets() -> StreetLattice:
	return of(10, 2, 2, 3, 72, 96, 80, 128)
