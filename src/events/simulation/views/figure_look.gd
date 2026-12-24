class_name FigureLook
extends EventLook
## A row drawn as one figure: the people and animals who walk, stand or sit by themselves (the
## mouse, the cat, the yeller, the neighbor, the dog walker, the loose dog, the
## cyclist, the charging dog, the chatting mother, the busker, the poster crews), the schoolchildren
## running as one pack behind their leader, the robber running down her sidewalk with a policeman
## after him, and the single pictures that stand on a spot (a skip, a food cart, a vent's steam, a
## crater, a loudspeaker mast).

## **Where each child of the schoolchildren's pack runs**: `(along, across)` px, the leader first,
## `-along` being how much of the ground the leader covered lies between it and the child
## (`EventTrail.place_back()`) and `across` how far to its side. However that ground bends, a child
## stands no further from the leader than `-along` and `across` and its weave together, which the
## last child keeps inside the look's `LookSpec.trails_behind()` (56px), as
## `tests/test_event_views.gd` holds.
const PACK_SLOTS: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(-13.0, 10.0), Vector2(-21.0, -9.0),
		Vector2(-31.0, 4.0), Vector2(-40.0, -12.0)]
## **Who runs behind the first figure of a row drawn as `look`**, where `PACK_SLOTS` puts a child: the
## other children, the policeman `trails` px behind the robber, nobody for any other.
static func followers(look: EventDef.Look, trails: float) -> Array[Vector2]:
	var behind: Array[Vector2] = []
	if look == EventDef.Look.SCHOOLCHILDREN:
		for i in range(1, PACK_SLOTS.size()):
			behind.append(PACK_SLOTS[i])
	elif look == EventDef.Look.STREET_CHASE:
		behind.append(Vector2(-trails, 0.0))
	return behind

## How far either side of a child, along the ground behind the leader, the way it runs is read,
## in px: a child is laid across that chord, so the pack takes a corner over this much ground either
## side of the corner rather than at its point, and a child on a half turn closes in onto the line
## and opens out again on the other side rather than jumping across it.
const PACK_BEND := 24.0
## The most a child behind the leader weaves across the pack, in px, and the ground one weave
## takes; the leader runs its own line, where its field is.
const PACK_WEAVE := 3.0
const PACK_WEAVE_EVERY := 40.0
## How much ground a child covers on one of its two running frames, in px, and how far apart down
## the pack the children's steps fall, as a share of one, so no two run in step.
const PACK_STEP := 16.0
const PACK_STEP_APART := 0.37
## The radius of the shadow each child puts down, in px.
const PACK_SHADOW := 4.0

## **How far either side of the policeman chasing the robber, along the ground the robber ran, the
## way he runs is read**, in px: he faces along that chord, so he takes a corner over this much
## ground either side of it, as a child of the pack does (`PACK_BEND`).
const CHASE_BEND := 24.0

## The ground the event covered (`EventTrail`), which the schoolchildren and the policeman chasing
## the robber stand along; null for every other figure, and for a look made round a fake event,
## whose followers then stand straight back behind its heading.
var _trail: EventTrail

## The robber of the street chase and the policeman who runs after him, as they are drawn.
var _robber := ModelledFigure.robber()
var _policeman := ModelledFigure.policeman()

## The man who walks up and down shouting.
var _shouter := ModelledFigure.shouter()

## Handed, as its event is set up, what every look is handed and the ground the event covered, none
## for a row whose look trails nothing along its heading (`EventBehaviours.compose()` makes it first).
func _init(owner: EventInstance, look: LookSpec, body: BodySpec, drawer: EventDrawer,
		skip_draw: bool, drawn_view: DrawnView, trail: EventTrail) -> void:
	super(owner, look, body, drawer, skip_draw, drawn_view)
	_trail = trail

