class_name CurbPlaces
extends RefCounted
## The curbs of the main road where the light for people on foot tells the crowd to wait: how far off a curb is, whether
## its light is red, and **who of the crowd stands at which place of it** (`WaitAtTheCurb`).
##
## **A curb has places, so that who waits there stands beside the others and is no wall.** The sidewalk that comes to the
## curb has two lanes, and a place is in the line of one of them: two at the curb, two a step behind, and any more behind
## the corner. So the middle of the sidewalk stays free toward the crosswalk, and the main road's own sidewalk stays free
## behind the ones who stand (`tests/test_wait_at_the_curb.gd` holds both to her width).
##
## A place is given back on every way out through `give_back()`, and `empty()` gives all of them back with the day.

## How far from the curb the first ones stand, in px, and how much further each row behind them: beside the light's post,
## which stands 6 px from the curb and would hide somebody behind it.
const FRONT := 15.0
const ROW := 22.0
## How far behind the corner, off the main road's own sidewalk, the first of those stands whom the corner has no place for.
const BEHIND_THE_CORNER := 14.0
## The rows at the corner, and all of them.
const CORNER_ROWS := 2
const ROWS := 5
## No place.
const NONE := -1

var _signals: TrafficSignals
var _lattice: StreetLattice
## The main road among the streets that run up the map, and the two curbs it has, west and east, in px.
var _main: int
var _west: float
var _east: float
## How wide its sidewalk is, in px, and how far from the curb a place is taken.
var _corner: float
var _reach: float
## The two sidewalks of a street that crosses it: the first lane of the southern one, both lanes of each, and the line each
## lane is walked on, from the street's low edge, in px.
var _south: int
var _sidewalks: Array[PackedInt32Array] = []
var _lines: Array[PackedFloat32Array] = []
## Which of those streets has its light for people on foot red on this tick (`refresh()`).
var _red := PackedByteArray()
## Who stands where: a curb (`curb_of()`) to the walkers' ids, a place each, 0 where nobody stands.
var _taken: Dictionary[Vector3i, PackedInt64Array] = {}

func _init(map: CityMap, signals: TrafficSignals) -> void:
	_signals = signals
	_lattice = map.lattice()
	_main = map.main_road_corridor()
	var street := _lattice.streets(true)
	_west = street.middle_px(_main) - street.road_px() * 0.5
	_east = street.middle_px(_main) + street.road_px() * 0.5
	_corner = street.sidewalk_px()
	_reach = stop_before_the_curb((ROWS - 1) * 2) + ROW
	var crossing := _lattice.streets(false)
	var lanes := crossing.sidewalk_lanes()
	_south = crossing.road_end()
	for first: int in [0, _south]:
		_sidewalks.append(PackedInt32Array([first, first + 1]))
		_lines.append(PackedFloat32Array([CrowdLanes.walker_lane_centre(crossing, 0, first, lanes) - crossing.start_px(0),
				CrowdLanes.walker_lane_centre(crossing, 0, first + 1, lanes) - crossing.start_px(0)]))
	_red.resize(StreetNetwork.junction_count().y)

## Reads the lights, once a tick.
func refresh() -> void:
	for street in _red.size():
		var at := junction(street)
		_red[street] = int(_signals != null and _signals.is_signalled(at) and not _signals.walk_is_open(at))

## How far `along` is from the ground where anything here matters, on whichever side of the main road, in px.
func distance_to_the_crossing(along: float) -> float:
	return maxf(_west - _reach - along, along - _east - _reach)

## The sidewalk of a street that crosses the main road `lane` is in: 0 the northern one, 1 the southern, -1 none.
func sidewalk_of(lane: int) -> int:
	return 0 if lane == 0 or lane == 1 else 1 if lane == _south or lane == _south + 1 else -1

func first_lane(sidewalk: int) -> int:
	return _sidewalks[sidewalk][0]

## The line a walker of the `file`th lane of that sidewalk walks on, across the `street`th street, in px.
func line(street: int, sidewalk: int, file: int) -> float:
	return _lattice.streets(false).start_px(street) + _lines[sidewalk][file]

## The ground of that sidewalk across the `street`th street, from its low edge to its high one, in px.
func band(street: int, sidewalk: int) -> Vector2:
	var crossing := _lattice.streets(false)
	return Vector2.ONE * crossing.start_px(street) \
			+ Vector2(crossing.px_of(_sidewalks[sidewalk][0]), crossing.px_of(_sidewalks[sidewalk][1] + 1))

