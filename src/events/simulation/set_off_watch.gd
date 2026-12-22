class_name SetOffWatch
extends RefCounted
## **The places that set a row off** (`EventDef.is_set_off_by_a_place()`): the masked man on the
## escape's stairs, and the escape city's explosions. *(minty-dolphin #852: "Stair guard could as
## well be placed when it should appear instead of when entering"; "The stair guard can become a
## charger that is triggered by a location if necessary"; "Anyway a badge shouldn't disappear
## before the entity is visible".)* A plan of such
## a row is not in the world until she comes within its row's `sets_off_within()` of where it
## starts; then its warning goes up first (`WarningBoard.warn_first()`), its screen-edge badge
## pointing at that place, and once the warning has run the plan comes into the world there
## (`EventStreaming.set_off()`), with its telegraph spent — the masked man running his line, an
## explosion going off — keeping the badge until she can see it.
##
## **Walking into the place sets it off at once** (`EventDef.as_set_off_at_once()`) where the
## row's set-off distance alone is the warning it owes (`EventDef.may_be_set_off_at_once()`): the
## warning goes up and the thing comes on the same tick, so it comes exactly as near as its set-off
## distance. **Inside the place already when it may come**, a fresh one after the last has run, or
## arriving inside through a door, and for a thing that comes all at once however she came in
## (`EventDef.comes_all_at_once()`: an explosion, whose badge is the whole of its notice), the
## badge is up alone for the row's own `warned_for()` first, so it never comes at her with no
## warning at all. It comes only where everything it puts on the screen at its place, what it
## leaves there included (the explosion's crater), is out of her sight, since nothing appears in
## her view; until then it waits.
##
## **A plan may be sent by a step instead** (`EventPlan.comes_whenever_she_steps_on_it()`): each time
## she walks onto the ground it names, a fresh one sets off at once from its start, and the last one, if
## it is still running out of her sight, is let go (`EventStreaming.let_go_of_the_last()`). The masked man
## comes so: the ground is the door she takes to the middle of his stairs, so he sets off from the top
## of them as the door closes behind her, he is at the same place each time she comes out of it, and
## nobody waits him out by going back through it. Being put on that ground by the door from the
## other side is not a step onto it.
##
## **The badge of a thing that comes all at once never comes down without it**: it goes up only
## where her running for the whole of the badge, and the camera's lead swinging round with her,
## cannot bring the place into her sight (`_reach_during_the_badge()`), so the place is still out
## of sight when the badge has run and it goes off. A thing that comes at her from its place is
## seen coming, and is held to the plain check.
##
## Handed the world the events stand in (`EventWorld`: where she can see), the streaming that brings
## a plan into the world and says whether it may come (`EventStreaming`), the board its warning goes
## up on (`WarningBoard`) and the walk's plans (`WalkEvents`).

var _world: EventWorld
var _streaming: EventStreaming
var _warnings: WarningBoard
var _walk: WalkEvents
## Where she stood on the tick before, `Vector2.INF` before the first: what tells walking into a
## place from being inside it already.
var _was := Vector2.INF
## The plans whose warning is up, so a second is not put up beside it.
var _warned: Dictionary[EventPlan, bool] = {}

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
## (`EventStreaming.may_set_off()`), with no warning of it up yet, and with her inside its place,
## is set off. Run every tick there is a player, before the warnings are run, so one set off at once
## comes on this tick.
func watch(here: Vector2) -> void:
	for plan in _walk.plans_set_off_by_a_place():
		if _warned.has(plan) \
				or not _streaming.may_set_off(plan):
			continue
		if plan.comes_whenever_she_steps_on_it():
			continue
		var start := plan.placed_at()
		var within := plan.sets_off_within()
		if here.distance_to(start) > within:
			continue
		_set_off(plan, here, _walked_in(start, within, here))
	_watch_her_step(here)
	_was = here

## Sends a fresh one of every plan whose ground she has just stepped onto, standing at `here`.
func _watch_her_step(here: Vector2) -> void:
	if not _walked_to(here):
		return
	for plan in _walk.plans_set_off_by_a_place():
		if not plan.comes_whenever_she_steps_on_it() or not plan.is_stepped_onto(_was, here) \
				or _warned.has(plan):
			continue
		_streaming.let_go_of_the_last(plan, here)
		if _streaming.may_set_off(plan):
			_set_off(plan, here, true)

## Whether her step from the tick before to `here` walked into the place within `within` of
## `start`: outside it on the tick before, and no further away than a tile, so a door that put her
## inside is not a walk.
func _walked_in(start: Vector2, within: float, here: Vector2) -> bool:
	return _walked_to(here) and _was.distance_to(start) > within

## Whether she walked to `here` since the tick before: no further than a tile, so a door's carry is not a
## walk.
func _walked_to(here: Vector2) -> bool:
	return _was != Vector2.INF and _was.distance_to(here) <= Tuning.TILE_SIZE

## Puts up the warning of `plan`, for her standing at `here`: no time alone where she walked in
## and its row may come at once, its row's own otherwise. Nothing goes up while the place it starts
## at is in her sight, nor, for a thing that comes all at once, while the badge's time could bring
## it there (`_reach_during_the_badge()`).
func _set_off(plan: EventPlan, here: Vector2, walked_in: bool) -> void:
	var at_once := walked_in and plan.row().may_be_set_off_at_once()
	var row := plan.row().as_set_off_at_once() if at_once else plan.row()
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
	warning.when_withdrawn(func() -> void: _warned.erase(plan))

## **How far the view can come toward a place while `row`'s badge is up alone**, in px, for a thing
## that comes all at once (`EventDef.comes_all_at_once()`): `PendingWarning.reach_during_the_badge()`.
## Zero for anything else.
static func _reach_during_the_badge(row: EventDef) -> float:
	if not row.comes_all_at_once():
		return 0.0
	return PendingWarning.reach_during_the_badge(row)

## Whether all of what `row` puts on the screen standing at `at`
## (`EventFootprints.footprint_of()`, what it leaves there included), grown by `margin` px, is out
## of her sight now, her standing at `her`.
func _out_of_sight(row: EventDef, at: Vector2, her: Vector2, margin: float) -> bool:
	var siting := SpawnSiting.over(null, _world.visible_view())
	var asked := siting.ask_in_sight(EventFootprints.footprint_of(row).grow(margin), null, her)
	return siting.allows(SpawnSiting.Rule.OUT_OF_SIGHT, asked, at)
