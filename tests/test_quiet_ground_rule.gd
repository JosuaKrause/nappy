extends RefCounted
## `QuietGroundRule`: no row that counts against her line is loud on the ground kept quiet. A leaf
## blower standing where its noise at the top of its pulse is over the walking decay on the rect is
## refused; one standing past that reach, still within its hearing, is allowed (heard, not loud: the
## difference from `UnusedCalmRule`); each row is judged by its own loudness; a pigeon flock, scenery
## that counts against no line, is allowed on the rect's edge; a rule handed no ground allows all.
## Plans built by hand from catalogue rows, positioned from the rows' own reaches; no map, no city.

const PLACED: Array[EventPlan] = []

func run(t: TestRunner) -> void:
	var leaf := Shipped.rows().by_id("leaf_blower")
	var cafe := Shipped.rows().by_id("cafe_tables")
	var flock := Shipped.rows().by_id("pigeon_flock")
	var ground := Rect2(Vector2(1000, 1000), Vector2(256, 256))
	var rule := QuietGroundRule.new([ground] as Array[Rect2])
	var loud := leaf.loud_within()
	t.check(loud > 0.0 and loud < leaf.heard_within(),
			"the leaf blower is loud (%.0fpx) over a shorter reach than it is heard (%.0fpx)"
			% [loud, leaf.heard_within()])
	var inside := _beside(leaf, ground, loud * 0.5)
	t.check(not rule.allows(inside, Vector2i.ZERO, PLACED, PLACED),
			"a leaf blower standing where it is loud on the ground is refused")
	var heard := _beside(leaf, ground, (loud + leaf.heard_within()) * 0.5)
	t.check(rule.allows(heard, Vector2i.ZERO, PLACED, PLACED),
			"one standing past its loud reach and inside its hearing is allowed: walking through it nets the meter down")
	var between := (cafe.loud_within() + loud) * 0.5
	t.check(cafe.loud_within() < loud,
			"the guard that the cafe tables are quieter than the leaf blower (%.0fpx, %.0fpx)"
			% [cafe.loud_within(), loud])
	t.check(rule.allows(_beside(cafe, ground, between), Vector2i.ZERO, PLACED, PLACED),
			"at one distance the cafe tables are allowed")
	t.check(not rule.allows(_beside(leaf, ground, between), Vector2i.ZERO, PLACED, PLACED),
			"and the leaf blower refused, each row judged by its own loudness")
	t.check(flock.loud_within() > 0.0,
			"the guard that a pigeon flock is loud on its own account (%.0fpx)" % flock.loud_within())
	t.check(rule.allows(_beside(flock, ground, 0.0), Vector2i.ZERO, PLACED, PLACED),
			"a pigeon flock on the ground's edge is allowed: scenery counts against no line")
	t.check(QuietGroundRule.new([] as Array[Rect2]).allows(inside, Vector2i.ZERO, PLACED, PLACED),
			"a rule handed no ground allows the same leaf blower")
	t.check(not rule.reads_the_plans(), "the rule is about the ground alone and reads no plan")

## A plan of `row` standing `gap` pixels west of `ground`'s left edge, level with its middle.
static func _beside(row: EventDef, ground: Rect2, gap: float) -> EventPlan:
	return EventPlan.new(row, Vector2(ground.position.x - gap, ground.get_center().y))
