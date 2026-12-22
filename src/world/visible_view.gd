class_name VisibleView
extends RefCounted
## What the player can actually see: the camera's view of the world, less whatever the on-screen
## controls cover. *(feathery-lynx, inbox #581, the player: "when counting the 80% visibility for
## seen remove the area at the bottom left and right up to the top of the joystick circle and
## horizontal extent of the speed button -- use that everywhere where visibility is concerned -- for
## the other mode those rectangles *do* count"; asked whether the rest of the game follows: "yes,
## everything should follow this (and treat it depending on the input mode)".)*
##
## **The one answer to "can she see it"**, for everything that asks: the screen-edge badge, which is
## up for a thing until she can see it (`DangerEdge`); the fire's
## sighting, which summons the engine (`EventSpawner.summon_what_has_been_sighted()`); a chalk mark
## counting as noticed, and day 13's task guard warning in place only with all of his warning in
## sight, the resistance's "has she seen this" (`ResistanceDirector`, handed this view by `main`);
## the poster crews' pasting (`PosterWalls._work_the_crews()`); the
## page's counter (`EncounterWatch`, the pelican's `pelican-seen`); and a charger already in the
## world, who warns only with all of his warning in sight, and a vehicle, which stops for her only
## with itself and every man it lets out in sight (`sees_all()`,
## `EventInstance._would_stand_in_her_view()`), so a hand raised under the Run disc is never his
## warning. **What is drawn and loaded is not
## asked here**: the streaming of the ground, the scenery and the day's events keeps the whole view,
## since the corners are drawn under the controls rather than left undrawn.
##
## The covered corners exist only in joystick mode. Each focus carries either a steering ring
## or an equally sized Run disc, so the steering side the title chose does not change the covered
## footprint.
## Each rectangle runs from its screen edge to the disc's far edge, and from its top downward.
## In tap mode the whole view counts. A thing under a covered corner keeps its badge.
##
## **Placing a thing is not a "has she seen it" question.** A thing arriving from off screen is placed
## wholly outside the camera's whole view, corners included (`SpawnSiting.seen_from()` asks
## `clear_of_sight()` of this view with no corners laid on it) *(amendment 6 of M226, the player: "I
## don't want any pop in")*: a thing placed under a corner would still be drawn there. The same goes
## for whatever the resistance places or takes away, which asks the siting, and for a
## pursuer sent at her, whose start asks `SpawnSiting.on_the_view()`: a point anywhere in this view's
## whole rect, corners included *(olive-hedgehog, inbox #598: "off screen is not the same as visible
## -- the corners get removed for visible not for off screen")*.
##
## The corners are handed in as a `ScreenCover` (rectangles in the controls' 1280x720 design box,
## which `TouchControls` makes from its own constants) and scaled onto the view, so moving a ring or
## a button moves what it covers and this class names no UI class or group.
##
## **The view is the world the camera shows**, `Tuning.VIEW_HALF_EXTENT` either side of where the
## camera looked from on the tick (`ViewFocus`, which carries her look-ahead and the
## camera's smoothing; the drawn camera stands off it by `margin_after()` of the camera's travel), and its corners are the design box's own whether or not a portrait touch
## window presents the game rotated: `main._apply_orientation()` turns the world through the camera
## and every layer of screen furniture through the same quarter turn, so the controls stay over the
## same corner of the world the camera shows and the world box is the same 640x360 either way. That
## is the rotation `DangerEdge`'s own screen test used to undo point by point
## (`ScreenOrientation.to_design_space()`); a world box needs no undoing.
##
## Two ways to ask. `visible_share()` is the one-off question. A caller asking about many things in
## one frame keeps an instance, sets it once a frame — `look_from()` the camera's centre (given the
## controls' `ScreenCover` handed in by `use_cover()`), or `look()` from a view a rig chose — which
## lays the two corners onto the view there and then, and asks
## `sees()`, `share_of()` or `clear_of_sight()` for each thing, so the corners are worked out once a
## frame rather than once a thing. `EventManager` keeps the day's one instance, set at the top of its
## physics frame (`EventManager.visible_view()`).

