class_name CrowdAgent
extends LaneMover
## One person or one car, going about its business.
##
## An agent is not an event. An event is authored, telegraphed and held to the fairness
## contract; an agent is traffic, and the player is expected to walk around it rather than
## be warned about it. What the two share is the *source*: each composes an `ExcitementSource`
## (`mood()`, a `CrowdExcitement` here), so nothing pushes a value at the baby and the crowd
## composes with the events by plain addition.
##
## The lane movement is `LaneMover`'s; this is the crowd member on top of it: its excitement, the
## rim and the caret drawn on it, the jolt a contact or a horn leaves, and the drawing.

## Where a car's own caret sits, and how big it is. Matched to `EventInstance`'s so the two carets
## are the same cue rather than two similar ones; it is drawn over the car's roof (`CarLook.caret_height()`),
## and `HIGHEST_MARK` is as high as that is for any heading.
const MARK_WIDTH := 15.0
const HIGHEST_MARK := 58.0

## The coat or paint colour, rolled from its look's palette as it is placed.
var _colour := Color.WHITE

## The colour `_dress()` rolled, which a look may dress the agent over (`AgentLook.paint()`) and which stays
## underneath when it does.
var _rolled := Color.WHITE

## What this agent is dressed in, the colour its picture is drawn in.
func clothing_colour() -> Color:
	return _colour

## The world rect its picture is counted as filling: from its position north, and half its width
## either side (`WalkerLook.entry_clearance()`). A striding shoe lands up to 7px south of it.
func picture_box() -> Rect2:
	var half_width := _look.entry_clearance(false)
	var height := _look.entry_clearance(true)
	return Rect2(position - Vector2(half_width, height), Vector2(half_width * 2.0, height))

## `--skip crowd`, handed in by the `Crowd` that makes this agent: `_draw()` returns before
## drawing anything.
var _skip_draw := false


## Whether the player is touching this agent now (`touching`).
func is_touched() -> bool:
	return touching

## Notes that the player is touching this agent, or no longer is.
func be_touched(now: bool) -> void:
	touching = now

## Has this agent draw nothing (`--skip crowd`), or draw again.
func skip_drawing(now: bool) -> void:
	_skip_draw = now
	if _shadow != null:
		_shadow.visible = not now

## This body as the thing that charges the baby (`CrowdExcitement`): its jolt, its field, its caret.
## The live object rather than a copy, since the crowd's own loops (`CrowdSources`, `Crowd._horn()`)
## ask it of every agent every tick.
func mood() -> CrowdExcitement:
	return _excitement

## True while the player is touching this agent. Owned by `Crowd`, and the reason it exists is
## that a contact is not instantaneous: she walks faster than a pedestrian does, so a person
## bumped from behind stays inside the contact radius for the better part of a second. Without
## it the contact re-fires every frame and one person costs what a crowd should.
var touching := false

## This body as a thing that charges the baby (`CrowdExcitement`): its field, the jolt a contact or
## a horn leaves and its share of the field, its clock, its ledger of what it has landed, its
## projection and its caret's strength. `ExcitementHalo` tells it once a frame where she is, while it
## can matter to her (`CrowdExcitement.has_anything_for()`), which is the one channel by which a body
## in the crowd hears her, whether or not it is near a road.
var _excitement := CrowdExcitement.new(self)

## The sector, flip and third term currently drawn, so a redraw only happens when one of them
## changes. The third is the frame of the walk for a walker, and for a car the step of its wheels with
## its body's bob (`RollingWheels.drawing()`) — what each kind draws that moves without the sector
## moving.
##
## **This is the quantised half of what the drawing reads, and a car has a continuous half too** —
## `_drawn_heading` below. See `end_the_frame()`.
var _picture := Vector3i(-1, -1, -1)
## The live heading a car's picture was last drawn at, quantised by `CarLook.HEADING_STEPS` — the other
## half of the redraw key. Always `Vector2i.ZERO` for a walker, whose drawing reads no heading at
## all: its own picture is the sector, the mirror and the frame of the walk and nothing else.
var _drawn_heading := Vector2i.ZERO
## Whether this car's own caret was up last frame, so it gets one redraw to come off with.
var _was_marked := false
## True while what this agent shows is not being kept current because none of it can be on the
## screen (`CrowdView.drawn_box()`), so the first frame it is back in the box redraws it whatever the key says.
var _picture_is_stale := false
## Whether what this agent shows changes between two ticks and some of it may be seen, so that
## `_process()` draws it anew in every drawn frame (`AgentLook.changes_between_ticks()`).
var _drawn_every_frame := false

