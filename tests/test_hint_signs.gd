extends RefCounted
## `HintSigns`: the one sign each hint carries beside its picture, the region of the `ui` page
## `ThoughtBubble` lays. An invitation carries a question mark, a noise the sound lines; a thought that
## names a way carries the arrow its way's manner says, the slim one for a way she walks on (laid on the
## crosswalk for crossing the street) and the U-turn one for a way back (a way shut, and the wrong way on day
## 1), pointing the way's direction; a thought that names none carries the sign its hint stands with, and a
## how-to carries none.

const WITH_NO_SIGN: Array[HintKind.Kind] = [
	HintKind.Kind.USE_ZEBRA,
	HintKind.Kind.WAY_TO_PARK,
	HintKind.Kind.WALK_THROUGH_HUT,
	HintKind.Kind.HEAD_HOME,
]

func run(t: TestRunner) -> void:
	var signs := HintSigns.new()
	var none := ThoughtWay.none()
	t.check(signs.of(HintKind.Kind.CHALK_MARK, none).region() == HintSign.QUESTION,
			"the chalk mark, an invitation to look, carries the question mark")
	t.check(signs.of(HintKind.Kind.WALK_WIDE, none).region() == HintSign.NOISE,
			"walking wide of a noise carries the sound lines")
	for kind in WITH_NO_SIGN:
		t.check(signs.of(kind, none).is_none(), "%s carries no sign: its picture stands alone" % HintKind.id_of(kind))
	_test_an_arrow_follows_from_the_way_it_is_handed(t, signs)
	_test_an_arrow_is_turned_to_point_its_direction(t)

func _test_an_arrow_follows_from_the_way_it_is_handed(t: TestRunner, signs: HintSigns) -> void:
	var back := signs.of(HintKind.Kind.TURN_BACK, ThoughtWay.back(Vector2i.UP))
	t.check(back.region() == HintSign.TURN and back.quarter_turns() == 1,
			"a way back carries the U-turn arrow, turned to point up when the way is up")
	var route := signs.of(HintKind.Kind.BACK_TO_ROUTE, ThoughtWay.back(Vector2i.LEFT))
	t.check(route.region() == HintSign.TURN and route.quarter_turns() == 0 and route.sits_left(),
			"the wrong way's way back is the U-turn arrow, the one a barrier carries, its head pointing the way to go")
	var cross := signs.of(HintKind.Kind.CROSS_STREET, ThoughtWay.walk(Vector2i.DOWN))
	t.check(cross.region() == HintSign.MOVE and cross.is_on_picture() and cross.quarter_turns() == 1
			and not signs.of(HintKind.Kind.CROSS_STREET, ThoughtWay.walk(Vector2i.LEFT)).sits_left(),
			"cross the street's way across is the slim arrow laid on the crosswalk, pointing the way across")
	t.check(not route.is_on_picture() and not back.is_on_picture(),
			"the other arrows stand beside their pictures")
	var beside := signs.of(HintKind.Kind.WALK_WIDE, ThoughtWay.walk(Vector2i.LEFT))
	t.check(beside.region() == HintSign.MOVE and not beside.is_on_picture() and beside.sits_left(),
			"the arrow follows the way's manner and not the hint: a way walked on is the slim arrow, and only the crosswalk's is laid on its picture")
	var home := signs.of(HintKind.Kind.HEAD_HOME, ThoughtWay.walk(Vector2i.UP))
	t.check(home.region() == HintSign.MOVE and not home.is_on_picture()
			and signs.of(HintKind.Kind.HEAD_HOME, ThoughtWay.back(Vector2i.UP)).region() == HintSign.TURN,
			"the walk home's way stands beside its symbol, the slim arrow ahead of her and the U-turn one behind")
	var none := ThoughtWay.none()
	t.check(signs.of(HintKind.Kind.TURN_BACK, none).is_none() and signs.of(HintKind.Kind.BACK_TO_ROUTE, none).is_none()
			and signs.of(HintKind.Kind.CROSS_STREET, none).is_none(),
			"with no way there is no arrow: an arrow is true or it is not there")
	t.check(signs.of(HintKind.Kind.WALK_WIDE, none).region() == HintSign.NOISE
			and signs.of(HintKind.Kind.CHALK_MARK, none).region() == HintSign.QUESTION,
			"a thought that names no way carries the sign its hint stands with")

## The U-turn arrow is drawn pointing left and the slim one pointing right, and each is laid in the
## clockwise quarter turns that bring it to the direction it points; only a left-pointing arrow
## stands to the left of the picture.
func _test_an_arrow_is_turned_to_point_its_direction(t: TestRunner) -> void:
	var turning: Array[int] = []
	for direction: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
		turning.append(HintSign.new(HintSign.TURN, direction).quarter_turns())
	t.check(turning == ([2, 3, 0, 1] as Array[int]),
			"the U-turn arrow, drawn pointing left, is turned 2, 3, 0 and 1 (%s)" % [turning])
	t.check(HintSign.new(HintSign.TURN, Vector2i.LEFT).sits_left()
			and not HintSign.new(HintSign.TURN, Vector2i.UP).sits_left()
			and not HintSign.new(HintSign.QUESTION).sits_left(),
			"an arrow that points left stands left of the picture, any other sign to its right")
	t.check(HintSign.new(HintSign.QUESTION).quarter_turns() == 0, "a sign that points nowhere is never turned")
	var move: Array[int] = []
	for direction: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
		move.append(HintSign.new(HintSign.MOVE, direction).quarter_turns())
	t.check(move == ([0, 1, 2, 3] as Array[int]),
			"the slim arrow, drawn pointing right, is turned 0, 1, 2 and 3 quarter turns (%s)" % [move])
