class_name OpenStreet
extends RefCounted
## **Whether the street straight on is open to her** from her tile up to the thing's: no closed tile and no body that
## shuts its street (`WayBack.shuts_its_street()`: a closure's fence, a region wall, a hard seal, both halves of a soft
## seal) stands on the street's tiles between. *Not that way* (`SeenThings`) is said only where this holds, since a thing
## on a street that is shut between her and it is not why she cannot go that way: the barrier is, and a thought about
## the noise would teach the wrong reason (inbox #2066 in velvet-kestrel).
##
## **It asks whole tiles, never places**: the walk goes from her tile one tile at a time along the street's axis to the
## thing's tile inclusive, and across it from `-ACROSS_TILES` to `+ACROSS_TILES` inclusive, so the answer does not
## depend on where in her tile she stands or on how the steps fall. A sample that skips a tile says *not that way* of a
## thing beyond a seal.
##
## **The thing's own ground is left out**: tiles whose middle lies in the box its drawing fills are not asked, so a thing
## that is itself what shuts the street, day 2's loud crash in the route's mouth, finds the street open and keeps its
## thought, while a seal standing beside it, outside that box, still shuts the street. The tiles asked are the street's
## own (`CityMap.street_runs_along()`), so a body in a junction box or on a street across it is another street's business.
##
## Made once with the map and asked of each thing a look sorts that could be *not that way*; keeps nothing.

## How many tiles either side of her way's middle are asked: a street is six wide.
const ACROSS_TILES := 6

var _map: CityMap
var _back: WayBack

## An asker of `map`'s streets, handed `back`, which answers whether a body on a tile shuts its street.
func _init(map: CityMap, back: WayBack) -> void:
	_map = map
	_back = back

## Whether nothing shuts the street along `way` (her own sidewalk straight on) from her tile up to the thing at `at`,
## the tiles in `own`, the world box the thing draws, left out.
func is_open_through(way: HerWay, at: Vector2, own: Rect2) -> bool:
	var axis := way.direction_at(way.start())
	if axis.is_zero_approx():
		return true
	var vertical := absf(axis.y) > absf(axis.x)
	var runs := Vector2i.DOWN if vertical else Vector2i.RIGHT
	var step := Vector2i(0, 1 if axis.y > 0.0 else -1) if vertical else Vector2i(1 if axis.x > 0.0 else -1, 0)
	var across := Vector2i(step.y, -step.x)
	var from := _map.world_to_tile(way.start())
	var to := _map.world_to_tile(at)
	var tiles_on := (to - from).x * step.x + (to - from).y * step.y
	for i in range(0, tiles_on + 1):
		for k in range(-ACROSS_TILES, ACROSS_TILES + 1):
			var tile := from + step * i + across * k
			if own.has_point(WorldMap.centre_of(tile)):
				continue
			if _map.street_runs_along(tile) == runs and _is_shut(tile):
				return false
	return true

func _is_shut(tile: Vector2i) -> bool:
	return _map.is_closed(tile) or (_map.is_obstructed(tile) and _back.shuts_its_street(tile))
