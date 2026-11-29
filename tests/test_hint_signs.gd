extends RefCounted
## `HintSigns`: the one sign each hint carries beside its picture, the region of the `ui` page
## `ThoughtBubble` lays. An invitation carries a question mark, a noise the sound lines, and a hint
## that is a how-to or a direction asked about by its picture alone carries none.

const WITH_NO_SIGN: Array[HintKind.Kind] = [
	HintKind.Kind.BACK_TO_ROUTE,
	HintKind.Kind.USE_ZEBRA,
	HintKind.Kind.TURN_BACK,
	HintKind.Kind.CROSS_STREET,
	HintKind.Kind.WAY_TO_PARK,
	HintKind.Kind.WALK_THROUGH_HUT,
]

func run(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	atlas.acquire(&"ui")
	var signs := HintSigns.new()
	t.check(signs.of(HintKind.Kind.CHALK_MARK).region() == HintSign.QUESTION,
			"the chalk mark, an invitation to look, carries the question mark")
	t.check(signs.of(HintKind.Kind.WALK_WIDE).region() == HintSign.NOISE,
			"walking wide of a noise carries the sound lines")
	for kind in WITH_NO_SIGN:
		t.check(signs.of(kind).is_none(), "%s carries no sign: its picture stands alone" % HintKind.id_of(kind))
	for kind: HintKind.Kind in HintKind.Kind.values():
		t.check(not signs.of(kind).is_none() or signs.of(kind).region() == &"",
				"%s: a sign of none names no region" % HintKind.id_of(kind))
	for region: StringName in [HintSign.QUESTION, HintSign.NOISE]:
		var picture := atlas.region(region)
		t.check(picture != null and picture.get_size().x <= ThoughtBubble.SIGN_SEAT
				and picture.get_size().y <= ThoughtBubble.PAPER.y,
				"%s is a baked picture that fits the sign's seat at its own size" % region)
	atlas.release(&"ui")
