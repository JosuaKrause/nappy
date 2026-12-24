class_name ContactPoint
extends Node2D
## A place in the city where touching completes a step of the resistance subquest.
##
## Deliberately quiet: no quest marker of its own. A pickup is a chalk mark on the ground,
## found by walking past it, which is the only way anything in this game is found. A
## perform's contact draws nothing of its own, whether it rides on the `EventInstance` its task
## is built around or stands on a bare point — day 9's district door, day 11's mast foot, day
## 12's swing, the last night's station door. The destination is the item itself, which the
## world already draws and the red arrow ends on (`ResistanceDirector.red_arrow_target()`), so a
## chalk mark there would name the wrong thing *(snowy-kestrel, the player: "red arrow tasks show
## a chalk mark at their destination")*. And a rider must look exactly like the ordinary version
## of the same row, or "several candidates to test before finding the correct one" is not
## actually true.

signal completed(step: int)

## How close the player must be for a touch to complete the step.
const REACH := 36.0

## The `decoration` atlas group the two pictures below are regions of — `_enter_tree()`/
## `_exit_tree()` acquire and release it, the same pairing `ClosureMarker` uses for its own
## `street_kit` group, rather than trusting `City`'s own hold on it: a `ContactPoint` built by a
## test with no `City` around it (`tests/test_resistance_steps.gd`'s bare pickups and rides) still
## needs a region to draw, and `AtlasLibrary` reference-counts, so acquiring a group already
## resident from boot (`main.RESIDENT_GROUPS`) still costs one page load for the whole process.
## The library is the city's, handed by the director (`atlas`); a contact nobody handed one makes
## its own.
const ATLAS_GROUP := &"decoration"
## The two prepared pictures a pickup draws from (`docs/GRAPHICS.md`): a paper boat, and the same boat
## with the line she adds under it.
const MARK := &"props/chalk_mark"
const MARK_TOUCHED := &"props/chalk_mark_touched"

var step: ResistanceSteps.Step
var _is_done := false
## How close she must be for this contact's touch to complete: `REACH` for a bare point with no
## size of its own (a chalk mark), `Building.door_reach()` for a door on a facade (day 8's,
## the last night's), the mast's body reach on day 11 — and, for a chalk mark, how far out its
## guard's band is worked from (`ResistanceDirector._maybe_set_a_trap()`; the roadblock's guard is
## worked from its body's own reach instead).
var reach := REACH
## Non-zero for a touch that is an area on the ground rather than a circle: the semi-axes of an
## ellipse centred on this contact, which her body has to overlap — day 12's swing, whose base it
## is (`Playground.swing_reach()`).
var touch_ellipse := Vector2.ZERO
## True for a task completed by doing something rather than by being near a place — day 9's
## crossing, which `ResistanceDirector` completes (`complete_now()`) the moment she is through the
## named district door. No distance completes it, however near she stands.
var by_crossing := false

## The player whose touch completes it, handed in by its director (`use_player()`).
var _player: Stroller
var _pulse := 0.0
## Set only for a perform step: the instance this contact rides on. The contact stands on it —
## where the task is, and where the red arrow ends — and follows it.
var _rider: EventInstance
var _rider_offset := Vector2.ZERO
## The baked atlas pages this contact draws from (`AtlasLibrary`), handed by its director before
## it is added; a contact nobody handed one makes its own when it first enters the tree.
var _atlas: AtlasLibrary = null
## What the mark is laid through (`SceneryDrawer`), handed by its director before it is added; a
## contact nobody handed one makes its own when it first enters the tree.
var _drawer: SceneryDrawer = null

## Hands this the atlas library its pictures are read from, once, before it enters the tree.
func use_atlas(library: AtlasLibrary) -> void:
	_atlas = library

## Hands this what its mark is laid through, before it enters the tree.
func draw_through(drawer: SceneryDrawer) -> void:
	_drawer = drawer

func _enter_tree() -> void:
	if _atlas == null:
		_atlas = AtlasLibrary.new()
	if _drawer == null:
		_drawer = SceneryDrawer.new()
	_atlas.acquire(ATLAS_GROUP)

