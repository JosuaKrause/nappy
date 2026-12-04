class_name TutorialLessons
extends RefCounted
## **The lessons a tutorial route teaches, as data**: for each of the run's two laid walks
## (`DaySpec.TutorialWalk`) which lesson stands on which of its lesson streets, and the table of
## rows the dawn stands on the route (`DawnTutorial`), each a row, a lesson street by its index along
## the walk, a sidewalk of that street and where along it the offers start. A route is built with
## its walk's layout (`TutorialRoute.on()`) and answers a lesson's street only for a lesson its layout
## has, so a second walk of five streets never has day 1's lessons counted onto it.
##
## **Day 1's layout** is the progression the player gave *(gentle-owl #1253)*: on its four lesson
## streets (2) a noise she can pass wide is street 0's, (3) the dog walker's is street 1's, (4)
## crossing with no cars is street 2's and (6) timing the yeller street 3's, the last before the
## park. (5), crossing with cars, is the junction at the far end of (4)'s street, not a street.
## **Day 2's layout is empty**: the lessons of its remembered streets are its own item.

## The lessons along a route, numbered as the progression numbers them: (1) get to the park is the
## walk itself, then (2) a noise source she can pass wide, (3) one with less room, (4) crossing the
## road with no cars about, (5) crossing the road with cars, and (6) timing the yeller. Four stand on
## a lesson street of their own (`Layout.street_of()`); the two crossings are junctions: (4)'s at the
## start of its street, and (5)'s the far end of that street, where the line crosses a carriageway
## again.
enum Lesson { NOISE_PASSED_WIDE = 2, NOISE_WITH_LESS_ROOM = 3, CROSSING_WITH_NO_CARS = 4,
		CROSSING_WITH_CARS = 5, TIMING_THE_YELLER = 6 }

## Which sidewalk of a lesson street a row stands on: the one the line walks, or the one across the
## carriageway from it.
enum Sidewalk { LINE, FAR }

## Where along its sidewalk a row's offers start, nearest first: at the middle, at the junction box
## she comes onto the street by, or at the box at its far end.
enum From { MIDDLE, ARRIVAL_BOX, FAR_BOX }

## The row that teaches (2), a noise source she can pass wide, on the far sidewalk: free on the
## line and a loud wall on its own sidewalk. A row whose cost reaches across the carriageway (the
## leaf blower's, 165px) would take her line, which the day's rules refuse on a route
## (`RouteLineRule`); the stall's reaches 58px. *Proposed, not asked for* (gentle-owl #1253, the
## orchestrator's sketch).
const NOISE_PASSED_WIDE := "market_stall"
## The row that shuts the line's sidewalk for (4), so she crosses with no cars about.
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

## **The lessons of one walk**: which street each lesson stands on and the slots of rows, in the order
## the dawn stands them. Built by `TutorialLessons.layout_for()`, or by a test with a table of its own.
class Layout extends RefCounted:
	var _streets := {}
	var _slots: Array[TutorialLessons.Slot] = []

	## `streets` maps a `Lesson` to the index of its lesson street, for the lessons that have one.
	func _init(streets := {}, slots: Array[TutorialLessons.Slot] = []) -> void:
		_streets = streets
		_slots = slots

	## The index of the lesson street `lesson` stands on, or -1 where the layout has none (a
	## crossing, which is a junction, or a lesson the walk does not teach).
	func street_of(lesson: TutorialLessons.Lesson) -> int:
		return int(_streets.get(lesson, -1))

	## The rows the dawn stands on the route, in the order it stands them.
	func slots() -> Array[TutorialLessons.Slot]:
		return _slots.duplicate()

## The layout of the walk `walk` (`DaySpec.tutorial_walk()`): day 1's lessons, none for the second
## walk yet, and none for no walk.
static func layout_for(walk: DaySpec.TutorialWalk) -> Layout:
	if walk != DaySpec.TutorialWalk.FIRST:
		return Layout.new()
	var streets := {Lesson.NOISE_PASSED_WIDE: 0, Lesson.NOISE_WITH_LESS_ROOM: 1,
			Lesson.CROSSING_WITH_NO_CARS: 2, Lesson.TIMING_THE_YELLER: 3}
	var slots: Array[Slot] = [
		Slot.new(NOISE_PASSED_WIDE, 0, Sidewalk.FAR, From.MIDDLE),
		Slot.new(SHUTS_HER_SIDEWALK, 2, Sidewalk.FAR, From.ARRIVAL_BOX),
		Slot.new(PACES_HER_SIDEWALK, 3, Sidewalk.LINE, From.ARRIVAL_BOX),
	]
	return Layout.new(streets, slots)
