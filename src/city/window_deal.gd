class_name WindowDeal
extends RefCounted
## **What each window of one house shows**, dealt once from the house's own rolls: which room lies behind it, from
## `WindowRooms`, where a cooling machine hangs and in which cage, from `CoolingMachines`, and which windows are tall
## ones. What the weather of the run does to them, a light, boards, broken panes and soot, is the house's.
##
## **The homes over each other are laid out alike**, so the front is divided into rooms first, from the ground to the
## roof: a kitchen and a bathroom one bay wide, a living room and a bedroom two. On each floor a room is what its column
## says as often as `WindowRooms.stays_in_its_column()` has it, kitchens and bathrooms nearly always, since the water
## pipes run up there (inbox #2619 in merry-alpaca), and what the tenant made of it on the others. A house wide enough has
## two homes on a floor, one on each side of the stairs in its middle, one the other way round.
##
## **A room with two windows has both of them or neither**: where a door, a machine or a landing takes one, the other
## has its curtains drawn, or a blind, shutters, flowers. **No window looks like the one beside it or the one under it**,
## but for the cooling machines, and no room is seen twice on one floor.
##
## **In some rooms of a house something moves** (`mover_at()`), each kind of `RoomMoves` in one of them at most, on an upper
## floor with nothing before the glass. That is dealt last, so the rooms are the same with it and without.

## What may stand in a window: anything; nothing that stands out before it, as over an alley, where a machine may still
## hang; or not that either, where a fire escape's landing is.
enum Place { OPEN, PLAIN, BEHIND_A_LANDING }

## The share of houses with a floor of tall windows: on one floor over the ground, where a living room or a bedroom has
## both its windows free, each with a small balcony.
const TALL_WINDOW_CHANCE := 0.45
## The fewest bays of a house with two homes on a floor.
const TWO_HOMES_FROM := 4
## Where a room is not what its column says, how often it is the other kind as wide as it, rather than covered windows.
const _ANOTHER_ROOM := 0.5
const _KINDS: Array[WindowRooms.Kind] = [WindowRooms.Kind.KITCHEN, WindowRooms.Kind.BATHROOM,
		WindowRooms.Kind.LIVING_ROOM, WindowRooms.Kind.BEDROOM]

## One room of the house from the ground to the roof.
class Column extends RefCounted:
	var kind: WindowRooms.Kind
	var first: int
	var bays: int
	var mirrored: bool

	func _init(of_kind: WindowRooms.Kind, from_bay: int, wide: int, other_way_round: bool) -> void:
		kind = of_kind
		first = from_bay
		bays = wide
		mirrored = other_way_round

var _windows: Dictionary[Vector2i, Place]
var _looks: Dictionary[Vector2i, WindowRooms.Look] = {}
var _lights_with: Dictionary[Vector2i, Vector2i] = {}
var _tall: Dictionary[Vector2i, bool] = {}
var _cage: CityKit.Cage
var _movers: Dictionary[Vector2i, RoomMover] = {}
# What the floor being dealt shows so far, by its dark looks.
var _on_this_floor: Dictionary[CityKit.WindowLook, bool] = {}

## The windows of a house of `bays` by `floors`: `windows` has each one there is by its bay and floor, and what may
## stand in it. `moving` is whether anything moves in its rooms. The same `rng` deals the same house.
func _init(bays: int, floors: int, windows: Dictionary[Vector2i, Place], rng: RandomNumberGenerator,
		moving := false) -> void:
	_windows = windows
	_cage = CoolingMachines.cage(rng.randf())
	var columns := _lay_out(bays, rng)
	var cooled: Array[bool] = []
	for bay in bays:
		cooled.append(rng.randf() < CoolingMachines.COLUMNS and not (bay > 0 and cooled[bay - 1]))
	var tall_floor := rng.randi_range(1, floors - 1) if floors > 1 and rng.randf() < TALL_WINDOW_CHANCE else -1
	for level in floors:
		_on_this_floor.clear()
		for column in columns:
			_deal(column, level, cooled, level == tall_floor, rng)
	if moving:
		_let_rooms_move(bays, rng)

