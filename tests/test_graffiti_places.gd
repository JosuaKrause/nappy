extends RefCounted
## `GraffitiPlaces`, the run's list of the places the resistance's tags go: which candidates it
## keeps, the order they go up in, and the look each wears. Every case hands it a made grid of
## front tiles, plain values, and a generator seeded here, so the list is exact and no city is
## built: which cells are candidates is the poster walls' own suite's (`tests/test_posters.gd`).
## The list is read back the way its readers read it, by asking each cell handed in for its
## position (`index_of()`).

## Her door, the middle of the made grids.
const HOME := Vector2i(60, 60)

func run(t: TestRunner) -> void:
	_test_the_places_are_far_apart_and_the_order_handed_in_moves_nothing(t)
	_test_each_task_takes_the_nearest_free_place_first(t)
	_test_twelve_in_a_row_wear_twelve_looks(t)
	_test_a_short_grid_gives_a_short_list(t)

# ----------------------------------------------------------------- the rig ---

## Front tiles every `every` tiles over a square `size` tiles across with its corner at the
## origin, west to east and north to south.
static func _grid(size: int, every: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(0, size, every):
		for x in range(0, size, every):
			cells.append(Vector2i(x, y))
	return cells

## A generator seeded `value`, as the run's `graffiti` stream is a seeded one.
static func _rng(value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = value
	return rng

## The list `places` holds, read back from the cells it was handed: each place's tile, by position.
static func _list(places: GraffitiPlaces, cells: Array[Vector2i]) -> Array[Vector2i]:
	var list: Array[Vector2i] = []
	list.resize(places.size())
	for tile in cells:
		var i := places.index_of(tile)
		if i >= 0:
			list[i] = tile
	return list

## Steps across plus down from her door to `tile`.
static func _steps(tile: Vector2i) -> int:
	return absi(tile.x - HOME.x) + absi(tile.y - HOME.y)

# ----------------------------------------------------------------- the list ---

## **No two places stand under `SPACING` tiles apart**, the larger of across and down, though the
## grid's cells are far closer; and the same cells handed in another order give the same list,
## since the list sorts them before the run's stream shuffles them.
func _test_the_places_are_far_apart_and_the_order_handed_in_moves_nothing(t: TestRunner) -> void:
	var cells := _grid(120, 3)
	var places := GraffitiPlaces.of(cells, HOME, _rng(7))
	var list := _list(places, cells)
	var close: Array[String] = []
	for i in list.size():
		for j in i:
			var apart := (list[i] - list[j]).abs()
			if maxi(apart.x, apart.y) < GraffitiPlaces.SPACING:
				close.append("%s %s" % [list[i], list[j]])
	t.check(list.size() == Tuning.GRAFFITI_AFTER_TASKS[-1] and close.is_empty(),
			"the list is full (%d) and no two of its places are under %d tiles apart (%s)"
			% [list.size(), GraffitiPlaces.SPACING, ", ".join(close.slice(0, 3))])
	var mixed: Array[Vector2i] = cells.duplicate()
	mixed.reverse()
	var again := _list(GraffitiPlaces.of(mixed, HOME, _rng(7)), cells)
	t.check(again == list, "the same cells in another order give the same list")
	var other := _list(GraffitiPlaces.of(cells, HOME, _rng(8)), cells)
	t.check(other != list, "and another stream gives another list")

## **The first task's places are the nearest her door, and every later task takes the nearest still
## free first**: positions 0 to 3 are the four nearest, and each of positions 4, 8, ... 28 is the
## nearest of the places not yet on the list; the places between come from the shuffle, so they are
## not in the order of distance.
func _test_each_task_takes_the_nearest_free_place_first(t: TestRunner) -> void:
	var cells := _grid(120, 3)
	var list := _list(GraffitiPlaces.of(cells, HOME, _rng(11)), cells)
	var by_distance: Array[Vector2i] = list.duplicate()
	by_distance.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _steps(a) < _steps(b))
	var step := Tuning.GRAFFITI_AFTER_TASKS[1]
	var first: Array[int] = []
	var nearest: Array[int] = []
	for i in step:
		first.append(_steps(list[i]))
		nearest.append(_steps(by_distance[i]))
	first.sort()
	t.check(first == nearest, "the first task's places are the nearest her door (%s, %s)"
			% [first, nearest])
	var wrong: Array[int] = []
	for at in range(step, list.size(), step):
		for later in range(at + 1, list.size()):
			if _steps(list[later]) < _steps(list[at]):
				wrong.append(at)
				break
	t.check(wrong.is_empty(), "each task's first place is the nearest still free (wrong at %s)"
			% [wrong])
	var out_of_order := 0
	for i in range(step + 1, list.size()):
		if i % step != 0 and _steps(list[i]) < _steps(list[i - 1]):
			out_of_order += 1
	t.check(out_of_order > 0, "the rest of each task's places are not in the order of distance (%d)"
			% out_of_order)

## **Twelve places in a row wear twelve looks**: no sign and color pair repeats inside any twelve
## neighbors on the list, neighbors share neither sign nor pair, and every sign is shifted a whole
## number of pixels, at most `MOST_SHIFT` along the wall.
func _test_twelve_in_a_row_wear_twelve_looks(t: TestRunner) -> void:
	var cells := _grid(120, 3)
	var places := GraffitiPlaces.of(cells, HOME, _rng(3))
	var repeats: Array[int] = []
	var neighbors_alike := 0
	var shifts := {}
	for i in places.size():
		var look := places.look(i)
		shifts[look.shift()] = true
		if i > 0:
			var before := places.look(i - 1)
			if before.which_sign() == look.which_sign() or before.pair() == look.pair():
				neighbors_alike += 1
		var seen := {}
		for j in range(i, mini(i + 12, places.size())):
			var other := places.look(j)
			seen["%d %d" % [other.which_sign(), other.pair()]] = true
		if seen.size() != mini(12, places.size() - i):
			repeats.append(i)
	t.check(places.size() >= 12 and repeats.is_empty() and neighbors_alike == 0,
			"twelve in a row wear twelve looks and neighbors share neither (repeats from %s, %d alike)"
			% [repeats.slice(0, 3), neighbors_alike])
	var out: Array[float] = []
	for shift: float in shifts:
		if absf(shift) > GraffitiPlaces.MOST_SHIFT or shift != roundf(shift):
			out.append(shift)
	t.check(out.is_empty() and shifts.size() > 3,
			"every shift is a whole number of pixels within %d (%s; %d shifts seen)"
			% [GraffitiPlaces.MOST_SHIFT, out, shifts.size()])

## **A grid of three cells gives a list of three**: the list ends where the places do, and a cell it
## was not handed has no position.
func _test_a_short_grid_gives_a_short_list(t: TestRunner) -> void:
	var cells: Array[Vector2i] = [Vector2i(0, 0), Vector2i(20, 0), Vector2i(40, 0)]
	var places := GraffitiPlaces.of(cells, HOME, _rng(5))
	var positions: Array[int] = []
	for tile in cells:
		positions.append(places.index_of(tile))
	positions.sort()
	var expected: Array[int] = [0, 1, 2]
	t.check(places.size() == 3 and positions == expected,
			"three cells far apart are three places (%d, %s)" % [places.size(), positions])
	t.check(places.index_of(Vector2i(10, 0)) == -1, "a cell it was not handed has no position")
