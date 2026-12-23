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
## **In some rooms of a house something moves** (`mover_at()`), about one to so many windows, and never two of a kind beside or
## over each other. That is dealt last: every room is of the same kind with it and without, and only one that something is
## to move in may be seen from another of its windows, as a kitchen by its stove.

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
var _to_the_west: Dictionary[int, RoomMoves.Kind]
var _movers: Dictionary[Vector2i, RoomMover] = {}
# What the floor being dealt shows so far, by its dark looks.
var _on_this_floor: Dictionary[CityKit.WindowLook, bool] = {}

## The windows of a house of `bays` by `floors`: `windows` has each one there is by its bay and floor, and what may
## stand in it. `moving` is whether anything moves in its rooms, and `moving_to_the_west` what moves in the
## last bay of the house wall to wall with it, by floor. The same `rng` deals the same house.
func _init(bays: int, floors: int, windows: Dictionary[Vector2i, Place], rng: RandomNumberGenerator,
		moving := false, moving_to_the_west: Dictionary[int, RoomMoves.Kind] = {}) -> void:
	_windows = windows
	_to_the_west = moving_to_the_west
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
		_let_rooms_move(floors, rng)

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

## What moves behind the windows of `bay`, by floor.
func moving_in_bay(bay: int) -> Dictionary[int, RoomMoves.Kind]:
	var found: Dictionary[int, RoomMoves.Kind] = {}
	for cell in _movers:
		if cell.x == bay:
			found[cell.y] = _movers[cell].kind()
	return found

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

## Lets something move in some rooms, about one to so many windows (`RoomMoves.WINDOWS_TO_A_ROOM`) and spread over the floors, what no
## floor from there up can take going to one that can, and then in one more its light alone. A room that has nothing to move becomes another of its kind that has, a kitchen the one with the stove, where
## that may stand there, and all the others stay as they are. A kind the house has least of goes first. **No two of a kind are
## beside or over each other**, not even across the wall to the next house.
func _let_rooms_move(floors: int, rng: RandomNumberGenerator) -> void:
	var wanted := 0.5
	for level in floors:
		var rooms := _rooms_of(level, rng)
		for first in rooms:
			wanted += float(_room_at(first).size()) / RoomMoves.WINDOWS_TO_A_ROOM
		while wanted >= 1.0 and _let_one_move(rooms, rng):
			wanted -= 1.0
	for level in floors:
		while wanted >= 1.0 and _let_one_move(_rooms_of(level, rng), rng):
			wanted -= 1.0
	if rng.randf() < RoomMoves.HOUSES_WITH_A_LIGHT:
		for level in floors:
			for first in _rooms_of(level, rng):
				if not _movers.has(first) and _stands_free(first) and RoomMoves.has_a_light(_looks_of(first)):
					_let_it_move(first, _looks_of(first), RoomMoves.Kind.LIGHT, rng)
					return

## The rooms of the floor `level` by their first windows, in an order of the house's own.
func _rooms_of(level: int, rng: RandomNumberGenerator) -> Array[Vector2i]:
	var rooms: Array[Vector2i] = []
	for cell in _looks:
		if cell.y == level and lights_with(cell) == cell:
			rooms.insert(rng.randi_range(0, rooms.size()), cell)
	return rooms

## Lets something move in one of `rooms`, and says whether there was one for it.
func _let_one_move(rooms: Array[Vector2i], rng: RandomNumberGenerator) -> bool:
	var best := Vector2i(-1, -1)
	var least := INF
	var becomes: Array[WindowRooms.Look] = []
	for first in rooms:
		if _movers.has(first) or not _stands_free(first):
			continue
		var there := _looks_of(first)
		for room in WindowRooms.of_the_kind_of(there):
			var kind := RoomMoves.loop_in(room.looks())
			if kind < 0 or not _is_alone_in(first, kind as RoomMoves.Kind):
				continue
			var stays := room.looks()[0].dark() == there[0].dark()
			var cost := 2.0 * _moving_of(kind as RoomMoves.Kind) + (0.0 if stays else 1.0)
			if cost < least and (stays or _may_become(first, room)):
				best = first
				least = cost
				becomes = room.looks()
	if becomes.is_empty():
		return false
	_let_it_move(best, becomes, RoomMoves.loop_in(becomes) as RoomMoves.Kind, rng)
	return true

func _moving_of(kind: RoomMoves.Kind) -> int:
	var found := 0
	for cell in _movers:
		found += int(lights_with(cell) == cell and _movers[cell].kind() == kind)
	return found

func _let_it_move(first: Vector2i, looks: Array[WindowRooms.Look], kind: RoomMoves.Kind, rng: RandomNumberGenerator) -> void:
	var there := _room_at(first)
	for i in there.size():
		_looks[there[i]] = looks[i] if kind == RoomMoves.Kind.LIGHT else RoomMoves.stands_as(looks[i])
	var mover := RoomMover.new(kind, there, _looks_of(first), rng)
	for cell in there:
		_movers[cell] = mover

## Whether nothing lies over the glass of the room at `first`: no landing, no rail of a tall window, and on the ground floor
## no shade of the landing right over it, which the front lays on the glass and a moving picture would take off again.
func _stands_free(first: Vector2i) -> bool:
	return _room_at(first).all(func(cell: Vector2i) -> bool:
		return not _tall.has(cell) and _windows[cell] != Place.BEHIND_A_LANDING and not _is_under_a_landing(cell))

func _is_under_a_landing(cell: Vector2i) -> bool:
	return cell.y == 0 and _windows.get(cell + Vector2i(0, 1), Place.OPEN) == Place.BEHIND_A_LANDING

## Whether no window round the room at `first` has a room of `kind` in which that moves, in this house or the next one.
func _is_alone_in(first: Vector2i, kind: RoomMoves.Kind) -> bool:
	for cell in _room_at(first):
		if cell.x == 0 and _to_the_west.get(cell.y, -1) == kind:
			return false
		for beside in _round(cell):
			if _movers.has(beside) and _movers[beside].kind() == kind:
				return false
	return true

## Whether `room` may stand in the place of the one at `first`: nowhere else on its floor, nor over or under the same.
func _may_become(first: Vector2i, room: WindowRooms.Room) -> bool:
	var there := _room_at(first)
	for i in there.size():
		var dark := room.looks()[i].dark()
		if _windows[there[i]] != Place.OPEN and not CityKit.stands_behind_an_escape(dark):
			return false
		for cell in _looks:
			if (cell.y == first.y or cell in _round(there[i])) and cell not in there and _looks[cell].dark() == dark:
				return false
	return true

static func _round(cell: Vector2i) -> Array[Vector2i]:
	return [cell + Vector2i.LEFT, cell + Vector2i.RIGHT, cell + Vector2i.UP, cell + Vector2i.DOWN]

## The windows of the room whose first is at `first`, from the west.
func _room_at(first: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = [first]
	while _lights_with.get(cells[-1] + Vector2i.RIGHT, Vector2i(-1, -1)) == first:
		cells.append(cells[-1] + Vector2i.RIGHT)
	return cells

func _looks_of(first: Vector2i) -> Array[WindowRooms.Look]:
	var looks: Array[WindowRooms.Look] = []
	for cell in _room_at(first):
		looks.append(_looks[cell])
	return looks
