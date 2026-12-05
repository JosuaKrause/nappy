class_name PursuerLook
extends EventLook
## A man on foot who comes after her: the robbers, the policeman, the masked man and the guards who
## give chase, each drawn by the stage he is in (waiting, warning with a hand raised, running).

## The farthest the passer-by stands from the man's feet on either axis, which `_beside_the_figure()` packs
## the offset in: where the walker stood is at most `TakeSpec.contact()` from him and every view's place is
## nearer.
const HELD_RANGE := 30

## The passer-by he holds, drawn beside him in his gripping pictures (`_draw_gripping()`).
var _held: HeldPasserByLook

func _init(owner: EventInstance, look: LookSpec, body: BodySpec, drawer: EventDrawer,
		skip_draw: bool, drawn_view: DrawnView) -> void:
	super(owner, look, body, drawer, skip_draw, drawn_view)
	_held = HeldPasserByLook.new(owner, drawer)

## Overrides EventLook._draw_figure.
func _draw_figure(canvas: CanvasItem) -> void:
	match _look.picture():
		EventDef.Look.ROBBER, EventDef.Look.ROBBER_GIVING_CHASE:
			_draw_robber(canvas)
		EventDef.Look.MASKED_PURSUER, EventDef.Look.DOOR_GUARD, \
				EventDef.Look.VAN_GUARD_GIVING_CHASE, \
				EventDef.Look.GUARDSMAN_GIVING_CHASE:
			_draw_masked_pursuer(canvas)
		EventDef.Look.POLICEMAN_GIVING_CHASE:
			_draw_policeman(canvas)

## Hood up and hands in the coat while he is only somewhere; both hands out of the coat, walking at
## her, through his notice; leaning out over a forward leg once he lunges.
##
## The same rule as the cat above, at the one row where reading it wrong ends the run: the postures
## are the states waiting for her (`EventDef.waits_for_her()`) invented, and `is_waiting()` and
## `is_telegraphing()` are exactly the lines between them. What the player has to be able to see
## from an alley mouth is not "there is a man there" but *which of the three men that is* — so
## the change of posture happens on the frame he notices her, and again on the frame he lunges
## *(velvet-marten, #699: "warning (when the player gets close; needs to be visually distinct),
## and then the actual charging")*.
func _draw_robber(canvas: CanvasItem) -> void:
	_draw_body_shadow(canvas)
	var waiting := event.is_waiting()
	var by_view := _robber_pictures()
	# Once he has noticed her, `EventPursuit` already keeps `EventInstance.facing_now()` pointed at
	# her for every frame of the telegraph and the lunge alike — `draw_body()`'s ordinary reading,
	# `EventInstance.facing_now()`. Before that he has nothing of his own to face except the alley
	# he was sited in, and a man only watching the street is worth nothing next to a man watching
	# *her* — see `robber_waiting_heading()`.
	var heading := robber_waiting_heading() if waiting else event.facing_now()
	var view := select_view(heading)
	_drawer.stand(canvas, by_view[view], Vector2.ZERO, Vector2.ZERO,
			is_mirrored())

## The robber's picture for this frame: waiting, his two-frame alert walk through his notice
## (`is_telegraphing()`, which the sent robber, arriving already chasing, never is), and the lunge
## with its stride frame once he goes. The waiting posture holds still by construction — he has
## nothing to stride toward yet. The one place the choice is made.
func _robber_pictures() -> Dictionary:
	if event.is_waiting():
		return EventPictures.ROBBER_WAITING_BY_VIEW
	if event.is_telegraphing():
		return EventPictures.ROBBER_ALERT_BY_VIEW_B if gait_is_stepping() \
				else EventPictures.ROBBER_ALERT_BY_VIEW
	return EventPictures.ROBBER_LUNGING_BY_VIEW_B if gait_is_stepping() \
			else EventPictures.ROBBER_LUNGING_BY_VIEW

## **The policeman on foot, drawn as the robber is.** He faces her while he is after her
## (`EventPursuit` keeps `EventInstance.facing_now()` on her) and his vehicle's door as he walks
## back (`EventOfficer.walk_back()`); which picture is `_policeman_pictures()`.
func _draw_policeman(canvas: CanvasItem) -> void:
	if event.is_holding_someone():
		_draw_gripping(canvas, EventPictures.POLICEMAN_GRIPPING_BY_VIEW,
				EventPictures.POLICEMAN_GRIPPING_BY_VIEW_B)
		return
	_draw_body_shadow(canvas)
	var by_view := _policeman_pictures()
	var view := select_view(event.facing_now())
	_drawer.stand(canvas, by_view[view], Vector2.ZERO, Vector2.ZERO,
			is_mirrored())

## The policeman's picture for this frame: his alert, hand raised, for the second the man out of an
## investigating vehicle stands beside her before he charges (`is_standing_for_its_notice()`); his
## waiting posture while he stands with her through a stop (`has_stopped_her()`, through
## `_stands_still_now()`); his lunge, with its stride, once he gives chase and as he walks back to
## his vehicle. The one a torn poster sends arrives charging and is only ever drawn coming. The one
## place the choice is made.
func _policeman_pictures() -> Dictionary:
	if event.is_standing_for_its_notice():
		return EventPictures.POLICEMAN_ALERT_BY_VIEW
	if _stands_still_now():
		return EventPictures.POLICEMAN_WAITING_BY_VIEW
	return EventPictures.POLICEMAN_LUNGING_BY_VIEW_B if gait_is_stepping() \
			else EventPictures.POLICEMAN_LUNGING_BY_VIEW

