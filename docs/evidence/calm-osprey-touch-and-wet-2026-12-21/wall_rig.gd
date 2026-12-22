extends SceneTree
## Draws the water's tile and the wall's picture through the game's own classes, a frame a clock step, and writes what
## they held to `$ZZ_OUT`: `now.rgba`, `bands.rgba` (the wall's picture) and `water.rgba` (48 rows of the tile around the
## wall's foot), each eight bits a channel, one frame under the other. README.md says how it is run.
func _initialize() -> void:
	run()
func env(key: String, other: String) -> String:
	return OS.get_environment(key) if OS.has_environment(key) else other
func run() -> void:
	var out := env("ZZ_OUT", "")
	var foot := float(env("ZZ_FOOT", "5152"))
	var count := int(env("ZZ_N", "1500"))
	var start := float(env("ZZ_START", "40"))
	var step := 1.0 / float(env("ZZ_FPS", "60"))
	var tile := SouthWaterTile.new()
	root.add_child(tile)
	tile.set_clock(start)
	var risen := tile.risen_from(foot)
	tile.keep_drawing(true)
	for k: int in 6:
		await RenderingServer.frame_post_draw
	var now := risen.get_node("Now") as SubViewport
	var rows := 48
	var nows := Image.create_empty(now.size.x, count, false, Image.FORMAT_RGBA8)
	var bands := Image.create_empty(384, risen.size.y * count, false, Image.FORMAT_RGBA8)
	var waters := Image.create_empty(384, rows * count, false, Image.FORMAT_RGBA8)
	for moment: int in count:
		tile.set_clock(start + moment * step)
		tile.keep_drawing(true)
		await RenderingServer.frame_post_draw
		nows.blit_rect(_of(now), Rect2i(Vector2i.ZERO, now.size), Vector2i(0, moment))
		bands.blit_rect(_of(risen), Rect2i(Vector2i.ZERO, risen.size), Vector2i(0, risen.size.y * moment))
		var w := _of(tile)
		for r: int in rows:
			waters.blit_rect(w, Rect2i(0, posmod(int(foot) - 24 + r, 384), 384, 1), Vector2i(0, moment * rows + r))
	for pair: Array in [["now", nows], ["bands", bands], ["water", waters]]:
		var file := FileAccess.open("%s/%s.rgba" % [out, pair[0]], FileAccess.WRITE)
		file.store_buffer((pair[1] as Image).get_data())
	print("done ", RenderingServer.get_video_adapter_name())
	quit()
func _of(picture: SubViewport) -> Image:
	var image := picture.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	return image
