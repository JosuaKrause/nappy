extends RefCounted
## What the artwork owes the game, asked of the pixels the game actually draws.
##
## **The pixels come off the baked page, because there is nowhere else to get them.** The authoring
## sources live under `art/`, which the engine ignores, so nothing here loads a picture: each
## region is read out of `AtlasLibrary.page_image()` with `Image.get_region()`, which is the same
## rectangle `AtlasLibrary.region()` hands a draw call.
##
## Every sweep below is over every region the bake wrote (`tests/baked_regions.gd`) and carries a
## count with it, because a sweep that silently finds nothing is the way this file has failed
## before: its predecessor walked `event_instance.gd`'s constants for `Texture2D`s, and passed
## vacuously on an empty map the day those constants became region names.
##
## **Three of the rules are the illustrated transfer's own, and are asked of the default bake
## alone.** A redrawn picture owes its source the same registration — the same anchor, the same
## centre, real alpha where the source had it — and that is what `_transfer_rules` below gates. An
## SVG bake carries the thing being transferred *from*, where the same three are deliberately not
## true: an authored `tiles/layers/*.svg` is a whole opaque tile, because an SVG bake composes
## nothing (`GroundLayers._layer_recipe()` returns `{}` for one); the authored `props/garbage_sack`
## leaves a pixel under its own feet. The authored vectors are judged by eye under the **svg-art** skill. Every
## release and every CI run is a default bake, so the gated half is asked on every tree that
## matters and the suite says out loud when it is not.
##
## The rest are about *placement and coverage* and hold for either bake.

const BakedRegions := preload("res://tests/baked_regions.gd")
## How far a picture's visible centre may sit from the anchor its caller draws it on.
const ANCHOR_TOLERANCE := 1.5
## The ground components' own canvas — `GroundLayers.TILE_SIZE`, restated as the number this file
## asserts rather than read from it, since a component that stopped being tile-sized would make
## the compositor's own arithmetic wrong in a way reading its constant back could not catch.
const LAYER_CANVAS := Vector2i(32, 32)

## **How many whole ground tiles there are to ask about is the bake's.** Both carry the
## modelled floors and the tiles drawn as SVGs; an `--svg` bake has the grass and the forest whole too, which a default
## bake composes from layers. This is the smaller of the two, so the
## sweep below stays a guard against having found nothing rather than a second copy of the
## per-mode membership `tests/test_atlas_ground.gd` already pins exactly.
const FEWEST_WHOLE_GROUND_TILES := 11
## And how many layer components there are: the grass's four in a default bake, none at all in an `--svg` one,
## which composes nothing and carries no layer in return.
const FEWEST_GROUND_COMPONENTS := 4

## The props whose placement is a contract their caller relies on, by region name. Each is drawn
## by `Prop`, `Litter` or `CityDecals` on a point — a ground decal on its own centre, a standing
## object on its feet — so a picture that drifts inside its canvas moves in the world without
## anything in the code changing.
const CENTRED_PROPS: Array[StringName] = [&"props/bollard", &"props/litter_apple",
		&"props/litter_bag", &"props/litter_can", &"props/litter_cup", &"props/litter_newspaper"]
const STANDING_PROPS: Array[StringName] = [&"props/garbage_sack", &"props/garbage_sacks_pile",
		&"props/tree_a", &"props/tree_b"]
## The one prop that is ground rather than an object on it: the pit a street tree stands in, drawn
## flat under the tree, so a transparent pixel in it would show the paving through the soil.
const OPAQUE_PROP := &"props/tree_pit"

## The baby cues drawn over the pram (`Baby.Cue`, `Stroller._draw_baby_cue()`). Each canvas is
## wider than its outlined glyph, so no stroke is cut off at the canvas edge.
const BABY_CUES: Array[StringName] = [&"props/baby_zzz", &"props/baby_fuss", &"props/baby_cry"]

## Whether this tree carries the default bake, which is the only one the transfer rules are about.
var _transfer_rules := false
## The library each page image is read through, fresh for this suite.
var _atlas := AtlasLibrary.new()

func run(t: TestRunner) -> void:
	_transfer_rules = AtlasTable.baked().bake_mode() == "png"
	if not _transfer_rules:
		print("test_visuals: %s bake — the transfer registration rules are not asked of the "
				% AtlasTable.baked().bake_mode() + "authored vectors; see this file's own note")
	_test_the_rig_stands_on_its_canvas_bottom(t)
	_test_the_pushing_pictures_stand_on_their_ground(t)
	_test_ground_tiles_cover_their_cell(t)
	_test_ground_components_keep_their_canvas(t)
	_test_props_keep_the_placement_their_callers_draw_on(t)
	_test_baby_cues_keep_a_transparent_border(t)
	_test_the_strollers_wheels_end_level_with_the_shoes(t)
	_test_no_dark_bar_stands_over_the_hood_going_south(t)

