extends RefCounted
## **Hears what the old game lays on its canvas**, and says what is on the picture at the end of a step.
##
## A canvas cannot be asked what it was handed, and an engine's function cannot be stood in front of by a subclass. So before
## the game is made, `listen()` gives every script of `src/` that draws a source of its own again, in memory alone, in which
## each of the engine's drawing calls goes to the function of its name here: that one notes the call and hands it on. What is
## drawn, where and when is decided by the old code and never by this. The names of the pictures are those the library of the
## game is asked for (`NamingLibrary` of `game/recordings/street-things/sinks.gd`).
##
## A canvas item keeps what it was drawn with until it draws again, and so does its page here.

const Sinks := preload("res://game/recordings/street-things/sinks.gd")
const SOURCES := "res://src"
const PLACE := "res://game/recordings/steps/heard/canvas.gd"
## Drawn on no canvas: the letters a font is made ready for.
const NEVER_SHOWN: Array[String] = ["res://src/ui/scratch_canvas.gd"]
const CALLS: Array[String] = ["texture_rect_region", "texture_rect", "texture", "colored_polygon", "polygon", "rect", "polyline",
		"line", "circle", "arc", "string", "set_transform_matrix", "set_transform"]
const SCREEN := 12
## The layers whose order is the feet, by `DrawLayer.Layer`.
const BY_FEET: Array[int] = [DrawLayer.Layer.BUILDINGS, DrawLayer.Layer.ENTITIES, DrawLayer.Layer.WARNING]
const WHOLE := Rect2()
const FILLED := "rectangle"
const OUTLINE := "outline"
const LINE := "line"
const NO_COAT := -1

## What the still ground is laid by: dawn's, and compared there.
const STILL: Array[String] = ["scenery_region.gd", "city_decals.gd", "building_shadows.gd"]
## What stands on the still ground and moves.
const MOVING: Array[String] = ["scenery_water.gd", "sea_wall_splash.gd"]
## The harbor's one picture holds two: the water with its splash, and under them how wet the wall's stone is.
const WATER := "harbor"
const WET_STONE := "harbor stone"
## The developer's own lines, which tell what the machine measures.
const OF_THE_MACHINE := "Status"

static var pages: Dictionary[int, Page] = {}
## The engine's kinds of item that lay nothing by themselves.
const LAYS_NOTHING: Array[String] = ["Node2D", "Control", "Camera2D", "CanvasModulate", "CanvasGroup", "CollisionShape2D",
		"CollisionPolygon2D", "CharacterBody2D", "StaticBody2D", "AnimatableBody2D", "Area2D", "Marker2D",
		"AudioStreamPlayer2D", "VisibleOnScreenNotifier2D", "Container", "BoxContainer", "VBoxContainer", "HBoxContainer",
		"MarginContainer", "CenterContainer", "GridContainer", "AspectRatioContainer"]

## What was seen and has no line in the list, each once.
static var surprises: Dictionary[String, bool] = {}


## What one canvas item was last drawn with.
class Page extends RefCounted:
	var item: CanvasItem
	var calls: Array[Call] = []
	## Where the calls that follow are laid, in the item's own frame.
	var base := Transform2D.IDENTITY
	## Of a halo, the first of the places its owner is traced at.
	var first := Transform2D.IDENTITY
	var is_left_out := false
	## No script draws it: the engine does, from what it is set to.
	var draws_itself := false

	func _init(of: CanvasItem) -> void:
		item = of
		is_left_out = of.name == OF_THE_MACHINE
		draws_itself = of.get_class() not in LAYS_NOTHING
		var its_own := of.get_script() as Script
		var over: Node = null if its_own != null and its_own.resource_path.get_file() in MOVING else of
		while over is CanvasItem and not is_left_out:
			var script := over.get_script() as Script
			is_left_out = script != null and script.resource_path.get_file() in STILL
			over = over.get_parent()


## One call: which picture and part of it, laid into `rect` of the frame `base`.
class Call extends RefCounted:
	var picture: String
	var part: Rect2
	var base: Transform2D
	var rect: Rect2
	var tint: Color
	var coat: int


## One thing on the picture and what it is put in order by.
class Seen extends RefCounted:
	var layer := 0
	var order := 0
	var feet := Vector2.ZERO
	## Of a thing on the screen, the place of its `CanvasLayer` among its own parent's children: the engine puts layers of
	## one number in this order, not in the tree's.
	var layer_index := 0
	var item: CanvasItem
	var things: Array = []


