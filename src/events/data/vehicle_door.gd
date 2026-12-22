class_name VehicleDoor
extends RefCounted
## **The door somebody comes out of a vehicle through, and goes back in by**: which one, how long it takes, which
## picture of it shows, and where whoever got out stands beside it. One rule for every vehicle that lets somebody out
## (`of()`), so that none opens a door in its own way *(inbox #2614: "We should be consistent there")*:
##
## - **On a side in view the door opens first**, whoever comes through is there in full size as it stands open, and it
##   shuts behind him. Back in the same way: it opens, he is gone as it stands open, it shuts.
## - **Where the vehicle hides that side no door is seen** (`is_in_view()`): he comes out from behind it.
## - **Nobody grows or shrinks**, and he is out `TAKES` after the vehicle stands on either side, so she has the same
##   time on both. His own notice, the raised hand, starts only then: she never gets less notice than without a door.
##
## A place is in px from the vehicle's middle in its own frame: x along it toward its nose, y out of the side the door is
## on. The numbers are the models' at the scale of the people, 25 px to a metre
## (`docs/evidence/brisk-toad-the-doors-open-2026-12-22/`, which holds the pictures and `doors.json`, where each is laid).

## Whether it turns on its front edge or slides back along the side.
enum Way { TURNS, SLIDES }

## How long it takes to open, and to shut, in seconds.
const TAKES := 0.6
## How many pictures it has on its way, the last of them open. Shut, the vehicle's own picture shows.
const PICTURES := 5
## How far a door that turns stands open, in radians.
const OPEN_ANGLE := deg_to_rad(70.0)
## What stays free between a man and the vehicle's side, or an open door's edge.
const CLEAR := 1.0

var _named: StringName
var _way: Way
var _rear: float
var _front: float
var _side: float

func _init(named: StringName, way: Way, rear: float, front: float, side: float) -> void:
	_named = named
	_way = way
	_rear = rear
	_front = front
	_side = side

## The doors of the vehicle a row is drawn as, from its nose back; none where it lets nobody out.
static func of(look: EventDef.Look) -> Array[VehicleDoor]:
	match look:
		EventDef.Look.FIRE_ENGINE:
			return [VehicleDoor.new(&"front", Way.TURNS, 65.0, 83.4, 28.0),
					VehicleDoor.new(&"crew", Way.TURNS, 15.6, 35.6, 28.0)]
		EventDef.Look.POLICE_CAR:
			return [VehicleDoor.new(&"front", Way.TURNS, -3.2, 10.6, 20.9)]
		EventDef.Look.RIOT_VAN:
			return [VehicleDoor.new(&"side", Way.SLIDES, -12.0, 12.0, 30.2)]
		EventDef.Look.UNMARKED_VAN:
			return [VehicleDoor.new(&"side", Way.SLIDES, -17.0, 9.0, 26.0)]
	return []

## Its name in the pictures' names.
func called() -> StringName:
	return _named

## Whether a door on the side `out` of a vehicle heading `heading` is seen: always but where the vehicle, standing
## along a street that runs across, has that side turned away from the viewer.
static func is_in_view(heading: Vector2, out: Vector2) -> bool:
	return absf(heading.y) > absf(heading.x) or out.y > 0.0

## Which picture shows `seconds` after it began to open: 0 is shut, `PICTURES` is open.
static func opening(seconds: float) -> int:
	return clampi(floori(seconds / TAKES * PICTURES + 0.0001), 0, PICTURES)

## Which picture shows `seconds` after it began to shut.
static func shutting(seconds: float) -> int:
	return PICTURES - opening(seconds)

## Where the `i`th of `count` men stands who come through it, `apart` px from one another, each reaching `reach` round
## his feet: before the opening, and clear of the leaf of a door that turns, which stands out at its front edge.
func stands_at(reach: float, i: int = 0, count: int = 1, apart: float = 0.0) -> Vector2:
	var along := (_rear + _front) * 0.5
	if _way == Way.TURNS:
		along = minf(along, _leaf_reaches_back_to() - reach - CLEAR - float(count - 1) * 0.5 * apart)
	return Vector2(along + (float(i) - float(count - 1) * 0.5) * apart, _side + reach + CLEAR)

## How far back along the side the leaf of an open door that turns still reaches.
func _leaf_reaches_back_to() -> float:
	return _front - (_front - _rear) * cos(OPEN_ANGLE)
