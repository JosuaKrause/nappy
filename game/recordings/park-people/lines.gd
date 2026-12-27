extends RefCounted
## One file of answers as it is written: pictures and drawn lines are named once and then by their number.
##   N <name> <wide> <high>   a picture, numbered in the order they stand in the file from 0
##   L <picture> <dx> <dy> <tint>   a drawn line, numbered the same way: from the person's place, `w` white, `c` the
##                                  coat, `s` a shadow
## A number that is not whole is written as its own bits: 8 hex digits of a part of a place or of a color, 16 of a
## `float`.

const Sinks := preload("../street-things/sinks.gd")
const RecordingGroundShadow := preload("res://tests/recording_ground_shadow.gd")

var out: FileAccess
var sinks := Sinks.new()
var library := Sinks.NamingLibrary.new()
var _names: Dictionary[StringName, int] = {}
var _lines: Dictionary[String, int] = {}


func open(path: String) -> void:
	_names.clear()
	_lines.clear()
	out = FileAccess.open(path, FileAccess.WRITE)


## The number of the line that lays the picture `named` with its corner at `at`.
func line(named: StringName, at: Vector2, tint: String) -> int:
	if not _names.has(named):
		var size: Vector2 = AtlasTable.baked().native_size(named)
		out.store_line("N %s %d %d" % [named, int(size.x), int(size.y)])
		_names[named] = _names.size()
	var written := "L %d %s %s %s" % [_names[named], f32(at.x), f32(at.y), tint]
	if not _lines.has(written):
		out.store_line(written)
		_lines[written] = _lines.size()
	return _lines[written]


## A shadow that remembers what it was cast.
func shadow() -> RecordingGroundShadow:
	return RecordingGroundShadow.new(library)


## The number of the line of what `cast` holds, or nothing where it was cast none.
func shadow_lines(cast: RecordingGroundShadow) -> Array[int]:
	if cast.picture() == &"":
		return []
	var at: Vector2 = cast.get("_cast_at")
	return [line(cast.picture(), at, "s")]


## The numbers of the lines of what has been laid on the sinks since the last ask, `coat` told from white.
func laid_lines(coat: Color) -> Array[int]:
	var found: Array[int] = []
	for laid: Array in sinks.laid:
		var rect: Rect2 = laid[0]
		var named: StringName = laid[1]
		var tint: Color = laid[4]
		assert(tint == Color.WHITE or tint == coat, "a tint that is neither white nor the coat")
		assert(rect.size == Vector2(AtlasTable.baked().native_size(named)), "a picture laid in another size than its own")
		found.append(line(named, rect.position, "w" if tint == Color.WHITE else "c"))
	sinks.laid.clear()
	return found


static func f32(value: float) -> String:
	var bytes := PackedByteArray()
	bytes.resize(4)
	bytes.encode_float(0, value)
	return "%08x" % bytes.decode_u32(0)


static func f64(value: float) -> String:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_double(0, value)
	return "%08x%08x" % [bytes.decode_u32(4), bytes.decode_u32(0)]


static func numbers(found: Array[int]) -> String:
	var words := PackedStringArray()
	for number in found:
		words.append(str(number))
	return " ".join(words)
