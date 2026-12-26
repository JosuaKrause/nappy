extends RefCounted
## M122, the shadow every building casts. The tile arithmetic over `CityMap.building_lots()` is the
## shadows' own; this suite hands a `BuildingShadows` footprints and a recording drawer, as the city
## hands its real one, and reads which tiles each chunk is told to shade, rather than a built `City`
## scene — see the **writing-tests** skill, "test what a screenshot cannot see." The one realistic
## case reads the footprints of a generated map, from the cache of generated maps
## (`tests/city_map_cache.gd`); no city is built.

const MapCache := preload("res://tests/city_map_cache.gd")
const RecordingShadowDrawer := preload("res://tests/recording_shadow_drawer.gd")
const FakeRoofShadows := preload("res://tests/fake_roof_shadows.gd")
const ShadeReads := preload("res://tests/shade_reads.gd")

func run(t: TestRunner) -> void:
	await _test_a_single_rectangle_casts_the_read_shape(t)
	await _test_two_edge_joined_buildings_shade_as_one_with_no_seam(t)
	await _test_a_disjoint_building_is_unaffected_by_a_neighbour(t)
	await _test_the_chunks_are_a_partition_of_the_tile_sets(t)
	await _test_a_chunk_holds_only_its_own_tiles(t)
	await _test_resident_geometry_matches_the_complete_union(t)
	await _test_what_falls_from_a_roof_darkens_no_shaded_ground_twice(t)
	await _test_what_falls_is_drawn_by_the_chunk_it_lies_in(t)
	await _test_a_roof_furnished_anew_is_asked_again(t)

## What a non-streamed `BuildingShadows` over `rects` has every chunk draw once a frame has passed:
## `{"full": [...], "triangles": [...]}`, every chunk's tiles together, and `"chunks"`, each chunk's
## tiles and the patch (`"key"`) its node is named for.
func _drawn_over(t: TestRunner, rects: Array[Rect2i]) -> Dictionary:
	var drawer := RecordingShadowDrawer.new()
	var shadows := BuildingShadows.new()
	shadows.use_grid(TileGrid.even())
	shadows.draw_through(drawer)
	shadows.set_buildings(rects)
	t.add_child(shadows)
	await t.get_tree().process_frame
	var full: Array[Vector2i] = []
	var triangles: Array[Vector2i] = []
	var chunks: Array[Dictionary] = []
	for entry in drawer.shown():
		full.append_array(entry.full)
		triangles.append_array(entry.triangles)
		# The chunk's own name carries the patch it is filed under ("Chunk<x>_<y>").
		var parts := String(entry.canvas.name).trim_prefix("Chunk").split("_")
		chunks.append({"full": entry.full, "triangles": entry.triangles,
				"key": Vector2i(int(parts[0]), int(parts[1]))})
	shadows.free()
	return {"full": full, "triangles": triangles, "chunks": chunks}

