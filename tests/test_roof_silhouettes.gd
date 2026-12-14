extends RefCounted
## What a thing on a roof casts on flat ground is its own picture's outline pressed along the light. The
## picture is the suite's: a stand-in for the atlas hands a page with one painted where the bake puts
## the water tank, so the shadow is checked against the outline painted.

const ShadeReads := preload("res://tests/shade_reads.gd")

## The room the painted picture has: the region the bake gives it.
const PICTURE := Building.WATER_TANK

## An atlas whose page is blank but for what the suite paints, and which counts its readings.
class PaintedAtlas extends AtlasLibrary:
	var page: Image
	var readings := 0

	func _init() -> void:
		var group := AtlasTable.baked().region_rect(PICTURE)
		page = Image.create_empty(group.end.x, group.end.y, false, Image.FORMAT_RGBA8)

	## Paints `rect` of the picture, in the picture's own pixels, at `alpha`.
	func paint(rect: Rect2i, alpha: float) -> void:
		page.fill_rect(Rect2i(rect.position + AtlasTable.baked().region_rect(PICTURE).position, rect.size),
				Color(1, 1, 1, alpha))

	## Overrides AtlasLibrary.page_image.
	func page_image(_group: StringName) -> Image:
		readings += 1
		return page

func run(t: TestRunner) -> void:
	_test_a_shadow_is_the_outline_pressed_along_the_light(t)
	_test_a_gap_in_the_picture_is_a_gap_in_the_shadow(t)
	_test_a_soft_shade_round_the_foot_casts_nothing(t)
	_test_a_duct_casts_the_ground_it_covers(t)

## A pole `wide` px wide and `tall` tall standing on the picture's bottom edge.
func _pole(atlas: PaintedAtlas, wide: int, tall: int) -> void:
	var size := AtlasTable.baked().native_size(PICTURE)
	atlas.paint(Rect2i((size.x - wide) / 2, size.y - tall, wide, tall), 1.0)

func _silhouettes(atlas: PaintedAtlas) -> RoofSilhouettes:
	var pictures: Array[StringName] = [PICTURE]
	return RoofSilhouettes.new(atlas, pictures)

func _test_a_shadow_is_the_outline_pressed_along_the_light(t: TestRunner) -> void:
	var atlas := PaintedAtlas.new()
	_pole(atlas, 8, 40)
	var silhouettes := _silhouettes(atlas)
	var shadow := silhouettes.shadow_of(PICTURE, 1.0)
	var top := RoofSilhouettes.FALL * 40.0
	t.check(ShadeReads.times_shaded(shadow, Vector2(-top, top) + Vector2(1.3, -1.6)) == 1
			and ShadeReads.times_shaded(shadow, Vector2(-top * 0.5, top * 0.5) + Vector2(1.7, 0.4)) == 1,
			"the top of a pole falls as far west as south, and all of it lies between that and the foot")
	var bounds := shadow.bounds()
	t.check(absf(bounds.position.x - (-4.0 - top)) < 1.5 and absf(bounds.end.x - 4.0) < 1.5
			and absf(bounds.end.y - top) < 1.5, "and nothing lies past it (%s)" % bounds)
	var twice := silhouettes.shadow_of(PICTURE, 1.0)
	t.check(atlas.readings == 1 and twice == shadow, "the picture is read once, however often it is asked")
	var small := _silhouettes(atlas).shadow_of(PICTURE, 0.5).bounds()
	t.check(absf(small.end.y - bounds.end.y * 0.5) < 1.5 and absf(small.size.x - bounds.size.x * 0.5) < 1.5,
			"a thing shown at half its size casts half the shadow (%s)" % small)

## Two poles with a wide gap between them cast two shadows.
func _test_a_gap_in_the_picture_is_a_gap_in_the_shadow(t: TestRunner) -> void:
	var atlas := PaintedAtlas.new()
	var size := AtlasTable.baked().native_size(PICTURE)
	atlas.paint(Rect2i(0, size.y - 20, 4, 20), 1.0)
	atlas.paint(Rect2i(size.x - 4, size.y - 20, 4, 20), 1.0)
	var shadow := _silhouettes(atlas).shadow_of(PICTURE, 1.0)
	var half := RoofSilhouettes.FALL * 10.0
	var west := Vector2(-size.x * 0.5 + 2.7 - half, half + 0.4)
	t.check(ShadeReads.times_shaded(shadow, west) == 1
			and ShadeReads.times_shaded(shadow, west + Vector2(size.x - 4, 0)) == 1
			and ShadeReads.times_shaded(shadow, west + Vector2(size.x * 0.5 - 2.0, 0)) == 0,
			"the light passes between two poles")

func _test_a_soft_shade_round_the_foot_casts_nothing(t: TestRunner) -> void:
	var size := AtlasTable.baked().native_size(PICTURE)
	var plain := PaintedAtlas.new()
	plain.paint(Rect2i(size.x / 2 - 4, size.y - 30, 8, 24), 1.0)
	var soft := PaintedAtlas.new()
	soft.paint(Rect2i(0, size.y - 10, size.x, 10), 0.25)
	soft.paint(Rect2i(size.x / 2 - 4, size.y - 30, 8, 24), 1.0)
	var bounds := _silhouettes(soft).shadow_of(PICTURE, 1.0).bounds()
	t.check(bounds.is_equal_approx(_silhouettes(plain).shadow_of(PICTURE, 1.0).bounds()),
			"a soft shade painted round a foot casts no shadow")
	t.check(absf(bounds.position.y + 6.0 + RoofSilhouettes.DEPTH) < 1.5,
			"and the shadow starts where the solid picture stands (%s)" % bounds)

func _test_a_duct_casts_the_ground_it_covers(t: TestRunner) -> void:
	var atlas := PaintedAtlas.new()
	var silhouettes := _silhouettes(atlas)
	var along := silhouettes.shadow_of(PICTURE, 1.0, 3).bounds()
	var up := silhouettes.shadow_of(PICTURE, 1.0, 12).bounds()
	var fall := RoofSilhouettes.FALL * RoofSilhouettes.DUCT_HEIGHT
	t.check(absf(along.end.x - 16.0) < 0.1 and absf(along.position.x - (-16.0 - fall)) < 0.1,
			"a run from west to east casts from one end of its cell to past the other (%s)" % along)
	t.check(absf(up.position.y + 32.0) < 0.1 and up.size.x < along.size.x,
			"a run from north to south casts the length of its cell, as narrow as it is (%s)" % up)
	t.check(atlas.readings == 0, "and neither asks for a picture")
