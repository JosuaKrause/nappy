class_name RoadblockLook
extends SpreadLook
## The roadblock: its band of barrier drawn in slices, a guard posted at each end, the one who sets
## off after her, and the far guard who walks off once his partner has left for good.

## The barrier post its guards stand at (`EventBarrierPost`), or null for a row with no post. Handed
## when the look is made, and asked everything that changes about the guards.
var _barrier_post: EventBarrierPost

## Whose roadblock it is, by the day it stands on (`BarrierKit.force_on()`).
var _force: BarrierKit.Force

## The man who stands at every post of it and sets off from it, drawn from his model: the policeman until guards walk the
## city, and the guardsman from then on. *(Asked of the pursuer on foot: "policemen get switched to guardman on day 9",
## olive-hedgehog.)*
var _guard: ModelledFigure

## The pieces its row is laid out of (`RoadblockPieces.on()`), found once it stands on its street.
var _pieces: Array[RoadblockPieces.Laid] = []

## What each slice of the row shows (`Cut`), index for index with the slices.
var _cuts: Array[Cut] = []

## How far above the feet of a man who stands beside the row its slice behind him ends, so that he is drawn over it.
const _BEHIND_A_MAN := 1.0

## One slice of one piece: the part of the line it stands on from `from` to `to`, down the screen from the row's own middle,
## its first and its last slice reaching past it as far as its picture does.
class Cut extends RefCounted:
	var _piece: RoadblockPieces.Laid
	var _band: Vector2

	func _init(piece: RoadblockPieces.Laid, from: float, to: float) -> void:
		_piece = piece
		var its_end := piece.along() + piece.length() * 0.5
		_band = Vector2(-INF if from <= its_end - piece.length() else from, INF if to >= its_end else to)

	func piece() -> RoadblockPieces.Laid:
		return _piece

	## The part of its picture over it.
	func band() -> Vector2:
		return _band

## Handed, as its event is set up, what every look is handed and the barrier post its guards stand
## at, none for a row with no post (`EventBehaviours.compose()` makes it first).
func _init(owner: EventInstance, look: LookSpec, body: BodySpec, drawer: EventDrawer,
		skip_draw: bool, drawn_view: DrawnView, barrier_post: EventBarrierPost,
		force: BarrierKit.Force, man: ModelledFigure) -> void:
	super(owner, look, body, drawer, skip_draw, drawn_view)
	_barrier_post = barrier_post
	_force = force
	_guard = man

## Overrides SpreadLook._draw_figure.
func _draw_figure(canvas: CanvasItem) -> void:
	match _look.picture():
		EventDef.Look.ROADBLOCK, EventDef.Look.CLOSING_ROADBLOCK:
			_draw_roadblock(canvas)

## A guard still standing at his band (before he has left its body) is drawn facing out from his
## post; once he has left it, his heading is the base's.
## Overrides EventLook._drawn_heading.
func _drawn_heading() -> Vector2:
	if _barrier_post and not _barrier_post.has_left_its_body():
		return EventFootprints.guard_post_heading(event.runs_vertically(), 1)
	return super()

