class_name WalkEvents
extends RefCounted
## **What the walk's events are, read through one object while she walks it**: the walk's plans in
## the order they stream, what the walk was planned against that a placement made while she walks
## is stated against too — where today's region doors stand, the day's calm areas and the day's
## ground for a row (`RowGround`) — where she can get to from home (`DayReach`), and the day's
## units' draw (`UnitDraw`), each unit drawn as she comes near it.
## `DayEvents` is the day while dawn plans it; this is the walk once it has started.
##
## *(inbox #1156: "have an object that contains the derived information -- don't rederive over
## and over again -- then pass that object around".)* `EventManager` makes one and fills it at every
## walk's start (`take()`); the streaming, what is put in front of her (`EventsAhead`), every
## `WalkSiting` and the resistance are handed it, and nothing reads the walk's plans
## any other way.
##
## **Its writes are the walk's own**: `take()` at a walk's start, `add()` for a plan placed while she
## walks (a unit's draw, a mast queued near her, a place from her route's bag), and `clear()`. A
## plan being moved or spent is the plan's own business, since nothing here is derived from where a
## plan stands or whether it is spent. The streaming's pick of the plans near her is, and it is told
## of a move by whoever stands a plan of the walk somewhere else (`EventStreaming.move_the_body()`).
##
## **Never saved**: a load starts the walk again from the run's saved inputs.
##
## **The constructor derives nothing**, so a test hands a consumer a stand-in that overrides the
## questions below and answers what the test set (`tests/fake_walk_events.gd`).

var _plans: Array[EventPlan] = []
var _calm: CalmAreas = null
var _doors := PackedVector2Array()
var _reach: DayReach = null
var _locations: DayLocations = null
var _ground: RowGround = null
var _unit_draw: UnitDraw = null
## What `_catch_up()` has sorted of the plans so far: the array it read (the walk's own, by identity),
## how many of its plans, and the ones among them a place sets off, the ones that call a row in and
## the ones that keep ground clear of them (`is_clear_at()`).
var _sorted_from: Array[EventPlan] = []
var _sorted_count := 0
var _set_off: Array[EventPlan] = []
var _calling_in: Array[EventPlan] = []
var _keeping_ground_clear: Array[EventPlan] = []
## What `EventPlan.clearance()` answers for each of `_keeping_ground_clear`, for a figure
## `_clearances_for` across (`is_clear_at()`): the row's own answer, worked out once for each plan.
var _clearances := PackedFloat64Array()
var _clearances_for := -1.0

# ------------------------------------------------------------------- writes ---

## Takes `plans` as the walk's whole plan, the very array handed in, planned against `calm` (the
## day's calm areas, or none for a walk that is not a day in the city), with today's region doors
## standing at `doors`, `reach`, where she can get to from home as it was planned (none for a
## walk that is not in the city), `locations`, the day's locations as dawn laid them out (none
## on a day that laid none out), `ground`, the day's ground for a row as dawn made it (none for
## a walk no dawn of a day planned), and `unit_draw`, the day's units' draw as dawn prepared it
## (none for a walk that draws nothing as she walks: the escape's, the building, a scene recipe's).
func take(plans: Array[EventPlan], calm: CalmAreas = null,
		doors := PackedVector2Array(), reach: DayReach = null,
		locations: DayLocations = null, ground: RowGround = null,
		unit_draw: UnitDraw = null) -> void:
	_plans = plans
	_forget_what_was_sorted()
	_calm = calm
	_doors = doors
	_reach = reach
	_locations = locations
	_ground = ground
	_unit_draw = unit_draw

## Adds one plan placed while she walks, after every plan already in the walk.
func add(plan: EventPlan) -> void:
	_plans.append(plan)

## Forgets the walk.
func clear() -> void:
	_plans.clear()
	_forget_what_was_sorted()
	_calm = null
	_doors = PackedVector2Array()
	_reach = null
	_locations = null
	_ground = null
	_unit_draw = null

# ---------------------------------------------------------------- questions ---

## **The walk's plans a place sets off** (`EventPlan.is_set_off_by_a_place()`), in the order of
## `plans()`: what the set-off watch visits each tick, since a row is set off by a place or not by its
## definition. Shared by reference and rebuilt as plans are added, so a caller reads it within its
## tick.
func plans_set_off_by_a_place() -> Array[EventPlan]:
	_catch_up()
	return _set_off

## **The walk's plans whose row calls another in** (`EventPlan.calls_in()`, a burning building's fire
## engine), in the order of `plans()`, on the same terms as `plans_set_off_by_a_place()`.
func plans_that_call_in() -> Array[EventPlan]:
	_catch_up()
	return _calling_in

## Drops what `_catch_up()` sorted, so the next call sorts the plans again.
func _forget_what_was_sorted() -> void:
	_sorted_from = []
	_sorted_count = 0
	_set_off.clear()
	_calling_in.clear()
	_keeping_ground_clear.clear()
	_clearances = PackedFloat64Array()

