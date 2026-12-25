extends Node
## **Watches somebody who walks over the frames the engine draws between two ticks**, several to a tick: the
## ticks are slowed, and each drawn frame is kept with how far it is into the next tick and where the engine
## draws the walker in it. More than one picture of a walk of many goes by in a tick, so only the frames
## between the ticks show whether a foot stays where it is put down. What shows of the walker in a frame is
## the suite's to read, in the `each_frame` it hands in. A helper, not a suite: the runner loads only
## `test_*.gd`.

## The factor the ticks are slowed by, each still a tick's own length of the game.
const TICKS_APART := 4

var _walker: Node2D
var _step: Callable
## Called on each drawn frame with how far it is into the tick, 0 to 1.
var _each_frame: Callable
## Ticks passed, and where the walker was at the last two.
var _ticks := 0
var _previous := Vector2.ZERO
var _current := Vector2.ZERO
## One entry a drawn frame: the tick it is drawn after, how far into the next one, and where the walker is drawn.
var _drawn_after: Array[int] = []
var _into: Array[float] = []
var _places: Array[Vector2] = []

## Of `walker`, in the tree, whom `step`, given a tick's seconds, walks on.
func _init(walker: Node2D, step: Callable, each_frame := Callable()) -> void:
	_walker = walker
	_step = step
	_each_frame = each_frame
	_current = walker.position
	# Later than the walker's own `_process()`.
	process_priority = 1

## Walks them for `ticks`, and answers once they have.
func watch(t: TestRunner, ticks: int) -> void:
	var rate := Engine.physics_ticks_per_second
	var scale := Engine.time_scale
	var steps := Engine.max_physics_steps_per_frame
	Engine.physics_ticks_per_second = floori(rate / float(TICKS_APART))
	Engine.time_scale = scale * Engine.physics_ticks_per_second / rate
	Engine.max_physics_steps_per_frame = 1
	t.add_child(self)
	while _ticks < ticks:
		await t.get_tree().process_frame
	Engine.physics_ticks_per_second = rate
	Engine.time_scale = scale
	Engine.max_physics_steps_per_frame = steps

func _physics_process(delta: float) -> void:
	_ticks += 1
	_previous = _current
	_step.call(delta)
	_current = _walker.position

func _process(_delta: float) -> void:
	if _ticks < 2:
		return
	var fraction := Engine.get_physics_interpolation_fraction()
	_drawn_after.append(_ticks)
	_into.append(fraction)
	_places.append(_previous.lerp(_current, fraction))
	if _each_frame.is_valid():
		_each_frame.call(fraction)

## The widest two frames of one tick lie apart, as a share of it.
func apart_within_a_tick() -> float:
	var widest := 0.0
	var earliest: Dictionary[int, float] = {}
	for i in _into.size():
		var tick := _drawn_after[i]
		earliest[tick] = minf(earliest.get(tick, 1.0), _into[i])
		widest = maxf(widest, _into[i] - earliest[tick])
	return widest
