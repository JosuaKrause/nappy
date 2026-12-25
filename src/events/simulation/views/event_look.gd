class_name EventLook
extends RefCounted
## How a live event looks: the picture it is drawn in, the state only that picture keeps, and the
## redraw gate that decides when it is drawn again. A family of rows that draw alike has a look of
## its own (`EventLooks.for_row()` picks it by the row's picture); this base holds what they share.
##
## **A look never writes the event.** It is handed what never changes under it when it is made: its
## event, its look (`LookSpec`: the picture, the warning picture, whether it casts a shadow,
## whether it trails a lead), its body (`BodySpec`), the drawer it paints through and whether
## nothing of it is drawn. This base asks the look what the row is drawn as, the body what stands
## there and the live event the rest (its shape, its peak and what changes), through the questions
## any caller asks; the family looks still read some of the event's fields as well. It holds the
## eight-view sector last drawn, the redraw key, the caret's cache and the drawing nodes a long
## picture is drawn in, and draws on the event's own canvas. What the event does is its behaviours'
## (`src/events/simulation/behaviours/`); nothing here decides it.
##
## The event calls its look. In `setup()` it makes it (`EventLooks.for_row()`), faces it
## (`face()`) and hands it how it stands on its street (`stand_as()`, again when the event is
## moved), and its tree callbacks hand it the
## drawing nodes to build, rebuild and let go of (`build_nodes()`, `enter_tree()`,
## `release_nodes()`; a look that has nodes puts them into the world on the idle frame after it
## builds them), its `_draw()` draws through it (`draw()`), and its `_process()`, once a drawn
## frame, asks it to redraw if the picture changed (`redraw_if_the_picture_changed()`, which also
## moves the drawing nodes and shows or hides the scenery). Nothing that steps the event on the
## physics tick calls its look: the look reads on its own frame what the last tick left.

## The event this look draws.
var event: EventInstance

## What the event is drawn as: its picture and what the drawing owes (`LookSpec`).
var _look: LookSpec

## What stands where the event is, solid or not (`BodySpec`): whether it has a body, how wide it is
## drawn, how far it obstructs and how its pieces lie.
var _body: BodySpec

## What the look paints its pictures through (`EventDrawer`).
var _drawer: EventDrawer

## `--skip events`: nothing of the event is drawn.
var _skip_draw := false

## The box its drawing is gated by: whether any of it can be on the screen (`DrawnView`).
var _drawn_view: DrawnView

## How the event stands on its street (`BodyStance`): the pieces its shadow is made of. Handed by
## `stand_as()`.
var _stance: BodyStance

## The event's shadow, a child of it drawn from the shadow page (`GroundShadow`), or null until
## `stand_its_shadow()` makes it and for good where the library draws shadows as polygons
## (`--polygon-shadows`) or the drawer has no atlas: the event then fills its own, as every drawing
## that is not on its own canvas does.
var _shadow: GroundShadow = null

## The pieces of a car that drives laid out round the origin along `_driven_axis`, the way it is
## heading, kept until the heading turns it: the body shadow is asked on every draw. A body that
## does not drive keeps its pieces in its stance. Empty until the first shadow of a car is drawn.
var _driven_pieces: Array[StandingPiece] = []
var _driven_axis := Vector2.ZERO

func _init(owner: EventInstance, look: LookSpec, body: BodySpec, drawer: EventDrawer,
		skip_draw: bool, drawn_view: DrawnView) -> void:
	event = owner
	_look = look
	_body = body
	_drawer = drawer
	_skip_draw = skip_draw
	_drawn_view = drawn_view

## The eight-view sector the event is drawn in, for whichever family reads
## `EventPictures.EIGHT_VIEW_BY_SECTOR` instead of a single side-mirrored picture — see
## `select_view()`. Set by `face()` to the exact nearest sector for the event's own siting, the
## same "no prior-view hold on a fresh placement" rule `EightDirection.nearest()`'s own doc names.
var _view_sector := 2

## Everything `draw()` reads that can change over time, as one comparable value — see
## `_picture_key()` and `redraw_if_the_picture_changed()`. `x` is a bit field and so is never
## negative, which makes this starting value one no key can ever equal: the first tick of an
## event's life always asks for its own draw rather than relying on a coincidence.
var _picture := Vector4i(-1, 0, 0, 0)

## Asks for a redraw when what the event is showing has actually changed.
##
## Moving a `Node2D` does not invalidate its draw list — the transform is applied when the list is
## replayed — so an event only redraws when its **picture** changes, exactly the gate
## `CrowdAgent.end_the_frame()` already gives every walker and car. Most of a
## day's live instances are scenery that never moves — the seals, a checkpoint's hut, a café
## frontage, a market stall, a barricade — and rebuilding their draw lists every drawn frame is the
## largest single drawing cost in a frame, for a picture that is identical every time. See
## `docs/evidence/m124-frame-cost-2026-09-13/README.md`.
##
## **A term missing from the key is a frozen picture rather than a crash**, which is why the key
## below names every time-varying thing `draw()` and `draw_body()` read rather than a plausible
## subset, and why `_picture_never_settles()` stands beside it for the few cases whose picture is
## a continuous function of the clock and could not be named by a key at all.
##
## The key is stored on every drawn frame whether or not it asked for a draw, so the *transition out of*
## a never-settling state — a picture that was a function of the clock and has stopped being one — is still a change the
## comparison can see.
##
## **Off screen none of it runs** (`DrawnView`, `_drawn_reach()`): no key, no caret projection and
## no redraw, never-settling pictures included, since most of a day's live instances are off screen
## and the key's caret was the projection's only caller there. The picture is left as it was, and
## the first drawn frame any of it is back inside the box redraws it from what it is now, caret included,
## before the margin has let any of it onto the screen. The drawing nodes are still moved and shown
## (`move_nodes()`); the moving layers of a partly animated picture turn to their frame only while
## it is in the box (`_update_scenery()`), so the first frame back shows the frame its clock is on.
## Answers whether it asked for a draw.
func redraw_if_the_picture_changed() -> bool:
	if not _in_the_drawn_view():
		_picture_is_stale = true
		move_nodes()
		return false
	_update_scenery()
	_keep_the_mark_node()
	_into_the_tick = DrawnStep.into_the_tick(event)
	var key := _picture_key()
	var changed := key != _picture or _picture_is_stale
	_picture = key
	_picture_is_stale = false
	var asked := changed or _picture_never_settles()
	if asked:
		event.queue_redraw()
		if _mark != null:
			_mark.queue_redraw()
	move_nodes(asked)
	return asked

## How far into the way from its last tick but one to its last the engine draws the event in this frame, 0 to
## 1. Kept from the drawn frame's own ask, so that the halo and a lost day's copy show the step the body shows.
var _into_the_tick := 1.0

