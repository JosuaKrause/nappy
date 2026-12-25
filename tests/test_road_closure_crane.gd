extends RefCounted
## `RoadClosure.takes_a_crane()`: a crane stands only on a street running across that is no pedestrian one, long enough between its
## barriers, with no way in beside it, no tree's pit and no fixture's foot on its ground, and houses where its arm goes up. It is
## asked before a crane is offered the street.
##
## The map is `FakeStreetMap`, houses all round but for the openings a case lays; what stands on it all run is a fake that says there
## is a tree's pit or a fixture's foot on the ground a case names. The case of a street too short lays its own lattices.

const AT := Vector2i(3, 4)

## A map of houses with a tree's pit over `pit`, a fixture's foot over `foot`, and every street a pedestrian one where told.
class _Map extends FakeStreetMap:
	var pit := Rect2()
	var foot := Rect2()
	var pedestrian := false

	## Overrides WorldMap.fixtures.
	func fixtures() -> CityFixtures:
		return _Standing.new(pit, foot)

	## Overrides CityMap.street_kind.
	func street_kind(_vertical: bool, _index: int, _along: int) -> GameEnums.StreetKind:
		return GameEnums.StreetKind.PEDESTRIAN if pedestrian else GameEnums.StreetKind.ORDINARY

	## Overrides CityMap.lot_at.
	func lot_at(tile: Vector2i) -> Rect2i:
		return Rect2i(tile, Vector2i.ONE) if tile_at(tile) == GameEnums.TileType.BUILDING else Rect2i()

class _Standing extends CityFixtures:
	var _pit: Rect2
	var _foot: Rect2

	func _init(pit_at: Rect2, foot_at: Rect2) -> void:
		super([] as Array[Fixture], null)
		_pit = pit_at
		_foot = foot_at

	## Overrides CityFixtures.has_a_pit_under.
	func has_a_pit_under(ground: Rect2) -> bool:
		return _pit.has_area() and _pit.intersects(ground)

	## Overrides CityFixtures.has_a_foot_under.
	func has_a_foot_under(body: Array[StandingPiece]) -> bool:
		return _foot.has_area() and body.any(func(piece: StandingPiece) -> bool:
			return piece.ground_shape().reaches_over(_foot, piece.center(), piece.axis()))

func run(t: TestRunner) -> void:
	var street := _street(true)
	t.check(RoadClosure.takes_a_crane(_Map.new(), street), "a street between houses takes a crane")
	t.check(not RoadClosure.takes_a_crane(_Map.new(), _street(false)), "one running up the screen does not")
	var paved := _Map.new()
	paved.pedestrian = true
	t.check(not RoadClosure.takes_a_crane(paved, street), "nor does a pedestrian street")
	_test_every_way_in_keeps_it_away(t, street)
	_test_an_opening_under_the_arm_keeps_it_away(t, street)
	_test_what_stands_on_its_ground_keeps_it_away(t, street)
	_test_a_short_street_takes_none(t)

func _street(horizontal: bool, lattice: StreetLattice = Lattices.game()) -> StreetNetwork.Segment:
	return StreetNetwork.Segment.new(lattice, AT, horizontal)

func _test_every_way_in_keeps_it_away(t: TestRunner, street: StreetNetwork.Segment) -> void:
	var ground := street.tile_rect()
	var taken := 0
	for x in range(ground.position.x, ground.end.x):
		for y: int in [ground.position.y - 1, ground.end.y]:
			var map := _Map.new()
			map.lay(Vector2i(x, y), GameEnums.TileType.ALLEY)
			taken += int(RoadClosure.takes_a_crane(map, street))
	t.check(taken == 0, "an alley anywhere along the street, above it or below, keeps a crane away (%d let one)" % taken)

## Deeper in the block than the row beside the street, where nobody steps into the crane but its arm would stand over open ground.
func _test_an_opening_under_the_arm_keeps_it_away(t: TestRunner, street: StreetNetwork.Segment) -> void:
	var ground := street.tile_rect()
	var map := _Map.new()
	map.lay(Vector2i(ground.get_center().x, ground.position.y - 3), GameEnums.TileType.ALLEY)
	t.check(not RoadClosure.takes_a_crane(map, street), "open ground deeper in the block, under its arm, keeps a crane away")

func _test_what_stands_on_its_ground_keeps_it_away(t: TestRunner, street: StreetNetwork.Segment) -> void:
	var map := _Map.new()
	var middle := RoadClosure.new(RoadClosure.Kind.CRANE, street).cause_centre(map)
	map.pit = Rect2(middle + Vector2(100.0, -100.0), Vector2(8.0, 8.0))
	t.check(not RoadClosure.takes_a_crane(map, street), "a tree on its ground keeps a crane away")
	map.pit = Rect2(middle + Vector2(130.0, -100.0), Vector2(8.0, 8.0))
	t.check(RoadClosure.takes_a_crane(map, street), "one beside its ground does not")
	map.foot = Rect2(middle + Vector2(100.0, -100.0), Vector2(8.0, 8.0))
	t.check(not RoadClosure.takes_a_crane(map, street), "nor does a street with a fixture's foot on its ground take one")

## The crane is as long as a street of eight tiles is not, between the barriers at its mouths, and a street of ten is.
func _test_a_short_street_takes_none(t: TestRunner) -> void:
	for block: int in [8, 10]:
		var lattice := Lattices.of(block, 2, 2, 2)
		var taken := RoadClosure.takes_a_crane(_Map.new(lattice), _street(true, lattice))
		t.check(taken == (block == 10), "a street of %d tiles %s a crane" % [block, "takes" if taken else "takes no"])