func _exit_tree() -> void:
	_atlas.release(ATLAS_GROUP)

## A pickup: a bare chalk mark at a fixed point.
func setup(which: ResistanceSteps.Step, at: Vector2) -> void:
	step = which
	position = at

## A perform: the contact follows `instance`, standing `offset` from it — zero for every task, so
## it stands on the thing itself.
func ride(which: ResistanceSteps.Step, instance: EventInstance, offset: Vector2) -> void:
	step = which
	_rider = instance
	_rider_offset = offset
	position = instance.global_position + offset

## Whether the task this point marks is done.
func is_finished() -> bool:
	return _is_done

## The task this point marks.
func task_step() -> ResistanceSteps.Step:
	return step

## How near to the point she has to come to complete it.
func touch_reach() -> float:
	return reach

## Has this point completed by crossing its line rather than touching it.
func complete_by_crossing() -> void:
	by_crossing = true

## Has this point completed within `within` of it.
func complete_within(within: float) -> void:
	reach = within

## Has this point completed by her body overlapping the ground ellipse of semi-axes `semi`.
func complete_on_ellipse(semi: Vector2) -> void:
	touch_ellipse = semi

## Whether the thing this rides on is still there to be touched.
func rider_alive() -> bool:
	return not _rider or (is_instance_valid(_rider) and not _rider.is_gone())

## Hands the contact the player whose touch completes it.
func use_player(player: Stroller) -> void:
	_player = player

func _physics_process(delta: float) -> void:
	if _is_done:
		return
	_pulse += delta
	if _rider:
		if not rider_alive():
			return
		global_position = _rider.global_position + _rider_offset
	# Out of the `player` group she is stood aside for the title screen (`Stroller.stand_aside()`),
	# and the city this contact stands in plays on behind it: nobody is playing, so nothing is
	# touched.
	if not _player or not is_instance_valid(_player) or not _player.is_in_group("player"):
		return
	if would_complete_at(_player.global_position):
		_complete()
	queue_redraw()

## Whether her standing at `her` completes this contact — the one question `_physics_process()`
## asks, pure:
##
## - **a crossing** (`by_crossing`, day 9) never completes on where she stands;
## - **day 6's note** (`ResistanceSteps.Step.completes_at_inner_radius`) completes inside the man's
##   own core (`EventInstance.core_reaches()`, 45px) — M205: "the moment the player touches the
##   inner circle it counts as delivered";
## - **a rider with a body** (the van, a roadblock) completes from any side of it
##   (`touches_the_body()`);
## - **an area on the ground** (`touch_ellipse`, the swing's base) completes the moment her body
##   overlaps it (`overlaps_the_ellipse()`);
## - anything else within `reach` of this contact.
func would_complete_at(her: Vector2) -> bool:
	if by_crossing:
		return false
	if _rider and step and step.completes_at_inner_radius:
		return _rider.core_reaches(her)
	if _rider and has_a_body(_rider):
		return touches_the_body(_rider, her, REACH)
	if touch_ellipse != Vector2.ZERO:
		return overlaps_the_ellipse(global_position, touch_ellipse, her)
	return global_position.distance_to(her) <= reach

## Completes a task that is done by an action rather than a place (`by_crossing`) — the director's
## call the moment she has crossed. Nothing once it is done.
func complete_now() -> void:
	if not _is_done:
		_complete()

## Whether her body — a disc of `Tuning.PLAYER_BODY_RADIUS` round `her` — overlaps the ground ellipse
## round `centre` with semi-axes `semi`: her centre inside it, or within her body of its outline,
## measured against `ELLIPSE_SAMPLES` points of the outline.
static func overlaps_the_ellipse(centre: Vector2, semi: Vector2, her: Vector2) -> bool:
	var local := her - centre
	if semi.x <= 0.0 or semi.y <= 0.0:
		return false
	if (local.x * local.x) / (semi.x * semi.x) + (local.y * local.y) / (semi.y * semi.y) <= 1.0:
		return true
	for i in ELLIPSE_SAMPLES:
		var angle := TAU * float(i) / float(ELLIPSE_SAMPLES)
		if local.distance_to(Vector2(cos(angle) * semi.x, sin(angle) * semi.y)) \
				<= Tuning.PLAYER_BODY_RADIUS:
			return true
	return false