## **A barrier with a guard standing at it, from the moment it is placed** (PLAYTEST-94 13).
## Nothing here appears and nothing disappears: the band and the man are
## both drawn for the whole of the event's life, cold or hunting, and the only thing that changes
## is which of them is moving.
##
## - **Cold, or hunting but not yet noticed** (`is_waiting()`), one man stands at his post for
##   every side its look's `guard_sides()` names (PLAYTEST-135 3), standing, clear of the
##   barrier's picture and facing out from it
##   (`guard_post_offset()`). `[-1, 1]` (both sides) is every row's own default — a cold roadblock
##   posts two, drawings with no field, no body and no cost of their own — except the region wall's
##   own road body, which `SealPlanner.place_hard_on()` builds with the array emptied: see
##   `LookSpec.guarded_on()`.
## - **Once the one on her side sets off** — the only one who does, his own barrier blocking the
##   other — the event's own node *is* him: it steps out to his post and `EventPursuit` walks it at
##   her (`EventBarrierPost.leave_the_body()`). The barrier he left is drawn back at
##   `body_position()`, where its collision body is pinned (`PursuitSpec.leaves_its_body_standing()`), and the
##   other guard still stands at his post beside it. His hand is raised while he stands at that post
##   for his notice, and then he runs, reaches for her and leaves as anybody who comes after her does
##   (`_chasers_pose()`), turning to face where he is going (PLAYTEST-128 1).
##
## So the street he abandoned stays visibly and physically shut behind him, and what she has to get
## away from is a man rather than a band of concrete.
##
## **The man, each posted guard and the barrier's slices are nodes of their own, so each sorts at
## its own feet**: the instance at the chaser's feet once he has set off, each guard posted beside
## the band at his own (`PostedGuard`), and the band's segments each at its own slice's feet
## (`Slice`).
func _draw_roadblock(canvas: CanvasItem) -> void:
	# The band and the posted guards are furniture of the street rather than part of the man who walked
	# out of it: on the screen they are nodes of their own (`PostedGuard`, `Slice`), standing at the body.
	if canvas == event and _band != null:
		_draw_the_chaser(canvas)
		return
	# The halo ring (`canvas != self`) traces what is costing her: both guards and the band while
	# nobody has set off, only the man once he has set off (his halo would otherwise paint over the
	# band wherever he stands south of it). A departing guard's band has a rim of its own,
	# `_band_halo`.
	if _barrier_post == null or _barrier_post.chaser_side() == 0 \
			or event.is_only_its_barrier() or _band == null:
		draw_the_band(canvas, _roadblock_band_at())
	_draw_the_chaser(canvas)

# ----------------------------------------------------------------- the row ---

## The pieces of its row, the far ones first.
func _laid() -> Array[RoadblockPieces.Laid]:
	if _pieces.is_empty():
		_pieces = RoadblockPieces.on(_stance)
	return _pieces

func _picture_of(piece: RoadblockPieces.Laid) -> BarrierKit.Picture:
	return BarrierKit.piece(_force, piece.piece(), not event.runs_vertically())

## Where the middle of `piece` lies from the row's own.
func _middle_of(piece: RoadblockPieces.Laid) -> Vector2:
	return Vector2(0.0, piece.along()) if event.runs_vertically() else Vector2(piece.along(), 0.0)

func _box_of(piece: RoadblockPieces.Laid, origin: Vector2) -> Rect2:
	var its := _picture_of(piece)
	return Rect2(origin + _middle_of(piece) - its.middle(), EventPictures.native_size(its.picture()))

## A row going up the screen is cut into a slice a tile, each standing at its near end, so that it sorts against her
## bit by bit, and where its men have their feet as well, so that what lies behind them is drawn behind them; one going
## across it stands on one line, a slice a piece.
##
## Overrides SpreadLook._slice_plan.
func _slice_plan() -> PackedVector2Array:
	_cuts.clear()
	var feet := PackedVector2Array()
	for piece in _laid():
		if not event.runs_vertically():
			_cuts.append(Cut.new(piece, -INF, INF))
			feet.append(_middle_of(piece))
			continue
		var from := piece.along() - piece.length() * 0.5
		for to in _slice_ends(piece):
			_cuts.append(Cut.new(piece, from, to))
			feet.append(Vector2(0.0, to))
			from = to
	return feet

## Where the slices of `piece` end, the upper one's first: a tile apart or less, and just above the row's middle, where its
## men stand (`EventFootprints.guard_post_offset()`), if it has any and the middle is on this piece.
func _slice_ends(piece: RoadblockPieces.Laid) -> Array[float]:
	var shares := maxi(1, ceili(piece.length() / Tuning.TILE_SIZE))
	var top := piece.along() - piece.length() * 0.5
	var ends: Array[float] = []
	for share in shares:
		ends.append(top + piece.length() / shares * (share + 1))
	if _barrier_post != null and not _look.guard_sides().is_empty() and top < -_BEHIND_A_MAN and ends[-1] > 0.0 \
			and not ends.has(-_BEHIND_A_MAN):
		ends.append(-_BEHIND_A_MAN)
		ends.sort()
	return ends

