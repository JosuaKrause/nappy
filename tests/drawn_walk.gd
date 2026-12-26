extends "res://tests/drawn_between_ticks.gd"
## **Keeps what every drawn frame shows of somebody who walks in the crowd's pictures** (`WalkerFigure`): where
## they are drawn, read off the shadow that is laid down with them, and in which picture. A helper, not a
## suite: the runner loads only `test_*.gd`.

const RecordingAtlas := preload("res://tests/recording_atlas.gd")

var _library: RecordingAtlas
var _shadow: GroundShadow
## The picture that shows, read off what the last drawing asked for, so of the frame before.
var _pictures: Array[int] = []

## Of `walker`, in the tree and drawn from `library`, whom `step`, given a tick's seconds, walks on.
func _init(walker: Node2D, library: RecordingAtlas, step: Callable) -> void:
	super(walker, step)
	_each_frame = _keep_a_frame
	_library = library
	for child in walker.get_children():
		if child is GroundShadow:
			_shadow = child

func _keep_a_frame(_fraction: float) -> void:
	var asked := _library.pictures_asked()
	if _places.size() > 1:
		for name in asked:
			if String(name).contains("_body_"):
				_pictures.append(String(name).get_slice("_", String(name).get_slice_count("_") - 1).to_int())
	_places[-1] += _shadow.outlines(Vector2.ZERO)[0][0] + WalkerFigure.GROUND_POINT_ON_THE_SHADOW

## How many drawn frames are kept.
func frames() -> int:
	return _pictures.size()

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