## The rim `ExcitementHalo` lights on this body (`SourceRim`), handed to its source: built on its
## first nonzero glow and given back once faded, so only the handful `ExcitementHalo.MAX_SOURCES`
## picks ever holds one.
var _rim := SourceRim.new(_build_rim)

## Everything this agent's own drawing can cover, relative to its position — what
## `end_the_frame()` asks `CrowdView.drawn_box()` about, its long shadow to the west and the south
## included, which is therefore there as the agent comes into view. `ENTRY_PICTURE_ROOM` either side, and
## above that a car's doubled caret at its tallest (`_draw_mark()`): the upper chevron's top stands
## `HIGHEST_MARK + 10 + 1.65 × MARK_WIDTH` above the node, about 93px, with its outline's width on top.
const DRAWN_REACH := Rect2(-ENTRY_PICTURE_ROOM, -(HIGHEST_MARK + 10.0 + MARK_WIDTH * 1.65 + 4.0),
		ENTRY_PICTURE_ROOM * 2.0, HIGHEST_MARK + 10.0 + MARK_WIDTH * 1.65 + 4.0 + ENTRY_PICTURE_ROOM)

## Asks for a redraw when what this agent is showing has actually changed, and answers whether it
## had to be redrawn for this tick.
##
## Moving a Node2D does not invalidate its draw list — the transform is applied when it is
## replayed — so an agent only redraws when its picture actually changes. At this population that
## is the difference between five hundred redraws a frame and a handful.
##
## **And only while any of it can be on the screen** (`CrowdView.drawn_box()`, `DRAWN_REACH`). Most
## of the crowd is off screen, and those agents were most of the redraws and every car's caret
## projection. **Off the screen the key is not worked out**: only what the look's next picture goes by
## is kept (`AgentLook.advance_unseen()`, `AgentLook.goes_unseen()`), so an agent coming back into the
## box faces the way it would have, but for a tick now and then, and redraws once on that frame whatever
## the key says. A walker's stride and what he does while he stands (`StandingMotion`) pause off the
## screen: he goes on from where he was last seen, and one who has stopped since comes in with both feet
## down, looking ahead.
##
## **A term missing from the key is a frozen picture rather than a crash**, the same rule
## `EventLook.redraw_if_the_picture_changed()` states for the catalogue's own gate — so the key
## has to name every time-varying thing the look draws and not a plausible subset. A walker's
## drawing is the sector, the mirror and the frame of the walk, all three quantised (`AgentLook.picture()`).
## A car's third term is the step of its wheels with its body's bob instead, which moves once in eight
## pixels of road while nothing else about a car in a lane does.
## **A car's drawing also reads its live heading, twice**:
## `CarLook.body_anchor()` registers the picture on its nearest tire's ground line, 13.9 px south of the
## node heading across the screen and 22.5 heading up it, and `CarLook.cast_on()` lays the long shadow on
## that same line. Both are continuous through an arc while the sector is not, so `CarLook.heading_key()`
## carries the live heading too. A key made only of the quantised half leaves a car that has turned wearing the
## anchor it last had at a sector boundary — up to 22.5 degrees back, which lands an east- or west-bound car's
## picture about nine pixels south of its own body for the rest of its run in that lane — while
## `EntityHalo`, which re-traces the body every frame it is drawn, stands where the car belongs.
##
## **It runs on the physics tick, at the end of the agent's step, and next to nothing of the crowd is left
## to a drawn frame.** Everything the key reads (the velocity, the gait, the bob, the heading, the
## excitement's caret) changes only on a tick, and an interpolated node replays the list it was last
## drawn with wherever the frame puts it, so a drawn frame between two ticks has nothing to redraw.
## The one thing that moves between ticks is the camera, and the drawn box's margin
## (`DrawnView.MARGIN`, two tiles) is far wider than it moves in a tick. **Two things are the exception,
## and `_process()` redraws them in every drawn frame**: a marked car's caret while its horn runs, and
## somebody walking on the screen, whose steps are more pictures than there are ticks
## (`AgentLook.changes_between_ticks()`).
##
## Overrides LaneMover.end_the_frame.
func end_the_frame(delta: float) -> bool:
	# The clocks only a crowd member keeps, its excitement's clock and the seconds of agitation a
	# contact or a horn left, run here because every tick that is not skipped ends here.
	_excitement.advance(delta)
	# Off screen nothing is redrawn and no caret is projected: the picture is left as it was, and
	# the first frame any of it (`DRAWN_REACH`) is back inside the box the screen shows
	# (`CrowdView.drawn_box()`) redraws it from what it is now, caret included, which is before the
	# margin has let any of it onto the screen. An agent with no view, or out of the tree, is always
	# drawn: a hand-built rig has no screen to be off.
	var has_a_screen := _view != null and is_inside_tree()
	var covers := Rect2()
	if has_a_screen:
		covers = Rect2(global_position + DRAWN_REACH.position, DRAWN_REACH.size)
	if has_a_screen and not _view.drawn_box().intersects(covers):
		_look.goes_unseen()
		_picture_is_stale = true
		_drawn_every_frame = false
		return false
	# Whoever may be seen takes the whole step, from the next tick on.
	end_the_plan()
	var picture := _look.picture(velocity())
	var drawn_heading := _look.heading_key()
	var changed := _picture_is_stale or picture != _picture or drawn_heading != _drawn_heading
	_picture = picture
	_drawn_heading = drawn_heading
	_picture_is_stale = false
	_drawn_every_frame = _look.changes_between_ticks() \
			and (not has_a_screen or _view.shown_box().intersects(covers))
	if _drawn_every_frame:
		# Left to `_process()`, which runs after the tick and before anything is drawn: a redraw asked for
		# here would be drawn at the end of the tick, and drawn over by that one.
		set_process(true)
		return changed
	if changed:
		# What this redraw puts up is the mark as it stands now — the same answer `_draw()` asks
		# for, cached against the clock — so a mark that drops on the next frame is taken off.
		_was_marked = _carets and _excitement.caret_strength() > 0
		queue_redraw()
		_cast_shadow()
		return true
	# A marked car draws a caret that can breathe with its own horn, and a projected approach
	# can change its strength frame to frame with nothing else about the picture moving. The
	# one frame after the mark comes down is what takes the caret off again.
	if _carets and (_excitement.caret_strength() > 0 or _was_marked):
		_was_marked = _excitement.caret_strength() > 0
		queue_redraw()
		return true
	return false

