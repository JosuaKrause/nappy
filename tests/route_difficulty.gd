class_name RouteDifficulty
extends RefCounted
## **How hard the events on her route are to deal with**, read off the events a dawn planned: a
## helper for the scheduler's suite and its probe, not a suite (the runner loads only `test_*.gd`).
##
## **Her route** is the streets of every route of the day's route tree (`Corridor.view_of()` on the
## street an event stands on, `Corridor.depth()` zero for ground that is on no street), the ground
## the route decision meets, which is the ground the record silver-ferret judged the later days on
## (`tools/decisions.sh silver-ferret`).
##
## Two readings, each over the events a dawn placed there (the moments the director sends ahead of
## her are not placed, and ambient rows never appear):
##
## - **What a pass costs**: the cost table's price of one pass of the row (`docs/COSTS.md`; the same
##   simulation, `M174Pass.pass_net_averaged()`, awake, at walking pace) at the nearest line the table
##   gives, 0px, or 20px for a row with a solid body. A pass that nets below the decay she has walking
##   anyway counts as nothing. A row that pursues or waits for her has no pass (the table dashes it)
##   and is left out of this price, and counted in the share.
## - **The share that ends the day or pursues her**, with the lethal rung: a row that ends the day,
##   or pursues, or hunts for her once her heat reaches the rung where the roadblock's guard and the
##   night raid hunt her (`EventDef.hunts_for_her()`). Cold, a route holds almost none in any act, so
##   the share is the ceiling the rung allows, read off the rows' own answers and not off a dawn
##   planned at that heat (which would place more patrols, a different day).
##
## One instance prices each row once and keeps the price, so a suite asks it for every day it reads.

const UNPRICED := -1.0

## Row id -> the row's price of one pass, or `UNPRICED` for a row with no pass.
var _price := {}

## What `events` holds on her route, the day's events on `map` as `corridor` reads its tree.
func reading(events: Array[EventPlan], map: CityMap, corridor: Corridor) -> Reading:
	var read := Reading.new()
	for plan in events:
		if plan.row().is_ambient() or not plan.is_placed():
			continue
		if not _is_on_her_route(plan, map, corridor):
			continue
		var def := plan.row()
		read.take(_price_of(def), def.ends_the_day() or def.pursues() or def.hunts_for_her())
	return read

func _is_on_her_route(plan: EventPlan, map: CityMap, corridor: Corridor) -> bool:
	var tile := map.world_to_tile(plan.placed_at())
	var segment := map.street_network().segment_containing(tile)
	if segment:
		return corridor.view_of(segment) == PlacementView.View.ON_THE_ROUTE
	return corridor.depth(tile) == 0

func _price_of(def: EventDef) -> float:
	if not _price.has(def.id()):
		if def.pursues() or def.waits_for_her():
			_price[def.id()] = UNPRICED
		else:
			var offset := 20.0 if def.obstructs_within() > 0.0 else 0.0
			_price[def.id()] = maxf(0.0, M174Pass.pass_net_averaged(def, offset,
					Tuning.EXCITEMENT_DECAY_WALKING, 1.0))
	return _price[def.id()] as float

## The events of some days on her route, added up.
class Reading:
	extends RefCounted
	var _placed := 0
	var _priced := 0
	var _paid := 0.0
	var _ends_or_pursues := 0

	func take(price: float, ends_or_pursues: bool) -> void:
		_placed += 1
		if price != UNPRICED:
			_priced += 1
			_paid += price
		if ends_or_pursues:
			_ends_or_pursues += 1

	## The reading with `other`'s events added to it.
	func plus(other: Reading) -> Reading:
		var sum := Reading.new()
		sum._placed = _placed + other._placed
		sum._priced = _priced + other._priced
		sum._paid = _paid + other._paid
		sum._ends_or_pursues = _ends_or_pursues + other._ends_or_pursues
		return sum

	func placed() -> int:
		return _placed

	func priced() -> int:
		return _priced

	## What a pass of an event costs her on average, over the events that have a pass.
	func paid_an_event() -> float:
		return _paid / float(_priced) if _priced > 0 else 0.0

	## The share of the events that end the day, pursue her or hunt her at the lethal rung.
	func share_that_ends_or_pursues() -> float:
		return float(_ends_or_pursues) / float(_placed) if _placed > 0 else 0.0
