extends RefCounted
## `WindowDeal`: what the windows of a house show beside each other, over each other and as a light goes, on houses of
## every size it deals. The rooms (`WindowRooms`), the machines' shares (`CoolingMachines`) and what may stand where
## (`CityKit`) are data and read as they are.

const HOUSES := 400

func run(t: TestRunner) -> void:
	_test_every_window_shows_what_may_stand_there(t)
	_test_a_room_with_two_windows_has_both(t)
	_test_kitchens_and_bathrooms_stand_over_each_other_the_most(t)
	_test_tall_windows_stand_in_pairs_on_one_floor(t)
	_test_one_house_has_one_cage(t)
	_test_the_same_rolls_deal_the_same_house(t)
	_test_what_moves_stands_free_and_never_two_of_a_kind(t)
	_test_what_a_floor_cannot_take_moves_on_another(t)
	_test_the_rooms_are_the_same_where_something_moves(t)

## A house of `bays` by `floors` with all its windows but every seventh, as doors and shops take some, dealt by
## `seed_value`. Every fifth house has a landing before its first two bays and every fifth an alley.
func _windows_of(bays: int, floors: int, seed_value: int) -> Dictionary[Vector2i, WindowDeal.Place]:
	var windows: Dictionary[Vector2i, WindowDeal.Place] = {}
	for level in floors:
		for bay in bays:
			if level == 0 and posmod(bay + seed_value, 7) == 0:
				continue
			var there := WindowDeal.Place.OPEN
			if seed_value % 5 == 0 and bay < 2 and level > 0:
				there = WindowDeal.Place.BEHIND_A_LANDING
			elif seed_value % 5 == 1:
				there = WindowDeal.Place.PLAIN
			windows[Vector2i(bay, level)] = there
	return windows

func _dealt(bays: int, floors: int, seed_value: int, windows: Dictionary[Vector2i, WindowDeal.Place]) -> WindowDeal:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return WindowDeal.new(bays, floors, windows, rng)

static func _bays_of(house: int) -> int:
	return 1 + house % 12

static func _floors_of(house: int) -> int:
	return 1 + house / 12 % 3

## Each window's kind of room by its dark look; a tall one's is not told.
func _kinds() -> Dictionary[CityKit.WindowLook, WindowRooms.Kind]:
	var kinds: Dictionary[CityKit.WindowLook, WindowRooms.Kind] = {}
	for kind: WindowRooms.Kind in WindowRooms.Kind.values():
		for mirrored: bool in [false, true]:
			for room in WindowRooms.rooms(kind, mirrored):
				for look in room.looks():
					kinds[look.dark()] = kind
	return kinds

## No two windows beside each other are alike, nor two over each other but the machines, and no room is seen twice on
## one floor; over an alley and behind a landing stands nothing that hangs out before the window, but a machine over an alley.
func _test_every_window_shows_what_may_stand_there(t: TestRunner) -> void:
	var wrong: Array[String] = []
	var shown := {}
	var kinds := _kinds()
	for house in HOUSES:
		var on_a_floor := {}
		var windows := _windows_of(_bays_of(house), _floors_of(house), house)
		var deal := _dealt(_bays_of(house), _floors_of(house), house, windows)
		for cell in windows:
			var look := deal.look_at(cell, false)
			shown[look] = true
			shown[deal.look_at(cell, true)] = true
			var room_again: bool = on_a_floor.has([look, cell.y]) \
					and kinds.get(look, WindowRooms.Kind.BEDROOM) not in [WindowRooms.Kind.COVERED, WindowRooms.Kind.COOLED]
			on_a_floor[[look, cell.y]] = true
			if room_again:
				wrong.append("house %d: %s is on floor %d twice" % [house, CityKit.WindowLook.find_key(look), cell.y])
			for beside: Vector2i in [cell + Vector2i.LEFT, cell + Vector2i.UP]:
				var machines := beside.x == cell.x and CityKit.has_a_machine(look)
				if windows.has(beside) and deal.look_at(beside, false) == look and not machines:
					wrong.append("house %d: %s is like %s" % [house, cell, beside])
			if windows[cell] != WindowDeal.Place.OPEN and not CityKit.stands_behind_an_escape(look) \
					and not (windows[cell] == WindowDeal.Place.PLAIN and CityKit.has_a_machine(look)):
				wrong.append("house %d: %s at %s" % [house, CityKit.WindowLook.find_key(look), cell])
	t.check(wrong.is_empty(), "every window shows what may stand there (%d faults, first %s)" % [wrong.size(), wrong.slice(0, 3)])
	var never: Array[String] = []
	for kind: WindowRooms.Kind in WindowRooms.Kind.values():
		for room in WindowRooms.rooms(kind, false) + WindowRooms.rooms(kind, true) + WindowRooms.tall_rooms():
			for look in room.looks():
				if not shown.has(look.lit()) or not shown.has(look.dark()):
					never.append(CityKit.WindowLook.find_key(look.dark()) as String)
	t.check(never.is_empty(), "every room there is is behind some window (%s)" % [never])

