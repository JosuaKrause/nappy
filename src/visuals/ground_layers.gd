class_name GroundLayers
extends RefCounted
## Builds the ground's presentation TileSet out of the baked `ground` page, once per repaint.
##
## **Every picture comes out of one image, and one image goes back to the GPU.**
## `AtlasLibrary.page_image(ATLAS_GROUP)`, on the library the city hands in, is read once per
## build; every picture is a `get_region()` of it. Nothing here loads a picture from disk and nothing
## reads a texture back from the GPU per picture.
##
## The sheet holds three kinds of source:
##
## - the ones `assets/ground_tileset.tres` lists, each drawn whole off the page under the region name it carries: the
##   floors of the modelled family at their own size, and the tiles that are drawn as SVGs;
## - the grass, whose eight sparse variants are composed here from a base and three clumps
##   (`assets/ground_layers.json`). An `--svg` bake's page carries the grass whole and composes nothing;
## - every picture of the modelled family (`GroundKit`), under its own source, and the tinted twin of each curb.
##
## **The composition stays at runtime**, the grass and the route curbs' tint, so there is variety without a huge page
## (PLAYTEST-108).

## How far a route curbstone's own pixels are blended toward `Palette.ROUTE_KERB_TINT`: a hint under the threshold of
## being noticed as one (PLAYTEST-75), on the three px of the stone along the road (`GroundKit.tinted_part()`).
## Alpha zero turns the cast off.
const ROUTE_KERB_TINT_ALPHA := 0.45
## The region prefix the manifest's component filenames sit under: a manifest naming
## `grass_base.png` means the region `tiles/layers/grass_base`.
const LAYER_REGION_ROOT := "tiles/layers/"
## The baked page every ground picture is a region of. Held from startup by `main.gd`, so reading
## it here never touches the disk in a played frame.
const ATLAS_GROUP := &"ground"

const TILE_SIZE := Vector2i(32, 32)
const GRASS_SOURCE_ID := 12
const FOREST_SOURCE_ID := 17
const GRASS_VARIANTS := 8

# ------------------------------------------------------------------ the build ---

## Duplicates `authored` and gives every static source its picture from the baked page, then adds the sources of the
## modelled family. Water is not in this composed static sheet: SceneryWater draws it from the harbor's live pictures.
##
## A picture the page does not carry is a `push_error` naming the source and what was missing, and that source keeps no
## tiles: the test gate is red for an engine error.
static func build_tile_set(authored: TileSet, recipe: GroundRecipe, atlas: AtlasLibrary) -> TileSet:
	if authored == null:
		return null
	var started := Time.get_ticks_usec()
	var page := atlas.page_image(ATLAS_GROUP)
	if page == null:
		push_error("The baked '%s' page did not read back; the ground cannot be composed"
				% ATLAS_GROUP)
		return null
	var manifest := _layer_recipe(recipe)
	if manifest.is_empty() and AtlasTable.baked().bake_mode() != "svg":
		# The recipe said what a default bake's page holds, so without it nothing can be composed
		# and nothing whole is on the page to draw instead. Stopping here says that once;
		# continuing would say it again for each source and bury the reason.
		push_error("The ground composition recipe %s did not load; a default bake's page carries "
				% GroundRecipe.PATH + "no whole tile to draw instead, so the ground cannot be composed")
		return null
	var result := authored.duplicate(true) as TileSet
	var source_bases: Dictionary = manifest.get("source_bases", {})
	# Built once and shared by both grass sources, exactly as the authored TileSet shares one
	# picture between two source ids — `_upload_one_sheet` places a shared image once. An `--svg`
	# bake composes nothing, so there is no grass atlas to build there.
	var grass_missing: Array[String] = []
	var grass: Image = null
	if not manifest.is_empty():
		grass = _grass_atlas(manifest, page, grass_missing)
	var pictures: Dictionary = {}
	# One image for each region, so that two sources naming one picture are laid down once.
	var read: Dictionary[String, Image] = {}
	for source_index in result.get_source_count():
		var source_id := result.get_source_id(source_index)
		var source := result.get_source(source_id) as TileSetAtlasSource
		if source == null:
			continue
		var picture: Image = null
		if source_bases.has(str(source_id)):
			picture = grass
			if picture == null:
				push_error("Ground source %d ('%s') cannot be composed: the baked '%s' page is "
						% [source_id, source.resource_name, ATLAS_GROUP]
						+ "missing %s" % ", ".join(grass_missing))
				continue
		else:
			if not read.has(source.resource_name):
				read[source.resource_name] = _source_image(page, source)
			picture = read[source.resource_name]
			if picture == null:
				# A membership mistake rather than an unfinished art drop.
				push_error("Ground source %d names '%s', which is not a region of the baked "
						% [source_id, source.resource_name] + "'%s' page" % ATLAS_GROUP)
				continue
		pictures[source_id] = picture
	_add_the_family(result, page, pictures)
	_upload_one_sheet(result, pictures, started, atlas)
	return result

