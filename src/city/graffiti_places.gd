class_name GraffitiPlaces
extends RefCounted
## **The run's list of the places the resistance's tags go, in the order they go up**, and the look
## each one wears. Worked out once when a city is stood, from the candidate cells the poster walls
## give (`PosterWalls.cells_for_tags()`), her door and the run's own `graffiti` stream, so the same
## seed gives the same list in every city of the run and nothing is saved. It holds no count:
## how many of the list stand is `Graffiti`'s, the one place that derives it.
##
## **How the list is made**, every place checked before it is accepted and nothing repaired after:
##
## 1. The candidates are sorted by y, then x, and shuffled from the last index down, so the order
##    handed in moves nothing.
## 2. Taken in that order, a candidate is kept only if it is `SPACING` tiles or more from every one
##    kept, the larger of across and down: tags are sparse, one to a stretch of street.
## 3. The kept places are ordered by task, one step of `Tuning.GRAFFITI_AFTER_TASKS` to a task. The
##    first task's are the ones nearest her door (steps across plus down, ties by y then x), so the
##    first sign is one she can meet on any walk; every later task takes first the nearest still
##    free, then the rest of its step in the shuffle's order, so each task shows a little more on
##    the streets she uses most while the rest spreads over the city. The list ends at the table's
##    last number or where the places do.
## 4. The place at position i wears sign `(i + s) % 3` and pair `(i + p) % 4`, so twelve places in a
##    row are twelve looks and neighbors on the list share neither; `s`, `p` and each place's shift
##    along the wall are drawn from the same stream after the shuffle.
##
## A place's position is chosen without looking at any task, neither toward one nor away from one:
## the walls show a count and never a list (PLAYTEST-02 14).

## The fewest tiles, the larger of across and down, between two places.
const SPACING := 12
## The most pixels a sign is shifted along the wall either way, a whole number, so tags do not sit
## on the wall's grid. A blank cell has blank cells on both sides (`PosterWalls.cells_for_tags()`),
## which leaves room for the 32-pixel sign shifted this far.
const MOST_SHIFT := 6

## Each place's front tile, by position on the list.
var _tiles: Array[Vector2i] = []
## Front tile -> its position on the list.
var _positions: Dictionary = {}
## Each place's look, by position on the list.
var _looks: Array[GraffitiLook] = []

## The list made from `cells` (front tiles, in any order), her door `home` and `rng`, the run's
## `graffiti` stream (`RunState.run_rng()`), which nothing else draws from.
static func of(cells: Array[Vector2i], home: Vector2i, rng: RandomNumberGenerator) -> GraffitiPlaces:
	var shuffled: Array[Vector2i] = cells.duplicate()
	shuffled.sort_custom(_reads_before)
	for i in range(shuffled.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held := shuffled[i]
		shuffled[i] = shuffled[j]
		shuffled[j] = held
	var kept: Array[Vector2i] = []
	for tile in shuffled:
		if _far_from_every(tile, kept):
			kept.append(tile)
	var ordered := _by_task(kept, home)
	var signs := GraffitiLook.Sign.size()
	var pairs := Palette.GRAFFITI_PAIRS.size()
	var s := rng.randi_range(0, signs - 1)
	var p := rng.randi_range(0, pairs - 1)
	var looks: Array[GraffitiLook] = []
	for i in ordered.size():
		var shift := float(rng.randi_range(-MOST_SHIFT, MOST_SHIFT))
		looks.append(GraffitiLook.of(((i + s) % signs) as GraffitiLook.Sign, (i + p) % pairs, shift))
	return GraffitiPlaces.new(ordered, looks)

func _init(tiles: Array[Vector2i], looks: Array[GraffitiLook]) -> void:
	_tiles = tiles
	_looks = looks
	for i in _tiles.size():
		_positions[_tiles[i]] = i

## How many places the list holds.
func size() -> int:
	return _tiles.size()

## The position of the place in front of `tile`, or -1 where no tag goes.
func index_of(tile: Vector2i) -> int:
	return int(_positions.get(tile, -1))

## The look the place at position `i` wears.
func look(i: int) -> GraffitiLook:
	return _looks[i]

## Whether the place at position `i` is a **wall place**: a place where `i + i / 4` (whole division)
## is even, which is 0, 2, 5, 7, 8, 10, 13, 15, ...: half of the list and two of each task's four,
## which the dawn's pasting never hangs the first sheet on. It holds from the first day and for every
## player, since it reads the position and no count. It is not "the even positions": the pair of
## place `i` is `(i + p) % 4`, so the even positions would give the wall places only two of the four
## pairs and every other place the other two, and the paint's color would say which lies on wall.
## Here every pair and every sign comes up on the wall places and on the others alike.
func is_wall_place(i: int) -> bool:
	return i >= 0 and i < _tiles.size() and (i + (i >> 2)) % 2 == 0

## Whether `a` comes before `b` read as text is: by y, then x.
static func _reads_before(a: Vector2i, b: Vector2i) -> bool:
	return a.y < b.y or (a.y == b.y and a.x < b.x)

## Whether `tile` is `SPACING` tiles or more from every place in `kept`.
static func _far_from_every(tile: Vector2i, kept: Array[Vector2i]) -> bool:
	for other in kept:
		var apart := (tile - other).abs()
		if maxi(apart.x, apart.y) < SPACING:
			return false
	return true

## `kept`, in the shuffle's order, ordered by task (step 3 of the class's list).
static func _by_task(kept: Array[Vector2i], home: Vector2i) -> Array[Vector2i]:
	var nearest_first: Array[Vector2i] = kept.duplicate()
	nearest_first.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var to_a := _steps(a, home)
		var to_b := _steps(b, home)
		return to_a < to_b or (to_a == to_b and _reads_before(a, b)))
	var steps := Tuning.GRAFFITI_AFTER_TASKS
	var most := mini(steps[steps.size() - 1], kept.size())
	var taken := {}
	var ordered: Array[Vector2i] = []
	for task in range(1, steps.size()):
		var step := maxi(0, steps[task] - steps[task - 1])
		var nearest := step if task == 1 else mini(step, 1)
		var rest := step - nearest
		for tile in nearest_first:
			if nearest == 0 or ordered.size() >= most:
				break
			if not taken.has(tile):
				taken[tile] = true
				ordered.append(tile)
				nearest -= 1
		for tile in kept:
			if rest == 0 or ordered.size() >= most:
				break
			if not taken.has(tile):
				taken[tile] = true
				ordered.append(tile)
				rest -= 1
	return ordered

## Steps across plus down from her door to `tile`.
static func _steps(tile: Vector2i, home: Vector2i) -> int:
	return absi(tile.x - home.x) + absi(tile.y - home.y)
