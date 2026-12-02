class_name ParkCordonGround
extends RefCounted
## **The ground outside a park the police cordon, worked out once**: the walking distance from home
## over the day's obstruction with the park's own ground blocked, the sweep `ParkCordon` chooses its
## last gap from (`ParkCordon._choose_the_gap()`). A sweep of the city costs several milliseconds,
## which is a frame the player sees, so the field is made where no tick pays for it and every later
## ask is made over from it.
##
## **The park's ground is shut from the first ask on, and the first ask is the dawn's**
## (`ResistanceHappenings.start_day()`): the day's obstruction at the dawn and the park's own ground,
## swept once. The obstruction only grows through the day (a unit drawn as she comes near it shuts
## more ground), and ground shut more is made over from the field held (`KeptWalkField`,
## `WalkFieldRepair`), the work following what the new ground cuts off rather than the size of the city,
## so the asks as she nears the park (`ResistanceHappenings`) and the cordon's first tick find it
## current. **The answer is always the one a sweep would lay over the obstruction and the park**,
## tile for tile; an obstruction that opened ground since the one held is swept afresh. The ground of
## the map itself does not change within a run.

var _map: CityMap
var _kept: KeptWalkField

## `kept` is the held walk field the answers are made over (`KeptWalkField`), or a new one over `map`'s
## ground with nothing else shut.
func _init(map: CityMap, kept: KeptWalkField = null) -> void:
	_map = map
	_kept = kept if kept else KeptWalkField.new(map, {})

## The sweep from home with `blocked` and every tile of `rect` shut, as `CityMap.walk_field()` gives
## it: the one held where nothing is shut that was not, made over where more is, swept where it
## cannot be. Read, never changed, by whoever is handed it.
func outside(rect: Rect2i, blocked: Dictionary) -> PackedInt32Array:
	var shut := blocked.duplicate()
	for tile in _map.rect_tiles(rect):
		shut[tile] = true
	return _kept.lay(_map.home_tile_rect().position, shut)

## Gives the kept sweep up: the next morning, or a retried day.
func forget() -> void:
	_kept.forget()
