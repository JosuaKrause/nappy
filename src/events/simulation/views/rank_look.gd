class_name RankLook
extends SpreadLook
## A row drawn as people across its ground, each a slice of his own: the protest's two ranks and
## the firefight's two gunmen.

## Overrides SpreadLook._draw_figure.
func _draw_figure(canvas: CanvasItem) -> void:
	match _look.picture():
		EventDef.Look.PROTEST:
			_draw_protest(canvas)
		EventDef.Look.FIREFIGHT:
			_draw_firefight(canvas)

## A rank of placards as wide as the ground it takes.
##
## The body follows the picture rather than the other way round: a protest that fills a square is
## the whole content of the event.
##
## Two ranks rather than one, offset, so it reads as a crowd with depth instead of a queue; the
## back rank is drawn first and higher up the screen. Nothing here grows with the field's swell —
## the caret over it already breathes with what it is emitting, and a crowd that visibly recruits
## would be a second cue saying the same thing.
##
## **Every body in the rank shares one pose.** They stand within a few tens of pixels of each
## other and the objective is blocks away, so the bearing from any one of them to it is the same
## bearing to within a sector; asking once for the whole rank is the same picture a per-body ask
## would draw, for a fortieth of the cost.
##
## **On the screen each protester is a slice of his own**, standing at his own feet
## (`_protest_feet()`), so the back rank sorts behind the front one and either sorts against her;
## slice `only` draws its own protester from `origin`, the first also the shadow. On any other
## canvas, or with `only` below zero, the whole rank is drawn.
func _draw_protest(canvas: CanvasItem, only := -1, origin := Vector2.ZERO) -> void:
	if only < 0 and _drawn_by_its_slices(canvas):
		return
	if only <= 0:
		_draw_body_shadow(canvas, origin)
	var pose := _protest_pose_now()
	var picture: String = pose[0]
	var mirror: bool = pose[1]
	var feet := _protest_feet(picture)
	for i in feet.size():
		if only < 0 or i == only:
			_drawer.stand(canvas, picture, origin + feet[i],
					Vector2.ZERO, mirror)

## The protest's picture this frame and whether it is mirrored.
func _protest_pose_now() -> Array:
	var picture := EventPictures.protester_texture(event.global_position, _protest_objective())
	var mirror := false
	# `EventPictures.PROTESTER` is `EventPictures.protester_texture()`'s own sentinel for "nothing
	# to point at" — a mark step or no step at all — which is exactly a stationary actor with no
	# target: the rank's own site facing picks its view instead, the same as `busker` or
	# `poster_crew`. Left as a sentinel check rather than a change to
	# `EventPictures.protester_texture()` itself, so `tests/test_protest.gd`'s own contract (a plain
	# pose is exactly `EventPictures.PROTESTER`) keeps holding: the eight `protester_point_*` poses
	# stay unmirrored, since each is its own authored direction rather than a member of the
	# mirrored five-view family.
	if picture == EventPictures.PROTESTER:
		var view := select_view(event.facing_now())
		var by_view := EventPictures.PROTESTER_BY_VIEW_B if gait_is_stepping() \
				else EventPictures.PROTESTER_BY_VIEW
		picture = by_view[view]
		mirror = is_mirrored()
	return [picture, mirror]

## Where each protester of the rank drawn in `picture` stands, in draw order: the back rank, 14px up
## the screen and a half step along, then the front rank, each a slice of the run across the
## screen (`DrawLayer.slice_feet()`), drawn across the screen whichever way the street runs.
## Spaced off the body rather than off the sprite, so the rank ends where the ground it takes ends:
## a crowd drawn at its own natural spacing overhangs its own body by most of a person, which is the
## lie `_draw_spread` exists to avoid in the other direction. Off the drawn pose's own width rather
## than the plain one's, because a pointing pose's placard arm doubles it, so the count of slices
## follows the pose (`_move_the_slices()`).
func _protest_feet(picture: String) -> PackedVector2Array:
	var half := _half_run()
	var across := maxi(2, roundi(half * 2.0 / (EventPictures.native_size(picture).x * 0.8)))
	var step := half * 2.0 / across
	var feet := DrawLayer.slice_feet(Vector2(-half + step * 0.5, -14.0),
			Vector2(half - step * 0.5, -14.0), across - 1)
	feet.append_array(DrawLayer.slice_feet(Vector2(-half, 0.0), Vector2(half, 0.0), across))
	return feet

