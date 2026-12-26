class_name SetOffWatch
extends RefCounted
## **The places that set a row off** (`EventDef.is_set_off_by_a_place()`): the masked man on the
## escape's stairs, and the escape city's explosions. *(minty-dolphin #852: "Stair guard could as
## well be placed when it should appear instead of when entering"; "The stair guard can become a
## charger that is triggered by a location if necessary"; "Anyway a badge shouldn't disappear
## before the entity is visible".)* A plan of such
## a row is not in the world until she comes within its row's `sets_off_within()` of where it
## starts, or further off for a thing that comes all at once (`_works_out_how_near()`); then its
## warning goes up first (`WarningBoard.warn_first()`), its screen-edge badge
## pointing at that place, and once the warning has run the plan comes into the world there
## (`EventStreaming.set_off()`), with its telegraph spent — the masked man running his line, an
## explosion going off — keeping the badge until she can see it.
##
## **Its badge is up alone for the row's own `warned_for()` first**, however she came into the place, so it
## never comes at her with no warning at all. It comes only where everything it puts on the screen at its
## place, what it leaves there included (the explosion's crater), is out of her sight, since nothing
## appears in her view; until then it waits.
##
## **A plan may be sent by a step instead** (`EventPlan.comes_whenever_she_steps_on_it()`), the masked
## man's: each time she walks onto the ground it names, a fresh one is warned of on that tick and sets off
## from its start when his badge has run, and the last one, if it is still running out of her sight, is let go
## (`EventStreaming.let_go_of_the_last()`). The ground is the door she takes to the middle of his
## stairs, so he sets off from the top of them while the door's picture is black, he is at the same place
## each time she comes out of it, and nobody waits him out by going back through it. Being put on that
## ground by the door from the other side is not a step onto it.
##
## **The badge of a thing that comes all at once never comes down without it**: it goes up only
## where her running for the whole of the badge, and the camera's lead swinging round with her,
## cannot bring the place into her sight (`_reach_during_the_badge()`), so the place is still out
## of sight when the badge has run and it goes off. A thing that comes at her from its place is
## seen coming, and is held to the plain check.
##
## **What leaves a hole in the road goes off under nobody's wheels** (the escape city's explosion): it waits while a car that
## drives has yet to come over the place, or stands there (`_is_driven_over()`), and from its badge on the hole counts as
## there (`EventStreaming.keep_the_ground_for()`), so no way is laid over it in that second.
##
## Handed the world the events stand in (`EventWorld`: where she can see), the streaming that brings
## a plan into the world and says whether it may come (`EventStreaming`), the board its warning goes
## up on (`WarningBoard`) and the walk's plans (`WalkEvents`).

var _world: EventWorld
var _streaming: EventStreaming
var _warnings: WarningBoard
var _walk: WalkEvents
## Where she stood on the tick before, `Vector2.INF` before the first: what tells a step onto a piece of
## ground from standing on it already.
var _was := Vector2.INF
## The plans whose warning is up, so a second is not put up beside it.
var _warned: Dictionary[EventPlan, bool] = {}
## How near she comes before a row is set off, each worked out once (`_how_near()`).
var _near: Dictionary[EventDef, float] = {}

func _init(world: EventWorld, streaming: EventStreaming, warnings: WarningBoard,
		walk: WalkEvents) -> void:
	_world = world
	_streaming = streaming
	_warnings = warnings
	_walk = walk

## Forgets every warning it had up and where she stood: a walk's start, when the board is cleared.
func clear() -> void:
	_warned.clear()
	_was = Vector2.INF

## One tick with her standing at `here`: every plan a place sets off that may come now
## (`EventStreaming.may_set_off()`), with no warning of it up yet, and with her inside its place or
## stepping onto its ground, is set off. Run every tick there is a player, before the warnings are run, so a badge's
## time runs from this tick.
func watch(here: Vector2) -> void:
	for plan in _walk.plans_set_off_by_a_place():
		if _warned.has(plan):
			continue
		if plan.comes_whenever_she_steps_on_it():
			if _walked_onto(plan, here):
				_streaming.let_go_of_the_last(plan, here)
				if _streaming.may_set_off(plan):
					_set_off(plan, here)
		elif _streaming.may_set_off(plan) \
				and here.distance_to(plan.placed_at()) <= _how_near(plan.row()) and not _is_driven_over(plan):
			_set_off(plan, here)
	_was = here