## Overrides SpreadLook.draw_the_slice.
func draw_the_slice(canvas: CanvasItem, index: int) -> void:
	var cut := _cuts[index]
	var origin := -_slice_feet[index]
	if index == 0 and _band_shadow() == null:
		_draw_body_shadow(canvas, origin)
	var whole := _box_of(cut.piece(), origin)
	if not event.runs_vertically():
		_drawer.paint(canvas, _picture_of(cut.piece()).picture(), whole)
		return
	var band := cut.band() + Vector2(origin.y, origin.y)
	var from := maxf(whole.position.y, band.x)
	var to := minf(whole.end.y, band.y)
	if to > from:
		_drawer.paint_band(canvas, _picture_of(cut.piece()).picture(), whole, Rect2(whole.position.x, from, whole.size.x, to - from))

## The whole row on `canvas`, its middle at `origin`.
##
## Overrides SpreadLook._draw_the_spread.
func _draw_the_spread(canvas: CanvasItem, origin := Vector2.ZERO) -> void:
	if _drawn_by_its_slices(canvas):
		return
	for piece in _laid():
		_drawer.paint(canvas, _picture_of(piece).picture(), _box_of(piece, origin))

## What the row shows, which stands higher than the ground it closes.
##
## Overrides EventLook._front_box.
func _front_box() -> Rect2:
	var box := Rect2()
	for piece in _laid():
		box = box.merge(_box_of(piece, Vector2.ZERO))
	return box

## The row's long shadow, on the band's own node, so that it stays where the row stands when a guard walks off; null where
## shadows are filled as polygons.
func _band_shadow() -> GroundShadow:
	return _band.shadow if _band != null else null

func _cast_the_bands_shadow() -> void:
	var its := _band_shadow()
	if its == null:
		return
	its.begin_cast()
	for piece in _laid():
		var here := _picture_of(piece)
		its.cast_picture_more(here.shadow(), _middle_of(piece) - here.middle_of_the_shadow())
	its.end_cast()

## The band and the guard posted at each end of it, drawn at `band_at` in `canvas`: the whole of it
## on the event's own canvas while no node of the look's own stands, and on the rim's, which traces
## the barrier and the guards together. On the screen the barrier is its slices (`_draw_spread()`)
## and each posted guard a node of his own (`PostedGuard`), so nothing is drawn here.
##
## Overrides EventLook.draw_the_band.
func draw_the_band(canvas: CanvasItem, band_at: Vector2) -> void:
	_draw_the_spread(canvas, band_at)
	if _barrier_post == null:
		return
	for side: int in _barrier_post.sides_still_posted():
		_draw_posted_guard(canvas, band_at + _guard_post(side), side)

## Whether one of its guards has set off and is drawn on the event's own node.
func _has_a_chaser() -> bool:
	return _barrier_post != null and _barrier_post.chaser_side() != 0 and not event.is_only_its_barrier()

## The man who set off, drawn on the event's own node, which walks with him, each picture of a run of his
## the ground he has covered.
func _draw_the_chaser(canvas: CanvasItem) -> void:
	if not _has_a_chaser():
		return
	select_view(event.facing_now())
	_draw_a_guard(canvas, Vector2.ZERO, _chasers_pose(), _view_sector, event.path_travelled(), _chasers_motion)

## What the guard who set off is doing (`PursuerPose`). His chase over, he leaves at the jog: he goes at the
## pace he chased her at (`EventDeparture`), which is no walk.
func _chasers_pose() -> ModelledFigure.Pose:
	return PursuerPose.of(event, ModelledFigure.Pose.JOGGING)

## None: the legs of whoever sets off carry him, and the barrier stands.
##
## Overrides EventLook.current_bob.
func current_bob() -> float:
	return 0.0