## Gives each script that draws its listening source. Before the game is made: a script that has an instance keeps its own.
static func listen() -> bool:
	var drawing := RegEx.create_from_string("(?<!func )(?<![\\w.])((?:\\w+\\.)*)draw_(%s)\\(" % "|".join(CALLS))
	var ready := true
	for path in _scripts_in(SOURCES):
		if path in NEVER_SHOWN:
			continue
		var source := FileAccess.get_file_as_string(path)
		var heard := "_HEARD_%x" % path.hash()
		var told := ""
		var from := 0
		for found in drawing.search_all(source):
			var canvas := found.get_string(1).trim_suffix(".")
			told += source.substr(from, found.get_start() - from) + "%s.%s(%s, " % [heard, found.get_string(2),
					canvas if canvas != "" else "self"]
			from = found.get_end()
		told += source.substr(from)
		told = told.replace("RenderingServer.canvas_item_clear(get_canvas_item())", "%s.clear(self)" % heard)
		told = told.replace("RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), ", "%s.triangles(canvas, " % heard)
		# A picture that fades is laid by its page alone, which has no name.
		told = told.replace("on_the_page, texture.atlas)", "on_the_page, texture)")
		# Each thing where it is after the step, none between two.
		told = told.replace("Engine.get_physics_interpolation_fraction()", "1.0")
		_name_what_is_not_heard(path, told)
		if told == source:
			continue
		var script := load(path) as GDScript
		script.source_code = told + "\nconst %s := preload(\"%s\")\n" % [heard, PLACE]
		# Its inner classes stay the ones that every other script was made with.
		if script.reload(true) != OK:
			push_error("steps: %s cannot be heard drawing" % path)
			ready = false
	return ready


## Names each call that still goes to the engine past the functions here: one of the canvas's own drawing, or what is laid on a
## canvas by its number.
static func _name_what_is_not_heard(path: String, source: String) -> void:
	var laying := RegEx.create_from_string("\\b(draw_\\w+|canvas_item_add_\\w+|get_canvas_item)\\(")
	for line in source.split("\n"):
		for found in laying.search_all(line.get_slice("#", 0)):
			var called := found.get_string(1)
			if called.begins_with("draw_") and not ClassDB.class_has_method("CanvasItem", called):
				continue
			surprises["%s() in %s" % [called, path]] = true


static func _scripts_in(folder: String) -> PackedStringArray:
	var found := PackedStringArray()
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			found.append(folder.path_join(file))
	for inner in DirAccess.get_directories_at(folder):
		found.append_array(_scripts_in(folder.path_join(inner)))
	return found


## Takes note of a canvas item just come into the tree. Its page is turned before whoever else listens to its drawing draws.
static func node_came(node: Node) -> void:
	var item := node as CanvasItem
	if item == null or pages.has(item.get_instance_id()):
		return
	pages[item.get_instance_id()] = Page.new(item)
	var others := item.draw.get_connections()
	for other: Dictionary in others:
		item.draw.disconnect(other["callable"] as Callable)
	item.draw.connect(_turn.bind(item))
	for other: Dictionary in others:
		item.draw.connect(other["callable"] as Callable, other["flags"] as int)


static func forget() -> void:
	pages.clear()
	surprises.clear()


static func _turn(item: CanvasItem) -> void:
	var page := _page_of(item)
	page.calls.clear()
	page.base = Transform2D.IDENTITY
	page.first = Transform2D.IDENTITY


static func _page_of(item: CanvasItem) -> Page:
	var page: Page = pages.get(item.get_instance_id())
	if page == null:
		page = Page.new(item)
		pages[item.get_instance_id()] = page
	return page


static func _note(item: CanvasItem, picture: String, part: Rect2, rect: Rect2, tint: Color, coat := NO_COAT) -> void:
	var page := _page_of(item)
	if page.is_left_out:
		return
	if item is EntityHalo:
		# Its owner is traced at twelve places, each the base of all that is laid there; the first says it.
		var base := Sprites.base_transform_of(item)
		if page.calls.is_empty():
			page.first = base
		elif base != page.first:
			return
	var call := Call.new()
	call.picture = picture
	call.part = part
	call.base = page.base
	call.rect = rect.abs()
	call.tint = tint
	call.coat = coat
	page.calls.append(call)


