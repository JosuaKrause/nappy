class_name VehicleDoor
extends RefCounted
## **The door somebody comes out of a vehicle through, and goes back in by**: which one, which picture of it shows, when
## whoever comes through it is outside, and where they stand then. One rule for every vehicle that lets somebody out
## (`of()`), so that none opens a door in its own way *(inbox #2614 in merry-alpaca: "We should be consistent there")*:
##
## - **On a side in view the door opens first, and whoever comes through is there in full size** from one picture to the
##   next, with no growing and no fading. It shuts behind them. Back in the same way.
## - **Nobody is in neither place and nobody in both** (`is_outside()`): whoever is seen in the vehicle sits there behind the
##   open door too, and the picture in which they stand outside is the first with the seat empty. Back in, the other way round
##   *(inbox #2623 in merry-alpaca)*.
## - **A door that turns on hinges is shut or open**, with nothing between; one that slides is seen on its way
##   *(inbox #2623 in merry-alpaca)*.
## - **Where the vehicle hides that side no door is seen** (`is_in_view()`): they come out from behind it, as long after as
##   on the other side.
## - **Two come through one after the other**, each at the same place (`is_clear_after()`), and the door stays open between them.
##
## Every time is counted from the moment the door begins to open or to shut. An open door is a drawing and nothing solid.
##
## A place is in px from the vehicle's middle in its own frame: x along it toward its nose, y out of the side the door is
## on. The numbers are the models' at the scale of the people, 25 px to a metre
## (`docs/evidence/brisk-toad-the-doors-open-2026-12-22/`, which holds the pictures and `doors.json`, where each is laid).

## Whether it turns on its front edge or slides back along the side.
enum Way { TURNS, SLIDES }

## Which way somebody goes through it.
enum Goes { OUT, IN }

## How long a door that slides is on its way, in seconds, and how many pictures it has, the last of them open.
const SLIDE_TAKES := 0.3
const SLIDE_PICTURES := 5
## How long a door that turns stands open before somebody is through it, in seconds. One that slides lets them through as
## soon as it stands open.
const THROUGH_AFTER := 0.2
## How long it stays open once the last of them has gone from the place beside it, or is back in, in seconds.
const SHUTS_AFTER := 0.4
## How far a door that turns stands open, in radians.
const OPEN_ANGLE := deg_to_rad(70.0)
## What stays free between a man and the vehicle's side, an open door's edge, or the man before him.
const CLEAR := 1.0

var _way: Way
var _rear: float
var _front: float
var _side: float

func _init(way: Way, rear: float, front: float, side: float) -> void:
	_way = way
	_rear = rear
	_front = front
	_side = side

## The doors of the vehicle a row is drawn as, from its nose back; none where it lets nobody out.
static func of(look: EventDef.Look) -> Array[VehicleDoor]:
	match look:
		EventDef.Look.FIRE_ENGINE:
			return [VehicleDoor.new(Way.TURNS, 65.0, 83.4, 28.0), VehicleDoor.new(Way.TURNS, 15.6, 35.6, 28.0)]
		EventDef.Look.POLICE_CAR:
			return [VehicleDoor.new(Way.TURNS, -3.2, 10.6, 20.9)]
		EventDef.Look.RIOT_VAN:
			return [VehicleDoor.new(Way.SLIDES, -12.0, 12.0, 30.2)]
		EventDef.Look.UNMARKED_VAN:
			return [VehicleDoor.new(Way.SLIDES, -17.0, 9.0, 26.0)]
	return []

## Whether a door on the side `out` of a vehicle heading `heading` is seen: always but where the vehicle, standing
## along a street that runs across, has that side turned away from the viewer.
static func is_in_view(heading: Vector2, out: Vector2) -> bool:
	return absf(heading.y) > absf(heading.x) or out.y > 0.0

## How many pictures it has beside the shut vehicle's own, the last of them open.
func pictures() -> int:
	return SLIDE_PICTURES if _way == Way.SLIDES else 1

## Which picture shows `seconds` after it began to open: 0 is shut, `pictures()` is open.
func opening(seconds: float) -> int:
	if seconds < 0.0:
		return 0
	if _way == Way.TURNS or seconds >= SLIDE_TAKES:
		return pictures()
	return 1 + floori(seconds / SLIDE_TAKES * float(pictures() - 1))

## Which picture shows `seconds` after it began to shut.
func shutting(seconds: float) -> int:
	return pictures() - opening(seconds)

## How long after it began to open somebody is through it, in seconds.
func through_after() -> float:
	return SLIDE_TAKES if _way == Way.SLIDES else THROUGH_AFTER

## **Whether whoever goes through it stands outside** `seconds` after it began to open, on their way out or in. Where one
## sees who sits in the vehicle, they are in their seat exactly while this is false.
func is_outside(goes: Goes, seconds: float) -> bool:
	return (seconds >= through_after()) == (goes == Goes.OUT)

## Where whoever comes through it stands, reaching `reach` round their feet: before the opening, and clear of the leaf of a
## door that turns, which stands out at its front edge.
func stands_at(reach: float) -> Vector2:
	var along := (_rear + _front) * 0.5
	if _way == Way.TURNS:
		along = minf(along, _leaf_reaches_back_to() - reach - CLEAR)
	return Vector2(along, _side + reach + CLEAR)

## Whether the next may come through once the one before, both reaching `reach`, has gone `gone` px from the place beside it.
static func is_clear_after(gone: float, reach: float) -> bool:
	return gone >= 2.0 * reach + CLEAR

## Whether it lies in the side of a body `long` by `wide` px, its whole opening within its length: what an install holds
## between a door here and the size its vehicle has in the game.
func is_in_the_side_of(long: float, wide: float) -> bool:
	return _rear > -long * 0.5 and _front < long * 0.5 and _rear < _front and absf(_side - wide * 0.5) < CLEAR

## How far back along the side the leaf of an open door that turns still reaches.
func _leaf_reaches_back_to() -> float:
	return _front - (_front - _rear) * cos(OPEN_ANGLE)