## True while what the event shows is not being kept current because none of it can be on the
## screen, so the first drawn frame it is back in the box redraws it whatever the key says.
var _picture_is_stale := false

## Whether anything the event draws can be on the screen (`DrawnView`): its own picture, caret
## and spread about its feet, or a drawing node of its own (`_shows_its_nodes()`, the band a
## roadblock's guard left at his post, whose redraw rides on this gate). A flock that is leaving is
## always drawn, since its birds fly off past any reach.
func _in_the_drawn_view() -> bool:
	if event.is_on_its_way_out() and not event.birds().is_empty():
		return true
	var reach := _drawn_reach()
	if _drawn_view.shows(event, reach):
		return true
	return _shows_its_nodes(reach)

## Everything the event can draw about its feet: the row's whole footprint, caret included
## (`EventFootprints.footprint_of()`), with the run its own street gives a spread (`drawn_box()`), and
## the caret at its tallest for a row with no picture of its own to carry one, and a picture that
## reaches past it (`_front_box()`, a street fire's whole burning front and its smoke). Worked out
## once: nothing here moves with the event.
func _drawn_reach() -> Rect2:
	if not _drawn_reach_known:
		_drawn_reach_known = true
		_drawn_reach_box = event.footprint().merge(event.drawn_box()) \
				.merge(EventPictures.largest_mark_rect())
		var front := _front_box()
		if front.has_area():
			_drawn_reach_box = _drawn_reach_box.merge(front)
	return _drawn_reach_box

var _drawn_reach_box := Rect2()

var _drawn_reach_known := false

## How finely the key reads the two continuous quantities it carries: an eighth of a pixel of the
## body's own lift, and a hundred-and-twenty-eighth of the caret's swell, which moves that mark by
## about a tenth of a pixel. Both are well under anything a screen shows at any zoom the game uses,
## so no visible movement is ever held back waiting for a step — and a coarser quantum would
## visibly stair-step a walking event's bob.
const BOB_STEPS_PER_PX := 8.0

const SWELL_STEPS := 128.0

## Whether this row's picture keeps moving between one tick and the next whatever the key says, so
## that gating it on the key at all would freeze an animation.
##
## One here: a **flock**, whose eleven birds each hold their own position, lift and wingbeat phase, a
## continuous function of the clock rather than a frame chosen from a set. It is a handful of
## instances on a day at most. A **firefight** is not one: its
## gunmen and their shadow stand still, and only the muzzle flashes, drawn on its slices' fronts,
## are redrawn on every drawn frame (`RankLook._update_scenery()`). A look whose own picture moves
## in a way no key can name adds itself in its override (`PursuerLook`'s man while he walks, `FigureLook`'s
## schoolchildren and street chase while they run, `FireLook`'s fire that burns where it stands).
func _picture_never_settles() -> bool:
	return not event.birds().is_empty()

## Which of its two idle frames the event's own picture shows right now, for the key: false for a
## look whose own canvas draws no idle frame. **Only the looks that actually read an idle timer
## carry one.** `idle_is_stepping()` is a function of the clock alone and knows nothing about the
## row asking, so handing it to every instance would flip every seal's key twice a second for an
## animation it does not have — the gate would then be paying its whole cost and buying nothing. And
## a frame its own moving layers show (`EventScenery`: the busker's strum, a poster crew's brush) is left out too, since swapping
## it redraws those layers and nothing of the owner's.
func _idle_frame_in_key() -> bool:
	return false

## Whether the stride is in its stepping half, for the key (`gait_is_stepping()`). A look that draws
## one picture through the whole stride leaves it out.
func _stride_in_key() -> bool:
	return gait_is_stepping()

## Which heading the next draw would pick the event's eight-view sector from.
##
## Ordinarily `EventInstance.facing_now()`. Two exceptions, each its own look's: a robber who has not noticed
## her yet watches her (`PursuerLook._drawn_heading()`), and a roadblock guard still standing at his band is
## drawn facing out from his post (`RoadblockLook._drawn_heading()`). The key reads the same thing the drawing
## does, or a turn that happens without the body moving would never reach the screen.
func _drawn_heading() -> Vector2:
	return event.facing_now()

## Which pose `RankLook._draw_protest()` is standing its rank in: 0 for anything that is not a
## protest, 1 for the plain pose, and 2..9 for the eight `protester_point_*` bearings in
## `EventPictures.POINTING_POSES`' own order. The objective (`_protest_objective()`) moves when a
## task step is completed, which is the only thing about a protest's picture that changes while
## nothing about the protest does.
func _protest_pose() -> int:
	if _look.picture() != EventDef.Look.PROTEST:
		return 0
	return EventPictures.POINTING_POSES.find(EventPictures.protester_texture(event.global_position,
			_protest_objective())) + 2

