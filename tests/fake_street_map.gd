class_name FakeStreetMap
extends CityMap
## A stand-in for a city's map, handed to what asks a map about the tiles of a street (`HerWay`,
## `FarSidewalk`, `SeenThings`), so the check builds no city: it answers the tile types laid on it
## (a building anywhere else) and the closures set on it, and the lattice's own answers about
## corridors and sidewalks (`CityMap.pavement_inward()`, `corridor_offsets()`) as the real map gives
## them, which is why a street is laid at a lattice position (`StreetSection.period()`). A helper, not a
## suite: the runner loads only `test_*.gd`.

var _ground := {}
var _closed := {}
var _obstructed := {}
var _barred_from := -1

## A map on `street_lattice`, the game's unless a suite hands another.
func _init(street_lattice: StreetLattice = Lattices.game()) -> void:
	super(street_lattice)

## Lays `type` on `tile`.
func lay(tile: Vector2i, type: GameEnums.TileType) -> void:
	_ground[tile] = type

## Shuts `tile`, as a closure does.
func close(tile: Vector2i) -> void:
	_closed[tile] = true

## Stands a solid body on `tile`, as a hard seal's does, and bars the street from its row on down the screen
## (`is_barred_at()`), the way a seal shuts the street segment it stands on.
func seal(tile: Vector2i) -> void:
	_obstructed[tile] = true
	_barred_from = tile.y

## Lays a street's corridor: sidewalk, carriageway, sidewalk across it, `length` tiles long from
## `first`, running down the screen when `down` is true and across it otherwise. The sidewalk lanes are
## the two tiles at offsets 0 and 1 and at the last two.
func lay_a_street(first: Vector2i, length: int, down: bool) -> void:
	var street := lattice().streets(down)
	for along in length:
		for offset in street.width():
			var type := GameEnums.TileType.ROAD if street.is_road(offset) else GameEnums.TileType.SIDEWALK
			lay(first + (Vector2i(offset, along) if down else Vector2i(along, offset)), type)

## Overrides CityMap.tile_at.
func tile_at(tile: Vector2i) -> GameEnums.TileType:
	return _ground.get(tile, GameEnums.TileType.BUILDING)

## Overrides WorldMap.is_obstructed.
func is_obstructed(tile: Vector2i) -> bool:
	return _obstructed.has(tile)

## Overrides CityMap.is_barred_at.
func is_barred_at(tile: Vector2i) -> bool:
	return _barred_from >= 0 and tile.y >= _barred_from

## Overrides CityMap.is_closed.
func is_closed(tile: Vector2i) -> bool:
	return _closed.has(tile)

## Overrides CityMap.is_walkable.
func is_walkable(tile: Vector2i) -> bool:
	return Tile.is_walkable(tile_at(tile))

## Overrides CityMap.is_carriageway.
func is_carriageway(tile: Vector2i) -> bool:
	return Tile.is_road(tile_at(tile))

## Overrides CityMap.is_open.
func is_open(tile: Vector2i) -> bool:
	return not _closed.has(tile) and Tile.is_walkable(tile_at(tile))
