extends SceneTree
const Library := preload("res://src/visuals/atlas_library.gd")
## Scratch directory for the repacked pages: ATLAS_PROBE_OUT, else a folder under /tmp.
var OUT: String = OS.get_environment("ATLAS_PROBE_OUT") if OS.has_environment("ATLAS_PROBE_OUT") else "/tmp/atlas-still-costs-probe"

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var regions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/atlases/baked/regions.json"))["regions"]
	var page := Image.load_from_file(ProjectSettings.globalize_path("res://assets/atlases/baked/events.png"))
	page.convert(Image.FORMAT_RGBA8)
	var names: Array[String] = []
	for n: String in regions.keys():
		if regions[n]["group"] == "events":
			names.append(n)
	names.sort()
	var full: Array[Image] = []
	var trimmed: Array[Image] = []
	for n in names:
		var r: Array = regions[n]["rect"]
		var img := page.get_region(Rect2i(r[0], r[1], r[2], r[3]))
		full.append(img)
		var used := img.get_used_rect()
		if used.size.x == 0:
			used = Rect2i(0, 0, 1, 1)
		trimmed.append(img.get_region(used))
	_variant("current_repack", full, false, 0)
	_variant("trim", trimmed, false, 2)
	_variant("dedup", full, true, 0)
	_variant("trim_dedup", trimmed, true, 2)
	_time()
	quit()

func _variant(label: String, images: Array[Image], dedup: bool, border: int) -> void:
	var uniq: Array[Image] = []
	var seen := {}
	for img in images:
		var key := str(img.get_size()) + str(hash(img.get_data()))
		if dedup and seen.has(key):
			continue
		seen[key] = true
		uniq.append(img)
	var sizes: Array[Vector2i] = []
	for img in uniq:
		sizes.append(img.get_size() + Vector2i(border, border))
	var layout := Library.plan(sizes)
	var size: Vector2i = layout["size"]
	var out := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for i in uniq.size():
		var rect: Rect2i = layout["regions"][i]
		out.blit_rect(uniq[i], Rect2i(Vector2i.ZERO, uniq[i].get_size()), rect.position + Vector2i(border / 2, border / 2))
	out.save_png(OUT + "/" + label + ".png")
	var buf := out.save_webp_to_buffer(true)
	var f := FileAccess.open(OUT + "/" + label + ".webp", FileAccess.WRITE)
	f.store_buffer(buf)
	f.close()
	print("%s: %d members -> %d unique, page %dx%d = %.2f MiB RGBA, lossless webp %d KiB" % [label, images.size(), uniq.size(), size.x, size.y, size.x * size.y * 4 / 1048576.0, buf.size() / 1024])

func _time() -> void:
	var labels: Array[String] = ["current_repack", "trim", "dedup", "trim_dedup"]
	var bufs: Dictionary = {}
	for l: String in labels:
		bufs[l] = FileAccess.get_file_as_bytes(OUT + "/" + l + ".webp")
	var times: Dictionary = {}
	for l: String in labels:
		times[l] = []
	for _round in 40:
		for l: String in labels:
			var t0 := Time.get_ticks_usec()
			var img := Image.new()
			img.load_webp_from_buffer(bufs[l])
			ImageTexture.create_from_image(img)
			(times[l] as Array).append((Time.get_ticks_usec() - t0) / 1000.0)
	for l: String in labels:
		var a: Array = times[l]
		a.sort()
		print("decode+texture %s: min %.1f median %.1f p90 %.1f max %.1f ms (40 interleaved rounds)" % [l, a[0], a[20], a[36], a[39]])
