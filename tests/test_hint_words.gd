extends RefCounted
## `HintWords`: which words her thought has, by the hint's id and the way its arrow points. A pure
## lookup, so it is built with nothing. Held: every hint of `HintKind` that is not about a thing seen or a door has a
## line, with and without a direction (walking the enum, so a ninth hint without words fails; the two about a thing
## need its case and its name); a line names a direction only
## where the hint's arrow can point one and only when handed one; the four directions are four
## different phrases; an id no hint has says nothing; `every_line()` lists each line once; a thing's line names
## the thing and, where it is loud, what it does; and no thought speaks to a listener or says a timing. The
## words are settings, so no check holds a sentence's wording.

const FOUR: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

func run(t: TestRunner) -> void:
	_test_every_hint_has_a_line_with_and_without_a_direction(t)
	_test_only_the_wrong_way_names_a_direction_and_only_when_handed_one(t)
	_test_the_four_directions_are_said_four_ways(t)
	_test_an_id_no_hint_has_says_nothing(t)
	_test_every_line_is_listed_once_and_is_one_a_hint_says(t)
	_test_a_thought_about_a_thing_says_its_cases_words(t)
	_test_every_line_about_a_thing_names_it(t)
	_test_no_thought_speaks_to_a_listener_or_says_a_timing(t)
	_test_each_door_she_may_walk_through_has_its_own_line(t)
	_test_every_name_and_sound_agree_in_number(t)

## Whether the hint's line is said about something she calls by a name (a thing seen, a door), so it has no line
## without one.
func _says_by_name(kind: HintKind.Kind) -> bool:
	return kind == HintKind.Kind.WALK_PAST or kind == HintKind.Kind.WALK_WIDE \
			or kind == HintKind.Kind.WALK_THROUGH_HUT

## **A door she may walk through says what is true of it**: a checkpoint's hut has a hut to walk through, and an alley's
## post is a guard alone, who lets her pass, so each place has its own line, both are listed, and a door she has no name
## for says nothing.
func _test_each_door_she_may_walk_through_has_its_own_line(t: TestRunner) -> void:
	var words := HintWords.new()
	var through := HintKind.id_of(HintKind.Kind.WALK_THROUGH_HUT)
	var hut := words.line_for(through, Vector2i.ZERO, &"", WalkThroughHutWatcher.HUT)
	var post := words.line_for(through, Vector2i.ZERO, &"", WalkThroughHutWatcher.POST)
	t.check(hut != "" and post != "" and hut != post, "the hut and the post each say a line of their own")
	t.check(hut.to_lower().contains("hut") and not post.to_lower().contains("hut"),
			"only the hut's line speaks of a hut: the post has none")
	t.check(words.every_line().has(hut) and words.every_line().has(post), "and both are listed")
	t.check(words.line_for(through, Vector2i.ZERO) == "" and words.line_for(through, Vector2i.ZERO, &"", &"no_such_door") == "",
			"a door she has no name for says nothing")

## **A name and its sound agree in number**: "those diners are chattering", "that guy is yelling", never "that robber
## are shouting". Every line a loud thing can say is built from its name and sound, so a name that is plural ("those ...")
## has a sound that is ("are ..."), a singular one ("that ...") a sound that is ("is ..."), and the built line holds the
## pair as it stands.
func _test_every_name_and_sound_agree_in_number(t: TestRunner) -> void:
	var words := HintWords.new()
	var avoid := HintKind.id_of(HintKind.Kind.WALK_WIDE)
	for called: StringName in Texts.THING_SOUNDS.keys():
		var thing_name: String = Texts.THING_NAMES[called]
		var sound: String = Texts.THING_SOUNDS[called]
		var plural := thing_name.begins_with("those ")
		t.check(plural == sound.begins_with("are "), "'%s %s' agree in number" % [thing_name, sound])
		t.check(plural or thing_name.begins_with("that "), "'%s' is a singular name or a plural 'those'" % thing_name)
		var line := words.line_for(avoid, Vector2i.ZERO, SeenCase.id_of(SeenCase.Kind.KEEP_AWAY), called)
		t.check(line.to_lower().begins_with("%s %s" % [thing_name, sound]), "and the line says them together (%s)" % line)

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
		if _says_by_name(kind):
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
		if _says_by_name(kind):
			continue
		var id := HintKind.id_of(kind)
		t.check(listed.has(words.line_for(id, Vector2i.ZERO)), "hint %s's line with no arrow is listed" % id)
		for direction in FOUR:
			t.check(listed.has(words.line_for(id, direction)),
					"hint %s's line for %s is listed" % [id, direction])

