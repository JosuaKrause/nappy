class_name RingedIn
extends RefCounted
## **A place with something shut all round it**: a ring of bodies on `map` two tiles out from the tile `at` is in, under a
## key of its own, so nobody has an open way there from outside it until `open()`.

const KEY := 987654321

static func shut(map: CityMap, at: Vector2) -> void:
	var middle := map.world_to_tile(at)
	var ring: Array[Vector2i] = []
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if maxi(absi(dx), absi(dy)) == 2:
				ring.append(middle + Vector2i(dx, dy))
	map.obstruct_tiles(KEY, ring)

static func open(map: CityMap) -> void:
	map.release_obstruction(KEY)
