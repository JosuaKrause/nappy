class_name LocationGround
extends RefCounted
## **What the dawn draw asks of the day it places into** (`MarbleDraw`): the event a row would be at
## a location, if the row fits there and the day's rules leave it valid, and how much the location
## weighs the row. The draw decides what each location holds; this answers for the day's ground, so
## the draw is handed it (dependency injection) and a test hands a stand-in holding the answers it
## sets. The day's own is `RuledLocationGround`. Every method but `offer()` is to be overridden.
##
## **The judge is a function of what it is handed**: it keeps no plan and stands none. The caller
## hands the plans a candidate is judged among and keeps the list it hands in, adding what it
## accepts.

## **Begins the offer of `def` at `location`**: the event it would be there, stood on a tile of the
## location it fits on, or null where it fits nowhere there or the day's rules leave it invalid among
## `among`, the day's plans placed so far (the judge also reads the bodies the day stands as sealed
## ground, which it was made with). A caller that can stop between two questions takes the steps of
## the offer it answers (`MarbleDrawJob`); one that cannot asks `offer()`.
func begin_offer(_def: EventDef, _location: Location, _among: Array[EventPlan]) -> LocationOffer:
	assert(false, "LocationGround.begin_offer() is overridden by every implementation")
	return null

## **The event `def` would be at `location`**, the offer begun by `begin_offer()` taken to its end:
## null where it fits nowhere there or the day's rules leave it invalid among `among`.
func offer(def: EventDef, location: Location, among: Array[EventPlan]) -> EventPlan:
	var begun := begin_offer(def, location, among)
	begun.finish()
	return begun.plan()

## **Does now what the first ask would do later** (the rules' facts about the day's ground), for a
## caller whose asks come one a tick (`WalkSiting`), at a moment the caller picks instead of on the
## tick of the first ask. Nothing by default; an implementation that keeps such facts overrides it.
func prepare() -> void:
	pass

## **Reads the plans of `plans` now**, what the day's rules keep of each plan they are asked among,
## for a caller that asks one a tick (`WalkSiting`): the answer to an offer made afterwards is the
## one it would have given asked cold. Nothing by default; an implementation that keeps such
## readings overrides it.
func read_ahead(_plans: Array[EventPlan]) -> void:
	pass

## **The event `def` would be at `location` on the first of `tiles` the day's rules leave valid** among
## `among`, in the order handed, or null where none is: for a caller that brings the tiles, a beat
## her walk lays (`WalkSiting`). `tiles` are tiles of `location`.
func offer_on(_def: EventDef, _location: Location, _tiles: Array[Vector2i],
		_among: Array[EventPlan]) -> EventPlan:
	assert(false, "LocationGround.offer_on() is overridden by every implementation")
	return null

## How many times over `location` weighs `def` against its view bag's weight for it: 1 for an
## ordinary location (the player's "yes" to a weight per location, inbox #1185 in gentle-owl).
func scale(_def: EventDef, _location: Location) -> float:
	assert(false, "LocationGround.scale() is overridden by every implementation")
	return 1.0

## **What a row's weight in a location depends on in the row**: two rows with an equal key weigh every
## location alike (`scale()`), so a caller that weighs many rows asks the weight of one row for each
## key. Each row is its own key where an implementation says nothing of it.
func weight_key(def: EventDef) -> Variant:
	return def