# ------------------------------------------------------------------- the rig ---

## Every view of a parent carrying the baby is an upright figure the game draws feet-down on a point
## (`Sprites.draw_standing()`), so its artwork has to reach the bottom of its own canvas and sit
## centred across it — otherwise she floats or walks beside herself when she turns. Each also has
## to carry real transparency *inside* its own bounds: the gaps between an arm and a body are
## what stop a figure reading as a filled block.
func _test_the_rig_stands_on_its_canvas_bottom(t: TestRunner) -> void:
	var checked := 0
	for name: StringName in BakedRegions.names():
		if not String(name).begins_with("rig/"):
			continue
		var image := _region_image(name)
		if image == null:
			t.check(false, "%s reads back off its page" % name)
			continue
		checked += 1
		var bounds := _visible_bounds(image)
		t.check(bounds.has_area(), "%s has visible artwork" % name)
		if not bounds.has_area():
			continue
		t.check(bounds.end.y == image.get_height(),
				"%s keeps its canvas-bottom ground anchor" % name)
		t.check(_has_a_clear_pixel_inside(image, bounds),
				"%s keeps real transparency within its own artwork bounds" % name)
		if _transfer_rules:
			var visible_centre := float(bounds.position.x) + float(bounds.size.x) / 2.0
			t.check(absf(visible_centre - float(image.get_width()) / 2.0) <= ANCHOR_TOLERANCE,
					"%s stays centred on its ground anchor" % name)
	t.check(checked >= 30, "there were rig views to ask about (%d)" % checked)

## A parent pushing the stroller, and the stroller, are drawn by the point of the ground they stand on,
## which is the same few rows over the lower edge of every picture of a figure (`PushingFigure`): a
## standing parent's shoes and the stroller's wheels reach down to it, and nothing is cut by an edge.
func _test_the_pushing_pictures_stand_on_their_ground(t: TestRunner) -> void:
	var checked := 0
	for name: StringName in BakedRegions.names():
		var text := String(name)
		var parent := text.begins_with("illustrated/mother/") or text.begins_with("illustrated/father/")
		if not parent and not text.begins_with("illustrated/stroller/"):
			continue
		var image := _region_image(name)
		checked += 1
		if image == null or image.is_invisible():
			t.check(false, "%s reads back off its page with a picture on it" % name)
			continue
		if parent and not text.contains("/stand_"):
			continue
		var below := PushingFigure.PARENT_BELOW_THE_GROUND if parent \
				else PushingFigure.STROLLER_BELOW_THE_GROUND
		t.check(_visible_bounds(image).end.y > image.get_height() - int(below),
				"%s reaches down to the ground it stands on" % name)
	t.check(checked >= 280, "there were pushing pictures to ask about (%d)" % checked)

# ---------------------------------------------------------------- the ground ---

## A ground picture is the floor of a cell, so every pixel of it is opaque: the TileSet draws one
## per cell with nothing behind it, and a hole shows the void. The layer components below are the
## exception and are excluded here by name — those are drawn *over* a base and are supposed to be
## mostly transparent. The sea wall (`GroundTiles.BULKHEAD`) and the mountainside are whole like any other: the
## south water begins on the row below it, and nothing is drawn beneath it.
##
## **How many whole tiles there are to ask about is the bake's** — see
## `FEWEST_WHOLE_GROUND_TILES`.
func _test_ground_tiles_cover_their_cell(t: TestRunner) -> void:
	var checked := 0
	var holed: Array[String] = []
	for name: StringName in BakedRegions.names():
		var text := String(name)
		if text.begins_with("tiles/layers/") or not (text.begins_with("tiles/") or name in _family_floors()):
			continue
		var image := _region_image(name)
		if image == null:
			t.check(false, "%s reads back off its page" % name)
			continue
		checked += 1
		if not _is_opaque(image):
			holed.append(text)
	t.check(holed.is_empty(), "every ground tile covers its full opaque canvas (%s)"
			% ", ".join(holed.slice(0, 5)))
	t.check(checked >= FEWEST_WHOLE_GROUND_TILES,
			"there were whole ground tiles to ask about (%d)" % checked)

