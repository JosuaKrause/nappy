class_name ParkCordonGround
extends RefCounted
## **The ground outside a park the police cordon, worked out once**: the walking distance from home
## over the day's obstruction with the park's own ground blocked, the sweep `ParkCordon` chooses its
## last gap from (`ParkCordon._choose_the_gap()`). The sweep costs several milliseconds of a
## tick, which is a frame the player sees, so the happenings ask it ahead as she nears the park
## (`ResistanceHappenings`) and the cordon's first tick finds it made.
##
## **The answer is the one the cordon would have made itself**: it is kept with the park and the
## obstruction it was made for and given back only to an ask for those, so an obstruction that changed
## between the asking ahead and the cordon's start (a unit drawn as she came near it shut more
## ground, a body that left opened some) makes it again. The ground of the map itself does not change within a run.

var _map: CityMap
var _rect := Rect2i()
var _blocked: Dictionary = {}
var _field := PackedInt32Array()
var _made := false

func _init(map: CityMap) -> void:
	_map = map

## The sweep from home with `blocked` and every tile of `rect` shut, as `CityMap.walk_field()` gives
## it: made now unless it is the one already kept for this `rect` and `blocked`.
func outside(rect: Rect2i, blocked: Dictionary) -> PackedInt32Array:
	if _made and rect == _rect and blocked == _blocked:
		return _field
	var shut := blocked.duplicate()
	for tile in _map.rect_tiles(rect):
		shut[tile] = true
	_field = _map.walk_field(_map.home_tile_rect().position, shut)
	_rect = rect
	_blocked = blocked.duplicate()
	_made = true
	return _field

## Gives the kept sweep up: the next morning, or a retried day.
func forget() -> void:
	_made = false
	_blocked = {}
	_field = PackedInt32Array()
