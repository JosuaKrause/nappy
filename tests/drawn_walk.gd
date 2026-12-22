extends Node
## **Keeps what every drawn frame shows of somebody who walks in the crowd's pictures** (`WalkerFigure`), several
## frames to a tick: where they are drawn, read off the shadow that is laid down with them, and in which
## picture. The engine draws them between their last two ticks and more than one picture goes by in one, so only
## the frames between the ticks show whether a foot stays where it is put down. A helper, not a suite: the
## runner loads only `test_*.gd`.

const RecordingAtlas := preload("res://tests/recording_atlas.gd")

## The factor the ticks are slowed by, each still a tick's own length of the game.
const TICKS_APART := 4

var _walker: Node2D
var _library: RecordingAtlas
var _step: Callable
var _shadow: GroundShadow
## Ticks passed, and where the walker was at the last two.
var _ticks := 0
var _previous := Vector2.ZERO
var _current := Vector2.ZERO
## One entry a drawn frame: the tick it is drawn after, how far into the next one, and where the walker is drawn.
var _drawn_after: Array[int] = []
var _into: Array[float] = []
var _places: Array[Vector2] = []
## The picture that shows, read off what the last drawing asked for, so of the frame before.
var _pictures: Array[int] = []

## Of `walker`, in the tree and drawn from `library`, whom `step`, given a tick's seconds, walks on.
func _init(walker: Node2D, library: RecordingAtlas, step: Callable) -> void:
	_walker = walker
	_library = library
	_step = step
	_current = walker.position
	# Later than the walker's own `_process()`.
	process_priority = 1
	for child in walker.get_children():
		if child is GroundShadow:
			_shadow = child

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
	var asked := _library.pictures_asked()
	if not _places.is_empty():
		for name in asked:
			if String(name).contains("_body_"):
				_pictures.append(String(name).get_slice("_", String(name).get_slice_count("_") - 1).to_int())
	var fraction := Engine.get_physics_interpolation_fraction()
	_drawn_after.append(_ticks)
	_into.append(fraction)
	var corner := _shadow.outlines(Vector2.ZERO)[0][0]
	_places.append(_previous.lerp(_current, fraction) + corner + WalkerFigure.GROUND_POINT_ON_THE_SHADOW)

## How many drawn frames are kept.
func frames() -> int:
	return _pictures.size()

## The widest two frames of one tick lie apart, as a share of it.
func apart_within_a_tick() -> float:
	var widest := 0.0
	var earliest: Dictionary[int, float] = {}
	for i in _pictures.size():
		var tick := _drawn_after[i]
		earliest[tick] = minf(earliest.get(tick, 1.0), _into[i])
		widest = maxf(widest, _into[i] - earliest[tick])
	return widest

## How far, in px, any frame is drawn from the ground its picture belongs on, going `way`: a picture's ground on
## from the one before.
func astray(way: Vector2) -> float:
	var a_picture := WalkerFigure.CYCLE / WalkerFigure.FRAMES
	var furthest := 0.0
	var first := 0.0
	for i in _pictures.size():
		var on_the_picture := _places[i].dot(way) - _pictures[i] * a_picture
		if i == 0:
			first = on_the_picture
		furthest = maxf(furthest, absf(wrapf(on_the_picture - first,
				-WalkerFigure.CYCLE * 0.5, WalkerFigure.CYCLE * 0.5)))
	return furthest
