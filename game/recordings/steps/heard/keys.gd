extends RefCounted
## **Keys that take over from the rig that walks her**: `STEPS_THEN`, a script in the words of `--walk`, pressed from the step
## `STEPS_THEN_FROM` on, or, without one, once the rig has come to its last target. A walk is over with its last word.

const Notes := preload("res://game/recordings/steps/heard/notes.gd")
const Keys := preload("res://game/recordings/steps/heard/keys.gd")

var _plan: WalkPlan
var _ticks := 0
var _tick := 0


## The keys of this walk over the ground she covers, or null where none are asked for.
static func on(ground: UnshortenedGround) -> Keys:
	var script := AutoScreenshot.parse_script(OS.get_environment("STEPS_THEN"))
	if script.is_empty():
		return null
	var keys := Keys.new()
	var seconds := 0.0
	for step in script:
		seconds += step["seconds"] as float
	keys._ticks = ceili(seconds * Engine.physics_ticks_per_second)
	keys._plan = WalkPlan.make(script, Engine.physics_ticks_per_second, false, ground)
	return keys


## Whether they take over in this step, wherever the rig is.
static func are_due() -> bool:
	var from := OS.get_environment("STEPS_THEN_FROM").to_int()
	return from > 0 and Notes.step >= from


## Presses what this tick has, and answers false where there is no more.
func press() -> bool:
	if _tick >= _ticks:
		return false
	_plan.press(_plan.input_at(_tick))
	_tick += 1
	return true
