extends RefCounted
## Excitement does not go through a wall — `CityMap.wall_between()`, the line every source's
## `contribution_at()` asks — *(plaid-wombat, inbox #554: "Excitement should not go through any
## wall but it's not straightforward. If the player is partially in a wall they should not be
## protected so the blocking should happen in the middle of the wall (or one tile deep)"; inbox
## #568: "half a tile was only supposed to be done if the wall is only one tile wide otherwise it
## should be one tile")*: the geometry's own edge cases on hand-built maps, a sweep against a
## sampled depth on a real city, the three readers (the meter's sum, the halo's pick and the
## caret's projection) agreeing. The debug view's fields layer cut where the meter receives nothing
## is the debug view's (`test_debug_layers.gd`). A live event's own answers behind a wall, and the
## escape's building stopping the masked man's field and the explosion's at its own walls, are the
## event suites' (`test_event_phase.gd`, `test_interior_masked_man.gd`).

const MapCache := preload("res://tests/city_map_cache.gd")
const HaloRig := preload("res://tests/halo_rig.gd")
const UnevenMap := preload("res://tests/uneven_map.gd")
const _SIZE := float(Tuning.TILE_SIZE)

## Lines whose two directions answered differently, checked once every hand-built case has run.
var _asymmetric := 0

func run(t: TestRunner) -> void:
	_test_the_depth_sits_between_her_body_and_a_tile(t)
	_test_a_wall_one_tile_thick_blocks_at_its_middle(t)
	_test_a_thicker_building_blocks_a_tile_deep(t)
	_test_an_open_end_is_shallower(t)
	_test_a_one_tile_wall_blocks_at_its_corner_too(t)
	_test_grazing_a_corner_shields_nothing(t)
	_test_a_line_deep_across_a_corner_is_blocked(t)
	_test_her_body_in_a_wall_is_not_shielded(t)
	_test_a_corner_open_only_diagonally_is_shallow_round_its_point(t)
	_test_exact_geometry_agrees_with_a_sampled_depth(t)
	_test_the_exact_walk_on_uneven_tiles_agrees_with_a_sampled_depth(t)
	_test_the_walk_on_tiles_of_different_sizes_agrees_with_the_even_one(t)
	await _test_the_halo_picks_the_car_that_reaches_her(t)
	_test_a_crowd_body_is_silent_behind_a_wall(t)
	_test_the_caret_asks_the_wall_where_the_bodies_will_be(t)
	t.check(_asymmetric == 0, "every hand-built line answers the same both ways (%d did not)"
			% _asymmetric)

## `wall_between()` has one walk for tiles of one size and one for tiles of different sizes (`_wall_between_uneven()`), and they are one answer:
## on a map whose tiles are all 32 px the second is the first, for segments inside the map and far outside it, and on
## tiles that differ the answer is the same both ways along a line.
func _test_the_walk_on_tiles_of_different_sizes_agrees_with_the_even_one(t: TestRunner) -> void:
	var buildings: Array[Vector2i] = []
	for tile in _rect_tiles(Rect2i(3, 3, 3, 2)) + _rect_tiles(Rect2i(8, 6, 1, 4)):
		buildings.append(tile)
	var map := _map_with(buildings)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var differ := 0
	var blocked := 0
	for i in 400:
		var from := Vector2(rng.randf_range(-900.0, 1300.0), rng.randf_range(-900.0, 1300.0)) if i % 4 == 0 \
				else Vector2(rng.randf_range(0.0, 384.0), rng.randf_range(0.0, 384.0))
		var to := from + Vector2(rng.randf_range(-320.0, 320.0), rng.randf_range(-320.0, 320.0))
		var even := map.wall_between(from, to)
		var held := map._wall_between_uneven(from, to, Tuning.WALL_SHIELD_DEPTH, Tuning.THIN_WALL_SHIELD_DEPTH)
		if even != held:
			differ += 1
		if even:
			blocked += 1
	t.check(differ == 0, "the walk over held lines answers the walk over equal tiles on 400 segments (%d differ)" % differ)
	t.check(blocked > 20 and blocked < 380, "the segments are blocked and open both (%d blocked)" % blocked)
	var uneven := UnevenMap.new(Lattices.game(), Vector2i(12, 12))
	uneven.fill_rect(Rect2i(0, 0, 12, 12), GameEnums.TileType.SIDEWALK)
	for tile in buildings:
		uneven.set_tile(tile, GameEnums.TileType.BUILDING)
	var asymmetric := 0
	var wall_seen := 0
	for i in 400:
		var from := Vector2(rng.randf_range(-600.0, 1000.0), rng.randf_range(-600.0, 1000.0))
		var to := from + Vector2(rng.randf_range(-320.0, 320.0), rng.randf_range(-320.0, 320.0))
		var there := uneven.wall_between(from, to)
		if there != uneven.wall_between(to, from):
			asymmetric += 1
		if there:
			wall_seen += 1
	t.check(asymmetric == 0 and wall_seen > 10,
			"on tiles of 36 to 48 px a line answers the same both ways (%d do not, %d blocked)" % [asymmetric, wall_seen])
	# The wall's tiles are 3 to 6 columns by 3 to 5 rows: a line across its middle on these tiles is blocked, and one
	# above it is not, wherever the tiles of 32 px would have put it.
	var middle := Vector2(uneven.grid().columns().middle_of(4), uneven.grid().rows().middle_of(3))
	t.check(uneven.wall_between(middle - Vector2(300.0, 0.0), middle + Vector2(300.0, 0.0)),
			"a line across the middle of the wall on uneven tiles is blocked")
	t.check(not uneven.wall_between(Vector2(40.0, 20.0), Vector2(440.0, 20.0)), "a line across the open ground is not")

