extends SceneTree
## Draws the lists of `scenes.json` with the old game's own pieces (its sheets, shaders, halo, caret, shade and harbor) at
## 1280 by 720 px, one PNG each, for the painter's pictures to be laid beside. `compare.sh` runs it.

const SIZE := Vector2i(1280, 720)

var _atlas := AtlasLibrary.new()
var _view: SubViewport
var _world: Node2D
var _scenes: Array

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_scenes = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	for group: StringName in AtlasTable.baked().groups():
		_atlas.acquire(group)
	# The root is in the tree only from the first frame on.
	await process_frame
	for number in _scenes.size():
		await _draw_scene(_scenes[number], "%s/%d.png" % [args[1], number])
	quit()

func _draw_scene(scene: Dictionary, to: String) -> void:
	_view = SubViewport.new()
	_view.size = SIZE
	_view.disable_3d = true
	# The window has it from the project's setting, a view of its own has not.
	_view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_view)
	var shown := _rect(scene.view)
	var camera := Transform2D(0.0, Vector2(SIZE) / shown.size, 0.0, -shown.position * Vector2(SIZE) / shown.size)
	_view.canvas_transform = camera
	_world = Node2D.new()
	_view.add_child(_world)
	var modulate := CanvasModulate.new()
	modulate.color = _color(scene.light)
	_view.add_child(modulate)
	var screen := CanvasLayer.new()
	screen.layer = 2
	_view.add_child(screen)
	var water: HarborWater = null
	for item: Dictionary in scene.items:
		if item.do == "water":
			water = HarborWater.new(item.foot)
			_view.add_child(water)
			_lay_the_water(item, water)
			continue
		var node := _node(item)
		(screen if item.get("screen", false) or item.do == "drain" else _world).add_child(node)
	if water != null:
		var seconds: float = scene.seconds
		for tick in int(seconds * 60.0) + 1:
			water.show_to(shown, tick / 60.0)
			await process_frame
	for n in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	_view.get_texture().get_image().save_png(to)
	_view.queue_free()
	await process_frame

func _rect(of: Array) -> Rect2:
	return Rect2(of[0], of[1], of[2], of[3])

func _place(of: Array) -> Vector2:
	return Vector2(of[0], of[1])

func _color(of: Array) -> Color:
	return Color(of[0], of[1], of[2], of[3] if of.size() > 3 else 1.0)

func _places(of: Array) -> PackedVector2Array:
	return PackedVector2Array(of.map(_place))

func _lay_the_water(item: Dictionary, water: HarborWater) -> void:
	var holder := Node2D.new()
	holder.material = water.laying()
	holder.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	holder.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_world.add_child(holder)
	holder.draw.connect(func() -> void:
		for column in int(item.columns):
			var strip := Rect2(item.from + column * 32.0, item.foot - HarborWater.UP, 32.0, HarborWater.UP)
			holder.draw_texture_rect_region(water.picture(), strip, water.stone_region_for(strip))
			holder.draw_texture_rect_region(water.picture(), strip, water.region_for(strip)))
	var cells: Array[Vector2i] = []
	for row in int(item.rows):
		for column in int(item.columns):
			cells.append(Vector2i(int(item.from) / 32 + column, int(item.foot) / 32 + row))
	var surface := SceneryWater.new()
	surface.use_water(water)
	surface.configure(cells, TileGrid.even())
	_world.add_child(surface)