## Overrides EventLook._draw_figure.
func _draw_figure(canvas: CanvasItem) -> void:
	match _look.picture():
		EventDef.Look.CAT:
			_draw_cat(canvas)
		EventDef.Look.MOUSE:
			_draw_eight_view(EventPictures.MOUSE_BY_VIEW, event.facing_now(), canvas, false,
					EventPictures.MOUSE_BY_VIEW_B)
		EventDef.Look.YELLER:
			_draw_shouter(canvas)
		EventDef.Look.NEIGHBOR:
			_draw_eight_view(EventPictures.NEIGHBOR_BY_VIEW, event.facing_now(), canvas, false,
					EventPictures.NEIGHBOR_BY_VIEW_B)
		EventDef.Look.DOG_WALKER:
			_draw_dog_walker(canvas)
		EventDef.Look.BUSKER:
			_draw_busker(canvas)
		EventDef.Look.LOOSE_DOG:
			_draw_loose_dog(canvas)
		EventDef.Look.SCHOOLCHILDREN:
			_draw_schoolchildren(canvas)
		EventDef.Look.STREET_CHASE:
			_draw_street_chase(canvas)
		EventDef.Look.CYCLIST:
			var rider := _rider_pictures()
			_draw_eight_view(rider[0], event.facing_now(), canvas, false, rider[1])
		EventDef.Look.CHARGING_DOG:
			var dog := _charging_dog_pictures()
			_draw_eight_view(dog[0], event.facing_now(), canvas, false, dog[1])
		EventDef.Look.CHATTING_MOTHER:
			_draw_chatting_mother(canvas)
		EventDef.Look.POSTER_CREW:
			if _drawn_by_its_parts(canvas):
				select_view(event.facing_now())
				_draw_body_shadow(canvas)
			else:
				var crew := EventPictures.POSTER_CREW_BY_VIEW_B \
						if idle_is_stepping(EventPictures.POSTER_CREW_PASTE_PERIOD) \
						else EventPictures.POSTER_CREW_BY_VIEW
				_draw_eight_view(crew, event.facing_now(), canvas)
		EventDef.Look.POSTER_CREW_SQUARE:
			# Sited with no pavement side to turn it, so `PlanBuilder.build()` leaves its facing at
			# due east and the row draws its `side` view unmirrored, every time — the same dead
			# branch `reversing_lorry` has above. The other four views exist so the family is
			# whole if anything ever does turn one.
			_draw_eight_view(EventPictures.POSTER_CREW_SQUARE_BY_VIEW, event.facing_now(), canvas)
		EventDef.Look.SKIP:
			_draw_simple(EventPictures.SKIP, canvas)
		EventDef.Look.FOOD_CART:
			_draw_simple(_food_cart_picture(), canvas)
		EventDef.Look.IMPACT_CRATER:
			_draw_crater(canvas)
		EventDef.Look.LANE_CRATER:
			_draw_at_anchor(canvas, EventPictures.LANE_CRATER, EventPictures.LANE_CRATER_ANCHOR)
		EventDef.Look.STEAM:
			_draw_simple(EventPictures.STEAM_B
					if idle_is_stepping(EventPictures.STEAM_BILLOW_PERIOD) \
							else EventPictures.STEAM, canvas)
		EventDef.Look.LOUDSPEAKER_MAST:
			_draw_mast(canvas)

## **The food cart's picture for the street it stands on**, so its long side lies along the kerb: its
## side on an east-west street, where its spread runs down the screen (`EventInstance.runs_vertically()`,
## read off the street by `BodyStance.lies_vertically_at()`), its end on a north-south one. The row
## never stands in a junction box, the one ground with no single street axis.
func _food_cart_picture() -> String:
	return EventPictures.FOOD_CART if event.runs_vertically() else EventPictures.FOOD_CART_END

## The two pedal frames a cyclist draws, `[by_view, by_view_b]`: the pelican's when the event is
## drawn as one (`is_drawn_as_a_pelican()`), the kid's otherwise. The one place the choice is read.
func _rider_pictures() -> Array[Dictionary]:
	if event.is_drawn_as_a_pelican():
		return [EventPictures.PELICAN_BY_VIEW, EventPictures.PELICAN_BY_VIEW_B]
	return [EventPictures.CYCLIST_BY_VIEW, EventPictures.CYCLIST_BY_VIEW_B]

## The charging dog's two frames for this stage, `[by_view, by_view_b]`, `by_view_b` empty for a
## still pose: sitting while it waits (`is_waiting()`), its alert while it stands for its notice
## (`is_standing_for_its_notice()`) or stares at her over something shut (`is_facing_her_shut_off()`), and the gallop otherwise — the charge, the day-3 dog's
## approach, and the trot away when it gives up. The one place the choice is read.
func _charging_dog_pictures() -> Array[Dictionary]:
	if event.is_waiting():
		return [EventPictures.CHARGING_DOG_RESTING_BY_VIEW, {}]
	if event.is_standing_for_its_notice() or event.is_facing_her_shut_off():
		return [EventPictures.CHARGING_DOG_ALERT_BY_VIEW, {}]
	return [EventPictures.CHARGING_DOG_BY_VIEW, EventPictures.CHARGING_DOG_BY_VIEW_B]