## The composition recipe, or `{}` for "compose nothing and draw the authored tiles".
##
## An SVG bake is the second case, and the only one: its page carries each tile as its author drew
## it, markings included, so composing a kerb over a paving base there would draw the kerb twice.
## In a default bake the recipe is what the page was baked around, so a missing or unusable one is
## an error rather than a quiet `{}` — the whole tiles it composes are not on that page.
static func _layer_recipe(recipe: GroundRecipe) -> Dictionary:
	if AtlasTable.baked().bake_mode() == "svg":
		return {}
	var manifest := recipe.manifest()
	if manifest.is_empty() or int(manifest.get("tile_size", 0)) != TILE_SIZE.x:
		push_error("The ground composition recipe %s is missing, unreadable or not a version 1 "
				% GroundRecipe.PATH + "recipe at %dpx tiles" % TILE_SIZE.x)
		return {}
	return manifest

## Lays every picture into one image, uploads that image once, and points every source at it.
##
## **Every tile coordinate still lands on its own tile, and that is what `margins` is for.** A
## source's grid is read from `margins` at `texture_region_size` steps with `separation` between
## them; only the first of those is set here, to wherever this source's picture was laid down, so
## a painter asking for cell (3,0) gets the fourth 32px cell of that source's own picture. The
## texture is assigned before the margin and the tiles are created last, because a tile can only
## be created where the texture currently set actually has room for it.
##
## **How many cells a source has is its picture's own width**: the grass atlas is eight tiles wide, and every other picture
## is one cell of its own size. That is why the authored TileSet declares no tiles at all.
##
## **One upload, synchronous, not a `WorkerThreadPool` task.** This runs inside `build_tile_set()`,
## which is called before the first day is drawn and again at each day's repaint, and a `TileSet`
## has no "until it is ready" state to draw from in the meantime. Its cost is a `texture` line in
## the run log for exactly that reason, written through the atlas library it was built from
## (`AtlasLibrary.note()`), where the page lines it sits beside go.
##
## Two source ids sharing one picture — grass and forest, the mountain and its foot — are laid down once and given the same
## margin, since the authored TileSet is allowed to give two ids the same art.
static func _upload_one_sheet(tile_set: TileSet, pictures: Dictionary, started: int,
		atlas: AtlasLibrary) -> void:
	var ids: Array[int] = []
	for source_id: int in pictures.keys():
		ids.append(source_id)
	ids.sort()
	var placement_of: Dictionary = {}
	var of_image: Dictionary = {}
	var images: Array[Image] = []
	var sizes: Array[Vector2i] = []
	for source_id in ids:
		var picture: Image = pictures[source_id]
		if not of_image.has(picture):
			of_image[picture] = images.size()
			images.append(picture)
			sizes.append(picture.get_size())
		placement_of[source_id] = of_image[picture]
	if images.is_empty():
		return
	# The same packer the bake uses, so the ground has one idea of "fits" and the milestone's own
	# runtime packer has one consumer fewer.
	var layout := AtlasLibrary.plan(sizes)
	var sheet_size: Vector2i = layout["size"]
	if not layout["fits"]:
		push_error("The composed ground is %s, over the %dpx phone-safe canvas side"
				% [sheet_size, AtlasLibrary.MAX_ATLAS_SIDE])
		return
	var regions: Array = layout["regions"]
	var sheet := Image.create(sheet_size.x, sheet_size.y, false, Image.FORMAT_RGBA8)
	for index in images.size():
		var picture: Image = images[index]
		sheet.blit_rect(picture, Rect2i(Vector2i.ZERO, picture.get_size()),
				(regions[index] as Rect2i).position)
	var shared := ImageTexture.create_from_image(sheet)
	for source_id in ids:
		var source := tile_set.get_source(source_id) as TileSetAtlasSource
		if source == null:
			continue
		var picture: Image = pictures[source_id]
		# Off before the texture is set: padded, each source keeps a texture of its own as big as the sheet's rest, which
		# only a `TileMapLayer` draws from, and the regions draw the sheet itself (`SceneryRegion`).
		source.use_texture_padding = false
		source.texture = shared
		source.margins = (regions[placement_of[source_id]] as Rect2i).position
		for cell in picture.get_width() / source.texture_region_size.x:
			source.create_tile(Vector2i(cell, 0))
	atlas.note("texture", "ground composed: %d sources over %d pictures into %dx%d in %.1f ms"
			% [ids.size(), images.size(), sheet_size.x, sheet_size.y,
			(Time.get_ticks_usec() - started) / 1000.0])

