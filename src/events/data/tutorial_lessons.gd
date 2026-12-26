class_name TutorialLessons
extends RefCounted
## **The lessons a tutorial route teaches, as data**: for each of the run's two laid walks
## (`DaySpec.TutorialWalk`) which lesson stands on which of its lesson streets, and the table of
## rows the dawn stands on the route (`DawnTutorial`), each a row, a lesson street by its index along
## the walk, a sidewalk of that street and where along it the offers start. A route is built with
## its walk's layout (`TutorialRoute.on()`) and answers a lesson's street only for a lesson its layout
## has, so a second walk of five streets never has day 1's lessons counted onto it.
##
## **Day 1's layout** is the progression the player gave *(gentle-owl #1253; what stands first, grassy-pelican
## #2812)*: on its four lesson streets (2) a van that shuts her sidewalk is street 0's, (3) the dog walker's is
## street 1's, (4) crossing with cars is street 2's and (6) timing the yeller street 3's, the last before the
## park. (5), crossing where no van says to, as the ordinary traffic comes in, is the junction at the far end of (4)'s street, not a street.
## The crossing with no cars is (2)'s: at (4)'s one car at a time comes, and the others past its street (`CarFreeStart`).
## **Each of the four stands on the sidewalk she comes onto its street by, and the route's line crosses
## there** (`TAKES_THE_SIDEWALK_SHE_COMES_BY`): a player who keeps to her sidewalk meets every lesson on it,
## and one who does what the thoughts ask walks the line (inbox #2578: the obstacle stands on her side, so
## that she has to act).
## **Day 2's layout** is on the same four lesson streets and teaches more *(minty-dolphin #834,
## the player: "we can teach multiple things in a day if we make things progressively harder")*: a
## pinch on her own sidewalk (street 1), the crossing with cars (street 2), the loud car accident in
## the mouth of the street straight on at the bend (a seal, not a row), and no row on the street
## before the park or on the street after it. *Proposed, not asked for:* the two rows, the streets
## they take and the bend are the design's picks (design section 7; the record merry-lark-mossy-plover).

## The lessons along a route, numbered as the progression numbers them: (1) get to the park is the
## walk itself, then (2) a shut sidewalk, answered on the other one with no cars about, (3) a noise source with little room, (4)
## crossing the road with cars, (5) crossing once more with no van to send her, and (6) timing the yeller. Day 2's own
## are (7) a pinch on her sidewalk she squeezes past and (8) crossing where the cars drive, at the
## start of a street whose arrival sidewalk a row shuts, as (4) does. Each stands on a
## lesson street of its own (`Layout.street_of()`) but day 1's (5), which is a junction: the far end
## of (4)'s street, where the line crosses a carriageway again.
enum Lesson { A_SHUT_SIDEWALK = 2, NOISE_WITH_LESS_ROOM = 3, CROSSING_WITH_CARS = 4,
		CROSSING_WITH_NO_VAN = 5, TIMING_THE_YELLER = 6, A_PINCH_ON_HER_SIDEWALK = 7,
		CROSSING_IN_TRAFFIC = 8 }

## The lessons whose obstacle takes the sidewalk she comes onto the street by, so that the line crosses that
## street where she comes onto it (`TutorialRoute`): the two vans, the dog walker, the man who shouts, and
## day 2's repair crew. Day 2's pinch is squeezed past and moves nobody.
const TAKES_THE_SIDEWALK_SHE_COMES_BY: Array[Lesson] = [Lesson.A_SHUT_SIDEWALK,
		Lesson.NOISE_WITH_LESS_ROOM, Lesson.CROSSING_WITH_CARS, Lesson.TIMING_THE_YELLER,
		Lesson.CROSSING_IN_TRAFFIC]

## Which sidewalk of a lesson street a row stands on: the one the line walks, or the one across the
## carriageway from it, which is the one she comes by where the line crosses (above).
enum Sidewalk { LINE, FAR }

## Where along its sidewalk a row's offers start, nearest first: at the middle, or at the junction
## box she comes onto the street by.
enum From { MIDDLE, ARRIVAL_BOX }

## The row that teaches (7), a cart at the curb of her sidewalk: a pinch she squeezes past on the
## building side, not a wall.
const A_PINCH := "food_cart"
## The row that shuts the sidewalk she arrives toward for (8), so she crosses with cars driving.
const SHUTS_HER_SIDEWALK_IN_TRAFFIC := "repair_van"
## The seal picture (`SealPlanner.candidate_named()`) day 2 names for the mouth straight on at the
## bend: the loud car accident, which the player moved to day 2 *(minty-dolphin #834: "yes, let's keep
## things light on day 1. move it to day 2")*.
const THE_LOUD_CRASH := "car_accident_seal"

## The row that teaches (2) and the first thing she meets: it shuts the sidewalk she comes by from the houses to the
## curb, so that it is plain at once that she has to cross *(grassy-pelican #2812: "A truck blocks the whole sidewalk so
## it's very obvious that you need to cross")*. The longest thing that parks, so it stands on a street running across the
## screen, as the first lesson street does: her thought waits for half of a body to be in the picture, and on a street
## running up or down that is only once she stands at this one's ramp. *Proposed, not asked for:* that the truck is the
## moving van.
const SHUTS_HER_FIRST_SIDEWALK := "moving_van"
## The row that shuts the sidewalk she comes by for (4), so she crosses with cars about. *Proposed, not asked
## for:* another vehicle than (2)'s, so that she does not meet the same thing twice.
const SHUTS_HER_SIDEWALK := "delivery_van"
## The row whose beat she times for (6).
const PACES_HER_SIDEWALK := "homeless_yeller"