## Everything `draw()` reads that can change from one tick to the next, as one comparable value.
##
## `x` is a bit field — one bit per question the drawing asks, in an order that is arbitrary and
## only has to be stable. `y` carries the three small integers: the eight-view sector the next draw
## would land on (`select_view()` is what actually advances `_view_sector`, and it only runs inside
## a draw, so the key has to compute the sector it *would* move to rather than read the one left
## over from the last one), the caret's own 0/1/2 strength, and the protest pose. `z` and `w` are
## the two continuous quantities, quantised — see `BOB_STEPS_PER_PX` and `SWELL_STEPS`.
func _picture_key() -> Vector4i:
	# The caret's strength is cached against `age` and where she is
	# (`ExcitementSource.caret_strength()`) and was already asked once per draw through
	# `_wants_a_mark()`, so asking it here costs a frame exactly what it always cost.
	var caret := event.source().caret_strength() if _wants_a_mark() else 0
	var picture := _look.picture()
	var swell := 0.0
	var flashed_off := false
	if caret > 0:
		swell = _share_of_its_peak_now()
		flashed_off = _mark_is_flashed_off(event.is_telegraphing())
	var idle := _idle_frame_in_key()
	var flags := 0
	flags = flags * 2 + (1 if event.is_gone() else 0)
	flags = flags * 2 + (1 if event.is_on_its_way_out() else 0)
	flags = flags * 2 + (1 if _stride_in_key() else 0)
	# The normal dog alone tells its two steps apart (`EventPictures.dog_picture()`), so only its
	# two looks carry the stride's half: every other family draws the same picture in both halves.
	var three_pose_dog := picture in [EventDef.Look.DOG_WALKER, EventDef.Look.LOOSE_DOG]
	flags = flags * 2 + (1 if three_pose_dog and gait_is_second_half() else 0)
	flags = flags * 2 + (1 if _heading_is_west() else 0)
	flags = flags * 2 + (1 if event.is_telegraphing() else 0)
	flags = flags * 2 + (1 if event.is_waiting() else 0)
	flags = flags * 2 + (1 if event.is_chatting() else 0)
	flags = flags * 2 + (1 if event.has_stopped_her() else 0)
	flags = flags * 2 + (1 if event.is_its_guard_inside() else 0)
	flags = flags * 2 + (1 if idle else 0)
	flags = flags * 2 + (1 if event.is_raised() else 0)
	flags = flags * 2 + (1 if event.is_its_guard_warning() else 0)
	flags = flags * 2 + (1 if EventPictures.gate_runs_north_south(event.facing_now()) else 0)
	flags = flags * 2 + (1 if flashed_off else 0)
	# A caret raised over the world's frame is on its own node, so the event draws itself again without it.
	flags = flags * 2 + (1 if _mark_is_over else 0)
	# A man holding a passer-by is drawn gripping them, with them beside him (`PursuerLook`).
	flags = flags * 2 + (1 if event.is_holding_someone() else 0)
	# A mast's lamp and arcs (`FigureLook._draw_mast()`): amber in the telegraph that opens every
	# broadcast cycle, green with the arcs while it speaks, and neither once silenced — read off the
	# city's broadcast clock rather than `is_telegraphing()`, which a mast passes once at creation.
	var mast := picture == EventDef.Look.LOUDSPEAKER_MAST
	flags = flags * 2 + (1 if mast and event.is_silenced() else 0)
	flags = flags * 2 + (1 if mast and mast_is_telegraphing_now() else 0)
	var sector := EightDirection.update(_view_sector, _drawn_heading())
	# A car's picture is anchored on its live heading (`body_anchor()`), and its shadow and
	# body turn with it, so a car rounding a corner redraws as it turns rather than only when it
	# crosses into another sector. Whole degrees, above the protest's own poses.
	var turn := posmod(roundi(rad_to_deg(event.facing_now().angle())),
			360) if event.drives() else 0
	# The lamps a car on a call has on, below everything of the ground it covers.
	flags = flags * LAMPS_STEP + _lamps_in_key()
	var beside := _beside_the_figure(EventPictures.EIGHT_VIEW_BY_SECTOR[sector],
			EightDirection.is_mirrored(sector))
	return Vector4i(
			flags,
			sector + 8 * caret + 32 * _protest_pose() + 320 * turn + BESIDE_STEP * beside,
			_step_in_key(),
			roundi(swell * SWELL_STEPS))

## What a look that draws something beside its figure, somewhere that moves by the ground it covers, adds
## to the key: a number that names where it stands now in whole pixels, in the view and mirror the next draw
## lands on (`_picture_key()`'s `sector`). Zero for every look with nothing beside its figure. It rides in
## the key's `y`, above everything `y` already carries (`BESIDE_STEP`).
func _beside_the_figure(_view: String, _mirrored: bool) -> int:
	return 0

## Which of its lamps' drawings a vehicle shows now, for the key, below `LAMPS_STEP`: 0 for every look
## with no lamp on.
func _lamps_in_key() -> int:
	return 0

## What the ground the event has covered has brought its figure to, for the key: the lift of its bob, in
## `BOB_STEPS_PER_PX`. A look whose figure walks in pictures answers which of them it is in, and one
## whose wheels roll the drawing those owe (`EventVehicleLook`).
func _step_in_key() -> int:
	return roundi(current_bob() * BOB_STEPS_PER_PX)

## What one step of `_beside_the_figure()` is worth in the key's `y`: above the largest `turn`
## (359 * 320) plus the sector, the caret and the protest pose below it.
const BESIDE_STEP := 131072
## How many drawings of its lamps the key tells apart (`_lamps_in_key()`).
const LAMPS_STEP := 64

## The whole frame on the event's own canvas: the body, lifted by its bob, and the caret over it,
## unless a node of the look's own carries the caret over what stands on the event
## (`_mark_has_its_own_node()`).
func draw() -> void:
	if _draws_nothing_now():
		if _shadow != null:
			_shadow.cast([])
		return
	if _shadow != null:
		_shadow.begin_cast()
	var bob := current_bob()
	# Told to `Sprites` as well as to the canvas, for the reason `Sprites.BASE_TRANSFORM_META` gives:
	# the mirror inside `draw_standing()` sets an absolute matrix and can read nothing back, so a
	# west-facing family that was not handed this lift would drop it — a dog walker heading west
	# drawn flat while the same walker heading east bobs.
	var lift := Transform2D(0.0, Vector2(0.0, bob))
	Sprites.set_base_transform(event, lift)
	event.draw_set_transform_matrix(lift)
	draw_body(event)
	Sprites.set_base_transform(event, Transform2D.IDENTITY)
	event.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _shadow != null:
		_shadow.end_cast()
	if not _mark_has_its_own_node():
		_draw_mark(event)

## Gives the event its shadow node, once, when it is made: the shadow of what it draws on its own
## canvas is drawn from the shadow page by this child, each draw putting down what it casts
## (`_draw_body_shadow()`, `_draw_shadow()`). Not for a drawing on another node of the look's own:
## a slice fills its polygons itself, and a guard standing in the street (`RoadblockLook`) has a
## shadow node of its own.
func stand_its_shadow() -> void:
	if _shadow == null:
		_shadow = _drawer.shadow_under(event)

## Whether nothing of the event is drawn this frame: under `--skip events`, and once it is gone.
## `--skip events` answers before anything else is asked, so a frame under the flag differs from an ordinary one by drawing alone — the excitement field, the
## telegraph and everything else `EventInstance` does keep running.
func _draws_nothing_now() -> bool:
	return _skip_draw or event.is_gone()

## The node the caret is drawn on instead of the event's canvas, or null while the event draws it itself.
var _mark: MarkNode = null
## Whether something of the world's frame stands over the caret where the event is now (`Overhangs`).
var _mark_is_over := false
## Whether nothing of the event can be seen where it is now, in the dark of the tunnel (`Overhangs.hides()`).
var _is_hidden := false

## Whether the caret is drawn on a node of the look's own rather than on the event's canvas.
func _mark_has_its_own_node() -> bool:
	return _mark != null

## Whether the caret wants a node of its own: while it is over the world's frame.
func _wants_a_mark_node() -> bool:
	return _mark_is_over

## Makes, raises or lets go of the node the caret is drawn on, for where the event stands now.
func _keep_the_mark_node() -> void:
	var overhangs := event.overhangs()
	_is_hidden = overhangs != null and overhangs.hides(event.ground_shape(), event.global_position, event.solid_axis())
	_mark_is_over = overhangs != null and _is_under_one_of(overhangs)
	if not _wants_a_mark_node():
		if _mark != null:
			_mark.queue_free()
			_mark = null
		return
	if _mark == null:
		_mark = MarkNode.new(draw_the_mark)
		event.add_child(_mark)
		_mark.queue_redraw()
	_mark.lift(_mark_is_over)

