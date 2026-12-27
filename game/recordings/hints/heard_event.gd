extends EventInstance
## A live event, with what the hints ask of its noise written down.

const Rec := preload("res://game/recordings/hints/rec.gd")


## Overrides EventInstance.loudest_at.
func loudest_at(point: Vector2) -> float:
	var its := super(point)
	if Rec.listening:
		Rec.asked(self, point, its)
	return its
