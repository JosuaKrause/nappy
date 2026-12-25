extends RefCounted
## `RoadClosure.takes_a_crane()`: a crane stands only on a street running across, with a road, between houses all along, clear of
## every way in between its barriers and of every tree, and with nothing but a house where its arm goes up. It is asked before a
## crane is offered the street.
##
## The map is `FakeStreetMap`, houses all round but for the openings a case lays; what stands on it all run is a fake that says there
## is a tree on the ground a case names.

const AT := Vector2i(3, 4)

## A map of houses with a tree's pit over `pit` and every street a pedestrian one where told.
class _Map extends FakeStreetMap:
	var pit := Rect2()
	var pedestrian := false

	## Overrides WorldMap.fixtures.
	func fixtures() -> CityFixtures:
		return _Pit.new(pit)

	## Overrides CityMap.street_kind.
	func street_kind(_vertical: bool, _index: int, _along: int) -> GameEnums.StreetKind:
		return GameEnums.StreetKind.PEDESTRIAN if pedestrian else GameEnums.StreetKind.ORDINARY

	## Overrides CityMap.lot_at.
	func lot_at(tile: Vector2i) -> Rect2i:
		return Rect2i(tile, Vector2i.ONE) if tile_at(tile) == GameEnums.TileType.BUILDING else Rect2i()

class _Pit extends CityFixtures:
	var _at: Rect2

	func _init(at: Rect2) -> void:
		super([] as Array[Fixture], null)
		_at = at

	## Overrides CityFixtures.has_a_pit_under.
	func has_a_pit_under(ground: Rect2) -> bool:
		return _at.has_area() and _at.intersects(ground)

func run(t: TestRunner) -> void:
	var street := _street(true)
	t.check(RoadClosure.takes_a_crane(_Map.new(), street), "a street between houses takes a crane")
	t.check(not RoadClosure.takes_a_crane(_Map.new(), _street(false)), "one running up the screen does not")
	var paved := _Map.new()
	paved.pedestrian = true
	t.check(not RoadClosure.takes_a_crane(paved, street), "nor does a pedestrian street")
	_test_every_way_in_keeps_it_away(t, street)
	_test_a_tree_keeps_it_away(t, street)

func _street(horizontal: bool) -> StreetNetwork.Segment:
	return StreetNetwork.Segment.new(Lattices.game(), AT, horizontal)

func _test_every_way_in_keeps_it_away(t: TestRunner, street: StreetNetwork.Segment) -> void:
	var ground := street.tile_rect()
	var taken := 0
	for x in range(ground.position.x, ground.end.x):
		for y: int in [ground.position.y - 1, ground.end.y]:
			var map := _Map.new()
			map.lay(Vector2i(x, y), GameEnums.TileType.ALLEY)
			taken += int(RoadClosure.takes_a_crane(map, street))
	t.check(taken == 0, "an alley anywhere along the street, above it or below, keeps a crane away (%d let one)" % taken)

func _test_a_tree_keeps_it_away(t: TestRunner, street: StreetNetwork.Segment) -> void:
	var map := _Map.new()
	var middle := RoadClosure.new(RoadClosure.Kind.CRANE, street).cause_centre(map)
	map.pit = Rect2(middle + Vector2(100.0, -100.0), Vector2(8.0, 8.0))
	t.check(not RoadClosure.takes_a_crane(map, street), "a tree on its ground keeps a crane away")
	map.pit = Rect2(middle + Vector2(130.0, -100.0), Vector2(8.0, 8.0))
	t.check(RoadClosure.takes_a_crane(map, street), "one beside its ground does not")
