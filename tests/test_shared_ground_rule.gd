extends RefCounted
## `SharedGroundRule`: no row is put down within `EventScheduler.EVENT_SPACING_ANY` of what stands, nor into the end of a
## parked vehicle, which is longer.
## A row nearer than that to a standing body is refused and one at the distance allowed, whichever
## of the two is the cafe and whichever the van; a row that walks is refused where it sets out
## inside a body, where the body would stop her, and allowed where it sets out beside one or its
## walk only ends there. What stands is the list's plans the walk has not placed: a placed row is
## the room's to space and the rule does not ask it, and an announced list
## (`StreetRule.reads_among()`) answers as the same list asked where it stands. Plans built by hand
## from catalogue rows; no map.

const NOT_PLACED: Array[EventPlan] = []
const AT := Vector2(1000, 1000)

func run(t: TestRunner) -> void:
	var rule := SharedGroundRule.new()
	var spacing := EventScheduler.EVENT_SPACING_ANY
	for pair: Array in [["cafe_tables", "moving_van"], ["delivery_van", "cafe_tables"],
			["cafe_tables", "cafe_tables"], ["delivery_van", "moving_van"], ["ice_cream_van", "delivery_van"],
			["roadblock", "moving_van"]]:
		var row := Shipped.rows().by_id(pair[0] as String)
		if row.body().vehicles().size() > 1:
			# A delivery is another vehicle by the tile it stands on, and is moved here: one of them throughout.
			var draft := row.redraft()
			draft.body(row.body().as_the_vehicle(row.body().vehicles()[0]))
			row = draft.build()
		var standing: Array[EventPlan] = [
				EventPlan.new(Shipped.rows().by_id(pair[1] as String), AT)]
		var stands := standing[0].body_at()
		t.check(not rule.allows(_standing_at(row, stands), Vector2i.ZERO, NOT_PLACED, standing)
				and not rule.allows(_standing_at(row, stands + Vector2(spacing - 1.0, 0.0)),
				Vector2i.ZERO, NOT_PLACED, standing),
				"%s on a standing %s, or nearer than the spacing, is refused" % pair)
		# Past the ends of the two and past where a vehicle stops her, where one is a vehicle.
		var candidate := _standing_at(row, stands)
		var half := standing[0].body_ground().box().end.x - stands.x
		var half_its_own := candidate.body_ground().box().end.x - stands.x
		var clear_of_it := maxf(spacing, 1.0 + maxf(half + half_its_own, maxf(half, half_its_own) + Tuning.PLAYER_BODY_RADIUS))
		t.check(rule.allows(_standing_at(row, stands + Vector2(clear_of_it, 0.0)), Vector2i.ZERO,
				NOT_PLACED, standing), "%s the spacing away from a standing %s is allowed" % pair)
		if standing[0].stands_on_its_ground():
			t.check(clear_of_it > spacing and not rule.allows(_standing_at(row, stands + Vector2(clear_of_it - 3.0, 0.0)),
					Vector2i.ZERO, NOT_PLACED, standing),
					"%s 2 px into the end of a standing %s is refused, past the spacing as it is" % pair)
		t.check(rule.allows(_standing_at(row, stands), Vector2i.ZERO, NOT_PLACED, NOT_PLACED),
				"and with nothing standing the same %s is allowed" % pair[0])
	var yeller := Shipped.rows().by_id("homeless_yeller")
	var van: Array[EventPlan] = [EventPlan.new(Shipped.rows().by_id("delivery_van"), AT)]
	var body := van[0].body_at()
	var stops_her := van[0].shut_ground().box(Tuning.PLAYER_BODY_RADIUS).end.x - body.x
	var away := body + Vector2(256.0, 0.0)
	var inside := body + Vector2(stops_her - 1.0, 0.0)
	var beside := body + Vector2(stops_her + 1.0, 0.0)
	var past_the_spacing := AT + Vector2(spacing + 10.0, 0.0)
	var long_van: Array[EventPlan] = [EventPlan.new(Shipped.rows().by_id("moving_van"), AT)]
	t.check(long_van[0].keeps_her_off(past_the_spacing) \
			and not rule.allows(_standing_at(Shipped.rows().by_id("cafe_tables"), past_the_spacing), Vector2i.ZERO,
			NOT_PLACED, long_van), "a moving van is longer than the spacing, and its end keeps tables off it too")
	t.check(not rule.allows(EventPlan.new(yeller, inside, PackedVector2Array([inside, away])),
			Vector2i.ZERO, NOT_PLACED, van), "a man setting out inside a standing van is refused")
	t.check(rule.allows(EventPlan.new(yeller, beside, PackedVector2Array([beside, away])),
			Vector2i.ZERO, NOT_PLACED, van),
			"one setting out beside it, nearer than the spacing, is allowed, as a passer-by")
	t.check(rule.allows(EventPlan.new(yeller, away, PackedVector2Array([away, inside])),
			Vector2i.ZERO, NOT_PLACED, van), "and so is one whose walk only ends at it")
	t.check(rule.reads_the_plans(), "the rule reads the plans, so its refusal is no fact of the ground")
	_test_what_stands_is_what_the_walk_has_not_placed(t)
	_test_an_announced_list_answers_as_one_read_where_it_stands(t)