## The dog, and the lead it is no longer on.
##
## Read against `_draw_dog_walker()`, which draws the lead *taut between two bodies*: that is
## the span it owns and the reason to cross the street. Here the same lead trails on the ground
## behind one body, and the difference between the two pictures is the whole event.
func _draw_loose_dog(canvas: CanvasItem) -> void:
	var behind := Vector2(_look.trails_behind() if _heading_is_west()
			else -_look.trails_behind(), 0.0)
	_draw_body_shadow(canvas)
	# On the ground and slack, not held up at hip height. Nobody is holding it. The lead's own
	# offset stays a plain east/west span — a composite the picture underneath it does not own,
	# same as `_draw_dog_walker`'s taut one.
	canvas.draw_line(Vector2(0.0, -8.0), behind + Vector2(0.0, -2.0), Palette.OUTLINE, 2.0)
	var view := select_view(event.facing_now())
	var dog := EventPictures.dog_picture(view, gait_is_stepping(), gait_is_second_half())
	_drawer.stand(canvas, dog, Vector2.ZERO, Vector2.ZERO,
			is_mirrored())

## **The schoolchildren: five children strung out behind the leader** at `PACK_SLOTS`, **each where
## the leader stood** that much ground ago (`EventTrail`), so the pack runs round a corner the way the
## leader ran it and never swings round the leader in one frame (olive-hedgehog #598). Each child
## weaves across by the ground covered and its place down the pack, and is on its own running frame by
## the same; the two children's pictures alternate down the slots, a shadow under each, painted back to
## front. **The leader is drawn in the view of its heading and each child behind it in the view of the
## way it is running there**, so a child still coming up to a corner faces the way the leader went
## only once it has turned it. **Everything is a function of the ground covered**
## (`EventTrail.ground_covered()`), so a pack that has stopped is still, and the same ground draws the
## same pictures at the same places. **The halo goes round every child**, since the pack is one thing
## to her *(inbox #2737: "why is there only one kid with halo btw?")*: the rim's canvas is drawn as the
## event's own is, each child where it stands (the shadows are refused there, `_draw_shadow()`), and
## children who overlap share one outline, the rim lying behind them all.
func _draw_schoolchildren(canvas: CanvasItem) -> void:
	var view := select_view(event.facing_now())
	var mirror := is_mirrored()
	var covered := _trail.ground_covered() if _trail != null else event.path_travelled()
	var ways: Array[Vector2] = []
	var places := _pack_places(covered, ways)
	var order: Array[int] = []
	for i in places.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		return places[a].y < places[b].y or (places[a].y == places[b].y and a > b))
	for i in order:
		_draw_shadow(canvas, places[i], PACK_SHADOW)
	for i in order:
		var child_view := view
		var child_mirror := mirror
		if i > 0 and ways[i].length() >= 1.0:
			var sector := EightDirection.nearest(ways[i])
			child_view = EventPictures.EIGHT_VIEW_BY_SECTOR[sector]
			child_mirror = EightDirection.is_mirrored(sector)
		_drawer.stand(canvas, _pack_picture(i, child_view, covered), places[i], Vector2.ZERO,
				child_mirror)

## **Where each child of the pack stands**, in the event's own space, once it has covered `covered`
## px, and in `ways` the way each runs there. A child stands at its distance back along the ground
## the leader covered, laid across the chord of that ground `PACK_BEND` either side of it: on a
## straight run the chord is the heading and as long as the ground it spans, so the child stands
## square to it; round a bend the chord turns, and shortens, with the ground covered.
func _pack_places(covered: float, ways: Array[Vector2]) -> Array[Vector2]:
	var places: Array[Vector2] = []
	for i in PACK_SLOTS.size():
		var slot := PACK_SLOTS[i]
		var back := -slot.x
		var across := slot.y
		if i > 0:
			across += PACK_WEAVE * sin(TAU * covered / PACK_WEAVE_EVERY + float(i) * 1.7)
		var near := maxf(back - PACK_BEND, 0.0)
		var far := back + PACK_BEND
		var way := _way_back(back, PACK_BEND)
		ways.append(way)
		places.append(_ground_back(back) + way.orthogonal() / (far - near) * across)
	return places

