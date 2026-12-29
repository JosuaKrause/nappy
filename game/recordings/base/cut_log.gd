extends RefCounted
## Stands where the old game's shade, roofs and fire ask `Geometry2D` to cut two outlines, and writes each question down
## with the engine's answer while a file is open.

enum Cut { LESS, SHARED, TOGETHER }

## The scripts that cut outlines; there is no other in `src/`.
const CUTTERS: Array[String] = ["res://src/city/shade_area.gd", "res://src/city/roof_silhouettes.gd",
	"res://src/events/simulation/views/building_fire.gd"]

static var _file: FileAccess = null
## Of how many questions one is written.
static var _one_in := 1
static var _asked := 0


## Has every cutter ask this script in place of the engine. Only in memory, and before anything is made of them.
static func listen() -> void:
	for path in CUTTERS:
		var script: GDScript = load(path)
		var source := script.source_code
		for cut: String in ["clip", "intersect", "merge"]:
			source = source.replace("Geometry2D.%s_polygons(" % cut, "preload(\"%s\").%s(" % [
				"res://game/recordings/base/cut_log.gd", cut])
		assert(source != script.source_code)
		script.source_code = source
		assert(script.reload() == OK)


static func write_to(path: String, one_in: int) -> void:
	_file = FileAccess.open(path, FileAccess.WRITE)
	_one_in = one_in


## Gives how many questions there were.
static func close() -> int:
	_file.close()
	_file = null
	return _asked


static func clip(one: PackedVector2Array, other: PackedVector2Array) -> Array[PackedVector2Array]:
	return _noted(Cut.LESS, one, other, Geometry2D.clip_polygons(one, other))


static func intersect(one: PackedVector2Array, other: PackedVector2Array) -> Array[PackedVector2Array]:
	return _noted(Cut.SHARED, one, other, Geometry2D.intersect_polygons(one, other))


static func merge(one: PackedVector2Array, other: PackedVector2Array) -> Array[PackedVector2Array]:
	return _noted(Cut.TOGETHER, one, other, Geometry2D.merge_polygons(one, other))


static func _noted(cut: Cut, one: PackedVector2Array, other: PackedVector2Array,
		answer: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	if _file == null:
		return answer
	_asked += 1
	if _asked % _one_in == 0:
		_file.store_8(cut)
		_file.store_8(answer.size())
		var outlines: Array[PackedVector2Array] = [one, other]
		outlines.append_array(answer)
		for outline in outlines:
			_file.store_16(outline.size())
			for corner in outline:
				_file.store_float(corner.x)
				_file.store_float(corner.y)
	return answer
