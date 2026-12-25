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

## The swings while somebody has the western seat: the frame and the other seat, on the canvas of the whole (`ParkThings`).
static var TAKEN := StringName(_PICTURES % "swings_taken")
static var TAKEN_SHADOW := StringName(_SHADOWS % "taken")

## One swing there and back, in seconds, and how much quicker or slower one child's is than another's.
const THERE_AND_BACK := 2.6
const PACE := Vector2(0.96, 1.06)
## The pictures of one swing, from the farthest back on.
const PICTURES := 32
## What who pushes does, from the moment the seat is the farthest back: the picture, and up to what share of the swing. The
## hands meet the back there and go with it, and hang for the rest.
const PUSHES: Array[Array] = [[3, 0.03], [4, 0.09], [5, 0.17], [6, 0.25], [1, 0.31], [0, 0.78], [1, 0.86], [2, 0.96], [3, 1.0]]

## Who swings is placed this far south of the ground under the seat, in px, so as to be drawn over the frame; the pictures lie
## that much further up.
const BEFORE_THE_FRAME := Vector2(0.0, 1.0)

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

## The seat on its chains in `pose` of who swings: on the way back it hangs where it hung on the way there.
static func seat(pose: StringName) -> StringName:
	var number := _number_of(pose)
	return StringName(_PICTURES % "seat_%d" % mini(number, PICTURES - number))

## The seat that hangs still, and its shadow, once whoever had it has gone.
static func seat_left() -> StringName:
	return StringName(_PICTURES % "seat_%d" % (PICTURES / 4))

static func shadow_left() -> StringName:
	return StringName(_SHADOWS % "left")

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
