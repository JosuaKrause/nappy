extends RefCounted
## `RoadDugUp`: where the road of a street closed for roadworks is dug up. It lies from wall to wall in nobody's way, clear of every
## alley and archway between the two barriers and with all of them to one side of it, clear of the houses' doors above where it can be,
## of a street tree and of a fixture's foot, and nowhere on a pedestrian street.
##
## The map is `FakeStreetMap`, houses all round but for the openings a case lays; what stands on it all run is a fake that says there
## is a tree on the ground a case names.

const UP := Vector3i(3, 4, 0)

## A map whose streets stand between houses, with a tree's pit over `pit` and every street a pedestrian one where told.
class _Map extends FakeStreetMap:
	var pit := Rect2()
	var pedestrian := false

	## Overrides WorldMap.fixtures.
	func fixtures() -> CityFixtures:
		return _Pit.new(pit)

	## Overrides CityMap.street_kind.
	func street_kind(_vertical: bool, _index: int, _along: int) -> GameEnums.StreetKind:
		return GameEnums.StreetKind.PEDESTRIAN if pedestrian else GameEnums.StreetKind.ORDINARY

class _Pit extends CityFixtures:
	var _at: Rect2

	func _init(at: Rect2) -> void:
		super([] as Array[Fixture], null)
		_at = at

	## Overrides CityFixtures.has_a_pit_under.
	func has_a_pit_under(ground: Rect2) -> bool:
		return _at.has_area() and _at.intersects(ground)

func run(t: TestRunner) -> void:
	for runs_up: bool in [true, false]:
		_test_it_lies_between_the_barriers_from_wall_to_wall(t, runs_up)
		_test_it_keeps_off_what_opens_on_the_street(t, runs_up)
		_test_a_pedestrian_street_is_not_dug_up(t, runs_up)
	_test_it_keeps_clear_of_a_door_where_it_can(t)
	_test_it_is_not_dug_under_a_tree(t)

func _closed(runs_up: bool) -> RoadClosure:
	return RoadClosure.new(RoadClosure.Kind.ROADWORKS,
			StreetNetwork.Segment.new(Lattices.game(), Vector2i(UP.x, UP.y), not runs_up))

func _dug_up(closure: RoadClosure, map: CityMap, doors: Array[float] = []) -> RoadDugUp:
	return RoadDugUp.in_the_street(closure, map, doors)

## The tiles of `tiles` along the street, as numbers of its rows.
func _rows(tiles: Array[Vector2i], runs_up: bool) -> Dictionary:
	var rows := {}
	for tile in tiles:
		var row := tile.y if runs_up else tile.x
		rows[row] = int(rows.get(row, 0)) + 1
	return rows

func _test_it_lies_between_the_barriers_from_wall_to_wall(t: TestRunner, runs_up: bool) -> void:
	var map := _Map.new()
	var closure := _closed(runs_up)
	var road := _dug_up(closure, map)
	t.check(road != null and road.street_key() == closure.street_key(), "a street between houses is dug up")
	var wide := closure.mouth_rects()[0].get_area()
	for row: int in _rows(road.tiles(), runs_up).values():
		t.check(row == wide, "every row it takes is taken from wall to wall (%d of %d)" % [row, wide])
	var ends := closure.mouth_centres(map)
	var ground := road.filling().ground()
	var from := road.middle() + ground.position
	var to := road.middle() + ground.end
	t.check(from.y > ends[0].y and to.y < ends[1].y if runs_up else from.x > ends[0].x and to.x < ends[1].x,
			"and it lies between the two barriers")

## An alley two tiles wide is opened at each place along the street in turn, and at two places at once. A street running across is
## hardly longer than the trench, so one with an opening may have no room for it at all.
func _test_it_keeps_off_what_opens_on_the_street(t: TestRunner, runs_up: bool) -> void:
	var closure := _closed(runs_up)
	var street := closure.tiles(_Map.new())
	var first := street[0]
	var last := street[-1]
	var length := last.y - first.y + 1 if runs_up else last.x - first.x + 1
	var dug := 0
	for at in range(1, length - 2):
		for second in range(at, length - 2):
			var map := _Map.new()
			var open := {}
			for row: int in [at, at + 1, second, second + 1]:
				open[row] = true
				map.lay(Vector2i(last.x + 1, first.y + row) if runs_up else Vector2i(first.x + row, last.y + 1), GameEnums.TileType.ALLEY)
			var road := _dug_up(closure, map)
			if road == null:
				continue
			dug += 1
			var taken: Array[int] = []
			for row: int in _rows(road.tiles(), runs_up):
				taken.append(row - (first.y if runs_up else first.x))
			var before := open.keys().filter(func(row: int) -> bool: return row < taken.min())
			var after := open.keys().filter(func(row: int) -> bool: return row > taken.max())
			t.check(before.size() == open.size() or after.size() == open.size(),
					"openings at rows %s are clear of the trench at rows %s and to one side of it" % [open.keys(), taken])
	t.check(dug > 0 or not runs_up, "some of the streets running up with an opening are dug up (%d)" % dug)

func _test_a_pedestrian_street_is_not_dug_up(t: TestRunner, runs_up: bool) -> void:
	var map := _Map.new()
	map.pedestrian = true
	t.check(_dug_up(_closed(runs_up), map) == null, "asphalt is not dug up where there is none")

func _test_it_keeps_clear_of_a_door_where_it_can(t: TestRunner) -> void:
	var map := _Map.new()
	var closure := _closed(false)
	var free := _dug_up(closure, map).middle().x
	var moved := 0
	for aside in range(-56, 57, 8):
		var door := free + aside
		moved += 1 if absf(_dug_up(closure, map, [door] as Array[float]).middle().x - door) >= 60.0 else 0
	t.check(moved > 0, "it moves off a door above it where the street has the room (%d of 15)" % moved)
	var doors: Array[float] = []
	for n in 24:
		doors.append(free - 384.0 + n * 32.0)
	t.check(_dug_up(closure, map, doors) != null, "with a door everywhere it is dug up all the same")

func _test_it_is_not_dug_under_a_tree(t: TestRunner) -> void:
	var map := _Map.new()
	var closure := _closed(true)
	var free := _dug_up(closure, map)
	map.pit = Rect2(free.middle() - Vector2(4.0, 4.0), Vector2(8.0, 8.0))
	var moved := _dug_up(closure, map)
	t.check(moved != null and not moved.middle().is_equal_approx(free.middle()), "a tree beside one barrier moves it to the other")
	map.pit = Rect2(map.tile_rect_to_world(Rect2i(closure.tiles(map)[0], closure.mouth_rects()[0].size * Vector2i(1, 12))))
	t.check(_dug_up(closure, map) == null, "and a street with trees all along it is not dug up")
