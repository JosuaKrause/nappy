extends RefCounted
## `HintSigns`: the one sign each hint carries beside its picture, the region of the `ui` page
## `ThoughtBubble` lays. An invitation carries a question mark, a noise the sound lines, a way shut the
## U-turn arrow pointing back and a way back to the route the straight arrow, each only with the
## direction its watcher found; a how-to, or a direction asked about by its picture alone, carries
## none.

const WITH_NO_SIGN: Array[HintKind.Kind] = [
	HintKind.Kind.USE_ZEBRA,
	HintKind.Kind.WAY_TO_PARK,
	HintKind.Kind.WALK_THROUGH_HUT,
]

func run(t: TestRunner) -> void:
	var signs := HintSigns.new()
	t.check(signs.of(HintKind.Kind.CHALK_MARK).region() == HintSign.QUESTION,
			"the chalk mark, an invitation to look, carries the question mark")
	t.check(signs.of(HintKind.Kind.WALK_WIDE).region() == HintSign.NOISE,
			"walking wide of a noise carries the sound lines")
	for kind in WITH_NO_SIGN:
		t.check(signs.of(kind, Vector2i.LEFT).is_none(),
				"%s carries no sign, whatever direction it is handed: its picture stands alone" % HintKind.id_of(kind))
	_test_an_arrow_is_the_direction_it_is_handed(t, signs)
	_test_an_arrow_is_turned_to_point_its_direction(t)

func _test_an_arrow_is_the_direction_it_is_handed(t: TestRunner, signs: HintSigns) -> void:
	var back := signs.of(HintKind.Kind.TURN_BACK, Vector2i.UP)
	t.check(back.region() == HintSign.TURN and back.quarter_turns() == 1,
			"turn back carries the U-turn arrow, turned to point up when its watcher found up")
	var route := signs.of(HintKind.Kind.BACK_TO_ROUTE, Vector2i.RIGHT)
	t.check(route.region() == HintSign.ARROW and route.quarter_turns() == 0 and not route.sits_left(),
			"back to the route carries the straight arrow, pointing right when its watcher found right")
	var cross := signs.of(HintKind.Kind.CROSS_STREET, Vector2i.DOWN)
	t.check(cross.region() == HintSign.MOVE and cross.is_on_picture() and cross.quarter_turns() == 1
			and not signs.of(HintKind.Kind.CROSS_STREET, Vector2i.LEFT).sits_left(),
			"cross the street carries the slim arrow laid on the crosswalk, pointing the way across")
	t.check(not route.is_on_picture() and not back.is_on_picture(),
			"the other arrows stand beside their pictures")
	t.check(signs.of(HintKind.Kind.TURN_BACK).is_none() and signs.of(HintKind.Kind.BACK_TO_ROUTE).is_none()
			and signs.of(HintKind.Kind.CROSS_STREET).is_none(),
			"with no direction there is no arrow: an arrow is true or it is not there")

## The straight arrow is drawn pointing right and the U-turn one pointing left, and each is laid in the
## clockwise quarter turns that bring it to the direction it points; only a left-pointing arrow
## stands to the left of the picture.
func _test_an_arrow_is_turned_to_point_its_direction(t: TestRunner) -> void:
	var straight: Array[int] = []
	var turning: Array[int] = []
	for direction: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
		straight.append(HintSign.new(HintSign.ARROW, direction).quarter_turns())
		turning.append(HintSign.new(HintSign.TURN, direction).quarter_turns())
	t.check(straight == ([0, 1, 2, 3] as Array[int]),
			"the straight arrow, drawn pointing right, is turned 0, 1, 2 and 3 quarter turns (%s)" % [straight])
	t.check(turning == ([2, 3, 0, 1] as Array[int]),
			"the U-turn arrow, drawn pointing left, is turned 2, 3, 0 and 1 (%s)" % [turning])
	t.check(HintSign.new(HintSign.ARROW, Vector2i.LEFT).sits_left()
			and not HintSign.new(HintSign.TURN, Vector2i.UP).sits_left()
			and not HintSign.new(HintSign.QUESTION).sits_left(),
			"an arrow that points left stands left of the picture, any other sign to its right")
	t.check(HintSign.new(HintSign.QUESTION).quarter_turns() == 0, "a sign that points nowhere is never turned")
	var move: Array[int] = []
	for direction: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
		move.append(HintSign.new(HintSign.MOVE, direction).quarter_turns())
	t.check(move == ([0, 1, 2, 3] as Array[int]),
			"the slim arrow, drawn pointing right, is turned like the straight one (%s)" % [move])
