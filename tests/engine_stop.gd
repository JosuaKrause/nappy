class_name EngineStop
extends RefCounted
## **Where the fire engine stops for a fire on the sidewalk tile at a place**, come down its street from one way
## (`RoadsToAFront.stops_for()`), for the suites and probes that stand an engine there. A helper, not a suite: the runner
## loads only `test_*.gd`.

## Come down the street of `at` from its low end on `map`, or from its high end where `from_its_high_end`; `Vector2.INF`
## where `at` is on no sidewalk beside a road. `burning` is the middle of what burns there, where that is another place.
static func beside(map: CityMap, at: Vector2, from_its_high_end := false, burning := at) -> Vector2:
	for stop in RoadsToAFront.new(map).stops_for(at, 0.0, burning):
		for way in stop.ways_out():
			if (way.x + way.y > 0.0) == from_its_high_end:
				return stop.at(way)
	return Vector2.INF
