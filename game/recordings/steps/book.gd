extends RefCounted
## **Writes a recorded walk down in the form of `README.md` beside this file.** What the groups are and how wide each
## quantity is comes from `groups.tsv`, so that there is one list. The steps go into a file beside the one asked for, since
## the head says how many there are and stands before them.

const GROUPS := "res://game/recordings/steps/groups.tsv"
const ANSWERS := "res://game/recordings/steps/answers.tsv"
const FORM := 1
const AS_FINGERPRINT := 0
const WHOLE := 1
const NOT_SAID := 2
const BY_QUESTION := 3
## The groups with so many things that a step keeps their sum alone.
const MANY: Array[String] = ["walkers", "cars", "events", "drawn"]
const ANSWERS_GROUP := "answers"
## The bytes of a line of `answers` that say which question it is.
const QUESTION_BYTES := 65
const PIECE := 1 << 20

var _names: Array[String] = []
## For each group the widths of its quantities, in order.
var _widths: Dictionary[String, PackedStringArray] = {}
var _lines := PackedStringArray()
var _path := ""
var _steps: FileAccess
var _written := 0
var _said: Dictionary[int, String] = {}
## The groups said of the step under way, each as if it were whole.
var _bytes_whole := {}
var _from := 0
var _to := -1


## Opens the book that ends up at `path`, with the steps `from` to `to` whole in every group.
func open(path: String, from: int, to: int) -> bool:
	_path = path
	_from = from
	_to = to
	for line in FileAccess.get_file_as_string(GROUPS).split("\n", false):
		_lines.append(line)
		var cells := line.split("\t")
		var widths := PackedStringArray()
		for cell in cells.slice(2):
			widths.append(cell.get_slice(":", 1))
		_names.append(cells[1])
		_widths[cells[1]] = widths
	_steps = FileAccess.open(_path + ".steps", FileAccess.WRITE)
	return _steps != null and not _names.is_empty()


func names() -> Array[String]:
	return _names


func is_whole(step: int) -> bool:
	return step >= _from and step <= _to


## Says a group of the step under way: the quantities of its things, one thing after the other.
func say(group: String, values: Array) -> void:
	var widths := _widths[group]
	assert(values.size() % widths.size() == 0, group)
	var bytes := StreamPeerBuffer.new()
	bytes.put_u32(floori(float(values.size()) / widths.size()))
	var at := 0
	for value: Variant in values:
		_put(bytes, widths[at], value)
		at = at + 1 if at + 1 < widths.size() else 0
	_bytes_whole[group] = bytes.data_array


## Says a group whose bytes are worked out already.
func say_as(group: String, bytes: PackedByteArray) -> void:
	_bytes_whole[group] = bytes


static func _put(bytes: StreamPeerBuffer, width: String, value: Variant) -> void:
	match width:
		"f32": bytes.put_float(value as float)
		"f64": bytes.put_double(value as float)
		"i32": bytes.put_32(value as int)
		"u32": bytes.put_u32((value as int) & 0xffffffff)
		"u8": bytes.put_u8(value as int)
		"word": bytes.put_u32((value as String).hash())
		_: push_error("steps: no such width: %s" % width)


## Whether the step under way has `group`.
func has(group: String) -> bool:
	return _bytes_whole.has(group)


## The bytes of `group` in the step under way as if it were whole.
func bytes_of(group: String) -> PackedByteArray:
	return _bytes_whole[group]


static func sum_of(bytes: PackedByteArray) -> PackedByteArray:
	var sum := HashingContext.new()
	sum.start(HashingContext.HASH_MD5)
	if not bytes.is_empty():
		sum.update(bytes)
	return sum.finish()


## Ends the step under way: what is said of it goes into the file, `words` before it, where one is new and stands in a
## group that is whole.
func end_step(words: Dictionary[String, Array]) -> void:
	_written += 1
	var whole := is_whole(_written)
	var record := StreamPeerBuffer.new()
	record.put_u8("S".unicode_at(0))
	record.put_u32(_written)
	for group in _names:
		if not has(group):
			record.put_u8(NOT_SAID)
			continue
		var bytes := bytes_of(group)
		if group == ANSWERS_GROUP and not whole:
			_put_the_questions(record, bytes)
		elif group in MANY and not whole:
			record.put_u8(AS_FINGERPRINT)
			record.put_data(bytes.slice(0, 4))
			record.put_data(sum_of(bytes).slice(0, 8))
		else:
			_tell_the_words(words.get(group, []) as Array)
			record.put_u8(WHOLE)
			record.put_data(bytes)
	_steps.store_buffer(record.data_array)
	_bytes_whole.clear()


func _tell_the_words(words: Array) -> void:
	for word: String in words:
		var number := word.hash()
		if _said.has(number):
			if _said[number] != word:
				push_error("steps: two words have one number: %s and %s" % [word, _said[number]])
			continue
		_said[number] = word
		var text := word.to_utf8_buffer()
		_steps.store_8("W".unicode_at(0))
		_steps.store_32(number)
		_steps.store_16(text.size())
		if not text.is_empty():
			_steps.store_buffer(text)


## A print for each question of `bytes`, the lines of `answers` in the order of their bytes: those of one question stand
## together.
func _put_the_questions(record: StreamPeerBuffer, bytes: PackedByteArray) -> void:
	const LINE := QUESTION_BYTES + 13
	var prints := PackedStringArray()
	var at := 4
	while at < bytes.size():
		var question := bytes.slice(at, at + QUESTION_BYTES)
		var answers := PackedByteArray()
		while at < bytes.size() and bytes.slice(at, at + QUESTION_BYTES) == question:
			answers.append_array(bytes.slice(at + QUESTION_BYTES, at + LINE))
			at += LINE
		var one := question.slice(0, 1)
		one.append_array(sum_of(question).slice(0, 5))
		one.append_array(sum_of(answers).slice(0, 4))
		prints.append(one.hex_encode())
	prints.sort()
	record.put_u8(BY_QUESTION)
	record.put_u32(prints.size())
	for one in prints:
		record.put_data(one.hex_decode())


## Ends the book: the head, with `head` its lines in the order of the README, then every step, then the end.
func close(head: Array) -> bool:
	_steps.store_8("E".unicode_at(0))
	_steps.store_32(_written)
	_steps.close()
	var text := ""
	for line: Array in head:
		text += "%s\t%s\n" % line
	for line in _lines:
		text += line + "\n"
	var bytes := text.to_utf8_buffer()
	var before := StreamPeerBuffer.new()
	before.put_data("NWLK".to_ascii_buffer())
	before.put_u32(FORM)
	before.put_u32(bytes.size())
	before.put_data(bytes)
	var file := FileAccess.open(_path, FileAccess.WRITE)
	var steps := FileAccess.open(_path + ".steps", FileAccess.READ)
	if file == null or steps == null:
		return false
	var sum := HashingContext.new()
	sum.start(HashingContext.HASH_MD5)
	sum.update(before.data_array)
	file.store_buffer(before.data_array)
	while steps.get_position() < steps.get_length():
		var piece := steps.get_buffer(mini(PIECE, steps.get_length() - steps.get_position()))
		sum.update(piece)
		file.store_buffer(piece)
	file.store_buffer(sum.finish())
	steps.close()
	file.close()
	return DirAccess.remove_absolute(_path + ".steps") == OK


func written() -> int:
	return _written
