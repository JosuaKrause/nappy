extends Navigator
## **The way-finder, with what is asked of it noted.**

const Notes := preload("res://game/recordings/steps/heard/notes.gd")


## Overrides Navigator.passable_at.
func passable_at(at: Vector2, mover: Mover) -> bool:
	var key := Notes.ask(1, "passable_at", [at.x, at.y] + Notes.mover(mover))
	var its := super(at, mover)
	Notes.answer(1, key, [int(its)])
	return its


## Overrides Navigator.step.
func step(from: Vector2, delta: Vector2, mover: Mover) -> Vector2:
	var key := Notes.ask(1, "step", [from.x, from.y, delta.x, delta.y] + Notes.mover(mover))
	var its := super(from, delta, mover)
	Notes.answer(1, key, [its.x, its.y])
	return its


## Overrides Navigator.move_to.
func move_to(from: Vector2, to: Vector2, mover: Mover) -> Vector2:
	var key := Notes.ask(1, "move_to", [from.x, from.y, to.x, to.y] + Notes.mover(mover))
	var its := super(from, to, mover)
	Notes.answer(1, key, [its.x, its.y])
	return its


## Overrides Navigator.walk.
func walk(from: Vector2, points: PackedVector2Array, distance: float, mover: Mover) -> Walked:
	var key := Notes.ask(1, "walk", [from.x, from.y] + Notes.places(points) + [distance] + Notes.mover(mover))
	var its := super(from, points, distance, mover)
	Notes.answer(1, key, [its.at.x, its.at.y] + Notes.places(its.points)
			+ [its.heading.x, its.heading.y, its.travelled, int(its.stopped)])
	return its


## Overrides Navigator.clear_line.
func clear_line(from: Vector2, to: Vector2, mover: Mover, own_tiles := {}) -> bool:
	var own := [own_tiles.size()]
	for tile: Vector2i in own_tiles:
		own.append_array([tile.x, tile.y])
	var key := Notes.ask(1, "clear_line", [from.x, from.y, to.x, to.y] + Notes.mover(mover) + own)
	var its := super(from, to, mover, own_tiles)
	Notes.answer(1, key, [int(its)])
	return its


## Overrides Navigator.is_open_way.
func is_open_way(from: Vector2, to: Vector2, mover: Mover) -> bool:
	var key := Notes.ask(1, "is_open_way", [from.x, from.y, to.x, to.y] + Notes.mover(mover))
	var its := super(from, to, mover)
	Notes.answer(1, key, [int(its)])
	return its


## Overrides Navigator.path.
func path(from: Vector2, to: Vector2, mover: Mover, avoid := Rect2i(), near := 0.0) -> PackedVector2Array:
	var key := Notes.ask(1, "path", [from.x, from.y, to.x, to.y] + Notes.mover(mover) + Notes.cells(avoid) + [0, 0, 0, 0, near])
	var its := super(from, to, mover, avoid, near)
	Notes.answer(1, key, Notes.places(its))
	return its


## Overrides Navigator.path_round.
func path_round(from: Vector2, to: Vector2, mover: Mover, avoid: Rect2i, inner: Rect2i, slack: float) -> PackedVector2Array:
	var key := Notes.ask(1, "path", [from.x, from.y, to.x, to.y] + Notes.mover(mover) + Notes.cells(avoid)
			+ Notes.cells(inner) + [0])
	var its := super(from, to, mover, avoid, inner, slack)
	Notes.answer(1, key, Notes.places(its))
	return its


## Overrides Navigator.way_out.
func way_out(from: Vector2, her: Vector2, beyond: float, mover: Mover, avoid := Rect2i()) -> PackedVector2Array:
	var key := Notes.ask(1, "way_out", [from.x, from.y, her.x, her.y, beyond] + Notes.mover(mover) + Notes.cells(avoid))
	var its := super(from, her, beyond, mover, avoid)
	Notes.answer(1, key, Notes.places(its))
	return its


## Overrides Navigator.trim.
func trim(route: PackedVector2Array, mover: Mover) -> PackedVector2Array:
	var key := Notes.ask(1, "trim", Notes.places(route) + Notes.mover(mover))
	var its := super(route, mover)
	Notes.answer(1, key, Notes.places(its))
	return its


## Overrides Navigator.keeps_whole.
func keeps_whole(route: PackedVector2Array, mover: Mover) -> bool:
	var key := Notes.ask(1, "keeps_whole", Notes.places(route) + Notes.mover(mover))
	var its := super(route, mover)
	Notes.answer(1, key, [int(its)])
	return its


## Overrides Navigator.way_to.
func way_to(mover: Mover, sight: Mover) -> ChaseWay:
	var way := super(mover, sight)
	Notes.put_on(way, load("res://game/recordings/steps/heard/chase_way.gd") as GDScript)
	return way
