extends RefCounted
## How the ground's one sheet is composed (`GroundLayers`): the grass's sparse variants from a base and three clumps, the
## tinted twin of each curb of the modelled family, which is the stone along the road alone, and the recipe that is read once.
##
## That each source is the page's own picture is `tests/test_atlas_ground.gd`'s. The page is the baked one: what is composed
## from it is the art itself. An `--svg` bake composes no grass, so its checks stand down there.

const AUTHORED_GROUND: TileSet = preload("res://assets/ground_tileset.tres")
## The region prefix a manifest component filename sits under — see
## `GroundLayers.LAYER_REGION_ROOT`, which applies the same one rule.
const LAYER_REGION_ROOT := "tiles/layers/"

## The recipe every build here composes from, as a city is handed one.
var recipe := GroundRecipe.new()
## The library every build here reads its page through, fresh for this suite.
var atlas := AtlasLibrary.new()

func run(t: TestRunner) -> void:
	_test_sparse_grass_selection_is_stable_and_varied(t)
	_test_the_grass_atlas_scatters_whole_features_over_one_base(t)
	_test_a_tinted_curb_is_yellow_along_the_road_alone(t)
	_test_the_recipe_is_read_from_disk_once(t)
	_test_no_source_keeps_a_copy_of_the_sheet(t)

func _test_sparse_grass_selection_is_stable_and_varied(t: TestRunner) -> void:
	var tile_set := TileSet.new()
	var grass := TileSetAtlasSource.new()
	grass.texture_region_size = GroundLayers.TILE_SIZE
	var image := Image.create(GroundLayers.TILE_SIZE.x * GroundLayers.GRASS_VARIANTS,
			GroundLayers.TILE_SIZE.y, false, Image.FORMAT_RGBA8)
	grass.texture = ImageTexture.create_from_image(image)
	for variant in GroundLayers.GRASS_VARIANTS:
		grass.create_tile(Vector2i(variant, 0))
	tile_set.add_source(grass, GroundLayers.GRASS_SOURCE_ID)
	var first := GroundLayers.atlas_coords_for(GroundLayers.GRASS_SOURCE_ID, 4242, Vector2i(3, 5), tile_set)
	var second := GroundLayers.atlas_coords_for(GroundLayers.GRASS_SOURCE_ID, 4242, Vector2i(3, 5), tile_set)
	t.check(first == second, "the same city seed and grass coordinate select the same atlas cell")
	var seen: Dictionary = {}
	for x in range(16):
		seen[GroundLayers.atlas_coords_for(GroundLayers.GRASS_SOURCE_ID, 4242, Vector2i(x, 5), tile_set)] = true
	t.check(seen.size() > 1, "nearby grass cells use more than one sparse feature variation")
	t.check(GroundLayers.atlas_coords_for(0, 4242, Vector2i(3, 5), tile_set) == Vector2i.ZERO,
			"non-grass sources retain their authored atlas coordinate")

## A day's repaint is a `build_tile_set()`, and it may not go back to the disk for the recipe: a
## file that moved under a running game would compose nothing and draw whole authored tiles. Two
## builds, one read: the recipe the first ask read is the very dictionary after both builds.
func _test_the_recipe_is_read_from_disk_once(t: TestRunner) -> void:
	if _page(t) == null:
		return
	var fresh_recipe := GroundRecipe.new()
	var held := fresh_recipe.manifest()
	var first := GroundLayers.build_tile_set(AUTHORED_GROUND, fresh_recipe, atlas)
	var second := GroundLayers.build_tile_set(AUTHORED_GROUND, fresh_recipe, atlas)
	t.check(first != null and second != null, "both ground builds produced a TileSet")
	t.check(is_same(fresh_recipe.manifest(), held),
			"two ground builds leave the recipe the one read the first ask made, not read again")

## A padded source keeps a texture of its own as big as what is left of the sheet, and there is a source for each picture.
func _test_no_source_keeps_a_copy_of_the_sheet(t: TestRunner) -> void:
	if _page(t) == null:
		return
	var composed := GroundLayers.build_tile_set(AUTHORED_GROUND, recipe, atlas)
	var padded := 0
	for index in composed.get_source_count():
		padded += int((composed.get_source(composed.get_source_id(index)) as TileSetAtlasSource).use_texture_padding)
	t.check(composed.get_source_count() > 0 and padded == 0, "no source of the ground is padded (%d are)" % padded)

