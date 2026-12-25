class_name Part
extends RefCounted
var _a := 1.5
var _at := Vector2(3, 4)
func a() -> float:
	return _a
func many(x: float, y: float, z: float) -> float:
	var p := x + y
	var q := y + z
	var r := p * q
	var s := r - x
	return s
static func plus(x: float) -> float:
	return x