## Whether one of `overhangs` stands over where the caret would be drawn.
func _is_under_one_of(overhangs: Overhangs) -> bool:
	if not overhangs.near(event.global_position):
		return false
	var room := EventPictures.largest_mark_rect()
	room.position += event.global_position + Vector2(0.0, _picture_drop_now())
	return overhangs.covers(room)

## The caret on `canvas`, the node that carries it (`MarkNode`), as `draw()` would have put it on the event's
## own canvas, and nothing on a frame that draws nothing of the event.
func draw_the_mark(canvas: CanvasItem) -> void:
	if not _draws_nothing_now():
		_draw_mark(canvas)

## **A moving event has to look like it is moving.** Without a gait a dog walker at 32px/s — a
## tile a second, against the player's three — slides along without a leg moving and reads as
## parked, which gets reported as *the dog walkers are not moving* when the movement is fine.
##
## A bob rather than a stride, because the art has legs drawn into it and a sprite cannot swing
## its own. Driven by **distance covered**, not by time, so it is the movement itself that shows:
## something stopped is still, and something fast bobs faster.
##
## Apart from `draw()` so `EntityHalo` can ride the same lift: a walking entity's ring of
## re-drawn bodies has to bob with it, or the outline slides off the sprite it is meant to trace.
##
## **A vehicle rolls rather than strides**: one that `EventPictures.rolls_on_its_wheels()` rides
## `WheelBob.lift()` over the ground it has covered while it is covering any, about a pixel on the
## body alone — see `_draw_eight_view()` for the wheels it leaves on the ground — and sits still the
## tick it stops. One rendered from a model rides that bob on the steps of its wheels
## (`EventVehicleLook.current_bob()`).
func current_bob() -> float:
	if EventPictures.rolls_on_its_wheels(_look.picture()):
		return WheelBob.lift(event.path_travelled()) if event.gait_is_moving() else 0.0
	if event.pursues() or event.is_on_its_way_out():
		return -absf(sin(event.path_travelled() * EventPictures.BOB_PER_PX)) \
				* EventPictures.BOB_HEIGHT
	if event.moves() and event.approach_speed() > 0.0 and event.walks().size() > 1 \
			and not event.is_telegraphing_still():
		return -absf(sin(event.path_travelled() * EventPictures.BOB_PER_PX)) \
				* EventPictures.BOB_HEIGHT
	return 0.0

## Which of a family's two gait frames to draw right now: frame b (mid-stride) for half of every
## stride while `EventInstance._advance_gait()` last saw ground covered, frame a (rest) otherwise:
## `sin(phase * 2.0) > 0.0`, gated on "did anything move this tick" rather than a speed
## floor, since an event's own stop states (`is_waiting()`, `is_chatting()`,
## `is_telegraphing_still()`) already read as zero distance covered. A pure query on state the event's tick already settled, so
## calling it more than once — the main draw, then once per halo ring — always agrees with itself.
func gait_is_stepping() -> bool:
	return event.gait_is_moving() and sin(event.gait_phase() * 2.0) > 0.0

## Whether the stride is in its second half — the half a stepping normal dog takes its opposite
## step in (`EventPictures.dog_picture()`). `gait_is_stepping()` is true twice per turn of the
## event's `gait_phase()`, once in
## each half, so the two together split the turn into four equal beats: step, rest, opposite step,
## rest, each `PI / 2 / GAIT_RATE` (17.5px) of ground. The dog therefore changes picture exactly
## when the dog walker's own two frames swap, and a whole four-beat walk is 70px: a beat is 545ms
## at the dog walker's 32px/s, close to the 450ms the pictures were reviewed at, and 107ms at the
## loose dog's 164px/s, where the dog is running.
func gait_is_second_half() -> bool:
	return event.gait_phase() >= PI

## Whether the café sitters' or the busker's own idle frame is up right now: a plain 50/50 split of
## `period` seconds, offset per event by `idle_offset()` so two placed the same day do not
## swap in lockstep. Driven by `clock()` rather than `age`, the same simulated-time clock `landed()`
## already measures against, so a paused game holds the frame rather than drifting it.
func idle_is_stepping(period: float) -> bool:
	var phase := fmod(event.clock() + event.idle_offset() * period, period)
	return phase >= period * 0.5

## The drop shadow under an entity, drawn for the entity itself and skipped for its halo.
##
## **The shadow is not part of the thing** (PLAYTEST-35 5): it is the ground under it, and a cue
## that means *this is charging you* has nothing to say about the ground. `EntityHalo` re-runs
## `draw_body()` on its own canvas to trace the silhouette, and the shadow is the first thing
## `draw_body()` puts down, so the halo's canvas is refused here, and so is the lost day's picture of
## what ended it (`LossCauseCopy`), which stands over the shadow the event itself still casts
## (`_stands_on()`).
##
## Routed through here rather than guarded at each of the fifteen call sites, so a `_draw_*` helper
## added later gets the rule by using the same function every other one uses.
func _draw_shadow(canvas: CanvasItem, at: Vector2, radius: float) -> void:
	var none: Array[PackedVector2Array] = []
	_put_down_shadow(canvas, GroundShape.point(radius).shadow_ovals(at), none)

## Whether the event stands in the world on `canvas`, so that its shadow belongs there: its own canvas,
## and the nodes a look draws parts of it on (`SpreadLook`, `RoadblockLook`). False for every canvas its
## picture is only copied to, the halo's and the lost day's.
func _stands_on(canvas: CanvasItem) -> bool:
	return canvas == event

## Puts a shadow down on `canvas`: the level `ovals` and the `polygons` of whatever shape is no
## oval (a capsule or a rectangle, which no picture on the shadow page is). **On the event's own
## canvas the ovals are cast to its shadow node**, lifted by the bob the draw's own transform lifts
## everything else by, so they land where the polygon was filled; on a node of the look's own, and while the
## event has no shadow node, they are filled with the polygons. Nothing on a canvas the event does not
## stand on (`_stands_on()`).
func _put_down_shadow(canvas: CanvasItem, ovals: Array[Rect2],
		polygons: Array[PackedVector2Array]) -> void:
	if not _stands_on(canvas):
		return
	if _shadow != null and canvas == event:
		var lift := Vector2(0.0, current_bob())
		var lifted: Array[Rect2] = []
		for oval in ovals:
			lifted.append(Rect2(oval.position + lift, oval.size))
		_shadow.cast_more(lifted)
	else:
		for oval in ovals:
			_drawer.fill_shadow(canvas, GroundShape.oval_outline(oval))
	for outline in polygons:
		_drawer.fill_shadow(canvas, outline)