## How far ahead of somebody at `along` going `direction` along a street that crosses the main road its curb is, in px:
## less than nothing once they are over it.
func distance_to_the_curb(along: float, direction: float) -> float:
	return _west - along if direction > 0.0 else along - _east

func road_px() -> float:
	return _east - _west

func corner_px() -> float:
	return _corner

## How far from the curb a place is asked for.
func reach() -> float:
	return _reach

## The main road's junction with the `street`th street that crosses it.
func junction(street: int) -> Vector2i:
	return Vector2i(_main, street)

## Whether the light for people on foot is red there. Never where no light decides, so nobody waits in the blackout.
func is_red(street: int) -> bool:
	return _red[street] != 0

## The curb somebody comes to who goes `direction` along the `street`th street, on the sidewalk whose first lane is `first`.
static func curb_of(street: int, direction: float, first: int) -> Vector3i:
	return Vector3i(street, 1 if direction > 0.0 else -1, first)

## The lane of its sidewalk a place is in the line of: 0 or 1.
static func file_of(place: int) -> int:
	return place % 2

## How far from the curb somebody at a place stands, in px.
func stop_before_the_curb(place: int) -> float:
	var row := floori(place / 2.0)
	if row < CORNER_ROWS:
		return FRONT + ROW * row
	return _corner + BEHIND_THE_CORNER + ROW * (row - CORNER_ROWS)

## **Takes the first free place** for `who`, `within` px from the curb, whose own lane is `file`: the row nearest the curb,
## and in it their own lane first. One behind the corner only while the corner is full. `NONE` where no place is left that
## they can still come to.
func take(who: int, curb: Vector3i, file: int, within: float) -> int:
	var places := _places_at(curb)
	var corner_is_full := true
	for row in ROWS:
		if row == CORNER_ROWS and not corner_is_full:
			return NONE
		for place: int in [row * 2 + file, row * 2 + 1 - file]:
			if places[place] != 0:
				continue
			if row < CORNER_ROWS:
				corner_is_full = false
				if within > _corner:
					continue
			if stop_before_the_curb(place) <= within:
				places[place] = who
				_taken[curb] = places
				return place
	return NONE

func give_back(who: int, curb: Vector3i, place: int) -> void:
	var places := _places_at(curb)
	if places[place] == who:
		places[place] = 0
		_taken[curb] = places

func empty() -> void:
	_taken.clear()

## Whether somebody has a place at the corner in the line of `file`.
func has_somebody_in(curb: Vector3i, file: int) -> bool:
	return _is_taken_between(curb, file, 0, CORNER_ROWS)

## Whether somebody has a place between the curb and `place`, in the same line. For `NONE`, nobody.
func has_somebody_before(curb: Vector3i, place: int) -> bool:
	return _is_taken_between(curb, file_of(maxi(place, 0)), 0, floori(place / 2.0))

## Whether somebody has the place next behind `place` at the corner, in the same line.
func has_somebody_behind(curb: Vector3i, place: int) -> bool:
	var row := floori(place / 2.0)
	return _is_taken_between(curb, file_of(place), row + 1, mini(row + 2, CORNER_ROWS))

func _is_taken_between(curb: Vector3i, file: int, from_row: int, to_row: int) -> bool:
	if not _taken.has(curb):
		return false
	var places := _taken[curb]
	for row in range(from_row, to_row):
		if places[row * 2 + file] != 0:
			return true
	return false

## Whether somebody stands at the curb in the way of a walker of the main road's own sidewalk: `lane` is theirs of the main
## road, `along_tile` the tile up or down the map.
func stands_in_the_way(lane: int, along_tile: int) -> bool:
	if _taken.is_empty():
		return false
	var curbs := _lattice.streets(true).curb_lanes()
	var side := curbs.find(lane)
	var crossing := _lattice.streets(false)
	var offset := crossing.offset_at(along_tile)
	if side < 0 or offset < 0 or crossing.is_road(offset):
		return false
	var first := 0 if offset < crossing.road_start() else _south
	var curb := curb_of(crossing.index_at(along_tile), 1.0 if side == 0 else -1.0, first)
	var file := offset - first
	return file < 2 and _taken.has(curb) and _taken[curb][file] != 0

## Whether a street running up the map is the main road.
func is_the_main_road(corridor: int) -> bool:
	return corridor == _main

func _places_at(curb: Vector3i) -> PackedInt64Array:
	if _taken.has(curb):
		return _taken[curb]
	var places := PackedInt64Array()
	places.resize(ROWS * 2)
	return places