func _node(item: Dictionary) -> CanvasItem:
	var node := Node2D.new()
	var tint := _color(item.get("tint", [1, 1, 1, 1]))
	match String(item.get("shine", "")):
		"own":
			node.material = LampShine.laid_material()
		"light":
			node.material = LampShine._added_material()
		"doorway":
			var door := ShaderMaterial.new()
			door.shader = preload("res://assets/shaders/doorway.gdshader")
			var opening := _rect(item.opening)
			door.set_shader_parameter("opening", Vector4(opening.position.x, opening.position.y, opening.end.x, opening.end.y))
			node.material = door
	if item.get("smooth", false):
		node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	match String(item.do):
		"picture":
			node.draw.connect(_draw_picture.bind(node, item, tint, Vector2.ZERO))
		"number":
			node.material = _atlas.material_of(item.p)
			node.draw.connect(func() -> void:
				node.draw_texture_rect(_atlas.region_by_number(item.p, node), _rect(item.on), false, tint))
		"part":
			node.draw.connect(func() -> void:
				node.draw_texture_rect_region(_atlas.region(item.p), _rect(item.on), _rect(item.part), tint))
		"tiled":
			node.draw.connect(func() -> void:
				var texture := _atlas.region(item.p)
				for piece in RectCut.parts(_rect(item.on), texture.get_size(), _place(item.anchor)):
					var from := RectCut.offset_of(piece.position, texture.get_size(), _place(item.anchor))
					node.draw_texture_rect_region(texture, piece, Rect2(from, piece.size), tint))
		"faded":
			node.draw.connect(func() -> void: _draw_faded(node, item))
		"oval":
			node.draw.connect(func() -> void:
				node.draw_texture_rect(_atlas.region(GroundShape.SHADOW_OVAL_PICTURE), _rect(item.on), false, Palette.SHADOW))
		"fill":
			node.draw.connect(func() -> void: node.draw_rect(_rect(item.on), tint))
		"outline":
			var area := ShadeArea.new()
			area.lay(_places(item.points))
			node.draw.connect(func() -> void: ShadowDrawer.new().shade(node, area))
		"line":
			node.draw.connect(func() -> void: node.draw_polyline(_places(item.points), tint, item.width))
		"slant":
			node.draw.connect(func() -> void:
				var part := _rect(item.part)
				node.draw_set_transform_matrix(Transform2D(_place(item.right) / part.size.x, _place(item.down) / part.size.y, _place(item.at)))
				node.draw_texture_rect_region(_atlas.region(item.p), Rect2(Vector2.ZERO, part.size), part, tint))
		"caret":
			node.draw.connect(func() -> void: _draw_carets(node, item))
		"halo":
			node.material = EntityHalo.shared_material()
			var glow := _color(item.color)
			glow.a = item.strength * EntityHalo.MAX_ALPHA
			node.set_instance_shader_parameter("halo_colour", glow)
			node.draw.connect(func() -> void:
				for by in EntityHalo.trace_offsets(0.0):
					for one: Dictionary in item.of:
						_draw_picture(node, one, Color.WHITE, by))
		"drain":
			var gray := ColorRect.new()
			gray.size = SIZE
			var drain := ShaderMaterial.new()
			drain.shader = preload("res://assets/shaders/loss_drain.gdshader")
			drain.set_shader_parameter("drained", item.drained)
			drain.set_shader_parameter("vignette", item.rim)
			drain.set_shader_parameter("clear_share", item.clear)
			gray.material = drain
			node.free()
			return gray
	return node

func _draw_picture(node: Node2D, item: Dictionary, tint: Color, by: Vector2) -> void:
	var texture := _atlas.region(item.p)
	var on: Rect2
	if item.has("foot"):
		on = Rect2(_place(item.foot) - Vector2(texture.get_width() / 2.0, texture.get_height()), texture.get_size())
	else:
		on = _rect(item.on)
	on.position += by
	var side := -1.0 if item.get("mirror", false) else 1.0
	node.draw_set_transform(on.get_center(), item.get("angle", 0.0), Vector2(side, 1.0))
	node.draw_texture_rect(texture, Rect2(-on.size * 0.5, on.size), false, tint)

## As `EventDrawer.paint_faded()` lays it.
func _draw_faded(node: Node2D, item: Dictionary) -> void:
	var texture := _atlas.region(item.p)
	var whole := _rect(item.whole)
	var outline := _places(item.points)
	var texels := texture.region.size / whole.size
	var on_the_page := PackedVector2Array()
	var colours := PackedColorArray()
	for i in outline.size():
		var texel := ((outline[i] - whole.position) * texels).clamp(Vector2(0.5, 0.5),
				texture.region.size - Vector2(0.5, 0.5))
		on_the_page.append((texture.region.position + texel) / texture.atlas.get_size())
		colours.append(Color(1.0, 1.0, 1.0, item.shares[i]))
	node.draw_polygon(outline, colours, on_the_page, texture.atlas)

func _draw_carets(node: Node2D, item: Dictionary) -> void:
	var tips: Array[Vector2] = [_place(item.at)]
	if item.double:
		var upper := _place(item.at) - Vector2(0.0, item.width * 0.85)
		if item.hollow:
			tips.push_front(upper)
		else:
			tips.push_back(upper)
	for tip in tips:
		Sprites.draw_caret(node, tip, item.width, _color(item.color), item.hollow)
