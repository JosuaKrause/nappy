class_name LocationGround
extends RefCounted
## **What the dawn draw asks of the day it places into** (`MarbleDraw`): the event a row would be at
## a location, if the row fits there and the day's rules leave it valid, and how much the location
## weighs the row. The draw decides what each location holds; this answers for the day's ground, so
## the draw is handed it (dependency injection) and a test hands a stand-in holding the answers it
## sets. The day's own is `RuledLocationGround`. Every method is to be overridden.
##
## **The judge is a function of what it is handed**: it keeps no plan and stands none. The caller
## hands the plans a candidate is judged among and keeps the list it hands in, adding what it
## accepts.

## The event `def` would be at `location`, stood on a tile of the location it fits on, or null where
## it fits nowhere there or the day's rules leave it invalid among `among`, the day's plans placed
## so far (the judge also reads the bodies the day stands as sealed ground, which it was made with).
func offer(_def: EventDef, _location: Location, _among: Array[EventPlan]) -> EventPlan:
	assert(false, "LocationGround.offer() is overridden by every implementation")
	return null

## **The offer of `def` at `location` among `among` made a piece at a time** (`OfferJob`), for a
## caller that spends a time budget over several ticks (`MarbleDraw`); what its `plan()` answers is
## `offer()`'s. Where the judge has no pieces to offer in, it is all one: the offer is made whole by
## the job's first piece.
func begin_offer(def: EventDef, location: Location, among: Array[EventPlan]) -> OfferJob:
	return _WholeOffer.new(self, def, location, among)

## An offer made whole by `offer()` in its one piece.
class _WholeOffer extends OfferJob:
	var _by: LocationGround
	var _def: EventDef
	var _location: Location
	var _among: Array[EventPlan]
	var _plan: EventPlan = null

	func _init(by: LocationGround, def: EventDef, location: Location,
			among: Array[EventPlan]) -> void:
		_by = by
		_def = def
		_location = location
		_among = among

	## Overrides OfferJob.advance.
	func advance() -> bool:
		_plan = _by.offer(_def, _location, _among)
		return true

	## Overrides OfferJob.plan.
	func plan() -> EventPlan:
		return _plan

## **The event `def` would be at `location` on the first of `tiles` the day's rules leave valid** among
## `among`, in the order handed, or null where none is: for a caller that brings the tiles, a beat
## her walk lays (`WalkSiting`). `tiles` are tiles of `location`.
func offer_on(_def: EventDef, _location: Location, _tiles: Array[Vector2i],
		_among: Array[EventPlan]) -> EventPlan:
	assert(false, "LocationGround.offer_on() is overridden by every implementation")
	return null

## **Works out now what asking for `def` works out the first time**, so the first ask of it mid-walk
## is not the one that pays: the ground the row may stand on. Asks nothing of the draw and changes
## no answer; a judge with nothing to work out leaves it as it is.
func prepare(_def: EventDef) -> void:
	pass

## How many times over `location` weighs `def` against its view bag's weight for it: 1 for an
## ordinary location (the player's "yes" to a weight per location, inbox #1185 in gentle-owl).
func scale(_def: EventDef, _location: Location) -> float:
	assert(false, "LocationGround.scale() is overridden by every implementation")
	return 1.0
