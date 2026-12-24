class_name RoadDugUp
extends RefCounted
## **Where the road of a street closed for roadworks is dug up, wall to wall, and the ground that takes.** Nobody walks over a
## trench: its tiles are closed ground to everybody (`CityMap.close_streets()`), and its body stops her (`City`).
##
## **It is dug only where it is in nobody's way** (`in_the_street()`). An alley or an archway may open on a closed street between
## its two barriers, and whoever comes out of it walks there. The trench lies clear of every such opening, and with all of them to
## the same side of it, so it parts none from another and takes only ground that leads nowhere: what `ClosurePlanner` found
## reachable before it accepted the closure still is. Nor does it lie under a street tree or the foot of a lamp or a hydrant,
## nor on a pedestrian street, since what is dug up here is asphalt with its yellow line. A street with no such place keeps its
## barriers and is not dug up.
##
## Nothing else stands on a street that is dug up (`CityMap.is_dug_up()`): it takes most of the ground between the barriers.

## How far above the middle of the lower barrier the middle of a trench lies on a street running up, and how far below the upper
## one's where it does not fit there: beside a barrier and not half way between the two, where nobody before either would see it.
const _FROM_THE_LOWER_BARRIER := 64.0
const _FROM_THE_UPPER_BARRIER := 100.0
## How far the middle of a trench on a street running across stays from the barrier to its left and to its right: its sand and its
## gravel lie to its right.
const _FROM_THE_LEFT_BARRIER := 90.0
const _FROM_THE_RIGHT_BARRIER := 170.0
## How far to either side of the middle of a trench a door of the house above it is kept out of, on a street running across.
const _CLEAR_OF_A_DOOR := 60.0
## How far apart the places tried on a street running across are.
const _STEP := 8.0
## How much of a tile the trench may lie on and leave it open: a sliver at its rim, where nothing is dug.
const _SLIVER := 4.0

var _filling: StreetFilling.Picture
var _middle: Vector2
var _tiles: Array[Vector2i]
var _street: Vector3i

func _init(street: Vector3i, filling: StreetFilling.Picture, at: Vector2, tiles_taken: Array[Vector2i]) -> void:
	_street = street
	_filling = filling
	_middle = at
	_tiles = tiles_taken

## The road of the street `closure` closes on `map` dug up, or null where every place for it is in somebody's way. `doors` is where
## the doors of the houses above a street running across are, in px across the screen: it keeps clear of them where it can.
static func in_the_street(closure: RoadClosure, map: CityMap, doors: Array[float]) -> RoadDugUp:
	if closure.is_a_precinct(map):
		return null
	var filling := StreetFilling.roadworks(closure.barrier_runs_across())
	var beside_a_door: RoadDugUp = null
	for middle in _places(closure, map):
		var taken := _tiles_under(filling, middle, closure, map)
		if _is_under_a_fixture(filling, middle, map) or not _is_in_nobodys_way(taken, closure, map):
			continue
		var dug_up := RoadDugUp.new(closure.street_key(), filling, middle, taken)
		if not doors.any(func(door: float) -> bool: return absf(door - middle.x) < _CLEAR_OF_A_DOOR):
			return dug_up
		if beside_a_door == null:
			beside_a_door = dug_up
	return beside_a_door

## The street it lies in (`StreetNetwork.Segment.key()`).
func street_key() -> Vector3i:
	return _street

## What it is drawn from.
func filling() -> StreetFilling.Picture:
	return _filling

## The middle of the street where it is dug up.
func middle() -> Vector2:
	return _middle

## Every tile it takes.
func tiles() -> Array[Vector2i]:
	return _tiles

## The places it may lie, the best first: on a street running up beside the lower barrier, then beside the upper one; on one
## running across from the middle of the street outward.
static func _places(closure: RoadClosure, map: CityMap) -> Array[Vector2]:
	var mouths := closure.mouth_centres(map)
	if closure.barrier_runs_across():
		return [mouths[1] - Vector2(0.0, _FROM_THE_LOWER_BARRIER), mouths[0] + Vector2(0.0, _FROM_THE_UPPER_BARRIER)]
	var middle := closure.cause_centre(map)
	var from := mouths[0].x + _FROM_THE_LEFT_BARRIER
	var to := mouths[1].x - _FROM_THE_RIGHT_BARRIER
	var places: Array[Vector2] = []
	for n in ceili((to - from) / _STEP) + 1:
		places.append(Vector2(minf(from + n * _STEP, to), middle.y))
	places.sort_custom(func(one: Vector2, other: Vector2) -> bool:
		return absf(one.x - middle.x) < absf(other.x - middle.x))
	return places

## The tiles of the street under it: whole rows of them, from wall to wall.
static func _tiles_under(filling: StreetFilling.Picture, middle: Vector2, closure: RoadClosure, map: CityMap) -> Array[Vector2i]:
	var ground := filling.ground()
	ground.position += middle
	var found: Array[Vector2i] = []
	for tile in closure.tiles(map):
		var on := map.tile_rect_to_world(Rect2i(tile, Vector2i.ONE))
		var from := maxf(on.position.y, ground.position.y) if closure.barrier_runs_across() else maxf(on.position.x, ground.position.x)
		var to := minf(on.end.y, ground.end.y) if closure.barrier_runs_across() else minf(on.end.x, ground.end.x)
		if to - from > _SLIVER:
			found.append(tile)
	return found

## Whether a street tree's pit or a fixture's foot is on the ground it would take at `middle`.
static func _is_under_a_fixture(filling: StreetFilling.Picture, middle: Vector2, map: CityMap) -> bool:
	var ground := filling.ground()
	ground.position += middle
	var piece := StandingPiece.new(ground.get_center(), GroundShape.rect(ground.size * 0.5), Vector2.RIGHT, map.grid())
	return map.fixtures().has_a_pit_under(ground) or map.fixtures().has_a_foot_under([piece] as Array[StandingPiece])

## Whether every opening on the street between its barriers, an alley, an archway or open ground beside it, is clear of `taken`
## and to the same side of it.
static func _is_in_nobodys_way(taken: Array[Vector2i], closure: RoadClosure, map: CityMap) -> bool:
	var along := Vector2i.DOWN if closure.barrier_runs_across() else Vector2i.RIGHT
	var aside := Vector2i(along.y, along.x)
	var rows: Array[int] = []
	for tile in taken:
		rows.append(_row(tile, along))
	var before := false
	var after := false
	for tile in closure.tiles(map):
		if not _opens_on_something(tile, aside, closure, map):
			continue
		var row := _row(tile, along)
		if row in rows:
			return false
		before = before or row < rows.min()
		after = after or row > rows.max()
	return not (before and after)

static func _row(tile: Vector2i, along: Vector2i) -> int:
	return tile.x * along.x + tile.y * along.y

static func _opens_on_something(tile: Vector2i, aside: Vector2i, closure: RoadClosure, map: CityMap) -> bool:
	for out: Vector2i in [tile + aside, tile - aside]:
		if not closure.covers_tile(out) and map.is_walkable(out):
			return true
	return false