## **A thought about a thing she has seen says the words of its case, naming the thing**: a thing to avoid and
## a harmless one each have a line for every case they carry, no two cases say the same of one thing, no line
## names a direction, every line is listed, and a thing she has no name for, or a case that is none, says nothing.
func _test_a_thought_about_a_thing_says_its_cases_words(t: TestRunner) -> void:
	var words := HintWords.new()
	var avoid := HintKind.id_of(HintKind.Kind.WALK_WIDE)
	var harmless := HintKind.id_of(HintKind.Kind.WALK_PAST)
	var listed := words.every_line()
	var said: Array[String] = []
	for kind in SeenCase.to_avoid() + SeenCase.harmless():
		var id := SeenCase.id_of(kind)
		var hint := avoid if SeenCase.to_avoid().has(kind) else harmless
		var line := words.line_for(hint, Vector2i.ZERO, id, &"dog" if kind != SeenCase.Kind.FINE_QUIET else &"moving_van")
		t.check(line != "", "case %s has a line" % id)
		t.check(not said.has(line), "case %s says words no other case says" % id)
		t.check(listed.has(line) and not _names_a_direction(line), "and it is listed and names no direction")
		said.append(line)
	t.check(words.line_for(avoid, Vector2i.ZERO) == "", "a thing to avoid with no case and no name says nothing")
	t.check(words.line_for(avoid, Vector2i.ZERO, SeenCase.id_of(SeenCase.Kind.KEEP_AWAY)) == "",
			"a case with no name for the thing says nothing")
	t.check(words.line_for(avoid, Vector2i.ZERO, &"", &"dog") == "", "a name with no case says nothing")
	t.check(words.line_for(avoid, Vector2i.ZERO, SeenCase.id_of(SeenCase.Kind.KEEP_AWAY), &"no_such_thing") == "",
			"a name she does not have says nothing")
	t.check(words.line_for(harmless, Vector2i.ZERO) == "", "a harmless thought with no case says nothing")
	t.check(words.line_for(avoid, Vector2i.ZERO, SeenCase.id_of(SeenCase.Kind.KEEP_AWAY), &"moving_van") == "",
			"a quiet thing, which makes no sound, says nothing of a noise")

## **Every line of a thing names the thing, and a loud thing's lines say what it does**: for every name she has and
## every case it can be sorted into, the line holds her name for the thing, a loud thing's the sound it makes too,
## so that no line says a case alone ("That's loud.") and two things never say one line.
func _test_every_line_about_a_thing_names_it(t: TestRunner) -> void:
	var words := HintWords.new()
	var avoid := HintKind.id_of(HintKind.Kind.WALK_WIDE)
	var harmless := HintKind.id_of(HintKind.Kind.WALK_PAST)
	var by_case := {}
	for called: StringName in Texts.THING_NAMES.keys():
		var thing_name: String = Texts.THING_NAMES[called]
		var loud := Texts.THING_SOUNDS.has(called)
		var cases: Array[SeenCase.Kind] = []
		if loud:
			cases.append_array(SeenCase.to_avoid())
			cases.append_array([SeenCase.Kind.FINE_FAR, SeenCase.Kind.FINE_ROOM])
		else:
			cases.append(SeenCase.Kind.FINE_QUIET)
		for kind in cases:
			var id := SeenCase.id_of(kind)
			var line := words.line_for(avoid if SeenCase.to_avoid().has(kind) else harmless, Vector2i.ZERO, id, called)
			t.check(line.to_lower().contains(thing_name), "the %s line of %s names it (%s)" % [id, called, line])
			if loud:
				t.check(line.to_lower().contains(String(Texts.THING_SOUNDS[called])),
						"and says what it does (%s)" % line)
			t.check(not by_case.has(line) , "no other thing says '%s'" % line)
			by_case[line] = true
	t.check(by_case.size() > 0, "there were things to ask (%d lines)" % by_case.size())

## **Her thoughts read as thoughts** (inbox #2079 and #2080 in dappled-otter): no line she thinks speaks to a
## listener ("let's", "we", "us", "you"), and none says a timing, a pattern or a measure of the noise ("bursts",
## "intervals", "pulses", "every N seconds", "when it stops"): a thing is named by what it does.
func _test_no_thought_speaks_to_a_listener_or_says_a_timing(t: TestRunner) -> void:
	var banned := ["let's", "let us", "we", "we're", "us", "our", "you", "your", "burst", "bursts", "interval",
			"intervals", "pulse", "pulses", "every", "between", "stops", "seconds"]
	for line in HintWords.new().every_line():
		for word in line.to_lower().replace(".", " ").replace(",", " ").replace("?", " ").split(" ", false):
			t.check(not banned.has(word), "the thought '%s' holds the word '%s', which her own thought does not say"
					% [line, word])
