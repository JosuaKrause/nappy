extends RefCounted
## `KeptRoadRule`: nothing the day places shuts the road of a street kept open for the fire's engine. On a hand-drawn
## lattice (`StreetMap.full()`) with one street kept open: a roadblock over its road is refused, one on the next street and a
## row on it that shuts no ground are allowed. The rule asks for no plan and says so.

const StreetMap := preload("res://tests/fixtures/street_map.gd")
const NONE: Array[EventPlan] = []
const KEPT := Vector3i(6, 7, 0)

class _Kept extends FireStreets:
	## Overrides FireStreets.keeps_open.
	func keeps_open(key: Vector3i) -> bool:
		return key == KEPT

func run(t: TestRunner) -> void:
	var map := StreetMap.full()
	var rule := KeptRoadRule.new(map, _Kept.new())
	var kept := _middle_of(map, KEPT)
	var next := _middle_of(map, KEPT + Vector3i(1, 0, 0))
	for id: String in ["roadblock", "closing_roadblock"]:
		var roadblock := Shipped.rows().by_id(id)
		t.check(not rule.allows(EventPlan.new(roadblock, map.tile_to_world(kept)), kept, NONE, NONE),
				"a %s over the road of a street kept open is refused" % id)
		t.check(rule.allows(EventPlan.new(roadblock, map.tile_to_world(next)), next, NONE, NONE),
				"the same on the next street is allowed (%s)" % id)
	var flock := EventPlan.new(Shipped.rows().by_id("pigeon_flock"), map.tile_to_world(kept))
	t.check(not flock.obstructs() and rule.allows(flock, kept, NONE, NONE), "a row that shuts no ground is allowed on it")
	t.check(not rule.reads_the_plans(), "the rule is about the ground alone and reads no plan")

func _middle_of(map: CityMap, key: Vector3i) -> Vector2i:
	return map.street_network().by_key(key).tile_rect().get_center()
