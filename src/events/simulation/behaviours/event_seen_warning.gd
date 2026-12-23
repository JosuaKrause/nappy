class_name EventSeenWarning
extends EventBehaviour
## **A warning that begins when she sees the thing** (`WarningSpec.from_the_moment_she_sees_it()`): the seconds the whole
## of its drawn box has been in her view, and whether they have run or it has come near her. Until then the event is in its
## warning (`EventInstance.is_telegraphing()`): it moves on, it makes no noise (`is_quiet()`), so it costs her nothing and wears
## no rim, and the thought about it is that of the thing it will be. **Once over it stays over.** Unseen, the clock stands.
## **And it makes no noise at who gets out of its way** (`_spares_her()`): the noise is for whoever walks on toward it, so that
## crossing the street from it is always cheaper than walking on, however late she begins.
##
## It moves nothing: the event asks it as it settles its phase, once a tick (`EventInstance._hold_the_notice_clock()`).

## The share of its drawn box in her view that is the whole of it, short of 1 by what a moving camera's rounding takes.
const THE_WHOLE := 0.999

var _warning: WarningSpec
var _ground: GroundRule
var _seen_for := 0.0
var _is_over := false

## Handed, as its event is set up, the figure it is about, where she is, how the row warns and how long a reach over the
## ground is.
func _init(figure: EventInstance.Figure, where: WhereSheIs, warning: WarningSpec, ground: GroundRule) -> void:
	_steps_each_tick = false
	_figure = figure
	_where = where
	_warning = warning
	_ground = ground

## Runs the clock on by `delta` where she sees the whole of it, and ends the warning where it has run or she is near.
func run_on(delta: float) -> void:
	if _is_over:
		return
	if _figure.share_in_her_view() >= THE_WHOLE:
		_seen_for += delta
	if _spares_her():
		return
	_is_over = _seen_for >= _warning.telegraphs_for() or _gap() <= _warning.over_within()

## **Whether she gets out of its way within its noise**: she walks at least as much across the line it goes along as down
## it. While she does it makes no noise, before the warning is over and after it.
func _spares_her() -> bool:
	var along := _figure.heading()
	var going := _where.going()
	return going != Vector2.ZERO and _figure.field_reaches(_where.at()) \
			and absf(going.dot(along.orthogonal())) >= absf(going.dot(along))

## **Whether it makes no noise this tick** (`EventInstance.current_intensity()`): its warning still runs, or she gets out of
## its way.
func is_quiet() -> bool:
	return not _is_over or _spares_her()

## How far it is from her over the ground a reach is held over, INF where nobody has said where she is.
func _gap() -> float:
	var her := _where.at()
	if her == Vector2.INF:
		return INF
	return _ground.reach().length(her - _figure.place())

## Whether the warning has run.
func is_over() -> bool:
	return _is_over

## How long she has seen it, and whether its warning is over, so one streamed out does not come back quiet.
##
## Overrides EventBehaviour.save.
func save() -> Dictionary:
	return {"seen_for": _seen_for, "is_over": _is_over}

## Puts back what `save()` gave.
##
## Overrides EventBehaviour.restore.
func restore(state: Dictionary) -> void:
	_seen_for = float(state.get("seen_for", 0.0))
	_is_over = bool(state.get("is_over", false))
