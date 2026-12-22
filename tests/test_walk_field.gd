extends RefCounted
## `WalkField`'s ground for the red arrow's sweep on an authored scene's map
## (`docs/SCENE_RECIPES.md`, "The task scenes"): the ground every sweep starts from
## (`WalkField.ground_for()`, which the director's `_ground_for_the_arrow()` lays out once for
## each state of what blocks her and the day-13 guard's walk reads too) is the authored
## street's, not the hidden context's.
##
## The map is the one data a recipe builds (`RecipeCityBuilder.build()`, task 7's stretch): a
## map with a stretch is model data, so no city, crowd or director is made here, and the sweeps
## are `WalkField`'s own, advanced by hand over that ground.

const SCENE := "res://scene-recipes/task-07-package.json"

## The diagnostics a builder's answer carries.
func _diagnostics(result: Dictionary) -> Array[String]:
	return result.errors

func run(t: TestRunner) -> void:
	var data: Dictionary = SceneRecipe.load_file(SCENE, Lattices.game()).data
	var built := RecipeCityBuilder.build(Shipped.rows(), data)
	t.check(_diagnostics(built).is_empty(),
			"day 7's stretch loads explicit context: %s" % [built.errors])
	if not _diagnostics(built).is_empty():
		return
	var map: CityMap = built.map
	_test_the_arrow_stays_on_the_stretch(t, map)
	_test_a_target_is_reached_from_a_tile_beside_it(t)

## The ground every sweep of the red arrow starts from (`WalkField.ground_for()`, which the
## director's `_ground_for_the_arrow()` lays out once for each state of what blocks her and the
## day-13 guard's walk reads too) is the authored street's, not the hidden context's. On the
## scene's own map: the streets the stretch was cut from go on under the void, as walkable
## ground in its saved context. A target standing on that hidden ground, nearer to her than one
## on the stretch by the context's walk, is the counterexample: a sweep of the raw context picks
## it, and the scene's real walk must pick the one on the street she can walk to.
func _test_the_arrow_stays_on_the_stretch(t: TestRunner, map: CityMap) -> void:
	var raw_ground := PackedInt32Array()
	raw_ground.resize(map.size_in_tiles().x * map.size_in_tiles().y)
	raw_ground.fill(WalkField.UNREACHED)
	var start := Vector2i.ZERO
	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			if start == Vector2i.ZERO and map.in_stretch(Vector2i(x, y)) \
					and map.is_walkable(Vector2i(x, y)):
				start = Vector2i(x, y)
	var from_her: Array[Dictionary] = [{"key": "her", "at": map.tile_to_world(start),
			"reach": 0.0, "beat": PackedVector2Array()}]
	var raw := _swept(map, from_her, raw_ground)
	var authored := _swept(map, from_her, WalkField.ground_for(map))
	# The hidden ground nearest her by the context's walk, a tile clear of the stretch's own (a
	# target seeds the tiles within a tile of it, which would reach the stretch from the edge).
	var through_void := Vector2i(-1, -1)
	var nearest_hidden := INF
	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			var tile := Vector2i(x, y)
			if not map.is_cut_off(tile) or raw.length_at(tile) < 0 \
					or raw.length_at(tile) >= nearest_hidden:
				continue
			var clear := true
			for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				clear = clear and not map.in_stretch(tile + step)
			if clear:
				through_void = tile
				nearest_hidden = raw.length_at(tile)
	t.check(through_void.x >= 0, "the scene's stretch has hidden ground the context walks to")
	if through_void.x < 0:
		return
	# The stretch's tile farthest from her by the authored walk, which the context's walk puts
	# farther than the hidden ground too.
	var on_stretch := start
	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			var tile := Vector2i(x, y)
			if map.in_stretch(tile) \
					and authored.length_at(tile) > authored.length_at(on_stretch):
				on_stretch = tile
	t.check(raw.length_at(on_stretch) > raw.length_at(through_void),
			"and it is nearer her through the context than the far end of the street is")
	var targets: Array[Dictionary] = [
		{"key": "near_on_stretch", "at": map.tile_to_world(on_stretch),
				"reach": 0.0, "beat": PackedVector2Array()},
		{"key": "near_through_void", "at": map.tile_to_world(through_void),
				"reach": 0.0, "beat": PackedVector2Array()}
	]
	t.check(_swept(map, targets, raw_ground).nearest_at(start) == "near_through_void",
			"the scene's raw context chooses the target on the hidden ground")
	t.check(_swept(map, targets,
			WalkField.ground_for(map)).nearest_at(start) == "near_on_stretch",
			"the task arrow chooses the target on the authored street she can walk to")

## **A target is reached from the tiles within a tile of it**: the sweep's first tiles are those whose centre is
## within the target's touch reach plus one tile, so a target with no reach standing on a sidewalk is
## already reached (a distance of 0) from the sidewalk tiles either side of it, and one more tile
## away is a step. Run on a map of nothing but streets of square tiles (`Lattices.square_tiles()`), so a tile beside
## is one tile of 32px away, the case's own map, not the scene's.
func _test_a_target_is_reached_from_a_tile_beside_it(t: TestRunner) -> void:
	var map := StreetMap.full(StreetMap.MAIN_ROAD, [] as Array[Vector4i], Lattices.square_tiles())
	var at := Vector2i(-1, -1)
	for y in map.size_in_tiles().y:
		for x in range(2, map.size_in_tiles().x - 2):
			var here := Vector2i(x, y)
			if at.x < 0 and map.is_walkable(here) and map.is_walkable(here + Vector2i.LEFT) \
					and map.is_walkable(here + Vector2i.RIGHT) \
					and map.is_walkable(here + Vector2i(2, 0)):
				at = here
	t.check(at.x >= 0, "the street map has a straight stretch of walkable ground to stand a target on")
	if at.x < 0:
		return
	var targets: Array[Dictionary] = [{"key": "target", "at": map.tile_to_world(at),
			"reach": 0.0, "beat": PackedVector2Array()}]
	var field := _swept(map, targets, WalkField.ground_for(map))
	t.check(field.length_at(at) == 0, "the tile the target stands on is where the sweep begins")
	t.check(field.length_at(at + Vector2i.LEFT) == 0 and field.length_at(at + Vector2i.RIGHT) == 0,
			"and so are the tiles a tile either side of it, within her touch of it")
	t.check(field.length_at(at + Vector2i(2, 0)) == 1,
			"while the tile two away is a step from them")

## A finished sweep from `targets` over `ground`.
func _swept(map: CityMap, targets: Array[Dictionary], ground: PackedInt32Array) -> WalkField:
	var field := WalkField.start(map, targets, Vector2i.ZERO)
	while not field.is_done():
		field.advance(map, ground, map.size_in_tiles().x * map.size_in_tiles().y)
	return field