## Streamed shadows, each chunk's tiles worked out from the footprints near it alone, shade what the
## whole city's union shades, across every chunk seam. What each chunk shades is read off a
## recording drawer handed through the call the city hands its own through
## (`BuildingShadows.draw_through()`), once every chunk of the city is prepared (`update_view()`, which the
## residency calls) and drawn.
##
## Which tiles a shadow may fall on is asked through `BuildingShadows.use_falls_on()`, the filter the city
## hands in for a task scene's stretch; here it lets every tile through and counts the tiles it is
## asked about. A tile is asked about only when shadow tiles are worked out, so streamed shadows
## handed their footprints ask about none until a view prepares a chunk.
func _test_resident_geometry_matches_the_complete_union(t: TestRunner) -> void:
	var map := MapCache.of(4242)
	var whole_drawn: Dictionary = await _drawn_over(t, map.building_lots())
	var expected := {}
	for entry: Dictionary in whole_drawn.chunks:
		var tiles: Array[Vector2i] = []
		tiles.append_array(entry.full)
		tiles.append_array(entry.triangles)
		if tiles.is_empty():
			continue
		expected[entry.key] = entry
	var drawer := RecordingShadowDrawer.new()
	var asked := [0]
	var shadows := BuildingShadows.new()
	shadows.use_grid(map.grid())
	shadows.draw_through(drawer)
	shadows.use_falls_on(func(_tile: Vector2i) -> bool:
		asked[0] += 1
		return true)
	shadows.stream_in_chunks()
	shadows.set_buildings(map.building_lots())
	t.check(shadows.get_child_count() == 0 and asked[0] == 0,
			"streaming keeps footprint facts without working out or preparing distant shadows"
					+ " (%d tiles asked about)" % asked[0])
	t.add_child(shadows)
	var whole := Rect2(Vector2.ZERO, map.world_size()).grow(
			BuildingShadows.CHUNK_TILES * float(Tuning.TILE_SIZE))
	shadows.update_view(whole, whole)
	await t.get_tree().process_frame
	# Each drawn chunk's tiles, filed under the chunk the first of them falls in; a chunk with
	# nothing to shade is drawn with nothing.
	var drawn := {}
	var shading := 0
	for entry in drawer.shown():
		var tiles: Array[Vector2i] = []
		tiles.append_array(entry.full)
		tiles.append_array(entry.triangles)
		if tiles.is_empty():
			continue
		shading += 1
		var size := BuildingShadows.CHUNK_TILES
		var key := Vector2i(floori(float(tiles[0].x) / size), floori(float(tiles[0].y) / size))
		drawn[key] = entry
	t.check(shading == expected.size() and drawn.size() == expected.size(),
			"every chunk the union shades is drawn once (%d drawn, %d expected)"
					% [shading, expected.size()])
	for key: Vector2i in expected:
		var whole_tiles: Dictionary = expected[key]
		t.check(drawn.has(key), "the chunk %s the union shades is drawn" % key)
		if not drawn.has(key):
			continue
		var actual: Dictionary = drawn[key]
		t.check(_to_set(actual.full) == _to_set(whole_tiles.full),
				"streamed full shadows match the complete footprint union across chunk seams")
		t.check(_to_set(actual.triangles) == _to_set(whole_tiles.triangles),
				"streamed corner shadows match the complete footprint union across chunk seams")
	shadows.free()

## Streamed shadows over one building on tiles 10 to 13 each way, what falls from the roofs being `fell`,
## with every chunk round it prepared.
func _under_a_roof(t: TestRunner, roofs: RoofShadows, drawer: RecordingShadowDrawer) -> BuildingShadows:
	var shadows := BuildingShadows.new()
	shadows.use_grid(TileGrid.even())
	shadows.draw_through(drawer)
	shadows.stream_in_chunks()
	shadows.catch_from(roofs)
	shadows.set_buildings([Rect2i(10, 10, 4, 4)] as Array[Rect2i])
	t.add_child(shadows)
	shadows.update_view(AROUND, AROUND)
	return shadows

## Two chunks each way, in the world's coordinates.
const AROUND := Rect2(0, 0, 2 * BuildingShadows.CHUNK_TILES * float(Tuning.TILE_SIZE),
		2 * BuildingShadows.CHUNK_TILES * float(Tuning.TILE_SIZE))