## People behind cover, shooting at each other, and not a building on fire (`burning_building`'s
## flames): it is the one event in the catalogue whose content is that there are *people* doing
## this.
##
## The flashes are drawn rather than authored, because a muzzle flash is a light and not an object,
## and they are timed off the pulse envelope so they land on the beat the meter is already moving
## on. Between beats there is nothing but two shapes behind sandbags, which is the point: it is a
## thing to time a run past, and `can_be_timed()` already says so.
##
## **On the screen each half is a slice of its own** (`_slice_plan()`), standing at the middle of
## its share of the run, and slice `only` draws its own gunman from `origin`, the first also the
## shadow. **The gunmen and the shadow stand still and the flashes do not**, so a slice is redrawn
## only when the picture's key moves, and its flash is drawn on the slice's front
## (`draw_the_slice_front()`), redrawn on every frame the event is drawn (`_update_scenery()`):
## the player's guarantee that a sprite with only partial motion keeps its stationary pixels in a
## static drawing (sunny-lynx). On any other canvas, or with `only` below zero, both gunmen are
## drawn, each with its flash.
func _draw_firefight(canvas: CanvasItem, only := -1, origin := Vector2.ZERO) -> void:
	if only < 0 and _drawn_by_its_slices(canvas):
		return
	if only <= 0:
		_draw_body_shadow(canvas, origin)
	for index in 2:
		if only >= 0 and index != only:
			continue
		_drawer.stand(canvas, EventPictures.GUNMAN, _gunman_feet(index, origin), Vector2.ZERO,
				index == 1)
		if only < 0:
			_draw_muzzle_flash(canvas, index, origin)

## Where gunman `index` stands from `origin`: the first at the west end of the cover, the second,
## mirrored, at the east.
func _gunman_feet(index: int, origin: Vector2) -> Vector2:
	var side := -1.0 if index == 0 else 1.0
	return origin + Vector2(side * _half_run() * 0.62, 0.0)

## Gunman `index`'s muzzle flash, from `origin`, or nothing between its beats.
func _draw_muzzle_flash(canvas: CanvasItem, index: int, origin: Vector2) -> void:
	var side := -1.0 if index == 0 else 1.0
	# Sized off the current emission and jittered per side, so the two are never in step.
	var flare := _share_of_its_peak_now() * (0.6 + 0.4 * sin(event.age() * 17.0 + side * 2.1))
	if flare <= 0.25:
		return
	var muzzle := _gunman_feet(index, origin) + Vector2(side * 15.0, -12.0)
	canvas.draw_circle(muzzle, 3.0 + 4.0 * flare, MUZZLE_FLASH)
	canvas.draw_circle(muzzle, 1.5 + 2.0 * flare, Color.WHITE)

## A muzzle flash is a *light*, and it must not borrow the amber the danger vocabulary uses for its
## marks. Two things that mean different things must not share a constant, or a rebalance of one
## silently repaints the other.
const MUZZLE_FLASH := Color("e8b64a")

## Overrides SpreadLook._slice_plan.
func _slice_plan() -> PackedVector2Array:
	match _look.picture():
		EventDef.Look.PROTEST:
			return _protest_feet(_protest_pose_now()[0])
		EventDef.Look.FIREFIGHT:
			var half := _half_run()
			return DrawLayer.slice_feet(Vector2(-half, 0.0), Vector2(half, 0.0), 2)
	return PackedVector2Array()

## Overrides SpreadLook.draw_the_slice.
func draw_the_slice(canvas: CanvasItem, index: int) -> void:
	var origin := -_slice_feet[index]
	match _look.picture():
		EventDef.Look.PROTEST:
			_draw_protest(canvas, index, origin)
		EventDef.Look.FIREFIGHT:
			_draw_firefight(canvas, index, origin)

## A gunman's muzzle flash over him (`_draw_firefight()`).
##
## Overrides SpreadLook.draw_the_slice_front.
func draw_the_slice_front(canvas: CanvasItem, index: int) -> void:
	if _look.picture() == EventDef.Look.FIREFIGHT:
		_draw_muzzle_flash(canvas, index, -_slice_feet[index])

## A firefight's slice holds a front, which draws the gunman's flash; nothing for any other rank.
##
## Overrides SpreadLook._build_the_scenery_of.
func _build_the_scenery_of(slice: Slice, _index: int) -> void:
	if _look.picture() == EventDef.Look.FIREFIGHT:
		slice.add_front()

## A firefight's muzzle flashes, on its slices' fronts, drawn again on every frame the event is in
## the box: they are a continuous function of its clock (`_draw_muzzle_flash()`), while the gunmen
## under them wait for the picture's key.
##
## Overrides SpreadLook._update_scenery.
func _update_scenery() -> void:
	super()
	if _look.picture() != EventDef.Look.FIREFIGHT:
		return
	for slice in _slices:
		slice.redraw_front()