## The ground that picks `figure`'s picture in `pose` in this frame, for a man who is the event's own body: a
## walk's is what he had covered where the engine draws him now, between his last two ticks, and every other
## pose's what he has covered (`ModelledFigure.steps_between_ticks()`).
func _ground_drawn(figure: ModelledFigure, pose: ModelledFigure.Pose) -> float:
	var covered := event.path_travelled()
	if not figure.steps_between_ticks(pose):
		return covered
	return DrawnStep.between_ticks(covered, event.covered_in_the_last_tick(), _into_the_tick)

## Draws `figure` on `canvas` in `pose`, facing `sector` after `ground` px, with him at `at`, drawn from there
## where his picture belongs (`ModelledFigure.off_his_ground()`). **Never lifted by the event's bob**, which the canvas carries and this takes off again: his feet
## are in his pictures.
func _draw_modelled(canvas: CanvasItem, figure: ModelledFigure, pose: ModelledFigure.Pose,
		sector: int, ground: float, at := Vector2.ZERO) -> void:
	_drawer.stand(canvas, figure.picture(pose, sector, ground),
			at + figure.off_his_ground(pose, sector, ground) - Vector2(0.0, current_bob()) + figure.foot(),
			Vector2.ZERO,
			figure.is_mirrored(pose, sector))

## The shadow of what `_draw_modelled()` draws: the long one rendered from the same model in the same pose,
## cast to the event's shadow node from the event's own canvas. Where the event has no node
## (`--polygon-shadows`), a shadow filled in its place, since a rendered shadow is on the shadow page alone: its
## body's, or the disc of `radius` where he is not the event's own body. Nothing on any other canvas, as for
## every shadow (`_stands_on()`).
func _cast_modelled(canvas: CanvasItem, figure: ModelledFigure, pose: ModelledFigure.Pose,
		sector: int, ground: float, at := Vector2.ZERO, radius := 0.0) -> void:
	if _shadow != null:
		if canvas == event:
			figure.cast_on(_shadow, pose, sector, ground, at)
	elif radius > 0.0:
		_draw_shadow(canvas, at - Vector2(0.0, current_bob()), radius)
	else:
		_draw_body_shadow(canvas, at - Vector2(0.0, current_bob()))

## This row's own body shadow: one `GroundShape` shadow per solid piece, at the piece's own offset
## along the spread axis (the pieces of its stance, laid out once, and
## the same halo guard as `_put_down_shadow()`): one ellipse or capsule for anything that declares no parts, and two
## patches under two cars for the one row that does, so the ground under a crash is dark where the
## cars are and lit where the picture leaves a way through.
##
## A row whose look casts none (`LookSpec.casts_a_shadow()`: the crater sunk into the road and the
## two drawn on the building they stand against) is left out entirely, its body and its picture
## untouched: this is the one function that puts a shadow patch down, so refusing here is the whole
## of "no shadow" rather than a special case at each call site.
func _draw_body_shadow(canvas: CanvasItem, origin := Vector2.ZERO) -> void:
	_put_down_shadow(canvas, shadow_ovals(origin), shadow_polygons(origin))

## The ground this row's shadow covers with its node at `origin`: the long shadows its node casts where its
## figures are drawn from a model (`_cast_modelled()`), and otherwise what `_draw_body_shadow()`
## fills, one `GroundShape` outline per solid piece of its stance, none for a look that casts no
## shadow (`LookSpec.casts_a_shadow()`). Read by the debug view's shadow layer (`DebugLayers`,
## through `EventInstance.shadow_outlines()`) at the event's own position, so the layer and the
## shadow cannot disagree.
func shadow_outlines(origin := Vector2.ZERO) -> Array[PackedVector2Array]:
	if _shadow != null and not EventPictures.modelled(_look.picture()).is_empty():
		return _shadow.outlines(origin)
	return _body_shadow_outlines(origin)

## `shadow_outlines()` of its body alone, for a look whose figures cast theirs beside it.
func _body_shadow_outlines(origin: Vector2) -> Array[PackedVector2Array]:
	var outlines: Array[PackedVector2Array] = []
	if not _look.casts_a_shadow():
		return outlines
	for piece in _shadow_pieces():
		if piece.ground_shape().casts_a_shadow():
			outlines.append(piece.ground_shape().shadow_outline(origin + piece.center(),
					piece.axis()))
	return outlines

## The level ovals of this row's body shadow with its node at `origin`: one per solid piece of its
## stance whose shape is a point, none for a look that casts no shadow. What the shadow node draws
## from the shadow page; `shadow_polygons()` is the rest of `shadow_outlines()`.
func shadow_ovals(origin := Vector2.ZERO) -> Array[Rect2]:
	var ovals: Array[Rect2] = []
	if not _look.casts_a_shadow():
		return ovals
	for piece in _shadow_pieces():
		ovals.append_array(piece.ground_shape().shadow_ovals(origin + piece.center()))
	return ovals

## The polygons of this row's body shadow that are no oval: a piece whose shape is a capsule or a
## rectangle, filled on the canvas.
func shadow_polygons(origin := Vector2.ZERO) -> Array[PackedVector2Array]:
	var outlines: Array[PackedVector2Array] = []
	if not _look.casts_a_shadow():
		return outlines
	for piece in _shadow_pieces():
		var shape := piece.ground_shape()
		if shape.casts_a_shadow() and shape.shadow_ovals(Vector2.ZERO).is_empty():
			outlines.append(shape.shadow_outline(origin + piece.center(), piece.axis()))
	return outlines

## The pieces of its stance a shadow is laid under, round the origin: the stance's own for a body
## that stands, and for a car that drives laid out again along its heading whenever that turns.
func _shadow_pieces() -> Array[StandingPiece]:
	if not event.drives():
		return _stance.round_the_origin()
	var axis := event.solid_axis()
	if _driven_pieces.is_empty() or axis != _driven_axis:
		_driven_axis = axis
		_driven_pieces = _stance.pieces_at(Vector2.ZERO, axis)
	return _driven_pieces

## Whether this event is worth a mark at all.
##
## **The mark is raised by what a thing is projected to do to her, and by nothing else**
## (PLAYTEST-37 5). Each caret projects her differently: the amber one moves her along her own
## velocity as she walks (`ExcitementSource._player_velocity`, PLAYTEST-115 7), the doubled red one
## holds her where she stands and asks only whether this thing's course ends the day on that spot
## (`will_be_lethal()`, "her position held fixed"). A row's own declared cost does not decide it — its source's
## (`ExcitementSource.caret_strength()`, cached once per frame for every caller here) does, from
## `expected_impact_at()` and `will_be_lethal()` at wherever she is
## actually standing and however this thing is actually moving, so the same row is marked at one
## moment and not at the next: a café she is standing in is unmarked, and a cyclist whose line
## reaches her is marked while one passing wide of her is not.
##
## **A thing already landing on her with nothing about to change carries no caret.** The caret is the
## thing's gain above what it lands now (`expected_impact_at()`), which is nothing for a still thing
## beside a still mother; the halo reports what has landed from the moment she is in its field, and
## the caret marks what she can still change. The one exception is a pursuer whose catch is a stop (the
## man a patrol car lets out), whose stop is counted whole while he is about to land it.
##
## **And a thing nobody can see yet carries none**: a car on its way out of the tunnel has its caret from when its nose is
## out of the dark (`Overhangs.hides()`).
func _wants_a_mark() -> bool:
	return event.source().caret_strength() > 0 and not _is_hidden

