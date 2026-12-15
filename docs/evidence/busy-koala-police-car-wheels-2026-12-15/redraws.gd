extends SceneTree
## Counts how often one patrol car (`police_patrol`, the game's own row, look and drawer) is drawn again as it
## drives for ten seconds along a straight road, east, south and south-east, and round an octagon. One frame
## a tick, so the question whether to draw again is asked once a tick, as in the game. Run in a checkout:
##   godot --headless --path . --fixed-fps 30 -s <this file> -- <rig.gd of brisk-toad-police-car-in-game>
const TICKS := 300

var _cars: Dictionary[String, Node2D] = {}
var _drawn := {}
var _frame := -8

func _initialize() -> void:
	_begin.call_deferred()

func _begin() -> void:
	for way: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		_stand("straight toward %s" % way, PackedVector2Array([Vector2.ZERO, way.normalized() * 2000.0]))
	var round_it := PackedVector2Array([Vector2.ZERO])
	for side in 24:
		round_it.append(round_it[-1] + Vector2.from_angle(deg_to_rad(-45.0 * side)) * 78.0)
	_stand("round an octagon of 78px a side", round_it)

func _stand(name: String, route: PackedVector2Array) -> void:
	var rig: GDScript = load(OS.get_cmdline_user_args()[0])
	var car: Node2D = rig.call("patrol", root, route)
	_cars[name] = car
	_drawn[name] = 0
	car.draw.connect(func() -> void: _drawn[name] += 1 if _frame > 0 else 0)

func _process(_delta: float) -> bool:
	if _cars.is_empty():
		return false
	_frame += 1
	if _frame <= 0:
		return false
	for name in _cars:
		_cars[name].call("step", 1.0 / 30.0)
	if _frame < TICKS:
		return false
	for name in _cars:
		print("%s: %.1f px, drawn again %.1f times a second"
				% [name, _cars[name].call("path_travelled"), _drawn[name] / (TICKS / 30.0)])
	return true