## **The way a figure `back` px of ground behind the event runs there**: the chord of the ground the
## event covered `bend` px either side of it (no nearer than where the event stands now), as long as
## the ground it spans on a straight run and shorter round a bend.
func _way_back(back: float, bend: float) -> Vector2:
	return _ground_back(maxf(back - bend, 0.0)) - _ground_back(back + bend)

## Where the leader stood `back` px of ground ago, in the event's own space: along the ground it
## covered (`EventTrail.place_back()`), or straight back behind its heading with no trail.
func _ground_back(back: float) -> Vector2:
	if _trail == null:
		return -event.facing_now() * back
	return _trail.place_back(back) - event.global_position

## The picture child `index` of the pack is drawn in for `view`: the first child on the even slots
## and the second on the odd, each on the running frame its own step has reached.
func _pack_picture(index: int, view: String, covered: float) -> String:
	var second_frame := posmod(floori(covered / PACK_STEP + float(index) * PACK_STEP_APART), 2) == 1
	var by_view: Dictionary
	if index % 2 == 0:
		by_view = EventPictures.SCHOOLCHILD_A_BY_VIEW_B if second_frame \
				else EventPictures.SCHOOLCHILD_A_BY_VIEW
	else:
		by_view = EventPictures.SCHOOLCHILD_B_BY_VIEW_B if second_frame \
				else EventPictures.SCHOOLCHILD_B_BY_VIEW
	return by_view[view]

## **The street chase: the robber, and the policeman running after him** *(minty-hedgehog 13: "a
## robber being chased by the police")*. The robber stands at the event's place, where its field is,
## drawn in the view of its heading. **The policeman stands `LookSpec.trails_behind()` back along
## the ground the robber ran** (`EventTrail`), so at a turn he follows the path rather than a straight
## line through a building and never swings round the robber in one frame (olive-hedgehog #598); before
## the robber has run that far, back along the line he started on, which is further out of her
## sight. The policeman faces the way he runs there, read along the trail `CHASE_BEND` either side
## of him. **Each runs by the ground he has covered** (`EventTrail.ground_covered()`), drawn from his model
## (`ModelledFigure`) over his own long shadow: the robber with the handbag under his arm, looking back, and the
## policeman in his run. They are painted back to front. **The halo traces
## the robber alone**: the field it is charging for is his, and the policeman costs nothing.
func _draw_street_chase(canvas: CanvasItem) -> void:
	var covered := _trail.ground_covered() if _trail != null else event.path_travelled()
	select_view(event.facing_now())
	var fleeing := ModelledFigure.Pose.FLEEING
	var draw_the_robber := func() -> void:
		_draw_modelled(canvas, _robber, fleeing, _view_sector, covered)
	if canvas == event.rim():
		draw_the_robber.call()
		return
	var back := _look.trails_behind()
	var policeman_at := _ground_back(back)
	var way := _way_back(back, CHASE_BEND)
	var sector := EightDirection.nearest(way) if way.length() >= 1.0 else _view_sector
	var running := ModelledFigure.Pose.RUNNING
	var ground := covered - back
	_cast_modelled(canvas, _robber, fleeing, _view_sector, covered)
	_cast_modelled(canvas, _policeman, running, sector, ground, policeman_at)
	# Back to front: the one further up the screen is painted first.
	if policeman_at.y > 0.0:
		draw_the_robber.call()
	_draw_modelled(canvas, _policeman, running, sector, ground, policeman_at)
	if policeman_at.y <= 0.0:
		draw_the_robber.call()

## The man who shouts, in the picture his walk has come to.
func _draw_shouter(canvas: CanvasItem) -> void:
	select_view(event.facing_now())
	var walking := ModelledFigure.Pose.WALKING
	var ground := _ground_drawn(_shouter, walking)
	_cast_modelled(canvas, _shouter, walking, _view_sector, ground)
	_draw_modelled(canvas, _shouter, walking, _view_sector, ground)

## The man who shouts is redrawn in every drawn frame while he walks, where the engine draws him then
## (`_ground_drawn()`). **Figures strung out along the ground covered are redrawn every drawn frame while they cover it**
## (`EventPictures.trails_along_its_heading()`, the pack and the chase): each child's weave and frame,
## and each of the chase's pair's frames and the policeman's place along the trail, are functions of
## the ground covered with a phase of their own, which no bit of the key can name. It settles the
## moment it stops.
##
## Overrides EventLook._picture_never_settles.
func _picture_never_settles() -> bool:
	var steps := _look.picture() == EventDef.Look.YELLER \
			or EventPictures.trails_along_its_heading(_look.picture())
	if steps and event.gait_is_moving():
		return true
	return super()