## Whether a man on foot is drawn standing rather than lunging: through his notice, and through a
## stop he has made of his catch (`has_stopped_her()`) until he turns to walk back.
func _stands_still_now() -> bool:
	return event.is_telegraphing() or (event.has_stopped_her() and not event.is_on_its_way_out())

## A masked man coming up a stairwell, or a door's guard coming after her once she has walked under
## its boom — the same man, and the guardsman a torn poster sends or a vehicle lets out:
## the `guard_standing_*` family through a stop (`_stands_still_now()`),
## `guard_alert_*` for any notice he gives (`_masked_pursuer_pictures()`), as a heated roadblock's
## guard does at his post, and `guard_lunging_*` once he is actually on her line. Read from his own
## travel heading through `_draw_eight_view()`, the same helper every other moving family uses, so
## he turns to face where he is going on every step of the shaft rather than only mirroring
## east/west. No `side_faces_west` override: `guard_lunging_side.svg`'s own comment says the family
## is east-authored, the same as every person/animal family. Its own body shadow — `def.ground_shape()`, a
## 9px point, at local origin — is exactly what `_draw_eight_view()` draws by default.
func _draw_masked_pursuer(canvas: CanvasItem) -> void:
	if event.is_holding_someone():
		_draw_gripping(canvas, EventPictures.GUARD_GRIPPING_BY_VIEW,
				EventPictures.GUARD_GRIPPING_BY_VIEW_B)
		return
	_draw_eight_view(_masked_pursuer_pictures(), event.facing_now(), canvas)

## The guard-drawn pursuer's picture for this frame. **The alert, hand raised, is every notice one
## of them gives**: the guardsman a vehicle lets out, standing for his notice
## (`is_standing_for_its_notice()`, read off `PursuitSpec.stands_for_its_notice()`). *(Inbox #764
## in minty-lemur, the player: an event that does not spawn already charging always needs a
## warning.)* The van's guard a task sends and the guardsman a torn poster sends arrive charging
## and never give one, nor does the door guard, whose warning was the hut's or the post's
## guard's from her crossing (`PursuitSpec.Start.CHARGES_AT_ONCE`), nor the masked man, whose
## warning was his badge before he existed (`EventDef.is_set_off_by_a_place()`). Otherwise
## `guard_standing_*` while `_stands_still_now()` — a stop — and `guard_lunging_*` after.
func _masked_pursuer_pictures() -> Dictionary:
	if event.is_standing_for_its_notice():
		return EventPictures.GUARD_ALERT_BY_VIEW
	return EventPictures.GUARD_STANDING_BY_VIEW if _stands_still_now() \
			else EventPictures.GUARD_LUNGING_BY_VIEW

## **A man walking back to his van's door with the passer-by he took by the collar**: his gripping picture
## for the view he walks in, in its stride frame (`by_view_b` while `gait_is_stepping()`), the passer-by
## beside him (`HeldPasserByLook`) in the frame he is in, and both shadows under both figures, where the
## look has walked the passer-by to (`HeldPasserByLook.follow()`). The passer-by is drawn first where he is
## the farther of the two (`HeldPasserByLook.is_under_the_man()`, read off where they are drawn now) and after him where they are the nearer,
## so the figure nearer the viewer is the one in front. Read off his
## own travel heading through `select_view()`, as every moving family is, so the pair turns on every step
## of the way to the door.
func _draw_gripping(canvas: CanvasItem, by_view: Dictionary, by_view_b: Dictionary) -> void:
	var view := select_view(event.facing_now())
	var mirrored := is_mirrored()
	var stepping := gait_is_stepping()
	_draw_body_shadow(canvas)
	var at := _held.follow(view, mirrored)
	_draw_shadow(canvas, at, EventPictures.HELD_SHADOW_RADIUS)
	var under := _held.is_under_the_man(at)
	if under:
		_held.draw(canvas, at, view, mirrored, stepping)
	var man: Dictionary = by_view_b if stepping else by_view
	_drawer.stand(canvas, str(man[view]), Vector2.ZERO, Vector2.ZERO, mirrored)
	if not under:
		_held.draw(canvas, at, view, mirrored, stepping)

## The place the passer-by he holds stands at from him now, which the redraw gate compares: it walks him
## there as the key is asked for (`HeldPasserByLook.follow()`, which lets go of the offset when he holds
## nobody), and a frame that draws them somewhere else draws again.
##
## Overrides EventLook._beside_the_figure.
func _beside_the_figure(view: String, mirrored: bool) -> int:
	var at := _held.follow(view, mirrored)
	if not event.is_holding_someone():
		return 0
	var side := HELD_RANGE * 2 + 1
	return 1 + clampi(roundi(at.x) + HELD_RANGE, 0, side - 1) * side \
			+ clampi(roundi(at.y) + HELD_RANGE, 0, side - 1)