## The world the camera shows, as `look()` was last told. Empty until it has been told, and then
## nothing is in sight.
var _view := Rect2()
## How far the drawn camera can stand past `_view` on each side, in world px, as `look()` was last
## told: what `placement_view()` grows it by.
var _margin := 0.0
## Whether the joystick scheme's controls cover the view's bottom corners, as `look()` was last told.
var _joystick := false
## The two covered corners laid onto the view, while `_joystick` holds.
var _left := Rect2()
var _right := Rect2()
## What the on-screen controls cover and whether their scheme is in force, **handed in** by whoever
## owns the controls (`use_cover()`, by `EventManager.use_controls()` from `main`) for
## `look_from()` to read the scheme from each frame. `null` where nothing built them (a rig, a test), which is the tap scheme's
## whole view.
var _controls: ScreenCover = null

## **Hands in what the on-screen controls cover**, for `look_from()` to read the scheme from each
## frame; null for none, the tap scheme's whole view.
func use_cover(covering: ScreenCover) -> void:
	_controls = covering

## The world the camera shows, as `look()` was last told: empty until it has been told.
func camera_view() -> Rect2:
	return _view

## **The view a thing is placed out of sight of, or asked to be on the view of**: the camera's view
## grown by the most the drawn camera can stand from the place the view was told it looks from. The
## decisions read the camera's place on the tick (`look_from()`, `ViewFocus`) and the picture draws
## the camera on the line through the last two ticks' places, up to about 1.45 ticks of its travel
## past the earlier one, so the drawn view reaches past `camera_view()` by a margin that follows how
## fast the camera is travelling (`margin_after()`), and a thing placed just outside the tick's view
## would show at the edge of the drawn one. A view a rig chose (`look()`, `around()`) is the
## picture's own and carries no margin. Empty where it has
## not been looked through, since growing nothing would make an area.
func placement_view() -> Rect2:
	return _view.grow(_margin) if _view.has_area() else _view

## What the on-screen controls cover and whether their scheme is in force, as handed in
## (`use_cover()`); `null` where nothing built them.
func screen_cover() -> ScreenCover:
	return _controls

## A view of `Tuning.VIEW_HALF_EXTENT` either side of `centre`, covered by `covering` — what a rig
## with no camera stands in for the camera's view with. A `covering` that is null or not in force is
## the tap scheme's whole view; the argument is required so that a forgotten one cannot mean it.
static func around(centre: Vector2, covering: ScreenCover) -> VisibleView:
	var made := VisibleView.new()
	made.look(Rect2(centre - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0), covering)
	return made

## Sets the view and the corners for this frame, and lays the covered corners onto it: `covering` is
## what the controls cover, which counts only while their scheme is in force (`ScreenCover.is_in_force()`);
## `null` or a cover not in force is the whole view (tap). `margin` is how far the drawn camera can stand
## past the view (`placement_view()`).
func look(at_view: Rect2, covering: ScreenCover, margin := 0.0) -> void:
	_view = at_view
	_margin = margin
	_joystick = covering != null and covering.is_in_force()
	if _joystick:
		var scale := _view.size / covering.design_box()
		_left = _onto(covering.left_corner(), _view, scale)
		_right = _onto(covering.right_corner(), _view, scale)

## Sets this tick's view from the point the camera looked from on the tick, `centre` (what a
## `ViewFocus` answers), with the margin `margin` the drawn camera can stand off it
## (`ViewFocus.margin()`): `Tuning.VIEW_HALF_EXTENT` about it,
## and the corners from the controls handed in `use_cover()`, while their scheme is in force.
func look_from(centre: Vector2, margin := 0.0) -> void:
	look(Rect2(centre - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0), _controls, margin)

