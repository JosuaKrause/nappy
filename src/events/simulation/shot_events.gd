class_name ShotEvents
extends RefCounted
## **The day's events as a camera that is not hers passes them**: day 1's opening shot looks at places
## she is far from, whose planned events the streaming keeps out of the world (`EventStreaming`), so this
## stands a figure of each of them there for the shot alone *(inbox #2573: "it should also show all the
## correct obstacles on the way" · "if there's a dog walker the dog walker can just spawn new at the
## original position when the player comes by")*.
##
## **What her walk will be sent on the way is shown too**: the lesson's dog walker, whom no plan of the day
## holds, walks his street as the camera passes (`EventDirector.what_the_route_will_send()`), and is sent her
## as he would have been.
##
## **What it stands is for show, and the day is not touched by it.** A figure is made of a plan's row, place,
## way and heading, and the plan is only read: it is not told that anything of it entered the world, so she
## meets it new, at its place and its beginning. A figure is in no list of the day's events
## (`EventWorld.instances()`), so nothing of it charges the baby, is counted or strikes; what it is set up in
## (`EventSurroundings.for_show()`) has no run log, no passers-by and nobody to notice, and it reports to
## nobody. A unit of the day's locations that has not drawn is worked out and never recorded
## (`EventsAhead.work_out()`), as working ahead of her walk does, so it still draws at its own turn.
##
## **Nothing comes into view or goes in it.** A front runs `LEAD_SECONDS` before the camera on the same way,
## and an event is stood when it first comes within sight of the front, so it was out of sight of every
## place the front has been, the camera's place among them. What the first picture holds is stood at once
## as the shot begins, before its first frame. An event the day has in the world already, round her door,
## is the day's own and is left alone, and it is what the shot's last picture shows. What is left of the
## figures when the shot ends is out of that picture: a figure of a plan is farther from her door than the
## streaming reaches, or the day would have the event in the world itself, and the dog walker, whom no plan
## holds, is on his own street a block over, more than twice as far to the side as her picture reaches
## (`Tuning.VIEW_HALF_EXTENT`).

## How long before the camera the front runs, in seconds: time for the few events that come within its
## sight on one tick to be stood one a tick.
const LEAD_SECONDS := 1.5
## How far apart the points of the way are at which its undrawn units are looked for, in px, each looked
## round as much farther than sight (`Tuning.OUT_OF_SIGHT`), so the ground between two is covered.
const WAY_STEP := 200.0

var _world: EventWorld
var _walk: WalkEvents
var _streaming: EventStreaming
var _spawner: EventSpawner
var _ahead: EventsAhead

## `(lead: float) -> Vector2`: where the camera is `lead` seconds from now; invalid while no shot runs.
var _camera_in := Callable()
## What the figures are set up in.
var _surroundings: EventSurroundings = null
## The units on the way that have not drawn and whose rows are not in `_plans` yet, in about the order the
## camera meets them.
var _units: Array[PlacementUnit] = []
## The plans the way may still meet.
var _plans: Array[EventPlan] = []
## The plans the front has met whose figures are not standing yet, in the order met.
var _met: Array[EventPlan] = []
var _figures: Array[EventInstance] = []

func _init(world: EventWorld, walk: WalkEvents, streaming: EventStreaming, spawner: EventSpawner,
		ahead: EventsAhead) -> void:
	_world = world
	_walk = walk
	_streaming = streaming
	_spawner = spawner
	_ahead = ahead

## **Begins showing the day along `way`**, the points the shot's camera travels, `camera_in` answering where
## it is some seconds from now. Everything the first picture holds stands when this returns.
func begin(way: Array[Vector2], camera_in: Callable) -> void:
	end()
	_camera_in = camera_in
	_surroundings = _world.surroundings().for_show()
	_plans.assign(_walk.placed_and_unspent())
	if _ahead.has_director():
		_plans.append_array(_ahead.director().what_the_route_will_send())
	_units = _undrawn_along(way)
	_meet(_camera_at(0.0))
	while not _met.is_empty():
		_stand(_met.pop_front())

