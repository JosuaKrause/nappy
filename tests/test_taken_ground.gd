extends RefCounted
## `TakenGround`: what counts as standing on a piece of ground, a day's plans, a street's fixtures and the ways into its
## houses, and which rows of the catalogue take none. The map is an empty one; the plans are rows of the catalogue put on it.

const AT := Vector2(900.0, 900.0)

## A map with one street tree, at `AT`.
class MapWithATree extends CityMap:
	## Overrides WorldMap.fixtures.
	func fixtures() -> CityFixtures:
		return CityFixtures.new([Fixture.new(Fixture.Kind.STREET_TREE, AT, world_to_tile(AT), Vector3i.ZERO, Vector2.ZERO)]
				as Array[Fixture], grid())

## A map whose fixtures let no body stand anywhere.
class MapWithNoRoom extends CityMap:
	class NoRoom extends CityFixtures:
		## Overrides CityFixtures.may_stand.
		func may_stand(_ground: Array[StandingPiece], has_a_body: bool) -> bool:
			return not has_a_body

	## Overrides WorldMap.fixtures.
	func fixtures() -> CityFixtures:
		return NoRoom.new([] as Array[Fixture], grid())

func run(t: TestRunner) -> void:
	_test_what_keeps_a_body_off(t)
	var none: Array[EventPlan] = []
	var no_doors: Array[Rect2] = []
	var door: Array[Rect2] = [Rect2(AT, Vector2(36.0, 24.0))]
	var map := CityMap.new(Lattices.game())
	var box := Rect2(AT - Vector2(8.0, 5.0), Vector2(16.0, 10.0))
	t.check(TakenGround.new(map, none, no_doors).is_free(box), "nothing stands on empty ground")
	t.check(not TakenGround.new(map, none, door).is_free(box), "a way into a house does")
	var cart := EventPlan.new(Shipped.rows().by_id("food_cart"), AT)
	var ground := TakenGround.new(map, [cart] as Array[EventPlan], no_doors)
	t.check(not ground.is_free(box), "a cart does")
	t.check(ground.is_free(Rect2(box.position + Vector2(200.0, 0.0), box.size)), "but not beyond itself")
	var later := TakenGround.new(map, none, no_doors)
	later.add(cart)
	t.check(not later.is_free(box), "and so does one put down later")
	cart.spend()
	t.check(ground.is_free(box) and later.is_free(box), "until it is over")
	t.check(TakenGround.new(map, [EventPlan.new(Shipped.rows().by_id("dog_walker"), AT)] as Array[EventPlan], no_doors).is_free(box),
			"who walks past takes none")
	var robber := EventPlan.new(Shipped.rows().by_id("alley_robbery"), AT)
	t.check(not TakenGround.new(map, [robber] as Array[EventPlan], no_doors).is_free(box), "who stands and waits does, with no body")
	t.check(TakenGround.new(map, [EventPlan.new(Shipped.rows().by_id("alley_mouse"), AT)] as Array[EventPlan], no_doors).is_free(box),
			"but not the mouse, which lives by the garbage")
	var burst := EventPlan.new(Shipped.rows().by_id("burst_water_main"), AT)
	var torn := burst.body_ground().box()
	var along := Vector2.RIGHT if torn.size.x < torn.size.y else Vector2.DOWN
	var end := torn.get_center() + along * absf(along.dot(torn.size)) * 0.5
	var beside_a_main := TakenGround.new(map, [burst] as Array[EventPlan], no_doors)
	t.check(not beside_a_main.is_free(Rect2(torn.get_center() - box.size * 0.5, box.size)), "a burst water main does")
	t.check(not beside_a_main.is_free(Rect2(end + along * 16.0 - box.size * 0.5, box.size)), "and so do the cones beside it, past its body")
	t.check(beside_a_main.is_free(Rect2(end + along * 60.0 - box.size * 0.5, box.size)), "but not the street past them")
	var treed := MapWithATree.new(Lattices.game())
	t.check(not TakenGround.new(treed, none, no_doors).is_free(box), "a street tree does, as wide as its pit")
	t.check(TakenGround.new(treed, none, no_doors).is_free(Rect2(box.position + Vector2(60.0, 0.0), box.size)), "and no wider")

## A body at `AT` against the sidewalk along it, 60 px further each way.
func _test_what_keeps_a_body_off(t: TestRunner) -> void:
	var none: Array[EventPlan] = []
	var no_doors: Array[Rect2] = []
	var map := CityMap.new(Lattices.game())
	var body: Array[Rect2] = [Rect2(AT - Vector2(30.0, 15.0), Vector2(60.0, 30.0))]
	var beside := Rect2(AT - Vector2(90.0, 15.0), Vector2(180.0, 72.0))
	var lets := func(ground: TakenGround) -> bool: return ground.lets_a_body_stand(body, beside)
	t.check(lets.call(TakenGround.new(map, none, no_doors)), "a body stands on empty ground")
	var cart := EventPlan.new(Shipped.rows().by_id("food_cart"), AT + Vector2(70.0, 40.0))
	t.check(not lets.call(TakenGround.new(map, [cart] as Array[EventPlan], no_doors)), "but not where a cart shares the sidewalk with it")
	var later := TakenGround.new(map, none, no_doors)
	later.add(cart)
	t.check(not lets.call(later), "nor where one was put down later")
	cart.spend()
	t.check(lets.call(later), "until that is over")
	for case: Array in [[0.0, false], [120.0, true]]:
		var from := AT + Vector2(-400.0, case[0] as float)
		var walker := EventPlan.new(Shipped.rows().by_id("dog_walker"), from, PackedVector2Array([from, from + Vector2(800.0, 0.0)]))
		t.check(lets.call(TakenGround.new(map, [walker] as Array[EventPlan], no_doors)) == case[1],
				"a beat %.0f px from its middle %s" % [case[0], "is let by" if case[1] else "keeps it off"])
	var sheet: Array[Rect2] = [Rect2(AT + Vector2(20.0, -15.0), Vector2(32.0, 36.0))]
	t.check(not lets.call(TakenGround.new(map, none, no_doors, sheet)), "nor before a wall where a sheet may hang")
	t.check(TakenGround.new(map, none, no_doors, sheet).is_free(body[0]), "which keeps off nothing she walks over")
	t.check(not lets.call(TakenGround.new(MapWithNoRoom.new(Lattices.game()), none, no_doors)), "nor where a fixture leaves too little")
