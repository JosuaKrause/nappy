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

func run(t: TestRunner) -> void:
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
