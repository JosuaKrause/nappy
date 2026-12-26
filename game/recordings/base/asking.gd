extends RefCounted
## Puts questions to the old game and writes down its answers, for `game/crates/base/tests/old_game` to give the same.
##
## A question draws its inputs from `Inputs`, a row of numbers seeded by the question's name, so only answers are
## written: the test draws the same inputs in Rust. A small set of cases is the beginning of a large one.

## The numbers where a sum, a rounding or a comparison goes another way. The Rust side has the same list.
const EDGES: Array[float] = [0.0, -0.0, 1.0, -1.0, 0.5, -0.5, 1.5, 2.5, -2.5, 0.00001, -0.00001, 0.1, 0.35, 32.0,
	-32.0, 64.0, 3.141592653589793, 6.283185307179586, 1e9, -1e9, 1e15, 0.0000099999, 16777217.0, INF, -INF, NAN]


## So many times less often that a question is asked eight times, however large the set.
const RARELY := 1 << 40


## The row of inputs of one question.
class Inputs:
	extends RefCounted
	var _state: int

	func _init(name: String) -> void:
		_state = hash(name)

	## 31 bits of a linear congruence, which 64-bit numbers that wrap give the same in both languages.
	func bits() -> int:
		_state = _state * 6364136223846793005 + 1442695040888963407
		return (_state >> 33) & 0x7fffffff

	func whole(least: int, most: int) -> int:
		return least + bits() % (most - least + 1)

	func yes() -> bool:
		return bits() % 2 == 1

	## From 0 to 1, both in.
	func share() -> float:
		return float(bits()) / 2147483647.0

	func between(least: float, most: float) -> float:
		return least + share() * (most - least)

	## Any number the game could meet and some it hardly can: edges, whole ones, quarters, long ones of every size.
	func number() -> float:
		var kind := bits() % 16
		if kind == 0:
			return EDGES[bits() % EDGES.size()]
		if kind < 5:
			return float(whole(-500, 500))
		if kind < 8:
			return float(whole(-8000, 8000)) / 4.0
		if kind < 13:
			return between(-5000.0, 5000.0)
		if kind == 13:
			return between(-0.001, 0.001)
		if kind == 14:
			return between(-1.0, 1.0)
		return between(-1e12, 1e12)

	## `number()` without the endless ones and the one that is none.
	func finite() -> float:
		var value := number()
		return value if is_finite(value) else 7.25

	func place() -> Vector2:
		var x := number()
		return Vector2(x, number())

	## A place where the game is played, or a little beside it: often on the edge of a tile.
	func ground() -> Vector2:
		var x := _along()
		return Vector2(x, _along())

	func _along() -> float:
		if bits() % 4 == 0:
			return 32.0 * whole(-8, 260)
		return between(-256.0, 8300.0)

	func cell(least: int, most: int) -> Vector2i:
		var x := whole(least, most)
		return Vector2i(x, whole(least, most))

	func rect() -> Rect2:
		var at := ground()
		if bits() % 4 == 0:
			return Rect2(at, 32.0 * Vector2(cell(0, 12)))
		var wide := between(0.0, 400.0)
		return Rect2(at, Vector2(wide, between(0.0, 400.0)))


## The answers of one question, one behind the other.
class Answers:
	extends RefCounted
	var bytes := StreamPeerBuffer.new()

	func whole(value: int) -> void:
		bytes.put_64(value)

	func yes(value: bool) -> void:
		bytes.put_8(1 if value else 0)

	## In 64 bits; everything that is no number is one.
	func number(value: float) -> void:
		if is_nan(value):
			bytes.put_64(0x7ff8000000000000)
		else:
			bytes.put_double(value)

	## In the 32 bits its parts have.
	func place(value: Vector2) -> void:
		_part(value.x)
		_part(value.y)

	func _part(value: float) -> void:
		if is_nan(value):
			bytes.put_32(0x7fc00000)
		else:
			bytes.put_float(value)

	func cell(value: Vector2i) -> void:
		bytes.put_32(value.x)
		bytes.put_32(value.y)

	func rect(value: Rect2) -> void:
		place(value.position)
		place(value.size)

	func text(value: String) -> void:
		bytes.put_utf8_string(value)

	func color(value: Color) -> void:
		_part(value.r)
		_part(value.g)
		_part(value.b)
		_part(value.a)

	func places(values: PackedVector2Array) -> void:
		bytes.put_32(values.size())
		for value in values:
			place(value)


var _cases: int
var _file: FileAccess


func _init(path: String, cases: int) -> void:
	_cases = cases
	_file = FileAccess.open(path, FileAccess.WRITE)


## `question` is called once a case with the inputs and the answers. A dear one is asked `rarer` times less often, and
## never less than `least` times.
func ask(name: String, question: Callable, rarer := 1, least := 8) -> void:
	var inputs := Inputs.new(name)
	var answers := Answers.new()
	var cases := maxi(least, _cases / rarer)
	for _case in cases:
		question.call(inputs, answers)
	_file.store_pascal_string(name)
	_file.store_32(cases)
	_file.store_32(answers.bytes.get_size())
	_file.store_buffer(answers.bytes.data_array)


func close() -> void:
	_file.close()
