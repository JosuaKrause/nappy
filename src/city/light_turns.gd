class_name LightTurns
extends RefCounted
## **When the light of one room goes on or off**: at random moments and not constantly, each room at its own, since nobody
## turns a light on and off without end (inbox #2687 in azure-sparrow). The first change comes at any moment of the first six
## minutes and each further one two to six minutes after the last. The same seed has the same moments, so nothing has to run
## while the room is out of view.

const LEAST_WAIT := 120.0
const LONGEST_WAIT := 360.0

var _rng := RandomNumberGenerator.new()
var _changes: Array[float] = []
# The light the day gives the room, and how often it had been changed when the day last changed that.
var _by_the_day := false
var _asked := false
var _counted_from := 0

func _init(seed_value: int) -> void:
	_rng.seed = seed_value
	_changes.append(_rng.randf_range(0.0, LONGEST_WAIT))

## Whether the room's light is the other way than `by_the_day`, the light the day gives it, at `seconds`. **The day's own
## change wins**: a light that dusk turns on is on, and is changed anew from there.
func is_changed(by_the_day: bool, seconds: float) -> bool:
	if _asked and by_the_day != _by_the_day:
		_counted_from = _until(seconds)
	_asked = true
	_by_the_day = by_the_day
	return (_until(seconds) - _counted_from) % 2 == 1

func _until(seconds: float) -> int:
	while _changes[-1] <= seconds:
		_changes.append(_changes[-1] + _rng.randf_range(LEAST_WAIT, LONGEST_WAIT))
	return _changes.bsearch(seconds, false)