# ---------------------------------------------------------------- the picture ---

## Returns the atlas coordinate selected for a ground cell. The source ID stays the map's own ID;
## a grass source has visual-only atlas cells, so its clumps can vary by city seed and coordinate.
static func atlas_coords_for(source_id: int, city_seed: int, tile: Vector2i,
		tile_set: TileSet) -> Vector2i:
	if source_id in [GRASS_SOURCE_ID, FOREST_SOURCE_ID]:
		var grass := tile_set.get_source(source_id) as TileSetAtlasSource
		# The question is whether the variation cells were actually created, asked of the source's
		# own tiles rather than of its texture's width: every source shares one sheet, so a width is
		# the whole ground's and says nothing about this source at all.
		if grass == null or not grass.has_tile(Vector2i(GRASS_VARIANTS - 1, 0)):
			return Vector2i.ZERO
		return Vector2i(posmod(hash("grass:%d:%d:%d" % [city_seed, tile.x, tile.y]), GRASS_VARIANTS), 0)
	return Vector2i.ZERO

## Adds a source for each picture of the modelled family (`GroundKit`), one cell as big as the picture, and one for each
## curb with the route's yellow on it, and hands their pictures to the sheet.
static func _add_the_family(tile_set: TileSet, page: Image, pictures: Dictionary) -> void:
	for picture in GroundKit.names():
		var image := _region_image(page, StringName(GroundKit.FOLDER + picture))
		if image == null:
			push_error("The ground's picture '%s' is not a region of the baked '%s' page" % [picture, ATLAS_GROUP])
			continue
		_add_source(tile_set, GroundKit.source_of(picture), image, pictures)
		if GroundKit.tinted_source_of(picture) != GroundKit.source_of(picture):
			_add_source(tile_set, GroundKit.tinted_source_of(picture),
					_tinted(image, GroundKit.tinted_part(picture)), pictures)

static func _add_source(tile_set: TileSet, source_id: int, image: Image, pictures: Dictionary) -> void:
	var source := TileSetAtlasSource.new()
	source.texture_region_size = image.get_size()
	tile_set.add_source(source, source_id)
	pictures[source_id] = image

