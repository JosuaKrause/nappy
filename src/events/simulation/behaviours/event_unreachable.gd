class_name EventUnreachable
extends EventBehaviour
## **A row sent down her line that cannot reach her is retired, not left to run on out of sight**
## (sunny-hedgehog): the loose dog. The director sends it ahead of her, but she may turn round or
## run (`RUN_SPEED` 227 against its 164), and a dog behind her that is not gaining never arrives.
## Once it is more than its row's `EventDef.out_of_sight_beyond()` from her — nothing it draws on
## screen, a pack's last child and the policeman behind the robber included — and has not closed on
## her for `GIVES_UP` seconds, it is finished where it stands; nothing is seen to go. A dog that is
## closing, even slowly after a walker going away, runs on and passes her.

## How long it may be out of sight and not closing on her before it is retired, in seconds.
const GIVES_UP := 2.0
## How often the gap to her is looked at, in seconds, and the least it must have shrunk by, per
## second, to count as closing — a dog running at 164px/s after a walker going away at 124 closes at
## 40, a dog after someone running (227px/s) at none.
const LOOK_EVERY := 0.5
const CLOSING_AT_LEAST := 10.0

var _gap_looked_at := INF
var _look_clock := 0.0
var _not_closing_for := 0.0
## How far from her it has to be before nothing it draws is in her view
## (`EventDef.out_of_sight_beyond()`).
var _out_of_sight: float

## Handed, as its event is set up, the figure it moves, where she is, and how far from her its row
## is out of her sight.
func _init(figure: EventInstance.Figure, where: WhereSheIs, out_of_sight: float) -> void:
	_figure = figure
	_where = where
	_out_of_sight = out_of_sight

## Overrides EventBehaviour.step.
func step(delta: float) -> void:
	if _figure.is_gone() or _figure.is_on_its_way_out() or _where.at() == Vector2.INF:
		return
	var gap: float = _figure.place().distance_to(_where.at())
	if gap <= _out_of_sight:
		_gap_looked_at = INF
		_look_clock = 0.0
		_not_closing_for = 0.0
		return
	_look_clock += delta
	if _look_clock < LOOK_EVERY:
		return
	if _gap_looked_at != INF and (_gap_looked_at - gap) / _look_clock < CLOSING_AT_LEAST:
		_not_closing_for += _look_clock
	else:
		_not_closing_for = 0.0
	_gap_looked_at = gap
	_look_clock = 0.0
	if _not_closing_for >= GIVES_UP:
		_figure.begin(EventInstance.Phase.DONE)

## Overrides EventBehaviour.save.
func save() -> Dictionary:
	return {"gap_looked_at": _gap_looked_at, "look_clock": _look_clock,
			"not_closing_for": _not_closing_for}

## Overrides EventBehaviour.restore.
func restore(state: Dictionary) -> void:
	_gap_looked_at = float(state.get("gap_looked_at", INF))
	_look_clock = float(state.get("look_clock", 0.0))
	_not_closing_for = float(state.get("not_closing_for", 0.0))