## The share of its peak (`EventInstance.peak()`) the event emits right now, 0..1, or 1 for a row
## with no field: how hard the mark is breathing, and what a family's own picture swells with.
##
## **The mark breathing is the one thing the ring did that a symbol does not get for free**, and it
## is load-bearing: a pulsing event can be timed and slipped past between beats, and a mark that
## sat there at a constant size would turn the pulse envelope from something to play against
## into something random.
func _share_of_its_peak_now() -> float:
	if event.peak() <= 0.0:
		return 1.0
	return clampf(event.current_intensity() / event.peak(), 0.0, 1.0)

## Whether the mark is off the screen for this part of its flash, for an event that is still in
## its warning when `warning` (`EventInstance.is_telegraphing()`, asked once by the caller). The
## flash is one of the phase's two channels, the hollow caret the other: it runs while the event is
## telegraphing and takes the mark off the screen for part of every beat (`_draw_mark()`), so it is
## part of the picture, and of the redraw key, rather than of the mark's size.
func _mark_is_flashed_off(warning: bool) -> bool:
	return warning and fmod(event.age() * EventPictures.MARK_FLASHES_PER_SECOND, 1.0) > 0.55

## What colour the mark is, and it means exactly one thing: **how bad this is.**
##
## **Colour is the wrong channel for a *phase*.** Amber while telegraphing and red once live is a
## good sentence and a cue nobody can read, because of **streaming**: `EVENT_STREAM_RADIUS` is 900px
## and no telegraph in the catalogue is longer than four seconds, so all but the `AHEAD_OF_PLAYER`
## rows finish telegraphing before they are anywhere near the screen. In play that makes amber mean
## *near* and red mean *far*, which is a colour carrying no information and being read as something
## else.
##
## **Follows the strength its source's caret computed, not whether the row ends the day**: doubled
## red means lethal, and not every lethal thing carries a caret
## (M93-the-caret-is-chosen-by-expected-impact). A row that ends the day reads doubled red exactly
## when its own current course would put her inside the radius that ends the day —
## `will_be_lethal()` — and reads amber like anything else the rest of the time: a robber waiting in
## an alley she is not in carries no mark at all until he stands up and comes.
##
## So the colour is the scale, and the **flash** and the **hollow caret** — visible whether or not
## she was there when the event started — are what say it has not happened yet. See `_draw_mark`.
func _mark_colour() -> Color:
	return Palette.MARK_LETHAL if event.source().caret_strength() == 2 else Palette.MARK_COSTLY

## A caret over anything worth looking at, breathing with what it is currently emitting, on
## `canvas`: the event's own, or the node that carries it over a figure's parts.
##
## What is deliberately *not* here: any drawing of where the danger reaches. Nothing draws a field.
func _draw_mark(canvas: CanvasItem) -> void:
	if not _wants_a_mark():
		return
	# **The phase has two channels**, both properties of the mark rather than of a moment she had
	# to be present for: while the event is still in its warning — *this has not happened yet* — the
	# caret flashes, which is read over time, and is hollow, which one glance or a still frame reads;
	# once it has started it is steady and filled. The colour cannot carry the phase, because a
	# telegraph is usually over before the event is on screen. One answer serves both channels.
	var warning := event.is_telegraphing()
	if _mark_is_flashed_off(warning):
		return

	var swell := _share_of_its_peak_now()
	# Never all the way to nothing: between beats the mark shrinks, it does not vanish, or a
	# pulsing event would read as flickering in and out of existence.
	var scale := 0.55 + 0.45 * swell
	var width := EventPictures.MARK_WIDTH * scale
	var at := _mark_foot() - Vector2(0.0, EventPictures.MARK_HEIGHT + 10.0 * swell)
	var tips: Array[Vector2] = [at]
	if event.source().caret_strength() == 2:
		# Doubled, so lethal reads at a glance and never has to be told apart by hue. Filled, the
		# upper chevron is drawn over the lower; hollow, the lower is drawn last, or the upper's tip
		# would land in the middle of the lower one.
		var upper := at - Vector2(0.0, width * 0.85)
		if warning:
			tips.push_front(upper)
		else:
			tips.push_back(upper)
	for tip in tips:
		_drawer.caret(canvas, tip, width, _mark_colour(), warning)

## The place on the ground, in the event's own space, that the caret stands over: its own node's, lowered with a picture
## that is drawn below it (`_picture_drop_now()`).
func _mark_foot() -> Vector2:
	return Vector2(0.0, _picture_drop_now())

## The rectangle, in the event's own space, the caret `_draw_mark()` would draw this frame — its one
## or two chevrons at their swell, outline included — or an empty one when no mark is wanted. The
## same arithmetic the drawing does, so a test can ask what is actually drawn.
func mark_rect() -> Rect2:
	if not _wants_a_mark():
		return Rect2()
	var swell := _share_of_its_peak_now()
	var width := EventPictures.MARK_WIDTH * (0.55 + 0.45 * swell)
	var at := _mark_foot() - Vector2(0.0, EventPictures.MARK_HEIGHT + 10.0 * swell)
	var top := at.y - width * 0.8
	if event.source().caret_strength() == 2:
		top -= width * 0.85
	var outline := 1.0
	return Rect2(at.x - width - outline, top - outline, (width + outline) * 2.0,
			at.y + width * 0.5 + outline - (top - outline))

