class_name WayBack
extends RefCounted
## **Where she can walk back to from a barrier she is pressed against**, the one question the turn-back
## bubble's arrow answers (`TurnBackWatcher`): of the four screen steps, the one that leads to ground
## she can walk and is not another barrier, or none. An arrow that points into a barrier is the
## unhelpful arrow the player took off (speckled-elk #1811), and "the way she came" is a barrier's
## own street as often as not: a road closure stands on its street's first row and is met from the
## junction box, where she may have come out of a sealed side street.
##
## **Back is the street she last walked that the day has not shut** *(proposed, not asked for, open
## to the player's overturn: the alternatives are the way toward the route and no arrow at a
## junction)*. A **street** is the stretch between two junction boxes (the squares where two
## streets cross); it is **shut** when a road closure, a region wall, a hard seal or a soft seal on
## both sidewalks stands anywhere on it, so walking into it ends at a barrier. The piece holds one
## fact, the last tile she stood on that is on a street the day has not shut, and tests it against
## the world at the moment it answers, so it cannot go stale and cannot name a barrier.
##
## `from()` has three answers and no other:
## - **on the barrier's own street**, the step along it from the barrier toward her, when nothing
##   that shuts the street lies between her and the junction box that way (a seal, met a tile or
##   more into its street);
## - **in the junction box the barrier stands against** (a road closure's fence and a region wall
##   stand on the street's first row), the step from the box along the open street she last walked,
##   when that street is an arm of this box and is not shut now;
## - **anywhere else**, none: the box she walked back into from a seal, the arm she walked out
##   along from a closure, a box she came into out of a shut street.

## A tile no street tile is: none stood on yet.
const NO_TILE := Vector2i(-1000000, -1000000)
## Where a tile is in no junction box (`CityMap.junction_box_at()`).
const NO_BOX := Vector2i(-1, -1)

var _map: CityMap
var _her := NO_TILE
var _street := NO_TILE

func _init(map: CityMap) -> void:
	_map = map

## Forgets where she has been.
func begin_walk() -> void:
	_her = NO_TILE
	_street = NO_TILE

## Keeps where she stands, and the tile as the last one on an open street when it is one.
func walked(tile: Vector2i) -> void:
	if tile == _her:
		return
	_her = tile
	if runs_along(tile) != Vector2i.ZERO and not _street_is_shut(tile):
		_street = tile

## The way back from where she stands, one of the four screen steps, for the barrier on `barrier`;
## zero where there is none.
func from(barrier: Vector2i) -> Vector2i:
	var along := runs_along(barrier)
	if _her == NO_TILE or along == Vector2i.ZERO:
		return Vector2i.ZERO
	if runs_along(_her) != Vector2i.ZERO:
		return _along_its_street(barrier, along)
	var box := _map.junction_box_at(_her)
	if box == NO_BOX or _street == NO_TILE or not _stands_against(barrier, along, box):
		return Vector2i.ZERO
	var arm := _arm_from(_street, box)
	if arm == Vector2i.ZERO or _street_is_shut(_street):
		return Vector2i.ZERO
	return arm

## Whether a body standing on `tile` shuts its street to her: the segment is barred (a closure, a
## region wall, a hard seal), or the tile is soft-sealed and the far sidewalk of the same row is too.
func shuts_its_street(tile: Vector2i) -> bool:
	return _map.is_barred_at(tile) or _soft_pair(tile)

## The way the street whose corridor holds `tile` alone runs on the screen, as a unit step: right
## for a street across the screen, down for one up it; zero in a junction box, an alley or a block.
func runs_along(tile: Vector2i) -> Vector2i:
	var offsets := _map.corridor_offsets(tile)
	if offsets.x >= 0 and offsets.y < 0:
		return Vector2i.DOWN
	if offsets.y >= 0 and offsets.x < 0:
		return Vector2i.RIGHT
	return Vector2i.ZERO