func _test_what_falls_from_a_roof_darkens_no_shaded_ground_twice(t: TestRunner) -> void:
	var tile := float(Tuning.TILE_SIZE)
	var roofs := FakeRoofShadows.new()
	# From the building's south wall two tiles down, over the row its own shadow fills, and beside its
	# north-west corner, over the tile its shadow cuts on the diagonal.
	roofs.street_shade.lay(ShadeArea.corners(Rect2(11 * tile, 14 * tile, 20, 2 * tile)))
	roofs.street_shade.lay(ShadeArea.corners(Rect2(13 * tile, 14 * tile, tile, tile)))
	var drawer := RecordingShadowDrawer.new()
	var shadows := _under_a_roof(t, roofs, drawer)
	await t.get_tree().process_frame
	var fallen := ShadeArea.new()
	var full: Array[Vector2i] = []
	var corners: Array[Vector2i] = []
	for entry in drawer.shown():
		fallen.lay_area(entry.fallen as ShadeArea)
		full.append_array(entry.full)
		corners.append_array(entry.triangles)
	t.check(full.has(Vector2i(11, 14)) and corners.has(Vector2i(13, 14)),
			"the building shades the row below it, its last tile on the diagonal")
	t.check(ShadeReads.times_shaded(fallen, Vector2(11 * tile + 7.3, 14 * tile + 11.1)) == 0
			and ShadeReads.times_shaded(fallen, Vector2(11 * tile + 7.3, 15 * tile + 11.1)) == 1,
			"what falls on ground the building shades already is not drawn again; past it, it is")
	t.check(ShadeReads.times_shaded(fallen, Vector2(13 * tile + 5.3, 14 * tile + 5.1)) == 0
			and ShadeReads.times_shaded(fallen, Vector2(14 * tile - 5.3, 15 * tile - 5.1)) == 1,
			"nor on the shaded half of a corner tile; on its other half it is")
	shadows.free()
	# A stretch of a city refuses the ground past its edge.
	drawer = RecordingShadowDrawer.new()
	shadows = BuildingShadows.new()
	shadows.use_grid(TileGrid.even())
	shadows.draw_through(drawer)
	shadows.stream_in_chunks()
	shadows.use_falls_on(func(at: Vector2i) -> bool: return at.y < 15)
	shadows.catch_from(roofs)
	shadows.set_buildings([] as Array[Rect2i])
	t.add_child(shadows)
	shadows.update_view(AROUND, AROUND)
	await t.get_tree().process_frame
	var kept := ShadeArea.new()
	for entry in drawer.shown():
		kept.lay_area(entry.fallen as ShadeArea)
	t.check(not kept.is_empty() and kept.bounds().end.y <= 15 * tile + 0.1,
			"what falls lies only where a shadow may fall (%s)" % kept.bounds())
	shadows.free()

func _test_what_falls_is_drawn_by_the_chunk_it_lies_in(t: TestRunner) -> void:
	var edge := BuildingShadows.CHUNK_TILES * float(Tuning.TILE_SIZE)
	var roofs := FakeRoofShadows.new()
	roofs.street_shade.lay(ShadeArea.corners(Rect2(edge - 30, edge + 40, 60, 20)))
	var drawer := RecordingShadowDrawer.new()
	var shadows := _under_a_roof(t, roofs, drawer)
	await t.get_tree().process_frame
	var parts: Array[Rect2] = []
	for entry in drawer.shown():
		var fallen: ShadeArea = entry.fallen
		if not fallen.is_empty():
			parts.append(fallen.bounds())
	parts.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
	t.check(parts.size() == 2 and parts[0].is_equal_approx(Rect2(edge - 30, edge + 40, 30, 20))
			and parts[1].is_equal_approx(Rect2(edge, edge + 40, 30, 20)),
			"a shadow across two chunks is drawn half by each, so neither outlives its own (%s)" % [parts])
	shadows.free()

## Nothing on a roof moves, so a chunk is worked out once; a recipe that furnishes a roof anew has every
## chunk worked out again.
func _test_a_roof_furnished_anew_is_asked_again(t: TestRunner) -> void:
	var roofs := FakeRoofShadows.new()
	roofs.street_shade.lay(ShadeArea.corners(Rect2(100, 100, 20, 20)))
	var drawer := RecordingShadowDrawer.new()
	var shadows := _under_a_roof(t, roofs, drawer)
	await t.get_tree().process_frame
	var asked := roofs.streets_asked
	for chunk in shadows.get_children():
		(chunk as CanvasItem).queue_redraw()
	shadows.update_view(AROUND, AROUND)
	await t.get_tree().process_frame
	t.check(asked > 0 and roofs.streets_asked == asked, "a chunk drawn again asks for nothing again")
	roofs.street_shade = ShadeArea.new()
	shadows.prepare_again()
	shadows.update_view(AROUND, AROUND)
	await t.get_tree().process_frame
	var left := drawer.shown().filter(func(entry: Dictionary) -> bool:
			return not (entry.fallen as ShadeArea).is_empty())
	t.check(roofs.streets_asked > asked and not drawer.shown().is_empty() and left.is_empty(),
			"what was taken off a roof leaves no shadow on the street")
	shadows.free()

