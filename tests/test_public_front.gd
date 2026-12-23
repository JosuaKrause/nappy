extends RefCounted
## What of stone `PublicFront` puts on a public building, for the look and the roll it is handed: the rules about what
## stands beside what hold for every roll, on every size a building has. Where `HouseFront` lays the parts is
## `tests/test_house_front.gd`'s, and what each picture is like `tests/test_city_kit.gd`'s. The grid and the kit's parts
## are values and built as they are.

const BAY := CityKit.BAY
const FLOOR := CityKit.FLOOR
## So many that every share of a roll comes up on every size.
const ROLLS := 120

func run(t: TestRunner) -> void:
	_test_no_two_are_alike_while_another_is_left(t)
	_test_a_look_stands_only_where_it_fits(t)
	_test_the_same_roll_is_the_same_front(t)
	_test_stone_is_on_the_lowest_floors_of_a_taller_building(t)
	_test_every_window_beside_stone_has_its_room(t)
	_test_horns_stand_over_a_window_and_never_over_the_way_in(t)
	_test_no_wall_over_a_way_in_is_bare(t)
	_test_the_eagles_look_outward(t)
	_test_the_notched_edge_closes_round_the_roof(t)
	_test_a_bay_at_an_alley_has_no_stone(t)

static func _open(bays: int, shut := -1) -> Array[bool]:
	var open: Array[bool] = []
	for bay in bays:
		open.append(bay != shut)
	return open

static func _front(look: PublicFront.Look, roll: int, bays: int, floors: int, shut := -1) -> PublicFront:
	return PublicFront.new(look, roll, FrontGrid.new(), bays * BAY, floors, (bays - 2) / 2, _open(bays, shut))

## Every front with an entrance, on each size one has.
static func _with_an_entrance() -> Array[Array]:
	var found: Array[Array] = []
	for look: PublicFront.Look in [PublicFront.Look.VASE, PublicFront.Look.FRAMED, PublicFront.Look.FACE]:
		for bays: int in [2, 3, 5, 7]:
			for floors: int in [2, 3]:
				for roll in ROLLS:
					found.append([_front(look, roll, bays, floors), bays, floors])
	return found

static func _name(laid: HouseFront.Laid) -> String:
	return String(laid.part().picture()).get_file()

## What of `look` whoever stands before the building sees, the relief over its portico or its entrance.
static func _over_the_way_in(look: PublicFront.Look) -> String:
	var front := _front(look, 0, 5, 3)
	if front.has_an_entrance():
		return String(front.way_in(false).picture()).get_file()
	return _name(front.in_the_wall(false).filter(func(laid: HouseFront.Laid) -> bool:
		return _name(laid).begins_with("over_portico"))[0] as HouseFront.Laid)

func _test_no_two_are_alike_while_another_is_left(t: TestRunner) -> void:
	var looks: Array = PublicFront.Look.values()
	for seed_value in 60:
		var lots: Array[Rect2i] = []
		var choices: Array[Array] = []
		for i in looks.size():
			lots.append(Rect2i(i * 10, 0, 10, 6))
			choices.append(looks if i != 3 else [])
		var dealt := PublicFront.dealt(lots, choices, seed_value)
		_same(t, dealt[3], -1, "a building that is no public one gets no look")
		var worn: Array[String] = []
		for look in dealt:
			if look >= 0:
				worn.append(_over_the_way_in(look as PublicFront.Look))
		for i in 6:
			t.check(worn.find(worn[i]) == i, "six buildings have six carvings and entrances over their ways in (%s)" % [worn])
		for i in worn.size() - 1:
			t.check(worn[i] != worn[i + 1], "no two alike touch (%s)" % [worn])

func _test_a_look_stands_only_where_it_fits(t: TestRunner) -> void:
	for look: PublicFront.Look in [PublicFront.Look.VASE, PublicFront.Look.FRAMED, PublicFront.Look.FACE]:
		t.check(not PublicFront.fits(look, 5, 1, true), "an entrance needs the window over it")
		t.check(PublicFront.fits(look, 5, 2, false), "and two floors are enough")
	t.check(not PublicFront.fits(PublicFront.Look.EAGLE, 5, 3, false), "the notched edge goes round an even roof only")
	t.check(PublicFront.fits(PublicFront.Look.PORTICO_LION, 2, 1, false), "the portico stands on every public building")

func _test_the_same_roll_is_the_same_front(t: TestRunner) -> void:
	for look: PublicFront.Look in PublicFront.Look.values():
		var one := _front(look, 7, 5, 3)
		var other := _front(look, 7, 5, 3)
		_same(t, one.in_the_wall(false).map(_name), other.in_the_wall(false).map(_name), "the same is carved in the wall")
		_same(t, one.stone_floors(), other.stone_floors(), "on as much stone")

func _test_stone_is_on_the_lowest_floors_of_a_taller_building(t: TestRunner) -> void:
	for look: PublicFront.Look in [PublicFront.Look.PORTICO_OX, PublicFront.Look.OX, PublicFront.Look.EAGLE, PublicFront.Look.LION]:
		_same(t, _front(look, 3, 5, 3).stone_floors(), 0, "a front with a portico is brick from the ground")
	var one := 0
	var two := 0
	for made in _with_an_entrance():
		var stone := (made[0] as PublicFront).stone_floors()
		one += 1 if stone == 1 else 0
		two += 1 if stone == 2 else 0
		t.check(stone < 2 or int(made[2]) > 2, "two floors of stone only where there are three")
	t.check(two > 0 and one > 2 * two, "stone on the ground floor alone is the rule, on two the rare one (%d, %d)" % [one, two])