## The eight sparse grass variants over the shared soft base, or null with what was missing
## appended to `missing` — the grass and forest sources have no whole tile on a default bake's page.
static func _grass_atlas(manifest: Dictionary, page: Image, missing: Array[String]) -> Image:
	var base := _base_image("grass", manifest, page)
	if base == null:
		missing.append("the base 'grass'")
		return null
	var feature_names: Array = manifest.get("grass_features", [])
	if feature_names.is_empty():
		missing.append("the recipe's list of grass features")
		return null
	var features: Array[Image] = []
	for feature_name_value: Variant in feature_names:
		var feature := _component_image(str(feature_name_value).trim_suffix(".png"), manifest, page)
		if feature == null:
			missing.append("the grass feature '%s'" % feature_name_value)
			return null
		features.append(feature)
	var atlas := Image.create(TILE_SIZE.x * GRASS_VARIANTS, TILE_SIZE.y, false, Image.FORMAT_RGBA8)
	for variant in GRASS_VARIANTS:
		var tile := _grass_variant(base, features, variant)
		atlas.blit_rect(tile, Rect2i(Vector2i.ZERO, TILE_SIZE), Vector2i(variant * TILE_SIZE.x, 0))
	return atlas

static func _grass_variant(base: Image, features: Array[Image], variant: int) -> Image:
	var result := base.duplicate() as Image
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("grass-variant:%d" % variant)
	var count := variant % 3
	for index in count:
		var feature: Image = features[rng.randi_range(0, features.size() - 1)]
		var visible := feature.get_used_rect()
		if not visible.has_area():
			continue
		# Whole clumps stay inside their cell; clipping a feature at its own edge reads as noise.
		var max_at := TILE_SIZE - visible.size
		var at := Vector2i(rng.randi_range(0, max_at.x), rng.randi_range(0, max_at.y))
		result.blend_rect(feature, visible, at)
	return result

# --------------------------------------------------------------- off the page ---

## The picture `source` was authored with, read off the page.
##
## **`resource_name` on each `TileSetAtlasSource` in `assets/ground_tileset.tres` is its picture's
## region name**, which is how that file names a picture at all now that it references no texture:
## a `.tres` can only carry tiles for a source that already has a texture, and the texture is the
## composed sheet, which does not exist until `_upload_one_sheet()`.
##
static func _source_image(page: Image, source: TileSetAtlasSource) -> Image:
	return _region_image(page, StringName(source.resource_name))

## One region of the page as its own image, or null where the bake does not carry that name.
static func _region_image(page: Image, name: StringName) -> Image:
	if name.is_empty() or not AtlasTable.baked().has_region(name):
		return null
	var rect := AtlasTable.baked().region_rect(name)
	if not rect.has_area() or not Rect2i(Vector2i.ZERO, page.get_size()).encloses(rect):
		return null
	return page.get_region(rect)

static func _base_image(name: String, manifest: Dictionary, page: Image) -> Image:
	var bases: Dictionary = manifest.get("bases", {})
	return _layer_image(str(bases.get(name, "")), page)

static func _component_image(name: String, manifest: Dictionary, page: Image) -> Image:
	var components: Dictionary = manifest.get("components", {})
	return _layer_image(str(components.get(name, "")), page)

## A manifest filename (`grass_base.png`) is the leaf of the SVG it was drawn from
## (`art/tiles/layers/grass_base.svg`), and the region is that path's own name. A component the
## bake does not carry, or one that is not a whole tile, answers null, and its caller names it in
## the error that source fails with.
static func _layer_image(filename: String, page: Image) -> Image:
	if filename.is_empty():
		return null
	var name := StringName(LAYER_REGION_ROOT + filename.trim_suffix(".png"))
	var image := _region_image(page, name)
	return image if image != null and image.get_size() == TILE_SIZE else null

# ----------------------------------------------------------------- the tinting ---

## `image` with every pixel of `part` that has any of the drawing in it blended toward `Palette.ROUTE_KERB_TINT`
## by `ROUTE_KERB_TINT_ALPHA`, keeping each pixel's own alpha.
static func _tinted(image: Image, part: Rect2i) -> Image:
	var result := image.duplicate() as Image
	for y in range(part.position.y, part.end.y):
		for x in range(part.position.x, part.end.x):
			var pixel := image.get_pixel(x, y)
			if pixel.a > 0.0:
				result.set_pixel(x, y, _tinted_pixel(pixel))
	return result

static func _tinted_pixel(pixel: Color) -> Color:
	var blended := pixel.lerp(Palette.ROUTE_KERB_TINT, ROUTE_KERB_TINT_ALPHA)
	blended.a = pixel.a
	return blended
