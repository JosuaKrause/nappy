extends Node
## Draws the water and the wall through the game's own classes, a clock step a frame, once for each slide in
## `VARIANTS` at each wall foot in `FEET`, and writes the record of when a line last touched the edge
## (`<variant>-<foot>.touch`, a frame after the other, eight bits a channel) into `$ZZ_OUT`. README.md says how it is run.

## A name, how far the slide swings along its sine, and the seconds from one push to the next.
const VARIANTS: Array = [
	["today", 0.0, 5.0], ["a4", 1.0, 4.0], ["a45", 1.0, 4.5], ["a5", 1.0, 5.0], ["a6", 1.0, 6.0], ["b5", 1.8, 5.0]]
const FEET: Array[float] = [5152.0, 7008.0]
const FRAMES := 3600
const FIRST_SECOND := 40.0

func _ready() -> void:
	_run.call_deferred()

func _materials(node: Node) -> Array[ShaderMaterial]:
	var found: Array[ShaderMaterial] = []
	for child in node.get_children():
		if child is ColorRect:
			found.append((child as ColorRect).material as ShaderMaterial)
		found.append_array(_materials(child))
	return found

func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var tiles: Array[SouthWaterTile] = []
	var records: Array[SubViewport] = []
	var names: Array[String] = []
	var touched: Array[PackedByteArray] = []
	for foot in FEET:
		for variant: Array in VARIANTS:
			var tile := SouthWaterTile.new()
			add_child(tile)
			tile.set_clock(FIRST_SECOND)
			var risen := tile.risen_from(foot)
			for drawing in _materials(tile):
				drawing.set_shader_parameter("surge", variant[1])
				drawing.set_shader_parameter("surge_period", variant[2])
			tile.keep_drawing(true)
			tiles.append(tile)
			records.append(risen.get_node("Touch") as SubViewport)
			names.append("%s-%d" % [variant[0], int(foot)])
			touched.append(PackedByteArray())
	for k in 4:
		await RenderingServer.frame_post_draw
	for moment in FRAMES:
		for tile in tiles:
			tile.set_clock(FIRST_SECOND + moment / 60.0)
		await RenderingServer.frame_post_draw
		for i in tiles.size():
			var image := records[i].get_texture().get_image()
			image.convert(Image.FORMAT_RGBA8)
			touched[i].append_array(image.get_data())
	for i in tiles.size():
		var file := FileAccess.open("%s/%s.touch" % [OS.get_environment("ZZ_OUT"), names[i]], FileAccess.WRITE)
		file.store_buffer(touched[i])
		file.close()
	get_tree().quit()