## No window with stone round it beside a corner's stones, none that needs its wall under the horns or in a surround, and
## the balustrade only under windows that leave it its room.
func _test_every_window_beside_stone_has_its_room(t: TestRunner) -> void:
	for made in _with_an_entrance():
		var front: PublicFront = made[0]
		var bays: int = made[1]
		for bay in bays:
			for level: int in made[2]:
				var cell := Vector2i(bay, level)
				var round_it := front.surround_at(cell)
				if front.is_beside_corner_stones(cell):
					t.check(front.keeps_to_its_opening(cell), "a window beside a corner is a plain one")
					t.check(round_it == null or CityKit.stands_beside_corner_stones(round_it),
							"no surround stands beside a corner's stones")
				if round_it != null:
					t.check(front.keeps_to_its_opening(cell) and front.leaves_a_window_at(cell), "a surround has a plain window")
				if front.stone_floors() == level and front.stone_floors() > 0 and front.leaves_a_window_at(cell) \
						and front.line_over_the_stone() == CityKit.StoneStrip.BALUSTRADE:
					t.check(front.keeps_to_its_opening(cell), "no tall window stands on a balustrade")

func _test_horns_stand_over_a_window_and_never_over_the_way_in(t: TestRunner) -> void:
	var seen := {}
	for made in _with_an_entrance():
		var front: PublicFront = made[0]
		var first := (int(made[1]) - 2) / 2
		for laid in front.in_the_wall(false):
			var name := _name(laid)
			seen[name] = true
			if not name.begins_with("relief_horns"):
				continue
			var bay := floori(laid.at().x / BAY)
			var level := floori(-laid.at().y / FLOOR)
			t.check(bay != first and bay != first + 1, "no horns over the way in")
			var under := Vector2i(bay, level if name.ends_with("small") else level - 1)
			t.check(front.leaves_a_window_at(under), "horns stand over a window")
			if name.ends_with("small"):
				t.check(front.surround_at(under) == null and level >= front.stone_floors(),
						"small ones over a plain window, clear of the stone's upper line")
	for name: String in ["relief_horns", "relief_horns_small", "relief_roundel", "relief_roundel_small"]:
		t.check(seen.has(name), "%s stands on some front" % name)

func _test_no_wall_over_a_way_in_is_bare(t: TestRunner) -> void:
	for look: PublicFront.Look in PublicFront.Look.values():
		for burnt: bool in [false, true]:
			var front := _front(look, 5, 5, 2)
			var window_there := front.leaves_a_window_at(Vector2i(1, 1))
			var relief_there := front.in_the_wall(burnt).any(func(laid: HouseFront.Laid) -> bool:
				return _name(laid).begins_with("over_portico"))
			t.check(window_there != relief_there, "a window or a relief stands over the way in of look %d" % look)

func _test_the_eagles_look_outward(t: TestRunner) -> void:
	for bays: int in [3, 5, 7, 10]:
		for laid in _front(PublicFront.Look.EAGLE, 1, bays, 3).on_the_ledge(false):
			_same(t, _name(laid), "gargoyle_east" if laid.at().x > bays * BAY * 0.5 else "gargoyle_west",
					"an eagle at %d of %d looks outward" % [laid.at().x, bays * BAY])

## The edge has no gap and nothing past the roof: its two sides reach from the wall's head to the corners, and the back
## from corner to corner, on a roof that is no whole number of tiles deep or wide too.
func _test_the_notched_edge_closes_round_the_roof(t: TestRunner) -> void:
	for width: float in [320.0, 330.0]:
		for end: float in [-300.0, -312.0]:
			var front := PublicFront.new(PublicFront.Look.EAGLE, 1, FrontGrid.new(), width, 2, 1, _open(5))
			var sides := {0.0: 0.0, width - 32.0: 0.0}
			var back := 0.0
			for laid in front.round_the_roof(-128.0, end, false):
				var piece := laid.piece(Vector2(AtlasTable.baked().native_size(laid.part().picture())))
				var name := _name(laid)
				if name.begins_with("notched_side"):
					sides[laid.at().x] += piece.size.y
				else:
					back += piece.size.x
					_same(t, laid.at().y, end, "%s is on the roof's last row" % name)
			for side: float in sides:
				t.close_to(sides[side], -128.0 - end - 24.0, "a side goes up to its corner", 0.01)
			t.close_to(back, width, "and the back from corner to corner", 0.01)

func _test_a_bay_at_an_alley_has_no_stone(t: TestRunner) -> void:
	for roll in ROLLS:
		var front := _front(PublicFront.Look.VASE, roll, 5, 3, 4)
		for stretch in front.stone_stretches():
			t.check(stretch.y <= 4.0 * BAY, "the stone ends where the alley begins")
		t.check(not front.has_corner_stones(), "and has no corner there")
		for laid in front.in_the_wall(false):
			t.check(laid.at().x <= 4.0 * BAY, "and nothing is carved over the alley")

static func _same(t: TestRunner, found: Variant, wanted: Variant, message: String) -> void:
	t.check(found == wanted, "%s (%s, not %s)" % [message, found, wanted])