func _draw_cat(canvas: CanvasItem) -> void:
	# Crouched while telegraphing, stretched out once it bolts. The crouch *is* the
	# telegraph, so the two silhouettes have to differ at a glance, not by a scale factor.
	var telegraphing := event.is_telegraphing()
	var by_view := EventPictures.CAT_CROUCHED_BY_VIEW if telegraphing \
			else EventPictures.CAT_RUNNING_BY_VIEW
	# The crouch holds still by construction (`holds_still()`), so only the dash gets a
	# second frame — a crouching cat has nothing to stride into yet.
	if not telegraphing and gait_is_stepping():
		by_view = EventPictures.CAT_RUNNING_BY_VIEW_B
	_draw_body_shadow(canvas)
	var view := select_view(event.facing_now())
	_drawer.stand(canvas, by_view[view], Vector2.ZERO, Vector2.ZERO,
			is_mirrored())

## The tables, and the people at them.
##
## The hole an off-screen burst left in the road. **Flat, centred and unshadowed**, which is all
## three of the ways it is unlike every other body an event is drawn as: the picture is ground
## rather than an object standing on ground, so it registers on its own middle
## (`EventPictures.CRATER_ANCHOR`) instead of on its feet, and a drop shadow under a hole would read
## as a mound. What makes it solid anyway is `def.ground_shape()` — its body (`EventBody.go_down()`)
## reads that and nothing here — so the circle she cannot walk into is exactly half of the picture
## she can see.
func _draw_crater(canvas: CanvasItem) -> void:
	_draw_at_anchor(canvas, EventPictures.IMPACT_CRATER, EventPictures.CRATER_ANCHOR)

## The busker's own site facing and idle strum — he never moves, so this reads `idle_is_stepping()`
## rather than `gait_is_stepping()`, the same timer the café sitters use above at a faster tempo
## (`EventPictures.BUSKER_STRUM_PERIOD`). Kept as its own function rather than routed through
## `_draw_eight_view()` because that helper's own `by_view_b` parameter is keyed to the gait, not
## the idle timer.
func _draw_busker(canvas: CanvasItem) -> void:
	_draw_body_shadow(canvas)
	var view := select_view(event.facing_now())
	if _drawn_by_its_parts(canvas):
		return
	var mirror := is_mirrored()
	var by_view := EventPictures.BUSKER_BY_VIEW_B \
			if idle_is_stepping(EventPictures.BUSKER_STRUM_PERIOD) else EventPictures.BUSKER_BY_VIEW
	_drawer.stand(canvas, by_view[view], Vector2.ZERO, Vector2.ZERO,
			mirror)

## The pole and horns stand whether the mast is live or silenced — a mast never leaves. On top of
## it, the lamp and the arcs say what the pole alone cannot: amber and dark during the telegraph
## ("it has not started yet" — the same sentence the caret's flash and hollow form carry everywhere
## else in the vocabulary, docs/EVENTS.md, "The visual vocabulary"), green with the arcs rising while it
## speaks, and neither once `silenced` — *(2026-09-23, the player: "there should be a visible
## indicator about when a mast is active / has a broadcast")*.
func _draw_mast(canvas: CanvasItem) -> void:
	_draw_simple(EventPictures.MAST, canvas)
	if event.is_silenced():
		return
	if mast_is_telegraphing_now():
		_drawer.stand(canvas, EventPictures.MAST_LAMP, EventPictures.MAST_LAMP_AT, Vector2.ZERO,
				false, Palette.SIGNAL_AMBER)
		return
	_drawer.stand(canvas, EventPictures.MAST_LAMP, EventPictures.MAST_LAMP_AT, Vector2.ZERO,
			false, Palette.SIGNAL_GREEN)
	_drawer.stand(canvas, EventPictures.SOUND_PULSE, EventPictures.MAST_PULSE_AT, Vector2.ZERO,
			false)