## **How far the drawn camera can stand from the place a tick's decisions read**, per side, in world
## px, for a camera that travelled `travel` px on its last tick. Measured with every drawn frame
## sampled (`tests/test_camera_view_gap.gd`): the drawn camera sits on the line through the last two
## tick places, up to about `TRAVEL_FACTOR` ticks of travel past the earlier one, which a decision
## made before the next tick reads. A camera that speeds up travels further on the next tick than on the
## last, so `growth` (how much further the last tick went than the one before), `GROWTH_WEIGHT` times
## over, is added to the travel the factor is taken of. `TRAVEL_FACTOR` carries that lead with room over
## the worst measured walk, and `MARGIN_FLOOR` what a standing camera still shifts by.
static func margin_after(travel: float, growth := 0.0) -> float:
	return (travel + maxf(growth, 0.0) * GROWTH_WEIGHT) * TRAVEL_FACTOR + MARGIN_FLOOR

const TRAVEL_FACTOR := 1.5
## How many times the growth in travel counts: an ease speeds up as a square of its time, so the
## travel of its next tick is the last tick's and twice the growth beyond it, not the growth once.
const GROWTH_WEIGHT := 2.0
## What a camera at rest can still move by on its next tick, which no earlier travel foretells: the
## look-ahead's first step toward its lead (`Stroller.CAMERA_LOOK_AHEAD` at `Stroller.CAMERA_LOOK_AHEAD_EASE`
## a second on a 30 Hz tick, 4.6 px) on her first step after `Stroller.reset_at()` put her down
## standing, and when it comes back onto her after an ease.
const MARGIN_FLOOR := 5.0

## `visible_share()` for `rect` against what `look()` was last told.
func share_of(rect: Rect2) -> float:
	return _share(rect, _view, _joystick, _left, _right)

## Whether a world point is in sight: inside the view, and not under a covered corner.
func sees(point: Vector2) -> bool:
	if not _view.has_point(point):
		return false
	if not _joystick:
		return true
	return not (_left.has_point(point) or _right.has_point(point))

## Whether any of `rect` (world space) is in sight.
func sees_any(rect: Rect2) -> bool:
	return share_of(rect) > 0.0

## Whether all of `rect` (world space) is in sight: inside the view, and in the joystick scheme
## meeting neither covered corner. What a warning she has to see is held to: a waiting charger's
## raised hand, and the men a vehicle lets out (`EventInstance._would_stand_in_her_view()`).
func sees_all(rect: Rect2) -> bool:
	if not _view.encloses(rect):
		return false
	return not _joystick or not (rect.intersects(_left) or rect.intersects(_right))

## **Just out of sight**: the least distance along `direction` (unit) from `from` at which a thing
## whose drawn box is `box` — relative to its feet — is wholly out of sight, never less than
## `at_least`. A covered corner counts as out of sight, so in the joystick scheme a way that crosses
## one ends at its edge rather than at the view's; asked of a view with no corners (what placement
## asks, `SpawnSiting.seen_from()`), it is the edge of the camera's whole view.
##
## The view's own edge first, worked out per side; then, in the joystick scheme, the nearer
## distances are walked in `SIGHT_STEP` steps from `at_least`, for the one place a corner can make
## nearer than the view's edge (which is why placement asks a view with no corners). A thing with no
## box is a point.
func clear_of_sight(from: Vector2, direction: Vector2, box: Rect2, at_least := 0.0) -> float:
	var out := _leaves_the_view(from, direction, box, at_least)
	if not _joystick or out <= at_least:
		return out
	var d := at_least
	while d < out:
		if not sees_any(_box_at(from + direction * d, box)):
			return minf(d + CLEAR_MARGIN, out)
		d += SIGHT_STEP
	return out

## How finely `clear_of_sight()` walks a way that may cross a covered corner, in world px.
const SIGHT_STEP := 2.0

