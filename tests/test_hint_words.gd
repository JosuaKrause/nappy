extends RefCounted
## `HintWords`: which words her thought has, by the hint's id and the way its arrow points. A pure
## lookup, so it is built with nothing. Held: every hint of `HintKind` has a line, with and without
## a direction (walking the enum, so a ninth hint without words fails); a line names a direction only
## where the hint's arrow can point one and only when handed one; the four directions are four
## different phrases; an id no hint has says nothing; and `every_line()` lists each line once. The
## words are settings, so no check holds a sentence's wording.

const FOUR: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

func run(t: TestRunner) -> void:
	_test_every_hint_has_a_line_with_and_without_a_direction(t)
	_test_only_the_wrong_way_names_a_direction_and_only_when_handed_one(t)
	_test_the_four_directions_are_said_four_ways(t)
	_test_an_id_no_hint_has_says_nothing(t)
	_test_every_line_is_listed_once_and_is_one_a_hint_says(t)
	_test_a_thought_about_a_thing_says_its_cases_words(t)

## The phrases a line says a direction with, one per screen direction.
func _phrases() -> Array[String]:
	return [Texts.THOUGHT_LEFT, Texts.THOUGHT_RIGHT, Texts.THOUGHT_UP, Texts.THOUGHT_DOWN]

func _names_a_direction(line: String) -> bool:
	for phrase in _phrases():
		if phrase in line:
			return true
	return false

func _test_every_hint_has_a_line_with_and_without_a_direction(t: TestRunner) -> void:
	var words := HintWords.new()
	for kind: HintKind.Kind in HintKind.Kind.values():
		if kind == HintKind.Kind.WALK_PAST:
			continue
		var id := HintKind.id_of(kind)
		t.check(words.line_for(id, Vector2i.ZERO) != "", "hint %s has a line with no arrow" % id)
		for direction in FOUR:
			t.check(words.line_for(id, direction) != "",
					"hint %s has a line with its arrow pointing %s" % [id, direction])

func _test_only_the_wrong_way_names_a_direction_and_only_when_handed_one(t: TestRunner) -> void:
	var words := HintWords.new()
	var wrong_way := HintKind.id_of(HintKind.Kind.BACK_TO_ROUTE)
	for kind: HintKind.Kind in HintKind.Kind.values():
		var id := HintKind.id_of(kind)
		t.check(not _names_a_direction(words.line_for(id, Vector2i.ZERO)),
				"hint %s names no direction when it has no arrow" % id)
		for direction in FOUR:
			var names := _names_a_direction(words.line_for(id, direction))
			t.check(names == (id == wrong_way),
					"hint %s %s a direction in words when its arrow points %s"
					% [id, "names" if names else "names no", direction])

func _test_the_four_directions_are_said_four_ways(t: TestRunner) -> void:
	var words := HintWords.new()
	var wrong_way := HintKind.id_of(HintKind.Kind.BACK_TO_ROUTE)
	var said: Array[String] = []
	for direction in FOUR:
		var line := words.line_for(wrong_way, direction)
		t.check(not said.has(line), "the wrong-way line for %s is not the line for another way" % direction)
		said.append(line)
	t.check(words.line_for(wrong_way, Vector2i(1, 1)) == words.line_for(wrong_way, Vector2i.ZERO),
			"a direction that is not one of the four says what no direction says")
	t.check(words.line_for(wrong_way, Vector2i.LEFT).contains(Texts.THOUGHT_LEFT)
			and words.line_for(wrong_way, Vector2i.RIGHT).contains(Texts.THOUGHT_RIGHT)
			and words.line_for(wrong_way, Vector2i.UP).contains(Texts.THOUGHT_UP)
			and words.line_for(wrong_way, Vector2i.DOWN).contains(Texts.THOUGHT_DOWN),
			"each direction is said with its own phrase")

func _test_an_id_no_hint_has_says_nothing(t: TestRunner) -> void:
	t.check(HintWords.new().line_for(&"no_such_hint", Vector2i.LEFT) == "", "an unknown id says nothing")
	t.check(HintWords.new().line_for(&"", Vector2i.ZERO) == "", "no id says nothing")

func _test_every_line_is_listed_once_and_is_one_a_hint_says(t: TestRunner) -> void:
	var words := HintWords.new()
	var listed := words.every_line()
	var seen := {}
	for line in listed:
		t.check(not seen.has(line), "the line '%s' is listed once" % line)
		seen[line] = true
	for kind: HintKind.Kind in HintKind.Kind.values():
		if kind == HintKind.Kind.WALK_PAST:
			continue
		var id := HintKind.id_of(kind)
		t.check(listed.has(words.line_for(id, Vector2i.ZERO)), "hint %s's line with no arrow is listed" % id)
		for direction in FOUR:
			t.check(listed.has(words.line_for(id, direction)),
					"hint %s's line for %s is listed" % [id, direction])

## **A thought about a thing she has seen says the words of its case**: a thing to avoid and a harmless one
## each have a line for every case they carry, no two cases say the same, none names a direction, every
## line is listed, a thing to avoid with no case keeps its distance and a harmless one with none says nothing.
func _test_a_thought_about_a_thing_says_its_cases_words(t: TestRunner) -> void:
	var words := HintWords.new()
	var avoid := HintKind.id_of(HintKind.Kind.WALK_WIDE)
	var harmless := HintKind.id_of(HintKind.Kind.WALK_PAST)
	var listed := words.every_line()
	var said: Array[String] = []
	for kind in SeenCase.to_avoid() + SeenCase.harmless():
		var id := SeenCase.id_of(kind)
		var hint := avoid if SeenCase.to_avoid().has(kind) else harmless
		var line := words.line_for(hint, Vector2i.ZERO, id)
		t.check(line != "", "case %s has a line" % id)
		t.check(not said.has(line), "case %s says words no other case says" % id)
		t.check(listed.has(line) and not _names_a_direction(line), "and it is listed and names no direction")
		said.append(line)
	t.check(words.line_for(avoid, Vector2i.ZERO) == Texts.THOUGHT_LOUD, "a thing to avoid with no case keeps its distance")
	t.check(words.line_for(harmless, Vector2i.ZERO) == "", "a harmless thought with no case says nothing")