## Answer one: she stands on the barrier's own street, on another row of it.
func _along_its_street(barrier: Vector2i, along: Vector2i) -> Vector2i:
	if runs_along(_her) != along or _cross_start(_her, along) != _cross_start(barrier, along):
		return Vector2i.ZERO
	var gap := _along_of(_her, along) - _along_of(barrier, along)
	if gap == 0:
		return Vector2i.ZERO
	var step := along * signi(gap)
	var tile := barrier
	for i in absi(gap) - 1:
		tile += step
		if _map.junction_box_at(tile) != NO_BOX:
			return Vector2i.ZERO
	return step if _clear_to_the_box(step) else Vector2i.ZERO

## Whether nothing that shuts the street lies on her row or between her and the junction box along
## `step`: a fence on her own row, in another lane, is the next barrier too.
func _clear_to_the_box(step: Vector2i) -> bool:
	var along := Vector2i(absi(step.x), absi(step.y))
	var first := _cross_start(_her, along)
	var tile := _her
	for i in CityMap.period():
		if _map.junction_box_at(tile) != NO_BOX:
			return true
		for across in Tuning.STREET_WIDTH:
			var at := _tile_on(tile, along, first + across)
			if _map.is_closed(at) or (_map.is_obstructed(at) and shuts_its_street(at)):
				return false
		tile += step
	return false

## Whether the barrier stands on the first row of an arm of `box`.
func _stands_against(barrier: Vector2i, along: Vector2i, box: Vector2i) -> bool:
	return _map.junction_box_at(barrier + along) == box or _map.junction_box_at(barrier - along) == box

## The step from `box` out along the street `tile` is on, when that street is an arm of `box`.
func _arm_from(tile: Vector2i, box: Vector2i) -> Vector2i:
	var along := runs_along(tile)
	for way: int in [-1, 1]:
		var step := along * way
		var at := tile
		for i in CityMap.period():
			at += step
			var found := _map.junction_box_at(at)
			if found == NO_BOX:
				continue
			if found == box:
				return -step
			break
	return Vector2i.ZERO

## Whether the street `tile` is on is shut anywhere along its stretch between two junction boxes.
func _street_is_shut(tile: Vector2i) -> bool:
	var along := runs_along(tile)
	if _map.is_barred_at(tile):
		return true
	var first := _cross_start(tile, along)
	for direction: int in [-1, 1]:
		var at := tile
		for i in CityMap.period():
			if _map.junction_box_at(at) != NO_BOX:
				break
			for across in Tuning.STREET_WIDTH:
				var there := _tile_on(at, along, first + across)
				if _map.is_closed(there) or _soft_pair(there):
					return true
			at += along * direction
	return false

## Whether `tile` is soft-sealed and the far sidewalk of its row is too: a pair thinned to one body
## leaves the far sidewalk open.
func _soft_pair(tile: Vector2i) -> bool:
	var soft := _map.soft_sealed_tiles()
	if not soft.has(tile):
		return false
	var inward := _map.pavement_inward(tile)
	return inward != Vector2i.ZERO \
			and soft.has(tile - inward * (Tuning.STREET_WIDTH - Tuning.SIDEWALK_WIDTH))

## The street's first tile across: the coordinate across the street its corridor starts at.
func _cross_start(tile: Vector2i, along: Vector2i) -> int:
	var offsets := _map.corridor_offsets(tile)
	return tile.x - offsets.x if along == Vector2i.DOWN else tile.y - offsets.y

## The coordinate of `tile` along the street.
static func _along_of(tile: Vector2i, along: Vector2i) -> int:
	return tile.y if along == Vector2i.DOWN else tile.x

## The tile on the row of `row` along the street, at `cross` across it.
static func _tile_on(row: Vector2i, along: Vector2i, cross: int) -> Vector2i:
	return Vector2i(cross, row.y) if along == Vector2i.DOWN else Vector2i(row.x, cross)