## A room two bays wide shows its two windows beside each other in its own order, and one light is behind both; every
## other window has a light of its own.
func _test_a_room_with_two_windows_has_both(t: TestRunner) -> void:
	var east_of := {}
	for kind: WindowRooms.Kind in WindowRooms.Kind.values():
		for mirrored: bool in [false, true]:
			for room in WindowRooms.rooms(kind, mirrored) + WindowRooms.tall_rooms():
				if room.looks().size() == 2:
					east_of[room.looks()[0].dark()] = room.looks()[1].dark()
	var wrong: Array[String] = []
	var pairs := 0
	for house in HOUSES:
		var windows := _windows_of(_bays_of(house), _floors_of(house), house)
		var deal := _dealt(_bays_of(house), _floors_of(house), house, windows)
		for cell in windows:
			var look := deal.look_at(cell, false)
			var east := cell + Vector2i.RIGHT
			var west := cell + Vector2i.LEFT
			var due := cell
			if east_of.has(look):
				pairs += 1
				if not windows.has(east) or deal.look_at(east, false) != east_of[look]:
					wrong.append("house %d: %s has half a room" % [house, cell])
			elif look in east_of.values():
				due = west
				if not windows.has(west) or east_of.get(deal.look_at(west, false)) != look:
					wrong.append("house %d: %s has the other half" % [house, cell])
			if deal.lights_with(cell) != due:
				wrong.append("house %d: %s lights with %s" % [house, cell, deal.lights_with(cell)])
	t.check(pairs > HOUSES / 4, "rooms with two windows are dealt (%d)" % pairs)
	t.check(wrong.is_empty(), "and each has both, with one light (%d faults, first %s)" % [wrong.size(), wrong.slice(0, 3)])

## "Actually kitchen and bathrooms would be stronger since they need water access which is defining the line. Bedrooms
## and living rooms and offices would be weaker" (inbox #2619 in merry-alpaca): over most kitchens is a kitchen, and
## over a living room or a bedroom less often one of its kind, though it happens.
func _test_kitchens_and_bathrooms_stand_over_each_other_the_most(t: TestRunner) -> void:
	var kinds := _kinds()
	var met: Dictionary[WindowRooms.Kind, int] = {}
	var same: Dictionary[WindowRooms.Kind, int] = {}
	for house in HOUSES * 2:
		var windows: Dictionary[Vector2i, WindowDeal.Place] = {}
		for i in 18:
			windows[Vector2i(i % 6, i / 6)] = WindowDeal.Place.OPEN
		var deal := _dealt(6, 3, house, windows)
		for cell in windows:
			var under := cell + Vector2i.UP
			if cell.y == 0 or deal.is_tall(cell) or deal.is_tall(under):
				continue
			var below := kinds[deal.look_at(under, false)]
			met[below] = met.get(below, 0) + 1
			same[below] = same.get(below, 0) + int(kinds[deal.look_at(cell, false)] == below)
	var share := {}
	for kind in met:
		share[kind] = float(same[kind]) / met[kind]
	var said := "%s" % [share]
	for wet: WindowRooms.Kind in [WindowRooms.Kind.KITCHEN, WindowRooms.Kind.BATHROOM]:
		t.check(share[wet] > 0.5, "over most of the kitchens and bathrooms is another (%s)" % said)
		t.check(share[wet] > share[WindowRooms.Kind.LIVING_ROOM] and share[wet] > share[WindowRooms.Kind.BEDROOM],
				"more often than over living rooms and bedrooms (%s)" % said)
	for dry: WindowRooms.Kind in [WindowRooms.Kind.LIVING_ROOM, WindowRooms.Kind.BEDROOM]:
		t.check(share[dry] > 0.15, "over some of those is another too (%s)" % said)

