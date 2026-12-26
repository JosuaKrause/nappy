class_name ParkSwing
extends RefCounted
## **A child on the playground's swing and the one who pushes it, as pictures and as moments**: the name of each picture, the
## point of it that lies on the ground, and how long each is held in one swing there and back. The pictures are
## `art/illustrated/park-swings/` (`docs/GRAPHICS.md`, "The park's people"), rendered as one movement: the child, the seat and
## its two chains turn together about the beam.
##
## **It swings as a real one of its length does**: 1.7 m from the beam to the seat take `THERE_AND_BACK` seconds, slow at both
## ends. The pictures are as many equal parts of that time, so the slowness is in the pictures and not in the clock.
##
## **Data, with no scene and no choice.** Who is on it is `ParkPeople`'s, when each picture comes is their clock's
## (`ParkPersonClock`), and `ParkPersonLook` lays them. The numbers are the render's (`places.json` beside the pictures), and
## the suite holds this table to them.

const _PICTURES := "illustrated/park-swings/%s"
const _SHADOWS := "illustrated/long-shadows/swings_%s"

## One swing there and back, in seconds, and how much quicker or slower one child's is than another's.
const THERE_AND_BACK := 2.6
const PACE := Vector2(0.96, 1.06)
## The pictures of one swing, from the farthest back on.
const PICTURES := 32
## How long the empty seat takes to lose two thirds of its way to either side once whoever had it has gone, in seconds.
const DIES_DOWN := 2.6
## What who pushes does, from the moment the seat is the farthest back: the picture, and up to what share of the swing. The
## hands meet the back there and go with it, and hang for the rest.
const PUSHES: Array[Array] = [[3, 0.03], [4, 0.09], [5, 0.17], [6, 0.25], [1, 0.31], [0, 0.78], [1, 0.86], [2, 0.96], [3, 1.0]]

const SEAT_GROUND := Vector2(6.0, 40.0)
const CHILD_GROUND := Vector2(9.0, 32.0)
const CHILD_SHADOW_GROUND := Vector2(33.0, 4.0)
const PUSHER_GROUND := Vector2(8.0, 17.0)
const PUSHER_SHADOW_GROUND := Vector2(17.0, 2.0)

# How high over the ground point the middle of the head is in every picture of who swings and of who pushes, in px.
const _SWINGS_HEAD: Array[int] = [32, 32, 32, 31, 29, 28, 26, 24, 23, 21, 19, 18, 17, 16, 16, 15, 15, 15, 16, 16, 17, 18, 19, 20,
		21, 23, 25, 27, 28, 30, 31, 32]
const _PUSHES_HEAD: Array[int] = [16, 16, 17, 17, 15, 13, 15]

const _SWINGS := "swings_%d"
const _PUSHES := "pushes_%d"
const _LEFT := "left_%d"

## The swings while somebody has the western seat, and their shadow: the frame and the other seat, on the canvas of the whole
## (`ParkThings`).
static func taken() -> StringName:
	return StringName(_PICTURES % "swings_taken")

static func taken_shadow() -> StringName:
	return StringName(_SHADOWS % "taken")

## One round of who swings, from the farthest back, `pace` times as long as `THERE_AND_BACK`.
static func swinging(pace: float) -> Array[ParkPersonClock.Held]:
	var found: Array[ParkPersonClock.Held] = []
	for number in PICTURES:
		found.append(ParkPersonClock.Held.new(StringName(_SWINGS % number), THERE_AND_BACK * pace / PICTURES))
	return found

## The same round of who pushes.
static func pushing(pace: float) -> Array[ParkPersonClock.Held]:
	var found: Array[ParkPersonClock.Held] = []
	var from := 0.0
	for part in PUSHES:
		var until: float = part[1]
		found.append(ParkPersonClock.Held.new(StringName(_PUSHES % part[0]), THERE_AND_BACK * pace * (until - from)))
		from = until
	return found

## **The seat swings out by itself once whoever swung in `pose` has gone**: from where it hung, at the pace it had, less far
## each time (`DIES_DOWN`), until it hangs still for good. The first picture is `pose`'s own, held for what is left of it.
static func swinging_out(pose: StringName) -> Array[ParkPersonClock.Held]:
	var found: Array[ParkPersonClock.Held] = []
	var from := _number_of(pose)
	var number := _hangs_at(from)
	var held := 0.0
	var passed := 1
	while exp(-_seconds_of(passed) / DIES_DOWN) * PICTURES / TAU > 0.5:
		var hangs := _seat_after(from, passed)
		if hangs != number:
			found.append(ParkPersonClock.Held.new(StringName(_LEFT % number), held))
			number = hangs
			held = 0.0
		held += _seconds_of(1)
		passed += 1
	found.append(ParkPersonClock.Held.new(StringName(_LEFT % number), held))
	found.append(ParkPersonClock.Held.new(StringName(_LEFT % (PICTURES / 4)), INF))
	return found

## Which of the seat's pictures is the nearest to where it hangs `passed` pictures of a swing after `from`.
static func _seat_after(from: int, passed: int) -> int:
	var ahead := -cos(TAU * (from + passed) / PICTURES) * exp(-_seconds_of(passed) / DIES_DOWN)
	return roundi(acos(-ahead) * PICTURES / TAU)

static func _seconds_of(pictures: int) -> float:
	return THERE_AND_BACK * pictures / PICTURES

## Whether the seat in `pose` hangs straight down, the lowest it comes, where whoever is on it steps off.
static func hangs_straight(pose: StringName) -> bool:
	return _hangs_at(_number_of(pose)) == PICTURES / 4

## The seat on its chains in `pose`, with somebody on it or not.
static func seat(pose: StringName) -> StringName:
	return StringName(_PICTURES % "seat_%d" % _hangs_at(_number_of(pose)))

## The number of the seat's picture for the picture `number` of a swing: on the way back it hangs where it hung on the way there.
static func _hangs_at(number: int) -> int:
	return mini(number, PICTURES - number)

static func coat(pose: StringName) -> StringName:
	return StringName(_PICTURES % "%s_coat" % pose)

static func trim(pose: StringName, who: StringName) -> StringName:
	return StringName(_PICTURES % "%s_trim_%s" % [pose, who])

static func shadow(pose: StringName) -> StringName:
	return StringName(_SHADOWS % pose)

## Where the middle of the head is in `pose`, from the ground point.
static func head_at(pose: StringName) -> Vector2:
	var heights := _SWINGS_HEAD if pose.begins_with("swings") else _PUSHES_HEAD
	return Vector2(0.0, -heights[_number_of(pose)])

static func _number_of(pose: StringName) -> int:
	return int(String(pose).get_slice("_", 1))
