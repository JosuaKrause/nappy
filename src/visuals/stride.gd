class_name Stride
extends RefCounted
## One gait of somebody drawn from a model, as pictures: how many there are to a cycle of two steps, the
## ground a cycle covers, which picture belongs to a place in the cycle, and how far that place is from
## where the picture itself belongs.
##
## **How many pictures a gait has is a number of the figure that walks it** (`PushingFigure`,
## `ModelledFigure`, `WalkerFigure`), and nothing here or in what draws them counts on one: a figure
## rendered in more pictures hands another number.
##
## **A foot stays where it was put down only when the cycle is the ground the model's own legs cover and
## the figure is drawn where its picture belongs.** While one picture stands and the figure moves on, the
## foot on the ground goes with it, over the whole of `ground() / pictures()`; drawn back by
## `to_its_picture()`, at most half of that, the foot stands still and the body takes up the difference.

var _pictures: int
var _ground: float

func _init(pictures: int, ground: float) -> void:
	_pictures = pictures
	_ground = ground

## The pictures of one cycle, evenly spaced over its two steps.
func pictures() -> int:
	return _pictures

## The pictures of one of the cycle's two steps.
func pictures_of_a_step() -> int:
	return _pictures >> 1

## The ground one cycle covers, in px.
func ground() -> float:
	return _ground

## The picture that shows at `share` of a cycle, 0 to `pictures() - 1`, each from half a picture before its
## own place in the cycle to half a picture after it.
func picture_at(share: float) -> int:
	return int(fposmod(share, 1.0) * _pictures + 0.5) % _pictures

## The picture that shows once `covered` px of ground lie behind the figure.
func picture_after(covered: float) -> int:
	return picture_at(covered / _ground)

## How far on from `share` the picture shown there has its own place, as a share of the cycle: under
## nothing where that place is behind, and never more than half a picture either way.
func to_its_picture(share: float) -> float:
	return floorf(share * _pictures + 0.5) / _pictures - share