## **One tick of the shot**: the draws of the way's units are worked on, the front goes on with the camera,
## one event it has met is stood, and the figures live a tick.
func step(delta: float) -> void:
	if not _camera_in.is_valid():
		return
	_ahead.work_out(_units)
	var front := _camera_at(LEAD_SECONDS)
	_meet(front)
	if not _met.is_empty():
		_stand(_met.pop_front())
	var camera := _camera_at(0.0)
	var standing: Array[EventInstance] = []
	for figure in _figures:
		figure.step(delta)
		if figure.is_gone() or _is_left_behind(figure, camera, front):
			_take_down(figure)
		else:
			standing.append(figure)
	_figures = standing

## **The shot is over**: every figure goes, and with them the ground they stood on. The view is hers from
## this tick, and no figure is in it.
func end() -> void:
	for figure in _figures:
		_take_down(figure)
	_figures.clear()
	_met.clear()
	_plans.clear()
	_units.clear()
	_camera_in = Callable()
	_surroundings = null

func _camera_at(lead: float) -> Vector2:
	return _camera_in.call(lead)

## The day's units in sight of `way` that have not drawn, in the order the way meets them.
func _undrawn_along(way: Array[Vector2]) -> Array[PlacementUnit]:
	var found: Array[PlacementUnit] = []
	var draw := _walk.unit_draw()
	if draw == null:
		return found
	for i in range(1, way.size()):
		var steps := maxi(ceili(way[i - 1].distance_to(way[i]) / WAY_STEP), 1)
		for step_at in steps + 1:
			var point := way[i - 1].lerp(way[i], float(step_at) / float(steps))
			for unit in draw.units().undrawn_within(point, Tuning.OUT_OF_SIGHT + WAY_STEP):
				if unit not in found:
					found.append(unit)
	return found

## **Takes what comes within sight of the front at `front`** out of the plans the way may still meet, each to
## be stood. The rows of a unit there join the plans first; one whose draw is not worked out by now is
## finished at once, as a unit within the stream radius of her is.
func _meet(front: Vector2) -> void:
	var here: Array[PlacementUnit] = []
	var farther: Array[PlacementUnit] = []
	for unit in _units:
		(here if unit.distance_from(front) <= Tuning.OUT_OF_SIGHT else farther).append(unit)
	_units = farther
	_ahead.work_out(here, true)
	for unit in here:
		for plan in _walk.unit_draw().rows_worked_out(unit):
			if plan.is_placed():
				_plans.append(plan)
	var later: Array[EventPlan] = []
	for plan in _plans:
		if plan.streaming_distance_from(front) > plan.row().out_of_sight_beyond():
			later.append(plan)
		elif not plan.is_in_the_world():
			_met.append(plan)
	_plans = later

## Stands a figure of `plan` where the day puts it, past its telegraph, as she finds a thing she has walked
## up to; the ground it covers is taken for as long as it stands, so the crowd goes round it.
func _stand(plan: EventPlan) -> void:
	var figure := EventInstance.new()
	figure.setup(plan.row(), plan.placed_at(), plan.walks(), plan.faces(), _surroundings, plan.gate())
	_world.drawn_in().add_entity(figure)
	figure.restore(EventSave.aged(plan.telegraphs_for()))
	_streaming.tell_the_ground_taken(
			_spawner.record_the_stance(figure.get_instance_id(), figure.stance()))
	_figures.append(figure)

## Whether the camera and the front have both left `figure` as far behind as the streaming lets her leave an
## event: one just stood is near the front and may be that far ahead of the camera.
func _is_left_behind(figure: EventInstance, camera: Vector2, front: Vector2) -> bool:
	var at := figure.global_position
	return minf(at.distance_to(camera), at.distance_to(front)) \
			> Tuning.EVENT_STREAM_RADIUS + Tuning.EVENT_STREAM_HYSTERESIS

func _take_down(figure: EventInstance) -> void:
	_world.map().release_obstruction(figure.get_instance_id())
	figure.take_out()