## Every curb has a twin whose pixels differ along the road's side of the stone and nowhere else, each nearer the route's
## yellow than the plain one's, with the picture's own alpha.
func _test_a_tinted_curb_is_yellow_along_the_road_alone(t: TestRunner) -> void:
	if _page(t) == null:
		return
	var composed := GroundLayers.build_tile_set(AUTHORED_GROUND, recipe, atlas)
	var asked := 0
	for curb in GroundKit.names():
		if GroundKit.tinted_source_of(curb) == GroundKit.source_of(curb):
			continue
		var plain := _cell_image(composed.get_source(GroundKit.source_of(curb)) as TileSetAtlasSource, Vector2i.ZERO)
		var twin := _cell_image(composed.get_source(GroundKit.tinted_source_of(curb)) as TileSetAtlasSource, Vector2i.ZERO)
		var dyed := 0
		var strayed := 0
		for y in plain.get_height():
			for x in plain.get_width():
				var was := plain.get_pixel(x, y)
				var now := twin.get_pixel(x, y)
				if was == now:
					continue
				dyed += 1
				if not GroundKit.tinted_part(curb).has_point(Vector2i(x, y)) or not is_equal_approx(was.a, now.a) \
						or now.r < was.r or now.g < was.g:
					strayed += 1
		t.check(dyed > 0 and strayed == 0, "%s takes the route's yellow along the road alone (%d px, %d elsewhere)"
				% [curb, dyed, strayed])
		asked += 1
	t.check(asked > 0, "there were curbs to ask for (%d)" % asked)

## The eight grass cells share one base and differ only where a feature was scattered, and every
## feature lands whole inside its own cell — the half `tests/test_atlas_ground.gd` cannot state,
## because the scatter is its own RNG rather than something the manifest says.
func _test_the_grass_atlas_scatters_whole_features_over_one_base(t: TestRunner) -> void:
	if _svg_bake():
		return
	var page := _page(t)
	if page == null:
		return
	var composed := GroundLayers.build_tile_set(AUTHORED_GROUND, recipe, atlas)
	var grass := composed.get_source(GroundLayers.GRASS_SOURCE_ID) as TileSetAtlasSource
	var base := _layer_image(page, "grass_base.png")
	t.check(grass != null and base != null, "the grass source and its base are both available")
	if grass == null or base == null:
		return
	var distinct: Dictionary = {}
	var plain := 0
	for variant in GroundLayers.GRASS_VARIANTS:
		if not grass.has_tile(Vector2i(variant, 0)):
			t.check(false, "the grass atlas has cell %d" % variant)
			continue
		var cell := _cell_image(grass, Vector2i(variant, 0))
		t.check(cell.get_size() == GroundLayers.TILE_SIZE,
				"grass cell %d is one native 32px tile" % variant)
		distinct[cell.get_data()] = true
		if cell.get_data() == base.get_data():
			plain += 1
	t.check(distinct.size() > 1, "the grass atlas is more than one repeated cell (%d distinct)"
			% distinct.size())
	t.check(plain > 0, "at least one grass cell is the bare base, so a feature is what differs")
	t.check(plain < GroundLayers.GRASS_VARIANTS,
			"not every grass cell is the bare base, so features are actually scattered")

# ------------------------------------------------------------------ off the page ---

## Which bake the tree carries. There is no runtime override left to force the other one with: a
## page baked from the authored SVG rasters is what `tools/bake-atlases.sh --svg` writes, and the
## compositor reads that off the region table rather than off a flag.
func _svg_bake() -> bool:
	return AtlasTable.baked().bake_mode() == "svg"

func _page(t: TestRunner) -> Image:
	var page := atlas.page_image(GroundLayers.ATLAS_GROUP)
	t.check(page != null, "the baked ground page reads back as an image")
	return page

func _region_name_of(filename: String) -> StringName:
	return StringName(LAYER_REGION_ROOT + filename.trim_suffix(".png"))

## A manifest component, as a region of the page: `curbstone.png` is the picture baked under
## `tiles/layers/curbstone`, which is where the compositor takes it from too.
func _layer_image(page: Image, filename: String) -> Image:
	if filename.is_empty():
		return null
	var name := _region_name_of(filename)
	if not AtlasTable.baked().has_region(name):
		return null
	var rect := AtlasTable.baked().region_rect(name)
	if not rect.has_area() or not Rect2i(Vector2i.ZERO, page.get_size()).encloses(rect):
		return null
	var image := page.get_region(rect)
	return image if image.get_size() == GroundLayers.TILE_SIZE else null

## One cell's own pixels, wherever the upload put its source's picture in the shared sheet.
## `get_tile_texture_region()` is the engine's own answer to "where does cell (x,y) of this source
## live", built from `margins`, `texture_region_size` and `separation` — so reading through it is
## also what checks that the margin the upload wrote lands each coordinate on its own tile.
func _cell_image(source: TileSetAtlasSource, coords: Vector2i) -> Image:
	return source.texture.get_image().get_region(source.get_tile_texture_region(coords))
