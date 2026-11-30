extends SceneTree
## Scratch directory for the repacked pages: ATLAS_PROBE_OUT, else a folder under /tmp.
var OUT: String = OS.get_environment("ATLAS_PROBE_OUT") if OS.has_environment("ATLAS_PROBE_OUT") else "/tmp/atlas-still-costs-probe"
func _init() -> void:
	var buf := FileAccess.get_file_as_bytes(OUT + "/current_repack.webp")
	var raw := Image.new()
	raw.load_webp_from_buffer(buf)
	var dec: Array[float] = []
	var tex: Array[float] = []
	for _round in 40:
		var t0 := Time.get_ticks_usec()
		var img := Image.new()
		img.load_webp_from_buffer(buf)
		var t1 := Time.get_ticks_usec()
		ImageTexture.create_from_image(raw)
		var t2 := Time.get_ticks_usec()
		dec.append((t1 - t0) / 1000.0)
		tex.append((t2 - t1) / 1000.0)
	dec.sort()
	tex.sort()
	print("webp decode of the events page: min %.1f median %.1f max %.1f ms" % [dec[0], dec[20], dec[39]])
	print("texture creation from decoded image (headless dummy renderer, no GPU): min %.2f median %.2f max %.2f ms" % [tex[0], tex[20], tex[39]])
	quit()