## Overrides LaneMover._is_unseen.
func _is_unseen() -> bool:
	return _picture_is_stale

## Overrides LaneMover._ends_the_frame_unseen.
func _ends_the_frame_unseen(delta: float, drawn: Rect2) -> bool:
	_excitement.advance(delta)
	return not drawn.intersects(Rect2(position + DRAWN_REACH.position, DRAWN_REACH.size))

## Overrides LaneMover._ready.
func _ready() -> void:
	super._ready()
	set_process(false)
	_shadow = GroundShadow.under(self, _atlas)
	if _shadow != null:
		# `--skip crowd` measures a frame with the crowd's drawing gone, its shadows included.
		_shadow.visible = not _skip_draw
		if _shape != null:
			_look.picture(velocity())
		_cast_shadow()

## Draws anew, at the screen's rate, what changes between two ticks: somebody walking on the screen, in the
## picture of the step that belongs where the engine draws them now, their shadow with them; and a marked
## car whose horn is still running, for its caret's breathing (`_draw_mark()`). Stops itself once there is
## neither. A car's wheels and bob are drawn on the tick (30 times a second): redrawing every car on every
## frame would cost the per-frame work the crowd's step on the tick gave up.
func _process(_delta: float) -> void:
	if _drawn_every_frame:
		_look.show_between_ticks(DrawnStep.into_the_tick(self))
		queue_redraw()
		_cast_shadow()
		return
	if not _excitement.is_startled():
		set_process(false)
		return
	queue_redraw()

