class_name StraightWalk
extends RefCounted
## **Whether a place can be reached by walking straight**, the one question an arrow back to the
## route needs answered (`BackToRouteWatcher`): from a tile, stepping one way along a screen axis,
## over ground she may walk, does a tile the place owns come within `STRAIGHT_TILES`. A way to walk
## and not a bearing: the view is 20 tiles by 11, so the place is on screen whichever way an arrow
## of this reach points, and nothing stands between her and it.
##
## **Ground she may walk** is open ground (`CityMap.is_open()`) that is no carriageway off the
## crosswalk's stripes: an arrow never walks her down a road. A walk that starts on a carriageway
## off the stripes has no answer.
##
## *Proposed, not asked for*, open to the player's overturn: five tiles, the shortest way winning,
## and a tie going to the way more against her heading (she is walking away from the place, so the
## way back is the more likely one).

## How many tiles a straight walk may be.
const STRAIGHT_TILES := 5

var _map: CityMap

func _init(map: CityMap) -> void:
	_map = map

## The screen direction (a unit step along one axis) of the shortest straight walk from `tile` to a
## tile `reaches` accepts, within `STRAIGHT_TILES`; of two ways equally short, the one more against
## `heading`. Zero where no straight walk reaches, where `tile` already is such a tile, or where
## `tile` is a carriageway off the stripes.
func toward(tile: Vector2i, reaches: Callable, heading: Vector2) -> Vector2i:
	if not _may_walk(tile) or reaches.call(tile):
		return Vector2i.ZERO
	var best := Vector2i.ZERO
	var best_length := STRAIGHT_TILES + 1
	for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var length := _length_of(tile, step, reaches)
		if length == 0 or length > best_length:
			continue
		if length < best_length or Vector2(step).dot(heading) < Vector2(best).dot(heading):
			best = step
			best_length = length
	return best

## How many steps along `step` from `tile` reach a tile `reaches` accepts, over ground she may
## walk; zero where the walk is stopped first or comes to none.
func _length_of(tile: Vector2i, step: Vector2i, reaches: Callable) -> int:
	for length in range(1, STRAIGHT_TILES + 1):
		var next := tile + step * length
		if not _may_walk(next):
			return 0
		if reaches.call(next):
			return length
	return 0

func _may_walk(tile: Vector2i) -> bool:
	return _map.is_open(tile) and (not _map.is_carriageway(tile) or _map.is_crossing(tile))