## What the window at `cell`, its bay and floor, shows with its light on or off.
func look_at(cell: Vector2i, lit: bool) -> CityKit.WindowLook:
	return _looks[cell].lit() if lit else _looks[cell].dark()

## Whether the window at `cell` is a tall one.
func is_tall(cell: Vector2i) -> bool:
	return _tall.has(cell)

## The window whose light the one at `cell` goes on and off with: the first of its room, which may be itself.
func lights_with(cell: Vector2i) -> Vector2i:
	return _lights_with.get(cell, cell)

## The cage round every cooling machine of the ground floor: one smith made a house's bars.
func cage() -> CityKit.Cage:
	return _cage

## What moves behind the window at `cell`, or null where nothing does.
func mover_at(cell: Vector2i) -> RoomMover:
	return _movers.get(cell)

## The windows behind which something moves.
func moving_windows() -> Array[Vector2i]:
	return _movers.keys()

# ------------------------------------------------------------------ the homes ---

func _lay_out(bays: int, rng: RandomNumberGenerator) -> Array[Column]:
	var columns: Array[Column] = []
	var stairs := bays / 2 if bays >= TWO_HOMES_FROM else bays
	var mirrored := rng.randi_range(0, 1) == 1
	_lay_out_a_home(0, stairs, mirrored, columns, rng)
	_lay_out_a_home(stairs, bays, not mirrored, columns, rng)
	return columns

## Lays the rooms of one home into the bays from `from` up to `to`: each kind once before any comes again, and never
## two of a kind beside each other.
func _lay_out_a_home(from: int, to: int, mirrored: bool, columns: Array[Column], rng: RandomNumberGenerator) -> void:
	var left: Array[WindowRooms.Kind] = []
	var bay := from
	while bay < to:
		var kind := _next_of(left, to - bay)
		if kind < 0 or bay > from and columns[-1].kind == kind:
			left = _shuffled(rng)
			continue
		left.erase(kind)
		columns.append(Column.new(kind as WindowRooms.Kind, bay, _bays_of(kind), mirrored))
		bay += _bays_of(kind)

## The first of `kinds` no wider than `room` bays, or -1.
static func _next_of(kinds: Array[WindowRooms.Kind], room: int) -> int:
	for kind in kinds:
		if _bays_of(kind) <= room:
			return kind
	return -1

static func _shuffled(rng: RandomNumberGenerator) -> Array[WindowRooms.Kind]:
	var kinds: Array[WindowRooms.Kind] = []
	for kind in _KINDS:
		kinds.insert(rng.randi_range(0, kinds.size()), kind)
	return kinds

## How many windows beside each other a room of `kind` has.
static func _bays_of(kind: int) -> int:
	return WindowRooms.rooms(kind as WindowRooms.Kind, false)[0].looks().size()

# ----------------------------------------------------------------- the windows ---

func _deal(column: Column, level: int, cooled: Array[bool], tall: bool, rng: RandomNumberGenerator) -> void:
	var free: Array[Vector2i] = []
	for bay in range(column.first, column.first + column.bays):
		if _windows.has(Vector2i(bay, level)):
			free.append(Vector2i(bay, level))
	if tall and _put_one_of(WindowRooms.tall_rooms(), free, rng):
		for cell in free:
			_tall[cell] = true
		return
	for cell: Vector2i in free.duplicate():
		if cooled[cell.x] and _windows[cell] != Place.BEHIND_A_LANDING \
				and rng.randf() < WindowRooms.stays_in_its_column(WindowRooms.Kind.COOLED):
			_looks[cell] = WindowRooms.rooms(WindowRooms.Kind.COOLED, false)[0].looks()[0]
			free.erase(cell)
	# A room that does not fit the way its home is turned stands the other way round, whatever its kind: beside or
	# under the same picture, or where a box of flowers may not stand. Over a bedroom is the common case, since there
	# is one bedroom and none would ever stand there.
	for kind in _kinds_to_try(column, rng):
		if _put_one_of(WindowRooms.rooms(kind, column.mirrored), free, rng) \
				or _put_one_of(WindowRooms.rooms(kind, not column.mirrored), free, rng):
			return
	for cell in free:
		if not _put_one_of(WindowRooms.rooms(WindowRooms.Kind.COVERED, false), [cell], rng):
			_put_one_of(WindowRooms.rooms(WindowRooms.Kind.COVERED, false), [cell], rng, true)