## A curb, a marking, a crack or a grass clump is blended over a shared base at build time
## (`GroundLayers._layered_image()`), so each component owes the tile's own canvas — the blend
## lands off-register otherwise — and, as a transfer, genuine transparency, or it paints out the
## base it was meant to sit on.
##
## **The four `*_base` components are the bases themselves, not overlays**, and owe the opposite:
## the paving, asphalt, alley and grass materials every other component is blended *onto* are what
## the composed tile's opacity comes from, so a transparent pixel in one of those is a hole in
## every tile built on it.
##
## **An `--svg` bake has no components at all to ask about**, since it composes nothing and its
## page carries no layer: there the sweep asserts that absence rather than a count, which is the
## same claim from the other side.
func _test_ground_components_keep_their_canvas(t: TestRunner) -> void:
	var checked := 0
	var bases := 0
	for name: StringName in BakedRegions.names():
		var text := String(name)
		if not text.begins_with("tiles/layers/"):
			continue
		var image := _region_image(name)
		if image == null:
			t.check(false, "%s reads back off its page" % name)
			continue
		checked += 1
		t.check(image.get_size() == LAYER_CANVAS,
				"%s keeps the tile's native %dpx component canvas (got %s)"
				% [name, LAYER_CANVAS.x, image.get_size()])
		if text.ends_with("_base"):
			bases += 1
			t.check(_is_opaque(image),
					"%s is a shared base and covers its full opaque canvas" % name)
			continue
		if _transfer_rules:
			t.check(_has_opaque_and_clear(image),
					"%s has visible detail and genuine transparency" % name)
	if AtlasTable.baked().bake_mode() == "svg":
		t.check(checked == 0,
				"an svg bake's page carries no ground component, since it composes nothing (%d)"
				% checked)
		return
	t.check(checked >= FEWEST_GROUND_COMPONENTS,
			"there were ground components to ask about (%d)" % checked)
	t.check(bases >= 1, "and the shared base was among them (%d)" % bases)

## The floors of the modelled ground: the regions of its family that the authored tile set names.
func _family_floors() -> Array[StringName]:
	var floors: Array[StringName] = []
	var authored: TileSet = load("res://assets/ground_tileset.tres")
	for index in authored.get_source_count():
		var named := authored.get_source(authored.get_source_id(index)).resource_name
		if named.begins_with(GroundKit.FOLDER) or GroundPieces.kind_of(authored.get_source_id(index)) == GroundPieces.Kind.EDGE \
				or named.ends_with("/mountain"):
			floors.append(StringName(named))
	return floors

# ----------------------------------------------------------------- the props ---

## The props whose caller draws them on a point rather than on a rectangle. A ground decal is
## placed by its canvas centre and a standing object by its canvas bottom, so where the artwork
## sits inside its canvas *is* where the object sits in the world.
func _test_props_keep_the_placement_their_callers_draw_on(t: TestRunner) -> void:
	for name in CENTRED_PROPS:
		var image := _region_image(name)
		t.check(image != null, "%s is a baked region" % name)
		if image == null:
			continue
		var bounds := _visible_bounds(image)
		t.check(bounds.has_area(), "%s has visible artwork" % name)
		if not bounds.has_area():
			continue
		var centre := Vector2(bounds.position) + Vector2(bounds.size) / 2.0
		t.check(centre.distance_to(Vector2(image.get_size()) / 2.0) <= ANCHOR_TOLERANCE,
				"%s stays centred on the decal anchor it is drawn from" % name)
	for name in STANDING_PROPS:
		var image := _region_image(name)
		t.check(image != null, "%s is a baked region" % name)
		if image == null:
			continue
		var bounds := _visible_bounds(image)
		t.check(bounds.has_area(), "%s has visible artwork" % name)
		if not bounds.has_area():
			continue
		t.check(_has_opaque_and_clear(image),
				"%s has opaque art and genuine transparency around it" % name)
		if _transfer_rules:
			t.check(bounds.end.y == image.get_height(),
					"%s keeps its canvas-bottom ground anchor" % name)
	var pit := _region_image(OPAQUE_PROP)
	t.check(pit != null, "%s is a baked region" % OPAQUE_PROP)
	if pit != null:
		t.check(_is_opaque(pit), "%s covers its full opaque canvas, since it is ground" % OPAQUE_PROP)

