extends SceneTree
## Asks the engine for the outlines of made pictures, which the bake without Godot traces itself
## (`BitMap.opaque_to_polygons()`), and writes one line a picture: `ask.sh` beside this runs it.
##
## A line is `slack rows outlines`: how far an outline may stand from the picture's edge, the picture's
## rows with `#` for a solid px and `.` for a clear one, split by `/`, and the engine's outlines, the
## numbers of one split by commas and two by semicolons, `-` where there is none.
##
## Handed a file alone, it asks again for the pictures of that file's lines, their first two words, and
## writes the answers in their place. Handed a count after the file, it draws that many pictures from a
## generator of a fixed seed and writes their lines: half of them small ones, where px touch by a corner
## alone and saddles fall often, and every fifth with a wide slack, the only kind at which the engine
## joins an outline's last corner to its first.

## The slack the old game traces with (`RoofSilhouettes.OUTLINE_SLACK`), and the wide one.
const SLACK := 0.75
const WIDE_SLACK := 5.0


func _initialize() -> void:
	var arguments := OS.get_cmdline_user_args()
	var file := arguments[0]
	var said := arguments[1] if arguments.size() > 1 else ""
	var count := said.to_int() if said.is_valid_int() else 0
	var lines := _drawn(count) if count > 0 else _asked_again(file)
	var out := FileAccess.open(file, FileAccess.WRITE)
	if lines.is_empty() or out == null:
		printerr("outlines.gd: nothing to ask, or cannot write %s" % file)
		quit(1)
		return
	out.store_string("\n".join(lines) + "\n")
	out.close()
	quit()


func _asked_again(file: String) -> PackedStringArray:
	var lines: PackedStringArray = []
	for line in FileAccess.get_file_as_string(file).split("\n", false):
		var words := line.split(" ")
		lines.append(_line(words[0].to_float(), Array(words[1].split("/"))))
	return lines


func _drawn(count: int) -> PackedStringArray:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var lines: PackedStringArray = []
	for i in count:
		var small := i % 2 == 0
		var wide := rng.randi_range(2, 4) if small else rng.randi_range(5, 16)
		var high := rng.randi_range(2, 4) if small else rng.randi_range(5, 16)
		var share := rng.randf_range(0.25, 0.85)
		var rows: Array[String] = []
		for y in high:
			var row := ""
			for x in wide:
				row += "#" if rng.randf() < share else "."
			rows.append(row)
		if "".join(rows).contains("#"):
			lines.append(_line(WIDE_SLACK if i % 5 == 3 else SLACK, rows))
	return lines


func _line(slack: float, rows: Array) -> String:
	var first: String = rows[0]
	var bits := BitMap.new()
	bits.create(Vector2i(first.length(), rows.size()))
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if row[x] == "#":
				bits.set_bit(x, y, true)
	var outlines: PackedStringArray = []
	var whole := Rect2i(Vector2i.ZERO, bits.get_size())
	for outline: PackedVector2Array in bits.opaque_to_polygons(whole, slack):
		var numbers: PackedStringArray = []
		for place in outline:
			numbers.append("%d,%d" % [int(place.x), int(place.y)])
		outlines.append(",".join(numbers))
	var said := ";".join(outlines) if not outlines.is_empty() else "-"
	return "%s %s %s" % [str(slack), "/".join(PackedStringArray(rows)), said]
