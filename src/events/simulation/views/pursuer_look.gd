class_name PursuerLook
extends EventLook
## A man on foot who comes after her: the robbers, the policeman, the masked man and the guards who
## give chase, each drawn by the stage he is in (waiting, warning her, running, reaching for her).

## The farthest the passer-by stands from the man's feet on either axis, which `_beside_the_figure()` packs
## the offset in: where the walker stood is at most `TakeSpec.contact()` from him and every view's place is
## nearer.
const HELD_RANGE := 30

## The passer-by he holds, drawn beside him (`_draw_beside_the_held()`).
var _held: HeldPasserByLook

## Him, drawn from a model (`EventPictures.modelled()`).
var _man: ModelledFigure

## What he does while he stands, made when he is first found standing.
var _motion: StandingMotion

func _init(owner: EventInstance, look: LookSpec, body: BodySpec, drawer: EventDrawer,
		skip_draw: bool, drawn_view: DrawnView) -> void:
	super(owner, look, body, drawer, skip_draw, drawn_view)
	_held = HeldPasserByLook.new(owner, drawer)
	_man = EventPictures.modelled(look.picture())[0]

## **Whoever comes after her, drawn from his model** (`ModelledFigure`). He faces the
## one he is after (`EventPursuit` keeps `EventInstance.facing_now()` on her, `EventGrab` on the passer-by he
## takes), his vehicle's door as he walks
## back (`EventOfficer.walk_back()`), and where he waits for her, her (`_drawn_heading()`); what he is doing is
## `_pose_now()`, and each picture of a gait is the ground he has covered (`EventLook._ground_drawn()`). His long
## shadow is the same pose's.
##
## Overrides EventLook._draw_figure.
func _draw_figure(canvas: CanvasItem) -> void:
	var view := select_view(_drawn_heading())
	var pose := _pose_now()
	var ground := _ground_drawn(_man, pose)
	_cast_modelled(canvas, _man, pose, _view_sector, ground)
	var draw_him := func() -> void: _draw_modelled(canvas, _man, pose, _view_sector, ground, Vector2.ZERO, _motion)
	if event.is_holding_someone():
		_draw_beside_the_held(canvas, view, _man.is_passing(pose, ground), draw_him)
	else:
		draw_him.call()

## Her, for a robber who waits: before he has noticed her he has nothing of his own to face but the alley he
## was sited in, and a man only watching the street is worth nothing next to a man watching her
## (`robber_waiting_heading()`).
##
## Overrides EventLook._drawn_heading.
func _drawn_heading() -> Vector2:
	if _look.picture() == EventDef.Look.ROBBER and event.is_waiting():
		return robber_waiting_heading()
	return super()

## What he is doing (`PursuerPose`): his chase over, he walks, off or back to his vehicle.
func _pose_now() -> ModelledFigure.Pose:
	return PursuerPose.of(event, ModelledFigure.Pose.WALKING)

## None: his legs carry him.
##
## Overrides EventLook.current_bob.
func current_bob() -> float:
	return 0.0

## The picture he is in, and whether he is walking: he is drawn once more when he stops, where he stands.
##
## Overrides EventLook._step_in_key.
func _step_in_key() -> int:
	var pose := _pose_now()
	var step := 2 * _man.step(pose, _ground_drawn(_man, pose)) + (1 if _walks_between_ticks(pose) else 0)
	return step * ModelledFigure.STANDS_STEP + _standing_step(pose)

## **While he stands he breathes and shifts his weight** (`StandingMotion`), by a clock that is told the time and never where
## she is; whatever he does next cuts in from any of it. His head turns aside only while he waits and has not noticed her.
func _standing_step(pose: ModelledFigure.Pose) -> int:
	var stands := pose == ModelledFigure.Pose.STANDING
	if stands and _motion == null:
		_motion = _motion_of(0)
	if _motion != null:
		_motion.follow(stands, event.clock())
		_motion.keep_the_head_still(not event.is_waiting())
	return _man.standing_step(_view_sector, _motion) if stands else 0

## **A man who walks is drawn anew in every drawn frame**, in the picture of the step that belongs where the
## engine draws him now, as the crowd's walkers are (`CrowdAgent._process()`).
##
## Overrides EventLook._picture_never_settles.
func _picture_never_settles() -> bool:
	return _walks_between_ticks(_pose_now()) or super()

## Whether he covers ground in `pose` and what is drawn of him changes with it between two ticks.
func _walks_between_ticks(pose: ModelledFigure.Pose) -> bool:
	return event.gait_is_moving() and _man.steps_between_ticks(pose)

## **The passer-by a man holds and the man**, whom `draw_him` draws, facing `view`: the passer-by
## (`HeldPasserByLook`) in their second frame while the man is `stepping`, over a shadow of their own, where
## the look has walked them to (`HeldPasserByLook.follow()`). They are drawn first where they are the farther
## of the two (`HeldPasserByLook.is_under_the_man()`, read off where they are drawn now) and after him where
## they are the nearer, so the figure nearer the viewer is the one in front.
func _draw_beside_the_held(canvas: CanvasItem, view: String, stepping: bool,
		draw_him: Callable) -> void:
	var mirrored := is_mirrored()
	var at := _held.follow(view, mirrored)
	_draw_shadow(canvas, at, EventPictures.HELD_SHADOW_RADIUS)
	var under := _held.is_under_the_man(at)
	if under:
		_held.draw(canvas, at, view, mirrored, stepping)
	draw_him.call()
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