## Overrides EventLook._step_in_key.
func _step_in_key() -> int:
	if not _has_a_chaser():
		return 0
	var pose := _chasers_pose()
	var step := _guard.step(pose, event.path_travelled()) * ModelledFigure.STANDS_STEP
	var stands := pose == ModelledFigure.Pose.STANDING
	if stands and _chasers_motion == null:
		_chasers_motion = _motion_of(0)
		_chasers_motion.keep_the_head_still(true)
	if _chasers_motion != null:
		_chasers_motion.follow(stands, event.clock())
	return step + (_guard.standing_step(_view_sector, _chasers_motion) if stands else 0)

## What the man who set off does where he stands again, his head on her.
var _chasers_motion: StandingMotion

## One guard on `canvas` with his feet at `at`, in `pose` facing `sector` after `ground` px, standing as `stands` says, and
## his long shadow, cast to the shadow node of his own node where he stands on one.
func _draw_a_guard(canvas: CanvasItem, at: Vector2, pose: ModelledFigure.Pose, sector: int,
		ground: float, stands: StandingMotion = null) -> void:
	var his := canvas as StandingGuard
	if his != null and his.shadow != null:
		his.shadow.begin_cast()
		_guard.cast_on(his.shadow, pose, sector, ground, at)
		his.shadow.end_cast()
	else:
		_cast_modelled(canvas, _guard, pose, sector, ground, at, EventPictures.GUARD_SHADOW_RADIUS)
	_draw_modelled(canvas, _guard, pose, sector, ground, at, stands)

## A node of the look's own with its shadow on the shadows' layer, null where it is filled in place.
class ShadowedNode extends Node2D:
	var shadow: GroundShadow = null

## **The barrier's own node.** A sibling of the event in the world's entity layer standing at
## `body_position()`, however far the man who set off has walked from it: where the barrier stands,
## which its slices (`Slice`) draw, each at its own feet, and its guards (`PostedGuard`) stand
## beside. It draws nothing itself, and holds the row's long shadow. Freed with the instance.
class RoadblockBand extends ShadowedNode:
	pass

## **A guard standing or walking in the street on a node of his own**, sorted at his own feet
## against whoever else stands there, with his shadow on the shadows' layer under everybody
## (`GroundShadow`, built by the look that makes him) or, where the library draws shadows as
## polygons, filled on his node.
class StandingGuard extends ShadowedNode:
	pass

## **A guard posted at the barrier**, one node for each side that is still manned: at his own feet
## (`EventFootprints.guard_post_offset()`), so whoever stands behind him is drawn behind him and
## whoever stands in front of him in front, as the barrier's slices and the people on the street
## sort. Placed at his post rather than moved on the physics tick, so it opts out of physics
## interpolation. It holds its look by a weak reference, as a slice does and for the same reason
## (`SpreadLook.Slice`).
class PostedGuard extends StandingGuard:
	var _look: WeakRef
	var _side: int

	## Handed, as the look makes it, the look that draws it and the side of the band he stands on.
	func _init(look: RoadblockLook, side: int) -> void:
		_look = weakref(look)
		_side = side
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

	func _draw() -> void:
		var look := _look.get_ref() as RoadblockLook
		if look != null:
			look.draw_a_posted_guard(self, _side)

var _band: RoadblockBand

## **Once the guard on her side has left his post for good, the guard at the far post walks off
## too**, so the band stands unmanned and reads as the barrier it now is (inbox #771 in
## minty-lemur). Every roadblock sends him, on a day as in the escape (inbox #788 in
## minty-lemur).
##
## The far guard as he leaves, facing where he goes, at the jog his partner leaves at. Freed when he
## is gone or with the instance. It holds the look that draws it and the
## barrier post it follows by weak references, as a slice holds its look (`SpreadLook.Slice`): with
## its event gone it draws nothing and stays where it is.
class FarGuard extends StandingGuard:
	var _look: WeakRef
	var _post: WeakRef

	## Handed, as the look makes it, the look that draws it and the barrier post that says where he
	## walks.
	func _init(look: RoadblockLook, post: EventBarrierPost) -> void:
		_look = weakref(look)
		_post = weakref(post)
		# After the events' manager has stepped the walk this tick (`EventManager` runs at the
		# default priority), so he stands where his walk ended it and is drawn interpolated
		# between two ticks, as the event is.
		process_physics_priority = 1

	func _physics_process(_delta: float) -> void:
		var post := _post.get_ref() as EventBarrierPost
		if post == null:
			return
		var at := post.where_the_far_guard_walks()
		if at != Vector2.INF:
			global_position = at

	func _draw() -> void:
		var look := _look.get_ref() as RoadblockLook
		if look != null:
			look.draw_the_far_guard(self)

