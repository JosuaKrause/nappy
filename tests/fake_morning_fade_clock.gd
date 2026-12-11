extends MorningFadeClock
## A morning fade clock that answers from a script of frames instead of seconds, for a suite about
## the layer that draws it (`MorningFade`) rather than the timing (`MorningFadeClock`'s own suite).
## It reaches black on the `black_at`th advance and is done on the `done_at`th, whatever the delta,
## and a skip ends it at once. Each phase has a cover of its own to tell them apart on screen.

## The cover the fake shows while out, in black.
const OUT_COVER := Color(0.0, 0.0, 0.0, 0.5)
## The cover it shows while in.
const IN_COVER := Color(1.0, 0.5, 0.0, 0.25)

var _advances := 0
var _black_at := 1
var _done_at := 1000000
var _skips := 0

func _init(black_at: int, done_at: int) -> void:
	_black_at = black_at
	_done_at = done_at

## Overrides MorningFadeClock.phase.
func phase() -> Phase:
	if _skips > 0 or _advances >= _done_at:
		return Phase.DONE
	if _advances >= _black_at:
		return Phase.IN
	return Phase.OUT

## Overrides MorningFadeClock.advance.
func advance(_delta: float) -> bool:
	_advances += 1
	return _advances == _black_at

## Overrides MorningFadeClock.skip.
func skip() -> void:
	_skips += 1

## Overrides MorningFadeClock.cover.
func cover() -> Color:
	match phase():
		Phase.OUT:
			return OUT_COVER
		Phase.IN:
			return IN_COVER
	return Color(0.0, 0.0, 0.0, 0.0)

## How many times the layer told it to skip.
func skips() -> int:
	return _skips