## The rectangle, in the event's own space, of what it draws this frame: its picture (the box of
## every picture its look can draw, since which view is drawn turns with its heading), its shadow at
## its feet and the long one of somebody drawn from a model, its danger caret as `_draw_mark()` would draw it now (`mark_rect()`, which asks the
## event's own projection of her), and a picture that reaches past its footprint (`_front_box()`, a
## street fire's whole burning front and smoke). What `tests/test_no_pop_in.gd` checks against the
## view on a thing's first frame: the caret is measured from the drawing's own numbers, not from
## `EventFootprints.footprint_of()`'s worst case, so a footprint that leaves it out fails there.
##
## **Public though no game class calls it, because nothing else can say what the first frame
## covers.** The suites that read it confirm that a thing that arrives is wholly off the screen on
## the frame it exists, and the extent they need is the union of the pictures, the shadow, the
## caret and the halo margin: the caret is drawn straight onto the event, or onto a node of the look's
## own over a figure drawn in parts (`Sprites.draw_caret()`),
## and a headless run draws no pixels, so no recording drawer holds it, and the pictures a drawer
## does hold are the ones named by the look's view for that heading rather than the worst case a
## thing that turns can reach. The look is what knows all of it, which the game asks only in
## pieces (`_drawn_reach()`, `mark_rect()`).
func drawn_rect_now() -> Rect2:
	var rect := event.drawn_box()
	for picture in EventPictures.family_sources(_look.picture()):
		var size := EventPictures.native_size(picture)
		if size.x > 0.0 and size.y > 0.0:
			rect = rect.merge(Rect2(-size.x * 0.5, -size.y, size.x, size.y))
	var shape := event.ground_shape()
	if _look.casts_a_shadow() and shape != null:
		var r := _body.obstructs_within() if _body.has_a_body() else shape.rounding_radius()
		rect = rect.merge(Rect2(-r, -r, r * 2.0, r * 2.0))
	var trail := _look.trails_behind()
	if trail > 0.0 and EventPictures.trails_along_its_heading(_look.picture()):
		# Figures strung out behind it any way round: the box any of them can stand in.
		rect = rect.grow(trail)
	elif trail > 0.0:
		var behind := trail if _heading_is_west() else -trail
		rect = rect.merge(Rect2(Vector2(minf(behind, 0.0), -8.0),
				Vector2(absf(behind), 6.0)).grow(1.0))
	rect.position.y += current_bob()
	var figures := EventPictures.modelled(_look.picture())
	for figure in figures:
		# On the ground whatever the bob lifts, and anywhere along a trail he stands on.
		rect = rect.merge(EventFootprints.wherever_he_stands(event.row(), figure.box()).grow(trail))
	if event.rim() != null:
		rect = rect.grow(EntityHalo.HALO_MARGIN)
	var mark := mark_rect()
	if mark.has_area():
		rect = rect.merge(mark)
	var front := _front_box()
	if front.has_area():
		rect = rect.merge(front)
	for figure in figures:
		rect = rect.merge(EventFootprints.wherever_he_stands(event.row(), figure.shadow_box()).grow(trail))
	return rect

## Draws the body onto `canvas`: the event itself for the ordinary frame, or `EntityHalo` once per
## ring offset to trace the silhouette.
func draw_body(canvas: CanvasItem) -> void:
	_draw_figure(canvas)

## What this family draws for its row, on `canvas`. Nothing here: a row with no picture of its own
## in the world (`NONE`; `BURNT_SHELL`, which is drawn on the building it stands against; and
## `EXPLOSION`, drawn only in its badge).
func _draw_figure(_canvas: CanvasItem) -> void:
	pass

## A shadow and a sprite, facing the way it is going. What most looks are, and having it once is
## what keeps a dozen near-identical three-line functions from existing.
##
## `picture_b` is `mouse`'s own second frame, read off `gait_is_stepping()` when given; `""` for
## everything else this draws (`skip`, and `mouse` before its own dash starts), which keeps every
## other caller exactly as it was.
func _draw_simple(picture: String, canvas: CanvasItem,
		picture_b: String = "") -> void:
	_draw_body_shadow(canvas)
	var drawn := picture_b if not picture_b.is_empty() and gait_is_stepping() else picture
	_drawer.stand(canvas, drawn, Vector2.ZERO, Vector2.ZERO,
			_heading_is_west())

## Where a car's picture is anchored for `Sprites.draw_standing`, which bottom-centres it — a car
## that drives, the patrol car or the fire engine (`EventPictures.is_anchored_over_its_body()`):
## **the drawn content's bottom edge lands on the southernmost point of its body**, the crowd car's
## own registration rule (`CarLook.body_anchor()`), because every view is a standing elevation whose
## bottom row is the car's nearest ground contact. The body is its `shape`, a capsule centred on the
## node and laid along the heading (`EventDef.drives()`), so its southern reach is its spine's half
## length (`GroundShape.spine_half_length()`) times `|heading.y|` plus its rounding
## (`GroundShape.rounding_radius()`), or, for a car at its real size, what its ground reaches at that heading
## (`VehicleFootprint.southern_reach()`) — plus the view's own canvas margin (`EventPictures.canvas_margins()`), and the picture
## sits over the body she walks into rather than standing in front of it. Read off the live
## heading rather than the quantised view, the crowd car's reason: the body turns continuously as a
## car rounds a corner, and a picture anchored on the view would jump at every sector boundary. The
## caret over it is lowered by the same amount (`_picture_drop_now()`).
func body_anchor(view: String) -> Vector2:
	return Vector2(0.0, _south_reach()
			+ float(EventPictures.canvas_margins(_look.picture()).get(view, 0.0)))

## How far below its node this event's picture meets the ground: its body's southern reach for a car
## drawn over its body (`body_anchor()`), zero for every other row, which stands on its node.
func _ground_line() -> float:
	if not EventPictures.is_anchored_over_its_body(_look.picture()) or event.ground_shape() == null:
		return 0.0
	return _south_reach()

## The southern reach of its body, a capsule laid along `EventInstance.solid_axis()`: its spine's
## half length times `|axis.y|` plus its rounding.
func _south_reach() -> float:
	if event.vehicle_ground() != null:
		return event.vehicle_ground().southern_reach(event.solid_axis())
	var shape := event.ground_shape()
	return shape.spine_half_length() * absf(event.solid_axis().y) + shape.rounding_radius()

## How far below its own node the event's picture is drawn this frame — a car's
## `body_anchor()`, zero for every other row — so the caret over it stands the same height
## above the picture as it does over anything else.
func _picture_drop_now() -> float:
	if not EventPictures.is_anchored_over_its_body(_look.picture()) or event.ground_shape() == null:
		return 0.0
	return body_anchor(EventPictures.EIGHT_VIEW_BY_SECTOR[_view_sector]).y

func _draw_eight_view(by_view: Dictionary, heading: Vector2, canvas: CanvasItem,
		side_faces_west := false, by_view_b: Dictionary = {}, draw_shadow := true,
		at := Vector2.ZERO) -> void:
	var wheels_by_view: Dictionary = EventPictures.WHEELS_BY_LOOK.get(_look.picture(), {})
	var grounded := at
	if not wheels_by_view.is_empty():
		grounded = at + Vector2(0.0, -current_bob())
	if draw_shadow:
		_draw_body_shadow(canvas, grounded)
	var view := select_view(heading)
	var mirror := is_mirrored()
	if view == "side" and side_faces_west:
		mirror = not mirror
	var picture: String = by_view[view]
	if not by_view_b.is_empty() and gait_is_stepping():
		picture = by_view_b[view]
	var wheels: String = wheels_by_view.get(view, "")
	var behind := wheels in EventPictures.WHEELS_BEHIND_THE_BODY
	if not wheels.is_empty() and behind:
		_drawer.stand(canvas, wheels, grounded, Vector2.ZERO, mirror)
	_drawer.stand(canvas, picture, at, Vector2.ZERO, mirror)
	if not wheels.is_empty() and not behind:
		_drawer.stand(canvas, wheels, grounded, Vector2.ZERO, mirror)

