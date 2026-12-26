class_name WayHome
extends RefCounted
## **Which way her home lies on foot from a tile, today**, which the arrow of the walk home's thought answers
## (`HeadHomeWatcher`), as `WayToRoute` is to the wrong-way bubble. The way itself is `WayOnFoot`'s, led to the notch
## of her front door; the ground that is shut is the day's own answer (`DayReach.shut()`: closures, soft seals and
## every planned body that blocks the way), the one the resistance's places are asked against, so no arrow leads into
## a house or a street the day has shut. The HUD's arrow at the screen's edge (`HomeArrow`) is the other thing: it points
## straight at the door over the roofs, and holds no way.
##
## **Swept when it is first asked**, which is when the thought goes up, once in a run, and again only where the
## walk's units have shut more ground since (`DayReach.times_shut_more()`), so an ordinary tick costs nothing.

var _map: CityMap
## Takes nothing and answers the walk's `DayReach`, or null where the walk has none.
var _reach: Callable
var _on_foot: WayOnFoot
## The reach the field was swept over, and how often it had been shut more by then.
var _swept_over: DayReach = null
var _swept_at := 0

func _init(map: CityMap, reach: Callable) -> void:
	_map = map
	_reach = reach
	_on_foot = WayOnFoot.new(map)

## Starts a walk: the last one's field is forgotten.
func begin_walk() -> void:
	_on_foot.forget()
	_swept_over = null

## The screen step from `tile` toward her home, one step nearer on foot; zero at her door and where no walk home
## exists. `standing`, the step an arrow already points (zero for none), is kept while it is still true
## (`WayOnFoot.still_leads()`); otherwise the step is `WayOnFoot.toward()`'s.
func toward(tile: Vector2i, heading: Vector2, standing := Vector2i.ZERO) -> Vector2i:
	if not _is_swept():
		return Vector2i.ZERO
	if standing != Vector2i.ZERO and _on_foot.still_leads(tile, standing):
		return standing
	return _on_foot.toward(tile, heading)

## Whether the field is the day's as it stands, swept here where it is not; false on a walk with no reach.
func _is_swept() -> bool:
	var reach: DayReach = _reach.call()
	if reach == null:
		return false
	if reach != _swept_over or reach.times_shut_more() != _swept_at:
		_swept_over = reach
		_swept_at = reach.times_shut_more()
		_on_foot.lead_to(_map.rect_tiles(_map.home_tile_rect()), reach.shut())
	return true