## **A placed row is the room's, not the rule's**: a café on a van the walk placed is not refused
## here, since the room (`StreetInvalidation.room_around()`) spaces the two; what stands is the
## rest of the list, whether the list begins with the placed rows, as every caller makes it, or
## holds them in another order.
func _test_what_stands_is_what_the_walk_has_not_placed(t: TestRunner) -> void:
	var rule := SharedGroundRule.new()
	var cafe := Shipped.rows().by_id("cafe_tables")
	var placed: Array[EventPlan] = [EventPlan.new(Shipped.rows().by_id("moving_van"), AT)]
	var on_it := _standing_at(cafe, placed[0].body_at())
	t.check(rule.allows(on_it, Vector2i.ZERO, placed, placed),
			"a cafe on a van the walk placed is the room's to refuse, not the rule's")
	var seal := EventPlan.new(Shipped.rows().by_id("delivery_van"), AT + Vector2(500.0, 0.0))
	var other := EventPlan.new(cafe, AT + Vector2(0.0, 500.0))
	placed.append(other)
	var after: Array[EventPlan] = [placed[0], other, seal]
	var mixed: Array[EventPlan] = [seal, other, placed[0]]
	for around: Array[EventPlan] in [after, mixed]:
		t.check(not rule.allows(_standing_at(cafe, seal.body_at()), Vector2i.ZERO, placed, around)
				and rule.allows(on_it, Vector2i.ZERO, placed, around),
				"a cafe on the seal is refused and one on the placed van is not, the list in either order")

## **A list announced (`StreetRule.reads_among()`) answers every candidate as the same list asked
## where it stands**, over vans spread across several of the cells the rule keeps them by; a list
## announced after it is read afresh rather than answered from the last one, and the same plans
## announced again after one of them has moved are read where it stands now.
func _test_an_announced_list_answers_as_one_read_where_it_stands(t: TestRunner) -> void:
	var van := Shipped.rows().by_id("delivery_van")
	var cafe := Shipped.rows().by_id("cafe_tables")
	var standing: Array[EventPlan] = []
	for i in 12:
		standing.append(EventPlan.new(van, AT + Vector2(i * 300.0, (i % 3) * 700.0)))
	var cold := SharedGroundRule.new()
	var announced := SharedGroundRule.new()
	announced.reads_among(standing)
	var asked := 0
	var refused := 0
	var differ := 0
	for x in range(-100, 3600, 40):
		for y in range(-100, 1600, 40):
			var candidate := EventPlan.new(cafe, AT + Vector2(x, y))
			var allowed := cold.allows(candidate, Vector2i.ZERO, NOT_PLACED, standing)
			if allowed != announced.allows(candidate, Vector2i.ZERO, NOT_PLACED, standing):
				differ += 1
			if not allowed:
				refused += 1
			asked += 1
	t.check(differ == 0 and refused > 0 and refused < asked,
			"announced, the rule answers as asked where the list stands (%d of %d differ, %d refused)"
			% [differ, asked, refused])
	var moved: Array[EventPlan] = [EventPlan.new(van, AT + Vector2(0.0, 3000.0))]
	for i in range(1, standing.size()):
		moved.append(standing[i])
	announced.reads_among(moved)
	t.check(announced.allows(_standing_at(cafe, standing[0].body_at()), Vector2i.ZERO, NOT_PLACED,
			moved) and not announced.allows(_standing_at(cafe, moved[0].body_at()), Vector2i.ZERO,
			NOT_PLACED, moved), "a list announced after is read afresh, not answered from the last")
	announced.reads_among(standing)
	var was_at := standing[0].body_at()
	t.check(not announced.allows(_standing_at(cafe, was_at), Vector2i.ZERO, NOT_PLACED, standing),
			"the first list announced again is read again")
	standing[0].stand_where(EventPlan.new(van, AT + Vector2(0.0, 5000.0)))
	var again: Array[EventPlan] = standing.duplicate()
	announced.reads_among(again)
	t.check(announced.allows(_standing_at(cafe, was_at), Vector2i.ZERO, NOT_PLACED, again)
			and not announced.allows(_standing_at(cafe, standing[0].body_at()), Vector2i.ZERO,
			NOT_PLACED, again), "the same plans announced after one has moved are read where it stands now")

## `row` placed so that its body stands at `at`.
static func _standing_at(row: EventDef, at: Vector2) -> EventPlan:
	return EventPlan.new(row, at + at - EventPlan.new(row, at).body_at())
