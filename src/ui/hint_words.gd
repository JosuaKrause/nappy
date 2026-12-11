class_name HintWords
extends RefCounted
## **Which words her thought has on the HUD**: the one place that says which hint says what, as
## `HintSigns` is the one place for the signs beside a picture and `HintPictures` for the pictures.
## A pure lookup from the hint's id (`HintKind.id_of()`, which `EventBus.thought_put_up` carries),
## the way its arrow points and, for a thought about a thing she has seen, the id of its case
## (`SeenCase.id_of()`) and the key of what she calls it (`ThoughtSpec.called_as()`) to the line (`Texts`) the HUD
## shows while the bubble stands. **A case is never read from a direction**: the thing's case is said by what the
## thought reports. **A line about a thing names the thing**: the sentence of its case holds her name for it
## (`Texts.THING_NAMES`) and, where it is loud, the sound it makes (`Texts.THING_SOUNDS`), so that no two things
## say a line alike and no line says a case without a thing; a thing she has no name for says nothing.
##
## **A line is true whenever it is said, as the arrow is**: the one hint whose line names a way, the
## wrong way on day 1, names it only when handed one, and names the arrow's own way, which is the
## way the player sees it on every presentation, since the HUD turns with the world. A hint with no
## arrow says its line with no direction.
## An id no hint has says nothing.

## What each hint says, by id, for a hint that has one line whatever its arrow does.
var _plain := {}
## What each case of a thing she has seen says, by the case's id: a sentence with her name for the thing and,
## for a case of a loud thing, the sound it makes.
var _by_case := {}
## What she says of a door she may walk through, by what she calls it (`WalkThroughHutWatcher.HUT`, `POST`).
var _doors := {}

func _init() -> void:
	_plain[HintKind.id_of(HintKind.Kind.USE_ZEBRA)] = Texts.THOUGHT_USE_CROSSWALK
	_plain[HintKind.id_of(HintKind.Kind.CROSS_STREET)] = Texts.THOUGHT_CROSS_STREET
	_plain[HintKind.id_of(HintKind.Kind.WAY_TO_PARK)] = Texts.THOUGHT_PARK
	_plain[HintKind.id_of(HintKind.Kind.CHALK_MARK)] = Texts.THOUGHT_CHALK_MARK
	_doors[WalkThroughHutWatcher.HUT] = Texts.THOUGHT_GUARD_HUT
	_doors[WalkThroughHutWatcher.POST] = Texts.THOUGHT_GUARD_POST
	_by_case[SeenCase.id_of(SeenCase.Kind.CROSS)] = Texts.THOUGHT_CROSS
	_by_case[SeenCase.id_of(SeenCase.Kind.KEEP_AWAY)] = Texts.THOUGHT_KEEP_AWAY
	_by_case[SeenCase.id_of(SeenCase.Kind.NOT_THAT_WAY)] = Texts.THOUGHT_NOT_THAT_WAY
	_by_case[SeenCase.id_of(SeenCase.Kind.FINE_FAR)] = Texts.THOUGHT_FINE_FAR
	_by_case[SeenCase.id_of(SeenCase.Kind.FINE_ROOM)] = Texts.THOUGHT_FINE_ROOM
	_by_case[SeenCase.id_of(SeenCase.Kind.FINE_QUIET)] = Texts.THOUGHT_FINE_QUIET

## The line hint `hint` says while its bubble stands with its arrow pointing `direction` on the screen
## (`Vector2i.ZERO` for no arrow), about a thing of case `about` (empty for none) that she calls `called` (a key of
## `Texts.THING_NAMES`, or for a door she may walk through, `WalkThroughHutWatcher.HUT` or `POST`), or "" for an id no hint
## has. A thought about a thing she has seen (to avoid or harmless)
## says its case's line with her name for the thing; with no case or no name it says nothing.
func line_for(hint: StringName, direction: Vector2i, about := &"", called := &"") -> String:
	if hint == HintKind.id_of(HintKind.Kind.WALK_WIDE) or hint == HintKind.id_of(HintKind.Kind.WALK_PAST):
		return _about_a_thing(about, called)
	if hint == HintKind.id_of(HintKind.Kind.TURN_BACK):
		return Texts.THOUGHT_BLOCKED if direction == Vector2i.ZERO else Texts.THOUGHT_BLOCKED_GO_BACK
	if hint == HintKind.id_of(HintKind.Kind.BACK_TO_ROUTE):
		var way := _way(direction)
		return Texts.THOUGHT_WRONG_WAY_NO_ARROW if way == "" else Texts.THOUGHT_WRONG_WAY % way
	if hint == HintKind.id_of(HintKind.Kind.WALK_THROUGH_HUT):
		return _doors.get(called, "")
	return _plain.get(hint, "")

## Every line a thought can say, once each: what the HUD draws ahead of the first show of any. A thing's lines are
## its case's sentences with its name, and its sound where it has one, for every name she has.
func every_line() -> Array[String]:
	var lines: Array[String] = []
	for door: StringName in _doors.keys():
		lines.append(line_for(HintKind.id_of(HintKind.Kind.WALK_THROUGH_HUT), Vector2i.ZERO, &"", door))
	var directions: Array[Vector2i] = [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP,
			Vector2i.DOWN]
	for kind: HintKind.Kind in HintKind.Kind.values():
		for direction in directions:
			var line := line_for(HintKind.id_of(kind), direction)
			if line != "" and not lines.has(line):
				lines.append(line)
	var avoid := HintKind.id_of(HintKind.Kind.WALK_WIDE)
	var harmless := HintKind.id_of(HintKind.Kind.WALK_PAST)
	for called: StringName in Texts.THING_NAMES.keys():
		for case_id: StringName in _by_case.keys():
			for hint: StringName in [avoid, harmless]:
				var line := line_for(hint, Vector2i.ZERO, case_id, called)
				if line != "" and not lines.has(line):
					lines.append(line)
	return lines

## What a thing of case `about` that she calls `called` says: the case's sentence with the name and, where the
## sentence says one, the sound, with its first letter capital; "" where she has no name for it, no sound for it
## when the sentence needs one, or no sentence for the case.
func _about_a_thing(about: StringName, called: StringName) -> String:
	var sentence: String = _by_case.get(about, "")
	if sentence == "" or not Texts.THING_NAMES.has(called):
		return ""
	var thing_name: String = Texts.THING_NAMES[called]
	var line := ""
	if sentence.count("%s") == 1:
		line = sentence % thing_name
	elif Texts.THING_SOUNDS.has(called):
		line = sentence % [thing_name, Texts.THING_SOUNDS[called]]
	else:
		return ""
	return line.substr(0, 1).to_upper() + line.substr(1)

## How the wrong-way line says `direction`, "" for none or for a direction that is not one of the four.
func _way(direction: Vector2i) -> String:
	match direction:
		Vector2i.LEFT:
			return Texts.THOUGHT_LEFT
		Vector2i.RIGHT:
			return Texts.THOUGHT_RIGHT
		Vector2i.UP:
			return Texts.THOUGHT_UP
		Vector2i.DOWN:
			return Texts.THOUGHT_DOWN
	return ""