## The person, the dog, and the lead between them.
##
## The lead is drawn because it is the mechanic: what makes a dog walker worth crossing the
## street for is the span it owns, and a span you cannot see is a span you walk into. The dog
## leads on the side the walker is heading, so the pair reads as being dragged along.
func _draw_dog_walker(canvas: CanvasItem) -> void:
	var reach := event.core_within() * 0.8
	# The lead's own span stays a plain east/west offset — a composite the walker's own picture
	# does not own, unaffected by which of the eight views that picture now is.
	var to_the_dog := Vector2(-reach if _heading_is_west() else reach, 0.0)
	_draw_body_shadow(canvas)
	# The dog's own shadow, not the row's shape — a two-body composite has no single shape to be
	# either of its bodies, so this one is a per-part point like the checkpoint hut's guard.
	_draw_shadow(canvas, to_the_dog, 9.0)
	# Slack in the middle, so it reads as a lead rather than as a bar.
	canvas.draw_line(Vector2(0.0, -26.0), to_the_dog + Vector2(0.0, -6.0), Palette.OUTLINE, 2.0)
	# The dog faces the walker's own travel — the same heading, the same view, the same mirror —
	# since it is being led rather than watching anything of its own.
	var view := select_view(event.facing_now())
	var mirror := is_mirrored()
	# One phase for the pair, so the walker's own legs and the dog's never disagree about which of
	# them is mid-stride: the dog steps while he does and rests while he does.
	var stepping := gait_is_stepping()
	var person_by_view := EventPictures.PERSON_BY_VIEW_B if stepping \
			else EventPictures.PERSON_BY_VIEW
	var dog := EventPictures.dog_picture(view, stepping, gait_is_second_half())
	_drawer.stand(canvas, person_by_view[view], Vector2.ZERO,
			Vector2.ZERO, mirror)
	_drawer.stand(canvas, dog, to_the_dog, Vector2.ZERO, mirror)

## Another mother with a pram — one picture, two postures. Strolling is what she looks like for the
## whole of her beat; talking is what she looks like for exactly the `detains_for()` of a
## conversation, and it is the only telegraph that mechanic gets — there is no exclamation mark,
## because she is a cost rather than a threat and that mark is spoken for. See
## `docs/EVENTS.md`, "The visual vocabulary".
func _draw_chatting_mother(canvas: CanvasItem) -> void:
	_draw_body_shadow(canvas)
	var chatting := event.is_chatting()
	var by_view := EventPictures.CHATTING_MOTHER_TALKING_BY_VIEW if chatting \
			else EventPictures.CHATTING_MOTHER_WALKING_BY_VIEW
	# Talking holds still by construction — the event's tick freezes her pacing the instant a
	# conversation starts — so only the walking posture gets a second frame.
	if not chatting and gait_is_stepping():
		by_view = EventPictures.CHATTING_MOTHER_WALKING_BY_VIEW_B
	var view := select_view(event.facing_now())
	_drawer.stand(canvas, by_view[view], Vector2.ZERO, Vector2.ZERO,
			is_mirrored())

# ------------------------------------------------------------- the moving parts ---
# **A figure whose idle frame moves only part of it keeps the rest still**: the busker's strumming
# arm and a poster crew's raised brush and sheet are the only spans of their pictures the second
# frame changes (`EventSceneryParts`), so on the event's own canvas the figure stands as retained
# layers of its own (`EventScenery`), over the shadow the event draws, and a swap redraws the
# moving span's layer and nothing else. A view whose two frames are one picture (every poster crew
# view but the back) has no layers and no swap at all. Any other canvas, a rim tracing the figure,
# gets the whole picture of the frame it is on. **The danger caret stands over the layers**, on a
# node of its own put in after them (`Mark`), as a café's table stands over its sitter: drawn on the
# event's own canvas it would be under them, and the head covers the chevron as it shrinks between
# beats.

## The figure's layers on the event's own canvas, or null for a view with no moving part.
var _parts: EventScenery = null

## The picture `_parts` stand (its first frame) and whether they are mirrored, so a change of view
## builds them again.
var _parts_picture := ""
var _parts_mirrored := false

## The node the caret is drawn on while the figure stands as layers, after them in the event's
## children so it is painted over them; null while `_parts` is.
var _mark: Mark = null

