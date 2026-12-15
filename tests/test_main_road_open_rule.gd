extends RefCounted
## `MainRoadOpenRule`: nothing that closes ground stands on the main road's carriageway. On a
## hand-drawn lattice (`StreetMap.full()`, the one case this is a fact about: where the spine's
## column is), a body a car cannot pass (a roadblock) whose disc covers the spine's carriageway is
## refused, the same body on a side street is allowed, a body on the spine's sidewalk that reaches
## no carriageway tile is allowed, and a row that closes no ground is allowed on the carriageway. The
## rule asks for no plan and says so.

const NONE: Array[EventPlan] = []
## The corridor the hand-drawn map's spine runs along.
const SPINE := 3

func run(t: TestRunner) -> void:
	var map := StreetMap.full()
	map.lay_main_road(SPINE)
	var rule := MainRoadOpenRule.new(map)
	var left := SPINE * Lattices.up().period()
	var roadblock := Shipped.rows().by_id("roadblock")
	var on_the_road := EventPlan.new(roadblock, map.tile_to_world(Vector2i(left + 3, 20)))
	t.check(on_the_road.obstructs(), "a roadblock closes the ground it stands on")
	t.check(not rule.allows(on_the_road, Vector2i(left + 3, 20), NONE, NONE),
			"a roadblock across the spine's carriageway is refused")
	var beside := EventPlan.new(roadblock, map.tile_to_world(Vector2i(Lattices.up().start_of(SPINE + 10) + 3, 20)))
	t.check(rule.allows(beside, Vector2i(Lattices.up().start_of(SPINE + 10) + 3, 20), NONE, NONE),
			"the same roadblock on another street is allowed")
	var nothing_to_close := EventPlan.new(Shipped.rows().by_id("pigeon_flock"),
			map.tile_to_world(Vector2i(left + 3, 20)))
	t.check(not nothing_to_close.obstructs() and rule.allows(nothing_to_close, Vector2i(left + 3, 20), NONE, NONE),
			"a row that closes no ground is allowed on the carriageway")
	var off := MainRoadOpenRule.new(StreetMap.full())
	t.check(off.allows(on_the_road, Vector2i(left + 3, 20), NONE, NONE),
			"on a map with no main road the rule refuses nothing")
	t.check(not rule.reads_the_plans(), "the rule is about the ground alone and reads no plan")