## The far guard as he leaves, at his node's origin. He turns by a view of his own (`_far_sector`), since
## `_view_sector` is his partner's. What his node asks of the look that made it each time it is drawn.
func draw_the_far_guard(canvas: CanvasItem) -> void:
	_far_sector = EightDirection.update(_far_sector, _barrier_post.which_way_the_far_guard_walks())
	_draw_a_guard(canvas, Vector2.ZERO, ModelledFigure.Pose.JOGGING, _far_sector,
			_barrier_post.how_far_the_far_guard_has_walked())

## Which of the eight ways the far guard is drawn facing as he leaves.
var _far_sector := 0

## The guards stand in the world on their own nodes, as the slices do.
##
## Overrides SpreadLook._stands_on.
func _stands_on(canvas: CanvasItem) -> bool:
	return canvas is StandingGuard or super(canvas)

func _build_the_band() -> void:
	_band = RoadblockBand.new()
	_band.name = "RoadblockBand"
	# Placed where the body is rather than moved on the physics tick, so it opts out of physics
	# interpolation.
	_band.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_band.shadow = _drawer.shadow_under(_band)
	_attach_the_band.call_deferred()

## Puts the band into the world beside the event, on the idle frame after it is built. Idempotent.
## The band's slices go in with it, and its guards after them (`_move_the_posted_guards()`), so
## that at a tie of feet a guard is drawn over the barrier he stands level with.
func _attach_the_band() -> void:
	_attach_the_slices()
	if _band == null or _band.is_inside_tree() or not event.is_inside_tree() \
			or event.get_parent() == null:
		return
	_band.position = event.body_position()
	_cast_the_bands_shadow()
	event.add_beside_it(_band)
	_move_the_band()

## Keeps the band and the slices where the body is, shown while the instance is, and redrawn when
## asked.
func _move_the_band(redraw := false) -> void:
	_move_the_slices(redraw)
	if _band == null or not _band.is_inside_tree():
		return
	var at := event.body_position()
	if not _band.global_position.is_equal_approx(at):
		_band.global_position = at
	var shown := _shows_anything()
	_band.visible = shown
	_move_the_posted_guards(at, shown, redraw)

## Where the guard posted on `side` stands his feet, from the band's centre.
func _guard_post(side: int) -> Vector2:
	return EventFootprints.guard_post_offset(event.runs_vertically(), side)

## The posted guard on each side, by the side (`-1` or `1`): one node for each that is still manned
## (`EventBarrierPost.sides_still_posted()`).
var _posted: Dictionary[int, PostedGuard] = {}

## Where each posted guard's feet are from the band's centre, worked out when the sides still
## posted change and not on every frame.
var _posted_offsets: Dictionary[int, Vector2] = {}

## What the guards were last stood by, so that an idle frame does nothing for them: which sides
## were posted (`_posted_sides_key()`), where the body stood, and whether they were shown. A place
## is kept only once every node stood on it, since a node enters the tree a frame after it is made.
var _posted_key := -1
var _posted_at := Vector2.INF
var _posted_shown := false

