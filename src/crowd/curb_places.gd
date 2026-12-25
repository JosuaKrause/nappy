class_name CurbPlaces
extends RefCounted
## Every curb the crowd walks over a road from (`CurbGround`): whether the light for people on foot tells it to wait there,
## and **who of the crowd stands at which place of it** (`WaitAtTheCurb`).
##
## **A curb has places, so that who waits there stands beside the others and is no wall.** The sidewalk that comes to the
## curb has two lanes, and a place is in the line of one of them: two at the curb, two a step behind, and any more behind
## the corner. The middle of that sidewalk stays free toward the crosswalk.
##
## A place is given back on every way out through `give_back()`, and `empty()` gives all of them back with the day.

## How much further each row behind the corner stands than the one before it, in px.
const ROW := 22.0
## How far behind the corner, off the crossed street's own sidewalk, the first of those stands whom the corner has no place for.
const BEHIND_THE_CORNER := 14.0
const ROWS := 5
## No place.
const NONE := -1

var _signals: TrafficSignals
## The main road among the streets that run up the map.
var _main: int
var _grounds: Array[CurbGround] = []
## At which of the streets that cross the main road the light for people on foot is red on this tick (`refresh()`).
var _red := PackedByteArray()
## Who stands where: a curb (`curb_of()`) to the walkers' ids, a place each, 0 where nobody stands.
var _taken: Dictionary[Vector4i, PackedInt64Array] = {}

func _init(map: CityMap, signals: TrafficSignals) -> void:
	_signals = signals
	_main = map.main_road_corridor()
	_grounds = [CurbGround.new(map, false), CurbGround.new(map, true)]
	_red.resize(StreetNetwork.junction_count().y)

## The curbs of everybody who walks up the screen where `vertical`, and across it otherwise.
func ground(vertical: bool) -> CurbGround:
	return _grounds[int(vertical)]

## Reads the lights, once a tick.
func refresh() -> void:
	for street in _red.size():
		var at := Vector2i(_main, street)
		_red[street] = int(_signals != null and _signals.is_signalled(at) and not _signals.walk_is_open(at))

## Whether the light for people on foot is red for somebody who walks over `road` along `street`: only over the main road, and
## never where no light decides, so nobody waits for it in the blackout.
func is_red(vertical: bool, road: int, street: int) -> bool:
	return not vertical and road == _main and _red[street] != 0

## The curb somebody comes to who walks over `road` along the `street`th street, on the sidewalk whose first lane is `first`.
static func curb_of(vertical: bool, road: int, street: int, direction: float, first: int) -> Vector4i:
	return Vector4i(road, street, signi(int(direction)) * (2 if vertical else 1), first)

## The lane of its sidewalk a place is in the line of: 0 or 1.
static func file_of(place: int) -> int:
	return place % 2

## How far from the curb a place is asked for.
func reach(at: CurbGround) -> float:
	return stop_before_the_curb(at, (ROWS - 1) * 2) + ROW

## How far from the curb somebody at a place stands, in px.
func stop_before_the_curb(at: CurbGround, place: int) -> float:
	var row := floori(place / 2.0)
	if row < CurbGround.CORNER_ROWS:
		return at.row_px(row)
	return at.corner_px() + BEHIND_THE_CORNER + ROW * (row - CurbGround.CORNER_ROWS)

## **Takes the first free place** for `who`, `within` px from the curb, whose own lane is `file`: the row nearest the curb,
## and in it their own lane first. One behind the corner only while the corner is full. `NONE` where no place is left that
## they can still come to: one they are past already is none, but for the first row, which is a step back for who is on his
## way out as the light turns red.
func take(who: int, at: CurbGround, curb: Vector4i, file: int, within: float) -> int:
	var places := _places_at(curb)
	var corner_is_full := true
	for row in ROWS:
		if row == CurbGround.CORNER_ROWS and not corner_is_full:
			return NONE
		for place: int in [row * 2 + file, row * 2 + 1 - file]:
			if places[place] != 0:
				continue
			if row < CurbGround.CORNER_ROWS:
				corner_is_full = false
				if within > at.corner_px():
					continue
			if row == 0 or stop_before_the_curb(at, place) <= within:
				places[place] = who
				_taken[curb] = places
				return place
	return NONE

func give_back(who: int, curb: Vector4i, place: int) -> void:
	var places := _places_at(curb)
	if places[place] == who:
		places[place] = 0
		_taken[curb] = places

func empty() -> void:
	_taken.clear()

## Whether somebody has a place at the corner in the line of `file`.
func has_somebody_in(curb: Vector4i, file: int) -> bool:
	return _is_taken_between(curb, file, 0, CurbGround.CORNER_ROWS)

## Whether somebody has a place between the curb and `place`, in the same line. For `NONE`, nobody.
func has_somebody_before(curb: Vector4i, place: int) -> bool:
	return _is_taken_between(curb, file_of(maxi(place, 0)), 0, floori(place / 2.0))

## Whether somebody has the place next behind `place` at the corner, in the same line.
func has_somebody_behind(curb: Vector4i, place: int) -> bool:
	var row := floori(place / 2.0)
	return _is_taken_between(curb, file_of(place), row + 1, mini(row + 2, CurbGround.CORNER_ROWS))

func _is_taken_between(curb: Vector4i, file: int, from_row: int, to_row: int) -> bool:
	if not _taken.has(curb):
		return false
	var places := _taken[curb]
	for row in range(from_row, to_row):
		if places[row * 2 + file] != 0:
			return true
	return false

func _places_at(curb: Vector4i) -> PackedInt64Array:
	if _taken.has(curb):
		return _taken[curb]
	var places := PackedInt64Array()
	places.resize(ROWS * 2)
	return places