static func _note_picture(item: CanvasItem, texture: Texture2D, part: Rect2, rect: Rect2, tint: Color) -> void:
	if texture == null or _page_of(item).is_left_out:
		return
	var by_number := item.material is ShaderMaterial and (item.material as ShaderMaterial).shader == AtlasLibrary.COLORS_BY_NUMBER
	if texture is ViewportTexture:
		var is_stone := part.position.y >= HarborWater.STONE_ROW
		if is_stone:
			part.position.y -= HarborWater.STONE_ROW
		_note(item, WET_STONE if is_stone else WATER, part, rect, tint)
		return
	_note(item, name_of(texture, item), part, rect, tint, 0 if by_number else NO_COAT)


static func name_of(texture: Texture2D, item: CanvasItem) -> String:
	if texture.has_meta(&"named"):
		return str(texture.get_meta(&"named"))
	if texture.resource_path != "":
		return texture.resource_path
	var script := item.get_script() as Script
	surprises["a picture without a name, of %s" % (script.resource_path if script else item.get_class())] = true
	return "?"


static func _box_of(points: PackedVector2Array) -> Rect2:
	var box := Rect2(points[0], Vector2.ZERO) if not points.is_empty() else Rect2()
	for point in points:
		box = box.expand(point)
	return box


# ------------------------------------------------- the engine's calls by their names ---

static func texture(canvas: CanvasItem, picture: Texture2D, at: Vector2, tint := Color.WHITE) -> void:
	canvas.draw_texture(picture, at, tint)
	_note_picture(canvas, picture, WHOLE, Rect2(at, picture.get_size()), tint)


static func texture_rect(canvas: CanvasItem, picture: Texture2D, rect: Rect2, tile: bool, tint := Color.WHITE,
		transpose := false) -> void:
	canvas.draw_texture_rect(picture, rect, tile, tint, transpose)
	if tile or transpose:
		surprises["a picture that is tiled or laid across"] = true
	_note_picture(canvas, picture, WHOLE, rect, tint)


static func texture_rect_region(canvas: CanvasItem, picture: Texture2D, rect: Rect2, part: Rect2, tint := Color.WHITE,
		transpose := false, clip := true) -> void:
	canvas.draw_texture_rect_region(picture, rect, part, tint, transpose, clip)
	_note_picture(canvas, picture, WHOLE if part == Rect2(Vector2.ZERO, picture.get_size()) else part, rect, tint)


static func colored_polygon(canvas: CanvasItem, points: PackedVector2Array, color: Color) -> void:
	canvas.draw_colored_polygon(points, color)
	_note(canvas, OUTLINE, WHOLE, _box_of(points), color)


## A picture that fades from corner to corner: the part its corners read, as strong as at its strongest.
static func polygon(canvas: CanvasItem, points: PackedVector2Array, colors: PackedColorArray, uvs: PackedVector2Array,
		picture: AtlasTexture) -> void:
	canvas.draw_polygon(points, colors, uvs, picture.atlas)
	var tint := colors[0]
	for color in colors:
		tint.a = maxf(tint.a, color.a)
	var read := _box_of(uvs)
	var sheet := picture.atlas.get_size()
	_note_picture(canvas, picture, Rect2(read.position * sheet - picture.region.position, read.size * sheet), _box_of(points), tint)


static func triangles(canvas: CanvasItem, order: PackedInt32Array, points: PackedVector2Array, colors: PackedColorArray) -> void:
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), order, points, colors)
	_note(canvas, OUTLINE, WHOLE, _box_of(points), colors[0])


static func rect(canvas: CanvasItem, box: Rect2, color: Color, filled := true, width := -1.0) -> void:
	canvas.draw_rect(box, color, filled, width)
	_note(canvas, FILLED if filled else LINE, WHOLE, box, color)


static func polyline(canvas: CanvasItem, points: PackedVector2Array, color: Color, width := -1.0, smooth := false) -> void:
	canvas.draw_polyline(points, color, width, smooth)
	_note(canvas, LINE, WHOLE, _box_of(points), color)


static func line(canvas: CanvasItem, from: Vector2, to: Vector2, color: Color, width := -1.0) -> void:
	canvas.draw_line(from, to, color, width)
	_note(canvas, LINE, WHOLE, _box_of([from, to]), color)