## The least distance at least `at_least` along `direction` at which `box`, carried from `from`,
## is wholly outside the view — the nearest of the sides the way leaves through.
func _leaves_the_view(from: Vector2, direction: Vector2, box: Rect2, at_least: float) -> float:
	var shape := box if box.has_area() else Rect2(Vector2.ZERO, Vector2.ZERO)
	var best := INF
	# Past the right side once its left edge is, past the left once its right edge is; the same down
	# and up.
	if direction.x > 0.0:
		best = minf(best, (_view.end.x - shape.position.x - from.x) / direction.x)
	elif direction.x < 0.0:
		best = minf(best, (_view.position.x - shape.end.x - from.x) / direction.x)
	if direction.y > 0.0:
		best = minf(best, (_view.end.y - shape.position.y - from.y) / direction.y)
	elif direction.y < 0.0:
		best = minf(best, (_view.position.y - shape.end.y - from.y) / direction.y)
	return maxf(best + CLEAR_MARGIN, at_least)

## How far past the edge "wholly out of sight" is, in world px: one, so a box whose edge would sit
## exactly on the view's edge is not shown by a rounding.
const CLEAR_MARGIN := 1.0

## **How far a thing goes along `way` (unit) from `from` before any of its `box` is in the view**, its box
## relative to its feet: 0 where some of it is already, `INF` where its way passes the view by. Asked of a
## view with no corners (what placement asks, `SpawnSiting.seen_from()`): a covered corner counts as view here.
func comes_into_view_after(from: Vector2, way: Vector2, box: Rect2) -> float:
	var low := _view.position - box.end
	var high := _view.end - box.position
	var enters := 0.0
	var leaves := INF
	for axis: int in [Vector2.AXIS_X, Vector2.AXIS_Y]:
		if is_zero_approx(way[axis]):
			if from[axis] <= low[axis] or from[axis] >= high[axis]:
				return INF
			continue
		var to_low := (low[axis] - from[axis]) / way[axis]
		var to_high := (high[axis] - from[axis]) / way[axis]
		enters = maxf(enters, minf(to_low, to_high))
		leaves = minf(leaves, maxf(to_low, to_high))
	return enters if enters < leaves else INF

static func _box_at(feet: Vector2, box: Rect2) -> Rect2:
	if not box.has_area():
		return Rect2(feet - Vector2.ONE * 0.5, Vector2.ONE)
	return Rect2(feet + box.position, box.size)

## The share, 0 to 1, of `rect` (world space) the player can see in the view (the world the
## camera shows), leaving out the corners `covering` says are covered (`null` for the whole
## view, the tap scheme, as is a cover not in force). 0 for a rectangle with no area. The two
## corners never overlap each other, so what they cover of `rect` is a plain sum. Allocates
## nothing, so a caller may ask it for every live thing every frame.
static func visible_share(rect: Rect2, in_view: Rect2, covering: ScreenCover) -> float:
	if covering == null or not covering.is_in_force():
		return _share(rect, in_view, false, Rect2(), Rect2())
	var scale := in_view.size / covering.design_box()
	return _share(rect, in_view, true, _onto(covering.left_corner(), in_view, scale),
			_onto(covering.right_corner(), in_view, scale))

static func _share(rect: Rect2, in_view: Rect2, covered: bool, left: Rect2, right: Rect2) -> float:
	var area := rect.get_area()
	if area <= 0.0:
		return 0.0
	var inside := rect.intersection(in_view).get_area()
	if covered and inside > 0.0:
		inside -= rect.intersection(left).get_area()
		inside -= rect.intersection(right).get_area()
	return maxf(0.0, inside) / area

## A design-box rectangle laid onto the view, `scale` being the view's size over the design
## box's.
static func _onto(design: Rect2, onto: Rect2, scale: Vector2) -> Rect2:
	return Rect2(onto.position + design.position * scale, design.size * scale)