## Builds this body's rim from its look, which a new kind changes.
func _build_rim() -> EntityHalo:
	var halo := EntityHalo.new(_look.draw_body, _look.bob)
	add_child(halo)
	return halo

## This car has hit another one in a junction. It stops dead and sounds off, and then pulls away
## again on its own — `_cruise` is untouched, so recovery is the ordinary acceleration.
##
## The startle is what makes it *loud where it happened* rather than a number written at the baby;
## see `Crowd._collide_in_the_box` for why a collision is this and not a catalogue row. Already
## being startled is enough to skip it, which is the same hysteresis a contact uses: a pair sitting
## inside each other for half a second must cost one crash, not thirty.
func crashed_into() -> void:
	if _excitement.is_startled():
		return
	_speed = 0.0
	_excitement.startle(Tuning.CAR_HORN_INTENSITY, Tuning.CAR_HORN_DURATION * 2.0,
			Tuning.CAR_HORN_INNER_RADIUS, Tuning.CAR_HORN_OUTER_RADIUS)

# ---------------------------------------------------------------- drawing ---

## How this agent is drawn, installed with its kind (`_take_kind()`): a `WalkerLook` or a
## `CarLook`. Everything the drawing differs on between the two kinds asks it.
var _look: AgentLook
## The baked atlas pages the crowd holds its group on (`AtlasLibrary`), handed by the crowd that
## makes this agent; the look draws its regions from it.
var _atlas: AtlasLibrary

## Hands this agent the atlas library its look draws from, once, as the crowd makes it.
func use_atlas(library: AtlasLibrary) -> void:
	_atlas = library

## Hands this agent where its world's frame stands over the street (`Overhangs`), as the crowd makes it. An agent
## handed none draws its caret on its own canvas everywhere.
func use_overhangs(over_the_street: Overhangs) -> void:
	_overhangs = over_the_street

var _overhangs: Overhangs = null
## The node the caret is drawn on over the world's frame, made the first time it is needed.
var _raised_mark: MarkNode = null

## The picture region `name` of the atlas this agent's look draws from.
func picture_region(name: StringName) -> AtlasTexture:
	return _atlas.region(name)

## Whether this agent's look is marked by a caret, kept here by `_kind_installed()` as a plain
## member because the redraw gate reads it every frame of every agent.
var _carets := false

## A walker unless it is made `agent_kind`: the crowd makes each agent of the kind it will
## place, and a hand-built agent of a suite is made one the same way. `setup()` and `setup_at()`
## take the kind again, which changes nothing for the kind already taken.
func _init(agent_kind := Kind.WALKER) -> void:
	super()
	_look = WalkerLook.new(self)
	_excitement.use_rim(_rim)
	_take_kind(agent_kind)

## A new kind brings its look; a walker's stride and a car's travelled ground start afresh with it.
##
## Overrides LaneMover._kind_installed.
func _kind_installed() -> void:
	_look = CarLook.new(self) if is_car() else WalkerLook.new(self)
	_carets = _look.carets()
	_excitement.take_kind(_kind)

## Overrides LaneMover.restart_the_picture.
func restart_the_picture() -> void:
	_look.restart()

## A tick nobody saw it on is told apart (`AgentLook.advance_unseen()`): the flag is still up on the
## tick it comes back on, and that tick's redraw follows.
##
## Overrides LaneMover.advance_the_picture.
func advance_the_picture(covered: Vector2) -> void:
	if _picture_is_stale:
		_look.advance_unseen(covered)
	else:
		_look.advance(covered)