## **One row the dawn stands on a route**: the row, the lesson street it stands on (an index into the
## route's lesson streets, the first leaving the doorstep's street), the sidewalk of that street and
## where along it the offers start.
class Slot extends RefCounted:
	var _row_id: String
	var _street: int
	var _sidewalk: TutorialLessons.Sidewalk
	var _from: TutorialLessons.From

	func _init(row_id: String, street: int, sidewalk: TutorialLessons.Sidewalk,
			from: TutorialLessons.From) -> void:
		_row_id = row_id
		_street = street
		_sidewalk = sidewalk
		_from = from

	## The catalogue row the slot stands.
	func row_id() -> String:
		return _row_id

	## The index of the lesson street the row stands on.
	func street() -> int:
		return _street

	## Which sidewalk of that street the row stands on.
	func sidewalk() -> TutorialLessons.Sidewalk:
		return _sidewalk

	## Where along the sidewalk its offers start.
	func from() -> TutorialLessons.From:
		return _from

## **A mouth of the route a walk names a picture for**: the street meeting the route at its junction
## number `junction` (an index into the route's junctions, past the first) that goes on in the
## direction the route came by, and the seal picture (`SealPlanner`'s candidate id) that stands in
## its mouth in place of the rolled soft pair.
class NamedMouth extends RefCounted:
	var _junction: int
	var _picture: String

	func _init(junction: int, picture: String) -> void:
		_junction = junction
		_picture = picture

	## The index of the route junction the street straight on meets the route at.
	func junction() -> int:
		return _junction

	## The seal picture's id.
	func picture() -> String:
		return _picture

## **The lessons of one walk**: which street each lesson stands on, the slots of rows, in the order
## the dawn stands them, and the mouths whose seal picture the walk names. Built by
## `TutorialLessons.layout_for()`, or by a test with a table of its own.
class Layout extends RefCounted:
	var _streets := {}
	var _slots: Array[TutorialLessons.Slot] = []
	var _mouths: Array[TutorialLessons.NamedMouth] = []

	## `streets` maps a `Lesson` to the index of its lesson street, for the lessons that have one.
	func _init(streets := {}, slots: Array[TutorialLessons.Slot] = [],
			mouths: Array[TutorialLessons.NamedMouth] = []) -> void:
		_streets = streets
		_slots = slots
		_mouths = mouths

	## The index of the lesson street `lesson` stands on, or -1 where the layout has none (a
	## crossing, which is a junction, or a lesson the walk does not teach).
	func street_of(lesson: TutorialLessons.Lesson) -> int:
		return int(_streets.get(lesson, -1))

	## Whether the lesson on street `street` takes the sidewalk she comes onto it by, so that the line crosses
	## there (`TutorialLessons.TAKES_THE_SIDEWALK_SHE_COMES_BY`).
	func is_crossed_onto(street: int) -> bool:
		for lesson in TutorialLessons.TAKES_THE_SIDEWALK_SHE_COMES_BY:
			if street_of(lesson) == street:
				return true
		return false

	## The rows the dawn stands on the route, in the order it stands them.
	func slots() -> Array[TutorialLessons.Slot]:
		return _slots.duplicate()

	## The mouths of the route whose seal picture the walk names.
	func named_mouths() -> Array[TutorialLessons.NamedMouth]:
		return _mouths.duplicate()

## The layout of the walk `walk` (`DaySpec.tutorial_walk()`): day 1's lessons, day 2's, and none for
## no walk.
static func layout_for(walk: DaySpec.TutorialWalk) -> Layout:
	if walk == DaySpec.TutorialWalk.SECOND:
		return _second_walks_layout()
	if walk != DaySpec.TutorialWalk.FIRST:
		return Layout.new()
	var streets := {Lesson.A_SHUT_SIDEWALK: 0, Lesson.NOISE_WITH_LESS_ROOM: 1,
			Lesson.CROSSING_WITH_CARS: 2, Lesson.TIMING_THE_YELLER: 3}
	var slots: Array[Slot] = [
		Slot.new(SHUTS_HER_FIRST_SIDEWALK, 0, Sidewalk.FAR, From.MIDDLE),
		Slot.new(SHUTS_HER_SIDEWALK, 2, Sidewalk.FAR, From.ARRIVAL_BOX),
		Slot.new(PACES_HER_SIDEWALK, 3, Sidewalk.FAR, From.ARRIVAL_BOX),
	]
	return Layout.new(streets, slots)

## Day 2's: the pinch on street 1's line sidewalk from its middle, the repair crew on street 2's far
## sidewalk from the box she arrives by (the line changes side there, so the sidewalk she arrives
## toward is the one the crew shuts), and the loud crash in the mouth straight on at junction 1, the
## bend where the first street turns onto the second.
static func _second_walks_layout() -> Layout:
	var streets := {Lesson.A_PINCH_ON_HER_SIDEWALK: 1, Lesson.CROSSING_IN_TRAFFIC: 2}
	var slots: Array[Slot] = [
		Slot.new(A_PINCH, 1, Sidewalk.LINE, From.MIDDLE),
		Slot.new(SHUTS_HER_SIDEWALK_IN_TRAFFIC, 2, Sidewalk.FAR, From.ARRIVAL_BOX),
	]
	var mouths: Array[NamedMouth] = [NamedMouth.new(1, THE_LOUD_CRASH)]
	return Layout.new(streets, slots, mouths)
