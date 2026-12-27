extends SceneTree
## Asks the old game for the pictures it puts together as it starts, which the bake without Godot makes
## instead, and writes each as a PNG: `ask.sh` beside this runs it and says how.
##
## **What the old game blends from** is a region of its baked ground page, which holds each picture as the
## bake reads it: the PNG, its clear edges filled (`fix_alpha_edges()`), extruded round, and imported with
## no further change (`process/fix_alpha_border=false`). So the pictures are read here the same way, and no
## baked sheet is needed. The blending is the old game's own (`GroundLayers`).

const GRASS_LAYERS := "res://art/illustrated/svg-transfer/tiles/layers/"
const FAMILY := "res://art/illustrated/ground/"


## The old game's classes name its autoloads, which are not there before the first frame.
func _initialize() -> void:
	_ask.call_deferred()


func _ask() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	var base := _picture(GRASS_LAYERS + "grass_base.png")
	var features: Array[Image] = [
		_picture(GRASS_LAYERS + "grass_feature_a.png"),
		_picture(GRASS_LAYERS + "grass_feature_b.png"),
		_picture(GRASS_LAYERS + "grass_feature_c.png"),
	]
	var layers: GDScript = load("res://src/visuals/ground_layers.gd")
	var variants: int = layers.get_script_constant_map()["GRASS_VARIANTS"]
	for variant in variants:
		var tile: Image = layers.call("_grass_variant", base, features, variant)
		_store(tile, folder.path_join("grass_%d.png" % variant))
	var kit: GDScript = load("res://src/city/ground_kit.gd")
	var names: Array = kit.call("names")
	for picture: String in names:
		if kit.call("tinted_source_of", picture) == kit.call("source_of", picture):
			continue
		var curb := _picture(FAMILY + picture + ".png")
		var tinted: Image = layers.call("_tinted", curb, kit.call("tinted_part", picture))
		_store(tinted, folder.path_join(picture + "_on_the_route.png"))
	quit()


func _picture(path: String) -> Image:
	var image := Image.new()
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		printerr("ask.gd: cannot read %s" % path)
		quit(1)
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
	image.fix_alpha_edges()
	return image


func _store(picture: Image, path: String) -> void:
	if picture.save_png(path) != OK:
		printerr("ask.gd: cannot write %s" % path)
		quit(1)