## **How near she comes to where `row` starts before it is set off**, in px: its row's own distance
## (`EventDef.sets_off_within()`), and for a thing that comes all at once never less than is out of her
## sight whichever way her view is led and stays out of it through the badge: `Tuning.OUT_OF_SIGHT`, how
## far the view can come meanwhile (`_reach_during_the_badge()`) and as far as the thing is drawn from
## where it stands. Nearer than that, walking straight at it would find it in reach of her view on
## every tick, and it would never go off ahead of her. The longest lead a run may ask for is in it, so
## it is the same at whichever reach a run is played.
static func _works_out_how_near(row: EventDef) -> float:
	if not row.comes_all_at_once():
		return row.sets_off_within()
	var drawn := EventFootprints.footprint_of(row)
	var reaches := drawn.position.abs().max(drawn.end.abs()).length()
	return maxf(row.sets_off_within(), Tuning.OUT_OF_SIGHT + _reach_during_the_badge(row) + reaches)

## `_works_out_how_near()` of `row`, kept: it is asked of every plan on every tick.
func _how_near(row: EventDef) -> float:
	if not _near.has(row):
		_near[row] = _works_out_how_near(row)
	return _near[row]

## Whether what `plan` leaves where it goes off would lie on the way of a car that drives, or under one.
func _is_driven_over(plan: EventPlan) -> bool:
	var left := plan.row().left_behind()
	if left == null or left.ground_shape() == null:
		return false
	var reach := left.ground_shape().reach()
	return _world.instances().any(func(instance: EventInstance) -> bool: return instance.drives_over(plan.placed_at(), reach))

## Whether her step from the tick before to `here` is one onto the ground that sends `plan`: no longer
## than a tile, so a door that put her there is not a walk.
func _walked_onto(plan: EventPlan, here: Vector2) -> bool:
	return _was != Vector2.INF and _was.distance_to(here) <= Tuning.TILE_SIZE \
			and plan.is_stepped_onto(_was, here)

## Puts up the warning of `plan` for her standing at `here`. Nothing goes up while the place it starts at is in her sight, nor, for a thing that comes all
## at once, while the badge's time could bring it there (`_reach_during_the_badge()`).
func _set_off(plan: EventPlan, here: Vector2) -> void:
	var row := plan.row()
	var start := plan.placed_at()
	# The board asks once as it puts the badge up, and again when the badge has run.
	var putting_up := [true]
	var where := func(her: Vector2) -> Vector2:
		var margin := _reach_during_the_badge(row) if putting_up[0] else 0.0
		putting_up[0] = false
		return start if _out_of_sight(row, start, her, margin) else Vector2.INF
	var arrive := func(_place: Vector2, _her: Vector2) -> bool:
		_warned.erase(plan)
		return _streaming.set_off(plan)
	var warning := _warnings.warn_first(row, here, where, arrive)
	if warning == null:
		return
	_warned[plan] = true
	_streaming.keep_the_ground_for(plan)
	warning.when_withdrawn(func() -> void:
			_warned.erase(plan)
			_streaming.give_back_the_ground_for(plan))

## **How far the view can come toward a place while `row`'s badge is up alone**, in px, for a thing
## that comes all at once (`EventDef.comes_all_at_once()`): `PendingWarning.reach_with_the_growth()`.
## Zero for anything else.
static func _reach_during_the_badge(row: EventDef) -> float:
	if not row.comes_all_at_once():
		return 0.0
	return PendingWarning.reach_with_the_growth(row)

## Whether all of what `row` puts on the screen standing at `at`
## (`EventFootprints.footprint_of()`, what it leaves there included), grown by `margin` px, is out
## of her sight now, her standing at `her`.
func _out_of_sight(row: EventDef, at: Vector2, her: Vector2, margin: float) -> bool:
	var siting := SpawnSiting.over(null, _world.visible_view())
	var asked := siting.ask_in_sight(EventFootprints.arriving_footprint_of(row).grow(margin), null, her)
	return siting.allows(SpawnSiting.Rule.OUT_OF_SIGHT, asked, at)
