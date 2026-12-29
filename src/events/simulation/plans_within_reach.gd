class_name PlansWithinReach
extends RefCounted
## **The walk's plans `EventStreaming.stream_around()` has anything to ask of where she is**, picked
## once for the ground round the point they were picked at, so that a tick asks those and not every
## plan of the day.
##
## A plan has to be asked while its event is in the world, so that it can be streamed out, and
## otherwise only where she could be within the streaming's reach of it. A pick holds every plan
## whose event is in the world and every plan within the reach and `NEAR_FOR` of where it was made,
## and it is made again on the first ask from further off than `NEAR_FOR`. A plan it leaves out is
## therefore further from her than the reach, however she got to where she is, since a distance to a
## point or to a route changes by no more than the point it is measured from moves.
##
## What can change that without her moving is told to it: a plan stood somewhere else
## (`pick_again()`) and a plan whose event has entered the world (`hold()`). A plan new to the walk
## needs no telling, since it is read off the walk's own array on the next ask.

## How far she may walk before the plans near her are picked again, in px: about a second of her walk.
const NEAR_FOR := 128.0
## Added to the bound for the rounding of a distance in 32-bit vectors, in px.
const _ROUNDING := 1.0

var _walk: WalkEvents
## The pick, in the walk's order.
var _picked: Array[EventPlan] = []
## Where it was picked and for what reach, `Vector2.INF` when it is to be made again.
var _from := Vector2.INF
var _reach := 0.0
## What it was picked from: the walk's array (by identity) and how many of its plans have been read.
var _read: Array[EventPlan] = []
var _read_count := 0

func _init(walk: WalkEvents) -> void:
	_walk = walk

## **The walk's plans to ask with her at `at` and a plan streamed in within `reach` of her**, in the
## walk's order. The array is the pick itself, read and not written.
func around(at: Vector2, reach: float) -> Array[EventPlan]:
	var all := _walk.plans()
	if _from == Vector2.INF or reach != _reach or not is_same(all, _read) \
			or all.size() < _read_count or _from.distance_squared_to(at) > NEAR_FOR * NEAR_FOR:
		_from = at
		_reach = reach
		_read = all
		_read_count = 0
		_picked.clear()
	var within := _reach + NEAR_FOR + _ROUNDING
	for i in range(_read_count, all.size()):
		var plan := all[i]
		# The distance is infinite for a spent plan, an unplaced one and one her coming near never
		# streams in (`EventPlan.streaming_distance_from()`).
		if plan.is_in_the_world() or plan.streaming_distance_from(_from) <= within:
			_picked.append(plan)
	_read_count = all.size()
	return _picked

## **Picks again on the next ask**: for a plan of the walk stood somewhere else, or the walk
## forgotten. It leaves the array handed out as it is, so it may be told while that is being read.
func pick_again() -> void:
	_from = Vector2.INF

## **Has `plan` asked about from now on**, its event having entered the world: it may be far outside
## the pick (a place a task rides, a plan that comes again on its own clock), and only an ask of it
## streams it out. A pick that holds it already stands.
func hold(plan: EventPlan) -> void:
	if not _picked.has(plan):
		pick_again()
