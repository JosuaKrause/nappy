class_name VehicleDoor
extends RefCounted
## **The door somebody comes out of a vehicle through, and goes back in by**: which one, which picture of it shows, when
## whoever comes through it is outside, and where they stand then. One rule for every vehicle that lets somebody out
## (`of()`), so that none opens a door in its own way *(inbox #2614 in merry-alpaca: "We should be consistent there")*:
##
## - **On a side in view the door opens first, and whoever comes through is there in full size** from one picture to the
##   next, with no growing and no fading.
## - **It shuts as soon as they are there** *(inbox #2673: "in general doors should close immediately after the person
##   appeared")*: it stands open in the first picture they are seen outside in and begins to shut with the next, so a door on
##   hinges is shut there and a sliding one has slid shut at most `SLIDE_TAKES` after the first. Back in by the same order: it
##   opens, they are in, it shuts, and only then the vehicle drives on. Which picture is the first depends on the clock that
##   draws them, so whoever draws a door asks a `Passage` (`passage()`), which holds that moment.
## - **It is shut before anybody sets off** *(inbox #2659 in silky-bison: "also the door should close before they start
##   running")*; a raised hand may be up while it shuts.
## - **Nobody is in neither place and nobody in both** (`is_outside()`): whoever is seen in the vehicle sits there behind the
##   open door too, and the picture in which they stand outside is the first with the seat empty. Back in, the other way round
##   *(inbox #2623 in merry-alpaca)*.
## - **A door that turns on hinges is shut or open**, with nothing between; one that slides is seen on its way
##   *(inbox #2623 in merry-alpaca)*.
## - **Where the vehicle hides that wall no door is seen** (`is_in_view()`): they come out from behind it, as long after as
##   through a door in view.
## - **Two who get out of one door are outside in the same picture, side by side before it** (`stands_at()`), and neither
##   steps aside for the other *(inbox #2659 in silky-bison: "can they both appear at the same time?")*. They stand
##   `TWO_APART`, so that neither's raised hand, cap or arm lies on the other.
##
## **A van heading up or down the screen lets them out at its back.** Its sliding door is seen edge on there, where no opening
## can show; its two back doors show whole heading up, and heading down the van hides them.
##
## Every time is counted from the moment the door begins to open. An open door is a drawing and nothing solid.
##
## A place is in px from the vehicle's middle in its own frame: x along it toward its nose, y out of the side the door is
## on. The numbers are the models' at the scale of the people, 25 px to a metre
## (`docs/evidence/brisk-toad-the-doors-open-2026-12-22/`, which holds the pictures and `doors.json`, where each is laid).

## Whether it turns on hinges or slides back along the side.
enum Way { TURNS, SLIDES }

## Which wall of the vehicle it is in: the side somebody gets out on, or its back.
enum Wall { SIDE, BACK }

## Which way somebody goes through it.
enum Goes { OUT, IN }

## **One way through a door, followed on the clock that draws it**, out or in: made by `passage()` as the door begins to
## open, then asked for the picture each time one is drawn, in the order of time. A clock seldom lands on `through_after()`
## itself, so the door shuts from the first moment asked at which they are through it, and stands open in that one.
class Passage:
	var _door: VehicleDoor
	var _first_through := INF

	func _init(door: VehicleDoor) -> void:
		_door = door

	## Which picture of the door shows `seconds` after it began to open: 0 is shut, `VehicleDoor.pictures()` is open.
	func picture(seconds: float) -> int:
		if not _door.is_outside(Goes.OUT, seconds):
			return _door.opening(seconds)
		_first_through = minf(_first_through, seconds)
		var shutting_for := seconds - _first_through
		if shutting_for <= 0.0:
			return _door.pictures()
		return _door.pictures() - _door.opening(shutting_for)

## How long a door that slides is on its way, in seconds, and how many pictures it has, the last of them open.
const SLIDE_TAKES := 0.15
const SLIDE_PICTURES := 3
## How long a door that turns stands open before somebody is through it, in seconds. One that slides lets them through as
## soon as it stands open.
const THROUGH_AFTER := 0.2
## How far a door in a side that turns stands open, in radians.
const OPEN_ANGLE := deg_to_rad(70.0)
## What stays free between a man and the vehicle, an open door's edge, or the man beside him.
const CLEAR := 1.0
## How far two who get out together stand from each other, feet to feet: the distance the game puts between two who get
## out of one vehicle. A raised hand reaches far past its man's reach round his feet, and closer than this it can lie on the
## other man's cap, which hides the warning it gives.
const TWO_APART := 28.0

var _way: Way
var _wall: Wall
var _from: float
var _to: float
var _off: float
var _proud: float

## A door in the `wall` of a vehicle that covers `body`, long and wide. Its opening reaches from `from` to `to`: along a side
## counted toward the nose, across the back from the middle. `proud` is what stands out from the wall under it beyond the
## body, a step or a board, which whoever gets out stands clear of.
func _init(way: Way, wall: Wall, body: Vector2, from: float, to: float, proud: float = 0.0) -> void:
	_way = way
	_wall = wall
	_from = from
	_to = to
	_off = (body.y if wall == Wall.SIDE else body.x) * 0.5
	_proud = proud