## A `width`×`height` map of sidewalk with the given tiles built on, on streets of square tiles
## (`Lattices.square_tiles()`), which every case's pixels are worked out by hand on.
func _map_with(buildings: Array[Vector2i], width := 12, height := 12) -> CityMap:
	var map := CityMap.new(Lattices.square_tiles(), Vector2i(width, height))
	map.fill_rect(Rect2i(0, 0, width, height), GameEnums.TileType.SIDEWALK)
	for tile in buildings:
		map.set_tile(tile, GameEnums.TileType.BUILDING)
	return map

func _rect_tiles(rect: Rect2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			found.append(Vector2i(x, y))
	return found

## Both directions, since a source and her are the same two points whichever end asks.
func _blocked(map: CityMap, a: Vector2, b: Vector2) -> bool:
	var forward := map.wall_between(a, b)
	if forward != map.wall_between(b, a):
		_asymmetric += 1
	return forward

## Over her body, so her own overlap with a wall's edge cannot shield her; a thin wall's depth no
## more than its middle, or it could never block; and neither deeper than a tile, the depth the tile
## neighbourhood can answer.
func _test_the_depth_sits_between_her_body_and_a_tile(t: TestRunner) -> void:
	t.check(Tuning.THIN_WALL_SHIELD_DEPTH > Tuning.PLAYER_BODY_RADIUS,
			"a thin wall shields only past her own body's reach into it (%.1f > %.1f)"
			% [Tuning.THIN_WALL_SHIELD_DEPTH, Tuning.PLAYER_BODY_RADIUS])
	t.check(Tuning.THIN_WALL_SHIELD_DEPTH <= _SIZE * 0.5,
			"a thin wall's depth is no deeper than its own middle")
	t.check(Tuning.THIN_WALL_SHIELD_DEPTH <= Tuning.WALL_SHIELD_DEPTH,
			"and no deeper than a thick building's")
	t.check(Tuning.WALL_SHIELD_DEPTH <= _SIZE,
			"which is no deeper than a tile, which a tile's neighbours can answer")

## A wall one tile thick, the column x = 4 (128 to 160px): its middle is half a tile from open
## ground on both sides, and every line across it, square or slanted, passes that middle. The
## column runs off both edges of the map, which counts as building, so it has no open end here.
func _test_a_wall_one_tile_thick_blocks_at_its_middle(t: TestRunner) -> void:
	var map := _map_with(_rect_tiles(Rect2i(4, 0, 1, 12)))
	t.check(_blocked(map, Vector2(112.0, 80.0), Vector2(176.0, 80.0)),
			"a line straight across a one-tile wall is blocked")
	t.check(_blocked(map, Vector2(100.0, 40.0), Vector2(190.0, 150.0)),
			"and a diagonal across it too")
	t.check(not _blocked(map, Vector2(112.0, 80.0), Vector2(143.0, 80.0)),
			"a line stopping a pixel short of the wall's middle is not")
	t.check(not _blocked(map, Vector2(112.0, 20.0), Vector2(112.0, 360.0)),
			"and a line along the wall's face, in the open, never is")

## A wall two tiles thick, x 4 to 5 (128 to 192px), with no open end: its middle, x = 160, is a whole
## tile from open ground, and every line across it passes there; a line that reaches only part of the
## way in is not blocked, however far past half a tile it gets.
func _test_a_thicker_building_blocks_a_tile_deep(t: TestRunner) -> void:
	var map := _map_with(_rect_tiles(Rect2i(4, 0, 2, 12)))
	t.check(_blocked(map, Vector2(112.0, 80.0), Vector2(208.0, 80.0)),
			"a line straight across a two-tile wall is blocked")
	t.check(_blocked(map, Vector2(100.0, 40.0), Vector2(220.0, 190.0)),
			"and a diagonal across it too")
	t.check(not _blocked(map, Vector2(112.0, 80.0), Vector2(150.0, 80.0)),
			"a line 22px into it, past half a tile, is not")
	t.check(not _blocked(map, Vector2(112.0, 80.0), Vector2(159.0, 80.0)),
			"nor one stopping a pixel short of its middle")
	var deep := _map_with(_rect_tiles(Rect2i(4, 0, 4, 12)))
	t.check(_blocked(deep, Vector2(112.0, 80.0), Vector2(162.0, 80.0)),
			"in a building four tiles thick a line a tile and a little in is blocked")
	t.check(not _blocked(deep, Vector2(112.0, 80.0), Vector2(158.0, 80.0)),
			"and one 30px in is not")

## Near an open end, where the middle is shallower: a building two tiles thick and eight long, x 4 to
## 5 and y 2 to 9 (y from 64px), blocks a line straight across it only once it is a tile from the end,
## and a one-tile wall of the same length only once it is half a tile from it. The player's own answer
## for the end *(bouncy-kestrel, inbox #568: "Near the end of the building the same spacing is used
## so a 2x8 building has a 6 unit long line through its middle")*.
func _test_an_open_end_is_shallower(t: TestRunner) -> void:
	var thick := _map_with(_rect_tiles(Rect2i(4, 2, 2, 8)))
	t.check(not _blocked(thick, Vector2(112.0, 95.0), Vector2(208.0, 95.0)),
			"a line through a two-tile building 31px from its end passes")
	t.check(_blocked(thick, Vector2(112.0, 97.0), Vector2(208.0, 97.0)),
			"and 33px from its end is blocked")
	var thin := _map_with(_rect_tiles(Rect2i(4, 2, 1, 8)))
	t.check(not _blocked(thin, Vector2(112.0, 79.0), Vector2(176.0, 79.0)),
			"a line through a one-tile wall 15px from its end passes")
	t.check(_blocked(thin, Vector2(112.0, 81.0), Vector2(176.0, 81.0)),
			"and 17px from its end is blocked")

## An L of one-tile walls, the column x = 4 down to y = 5 and the row y = 5 east from it: the corner
## tile (4, 5) holds no point a tile from open ground, so it is thin and a line across the bend is
## blocked at its middle — the bend of a thin wall is still a thin wall.
func _test_a_one_tile_wall_blocks_at_its_corner_too(t: TestRunner) -> void:
	var tiles := _rect_tiles(Rect2i(4, 0, 1, 6))
	tiles.append_array(_rect_tiles(Rect2i(5, 5, 7, 1)))
	var map := _map_with(tiles)
	t.check(_blocked(map, Vector2(110.0, 210.0), Vector2(180.0, 140.0)),
			"a diagonal across the bend of an L of one-tile walls is blocked")
	t.check(not _blocked(map, Vector2(110.0, 210.0), Vector2(139.0, 181.0)),
			"and one stopping short of the bend's middle is not")

## A building of three by four tiles, x 4 to 6 and y 3 to 6 (128 to 224, 96 to 224px), open on all
## sides: a line that cuts its north-west corner short of a tile deep on either face is a graze.
func _test_grazing_a_corner_shields_nothing(t: TestRunner) -> void:
	var map := _map_with(_rect_tiles(Rect2i(4, 3, 3, 4)))
	t.check(not _blocked(map, Vector2(112.0, 112.0), Vector2(150.0, 88.0)),
			"a line clipping the corner about four pixels deep is not blocked")
	t.check(not _blocked(map, Vector2(104.0, 120.0), Vector2(152.0, 72.0)),
			"nor one passing exactly through the corner point")
	t.check(not _blocked(map, Vector2(80.0, 140.0), Vector2(168.0, 84.0)),
			"nor one cutting the corner short of half a tile on either face")
	t.check(not _blocked(map, Vector2(100.0, 164.0), Vector2(196.0, 68.0)),
			"nor one cutting it 20px deep on both faces, past half a tile and short of a whole one")

## The same building, a diagonal through (164, 132): 36px in from both open faces.
func _test_a_line_deep_across_a_corner_is_blocked(t: TestRunner) -> void:
	var map := _map_with(_rect_tiles(Rect2i(4, 3, 3, 4)))
	t.check(_blocked(map, Vector2(100.0, 196.0), Vector2(232.0, 64.0)),
			"a diagonal cutting the corner past a tile on both faces is blocked")
	t.check(_blocked(map, Vector2(112.0, 160.0), Vector2(240.0, 160.0)),
			"a line straight through the building is blocked")

## Her centre inside the wall's skin, as far as her own body could ever reach into it: nothing she
## hears is shielded by that, whether the source is beside her along the face or across the open
## street from her. A source past the wall's middle, or past a thick building, still is.
func _test_her_body_in_a_wall_is_not_shielded(t: TestRunner) -> void:
	var thin := _map_with(_rect_tiles(Rect2i(4, 0, 1, 12)))
	var inside := 128.0 + Tuning.PLAYER_BODY_RADIUS
	t.check(not _blocked(thin, Vector2(inside, 80.0), Vector2(60.0, 80.0)),
			"her body in a one-tile wall's edge does not shield her from the street she stands on")
	t.check(not _blocked(thin, Vector2(inside, 80.0), Vector2(inside, 300.0)),
			"nor from a source along the same face, the line running inside the skin")
	t.check(_blocked(thin, Vector2(inside, 80.0), Vector2(200.0, 80.0)),
			"a source beyond the wall's middle is still shut out")
	var thick := _map_with(_rect_tiles(Rect2i(4, 0, 3, 12)))
	t.check(not _blocked(thick, Vector2(inside, 20.0), Vector2(inside, 340.0)),
			"along a thick wall's face, her body's depth in shields nothing")
	t.check(not _blocked(thick, Vector2(inside, 80.0), Vector2(60.0, 80.0)),
			"nor from the street she stands on")
	t.check(_blocked(thick, Vector2(inside, 80.0), Vector2(240.0, 80.0)),
			"a source beyond the thick wall is still shut out")

## A courtyard of one open tile, (4, 4), inside a building filling x 3 to 6, y 3 to 6. Tile (5, 5)
## is open only diagonally, at its corner point (160, 160), and is part of the thick building: the
## shallow ground there is a disc of a whole tile round that point, not the tile's whole edge.
func _test_a_corner_open_only_diagonally_is_shallow_round_its_point(t: TestRunner) -> void:
	var tiles := _rect_tiles(Rect2i(3, 3, 4, 4))
	tiles.erase(Vector2i(4, 4))
	var map := _map_with(tiles)
	t.check(not _blocked(map, Vector2(150.0, 150.0), Vector2(180.0, 180.0)),
			"a line ending 28px from the open corner is in its shallow disc")
	t.check(_blocked(map, Vector2(150.0, 150.0), Vector2(185.0, 185.0)),
			"and one ending 35px from it reaches a tile deep")

## The depth of a point inside a building: its distance to the nearest open tile among the 5×5
## around it, each tile's rectangle read off the map's grid, or `INF` where none is, which is deeper than any depth this suite asks about.
func _depth(map: CityMap, at: Vector2) -> float:
	var tile := map.world_to_tile(at)
	if map.is_walkable(tile):
		return 0.0
	var nearest := INF
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var other := tile + Vector2i(dx, dy)
			if not map.is_walkable(other):
				continue
			var rect := map.tile_rect_to_world(Rect2i(other, Vector2i.ONE))
			nearest = minf(nearest, at.clamp(rect.position, rect.end).distance_to(at))
	return nearest

## Whether a building tile holds a point a whole tile from open ground — asked of its four corners,
## the only places in a tile that can be. Stated over the sampled depth rather than over the tile
## pattern `CityMap` reads, so the two are independent.
func _is_thick(map: CityMap, tile: Vector2i) -> bool:
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		var at := map.grid().start_of(tile + corner)
		# A point on a tile edge belongs to every tile it touches; the nudge reads it from inside.
		var inside := at + (Vector2(0.5, 0.5) - Vector2(corner)) * 0.001
		if _depth(map, inside) >= Tuning.WALL_SHIELD_DEPTH - 0.01:
			return true
	return false

## The depth a point has to reach to block: the least over every building tile whose closed square
## holds it — a tile's own depth, a whole tile where the tile is thick and half one where it is
## part of a wall one tile thick.
func _needed_at(map: CityMap, at: Vector2, thick: Dictionary) -> float:
	var needed := INF
	var base := map.world_to_tile(at)
	for dy in range(-1, 1):
		for dx in range(-1, 1):
			var tile := base + Vector2i(dx, dy)
			if map.is_walkable(tile) \
					or not map.tile_rect_to_world(Rect2i(tile, Vector2i.ONE)).grow(0.001).has_point(at):
				continue
			if not thick.has(tile):
				thick[tile] = _is_thick(map, tile)
			needed = minf(needed, Tuning.WALL_SHIELD_DEPTH if thick[tile]
					else Tuning.THIN_WALL_SHIELD_DEPTH)
	return needed

## **The exact walk against a sampled one, on a real city.** `_sweep_against_the_sampled_depth()` over the generated
## city of seed 4242.
func _test_exact_geometry_agrees_with_a_sampled_depth(t: TestRunner) -> void:
	var found := _sweep_against_the_sampled_depth(MapCache.of(4242), 554, 300)
	t.check(int(found["blocked"]) > 30, "the sweep crossed walls (%d of %d)" % [found["blocked"], found["asked"]])
	t.check(int(found["grazed"]) > 10,
			"and grazed buildings without reaching their middle (%d)" % found["grazed"])
	t.check(int(found["disagreed"]) == 0, "the exact walk and the sampled depth agree (%d did not)" % found["disagreed"])

## **The same sweep on tiles that are not 32 px**, a map of 12 by 12 tiles of 32 to 48 px with a thick block, a wall one
## tile thick and a block with two tiles open inside it that meet at one corner, every tile's rectangle read off
## its grid. A walk that takes a tile for 32 px anywhere, a closed tile's low corner or the lines between rows for the
## columns', answers differently from the sampled depth on a share of these segments.
func _test_the_exact_walk_on_uneven_tiles_agrees_with_a_sampled_depth(t: TestRunner) -> void:
	var map := UnevenMap.new(Lattices.game(), Vector2i(12, 12))
	map.lay_the_city()
	var found := _sweep_against_the_sampled_depth(map, 7, 300)
	t.check(int(found["blocked"]) > 30, "on uneven tiles the sweep crossed walls (%d of %d)" % [found["blocked"], found["asked"]])
	t.check(int(found["grazed"]) > 10,
			"and grazed buildings without reaching their middle (%d)" % found["grazed"])
	t.check(int(found["disagreed"]) == 0,
			"the exact walk and the sampled depth agree on uneven tiles (%d did not)" % found["disagreed"])

## Seeded segments from open ground near buildings, in every direction and up to the widest field's reach, each
## sampled every pixel for how far its deepest point inside a building gets past the depth that point's own tile asks.
## The depth moves at most a pixel per pixel, so inside one tile the true margin is within half a pixel above the sampled
## one: a sample at or past its depth must be blocked, one more than half a pixel short must not, and the sliver between
## is set aside. Counts `asked` segments, how many were `blocked`, how many `grazed` a building without being blocked and
## how many `disagreed` with the exact walk, so a sweep that only met open ground or only walls cannot pass.
func _sweep_against_the_sampled_depth(map: CityMap, seed: int, to_ask: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var buildings := map.tiles_of_type(GameEnums.TileType.BUILDING)
	var thick := {}
	var asked := 0
	var blocked := 0
	var grazed := 0
	var disagreed := 0
	while asked < to_ask:
		var near: Vector2i = buildings[rng.randi_range(0, buildings.size() - 1)]
		var from := map.tile_to_world(near) + Vector2(rng.randf_range(-80.0, 80.0),
				rng.randf_range(-80.0, 80.0))
		if not map.is_walkable(map.world_to_tile(from)):
			continue
		var to := from + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(1.0, 200.0)
		var samples := int(ceil(from.distance_to(to)))
		var deepest := 0.0
		var margin := -INF
		for i in samples + 1:
			var at := from.lerp(to, float(i) / float(samples))
			var depth := _depth(map, at)
			deepest = maxf(deepest, depth)
			if depth > 0.0:
				margin = maxf(margin, depth - _needed_at(map, at, thick))
		if margin < 0.0 and margin + 0.5 >= 0.0:
			continue
		asked += 1
		var exact := map.wall_between(from, to)
		if exact:
			blocked += 1
		elif deepest > 0.0:
			grazed += 1
		if exact != (margin >= 0.0):
			disagreed += 1
	return {"asked": asked, "blocked": blocked, "grazed": grazed, "disagreed": disagreed}

## Two cars with the same lane and the same distance to her, one with a building between them: the
## halo picks the one that reaches her and not the one behind the wall.
func _test_the_halo_picks_the_car_that_reaches_her(t: TestRunner) -> void:
	var her := Vector2(176.0, 208.0)
	var at := Vector2(176.0, 112.0)
	var beside := _a_car(t, _map_with([]), at)
	var behind := _a_car(t, _map_with(_rect_tiles(Rect2i(0, 4, 12, 2))), at)
	var picked := await HaloRig.lit_among(t, [behind.mood(), beside.mood()], her)
	t.check(picked.size() == 1 and picked[0] == beside.mood(),
			"the halo picks the one that reaches her and not the one behind the wall")
	behind.free()
	beside.free()

## A car on the far side of a building, and a walker startled there: silent through the wall,
## heard in the open, in the crowd's own sum.
func _test_a_crowd_body_is_silent_behind_a_wall(t: TestRunner) -> void:
	var walled := _map_with(_rect_tiles(Rect2i(0, 4, 12, 2)))
	var her := Vector2(176.0, 208.0)
	var open := _map_with([])
	var in_the_open := _a_car(t, open, Vector2(176.0, 112.0))
	t.check(in_the_open.mood().contribution_at(her) > 0.0,
			"on open ground the car is heard at her distance (%.2f/s)"
			% in_the_open.mood().contribution_at(her))
	var car := _a_car(t, walled, Vector2(176.0, 112.0))
	t.check(car.mood().contribution_at(her) == 0.0, "but not through the building between them")
	car.mood().startle(18.0, 0.9, 45.0, Tuning.CAR_HORN_OUTER_RADIUS)
	t.check(car.mood().contribution_at(her) == 0.0, "nor does its horn")
	in_the_open.mood().startle(18.0, 0.9, 45.0, Tuning.CAR_HORN_OUTER_RADIUS)
	t.check(in_the_open.mood().contribution_at(her) > 0.0,
			"while on open ground the same horn is heard")
	car.free()
	in_the_open.free()

## A car on the lane of `map` through `at`, driving east at the slowest speed a car is generated at:
## placed through `CrowdAgent.setup_at()`, the entry `Crowd.add_recipe_actor()` takes, in a box of its
## own over `map` (`CrowdField`), the way the crowd hands both to everything it places.
func _a_car(t: TestRunner, map: CityMap, at: Vector2) -> CrowdAgent:
	var car := CrowdAgent.new()
	var problem := car.setup_at(CrowdAgent.Kind.CAR, map, CrowdField.new(map, at), 1, at,
			Vector2.RIGHT, Tuning.CAR_SPEED.x)
	t.check(problem.is_empty(), "the car is placed on the map's street: %s" % problem)
	return car

## The caret projects both bodies forward. The wall is asked where they will be, not at the
## translated point: a car driving down the far side of a long building expects nothing from her
## standing still, and in the open it does. And a car about to come out past the building's end
## expects what it will land once it is out — which the line from where the car stands now to her
## translated place, still across the building, would answer as nothing.
func _test_the_caret_asks_the_wall_where_the_bodies_will_be(t: TestRunner) -> void:
	var walled := _map_with(_rect_tiles(Rect2i(0, 4, 24, 2)), 24, 12)
	var open := _map_with([], 24, 12)
	var ending := _map_with(_rect_tiles(Rect2i(0, 4, 10, 2)), 24, 12)
	var coming_out := _a_car(t, ending, Vector2(80.0, 112.0))
	coming_out.mood().set_her_at(Vector2(400.0, 200.0))
	t.check(coming_out.mood().contribution_at(Vector2(400.0, 200.0)) == 0.0
			and coming_out.mood().expected_gross_at(Vector2(400.0, 200.0)) > 0.0,
			"a car about to clear the building's end expects what it lands once out (%.2f)"
			% coming_out.mood().expected_gross_at(Vector2(400.0, 200.0)))
	coming_out.free()
	for map: CityMap in [walled, open]:
		var car := _a_car(t, map, Vector2(80.0, 112.0))
		car.mood().set_her_at(Vector2(400.0, 200.0))
		var expected := car.mood().expected_gross_at(Vector2(400.0, 200.0))
		if map == walled:
			t.check(expected == 0.0, "a car on the far side of a building expects nothing (%.2f)"
					% expected)
		else:
			t.check(expected > 0.0, "the same car with nothing between expects something (%.2f)"
					% expected)
		car.free()
