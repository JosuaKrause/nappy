class_name RouteDifficulty
extends RefCounted
## **What stands on her route**, read off the events a dawn planned: a helper for the scheduler's suite and
## its probe, not a suite (the runner loads only `test_*.gd`).
##
## **Her route** is the streets of every route of the day's route tree (`Corridor.view_of()` on the
## street an event stands on, `Corridor.depth()` zero for ground that is on no street), the ground
## the route decision meets, which is the ground the record silver-ferret judged the later days on
## (`tools/decisions.sh silver-ferret`). **One difference from the game**: for an event on an open lot's
## cell or an alley the game takes the nearest tile of the whole cell to the route
## (`Corridor.view_of_ground()`, at dawn, in the location), and this reads the one tile the plan stands on
## (`depth()`), since no accessor maps a plan to its location; a plan on a lot cell whose other tiles touch
## a route reads off the route here. `tests/probes/placement_rows.gd` makes the same simplification.
##
## Readings over the events a dawn placed there (the moments the director sends ahead of her are not
## placed, and ambient rows never appear):
##
## - **The share that are the top rung's hunters** (`share_that_hunts()`): rows that hunt for her once her
##   heat reaches the rung where the roadblock's guard and the two vans hunt her
##   (`Shipped.is_on_the_lethal_rung()`), ordinary places at every lower heat. Read off the rows' own answers, not
##   off a dawn planned at that heat (which would place more patrols, a different day).
## - **The share that end the day or pursue her** (`share_that_ends_or_pursues()`): rows that
##   `ends_the_day()` or `pursues()` as they stand cold, with no heat. A reading beside the first, which
##   shows whether any row contributes through them.
## - **What a pass costs**, when `reading()` is asked to price: the cost table's price of one pass of the
##   row (`docs/COSTS.md`; the same simulation, `M174Pass.pass_net_averaged()`, awake, at walking pace) at
##   the nearest line the table gives, 0px, or 20px for a row with a solid body. A pass that nets below the
##   decay she has walking anyway counts as nothing. A row that pursues or waits for her has no pass (the
##   table dashes it) and is left out of the price. The suite does not price (the simulation is slow, and its
##   rise is too small to tell a harder scheduler from one that is not); the probe does.
##
## One instance prices each row once and keeps the price, so a probe asks it for every day it reads.
##
## **A private read, for a stated reason**: `Reading.plus()` merges two instances of its own class, so it
## reads the other's fields, which no accessor needs to give since nothing else adds readings.

const UNPRICED := -1.0

## Row id -> the row's price of one pass, or `UNPRICED` for a row with no pass.
var _price := {}

## What `events` holds on her route, the day's events on `map` as `corridor` reads its tree; `priced`
## asks for the price of a pass as well.
func reading(events: Array[EventPlan], map: CityMap, corridor: Corridor, priced := false) -> Reading:
	var read := Reading.new()
	for plan in events:
		if plan.row().is_ambient() or not plan.is_placed():
			continue
		if not _is_on_her_route(plan, map, corridor):
			continue
		var def := plan.row()
		read.take(_price_of(def) if priced else UNPRICED, def.ends_the_day() or def.pursues(),
				Shipped.is_on_the_lethal_rung(def))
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
	var _hunts := 0

	func take(price: float, ends_or_pursues: bool, hunts: bool) -> void:
		_placed += 1
		if price != UNPRICED:
			_priced += 1
			_paid += price
		if ends_or_pursues:
			_ends_or_pursues += 1
		if hunts:
			_hunts += 1

	## The reading with `other`'s events added to it.
	func plus(other: Reading) -> Reading:
		var sum := Reading.new()
		sum._placed = _placed + other._placed
		sum._priced = _priced + other._priced
		sum._paid = _paid + other._paid
		sum._ends_or_pursues = _ends_or_pursues + other._ends_or_pursues
		sum._hunts = _hunts + other._hunts
		return sum

	func placed() -> int:
		return _placed

	func priced() -> int:
		return _priced

	## What a pass of an event costs her on average, over the events that have a pass (0 when none was priced).
	func paid_an_event() -> float:
		return _paid / float(_priced) if _priced > 0 else 0.0

	## The share of the events that end the day or pursue her as they stand cold.
	func share_that_ends_or_pursues() -> float:
		return float(_ends_or_pursues) / float(_placed) if _placed > 0 else 0.0

	## The share of the events that hunt for her at the top heat's rung.
	func share_that_hunts() -> float:
		return float(_hunts) / float(_placed) if _placed > 0 else 0.0
