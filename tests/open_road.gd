extends WorldMap
## Open ground that is all road, as wide as it is told: what a car that drives is put on where the case is
## about the car and no street, since its horn is asked of the road she stands on (`WorldMap.road_px_at()`)
## and open ground has none. Everything else answers as open ground does.

var _road_px: float

func _init(road_px: float) -> void:
	_road_px = road_px

## Overrides WorldMap.road_px_at.
func road_px_at(_tile: Vector2i) -> float:
	return _road_px