## Which way the waiting posture faces: her, whenever a caller has told the event where she is
## and **nothing built stands between them** (`EventInstance.sight_line_to_her()`, the test his
## notice asks), since she is the one thing worth turning toward before he has actually noticed
## her — `EventPursuit`'s own `is_waiting()` branch does not turn the event until she is inside
## `EventDef.notice_within()`, see that function's doc. With a building between them he has not
## seen her, so he does not visibly track her round the corner, since noticing needs a clear
## line (inbox #648 in leafy-puffin): he keeps the facing he was sited with, which is also the
## harmless default a data-level rig with no player position gets.
func robber_waiting_heading() -> Vector2:
	var toward := event.sight_line_to_her()
	return toward if toward != Vector2.ZERO else event.facing_now()

## Whether the mast is in the silent, amber-lamped warning that opens every broadcast cycle right
## now — `Tuning.MAST_FIRST_DAY`'s own "a 3s telegraph, a 22s period", read off `age` because a
## mast's `age` **is** the city's broadcast clock (`EventStreaming`'s own, carried in at
## every `restore()`), not a per-instance clock that started whenever she happened to walk up.
## That is what makes the telegraph repeat every period rather than firing once at creation the way
## `is_telegraphing()` does for an ordinary row, and what keeps two masts met minutes apart in the
## same phase of it. `current_intensity()`'s own cosine pulse is untouched by this — the field
## keeps swelling and fading on the same clock; this only decides the lamp and the arcs.
func mast_is_telegraphing_now() -> bool:
	if event.pulses_every() <= 0.0:
		return false
	return fmod(event.age(), event.pulses_every()) < event.telegraphs_for()

## Where a protest points (`EventInstance.where_its_placards_point()`), or `Vector2.INF`, nothing
## to point at.
func _protest_objective() -> Vector2:
	return event.where_its_placards_point()

## Which way a mobile event is travelling, for art that has a front and a back. A
## stationary event never flips.
func _heading_is_west() -> bool:
	return event.facing_now().x < 0.0

## Advances `_view_sector` from `heading` and returns the view name to read out of whichever
## family's own `_BY_VIEW` table is live — `WalkerLook.picture()`'s own shape, copied
## rather than shared since an event and a walker have no common base to hang one field on. No
## idle floor of its own: every `heading` a caller below feeds in is already a unit vector that is
## never actually zero — a moving actor's heading is only ever overwritten by an actual step or
## an actual notice, and a stationary one's is its own fixed siting — the same reason `Stroller`
## never passes one either (`EightDirection.update()`'s own doc). Safe to call more than once a
## frame with the same heading: `EntityHalo` redraws `draw_body()` once per ring, and asking
## `EightDirection.update()` twice from the same starting sector always answers the same way.
func select_view(heading: Vector2) -> String:
	_view_sector = EightDirection.update(_view_sector, heading)
	return EventPictures.EIGHT_VIEW_BY_SECTOR[_view_sector]

## Whether the view `select_view()` last gave is drawn mirrored (the west half of the sectors, which
## reuse the east half's pictures): read by every family that draws an eight-view picture.
func is_mirrored() -> bool:
	return EightDirection.is_mirrored(_view_sector)

## Draws `texture` so its own ground anchor lands at `at` (local space, default the body's own
## origin) — `Sprites.draw_standing`'s bottom-centre assumption is wrong for this kit: a boom
## gate's anchor sits between its two posts rather than under the middle of the canvas, and the
## hut's doorway is a few pixels short of the canvas's own bottom edge. No mirroring, unlike
## `Sprites.draw_standing` — nothing in the kit that draws this way ever needs to flip.
func _draw_at_anchor(canvas: CanvasItem, picture: String, anchor: Vector2,
		at: Vector2 = Vector2.ZERO) -> void:
	_drawer.paint(canvas, picture, Rect2(at - anchor, EventPictures.native_size(picture)))

# ------------------------------------------------------------- the drawing nodes ---
# A long picture is drawn in slices that sort against her one by one, and a roadblock's band stands
# as a node of its own (`SpreadLook`, `RoadblockLook`). The event builds, attaches, moves and lets
# go of them through these, at the moments its own node is made, enters and leaves the tree; a look
# with none does nothing.

## Faces the picture along `heading` with no hold from an earlier view, for a fresh placement.
func face(heading: Vector2) -> void:
	_view_sector = EightDirection.nearest(heading)

## Takes how the event stands on its street: handed as the event is set up, and again each time
## it is moved to other ground, where its pieces and its spread lie differently.
func stand_as(stance: BodyStance) -> void:
	_stance = stance
	_driven_pieces = []

## Builds the drawing nodes, once, when the event is made.
func build_nodes() -> void:
	pass

## Builds the drawing nodes again for an event put back into the tree after they were let go.
func enter_tree() -> void:
	pass

## Keeps the drawing nodes where the body is, shown while the event is, and redrawn when asked.
func move_nodes(_redraw := false) -> void:
	pass

## Lets go of the drawing nodes that stand beside the event in the world, for an event leaving the tree. A child of the
## event goes out and comes back with it, the caret's node (`MarkNode`) among them.
func release_nodes() -> void:
	pass

## The band a roadblock's barrier stands as, or null.
func band_node() -> Node2D:
	return null

## What a rim around the event's own picture stands behind instead of the event, or null for the
## event itself.
func rim_holder() -> Node2D:
	return null

## Draws a roadblock's band at `at` on `canvas`; nothing for any other look.
func draw_the_band(_canvas: CanvasItem, _at: Vector2) -> void:
	pass

## Whether a drawing node of its own can be on the screen when the event's feet are not.
func _shows_its_nodes(_reach: Rect2) -> bool:
	return false

## The frame its clock is on for the moving layers of a partly animated picture (`EventScenery`),
## and whether they are shown, on a look that has them: asked on every drawn frame the event is in
## the box (`redraw_if_the_picture_changed()`).
func _update_scenery() -> void:
	pass

## Whether anything of the event is shown: it is drawn at all (not `--skip events`) and it is not
## gone. What a drawing node of its own (a slice, a figure's layers) is shown by.
func _shows_anything() -> bool:
	return not (_skip_draw or event.is_gone())

## A picture that reaches past the event's footprint, such as a street fire's burning front.
func _front_box() -> Rect2:
	return Rect2()
