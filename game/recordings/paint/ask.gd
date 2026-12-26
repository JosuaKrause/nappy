extends SceneTree
## Writes down what the old game's shade, caret and halo answer, one line a question: its name, then the bits of every
## number of the question and of the answer in hex, places as two of 32 bits, numbers as 64. `ask.sh` runs it.

const ROUNDS := 60

var _out: FileAccess
var _draw := RandomNumberGenerator.new()

func _init() -> void:
	_draw.seed = 20261226
	_out = FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	for n in ROUNDS:
		_ask_the_shade()
	for n in ROUNDS:
		_ask_the_caret()
	for n in ROUNDS:
		_ask_the_halo()
	_out.close()
	quit()

func _place(at: Vector2) -> String:
	return PackedVector2Array([at]).to_byte_array().hex_encode()

func _number(value: float) -> String:
	return PackedFloat64Array([value]).to_byte_array().hex_encode()

func _outline(points: PackedVector2Array) -> String:
	return "%d:%s" % [points.size(), points.to_byte_array().hex_encode()]

func _area(area: ShadeArea) -> String:
	return "/".join(area._pieces.map(_outline))

## A rectangle, a triangle or a bent outline of whole and broken px, some lying wholly inside others.
func _some_outline() -> PackedVector2Array:
	var at := Vector2(_draw.randf_range(0.0, 120.0), _draw.randi_range(0, 120))
	var size := Vector2(_draw.randf_range(4.0, 90.0), _draw.randi_range(4, 90))
	match _draw.randi_range(0, 2):
		0:
			return ShadeArea.corners(Rect2(at, size))
		1:
			return PackedVector2Array([at, at + Vector2(size.x, 0.0), at + Vector2(0.0, size.y)])
	return PackedVector2Array([at, at + Vector2(size.x, 0.0), at + size, at + Vector2(size.x * 0.5, size.y * 0.4),
			at + Vector2(0.0, size.y)])

func _ask_the_shade() -> void:
	var area := ShadeArea.new()
	var laid: Array[String] = []
	for n in _draw.randi_range(1, 5):
		var outline := _some_outline()
		laid.append(_outline(outline))
		area.lay(outline)
	var rects: Array[Rect2] = [Rect2(20.0, 20.0, 40.5, 60.0), Rect2(60.5, 20.0, 50.0, 90.25)]
	var beside: Array[PackedVector2Array] = [_some_outline(), _some_outline()]
	var box := area.bounds()
	_out.store_line(" ".join(["shade", "/".join(laid), "/".join(beside.map(_outline)), _area(area), _area(area.within(rects)),
			_area(area.without(beside)), _place(box.position) + _place(box.size),
			_number(ShadeArea.size_of(beside[0]))]))

func _ask_the_caret() -> void:
	var at := Vector2(_draw.randf_range(0.0, 5000.0), _draw.randf_range(0.0, 5000.0))
	var width := _draw.randf_range(4.0, 30.0)
	var points := PackedVector2Array([at + Vector2(-width, -width * 0.8), at + Vector2(width, -width * 0.8),
			at + Vector2(0.0, width * 0.5)])
	_out.store_line(" ".join(["caret", _place(at), _number(width), _outline(points),
			_outline(Sprites._inset_triangle(points, width * Sprites.HOLLOW_BAND_SHARE))]))

func _some_color() -> Color:
	return Color(_draw.randf(), _draw.randf(), _draw.randf())

func _color(color: Color) -> String:
	return PackedFloat32Array([color.r, color.g, color.b]).to_byte_array().hex_encode()

func _ask_the_halo() -> void:
	var rim := EntityHalo.new(func(_canvas: CanvasItem) -> void: pass, func() -> float: return 0.0)
	var steps: Array[String] = []
	for wanted in 3:
		var strength := _draw.randi_range(0, 2) * 0.5
		var color := _some_color()
		rim.set_glow(strength * EntityHalo.MAX_ALPHA, color)
		for n in _draw.randi_range(1, 60):
			var delta := _draw.randf_range(0.008, 0.05)
			rim._process(delta)
			steps.append(":".join([_number(strength), _color(color), _number(delta), _number(rim._alpha), _color(rim._colour)]))
	var ring := PackedVector2Array(EntityHalo.trace_offsets(0.0))
	_out.store_line(" ".join(["halo", _outline(ring), "/".join(steps)]))
	rim.free()
