class_name MorningFadeClock
extends RefCounted
## **The timing of the morning fade from the title screen to the park**, and the one place it is
## derived (`MorningFade` draws what this says and is handed no number of its own). The fade runs in
## two phases, in this order *(inbox #2102 in tiny-swan: "if you want a morning fade then first fade
## to black then over morning colors to normal")*: `OUT`, the title going to black, and `IN`, the
## park coming up from black through warm morning colours to its normal colours. It is a cover laid
## over the whole screen whose opacity is 1 at black and 0 at normal, so no tint is ever laid over a
## picture that is already showing normally *(inbox #2098 in tiny-swan)*: the cover is gone, not
## faint, when `DONE` is reached.
##
## **A skip lands on the normal picture**: `skip()` during `IN` is `DONE` at once. During `OUT` it
## does nothing, since there is no park under the title to land on until black has been reached.
## Flow layer: it counts seconds it is handed and knows nothing of the shot, the title or the tree.

## The phases, in order.
enum Phase { OUT, IN, DONE }

## Seconds the title takes to go to black.
const OUT_SECONDS := 0.4
## Seconds the park takes to come up from black to its normal colours: the opening shot's rest is counted from
## their end (`OpeningShot.begin()`).
const IN_SECONDS := 1.2
## The cover's colour at black.
const BLACK := Color(0.0, 0.0, 0.0)
## The warm morning colour the cover has turned to by `MORNING_AT` of the way through `IN`.
const MORNING := Color(1.0, 0.9, 0.7)
## How far through `IN` the cover has reached `MORNING`, as a fraction of it.
const MORNING_AT := 0.5

var _phase := Phase.OUT
var _elapsed := 0.0

func phase() -> Phase:
	return _phase

## Moves the clock on `delta` seconds. True on the call that reaches black, the one moment the
## title is out of the way and the park may be put up under the cover. A step that runs past a
## phase's end does not carry the rest into the next one, so each phase shows its whole length.
func advance(delta: float) -> bool:
	_elapsed += delta
	match _phase:
		Phase.OUT:
			if _elapsed >= OUT_SECONDS:
				_phase = Phase.IN
				_elapsed = 0.0
				return true
		Phase.IN:
			if _elapsed >= IN_SECONDS:
				_phase = Phase.DONE
	return false

## A press during the park's coming up: the normal picture at once.
func skip() -> void:
	if _phase == Phase.IN:
		_phase = Phase.DONE

## The cover now: its colour, and its opacity as the alpha. 1 at black (the end of `OUT`, the start
## of `IN`), falling evenly to 0 over `IN`, and 0 once done; its colour is black at black and turns
## to `MORNING` by `MORNING_AT` of `IN`, then stays.
func cover() -> Color:
	match _phase:
		Phase.OUT:
			return Color(BLACK, clampf(_elapsed / OUT_SECONDS, 0.0, 1.0))
		Phase.IN:
			var along := clampf(_elapsed / IN_SECONDS, 0.0, 1.0)
			var colour := BLACK.lerp(MORNING, clampf(along / MORNING_AT, 0.0, 1.0))
			return Color(colour, 1.0 - along)
	return Color(BLACK, 0.0)
