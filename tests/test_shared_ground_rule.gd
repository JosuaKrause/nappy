extends RefCounted
## `SharedGroundRule`: no row is put down within `EventScheduler.EVENT_SPACING_ANY` of what stands.
## A row nearer than that to a standing body is refused and one at the distance allowed, whichever
## of the two is the cafe and whichever the van; a row that walks is refused where it sets out
## inside a body, where the body would stop her, and allowed where it sets out beside one or its
## walk only ends there. Plans built by hand from catalogue
## rows; no map. **A real `PlanBoxes` is handed in**: what the rule asks is the plans it returns, and
## a stand-in would have to be one.

const NOT_PLACED: Array[EventPlan] = []
const AT := Vector2(1000, 1000)

func run(t: TestRunner) -> void:
	var rule := SharedGroundRule.new(PlanBoxes.new())
	var spacing := EventScheduler.EVENT_SPACING_ANY
	for pair: Array in [["cafe_tables", "moving_van"], ["delivery_van", "cafe_tables"],
			["cafe_tables", "cafe_tables"]]:
		var row := Shipped.rows().by_id(pair[0] as String)
		var standing: Array[EventPlan] = [
				EventPlan.new(Shipped.rows().by_id(pair[1] as String), AT)]
		var stands := standing[0].body_at()
		t.check(not rule.allows(_standing_at(row, stands), Vector2i.ZERO, NOT_PLACED, standing)
				and not rule.allows(_standing_at(row, stands + Vector2(spacing - 1.0, 0.0)),
				Vector2i.ZERO, NOT_PLACED, standing),
				"%s on a standing %s, or nearer than the spacing, is refused" % pair)
		t.check(rule.allows(_standing_at(row, stands + Vector2(spacing, 0.0)), Vector2i.ZERO,
				NOT_PLACED, standing), "%s the spacing away from a standing %s is allowed" % pair)
		t.check(rule.allows(_standing_at(row, stands), Vector2i.ZERO, NOT_PLACED, NOT_PLACED),
				"and with nothing standing the same %s is allowed" % pair[0])
	var yeller := Shipped.rows().by_id("homeless_yeller")
	var van: Array[EventPlan] = [EventPlan.new(Shipped.rows().by_id("delivery_van"), AT)]
	var body := van[0].body_at()
	var stops_her := van[0].blocking_radius() + Tuning.PLAYER_BODY_RADIUS
	var away := body + Vector2(256.0, 0.0)
	var inside := body + Vector2(stops_her - 1.0, 0.0)
	var beside := body + Vector2(stops_her, 0.0)
	t.check(stops_her < spacing, "a van stops a person nearer than the spacing (%.0fpx)" % stops_her)
	t.check(not rule.allows(EventPlan.new(yeller, inside, PackedVector2Array([inside, away])),
			Vector2i.ZERO, NOT_PLACED, van), "a man setting out inside a standing van is refused")
	t.check(rule.allows(EventPlan.new(yeller, beside, PackedVector2Array([beside, away])),
			Vector2i.ZERO, NOT_PLACED, van),
			"one setting out beside it, nearer than the spacing, is allowed, as a passer-by")
	t.check(rule.allows(EventPlan.new(yeller, away, PackedVector2Array([away, inside])),
			Vector2i.ZERO, NOT_PLACED, van), "and so is one whose walk only ends at it")
	t.check(rule.reads_the_plans(), "the rule reads the plans, so its refusal is no fact of the ground")

## `row` placed so that its body stands at `at`.
static func _standing_at(row: EventDef, at: Vector2) -> EventPlan:
	return EventPlan.new(row, at + at - EventPlan.new(row, at).body_at())
