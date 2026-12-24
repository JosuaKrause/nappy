extends RefCounted
## What `AtlasLibrary.plan()` places at one page width, written out plainly: the tallest picture first, of
## one height the largest, each into the free rectangle it leaves the least of, and after every placement every free rectangle
## compared with every other. The library asks only the pieces it has just cut whether they are
## redundant, which has to give the same free rectangles in the same order, since the order settles a tie
## between two that fit equally well. It has no path that compares them all, so this one is kept for
## `tests/test_atlas_packer.gd` to hold it to.

## Where each of `sizes` stands on a page with room for `width` across, in their own order.
static func regions_at(sizes: Array[Vector2i], width: int) -> Array[Rect2i]:
	var gap := Vector2i.ONE * AtlasLibrary.SEPARATION
	var order: Array[int] = []
	for index in sizes.size():
		order.append(index)
	order.sort_custom(func(a: int, b: int) -> bool:
		if sizes[a].y != sizes[b].y:
			return sizes[a].y > sizes[b].y
		var area_a := (sizes[a] + gap).x * (sizes[a] + gap).y
		var area_b := (sizes[b] + gap).x * (sizes[b] + gap).y
		return area_a > area_b or (area_a == area_b and a < b))
	var regions: Array[Rect2i] = []
	regions.resize(sizes.size())
	var free: Array[Rect2i] = []
	var bottom := AtlasLibrary.SEPARATION
	for index in order:
		var taken := Rect2i(Vector2i.ZERO, sizes[index] + gap)
		var room := _tightest(free, taken.size)
		if room == -1:
			room = free.size()
			free.append(Rect2i(AtlasLibrary.SEPARATION, bottom, width, taken.size.y))
			bottom += taken.size.y
		taken.position = free[room].position
		regions[index] = Rect2i(taken.position, sizes[index])
		free = _left_free(free, taken)
	return regions

## Which of `free` a picture of `size` leaves the least area of, then the shortest side; the first of
## equals, and -1 where none has the room.
static func _tightest(free: Array[Rect2i], size: Vector2i) -> int:
	var best := -1
	var best_left := Vector2i.ZERO
	for i in free.size():
		var spare := free[i].size - size
		if spare.x < 0 or spare.y < 0:
			continue
		var left := Vector2i(free[i].get_area() - size.x * size.y, mini(spare.x, spare.y))
		# Vector2i compares x first, then y.
		if best == -1 or left < best_left:
			best = i
			best_left = left
	return best

## `free` without `taken`: what it covers a part of is cut into the pieces beside it (left, right, above,
## below), and then whatever another rectangle encloses goes.
static func _left_free(free: Array[Rect2i], taken: Rect2i) -> Array[Rect2i]:
	var pieces: Array[Rect2i] = []
	for rect in free:
		if not rect.intersects(taken):
			pieces.append(rect)
			continue
		for piece: Rect2i in [
			Rect2i(rect.position, Vector2i(taken.position.x - rect.position.x, rect.size.y)),
			Rect2i(taken.end.x, rect.position.y, rect.end.x - taken.end.x, rect.size.y),
			Rect2i(rect.position, Vector2i(rect.size.x, taken.position.y - rect.position.y)),
			Rect2i(rect.position.x, taken.end.y, rect.size.x, rect.end.y - taken.end.y),
		]:
			if piece.size.x > 0 and piece.size.y > 0 and not pieces.has(piece):
				pieces.append(piece)
	return pieces.filter(func(piece: Rect2i) -> bool:
		return not pieces.any(func(other: Rect2i) -> bool:
			return other != piece and other.encloses(piece)))
