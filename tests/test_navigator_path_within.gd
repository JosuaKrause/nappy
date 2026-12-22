extends RefCounted
## `Navigator._path_within()`, the way `path()` gives where it is no longer than a bound and a search
## that goes no further than such a way could reach. A yard of sidewalk drawn by hand on square tiles
## (`Lattices.square_tiles()`, the `TILE` px the cases count in) with a wall across it, so the way round it is a detour; the navigator is the real one over that map, since
## what is held is that its two searches agree, and the map counts the tiles each asks about. **A private read, for a stated reason**: `path_round()` is
## the only asker in the game, and the bound is held apart from the choice it serves (that choice's own
## suite is `test_navigator_path_round.gd`).

const TILE := float(Tuning.TILE_SIZE)
const SIZE := Vector2i(40, 24)
const FROM := Vector2i(2, 12)
const TO := Vector2i(20, 12)

## A map that counts the tiles a search asks whether a mover may stand on.
class _CountingMap extends CityMap:
	var asked := 0

	## Overrides WorldMap.passable.
	func passable(tile: Vector2i, mover: Mover) -> bool:
		asked += 1
		return super(tile, mover)

func run(t: TestRunner) -> void:
	_test_a_bound_keeps_every_way_it_allows(t)
	_test_a_bound_given_up_at_the_ways_own_length_keeps_the_way(t)
	_test_a_way_ending_on_the_near_edge_of_its_tile_is_kept_by_its_own_length(t)
	_test_a_bound_far_under_the_way_ends_the_search_early(t)
	_test_where_there_is_no_way_there_is_none_within_a_bound(t)

## A yard whose sidewalk a wall of buildings cuts across between the two ends, `gap` tiles short of
## the top of the yard: the way from one end to the other goes round the wall's end.
func _walled_yard(gap: int) -> _CountingMap:
	var map := _CountingMap.new(Lattices.square_tiles(), SIZE)
	map.fill_rect(Rect2i(Vector2i.ZERO, SIZE), GameEnums.TileType.SIDEWALK)
	map.fill_rect(Rect2i(Vector2i(11, gap), Vector2i(1, SIZE.y - gap)), GameEnums.TileType.BUILDING)
	return map

func _centre(tile: Vector2i) -> Vector2:
	return (Vector2(tile) + Vector2(0.5, 0.5)) * TILE

