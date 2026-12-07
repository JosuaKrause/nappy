class_name HerPlace
extends RefCounted
## **Where she stands relative to a thing's street**, derived once a frame for each thing she has seen and
## read by everything that needs it (plan 3.3): the thought of a thing to cross for holds while she is on her
## side, is obsolete once she is crossing its street or is across it, and is asked about the far side of this
## street, never another. **On her side** is every place that is not the other two, her own street's junction
## stripes included: they cross a side street, not this one. **Crossing it** is on the carriageway or the
## stripes of its street, headed across (at least as much across the street's axis as along it, a diagonal included, toward the far
## sidewalk: `FarSidewalk.is_headed_across()`). **Across it** is on the far sidewalk of its street. A point on another street, offset from this
## one's line as it may be before a turn into it, is on neither.

## Where she stands.
enum Kind { ON_HER_SIDE, CROSSING_IT, ACROSS_IT }

var _street: FarSidewalk
var _map: CityMap
var _frame: HintFrame = null
var _kind := Kind.ON_HER_SIDE

## The place of the thing whose street is `street`, on `map`.
func _init(street: FarSidewalk, map: CityMap) -> void:
	_street = street
	_map = map

## The street the thing stands on, across her way where it stands.
func street() -> FarSidewalk:
	return _street

## Where she stands at `frame`, derived once a frame.
func at(frame: HintFrame) -> Kind:
	if frame != _frame:
		_frame = frame
		_kind = _derive(frame)
	return _kind

func _derive(frame: HintFrame) -> Kind:
	var here := frame.position()
	if _street.stands_across(here):
		return Kind.ACROSS_IT
	if _street.is_between_the_sidewalks(here) and _street.is_headed_across(frame.heading()) \
			and _map.is_carriageway(_map.world_to_tile(here)):
		return Kind.CROSSING_IT
	return Kind.ON_HER_SIDE
