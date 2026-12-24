extends RefCounted
## **What the script that renders the long shadows wrote beside them**
## (`art/illustrated/long-shadows/shadows.json`): the canvas of each kind's pictures and the point on
## it that lies on the ground under whoever casts it. A new length moves both, so the suites compare
## the point the game lays a shadow down by with it. A helper, not a suite: the runner loads only
## `test_*.gd`.

const WRITTEN := "res://art/illustrated/long-shadows/shadows.json"

## The point of `kind` ("walker" or "car") that lies on the ground, from the picture's top left corner.
static func ground_point(kind: String) -> Vector2:
	return _pair(kind, "anchor")

## The size of every picture of `kind`.
static func canvas(kind: String) -> Vector2:
	return _pair(kind, "canvas")

static func _pair(kind: String, key: String) -> Vector2:
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(WRITTEN)) != OK or not parser.data is Dictionary:
		return Vector2.INF
	var written: Dictionary = parser.data
	var of_kind: Dictionary = written.get(kind, {})
	var pair: Array = of_kind.get(key, [INF, INF])
	return Vector2(float(pair[0]), float(pair[1]))

## How far below the ground under the middle of `kind` its picture's lowest row is, heading `way` (`GroundShadow.WAYS`).
static func middle(kind: String, way: String) -> float:
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(WRITTEN)) != OK or not parser.data is Dictionary:
		return INF
	var written: Dictionary = parser.data
	var of_kind: Dictionary = written.get(kind, {})
	var by_way: Dictionary = of_kind.get("middle", {})
	return float(by_way.get(way, INF))
