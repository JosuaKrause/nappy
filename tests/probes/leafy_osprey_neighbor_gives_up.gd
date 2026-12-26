extends "res://tests/test_resistance_neighbor_walks.gd"
## **How often the morning neighbor gives up on his way to work with a way still open** (`StationWay`), on
## `CITIES_ASKED` generated cities from seed `FIRST`, on day `DAY`. Not a suite: it prints rather than asserts.
##
## - `MORNING`: how his ordinary morning ends, nothing shut by hand. `in` at the station's door, `left` where no way to
##   it is left, `gave up` where one is. She stands at her door throughout, so what draws as she walks is not in it.
## - `SHUT`: one tile of his way shut at a time, every `EVERY`th and the middle of the longest leg, and a way asked for
##   from the tile before it (`StationWay.way_from()`): how many asks give none though a way is open, in how many
##   cities, and the most tiles a search with no bound takes to find one, beside `StationWay.REPLAN_EXPANSIONS`.
##
## A few minutes a run: `tools/test.sh probes/leafy_osprey_neighbor_gives_up.gd | grep -E '^(MORNING|SHUT|CITY)'`. What
## one ask costs in milliseconds is `tests/probes/breezy_hawk_station_way_cost.gd`'s.

const FIRST := 4242
const CITIES_ASKED := 120
const DAY := 5
const EVERY := 8
const BODY := 901

## The search of `StationWay.way_from()` with no bound, which answers how many tiles it took: -1 where no way is open.
class Unbounded:
	extends StationWay

	func tiles_needed(from: Vector2) -> int:
		var door := _map.power_station_door_tiles()
		var start := _map.world_to_tile(from)
		if _field[_index(start)] == _UNREACHED:
			return -1
		var cost: Dictionary[int, int] = {_index(start): 0}
		var heap := _Heap.new()
		heap.push(_cost_to_go(start), _index(start))
		var spent := 0
		while not heap.is_empty():
			var at := heap.pop()
			var tile := _tile_of(at)
			if door.has_point(tile):
				return spent
			spent += 1
			for step in _STEPS:
				var next := tile + step
				if not _map.in_bounds(next) or _field[_index(next)] == _UNREACHED \
						or not _map.passable(next, _mover):
					continue
				var through := cost[at] + _cost_of(next)
				var known: int = cost.get(_index(next), -1)
				if known != -1 and known <= through:
					continue
				cost[_index(next)] = through
				heap.push(through + _cost_to_go(next), _index(next))
		return -1

## Overrides test_resistance_neighbor_walks.run.
func run(t: TestRunner) -> void:
	var ends := {"in": 0, "left": 0, "gave up": 0}
	var asks := 0
	var none_given := 0
	var cities := 0
	var most := 0
	for seed_value in range(FIRST, FIRST + CITIES_ASKED):
		var walker := _morning_neighbor(t, DAY, seed_value)
		if walker == null:
			print("CITY %d sends no neighbor" % seed_value)
			_free_the_directors()
			continue
		var map := _city.map()
		var mover := EventInstance.mover_for(walker.row())
		var way := Unbounded.new(map, mover)
		way.lay_the_way(walker.walks()[0])
		var tiles := _tiles_of(walker.walks())
		var here := 0
		for k in _asked_of(walker.walks(), tiles):
			if not map.passable(tiles[k], mover) or not map.passable(tiles[k - 1], mover):
				continue
			map.obstruct_tiles(BODY, [tiles[k]] as Array[Vector2i])
			var from := map.tile_to_world(tiles[k - 1])
			var needed := way.tiles_needed(from)
			if needed >= 0:
				asks += 1
				most = maxi(most, needed)
				if way.way_from(from).is_empty():
					here += 1
			map.release_obstruction(BODY)
		none_given += here
		if here > 0:
			cities += 1
			print("CITY %d gives up on %d of its asks" % [seed_value, here])
		var at := _walk_until_it_is_over(walker)
		var end := "in" if walker.is_gone() else ("left" if _fewest_road_tiles(at, mover) == -1 else "gave up")
		ends[end] += 1
		_free_the_directors()
	_free_city()
	print("MORNING of %d cities: %s" % [CITIES_ASKED, ends])
	print("SHUT asked %d, gives up with a way open %d, in %d cities; the most tiles one needs %d, the bound %d"
			% [asks, none_given, cities, most, StationWay.REPLAN_EXPANSIONS])
	t.check(asks > 0, "ways were asked for")

## The tiles `walks` steps on, in order.
func _tiles_of(walks: PackedVector2Array) -> Array[Vector2i]:
	var map := _city.map()
	var tiles: Array[Vector2i] = [map.world_to_tile(walks[0])]
	for k in range(1, walks.size()):
		var to := map.world_to_tile(walks[k])
		while tiles[-1] != to:
			tiles.append(tiles[-1] + (to - tiles[-1]).sign())
	return tiles

## The places in `tiles` shut one at a time: every `EVERY`th, and the middle of the longest leg.
func _asked_of(walks: PackedVector2Array, tiles: Array[Vector2i]) -> Array[int]:
	var asked: Array[int] = []
	for k in range(4, tiles.size() - 2, EVERY):
		asked.append(k)
	var longest := 1
	for k in range(1, walks.size()):
		if walks[k - 1].distance_to(walks[k]) > walks[longest - 1].distance_to(walks[longest]):
			longest = k
	var middle := tiles.find(_city.map().world_to_tile((walks[longest - 1] + walks[longest]) * 0.5))
	if middle > 0:
		asked.append(middle)
	return asked
