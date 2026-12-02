class_name KeptWalkField
extends RefCounted
## **The walk field a task lays more than once in a day, kept as the ground shuts**: the sweep from
## the doorstep over the ground the day shuts (`CityMap.walk_field()`), laid by the first ask (the
## dawn's) and handed again as it was while nothing more has shut, or made over for the tiles that
## have (`WalkFieldRepair`), rather than swept again for each pass of a placement. **What it hands is
## always what `CityMap.walk_field()` lays over `shut` and `also` now**, tile for tile; a field it
## cannot make over from the one it holds (the same door, the same day's record, the ground shut
## only added to) is swept afresh.
##
## What is kept is read, never changed, by whoever is handed it.

var _map: CityMap
## Ground shut for every sweep this lays, whatever else is: day 10's neighbor's carriageways.
var _also: Dictionary
## The doorstep the held field is swept from.
var _door := Vector2i.ZERO
## `WorldMap.day_record_version()` the held field was laid under: a closure laid since is ground
## `shut` may not account for.
var _version := -1
## The ground (`shut` of `lay()`) the held field is laid over, as a set; empty before the first ask.
var _shut := {}
var _field := PackedInt32Array()

## `map` is the city swept, `also` the ground every sweep takes as shut as well as what it is asked.
func _init(map: CityMap, also: Dictionary) -> void:
	_map = map
	_also = also

## Gives the held field up, so the next ask sweeps afresh: the next morning, or a retried day.
func forget() -> void:
	_field = PackedInt32Array()
	_shut = {}
	_version = -1

## The sweep from `door` over `shut` and the ground this was made with.
func lay(door: Vector2i, shut: Dictionary) -> PackedInt32Array:
	var version := _map.day_record_version()
	if not _field.is_empty() and door == _door and version == _version:
		var width := _map.size_in_tiles().x
		var more := PackedInt32Array()
		var held := 0
		for tile: Vector2i in shut:
			if _shut.has(tile):
				held += 1
			elif _map.in_bounds(tile) and not _also.has(tile):
				more.append(tile.y * width + tile.x)
		# A tile of the held ground shut no longer is a way opened: the field is swept afresh.
		if held == _shut.size():
			if more.is_empty():
				return _field
			var made_over := WalkFieldRepair.shut_more(_field, width, more)
			if not made_over.is_empty():
				_shut.merge(shut)
				_field = made_over
				return _field
	var blocked := shut.duplicate()
	blocked.merge(_also)
	_door = door
	_version = version
	_shut = shut.duplicate()
	_field = _map.walk_field(door, blocked)
	return _field
