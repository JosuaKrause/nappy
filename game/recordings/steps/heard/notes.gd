extends RefCounted
## **What was heard in the step under way**, by the subclasses beside this file and by the listeners of `record.gd`: the
## orders to her, the tiles laid shut or opened and what was told. It is empty again once a step is written.
##
## **A subclass is put on the living thing** (`put_on()`), so that nothing of the game is changed: each function of it notes
## what it is called with and calls the one it stands in front of.

const EVENTS := &"events"

## The orders to her: which, and four numbers, one after the other.
static var orders: Array = []
## The tiles laid or opened: x, y and what shuts it now.
static var ground: Array = []
## What was told: signal and about.
static var told: Array[String] = []


static func order(which: int, first := 0.0, second := 0.0, third := 0.0, fourth := 0.0) -> void:
	orders.append_array([which, first, second, third, fourth])


## **What the resistance sent among the live events**, a line each, for a game that has no resistance yet (README.md, "What the
## resistance sent"): the step, 0 for the dawn, what was done, a word and places by their bits.
static var sent: Array[String] = []
## Who was sent so far, in order, by the engine's number.
static var were_sent: Array[int] = []
static var step := 0


static func sends(what: String, word: String, places: PackedVector2Array) -> void:
	sent.append("%d\t%s\t%s\t%s" % [step, what, word, places.to_byte_array().hex_encode()])


## Which part of the step runs, by its name in `ports::StepPart`; "" where none does, and then nothing asked is noted.
static var part := ""
## Who of that part asks: `walker` or `event` and its place among them; "" and 0 for the part itself.
static var asker := ""
static var which_asker := 0
## How deep each seam is asked: only what finds it at 0 is a question.
static var _depth := PackedInt32Array([0, 0, 0, 0, 0, 0, 0])
## The questions of the step, by the hex of their bytes, each with its answers one turn after the other.
static var questions: Dictionary[String, Array] = {}
## The tiles of each body that was laid in the part that runs, off which the crowd takes its cars: one question a part.
static var cleared: Array = []
## The words the questions need.
static var asked_words: Dictionary[String, bool] = {}
## The functions of `answers.tsv` that are written down, each with the parts that ask it there.
static var table: Dictionary[String, PackedStringArray] = {}
## What was asked that the table does not have so, each named once.
static var surprises: Dictionary[String, bool] = {}
## Where each walker stands among the crowd's walkers, and who the live events are now.
static var walkers: Dictionary[int, int] = {}
static var live: Callable
## The seam of `now` and of all else that is asked of the live events, which they do not ask themselves.
const EVENTS_SEAM := 0
const NUMBERS := 6


static func read_the_table(path: String) -> void:
	for line in FileAccess.get_file_as_string(path).split("\n", false):
		var cells := line.split("\t")
		if cells[0] != "seam" and cells[2] != "-":
			table[cells[1]] = cells[2].split(" ")


## Has `named` be the part that runs; answers what ran before, to be handed back.
static func enter(named: String) -> String:
	var before := part
	part = named
	asker = ""
	which_asker = 0
	return before


static func leave(before: String) -> void:
	if not cleared.is_empty():
		var said := [floori(cleared.size() / 2.0)] + cleared
		cleared.clear()
		tell(2, "recycle_cars_on", said, [], "CarsMakeWay")
	part = before
	asker = ""
	which_asker = 0


## A question begins at `seam`: the key it is noted under, or "" where it is not the first asked, nobody of the step asks or
## the events ask themselves. Whatever it is, `answer()` has to follow.
static func ask(seam: int, asked: String, numbers: Array, in_part := "") -> String:
	_depth[seam] += 1
	var asks := in_part if in_part != "" else part
	if _depth[seam] > 1 or asks == "" or (seam == EVENTS_SEAM and asks == "Events"):
		return ""
	if not table.has(asked) or asks not in table[asked]:
		surprises["%s asked in %s" % [asked, asks]] = true
		if not table.has(asked):
			return ""
	var bytes := PackedByteArray()
	bytes.resize(65)
	bytes.encode_u8(0, seam)
	bytes.encode_u32(1, asks.hash())
	bytes.encode_u32(5, asker.hash())
	bytes.encode_u32(9, which_asker)
	bytes.encode_u32(13, asked.hash())
	var said := []
	for number: Variant in numbers:
		# A -0 is a 0 in a question.
		said.append(float(number) + 0.0)
	if said.size() > NUMBERS:
		var rest := said.slice(NUMBERS - 1)
		said = said.slice(0, NUMBERS - 1)
		said.append(float(hash(rest)))
	for i in said.size():
		bytes.encode_double(17 + 8 * i, said[i] as float)
	for word: String in [asks, asker, asked]:
		asked_words[word] = true
	return bytes.hex_encode()