## What the room of a column is on one floor, the likeliest first: none where its windows are covered.
func _kinds_to_try(column: Column, rng: RandomNumberGenerator) -> Array[WindowRooms.Kind]:
	var kinds: Array[WindowRooms.Kind] = []
	if rng.randf() < WindowRooms.stays_in_its_column(column.kind):
		kinds.append(column.kind)
	elif rng.randf() >= _ANOTHER_ROOM:
		return kinds
	for kind in _KINDS:
		if kind != column.kind and _bays_of(kind) == column.bays:
			kinds.append(kind)
	return kinds

## Puts one of `rooms` behind the windows at `cells`, as wide as they are, and says whether one fits there: one that is
## not on that floor yet, or `again` one that is, but not beside it.
func _put_one_of(rooms: Array[WindowRooms.Room], cells: Array[Vector2i], rng: RandomNumberGenerator,
		again := false) -> bool:
	var fitting: Array[WindowRooms.Room] = []
	for room in rooms:
		if _fits(room, cells, again):
			fitting.append(room)
	if fitting.is_empty():
		return false
	var room := fitting[rng.randi_range(0, fitting.size() - 1)]
	for i in cells.size():
		_looks[cells[i]] = room.looks()[i]
		_on_this_floor[room.looks()[i].dark()] = true
		_lights_with[cells[i]] = cells[0]
	return true

func _fits(room: WindowRooms.Room, cells: Array[Vector2i], again: bool) -> bool:
	var looks := room.looks()
	if looks.size() != cells.size():
		return false
	for i in cells.size():
		if not again and _on_this_floor.has(looks[i].dark()):
			return false
		if _windows[cells[i]] != Place.OPEN and not CityKit.stands_behind_an_escape(looks[i].dark()):
			return false
		for beside: Vector2i in [cells[i] + Vector2i.LEFT, cells[i] + Vector2i.UP]:
			if _looks.has(beside) and _looks[beside].dark() == looks[i].dark():
				return false
	return true

# --------------------------------------------------------------- what moves ---

## Picks for each kind one of the rooms of the house that have it. **No two of a kind are beside each other**, not even
## across the wall between two houses: the first bay of a house has some of the kinds and the last bay the others
## (`RoomMoves.may_be_at()`).
func _let_rooms_move(bays: int, rng: RandomNumberGenerator) -> void:
	for kind: RoomMoves.Kind in RoomMoves.Kind.values():
		var rooms: Array[Vector2i] = []
		for first in _looks:
			if lights_with(first) == first and not _movers.has(first) and _may_move_in(first, kind, bays):
				rooms.append(first)
		if rooms.is_empty() or rng.randf() >= RoomMoves.share_of(kind):
			continue
		var there := _room_at(rooms[rng.randi_range(0, rooms.size() - 1)])
		var looks: Array[WindowRooms.Look] = []
		for cell in there:
			if kind != RoomMoves.Kind.LIGHT:
				_looks[cell] = RoomMoves.stands_as(_looks[cell])
			looks.append(_looks[cell])
		var mover := RoomMover.new(kind, there, looks, rng)
		for cell in there:
			_movers[cell] = mover

func _may_move_in(first: Vector2i, kind: RoomMoves.Kind, bays: int) -> bool:
	var lit: Array[CityKit.WindowLook] = []
	for cell in _room_at(first):
		if cell.y == 0 or _tall.has(cell) or _windows[cell] == Place.BEHIND_A_LANDING \
				or not RoomMoves.may_be_at(kind, cell.x == 0, cell.x == bays - 1):
			return false
		lit.append(_looks[cell].lit())
	return RoomMoves.in_a_room(lit).has(kind)

## The windows of the room whose first is at `first`, from the west.
func _room_at(first: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = [first]
	while _lights_with.get(cells[-1] + Vector2i.RIGHT, Vector2i(-1, -1)) == first:
		cells.append(cells[-1] + Vector2i.RIGHT)
	return cells