## Tall windows are on one floor of a house, over the ground, and beside each other two by two.
func _test_tall_windows_stand_in_pairs_on_one_floor(t: TestRunner) -> void:
	var houses := 0
	var wrong: Array[String] = []
	for house in HOUSES:
		var windows := _windows_of(_bays_of(house), _floors_of(house), house)
		var deal := _dealt(_bays_of(house), _floors_of(house), house, windows)
		var tall: Array[Vector2i] = []
		for cell in windows:
			if deal.is_tall(cell):
				tall.append(cell)
		houses += int(not tall.is_empty())
		if tall.any(func(cell: Vector2i) -> bool: return cell.y != tall[0].y or cell.y == 0 \
				or windows[cell] != WindowDeal.Place.OPEN or not tall.has(deal.lights_with(cell))) or tall.size() % 2 == 1:
			wrong.append("house %d: %s" % [house, tall])
	t.check(houses > 0 and houses < HOUSES / 2, "some houses have tall windows (%d)" % houses)
	t.check(wrong.is_empty(), "on one floor, two by two (%s)" % [wrong.slice(0, 3)])

func _test_one_house_has_one_cage(t: TestRunner) -> void:
	var cages := {}
	for house in HOUSES:
		var cage := _dealt(4, 1, house, _windows_of(4, 1, house)).cage()
		cages[cage] = cages.get(cage, 0) + 1
	t.check(cages.size() == CityKit.Cage.size(), "every cage is some house's (%s)" % [cages])

func _test_the_same_rolls_deal_the_same_house(t: TestRunner) -> void:
	var windows := _windows_of(9, 3, 4)
	var one := _dealt(9, 3, 4, windows)
	var again := _dealt(9, 3, 4, windows)
	t.check(windows.keys().all(func(cell: Vector2i) -> bool:
			return one.look_at(cell, false) == again.look_at(cell, false) and one.is_tall(cell) == again.is_tall(cell)),
			"the same rolls deal the same windows")

## A house with its rooms moving, dealt by the same rolls as `_dealt()`, `to_the_west` being what moves in the house beside it.
func _dealt_moving(bays: int, floors: int, seed_value: int, windows: Dictionary[Vector2i, WindowDeal.Place],
		to_the_west: Dictionary[int, RoomMoves.Kind] = {}) -> WindowDeal:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return WindowDeal.new(bays, floors, windows, rng, true, to_the_west)

## Nothing moves behind a landing, in the ground floor's window under one or in a tall window, and two of a kind are never beside or over each other, across the wall to the
## next house too: each house here stands on the east of the one before it.
func _test_what_moves_stands_free_and_never_two_of_a_kind(t: TestRunner) -> void:
	var seen: Dictionary[RoomMoves.Kind, bool] = {}
	var behind_bars := 0
	var in_the_way := 0
	var under_a_landing := 0
	var together := 0
	var alone := 0
	var to_the_west: Dictionary[int, RoomMoves.Kind] = {}
	for house in HOUSES:
		var bays := 2 + house % 9
		var floors := 2 + house % 3
		var windows := _windows_of(bays, floors, house)
		var deal := _dealt_moving(bays, floors, house, windows, to_the_west)
		for cell in deal.moving_windows():
			var mover := deal.mover_at(cell)
			seen[mover.kind()] = true
			behind_bars += int(cell.y == 0)
			if windows[cell] == WindowDeal.Place.BEHIND_A_LANDING or deal.is_tall(cell):
				in_the_way += 1
			if cell.y == 0 and windows.get(cell + Vector2i(0, 1), WindowDeal.Place.OPEN) == WindowDeal.Place.BEHIND_A_LANDING:
				under_a_landing += 1
			if deal.mover_at(deal.lights_with(cell)) != mover:
				alone += 1
			if mover.kind() == RoomMoves.Kind.LIGHT:
				continue
			for beside: Vector2i in [cell + Vector2i.RIGHT, cell + Vector2i.UP]:
				var other := deal.mover_at(beside)
				together += int(other != null and other != mover and other.kind() == mover.kind())
			together += int(cell.x == 0 and to_the_west.get(cell.y, -1) == mover.kind())
		to_the_west = deal.moving_in_bay(bays - 1)
	t.check(seen.size() == RoomMoves.Kind.size(), "every kind moves somewhere (%d)" % seen.size())
	t.check(behind_bars > 0, "something moves behind a ground floor's bars too (%d windows)" % behind_bars)
	t.check(in_the_way == 0, "nothing moves behind a landing or a tall window (%d do)" % in_the_way)
	t.check(under_a_landing == 0, "nor in a ground floor's window under a landing, whose shade lies on it (%d do)" % under_a_landing)
	t.check(together == 0, "no two of a kind are beside or over each other (%d are)" % together)
	t.check(alone == 0, "both windows of a room move together (%d do not)" % alone)