## Keeps one node standing for each guard still posted, at his own feet, `shown` while the instance
## is, the body being at `at`, and redrawn when asked: made the first time he is found posted, freed once he is not (the guard
## on her side the frame he sets off, the far one when he walks away). **The frame a guard sets off
## his node goes and the event's own stands at the same feet**; what covers him then is the warning
## layer's rule, which draws him over every figure in the street while he warns
## (`PursuitSpec.is_drawn_over_the_street()`), so whoever stood in front of him goes under him from
## that frame and whoever stood behind him stays behind.
##
## **A guard who stands is drawn anew only when his picture changes** (`_stand_the_guards()`): which sides are posted is read off a key
## that changes only when one sets off or the far one walks away, and their feet are worked out
## then; the nodes are written to only when the body's place or whether they are shown changes.
func _move_the_posted_guards(at: Vector2, shown: bool, redraw: bool) -> void:
	var key := _posted_sides_key()
	if key != _posted_key:
		_post_the_guards(at)
		_posted_key = key
		_posted_at = Vector2.INF
	if not at.is_equal_approx(_posted_at) or shown != _posted_shown:
		var settled := true
		for side: int in _posted:
			var guard := _posted[side]
			if guard.is_inside_tree():
				guard.global_position = at + _posted_offsets[side]
			else:
				settled = false
			guard.visible = shown
		if settled:
			_posted_at = at
			_posted_shown = shown
	_stand_the_guards(redraw)

## What each posted guard does while he stands, by his side: a motion of his own, so that the two never move in step.
var _motions: Dictionary[int, StandingMotion] = {}

## The picture each was last asked to be drawn in (`ModelledFigure.standing_step()`).
var _stood_in: Dictionary[int, int] = {}

## **Each posted guard breathes, shifts his weight and looks a little aside while he stands** (`StandingMotion`), told the time
## and never where she is, and his node is drawn anew when his picture is another one, or when asked. Off the screen
## it waits. Once his partner has set off after her he looks nowhere but ahead.
func _stand_the_guards(redraw: bool) -> void:
	if _picture_is_stale:
		return
	for side: int in _posted:
		if not _motions.has(side):
			_motions[side] = _motion_of(side)
		var changed := _motions[side].follow(true, event.clock())
		_motions[side].keep_the_head_still(_barrier_post.chaser_side() != 0)
		if not changed and not redraw and _stood_in.has(side):
			continue
		var stands := _guard.standing_step(_posted_sector(side), _motions[side])
		if redraw or stands != _stood_in.get(side, -1):
			_stood_in[side] = stands
			_posted[side].queue_redraw()

## What changes which sides are posted, asked exactly as `EventBarrierPost.sides_still_posted()`
## decides them: the side of the guard who set off, and whether the far guard has left his post
## (walking or already gone, which a walk that ends in one step makes of him before a frame is
## drawn). Which sides its look names does not change.
func _posted_sides_key() -> int:
	if _barrier_post == null:
		return 0
	var left := _barrier_post.has_the_far_guard_left()
	return (_barrier_post.chaser_side() + 2) * 2 + (1 if left else 0)

## Makes the nodes of the guards now posted, the body being at `at`, frees those of the sides no
## longer posted and works out where each stands.
func _post_the_guards(at: Vector2) -> void:
	var sides: Array[int] = _barrier_post.sides_still_posted() if _barrier_post != null else []
	for side: int in _posted.keys():
		if side not in sides:
			_release_a_posted_guard(side)
	for side in sides:
		_posted_offsets[side] = _guard_post(side)
		if _posted.has(side):
			continue
		var guard := PostedGuard.new(self, side)
		guard.name = "PostedGuard%s" % ("Before" if side < 0 else "After")
		guard.shadow = _drawer.shadow_under(guard)
		guard.position = at + _posted_offsets[side]
		event.add_beside_it(guard)
		_posted[side] = guard

func _release_a_posted_guard(side: int) -> void:
	var guard: PostedGuard = _posted.get(side)
	if guard != null and is_instance_valid(guard):
		guard.queue_free()
	_posted.erase(side)
	_posted_offsets.erase(side)

## Where the band is drawn in the event's local space when it is drawn on the event's own canvas
## (the halo ring's): back at `body_position()`, where its body stands on every frame.
func _roadblock_band_at() -> Vector2:
	return event.body_position() - event.global_position

## One guard standing his feet at `feet` in `canvas`, posted on `side` of the band, facing out from
## it.
func _draw_posted_guard(canvas: CanvasItem, feet: Vector2, side: int) -> void:
	_draw_a_guard(canvas, feet, ModelledFigure.Pose.STANDING, _posted_sector(side), 0.0, _motions.get(side))