## The exact reading of the shape the entry gives: a band along the bottom edge one tile past the
## western corner, a band up the western edge stopping one tile short of the top, and a triangle
## under the south-eastern corner alone — nothing at the top of the western band.
func _test_a_single_rectangle_casts_the_read_shape(t: TestRunner) -> void:
	var rect := Rect2i(5, 5, 3, 4) # columns 5..7, rows 5..8 (x0=5, x1=7, y0=5, y1=8)
	var tiles: Dictionary = await _drawn_over(t, [rect])
	var full := _to_set(tiles.full)
	var expected_bottom := [Vector2i(4, 9), Vector2i(5, 9), Vector2i(6, 9)]
	for tile: Vector2i in expected_bottom:
		t.check(full.has(tile), "the bottom band shades %s, one tile past the western corner" % tile)
	var expected_west := [Vector2i(4, 6), Vector2i(4, 7), Vector2i(4, 8), Vector2i(4, 9)]
	for tile: Vector2i in expected_west:
		t.check(full.has(tile), "the western band shades %s" % tile)
	t.check(not full.has(Vector2i(7, 9)),
			"the bottom band stops one tile short of the eastern corner, where the triangle takes over")
	t.check(not full.has(Vector2i(4, 5)),
			"the western band stops one tile short of the top — no shadow at the top of the band")
	t.check(full.size() == expected_bottom.size() + expected_west.size() - 1,
			"the bottom and western bands meet at exactly one shared tile and nowhere else grows a full tile")
	var triangles := _to_set(tiles.triangles)
	t.check(triangles.size() == 1 and triangles.has(Vector2i(7, 9)),
			"only the tile under the south-eastern corner is a half-shaded triangle")

## Two buildings sharing a north-south edge — the second immediately east of the first, same rows —
## merge into one 6-wide union. The player's own contract: nothing is shaded where they touch, and
## the union shades as one rectangle rather than each building shading its neighbour's own wall.
func _test_two_edge_joined_buildings_shade_as_one_with_no_seam(t: TestRunner) -> void:
	var west := Rect2i(5, 5, 3, 4) # columns 5..7, so a lone west would put its own corner
			# triangle at (7, 9) — see `_test_a_single_rectangle_casts_the_read_shape`.
	var east := Rect2i(8, 5, 3, 4) # columns 8..10, sharing the seam at column 7/8
	var joined: Dictionary = await _drawn_over(t, [west, east])
	var solo: Dictionary = await _drawn_over(t, [Rect2i(5, 5, 6, 4)]) # the same 6-wide union, one rect
	t.check(_to_set(joined.full) == _to_set(solo.full),
			"two edge-joined buildings shade exactly as their merged union would")
	t.check(_to_set(joined.triangles) == _to_set(solo.triangles),
			"two edge-joined buildings put the corner triangle where the merged union would")
	# The seam itself never grows a shadow: `west`'s own corner triangle at (7, 9) is not a corner
	# once `east` continues the building past it, and joins the continuous bottom band instead.
	t.check(not _to_set(joined.triangles).has(Vector2i(7, 9)),
			"the join swallows west's own corner triangle rather than keeping it beside east's")
	t.check(_to_set(joined.full).has(Vector2i(7, 9)),
			"what was west's own corner triangle is now part of the merged union's continuous band")
	t.check(_to_set(joined.triangles).has(Vector2i(10, 9)),
			"the merged union's own corner triangle sits under its actual south-eastern corner")

## A building far from any other casts its own shadow untouched by a neighbour it does not touch —
## the two footprints' shadows are simply the union of what each would cast alone.
func _test_a_disjoint_building_is_unaffected_by_a_neighbour(t: TestRunner) -> void:
	var near := Rect2i(0, 0, 2, 2)
	var far := Rect2i(20, 20, 2, 2)
	var combined: Dictionary = await _drawn_over(t, [near, far])
	var near_alone: Dictionary = await _drawn_over(t, [near])
	var far_alone: Dictionary = await _drawn_over(t, [far])
	var expected_full := _to_set(near_alone.full)
	for tile: Vector2i in _to_set(far_alone.full):
		expected_full[tile] = true
	t.check(_to_set(combined.full) == expected_full,
			"two buildings that do not touch each shade exactly as they would alone")