## The coat, or the paintwork. Authored near-white and multiplied, the same trick the buildings use,
## so a crowd is not one silhouette in one colour ninety times over.
##
## Overrides LaneMover._dress.
func _dress() -> void:
	var palette := _look.palette()
	_rolled = palette[_rng.randi_range(0, palette.size() - 1)]
	# Read and not drawn from: what the look picks by it moves no later draw of this agent's, so a
	# day's crowd stands and walks where it would without it. The paint is rolled all the same, so a
	# car that dresses as a taxi leaves every other draw of its seed where it was.
	_look.dress(_rng.state)
	_colour = _look.paint(_rolled)

## The traffic brings the agent in again: a car is a taxi or not afresh, over the paint it rolled.
##
## Overrides LaneMover._come_in_anew.
func _come_in_anew() -> void:
	_look.come_in_anew(_rng.state)
	_colour = _look.paint(_rolled)
	# The key the redraw gate reads does not carry whether this is a taxi.
	queue_redraw()

## Overrides LaneMover._entry_picture_clearance.
func _entry_picture_clearance() -> float:
	return _look.entry_clearance(_vertical)

## The shadow of this agent, a child drawn on the shadow layer from its picture
## (`GroundShadow`) rather than by `_draw()`, so the halo's ring, which traces
## `AgentLook.draw_body()`, never draws it: the shadow is the ground under the thing, not the thing,
## and a cue for what is charging her right now has nothing to say about it. Built in `_ready()`
## from the library the crowd hands; an agent handed none draws nothing and casts nothing.
var _shadow: GroundShadow = null

## Casts the shadow of the picture the look draws now (`AgentLook.cast_on()`), rendered from the same
## model. Called with every redraw of the body, so the two are of the same instant: a walker's shadow
## steps with the walk. A no-op when neither the picture nor its place changed, and while the agent has
## no shape yet (it is placed, and so shaped, before it enters the tree).
func _cast_shadow() -> void:
	if _shadow != null and _shape != null:
		_look.cast_on(_shadow)

## The polygons of this agent's shadow, on the ground under it and never lifted by the bob: the
## ovals of its look (`AgentLook.shadow_ovals()`) as filled polygons, which is how an object that is
## not drawn from the shadow page draws its own (`--polygon-shadows`).
func _draw_shadow_polygons() -> void:
	for outline in _look.shadow_outlines(Vector2.ZERO):
		draw_colored_polygon(outline, Palette.SHADOW)

## The ground this agent's shadow covers with it standing at `at`, asked of what draws it: its
## `GroundShadow`, or the look's ovals when it fills its own. Read by the debug view's shadow layer
## (`DebugLayers`) at the agent's own position.
func shadow_outlines(at: Vector2) -> Array[PackedVector2Array]:
	return _shadow.outlines(at) if _shadow != null else _look.shadow_outlines(at)

func _draw() -> void:
	if frame_timing != null and frame_timing.running():
		frame_timing.drew()
	# `--skip crowd`'s own probe (docs/DECISIONS.md, M124, "the desktop half", row (d)): returns
	# before anything is drawn, so a frame under the flag differs from an ordinary one by drawing
	# alone — the crowd's own motion, lanes and traffic negotiation keep running. `AgentLook.draw_body()` is
	# left alone rather than gated itself, since `EntityHalo` calls it too for a picked agent's own
	# ring, which is a different drawing than the ordinary frame this flag measures.
	if _skip_draw:
		return
	# Told to `Sprites` as well as to the canvas, for the reason `EventLook.draw()` gives: the
	# mirror inside `draw_standing()` sets an absolute matrix, so a west-facing car not handed the
	# lift would drop it.
	if _atlas != null and _atlas.draws_shadows_as_polygons() and shape().casts_a_shadow():
		_draw_shadow_polygons()
	var bob := _look.bob()
	if bob == 0.0:
		_look.draw_body(self)
	else:
		var lift := Transform2D(0.0, Vector2(0.0, bob))
		Sprites.set_base_transform(self, lift)
		draw_set_transform_matrix(lift)
		_look.draw_body(self)
		Sprites.set_base_transform(self, Transform2D.IDENTITY)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _carets or _raised_mark != null:
		_show_the_mark()

