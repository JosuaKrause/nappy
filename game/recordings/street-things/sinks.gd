extends RefCounted
## Where the old game's own drawing goes while it is asked: the library that names the pictures it hands out, the
## drawers that keep what they are told to lay, and probes of the two scripts that draw straight on their own canvas.
## A probe is the old script's own source with its draw calls handed to a list, so what it draws and where is decided
## by the old code and never by this.

## What has been laid since it was last taken: `[rect, picture, part, is_mirrored, tint]` in the node's own frame.
var laid: Array[Array] = []
## What has been filled with a color: `[corners, color]`.
var filled: Array[Array] = []


## The library of the game, which remembers on each picture it hands out what it is called.
class NamingLibrary extends AtlasLibrary:
	## Overrides AtlasLibrary.region.
	func region(name: StringName) -> AtlasTexture:
		var texture := super(name)
		if texture != null:
			texture.set_meta(&"named", name)
		return texture

	## Overrides AtlasLibrary.region_by_number.
	func region_by_number(name: StringName, canvas: CanvasItem) -> AtlasTexture:
		var texture := super(name, canvas)
		if texture != null:
			texture.set_meta(&"named", name)
		return texture


class Scenery extends SceneryDrawer:
	var keep: Callable

	## Overrides SceneryDrawer.draw.
	func draw(_canvas: CanvasItem, texture: Texture2D, rect: Rect2, source: Rect2, tint := Color.WHITE,
			quarter_turns := 0) -> void:
		assert(quarter_turns == 0, "nothing that stands in a street is turned")
		keep.call(rect, texture, source, false, tint)


class Heads extends TrafficLightDrawer:
	var keep: Callable
	var library: AtlasLibrary

	## Overrides TrafficLightDrawer.draw_head.
	func draw_head(_canvas: CanvasItem, picture: StringName, foot: Vector2) -> void:
		var texture := library.region(picture)
		keep.call(Rect2(-foot, texture.get_size()), texture, Rect2(), false, Color.WHITE)


func lay(rect: Rect2, texture: Texture2D, part: Rect2, is_mirrored: bool, tint: Color) -> void:
	assert(texture != null and texture.has_meta(&"named"), "a picture nobody named was drawn")
	var named: StringName = texture.get_meta(&"named")
	laid.append([rect, named, part, is_mirrored, tint])


func scenery() -> Scenery:
	var drawer := Scenery.new()
	drawer.keep = lay
	return drawer


func heads(library: AtlasLibrary) -> Heads:
	var drawer := Heads.new(library)
	drawer.keep = lay
	drawer.library = library
	return drawer


## The script at `path` as it stands but for its class name and its draw calls, which go to `_rec_*` below.
func probe(path: String) -> GDScript:
	var source := FileAccess.get_file_as_string(path)
	assert(source != "", "no source at %s" % path)
	var lines: Array[String] = []
	for line in source.split("\n"):
		if line.begins_with("class_name "):
			continue
		line = line.replace("Sprites.draw_standing(self,", "_rec_standing(self,")
		line = line.replace("draw_texture(", "_rec_texture(")
		line = line.replace("draw_colored_polygon(", "_rec_polygon(")
		lines.append(line)
	lines.append("""
var keep: Callable
var keep_fill: Callable

func _rec_standing(_canvas: CanvasItem, texture: Texture2D, at: Vector2, size := Vector2.ZERO, flip_h := false,
		modulate_by := Color.WHITE) -> void:
	var extent := size if size != Vector2.ZERO else texture.get_size()
	keep.call(Sprites.standing_rect(at, extent), texture, Rect2(), flip_h, modulate_by)

func _rec_texture(texture: Texture2D, at: Vector2, modulate_by := Color.WHITE) -> void:
	keep.call(Rect2(at, texture.get_size()), texture, Rect2(), false, modulate_by)

func _rec_polygon(corners: PackedVector2Array, color: Color) -> void:
	keep_fill.call(corners, color)
""")
	var script := GDScript.new()
	script.source_code = "\n".join(lines)
	var error := script.reload()
	assert(error == OK, "the probe of %s does not compile" % path)
	return script


func fill(corners: PackedVector2Array, color: Color) -> void:
	filled.append([corners, color])
