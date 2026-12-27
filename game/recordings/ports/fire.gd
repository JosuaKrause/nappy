extends RefCounted
## The middle of what burns on a house front (`BuildingFire.middle()`), over fronts put together by hand: each kind of
## opening alone (a window of every loop, the door, a shop, a portico, each entrance of stone), a front where nothing
## burns, and fronts with all of them drawn at random. One front a line, its parts in the order `FrontParts` names them:
## the windows with their places, the tall ones, those a fire leaves out, those in stone, the door, the shops, the
## portico, the entrance of stone, and the middle.

const Bits := preload("res://game/recordings/ports/bits.gd")
const FRONTS := 60
const BAY := 64.0
const WALL_ROWS := 12
const ROOF_ROWS := 4
const ENTRANCES: Array[CityKit.Entrance] = [
	CityKit.Entrance.WITH_A_VASE, CityKit.Entrance.FRAMING_THE_WINDOW, CityKit.Entrance.UNDER_A_FACE,
]


## What a front has, filled in as it is put together.
class Front extends RefCounted:
	var windows: Dictionary[Vector2i, Vector2] = {}
	var tall: Array[Vector2i] = []
	var left_out: Array[Vector2i] = []
	var in_stone: Array[Vector2i] = []
	var entrance := Vector2.INF
	var shops: Array[Vector2] = []
	var portico := Vector2.INF
	var stone_entrance := Vector2.INF
	var which := CityKit.Entrance.WITH_A_VASE


var _random := RandomNumberGenerator.new()


func record() -> PackedStringArray:
	_random.seed = 4242
	var lines := PackedStringArray()
	lines.append(_line(Front.new()))
	for front in _alone():
		lines.append(_line(front))
	for i in FRONTS:
		lines.append(_line(_drawn()))
	return lines


## A front with one opening, for each kind there is: whose middle is that opening's own.
func _alone() -> Array[Front]:
	var fronts: Array[Front] = []
	for level in 2:
		for tall in 2:
			for stone in 2:
				for left_out in 2:
					var front := Front.new()
					var cell := Vector2i(1, level)
					front.windows[cell] = _at(1, level)
					if tall == 1:
						front.tall.append(cell)
					if stone == 1:
						front.in_stone.append(cell)
					if left_out == 1:
						front.left_out.append(cell)
					fronts.append(front)
	var door := Front.new()
	door.entrance = _at(1, 0)
	var shop := Front.new()
	shop.shops.append(_at(1, 0))
	var porch := Front.new()
	porch.portico = _at(1, 0)
	fronts.append_array([door, shop, porch])
	for which: CityKit.Entrance in ENTRANCES:
		var stone_way := Front.new()
		stone_way.which = which
		stone_way.stone_entrance = _at(1, 0)
		fronts.append(stone_way)
	return fronts


## A place on the front, off the whole pixel as a house's own are.
func _at(bay: int, level: int) -> Vector2:
	return Vector2(bay * BAY + _random.randf_range(-24.0, 24.0), -level * CityKit.FLOOR
			- _random.randf_range(0.0, 1.0))


func _drawn() -> Front:
	var front := Front.new()
	var bays := _random.randi_range(1, 9)
	var floors := _random.randi_range(1, 4)
	for level in floors:
		for bay in bays:
			if _random.randi() % 4 == 0:
				continue
			var cell := Vector2i(bay, level)
			front.windows[cell] = _at(bay, level)
			if level > 0 and _random.randi() % 4 == 0:
				front.tall.append(cell)
			if _random.randi() % 5 == 0:
				front.in_stone.append(cell)
			if _random.randi() % 4 == 0:
				front.left_out.append(cell)
	if _random.randi() % 2 == 0:
		front.entrance = _at(_random.randi_range(-1, bays), 0)
	for i in _random.randi_range(0, 2):
		front.shops.append(_at(_random.randi_range(-1, bays), 0))
	if _random.randi() % 4 == 0:
		front.portico = _at(_random.randi_range(-1, bays), 0)
	if _random.randi() % 4 == 0:
		front.which = ENTRANCES[_random.randi() % ENTRANCES.size()]
		front.stone_entrance = _at(_random.randi_range(-1, bays), 0)
	return front


func _line(front: Front) -> String:
	var open: Array[Vector2i] = [Vector2i(0, 20)]
	var facade := BuildingFacade.new(Vector2(640.0, 960.0), WALL_ROWS, ROOF_ROWS, open).ending_at(640.0) \
			.with_windows(front.windows, front.tall, front.left_out).with_windows_in_stone(front.in_stone) \
			.with_shops(front.shops)
	if front.entrance != Vector2.INF:
		facade.with_an_entrance(front.entrance)
	if front.portico != Vector2.INF:
		facade.with_a_portico(front.portico)
	if front.stone_entrance != Vector2.INF:
		facade.with_a_stone_entrance(front.which, front.stone_entrance)
	var windows: Array[String] = []
	for cell in front.windows:
		windows.append("%d:%d:%s" % [cell.x, cell.y, Bits.place(front.windows[cell])])
	var shops: Array[String] = []
	for at in front.shops:
		shops.append(Bits.place(at))
	var stone := "-"
	if front.stone_entrance != Vector2.INF:
		stone = "%d:%s" % [ENTRANCES.find(front.which), Bits.place(front.stone_entrance)]
	return "fire %s %s %s %s %s %s %s %s %s" % [_list(windows), _cells(front.tall), _cells(front.left_out),
			_cells(front.in_stone), _place(front.entrance), _list(shops), _place(front.portico), stone,
			Bits.of(BuildingFire.new(facade).middle())]


static func _list(words: Array[String]) -> String:
	return "-" if words.is_empty() else ",".join(words)


static func _cells(cells: Array[Vector2i]) -> String:
	var words: Array[String] = []
	for cell in cells:
		words.append("%d:%d" % [cell.x, cell.y])
	return _list(words)


static func _place(at: Vector2) -> String:
	return "-" if at == Vector2.INF else Bits.place(at)