## Draws the caret on this car, or has the node over the world's frame draw it where something of the frame
## stands over the place it is drawn (`Overhangs`), so that nothing of the frame covers it. A car of which nothing is
## out of the dark in there yet has none (`Overhangs.hides()`).
func _show_the_mark() -> void:
	var shown := _carets and _excitement.caret_strength() > 0 \
			and not (_overhangs != null and _overhangs.hides(shape(), global_position, heading()))
	var over := shown and _overhangs != null and _overhangs.near(global_position) \
			and _overhangs.covers(_mark_room())
	if over and _raised_mark == null:
		_raised_mark = MarkNode.new(_draw_mark)
		add_child(_raised_mark)
		_raised_mark.lift(true)
	if _raised_mark != null:
		_raised_mark.visible = over
		_raised_mark.queue_redraw()
	if shown and not over:
		_draw_mark(self)

## The room the doubled caret takes at its tallest, in world px (`_draw_mark()`'s own arithmetic).
func _mark_room() -> Rect2:
	var top := _look.caret_height() + 10.0 + MARK_WIDTH * 1.65
	var bottom := _look.caret_height() - MARK_WIDTH * 0.5
	return Rect2(global_position + Vector2(-MARK_WIDTH, -top), Vector2(MARK_WIDTH * 2.0, top - bottom))

## The caret over a car, in the same two strengths `EventInstance` draws.
##
## The vocabulary's first row is *the entity itself carries most of it*, and the traffic is the
## easiest place to leave that undone: the caret is drawn by `EventInstance` and a car is not an
## event, so without this a lethal thing bearing down on the player produces a mark over **her**
## head and nothing anywhere else — the load-bearing cue paying for a warning it should only be
## adding to.
##
## **The honk is a consequence of this, not the rule it follows.** `Crowd._horn()` still sounds and
## still startles — that is what makes the jolt in `swell` below real noise on a real body — but a
## car projected onto her without ever coming close enough to trigger `_horn()`'s own tighter
## proximity gate is marked all the same: a car whose lane she is standing in is projected into
## her, on its current course, whether or not it has honked yet.
##
## Doubled and in `MARK_LETHAL` exactly when `mood().will_be_lethal()` says the strike box
## reaches her, because a car is exactly as lethal as a lethal event and being told apart by
## hue is what the doubling exists to avoid. **Breathes with the horn's own decay while one is running** —
## the one thing a ring does that a discrete symbol does not get for free — and holds full size
## the rest of the time, since a projected approach with no jolt running has no envelope of its
## own to breathe with.
##
## Drawn on `canvas`: this body's own, or the node that carries it over the world's frame (`_show_the_mark()`).
func _draw_mark(canvas: CanvasItem) -> void:
	var strength := _excitement.caret_strength()
	if strength <= 0:
		return
	# **Breathes on every drawn frame, not only on the tick.** The jolt runs down by a tick at a time,
	# and the swell is read a fraction of a tick further on (`Engine.get_physics_interpolation_fraction()`
	# of one tick) so the caret shrinks smoothly on a screen faster than 30 frames a second. This is
	# draw-only: nothing in the simulation reads it. `_process()` below redraws a marked car with a
	# jolt running, which is a handful of cars, and stops when the jolt does.
	var ahead := Engine.get_physics_interpolation_fraction() / float(Engine.physics_ticks_per_second)
	var swell := _excitement.jolt_swell_after(ahead)
	set_process(_excitement.is_startled())
	var scale := 0.55 + 0.45 * swell
	var at := Vector2(0.0, -(_look.caret_height() + 10.0 * swell))
	var colour := Palette.MARK_LETHAL if strength == 2 else Palette.MARK_COSTLY
	Sprites.draw_caret(canvas, at, MARK_WIDTH * scale, colour)
	if strength == 2:
		Sprites.draw_caret(canvas, at - Vector2(0.0, MARK_WIDTH * scale * 0.85),
				MARK_WIDTH * scale, colour)