## What the vehicle a row is drawn as covers, long and wide: the size its install gives the row's body. None for one that
## lets nobody out.
static func footprint(look: EventDef.Look) -> Vector2:
	match look:
		EventDef.Look.FIRE_ENGINE:
			return VehicleFootprint.of(&"fire_truck").on_the_ground()
		EventDef.Look.POLICE_CAR:
			return VehicleFootprint.of(&"police_car").on_the_ground()
		EventDef.Look.RIOT_VAN:
			return VehicleFootprint.of(&"riot_van").on_the_ground()
		EventDef.Look.UNMARKED_VAN:
			return VehicleFootprint.of(&"unmarked_van").on_the_ground()
	return Vector2.ZERO

## The door of the vehicle a row is drawn as that somebody comes through while it stands heading `heading`, the one in the
## side they get out on or the one in its back; null where it lets nobody out.
static func of(look: EventDef.Look, heading: Vector2) -> VehicleDoor:
	var body := footprint(look)
	var side_is_edge_on := absf(heading.y) > absf(heading.x)
	match look:
		EventDef.Look.FIRE_ENGINE:
			return VehicleDoor.new(Way.TURNS, Wall.SIDE, body, 65.0, 83.4)
		EventDef.Look.POLICE_CAR:
			return VehicleDoor.new(Way.TURNS, Wall.SIDE, body, -3.2, 10.6)
		EventDef.Look.RIOT_VAN:
			if side_is_edge_on:
				return VehicleDoor.new(Way.TURNS, Wall.BACK, body, -22.4, 22.4)
			return VehicleDoor.new(Way.SLIDES, Wall.SIDE, body, -12.0, 12.0, 3.0)
		EventDef.Look.UNMARKED_VAN:
			if side_is_edge_on:
				return VehicleDoor.new(Way.TURNS, Wall.BACK, body, -20.4, 20.4)
			return VehicleDoor.new(Way.SLIDES, Wall.SIDE, body, -17.0, 9.0)
	return null

## Whether it is seen on a vehicle heading `heading` that lets somebody out on the side `out`: always but where its wall is
## turned away from the viewer. The leaves of a door on hinges show in a side seen edge on too.
func is_in_view(heading: Vector2, out: Vector2) -> bool:
	var faces := out if _wall == Wall.SIDE else -heading
	return faces.y > -0.01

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

## A new way through it, for the drawing of one opening and the shutting that follows.
func passage() -> Passage:
	return Passage.new(self)

## How long after it began to open somebody is through it, in seconds.
func through_after() -> float:
	return SLIDE_TAKES if _way == Way.SLIDES else THROUGH_AFTER

## **Whether whoever goes through it stands outside** `seconds` after it began to open, on their way out or in; two who go
## through it do so together. Where one sees who sits in the vehicle, they are in their seat exactly while this is false.
func is_outside(goes: Goes, seconds: float) -> bool:
	return (seconds >= through_after()) == (goes == Goes.OUT)

## Where whoever comes through it stands, reaching `reach` round their feet: before the opening, and clear of the leaf of a
## door in a side that turns, which stands out at its front edge. `of` who get out together stand side by side along the
## wall, `TWO_APART` from each other (farther where `reach` needs it to keep `CLEAR` between them) and about the place one
## alone would take; `place` says which of them, from 0, counted toward the nose along a side and across the back.
func stands_at(reach: float, place: int = 0, of: int = 1) -> Vector2:
	var apart := maxf(TWO_APART, 2.0 * reach + CLEAR)
	var across := apart * float(of - 1)
	var aside := apart * float(place) - across * 0.5
	var out := _off + _proud + reach + CLEAR
	if _wall == Wall.BACK:
		return Vector2(-out, aside)
	var along := (_from + _to) * 0.5
	if _way == Way.TURNS:
		along = minf(along, _leaf_reaches_back_to() - reach - CLEAR - across * 0.5)
	return Vector2(along + aside, out)

## What stands out from its wall under it, a step or a board, which whoever gets out stands clear of.
func stands_proud() -> float:
	return _proud

## Whether it lies in its wall of a body `long` by `wide` px, its whole opening within that wall: what an install holds
## between a door here and the size its row's body has in the game.
func is_in_the_wall_of(long: float, wide: float) -> bool:
	var reaches := (long if _wall == Wall.SIDE else wide) * 0.5
	var stands_off := (wide if _wall == Wall.SIDE else long) * 0.5
	return _from > -reaches and _to < reaches and _from < _to and absf(_off - stands_off) < CLEAR

## How far back along the side the leaf of an open door that turns still reaches.
func _leaf_reaches_back_to() -> float:
	return _to - (_to - _from) * cos(OPEN_ANGLE)
