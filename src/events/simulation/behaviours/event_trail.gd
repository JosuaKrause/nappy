class_name EventTrail
extends EventBehaviour
## **The ground its event has covered, as far back as what it trails behind it reaches**: the places
## it stood, oldest first. So what follows it, the schoolchildren behind their leader or the
## policeman behind the robber, stands where the one it follows stood rather than in the frame of
## where it heads now. What follows takes the corner the one ahead took, and does not swing round it
## in one frame: a turn made at a stall or a junction in her view pops nothing (olive-hedgehog #598).
##
## Composed for a row whose look draws something along that ground (`EventPictures.lies_where_it_ran()`),
## last of its event's behaviours, so it keeps the place each tick ends at, whatever moved it: its
## route, or its departure while it leaves. Saved with its plan, so a pack streamed back in comes
## back strung out along the ground it ran.

## The least ground between two places it keeps, in px.
const LEAST_STEP := 1.0

## How much ground it keeps behind where it stands, in px: twice what the row trails, room for its
## look to read a little past the last child (`FigureLook.PACK_BEND`) without ever running off the
## end of what was kept.
var _keeps := 0.0
## The places it stood, in world space, oldest first, the newest where it stands; empty until its
## first tick.
var _places := PackedVector2Array()
## The ground between the oldest place kept and the newest, in px.
var _length := 0.0
## The ground it has covered since it was made, in px.
var _covered := 0.0

## Handed, as its event is set up, the figure it follows, and how far behind it the row trails
## (`LookSpec.trails_behind()`).
func _init(figure: EventInstance.Figure, trails: float) -> void:
	_figure = figure
	_keeps = trails * 2.0

## Overrides EventBehaviour.step.
func step(_delta: float) -> void:
	_keep_where_it_stands()

## Overrides EventBehaviour.step_leaving.
func step_leaving(_delta: float) -> void:
	_keep_where_it_stands()

## **How much ground it has covered since it was made**, in px: what the look's strides and weave
## run on. Unlike the distance along its route (`EventInstance.path_travelled()`), no new route
## starts it again.
func ground_covered() -> float:
	return _covered

## **Where it stood `back` px of ground ago**, in world space: where it stands now for `back` of
## 0 or less, and past the oldest place it kept (a row just made, before it has run that far),
## straight on back from there the way the oldest ground runs, or behind its heading.
func place_back(back: float) -> Vector2:
	if _places.is_empty():
		return _figure.place() - _figure.heading() * maxf(back, 0.0)
	var left := maxf(back, 0.0)
	var i := _places.size() - 1
	while i > 0:
		var span := _places[i].distance_to(_places[i - 1])
		if left <= span:
			return _places[i].lerp(_places[i - 1], left / span)
		left -= span
		i -= 1
	var behind := -_figure.heading()
	if _places.size() > 1:
		behind = _places[1].direction_to(_places[0])
	return _places[0] + behind * left

## Keeps where it stands now. A place further from the last than the ground it keeps (a move to
## other ground) starts the trail again, straight back behind its heading; one under `LEAST_STEP`
## from the last is not kept.
func _keep_where_it_stands() -> void:
	var here := _figure.place()
	if not _places.is_empty() and here.distance_to(_places[_places.size() - 1]) > _keeps:
		_places = PackedVector2Array()
	if _places.is_empty():
		_places.append(here - _figure.heading() * _keeps)
		_places.append(here)
		_length = _keeps
		return
	var step_length := here.distance_to(_places[_places.size() - 1])
	if step_length < LEAST_STEP:
		return
	_places.append(here)
	_length += step_length
	_covered += step_length
	while _places.size() > 2 and _length - _places[0].distance_to(_places[1]) >= _keeps:
		_length -= _places[0].distance_to(_places[1])
		_places.remove_at(0)

## Overrides EventBehaviour.save.
func save() -> Dictionary:
	return {"places": _places, "covered": _covered}

## Overrides EventBehaviour.restore.
func restore(state: Dictionary) -> void:
	_places = state.get("places", PackedVector2Array())
	_covered = float(state.get("covered", 0.0))
	_length = 0.0
	for i in range(1, _places.size()):
		_length += _places[i - 1].distance_to(_places[i])
