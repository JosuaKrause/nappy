class_name MarbleDraw
extends RefCounted
## **One unit's draw: a marble is drawn first, then goes where it suits in the unit, and the unit
## draws again until its room is spoken for.** *(The player: "don't immediately tie a draw to a
## position. like if you always draw the top left first there will be a bias for that position.
## what you should do instead is do the draw and then depending on what it is place it in the
## street and draw more"; inbox #1466 in silky-lemur.)*
##
## - **Each marble is drawn from the unit's one bag** (`ViewBag`, of the unit's view,
##   `PlacementUnit.view()`), among the rows the unit may still take: **a row is left out of the
##   draw**, and stays in the bag, where the unit has drawn it already (at most one of a row in a
##   unit, in place of daily caps, since a cap binds whoever draws last), where what it takes of a
##   street (`EventDef.takes_of_a_street()`) does not fit the room left (`UnitRoom`: after a small
##   marble only small ones, the player's filter),
##   and where the unit's rows cannot be laid out with it under the day's rules
##   (`LocationGround.offer()`, today's placement rules deciding, as the player said: "which
##   events make which others invalid on the same street -- this is what your current rules
##   accomplish. the same applies still", inbox #1185 in gentle-owl). The empty
##   marble is always accepted and takes one location, so each row left out makes empty likelier:
##   across from a drawn event the draw is mostly empty.
## - **The unit's rows are laid out again each time one is added, and the last layout stands**
##   (`_lay_out()`): largest first (a section, then a location; ties in the order drawn), each row on the location that weighs it most and takes it
##   (`LocationGround.scale()`, ties in an order of the unit's stream), judged among the plans the
##   draw was handed and the rows laid before it. So no location has first pick, a larger row
##   drawn later still goes first, and whether the unit can hold a row beside what it has drawn is
##   known as the row comes up. No backtracking: a row the rules leave no place for among the
##   others leaves the *new* row out of the draw.
## - **A row's weight in the unit** is the largest the unit's open locations it may stand on weigh
##   it (`_weight()`), so a row whose ground is in one corner of a street is drawn as often as that
##   corner weighs it. Where it may stand is one answer for the weight and the layout
##   (`_may_hold()`): a row that takes a section stands in a section whose two sidewalk locations
##   are open, and anything else on a sidewalk location.
## - **Off the streets every marble takes one location**: a junction box, an alley's thirds, a
##   park's or a square's cells, every row the size of one.
##
## - **Where the walk draws a set number of marbles a unit** (`marbles_a_unit`,
##   `DaySpec.marbles_a_street()`), the unit draws that many and stops: with one, a row's stands
##   alone in it (the trucks owed to the director stand nowhere in it) and an empty one leaves it with nothing; with two, a row and another, a row and an
##   empty one, or two empty ones. A row the bag's `accepts` refuses stays in the bag and the bag
##   offers the next marble inside the same draw, so a unit whose first row is refused draws again
##   among the marbles left. **A row handed to the director is not one of the marbles**: it is
##   taken and owed, as often as it comes up (`MarbleDrawJob.OWED_A_UNIT_AT_MOST`), laid nowhere in the
##   unit, and the unit draws on, so a street of the escape stands its one event (or
##   none where nothing the bag holds fits) however many trucks the draw owes on the way.
##
## A row handed to her walk (`EventDef.is_handed_to_her_walk()`, the poster crew) is drawn and laid as any
## other and kept with no position, for her walk to site (`_as_drawn()`), so the rows laid after it
## are judged without it. A row handed to the director (`hands_to_the_director`, the escape's trucks and vans)
## is judged alone among the plans handed in, kept with no position, and laid nowhere in the unit. Every location of the unit left open, or holding a beat her
## walk stood on it, ends recorded as drawn.
##
## **The work is `MarbleDrawJob`'s** (the underscored names above are its private methods):
## `begin()` makes the draw as a job that can stop after any question to the judge, and `draw()` is
## that job finished and recorded, so there is one implementation of the draw.
##
## Handed the day's locations, which record each draw, the rows the bag's marbles name
## (`id -> EventDef`) and the day's ground. Model: no node.

var _locations: DayLocations
var _rows: Dictionary
var _ground: LocationGround
var _marbles_a_unit := 0
## `(row: EventDef) -> bool`: whether a drawn row is the director's to send ahead of her.
var _hands_to_the_director := Callable()

## `locations` records each draw (`DayLocations.record()`); `rows` the rows the bag's marbles
## name (`id -> EventDef`); `ground` the judge; `marbles_a_unit`, how many marbles the unit
## draws before it stops, zero for as many as its room holds (the class comment);
## `hands_to_the_director`, `(row: EventDef) -> bool`, says which drawn rows the director sends (`DaySpec.hands_the_director()`), none by default.
func _init(locations: DayLocations, rows: Dictionary, ground: LocationGround,
		marbles_a_unit := 0, hands_to_the_director := Callable()) -> void:
	_locations = locations
	_rows = rows
	_ground = ground
	_marbles_a_unit = marbles_a_unit
	_hands_to_the_director = hands_to_the_director

## **Begins the draw of `unit` from `bag`**, judged among `among` (copied, so left as handed): the
## work, not yet done, of what `draw()` does in one call. Nothing is judged and nothing recorded
## until it is stepped (`MarbleDrawJob`).
func begin(unit: PlacementUnit, bag: ViewBag, among: Array[EventPlan]) -> MarbleDrawJob:
	return MarbleDrawJob.new(unit, bag, among, _locations, _rows, _ground, _marbles_a_unit,
			_hands_to_the_director)

## **Draws `unit`'s marbles from `bag` and lays its rows out**, judged among `among`: answers the
## events placed, in the order drawn, a row handed to her walk among them with no position, and the
## rows owed to the director after them. Every
## location of the unit left open is recorded as drawn, and so is one holding a beat her walk stood
## on it (what stands there is left, so given back it reads drawn-empty); one else not open
## (unavailable, taken or drawn) is left as it is. `among` is left as handed. The job `begin()`
## makes, finished and recorded.
func draw(unit: PlacementUnit, bag: ViewBag, among: Array[EventPlan]) -> Array[EventPlan]:
	var job := begin(unit, bag, among)
	job.finish()
	return job.record()
