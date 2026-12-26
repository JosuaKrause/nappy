extends RefCounted
## What the ground's sheet takes off the baked `ground` page (`GroundLayers`, `assets/ground_tileset.tres`, `GroundKit`): the
## authored tile set holds no picture and names regions, the page holds exactly what is drawn from it, every source is its
## region pixel for pixel at its own size, all on one texture, and a second build is the same.
##
## The reference is read from the page by region name and never through the compositor. The page and the tile set are the
## game's: which picture a source gets is what is held here. The grass, which is composed, is
## `tests/test_ground_layers.gd`'s.

const AUTHORED_GROUND: TileSet = preload("res://assets/ground_tileset.tres")
const BakedRegions := preload("res://tests/baked_regions.gd")
const LAYERS := "tiles/layers/"

var recipe := GroundRecipe.new()
var atlas := AtlasLibrary.new()

func run(t: TestRunner) -> void:
	_test_the_page_holds_what_is_drawn_from_it(t)
	_test_every_source_is_its_region_on_one_sheet(t)
	_test_a_second_build_is_the_same(t)

## Each source that is one whole region, by its id: the authored ones the recipe composes nothing for, and the family's.
func _whole_sources() -> Dictionary:
	var composed: Dictionary = {} if AtlasTable.baked().bake_mode() == "svg" else recipe.manifest().get("source_bases", {})
	var found := {}
	for index in AUTHORED_GROUND.get_source_count():
		var id := AUTHORED_GROUND.get_source_id(index)
		if not composed.has(str(id)):
			found[id] = StringName(AUTHORED_GROUND.get_source(id).resource_name)
	for picture in GroundKit.names():
		found[GroundKit.source_of(picture)] = StringName(GroundKit.FOLDER + picture)
	return found

func _test_the_page_holds_what_is_drawn_from_it(t: TestRunner) -> void:
	var wanted := {}
	for region: StringName in _whole_sources().values():
		wanted[region] = true
	if AtlasTable.baked().bake_mode() != "svg":
		for key: String in ["bases", "components"]:
			for file: String in (recipe.manifest()[key] as Dictionary).values():
				wanted[StringName(LAYERS + file.trim_suffix(".png"))] = true
	var held := {}
	for region: StringName in BakedRegions.on(GroundLayers.ATLAS_GROUP):
		held[region] = true
	var extra := held.keys().filter(func(region: StringName) -> bool: return not wanted.has(region))
	var absent := wanted.keys().filter(func(region: StringName) -> bool: return not held.has(region))
	t.check(wanted.size() > GroundKit.names().size(), "there were pictures to ask for (%d)" % wanted.size())
	t.check(extra.is_empty(), "the ground's page carries nothing the ground does not draw (%s)" % [extra])
	t.check(absent.is_empty(), "and everything it does (missing: %s)" % [absent])

func _test_every_source_is_its_region_on_one_sheet(t: TestRunner) -> void:
	var page := atlas.page_image(GroundLayers.ATLAS_GROUP)
	var composed := GroundLayers.build_tile_set(AUTHORED_GROUND, recipe, atlas)
	var sources := _whole_sources()
	var sheet: Texture2D = null
	var wrong: Array[StringName] = []
	for id: int in sources:
		var source := composed.get_source(id) as TileSetAtlasSource if composed.has_source(id) else null
		if source == null or not source.has_tile(Vector2i.ZERO):
			wrong.append(sources[id])
			continue
		sheet = source.texture if sheet == null else sheet
		var drawn := source.texture.get_image().get_region(source.get_tile_texture_region(Vector2i.ZERO))
		var region := page.get_region(AtlasTable.baked().region_rect(sources[id] as StringName))
		if id == GroundTiles.MOUNTAIN:  # the mountain further up is the part of its foot's picture that is over the wall
			region = region.get_region(Rect2i(Vector2i.ZERO, drawn.get_size()))
		if source.texture != sheet or drawn.get_size() != region.get_size() or drawn.get_data() != region.get_data():
			wrong.append(sources[id])
	t.check(wrong.is_empty(), "every source is its own region, whole and on the one sheet (wrong: %s)" % [wrong])
	for picture in GroundKit.names():
		if Vector2(AtlasTable.baked().region_rect(StringName(GroundKit.FOLDER + picture)).size) != GroundKit.size_of(picture):
			wrong.append(picture)
	t.check(wrong.is_empty(), "and the family's table says each picture's size (wrong: %s)" % [wrong])

func _test_a_second_build_is_the_same(t: TestRunner) -> void:
	var sheets: Array[PackedByteArray] = []
	for build in 2:
		var composed := GroundLayers.build_tile_set(AUTHORED_GROUND, recipe, atlas)
		sheets.append((composed.get_source(GroundTiles.ROAD) as TileSetAtlasSource).texture.get_image().get_data())
	t.check(sheets[0] == sheets[1], "a repaint composes the same sheet, so nothing adds up from day to day")