## Which way the guard posted on `side` faces.
func _posted_sector(side: int) -> int:
	return EightDirection.nearest(EventFootprints.guard_post_heading(event.runs_vertically(), side))

## The guard posted on `side`, on his own node, at its origin: what his node asks of the look that
## made it each time it is drawn.
func draw_a_posted_guard(canvas: PostedGuard, side: int) -> void:
	_draw_posted_guard(canvas, Vector2.ZERO, side)

## The barrier's own, at the place it stands, and what each of its guards casts, wherever he is.
##
## Overrides EventLook.shadow_outlines.
func shadow_outlines(origin := Vector2.ZERO) -> Array[PackedVector2Array]:
	var at := origin + event.body_position() - event.global_position
	if _shadow == null or _band_shadow() == null:
		return _body_shadow_outlines(at)
	var outlines := _band_shadow().outlines(at)
	outlines.append_array(_shadow.outlines(origin))
	var guards: Array[StandingGuard] = []
	guards.assign(_posted.values())
	if _far_node != null:
		guards.append(_far_node)
	for guard in guards:
		if guard.shadow != null:
			outlines.append_array(guard.shadow.outlines(origin + guard.position - event.position))
	return outlines

## Overrides SpreadLook.build_nodes.
func build_nodes() -> void:
	_build_the_band()
	super()

## Overrides SpreadLook.move_nodes.
func move_nodes(redraw := false) -> void:
	_move_the_band(redraw)
	_move_the_far_guard()

## Overrides SpreadLook.release_nodes.
func release_nodes() -> void:
	if _band != null and is_instance_valid(_band):
		_band.queue_free()
	_band = null
	for side: int in _posted.keys():
		_release_a_posted_guard(side)
	_posted_key = -1
	_release_the_far_guard()
	super()

## Overrides EventLook.band_node.
func band_node() -> Node2D:
	return _band

## A roadblock's rim stays on the event: its slices are the band's, and the rim it lights traces the
## man who sets off from it.
##
## Overrides SpreadLook.rim_holder.
func rim_holder() -> Node2D:
	if _band != null:
		return null
	return super()

## What the band's own rim stands behind: the band's first slice, or the band. The band carries a
## rim only while a guard walks away from it, when the far one has left his post too, so no posted
## guard stands for it to lie over. A roadblock's field has no peak (`FieldSpec.of(0.0, ...)`), so
## it charges nothing and no rim is lit in play; the one that would lie over a guard posted north
## of the barrier is the event's own, while both stand posted.
func band_rim_holder() -> Node2D:
	if not _slices.is_empty() and _slices[0].is_inside_tree():
		return _slices[0]
	return _band

## Overrides EventLook._shows_its_nodes.
func _shows_its_nodes(reach: Rect2) -> bool:
	return _band != null and _band.is_inside_tree() and _drawn_view.shows(_band, reach)

## The far guard's node while he walks away (`EventBarrierPost.where_the_far_guard_walks()` names a
## place), null while he stands at his post and once he is gone.
var _far_node: FarGuard

## Keeps the far guard's node at his feet while he walks, shown while the event is and redrawn: made
## the first time he is found walking, freed once he is not.
func _move_the_far_guard() -> void:
	var at: Vector2 = _barrier_post.where_the_far_guard_walks() if _barrier_post else Vector2.INF
	if at == Vector2.INF:
		_release_the_far_guard()
		return
	if _far_node == null:
		if not event.is_inside_tree() or event.get_parent() == null:
			return
		_far_node = FarGuard.new(self, _barrier_post)
		_far_sector = EightDirection.nearest(_barrier_post.which_way_the_far_guard_walks())
		_far_node.name = "FarGuard"
		_far_node.shadow = _drawer.shadow_under(_far_node)
		_far_node.position = at
		event.add_beside_it(_far_node)
		_far_node.global_position = at
		_far_node.reset_physics_interpolation()
	if not _far_node.is_inside_tree():
		return
	_far_node.visible = _shows_anything()
	_far_node.queue_redraw()

func _release_the_far_guard() -> void:
	if _far_node != null and is_instance_valid(_far_node):
		_far_node.queue_free()
	_far_node = null