## Catches a canvas cropped back into its own outline, the clipping the player saw on the
## triple wave: the outermost row and column of each baby cue's baked image carry no part of
## the stroke. The anchor offset is not held here; each SVG's header states it beside
## `Stroller.INDICATOR_BOTTOM_PADDING`.
func _test_baby_cues_keep_a_transparent_border(t: TestRunner) -> void:
	for name in BABY_CUES:
		var image := _region_image(name)
		t.check(image != null, "%s is a baked region" % name)
		if image == null:
			continue
		var width := image.get_width()
		var height := image.get_height()
		var clear := true
		for x in width:
			if image.get_pixel(x, 0).a > 0.01 or image.get_pixel(x, height - 1).a > 0.01:
				clear = false
				break
		if clear:
			for y in height:
				if image.get_pixel(0, y).a > 0.01 or image.get_pixel(width - 1, y).a > 0.01:
					clear = false
					break
		t.check(clear, "%s keeps its outermost row and column transparent" % name)

## From the side the stroller's near wheels end on the row the parent's shoes end on, put down as
## `Stroller.pose()` puts the two down (PLAYTEST-65).
func _test_the_strollers_wheels_end_level_with_the_shoes(t: TestRunner) -> void:
	for sector: int in [0, 4]:
		var stroller := _solid_bottom(StringName(PushingFigure.stroller_region(sector))) \
				+ PushingFigure.STROLLER_BELOW_THE_GROUND + PushingFigure.stroller_place(sector).y
		for father: bool in [false, true]:
			var standing := PushingFigure.new(father).parent_picture(sector, 0.0, false)
			var shoes := _solid_bottom(StringName(standing)) + PushingFigure.PARENT_BELOW_THE_GROUND
			t.check(stroller == shoes, "the wheels end on the row %s ends on (%.0f and %.0f px under the ground)"
					% [standing, stroller, shoes])

## Going south the stroller is drawn without its bar, which stood as a black edge over the hood
## (minty-hedgehog #442): nothing in the hood's upper half is as dark as the bar is.
func _test_no_dark_bar_stands_over_the_hood_going_south(t: TestRunner) -> void:
	var image := _region_image(StringName(PushingFigure.stroller_region(2)))
	t.check(image != null, "the stroller going south is a baked region")
	if image == null:
		return
	var bounds := _visible_bounds(image)
	var darkest := 1.0
	for y in range(bounds.position.y, bounds.position.y + 8):
		for x in image.get_width():
			var color := image.get_pixel(x, y)
			if color.a >= 0.5:
				darkest = minf(darkest, color.v)
	t.check(darkest > 0.3, "nothing over the hood is as dark as the bar (%.2f)" % darkest)

# ----------------------------------------------------------------- the pixels ---

## How far the lowest row of the region `name` that is at least half covered ends from the picture's
## lower edge, in px, up being negative.
func _solid_bottom(name: StringName) -> float:
	var image := _region_image(name)
	if image == null:
		return NAN
	for y in range(image.get_height() - 1, -1, -1):
		for x in image.get_width():
			if image.get_pixel(x, y).a >= 0.5:
				return float(y + 1 - image.get_height())
	return NAN

## One region's own pixels, read out of its group's page. The page is loaded for the read and
## dropped again, so this suite leaves nothing acquired behind it — and it is read per region
## rather than cached, since `page_image()` deliberately does not cache a megabyte-scale image.
func _region_image(name: StringName) -> Image:
	if not AtlasTable.baked().has_region(name):
		return null
	var page := _atlas.page_image(AtlasTable.baked().group_of(name))
	if page == null:
		return null
	return BakedRegions.picture(page, name)

func _is_opaque(image: Image) -> bool:
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a < 0.99:
				return false
	return true

func _has_opaque_and_clear(image: Image) -> bool:
	var opaque := false
	var clear := false
	for y in image.get_height():
		for x in image.get_width():
			var alpha := image.get_pixel(x, y).a
			opaque = opaque or alpha >= 0.95
			clear = clear or alpha <= 0.01
	return opaque and clear

func _has_a_clear_pixel_inside(image: Image, bounds: Rect2i) -> bool:
	for y in range(bounds.position.y, bounds.end.y):
		for x in range(bounds.position.x, bounds.end.x):
			if image.get_pixel(x, y).a <= 0.01:
				return true
	return false

func _visible_bounds(image: Image) -> Rect2i:
	var min_x := image.get_width()
	var min_y := image.get_height()
	var max_x := -1
	var max_y := -1
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.01:
				min_x = mini(min_x, x)
				min_y = mini(min_y, y)
				max_x = maxi(max_x, x)
				max_y = maxi(max_y, y)
	if max_x < 0:
		return Rect2i()
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)