static func circle(canvas: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	canvas.draw_circle(at, radius, color)
	_note(canvas, OUTLINE, WHOLE, Rect2(at, Vector2.ZERO).grow(radius), color)


static func arc(canvas: CanvasItem, at: Vector2, radius: float, from: float, to: float, points: int, color: Color,
		width := -1.0, smooth := false) -> void:
	canvas.draw_arc(at, radius, from, to, points, color, width, smooth)
	_note(canvas, LINE, WHOLE, Rect2(at, Vector2.ZERO).grow(radius), color)


static func string(canvas: CanvasItem, font: Font, at: Vector2, text: String, alignment := HORIZONTAL_ALIGNMENT_LEFT,
		width := -1.0, size := 16, color := Color.WHITE) -> void:
	canvas.draw_string(font, at, text, alignment, width, size, color)
	_note(canvas, text, WHOLE, Rect2(at, Vector2(0.0, size)), color)


static func set_transform(canvas: CanvasItem, at: Vector2, turned := 0.0, scale := Vector2.ONE) -> void:
	canvas.draw_set_transform(at, turned, scale)
	_page_of(canvas).base = Transform2D(turned, scale, 0.0, at)


static func set_transform_matrix(canvas: CanvasItem, base: Transform2D) -> void:
	canvas.draw_set_transform_matrix(base)
	_page_of(canvas).base = base


static func clear(canvas: CanvasItem) -> void:
	RenderingServer.canvas_item_clear(canvas.get_canvas_item())
	_turn(canvas)


# ------------------------------------------------------------- what is on the picture ---

## Everything drawn that touches `view`, a part of the world, and then what is on the screen, as the quantities of `drawn`. The
## names go to `words`.
static func say(view: Rect2, words: Array) -> Array:
	var seen: Array[Seen] = []
	for id: int in pages.keys():
		var page := pages[id]
		if not is_instance_valid(page.item):
			pages.erase(id)
			continue
		if page.is_left_out or page.calls.is_empty() and not page.draws_itself:
			continue
		var item := page.item
		if not item.is_visible_in_tree() or item.get_viewport() != item.get_tree().root:
			continue
		if page.draws_itself:
			_note_what_the_engine_draws(page)
		var one := _seen(page, view, words)
		if not one.things.is_empty():
			seen.append(one)
	# As they stand in the tree, and then as the engine puts them in order, by its own steps. Two layers of one number and one
	# place among their parents the engine puts by the age of their canvases, which the tree's order stands for here.
	seen.sort_custom(func(one: Seen, two: Seen) -> bool: return two.item.is_greater_than(one.item))
	_put_behind_their_owners(seen)
	for at in seen.size():
		seen[at].order = at
	seen.sort_custom(_comes_first)
	var said := []
	for one in seen:
		said.append_array(one.things)
	return said


## What is drawn behind its parent comes right before it and all that is a part of it.
static func _put_behind_their_owners(seen: Array[Seen]) -> void:
	for from in seen.size():
		var behind := seen[from]
		if not behind.item.show_behind_parent:
			continue
		var owner := behind.item.get_parent()
		var to := from
		while to > 0 and (seen[to - 1].item == owner or owner.is_ancestor_of(seen[to - 1].item) and not seen[to - 1].item.show_behind_parent):
			to -= 1
		seen.remove_at(from)
		seen.insert(to, behind)


static func _comes_first(one: Seen, two: Seen) -> bool:
	if one.layer != two.layer:
		return one.layer < two.layer
	if one.feet.is_equal_approx(two.feet):
		if one.layer_index != two.layer_index:
			return one.layer_index < two.layer_index
		return one.order < two.order
	return one.feet.y < two.feet.y


static func _seen(page: Page, view: Rect2, words: Array) -> Seen:
	var item := page.item
	var one := Seen.new()
	one.item = item
	var frame := item.get_global_transform()
	var screen := item.get_canvas_layer_node()
	if screen != null:
		one.layer = SCREEN
		one.feet.y = screen.layer
		one.layer_index = screen.get_index()
		frame = screen.get_final_transform() * frame
	else:
		one.layer = _layer_of(item)
		if one.layer in BY_FEET:
			one.feet.y = _feet_of(item)
	var tint := item.self_modulate
	var over: Node = item
	while over is CanvasItem:
		tint *= (over as CanvasItem).modulate
		over = over.get_parent() if not (over as CanvasItem).top_level else null
	if item is EntityHalo:
		# Its shader takes the outline alone, whatever the picture's own colors are.
		tint = item.get_instance_shader_parameter("halo_colour")
	for call in page.calls:
		if item is EntityHalo:
			call.tint = Color.WHITE
		_say_a_call(call, frame, tint, one, view, words)
	return one


static func _say_a_call(call: Call, frame: Transform2D, tint: Color, one: Seen, view: Rect2, words: Array) -> void:
	var laid := frame * call.base
	if one.layer != SCREEN and not (laid * call.rect).grow(0.001).intersects(view):
		return
	var color := call.tint * tint
	if color.a8 == 0:
		return
	var right := laid.basis_xform(Vector2(call.rect.size.x, 0.0))
	var down := laid.basis_xform(Vector2(0.0, call.rect.size.y))
	var at := laid * call.rect.position
	var is_mirrored := laid.determinant() < 0.0
	var size := Vector2(right.length(), down.length())
	if is_mirrored:
		# It is its own picture about its middle, and turned the other way round where it lies on its head.
		at += right
		# Never -0, which is another number to the bit, and half a turn the other way round.
		right = Vector2(0.0 - right.x, 0.0 - right.y)
	var turned := right.angle() if size.x > 0.0 else 0.0
	if not is_zero_approx(turned) and is_zero_approx(right.dot(down)):
		at = laid * call.rect.get_center() - size * 0.5
	words.append(call.picture)
	one.things.append_array([call.picture, call.part.position.x, call.part.position.y, call.part.size.x, call.part.size.y,
			one.layer, at.x, at.y, size.x, size.y, turned, int(is_mirrored), call.coat, color.to_abgr32()])


static func _layer_of(item: CanvasItem) -> int:
	var layer := item.z_index
	var over := item
	while over.z_as_relative:
		over = over.get_parent() as CanvasItem
		if over == null:
			break
		layer += over.z_index
	return layer


## The y of what the engine sorts `item` as: of the thing it is a part of, which stands among those put in order.
static func _feet_of(item: CanvasItem) -> float:
	var stands := item
	while stands != null:
		var over := stands.get_parent() as CanvasItem
		if over != null and over.y_sort_enabled:
			return stands.get_global_transform().origin.y
		stands = over
	return 0.0


## The things that no script draws, whose picture is what they are set to now.
static func _note_what_the_engine_draws(page: Page) -> void:
	var item := page.item
	if item is Sprite2D:
		page.calls.clear()
		var sprite := item as Sprite2D
		page.base = Transform2D.IDENTITY
		if sprite.flip_h or sprite.flip_v:
			page.base = Transform2D(0.0, Vector2(-1.0 if sprite.flip_h else 1.0, -1.0 if sprite.flip_v else 1.0), 0.0,
					sprite.get_rect().get_center() * 2.0 * Vector2(float(sprite.flip_h), float(sprite.flip_v)))
		_note_picture(sprite, sprite.texture, sprite.region_rect if sprite.region_enabled else WHOLE, sprite.get_rect(), Color.WHITE)
	elif item is ColorRect:
		page.calls.clear()
		_note(item, FILLED, WHOLE, Rect2(Vector2.ZERO, (item as ColorRect).size), (item as ColorRect).color)
	elif item is TextureRect:
		page.calls.clear()
		_note_picture(item, (item as TextureRect).texture, WHOLE, Rect2(Vector2.ZERO, (item as TextureRect).size), Color.WHITE)
	elif item is Label:
		page.calls.clear()
		_note_a_label(item as Label)
	elif item is RichTextLabel:
		page.calls.clear()
		_note_a_rich_label(item as RichTextLabel)
	else:
		surprises["what a %s lays (%s)" % [item.get_class(), item.name]] = true


static func _note_a_label(label: Label) -> void:
	var font := label.get_theme_font("font")
	var size := label.get_theme_font_size("font_size")
	var color := label.get_theme_color("font_color")
	var words := ""
	var box := Rect2()
	for at in label.text.length() + 1:
		var letter := label.get_character_bounds(at) if at < label.text.length() else Rect2()
		if words != "" and (at == label.text.length() or label.text[at] == "\n" or letter.has_area() and letter.position.y > box.position.y + 1.0):
			_note(label, words.strip_edges(), WHOLE, Rect2(box.position + Vector2(0.0, font.get_ascent(size)), Vector2(0.0, size)), color)
			words = ""
		if at < label.text.length() and label.text[at] != "\n":
			if words == "":
				box = letter
			words += label.text[at]


static func _note_a_rich_label(label: RichTextLabel) -> void:
	var font := label.get_theme_font("normal_font")
	var size := label.get_theme_font_size("normal_font_size")
	var color := label.get_theme_color("default_color")
	var text := label.get_parsed_text()
	for number in label.get_line_count():
		var span := label.get_line_range(number)
		var words := text.substr(span.x, span.y - span.x).strip_edges()
		if words == "":
			continue
		var from := (label.size.x - label.get_line_width(number)) * 0.5 \
				if label is HelpText or label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER else 0.0
		_note(label, words, WHOLE, Rect2(Vector2(from, label.get_line_offset(number) + font.get_ascent(size)), Vector2(0.0, size)), color)
