extends Node
## Draws the water and the wall through the game's own classes, a clock step a frame, once for each way in `VARIANTS`
## at each wall foot in `FEET`, and writes into `$ZZ_OUT` two records, a frame after the other, eight bits a channel:
## when a line last touched the edge (`<variant>-<foot>.touch`), and how high the edge stands and how far the splash
## over it has come (`<variant>-<foot>.now`). README.md says how it is run.

## A name, and what the drawings are handed in place of the game's own values. A splash that the surge leaves alone
## is one of an even size and stay.
const EVEN_SPLASHES := {"splash_most": 9.0, "ease_size": 1.0, "ease_stay": 1.0, "push_stay": 1.0}
const VARIANTS: Array = [
	["today", {"surge": 0.0, "splash_most": 9.0}], ["slide", EVEN_SPLASHES], ["a", {}], ["b", {"surge": 1.8}]]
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
	var kept: Array[PackedByteArray] = []
	for foot in FEET:
		for variant: Array in VARIANTS:
			var tile := SouthWaterTile.new()
			add_child(tile)
			tile.set_clock(FIRST_SECOND)
			var risen := tile.risen_from(foot)
			var values: Dictionary = variant[1]
			for drawing in _materials(tile):
				for value: String in values:
					drawing.set_shader_parameter(value, values[value])
			tile.keep_drawing(true)
			tiles.append(tile)
			for record: String in ["Touch", "Now"]:
				records.append(risen.get_node(record) as SubViewport)
				names.append("%s-%d.%s" % [variant[0], int(foot), record.to_lower()])
				kept.append(PackedByteArray())
	for k in 4:
		await RenderingServer.frame_post_draw
	for moment in FRAMES:
		for tile in tiles:
			tile.set_clock(FIRST_SECOND + moment / 60.0)
		await RenderingServer.frame_post_draw
		for i in records.size():
			var image := records[i].get_texture().get_image()
			image.convert(Image.FORMAT_RGBA8)
			kept[i].append_array(image.get_data())
	for i in records.size():
		var file := FileAccess.open("%s/%s" % [OS.get_environment("ZZ_OUT"), names[i]], FileAccess.WRITE)
		file.store_buffer(kept[i])
		file.close()
	get_tree().quit()