# -------------------------------------------------------------------- the chunks ---
# The shadows are drawn by one `CanvasItem` per patch of city rather than one for the whole of it,
# so the renderer's own rect culling drops the off-screen ones — see `BuildingShadows`' class doc.
# The picture may not move a pixel for it, and what makes that true is that the split is a
# **partition**: every tile `compute()` produced is drawn by exactly one chunk, and none is drawn
# twice. A dropped tile is a shadow that silently stops being drawn and a duplicated one is a tile
# shaded twice over, and nothing else in a frame would report either.

## Buildings scattered far enough apart to land in several chunks, and one straddling a chunk
## boundary so the split is actually exercised rather than handed a set that fits in one.
func _spread_out_buildings() -> Array[Rect2i]:
	return [
		Rect2i(1, 1, 4, 4),
		Rect2i(BuildingShadows.CHUNK_TILES - 2, 3, 5, 3), # straddles the first vertical boundary
		Rect2i(3, BuildingShadows.CHUNK_TILES * 2 + 1, 6, 4),
		Rect2i(BuildingShadows.CHUNK_TILES * 3, BuildingShadows.CHUNK_TILES * 3, 7, 7),
	]

func _test_the_chunks_are_a_partition_of_the_tile_sets(t: TestRunner) -> void:
	var drawn: Dictionary = await _drawn_over(t, _spread_out_buildings())
	var by_chunk: Array = drawn.chunks
	t.check(by_chunk.size() > 1,
			"the buildings were spread over more than one chunk (%d)" % by_chunk.size())
	# The partition is judged against the same footprints drawn as one chunk would hold them:
	# every tile appears once across the chunks, so the set is as large as the list of them.
	var drawn_full: Array[Vector2i] = drawn.full
	var drawn_triangles: Array[Vector2i] = drawn.triangles
	t.check(_to_set(drawn_full).size() == drawn_full.size(),
			"no full tile is drawn by more than one chunk (%d tiles)" % drawn_full.size())
	t.check(_to_set(drawn_triangles).size() == drawn_triangles.size(),
			"no corner triangle is drawn by more than one chunk (%d tiles)" % drawn_triangles.size())
	# And none is dropped: each building, drawn alone, shades tiles that are all among the whole's.
	var whole_full := _to_set(drawn_full)
	var whole_triangles := _to_set(drawn_triangles)
	for rect in _spread_out_buildings():
		var alone: Dictionary = await _drawn_over(t, [rect])
		for tile: Vector2i in alone.full:
			t.check(whole_full.has(tile), "%s, shaded by %s alone, is drawn in the whole" % [tile, rect])
		for tile: Vector2i in alone.triangles:
			t.check(whole_triangles.has(tile),
					"%s, a corner of %s alone, is drawn in the whole" % [tile, rect])

## Each chunk's tiles are the patch it actually covers, which is what makes the renderer's rect
## culling correct: a tile drawn by an item whose rect is somewhere else would come and go with the
## wrong patch of city.
func _test_a_chunk_holds_only_its_own_tiles(t: TestRunner) -> void:
	var drawn: Dictionary = await _drawn_over(t, _spread_out_buildings())
	var size := BuildingShadows.CHUNK_TILES
	var checked := 0
	for entry: Dictionary in drawn.chunks:
		var all: Array[Vector2i] = []
		all.append_array(entry.full)
		all.append_array(entry.triangles)
		if all.is_empty():
			continue
		for tile in all:
			checked += 1
			t.check(Vector2i(floori(float(tile.x) / size), floori(float(tile.y) / size)) == entry.key,
					"%s is drawn by the chunk filed under its own patch, %s" % [tile, entry.key])
	t.check(checked > 0, "there were tiles to ask about (%d)" % checked)

func _to_set(tiles: Array[Vector2i]) -> Dictionary:
	var set := {}
	for tile in tiles:
		set[tile] = true
	return set
