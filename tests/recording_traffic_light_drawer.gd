extends TrafficLightDrawer
## A signal head drawer that records what a head tells it to draw instead of drawing it, handed to
## a head through `TrafficLight.drawer` the way the city hands the real one. A check reads which
## picture a head was drawn with off this, without reading what the head holds.

## Every head drawn, in order: `{"canvas", "picture", "foot", "frame"}`, where `frame` is the
## process frame it was drawn in.
var heads: Array[Dictionary] = []

func _init() -> void:
	super(null)

## Overrides TrafficLightDrawer.draw_head.
func draw_head(canvas: CanvasItem, picture: StringName, foot: Vector2) -> void:
	heads.append({"canvas": canvas, "picture": picture, "foot": foot,
		"frame": Engine.get_process_frames()})

## The head as it is drawn now, the last one drawn, or an empty dictionary before the first draw.
func shown() -> Dictionary:
	return heads.back() if not heads.is_empty() else {}
