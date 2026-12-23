class_name StreetSide
extends RefCounted
## **One sidewalk of one street between two crossings, in px**: what a street fixture is placed on. Its tiles are
## counted from either end, the tile at the crossing being the first, and a place across it from the edge of its road,
## so a placer writes the rule as it is said (the third tile from this end, 6 px behind the road) whatever the
## street's direction, the length of its blocks and the size of its tiles.
##
## A value over the city's lattice (`StreetLattice`), with no map: what is painted on the side, and what opens onto it,
## is the map's.

var _key: Vector3i
var _lane: int
var _runs_up: bool
var _toward_the_road: Vector2i
var _tiles: Rect2i
var _ground: Rect2
var _curb_lane: Rect2
var _grid: TileGrid

## The side of the street `key` (`StreetNetwork.Segment.key()`) on `lattice` whose lane against the curb is the
## one `curb_offset` tiles into the street (`StreetSection.curb_lanes()`).
func _init(lattice: StreetLattice, key: Vector3i, curb_offset: int) -> void:
	_key = key
	_lane = curb_offset
	_runs_up = key.z == 1
	_grid = lattice.grid()
	var street := lattice.streets(_runs_up)
	var is_the_low_one := curb_offset < street.road_start()
	var across := Vector2i.RIGHT if _runs_up else Vector2i.DOWN
	_toward_the_road = across if is_the_low_one else -across
	var between := lattice.street_rect(Vector2i(key.x, key.y), not _runs_up)
	_tiles = lattice.sidewalk_bands(between, not _runs_up)[0 if is_the_low_one else 1]
	_ground = _grid.rect_of(_tiles)
	var curb := Rect2i(between.position + across * curb_offset, _tiles.size)
	if _runs_up:
		curb.size.x = 1
	else:
		curb.size.y = 1
	_curb_lane = _grid.rect_of(curb)

## Which side it is, as one value: its street's key and its curb lane's offset. What a set of sides is keyed on.
func identity() -> Vector4i:
	return Vector4i(_key.x, _key.y, _key.z, _lane)

## The key of its street.
func street() -> Vector3i:
	return _key

## The offset of its lane against the curb, as its street counts its tiles.
func lane() -> int:
	return _lane

## Whether its street runs up the screen.
func runs_up() -> bool:
	return _runs_up

## The step across the street from it to its road.
func toward_the_road() -> Vector2i:
	return _toward_the_road

## Its tiles.
func tiles() -> Rect2i:
	return _tiles

## Its ground, in px.
func ground() -> Rect2:
	return _ground

## The ground of its lane against the curb, in px.
func curb_lane() -> Rect2:
	return _curb_lane

## The tile of it `place` lies in.
func tile_at(place: Vector2) -> Vector2i:
	return _grid.tile_at(place)

## The block it runs along, which lies past the edge of the lattice for the outer side of the city's edge.
func block() -> Vector2i:
	var after := Vector2i(_key.x, _key.y)
	return after if _toward_the_road.x + _toward_the_road.y < 0 else after + _toward_the_road * -1

## The ground of `count` of its tiles along, as wide as it is, from the tile `first` (1 at the crossing) of the
## end at the higher coordinate where `from_the_far_end` and of the other where not.
func stretch(from_the_far_end: bool, first: int, count: int) -> Rect2:
	var part := _tiles
	var from := _length() - (first - 1) - count if from_the_far_end else first - 1
	if _runs_up:
		part = Rect2i(_tiles.position.x, _tiles.position.y + from, _tiles.size.x, count)
	else:
		part = Rect2i(_tiles.position.x + from, _tiles.position.y, count, _tiles.size.y)
	return _grid.rect_of(part)

## A foot of `size` px whose low edge along the side lies at `along` and whose near face lies `behind` px behind
## the edge of the road.
func foot_at(along: float, size: Vector2, behind: float) -> Rect2:
	var at := Vector2.ZERO
	if _runs_up:
		at = Vector2(_ground.end.x - behind - size.x if _toward_the_road.x > 0 else _ground.position.x + behind, along)
	else:
		at = Vector2(along, _ground.end.y - behind - size.y if _toward_the_road.y > 0 else _ground.position.y + behind)
	return Rect2(at, size)

## **The cross-sections `foot` takes**: the ground of the side as wide as it is, as far along as the foot goes, and
## `more_tiles` tiles further to either side.
func cross_section(foot: Rect2, more_tiles := 0) -> Rect2:
	var tile := _grid.size_of(_tiles.position)
	if _runs_up:
		var up := tile.y * more_tiles
		return Rect2(_ground.position.x, foot.position.y - up, _ground.size.x, foot.size.y + 2.0 * up)
	var on := tile.x * more_tiles
	return Rect2(foot.position.x - on, _ground.position.y, foot.size.x + 2.0 * on, _ground.size.y)

## The ground of the side before `opening`, tiles of the block an alley or an archway takes, and `more_tiles` tiles
## further to either side; an empty rect where the opening does not touch the side.
func ground_before(opening: Rect2i, more_tiles: int) -> Rect2:
	var frontage := Rect2i(_tiles.position - _toward_the_road, _tiles.size)
	if not frontage.intersects(opening):
		return Rect2()
	return cross_section(_grid.rect_of(opening), more_tiles)

## How many tiles it is long.
func _length() -> int:
	return _tiles.size.y if _runs_up else _tiles.size.x
