class_name SharedGroundRule
extends StreetRule
## **No row is put down on ground that something standing already takes**: a candidate whose body
## stands (`EventPlan.body_at()`) within `EventScheduler.EVENT_SPACING_ANY` (two tiles) of anything
## the day stands is refused, and a row that walks where it sets out inside what stands (below).
##
## **It is the reading of that spacing over what stands besides the placed rows**: the day's seals
## and the region wall's bodies, planned before the first row is drawn, which are the plans of the
## list it is judged among (`around`) that the walk has not placed (`placed`). The placed rows are
## the room's (`StreetInvalidation.room_around()`), which holds the same distance between two of them
## and spaces a walker by its whole route, so it refuses whatever this rule would among them, and
## this one does not ask them again. A soft seal's street is not held, its carriageway still
## walkable, so a draw does reach the sidewalks its two bodies stand on.
##
## **The row gives way, never what stands**: a seal closes a way off the routes, which is a route
## decision, and the row has the rest of its location, its unit's other locations and, at worst,
## one marble less. It is one question for every row, whatever either of the two is.
##
## **A row that walks is a person setting out, and is refused only where a person could not stand**:
## inside what stands, within its body's reach and her own radius (`EventPlan.blocking_radius()` and
## `Tuning.PLAYER_BODY_RADIUS`, where a body stops her), never past the spacing. A walker beside a
## body is a passer-by beside it, as the crowd's are, and its route stops at the tile before a body in
## its way (`PlanBuilder`), so a walk up to a seal ends beside it by design; only a start inside one
## would draw the walker in it.
##
## **What stands is read once a walk, not once a candidate** (`StreetRule.reads_among()`): every
## caller makes `around` as `placed` with what stands after it, and what stands is the same plans
## for every list a walk announces, a few hundred bodies on a day and most of the list, about 600,
## in the escape. That is dawn planning over hundreds of standing bodies, not the few dozen live
## events the game scans each physics frame, so a lookup over rectangles is right here and is not the
## spatial hash the events skill rules out. So the boxes of what stands, each grown by the spacing,
## are kept by the cells of a grid (`RectBuckets`) and made again only where a plan of the tail is
## another or has moved (`EventPlan.line_version()`), and a candidate asks only the plans whose
## grown box shares a cell with where it stands. A list that is not the announced one is read
## where it stands. Model: no node.

## Slack on the spacing a box is grown by, in px, so a rounding of a distance never leaves out a
## plan the exact question would have counted.
const _SLACK := 0.5

## What stands in the lists announced, as last read, with the version each plan was read at; the
## ones of them placed, and the cells of their boxes grown by the spacing (null until read).
var _tail: Array[EventPlan] = []
var _versions := PackedInt64Array()
var _kept: Array[EventPlan] = []
var _cells: RectBuckets = null
## The placed list the announced list's tail was checked beside, and whether it has been since the
## list was announced.
var _placed_of: Array[EventPlan] = []
var _placed_size := -1
var _checked := false

## Overrides StreetRule._read_afresh.
func _read_afresh() -> void:
	_placed_of = []
	_checked = false

## Overrides StreetRule.allows.
func allows(candidate: EventPlan, _tile: Vector2i,
		placed: Array[EventPlan], around: Array[EventPlan]) -> bool:
	var at := candidate.body_at()
	var walks := not candidate.stands_still()
	var is_a_vehicle := candidate.is_a_parked_vehicle()
	for plan in _standing_near(at, candidate.shut_ground().box(Tuning.PLAYER_BODY_RADIUS) if is_a_vehicle
			else Rect2(at, Vector2.ZERO), placed, around):
		if plan == candidate:
			continue
		# A vehicle is longer than the spacing either way, so its ends are asked as well as its middle.
		if plan.is_a_parked_vehicle() and plan.keeps_her_off(at) \
				or is_a_vehicle and candidate.keeps_her_off(plan.body_at()):
			return false
		var limit := EventScheduler.EVENT_SPACING_ANY
		if walks:
			if plan.distance_from(at) < limit and plan.keeps_her_off(at):
				return false
			continue
		if plan.distance_from(at) < limit:
			return false
	return true

## **What stands in `around` besides `placed` and may stand within the spacing of `at`, or on the ground
## `from` a vehicle takes**: every
## plan that does and some that do not, which `allows()` asks the exact distance of. Off the cells
## kept where `around` is the announced list (`StreetRule.is_announced()`), the tail checked against
## them once a list; else every plan of the tail, read where it stands.
func _standing_near(at: Vector2, from: Rect2, placed: Array[EventPlan],
		around: Array[EventPlan]) -> Array[EventPlan]:
	if not is_announced(around):
		return _besides(placed, around)
	if not _checked or not is_same(placed, _placed_of) or placed.size() != _placed_size:
		_keep(_besides(placed, around))
		_placed_of = placed
		_placed_size = placed.size()
		_checked = true
	var found: Array[EventPlan] = []
	for index in _cells.near(from.expand(at)):
		found.append(_kept[index])
	return found

## Keeps `tail` and the cells of its placed plans' grown boxes, unless they are kept already: the
## same plans in the same order, none moved since.
func _keep(tail: Array[EventPlan]) -> void:
	if _is_kept(tail):
		return
	_tail = tail
	_versions.resize(tail.size())
	_kept = []
	var grown: Array[Rect2] = []
	for i in tail.size():
		var plan := tail[i]
		_versions[i] = plan.line_version()
		if plan.is_placed():
			_kept.append(plan)
			var spaced := plan.bounds().grow(EventScheduler.EVENT_SPACING_ANY + _SLACK)
			grown.append(spaced.merge(plan.shut_ground().box(Tuning.PLAYER_BODY_RADIUS + _SLACK))
					if plan.is_a_parked_vehicle() else spaced)
	_cells = RectBuckets.new(grown)

## Whether `tail` is the tail kept, plan for plan, each at the version it was read at.
func _is_kept(tail: Array[EventPlan]) -> bool:
	if _cells == null or tail.size() != _tail.size():
		return false
	for i in tail.size():
		if not is_same(tail[i], _tail[i]) or tail[i].line_version() != _versions[i]:
			return false
	return true

## **The plans of `around` that `placed` does not hold**, in `around`'s order. Where `around` begins
## with `placed`, plan for plan, as every caller makes it, that is the rest of `around`, read without
## asking a plan; else each plan of `around` is looked up among `placed`.
static func _besides(placed: Array[EventPlan], around: Array[EventPlan]) -> Array[EventPlan]:
	var head := placed.size()
	var begins_with_placed := around.size() >= head
	if begins_with_placed:
		for i in head:
			if not is_same(around[i], placed[i]):
				begins_with_placed = false
				break
	var found: Array[EventPlan] = []
	if begins_with_placed:
		for i in range(head, around.size()):
			found.append(around[i])
		return found
	var held := {}
	for plan in placed:
		held[plan] = true
	for plan in around:
		if not held.has(plan):
			found.append(plan)
	return found