func _length_of(points: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(1, points.size()):
		total += points[i - 1].distance_to(points[i])
	return total

## Whatever the bound, the way is either `path()`'s own or none, and it is `path()`'s own wherever
## that is no longer than the bound: a caller deciding by length is told what it would have been
## told by the search without the bound.
func _test_a_bound_keeps_every_way_it_allows(t: TestRunner) -> void:
	for gap: int in [3, 8, 10]:
		var navigator := Navigator.new(_walled_yard(gap))
		var walker := Mover.on_foot()
		var from := _centre(FROM)
		var to := _centre(TO)
		var whole := navigator.path(from, to, walker)
		var length := _length_of(whole)
		t.check(not whole.is_empty() and length > from.distance_to(to) + 2.0 * TILE,
				"the wall (gap %d) makes the way a detour (%.0fpx)" % [gap, length])
		var kept := 0
		var cut := 0
		for tenth in range(0, 31):
			var longest := length * float(tenth) / 10.0
			var within := navigator._path_within(from, to, walker, Rect2i(), longest)
			if length <= longest:
				kept += 1
				t.check(within == whole, "gap %d, a bound of %.0fpx holds the way of %.0fpx"
						% [gap, longest, length])
			else:
				cut += int(within.is_empty())
				t.check(within.is_empty() or within == whole,
						"gap %d, a bound under the way gives none or the way (%.0fpx)" % [gap, longest])
		t.check(kept > 0 and cut > 0, "gap %d: some bounds keep the way and some cut it" % gap)

## The tight cases: a bound of exactly the way's length, round a wall and straight along a row (a
## tile a step all the way, the way a bound counted in tile steps has least room for).
func _test_a_bound_given_up_at_the_ways_own_length_keeps_the_way(t: TestRunner) -> void:
	var map := _walled_yard(8)
	var navigator := Navigator.new(map)
	var walker := Mover.on_foot()
	var whole := navigator.path(_centre(FROM), _centre(TO), walker)
	t.check(navigator._path_within(_centre(FROM), _centre(TO), walker, Rect2i(), _length_of(whole))
			== whole, "a bound of the way's own length gives the way")
	var a := _centre(Vector2i(2, 2))
	var b := _centre(Vector2i(10, 2))
	var straight := navigator.path(a, b, walker)
	t.check(navigator._path_within(a, b, walker, Rect2i(), _length_of(straight)) == straight,
			"and so does one of a straight way's (%.0fpx)" % _length_of(straight))

## **The tightest case of the search's depth**: a way that ends on the near edge of its tile, where the
## last leg is only half a tile, so a way of `n` points is `n - 1.5` tiles long and the bound's tile
## steps (`longest / TILE_SIZE` rounded down, plus the room) have least to spare. The officers' end
## points are not tile centres in general (they stand where they may, on the point itself), so this
## is the game's case. A bound of the way's own length keeps it; a room of one tile step cut it.
func _test_a_way_ending_on_the_near_edge_of_its_tile_is_kept_by_its_own_length(t: TestRunner) -> void:
	var map := _CountingMap.new(Lattices.square_tiles(), SIZE)
	map.fill_rect(Rect2i(Vector2i.ZERO, SIZE), GameEnums.TileType.SIDEWALK)
	var navigator := Navigator.new(map)
	var walker := Mover.on_foot()
	var from := _centre(Vector2i(2, 2))
	var to := Vector2(10.0 * TILE, 2.5 * TILE)
	var whole := navigator.path(from, to, walker)
	var length := _length_of(whole)
	t.check(whole.size() == 8 and is_equal_approx(length, 6.5 * TILE),
			"the way has 8 points and is 6.5 tiles long (%d points, %.1f tiles)" % [whole.size(), length / TILE])
	t.check(navigator._path_within(from, to, walker, Rect2i(), length) == whole,
			"a bound of its own length gives it")

## A bound well under the way is a search that stops where such a way could no longer be: far fewer
## tiles asked about than the search without it.
func _test_a_bound_far_under_the_way_ends_the_search_early(t: TestRunner) -> void:
	var map := _walled_yard(3)
	var navigator := Navigator.new(map)
	var walker := Mover.on_foot()
	map.asked = 0
	var whole := navigator.path(_centre(FROM), _centre(TO), walker)
	var asked_whole := map.asked
	map.asked = 0
	var within := navigator._path_within(_centre(FROM), _centre(TO), walker, Rect2i(), 3.0 * TILE)
	var asked_within := map.asked
	t.check(within.is_empty() and not whole.is_empty(), "a way far over the bound is not given")
	t.check(asked_within * 4 < asked_whole,
			"and the search ends early (%d tiles asked of against %d)" % [asked_within, asked_whole])

## A goal no way reaches is none with any bound, as it is none without one, and a goal on the start's
## own tile is none as well, since there is no way to lay.
func _test_where_there_is_no_way_there_is_none_within_a_bound(t: TestRunner) -> void:
	var navigator := Navigator.new(_walled_yard(0))
	var walker := Mover.on_foot()
	t.check(navigator.path(_centre(FROM), _centre(TO), walker).is_empty(),
			"a wall across the whole yard leaves no way")
	t.check(navigator._path_within(_centre(FROM), _centre(TO), walker, Rect2i(), 100000.0).is_empty(),
			"and none within any bound")
	var open := Navigator.new(_walled_yard(8))
	t.check(open._path_within(_centre(FROM), _centre(FROM) + Vector2(4.0, 0.0), walker, Rect2i(),
			100000.0).is_empty(), "a goal on the start's own tile has no way to lay")
