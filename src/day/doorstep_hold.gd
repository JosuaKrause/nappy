class_name DoorstepHold
extends RefCounted
## **The ground a day keeps the crowd off while she comes out of her door and until she has walked off it**: the
## sidewalk below her door (`CityMap.doorstep_tiles()`), which everybody goes round by the lane beside it.
##
## **It lasts until she is off it, not only until she is out**: the people going round step back into their own lane
## the moment the ground is given back, and on a day that starts her on the sidewalk that lane is the one she stands
## in, so given back as play begins it has somebody walk into her a quarter of a second later, before she can have
## taken a step. While she stands there they go on round her; as she walks off they make way for her as for anybody
## who walks (`WalkerStrategy.make_way_for()`). On a day that starts her in the notch above the sidewalk she never
## stands on it, and it is given back as play begins: it is the only way to her home, which whatever looks for one
## on foot would find shut.
##
## Flow layer: it keeps one patch of one map and is told where she is, as play begins and once a tick of it.

var _map: WorldMap
var _tiles: Array[Vector2i]
var _over := false

## Keeps `tiles` of `map` from now on.
func _init(map: WorldMap, tiles: Array[Vector2i]) -> void:
	_map = map
	_tiles = tiles
	_map.obstruct_tiles(get_instance_id(), _tiles)

## Where she stands: the first time that finds her off the ground gives it back, for good.
func watch_her(at: Vector2) -> void:
	if not _over and not _tiles.has(_map.world_to_tile(at)):
		give_back()

## Gives the ground back now, wherever she is; nothing the second time.
func give_back() -> void:
	if not _over:
		_over = true
		_map.release_obstruction(get_instance_id())