## How finely `overlaps_the_ellipse()` walks the outline: 96 points round a 22px ellipse are under
## 1.5px apart, so the overlap it answers is the true one to within a pixel.
const ELLIPSE_SAMPLES := 96

## Whether `instance` has a solid body she is stopped by — the van, a roadblock — rather than being
## a figure she walks up to (the man shouting, the neighbor) or a bodiless scar.
static func has_a_body(instance: EventInstance) -> bool:
	return instance != null and instance.solid_reach() > 0.0

## How far from `instance`'s own centre a touch of its body counts: its furthest reach
## (`EventInstance.solid_reach()`) plus her own body (`Tuning.PLAYER_BODY_RADIUS`) plus `within`
## — 134px for a roadblock's band on a street running across (84 + 14 + 36) and 154px on one
## running up (104 + 14 + 36). A parked vehicle is not touched by it (`touches_the_body()`). One circle
## round the body's centre rather than a band round its outline, so it reaches past the body by at
## least `within` on every side, its ends included, and is the same circle an any-instance task
## already retargeted onto a look-alike from (`ResistanceDirector._touch_reach()`).
static func body_reach(instance: EventInstance, within := REACH) -> float:
	return instance.solid_reach() + Tuning.PLAYER_BODY_RADIUS + within

## **Touching a task's body from any side completes it** (feathery-marmot: *"the arrow correctly
## points to the van but touching the van doesn't solve the task"*): her centre within
## `body_reach()` of where the body stands (`EventInstance.body_position()`, which a roadblock's
## guard leaves behind when he sets off), wherever round it she is, rather than within `reach` of
## the one point beside it the day's RNG chose. **A parked vehicle is asked by the ground it is solid on**, `within` and
## her own body round it, since it is several times as long as it is wide and a circle round its length would complete
## the task from the far side of the road. Pressed against the body she is at most its
## furthest reach plus her own body from its centre, `within` inside the circle, so she completes
## before she can touch it on every side.
static func touches_the_body(instance: EventInstance, at: Vector2, within := REACH) -> bool:
	return instance.is_solid_within(at, Tuning.PLAYER_BODY_RADIUS + within)

func _complete() -> void:
	_is_done = true
	completed.emit(step.index)
	queue_redraw()

# ------------------------------------------------------------------ drawing ---

func _draw() -> void:
	if not draws_a_mark():
		return
	_draw_chalk()

## Whether this contact draws a chalk picture at all — `_draw()`'s one question, pure, so a test can
## ask it without a picture to read (a headless draw pass makes no pixels). Only a pickup is a chalk
## mark. A perform's contact is invisible, untouched or done: a rider has to look exactly like the
## ordinary row it rides on, or approaching it would already answer "is this the one", and a bare
## point's destination is the item the world draws there.
func draws_a_mark() -> bool:
	return step != null and step.is_pickup

## The chalk mark itself — `chalk_mark.svg` untouched, `chalk_mark_touched.svg` once the task is
## done, drawn from the `decoration` atlas group exactly as prepared, centre-anchored on this
## node's own position. "A picture is an asset, never code": the mark is a prepared picture, and
## the two pictures carry the paper boat at the 32×32 scale, the touched one with her line under it,
## so its size and its reading on the alley's ground come from the art.
##
## **An untouched mark's strength rises and falls between half and full, and a touched one stands at
## full strength**, whatever it had at the moment of the touch: her line is the confirmation, and it
## has to answer "how do I know I stepped on the chalk" (PLAYTEST-50) every time.
func _draw_chalk() -> void:
	var picture := MARK_TOUCHED if _is_done else MARK
	var texture := _atlas.region(picture)
	if not texture:
		return
	var strength := 1.0 if _is_done else 0.75 + 0.25 * sin(_pulse * 2.0)
	_drawer.draw(self, texture, Rect2(-texture.get_size() * 0.5, texture.get_size()), Rect2(),
			Color(1.0, 1.0, 1.0, strength))