## A floor that can take nothing passes its rooms that move to the floors that can, the ones under it too: a house whose top
## floor is behind a landing has more of them than a house of the two floors below it has of its own.
func _test_what_a_floor_cannot_take_moves_on_another(t: TestRunner) -> void:
	var with_the_top := 0
	var without_it := 0
	for house in HOUSES:
		var below: Dictionary[Vector2i, WindowDeal.Place] = {}
		for level in 2:
			for bay in 8:
				below[Vector2i(bay, level)] = WindowDeal.Place.OPEN
		var landed := below.duplicate()
		for bay in 8:
			landed[Vector2i(bay, 2)] = WindowDeal.Place.BEHIND_A_LANDING
		without_it = maxi(without_it, _rooms_that_loop(_dealt_moving(8, 2, house, below)))
		with_the_top = maxi(with_the_top, _rooms_that_loop(_dealt_moving(8, 3, house, landed)))
	t.check(with_the_top > without_it,
			"what the top floor cannot take moves under it (%d rooms at the most, %d with no top floor)" % [with_the_top, without_it])

## How many rooms of the house have something that loops in them.
func _rooms_that_loop(deal: WindowDeal) -> int:
	return deal.moving_windows().filter(func(cell: Vector2i) -> bool:
		return deal.lights_with(cell) == cell and deal.mover_at(cell).kind() != RoomMoves.Kind.LIGHT).size()

## Where something moves a room may be seen from another of its windows, or stand as that needs, but it is of the same kind and the
## same way round, and every other window is what it is with nothing moving.
func _test_the_rooms_are_the_same_where_something_moves(t: TestRunner) -> void:
	var others := 0
	var of_another_kind := 0
	for house in HOUSES:
		var windows := _windows_of(6, 3, house)
		var still := _dealt(6, 3, house, windows)
		var moving := _dealt_moving(6, 3, house, windows)
		for cell in windows:
			var there := moving.look_at(cell, true)
			if moving.mover_at(cell) == null:
				others += int(there != still.look_at(cell, true) or moving.look_at(cell, false) != still.look_at(cell, false))
			elif there not in _of_the_kind_of(still, cell):
				of_another_kind += 1
	t.check(others == 0, "a room where nothing moves is as it is with nothing moving (%d are not)" % others)
	t.check(of_another_kind == 0, "and one where something does is of the same kind (%d are not)" % of_another_kind)

## The lit windows that may be at `cell` when something moves there: those of any room of that kind and way round.
func _of_the_kind_of(deal: WindowDeal, cell: Vector2i) -> Array[CityKit.WindowLook]:
	var first := deal.lights_with(cell)
	var looks: Array[WindowRooms.Look] = []
	for at: Vector2i in [first, first + Vector2i.RIGHT]:
		if at == first or deal.lights_with(at) == first:
			looks.append(WindowRooms.Look.new(deal.look_at(at, true), deal.look_at(at, false)))
	var may: Array[CityKit.WindowLook] = []
	for room in WindowRooms.of_the_kind_of(looks):
		for look in room.looks():
			may.append_array([look.lit(), RoomMoves.stands_as(look).lit()])
	return may
