extends SceneTree
## Drives one patrol car (`police_patrol`, the game's own row, look and drawer) round an octagon on bare
## road, so that it heads along each of the eight ways and turns between them, and saves every second
## frame of it. Run in a checkout, with a window:
##   godot --path . --fixed-fps 60 -s <this file> -- <folder for the frames> <rig.gd>
const SIDE := 78.0
const SIZE := Vector2i(280, 270)
const SPAN := 540

var _car: Node2D
var _view: SubViewport
var _frame := -8
var _out := ""

func _initialize() -> void:
	_out = OS.get_cmdline_user_args()[0]
	_begin.call_deferred()

func _begin() -> void:
	_view = SubViewport.new()
	_view.size = SIZE
	_view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_view)
	var ground := ColorRect.new()
	ground.color = Color("6f6c69")
	ground.size = Vector2(SIZE)
	ground.z_index = -1000
	_view.add_child(ground)
	var rig: GDScript = load(OS.get_cmdline_user_args()[1])
	_car = rig.call("patrol", _view, _route())

func _route() -> PackedVector2Array:
	var points := PackedVector2Array([Vector2(62.0, 226.0) + Vector2(20.0, 0.0)])
	for side in 8:
		points.append(points[-1] + Vector2.from_angle(deg_to_rad(-45.0 * side)) * SIDE)
	points.append(points[-1] + Vector2(60.0, 0.0))
	return points

func _process(_delta: float) -> bool:
	if _car == null:
		return false
	_frame += 1
	if _frame > 0:
		_car.call("step", 1.0 / 60.0)
		if _frame % 2 == 0:
			_view.get_texture().get_image().save_png(_out.path_join("%04d.png" % (_frame / 2)))
	return _frame >= SPAN