## **The caret over a figure drawn in parts**: a node at the event's own origin, drawing through
## the look that made it (`draw_the_mark()`), redrawn whenever the event's picture is
## (`move_nodes()`). It holds its look weakly, as a café's slice does, so a freed look draws
## nothing.
class Mark extends Node2D:
	var _look: WeakRef

	func _init(look: FigureLook) -> void:
		_look = weakref(look)

	func _draw() -> void:
		var look := _look.get_ref() as FigureLook
		if look != null:
			look.draw_the_mark(self)

## The first frame of the view the figure stands in now and whether it is mirrored, for a figure whose
## two idle frames differ in that view; `["", false]` for any other.
func _moving_view() -> Array:
	var by_view: Dictionary = {}
	var by_view_b: Dictionary = {}
	match _look.picture():
		EventDef.Look.BUSKER:
			by_view = EventPictures.BUSKER_BY_VIEW
			by_view_b = EventPictures.BUSKER_BY_VIEW_B
		EventDef.Look.POSTER_CREW:
			by_view = EventPictures.POSTER_CREW_BY_VIEW
			by_view_b = EventPictures.POSTER_CREW_BY_VIEW_B
		_:
			return ["", false]
	var sector := EightDirection.update(_view_sector, event.facing_now())
	var view: String = EventPictures.EIGHT_VIEW_BY_SECTOR[sector]
	var first: String = by_view[view]
	if first == by_view_b[view]:
		return ["", false]
	return [first, EightDirection.is_mirrored(sector)]

## Stands the figure's layers for the view it is in now, building them again only when the view
## changed, and lets go of them for a view with no moving part.
func _stand_the_parts() -> void:
	if _skip_draw:
		return
	var wanted := _moving_view()
	var picture: String = wanted[0]
	var mirrored: bool = wanted[1]
	if _parts != null and picture == _parts_picture and mirrored == _parts_mirrored:
		return
	if _parts != null:
		_parts.queue_free()
		_parts = null
		_mark.queue_free()
		_mark = null
	_parts_picture = picture
	_parts_mirrored = mirrored
	if picture.is_empty():
		return
	_parts = _drawer.scenery(picture, EventPictures.native_size(picture), Vector2.ZERO, "",
			Rect2(), mirrored)
	_parts.name = "Parts"
	event.add_child(_parts)
	_mark = Mark.new(self)
	_mark.name = "Mark"
	event.add_child(_mark)
	_update_scenery()

## The caret on `canvas`, the node over the figure's layers (`Mark`), as `draw()` would have put it
## on the event's own canvas, and nothing on a frame that draws nothing of the event.
func draw_the_mark(canvas: CanvasItem) -> void:
	if not _draws_nothing_now():
		_draw_mark(canvas)

## Overrides EventLook._mark_has_its_own_node.
func _mark_has_its_own_node() -> bool:
	return _mark != null

## Whether the figure on `canvas` is left to its layers: on the event's own canvas, once they stand.
func _drawn_by_its_parts(canvas: CanvasItem) -> bool:
	return _parts != null and canvas == event

## The idle period the figure's moving part swaps on.
func _parts_period() -> float:
	return EventPictures.BUSKER_STRUM_PERIOD if _look.picture() == EventDef.Look.BUSKER \
			else EventPictures.POSTER_CREW_PASTE_PERIOD

## Overrides EventLook.build_nodes.
func build_nodes() -> void:
	_stand_the_parts()

## Stands the layers again when the picture changed, draws the caret over them again with it, and
## shows both while the event is. They stay
## the event's child while it is out of the tree and build their own pictures again as they come
## back with it (`EventScenery`), so entering and leaving the tree ask nothing of this look.
##
## Overrides EventLook.move_nodes.
func move_nodes(redraw := false) -> void:
	if redraw:
		_stand_the_parts()
	if _parts != null:
		_parts.visible = _shows_anything()
		_mark.visible = _parts.visible
		if redraw:
			_mark.queue_redraw()

## Overrides EventLook._update_scenery.
func _update_scenery() -> void:
	if _parts == null:
		return
	_parts.visible = _shows_anything()
	_mark.visible = _parts.visible
	_parts.set_frame(idle_is_stepping(_parts_period()))

## The steam's billow, which is the whole cloud. The busker's strum and a poster crew's brush are
## not in the key: their layers show them, and a view with no layers has one picture for both
## frames.
##
## Overrides EventLook._idle_frame_in_key.
func _idle_frame_in_key() -> bool:
	return _look.picture() == EventDef.Look.STEAM \
			and idle_is_stepping(EventPictures.STEAM_BILLOW_PERIOD)