## Sorts the plans added since the last call (or all of them, for a walk whose plans are another
## array or fewer than were sorted), each by what its row decides.
func _catch_up() -> void:
	var all := plans()
	if not is_same(all, _sorted_from) or all.size() < _sorted_count:
		_sorted_from = all
		_sorted_count = 0
		_set_off.clear()
		_calling_in.clear()
		_keeping_ground_clear.clear()
		_clearances = PackedFloat64Array()
	for at in range(_sorted_count, all.size()):
		var plan := all[at]
		if plan.row() == null:
			continue
		if plan.is_set_off_by_a_place():
			_set_off.append(plan)
		if plan.calls_in() != "":
			_calling_in.append(plan)
		if plan.keeps_ground_clear_of_it():
			_keeping_ground_clear.append(plan)
	_sorted_count = all.size()

## The walk's plans, sited and unsited, spent and unspent, in the order they stream: the store
## itself rather than a copy, which the streaming picks the plans near her from
## (`PlansWithinReach`). Read it; the walk is written through `add()` alone.
func plans() -> Array[EventPlan]:
	return _plans

## Every plan of the walk but `besides`: what a placement is spaced and checked against. The plan
## being placed is never in it, since a row moved off a position it has not been seen at must not
## be spaced against its own old body. `null` leaves nothing out.
func everything_but(besides: EventPlan = null) -> Array[EventPlan]:
	var others: Array[EventPlan] = []
	for plan in _plans:
		if plan != besides:
			others.append(plan)
	return others

## **Whether `point` stands clear of the walk's events** for a figure `her_reach` across: farther
## from every placed, unspent plan than its clearance (`EventPlan.clearance()`: its body and her shape,
## its field where it carries one, a hard fail's lethal reach), measured from where it stands now.
## A plan placed inside `besides` is not asked: the park cordon's own park, whose people are being
## walked out (`ParkCordon._clear_of_the_day()`).
func is_clear_at(point: Vector2, her_reach: float, besides := Rect2()) -> bool:
	_catch_up()
	if her_reach != _clearances_for or _clearances.size() > _keeping_ground_clear.size():
		_clearances_for = her_reach
		_clearances = PackedFloat64Array()
	for at in range(_clearances.size(), _keeping_ground_clear.size()):
		_clearances.append(_keeping_ground_clear[at].clearance(her_reach))
	for at in _keeping_ground_clear.size():
		var reach := _clearances[at]
		if reach <= 0.0:
			continue
		var plan := _keeping_ground_clear[at]
		if plan.is_spent() or not plan.is_placed() or besides.has_point(plan.placed_at()):
			continue
		if point.distance_to(plan.where_it_stands_now()) < reach:
			return false
	return true

## Where today's region doors stand: a day's, and empty for every other walk.
func doors() -> PackedVector2Array:
	return _doors

## The day's calm areas as dawn saw them (`CalmAreas`), or null for a walk that is not a day in the
## city: the escape's walks and the building, where nothing is sited while she walks.
func calm() -> CalmAreas:
	return _calm

## Where she can get to from home (`DayReach`): as the walk was planned, and told what each unit
## draws as she walks (`DayReach.shut_more()`); null for a walk that is not in the city (the
## building) and before a walk starts.
func reach() -> DayReach:
	return _reach

## The day's locations as dawn laid them out (`DayLocations`), or as a scene recipe laid them
## out for its rows: what every siting made as she walks reads, and day 13's task, whose
## route-adjacent sections the swap takes from
## (`ResistanceDirector._place_the_roadblock_near()`); null on a day that laid none out, for a
## rig's recipe walk and before a walk starts.
func locations() -> DayLocations:
	return _locations

## The day's ground for a row, as dawn made it (`RowGround`): which tiles a row may stand on, the
## answers dawn asked for already kept, which every placement made while she walks asks in place
## of scanning the city again; null for a walk no ground was handed to (the escape's walks, the
## building, a rig's recipe walk) and before a walk starts.
func ground() -> RowGround:
	return _ground

## **The day's units' draw** (`UnitDraw`), as dawn prepared it: each unit draws as she comes near
## it (`EventsAhead.draw_what_comes_near()`), and what it places joins the walk. Null for a walk
## that draws nothing as she walks (the escape's, the building, a scene recipe's) and before a walk
## starts.
func unit_draw() -> UnitDraw:
	return _unit_draw

## **The walk's plans that are placed and not yet spent**, in the order of `plans()`: what a row is
## kept clear of, and what a question about the day's standing plans is asked of, so no caller filters
## the raw list itself. A new array each call, since a plan places and spends as she walks.
func placed_and_unspent() -> Array[EventPlan]:
	var live: Array[EventPlan] = []
	for plan in _plans:
		if plan.is_placed() and not plan.is_spent():
			live.append(plan)
	return live

## **The walk's placed, unspent plans standing inside `area`** (world space), by where each was
## placed: what a section holds, which day 13's swap spends when it puts its roadblock across the
## section (`EventsAhead.swap_in_a_section()`).
func placed_within(area: Rect2) -> Array[EventPlan]:
	var found: Array[EventPlan] = []
	for plan in placed_and_unspent():
		if area.has_point(plan.placed_at()):
			found.append(plan)
	return found