## The question under `key`, asked at `seam`, is answered with `numbers`.
static func answer(seam: int, key: String, numbers: Array) -> void:
	_depth[seam] -= 1
	if key == "":
		return
	var bytes := PackedByteArray()
	bytes.resize(8 * numbers.size())
	for i in numbers.size():
		bytes.encode_double(8 * i, float(numbers[i]))
	var turns: Array = questions.get_or_add(key, [])
	if turns.is_empty() or turns.back() != bytes:
		turns.append(bytes)


## Notes something no function asks: a question with its answer known.
static func tell(seam: int, asked: String, numbers: Array, answered: Array, in_part := "") -> void:
	answer(seam, ask(seam, asked, numbers, in_part), answered)


## Whether what is asked now at `seam` would be noted, for what is dear to work out.
static func listens(seam: int) -> bool:
	return _depth[seam] == 0 and part != "" and not (seam == EVENTS_SEAM and part == "Events")


## Each number of each answer as a line of the group `answers`, in the order of their bytes, how many there are before them.
static func answers_said() -> PackedByteArray:
	var lines := PackedByteArray()
	lines.resize(4)
	var count := 0
	var keys := questions.keys()
	keys.sort()
	for key: String in keys:
		var question := key.hex_decode()
		var turns: Array = questions[key]
		for turn in turns.size():
			var numbers: PackedByteArray = turns[turn]
			var order := range(floori(numbers.size() / 8.0) + 1)
			if order.size() > 256:
				order.sort_custom(_by_its_bytes)
			for line: int in order:
				var said := PackedByteArray()
				said.resize(13)
				said.encode_u8(0, turn)
				said.encode_u32(1, line)
				if line == 0:
					said.encode_double(5, floorf(numbers.size() / 8.0))
				else:
					said.encode_double(5, numbers.decode_double(8 * (line - 1)))
				lines.append_array(question)
				lines.append_array(said)
				count += 1
	lines.encode_u32(0, count)
	return lines


static func _by_its_bytes(one: int, two: int) -> bool:
	for shift: int in [0, 8, 16, 24]:
		if (one >> shift) & 0xff != (two >> shift) & 0xff:
			return (one >> shift) & 0xff < (two >> shift) & 0xff
	return false


# How a thing is spelled in numbers, by the kinds of the README.

static func rect(area: Rect2) -> Array:
	return [area.position.x, area.position.y, area.size.x, area.size.y]


static func cells(area: Rect2i) -> Array:
	return [area.position.x, area.position.y, area.size.x, area.size.y]


static func mover(who: Mover) -> Array:
	return [who.layers_blocked(), who.body_reach()]


static func places(all: Variant) -> Array:
	var said := []
	for place: Vector2 in all:
		said.append_array([place.x, place.y])
	said.push_front(floori(said.size() / 2.0))
	return said


static func maybe_place(place: Vector2) -> Array:
	return [0] if place == Vector2.INF else [1, place.x, place.y]


static func row(definition: EventDef) -> int:
	return definition.id().hash()


static func location(where: Location) -> Array:
	return cells(where.tiles())


## A plan's row, or nothing.
static func maybe_row(plan: EventPlan) -> Array:
	return [0] if plan == null else [1, row(plan.row())]


static func event(thing: EventInstance) -> int:
	return (live.call() as Array).find(thing) if live.is_valid() else -1


## Somebody at a hut: a walker or an event.
static func who(body: Node2D) -> Array:
	if body is EventInstance:
		return [1, event(body as EventInstance)]
	return [0, walkers.get(body.get_instance_id(), -1)]


static func clear() -> void:
	questions.clear()
	asked_words.clear()
	orders.clear()
	ground.clear()
	told.clear()


## Has `thing` be of the class `script`, which extends its own, with every value it holds kept. Says whether it is.
static func put_on(thing: Object, script: GDScript) -> bool:
	if thing.get_script() == script:
		return true
	if script.get_base_script() != thing.get_script():
		push_error("steps: %s does not extend what it is put on" % script.resource_path)
		return false
	var kept := {}
	for property in thing.get_property_list():
		var usage: int = property["usage"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE != 0:
			kept[property["name"]] = thing.get(property["name"] as String)
	thing.set_script(script)
	for named: String in kept:
		thing.set(named, kept[named])
		if not is_same(thing.get(named), kept[named]) and thing.get(named) != kept[named]:
			push_error("steps: %s lost its %s" % [script.resource_path, named])
			return false
	return true
