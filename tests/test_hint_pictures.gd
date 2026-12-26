extends RefCounted
## `HintPictures`: which in-game picture each hint shows, over the real region table (the pages the
## pictures are regions of are acquired here). A subject wins over a hint's fixed picture, each hint
## with none answers its fixed picture's layers where the street, or for the crosswalk its own
## glyph, takes them from, and a hint with neither answers null.

const BakedRegions := preload("res://tests/baked_regions.gd")

## A watcher's subject when it has no single thing in front of her: no parts.
var _no_subject := ThoughtPicture.new()
const GROUPS: Array[StringName] = [&"ui", &"events", &"street_kit", &"decoration", &"stroller"]

func run(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	for group in GROUPS:
		atlas.acquire(group)
	_test_a_subject_wins_and_lays_its_layers_over_one_canvas(t, atlas)
	_test_a_subjects_parts_are_laid_where_it_places_them(t, atlas)
	_test_the_park_tree_is_the_way_to_the_park_and_back_to_the_route(t, atlas)
	_test_the_crosswalk_is_its_glyph_laid_the_way_its_street_runs(t, atlas)
	_test_the_walk_home_is_the_pram_with_its_sleeping_mark(t, atlas)
	_test_turn_back_with_no_body_is_the_closures_barrier_and_sign(t, atlas)
	_test_a_shut_parks_fence_is_the_parks_own(t, atlas)
	_test_the_chalk_mark_stands_alone_in_the_outlines_ink(t, atlas)
	_test_a_hint_with_neither_answers_null(t, atlas)
	for group in GROUPS:
		atlas.release(group)

func _pictures(atlas: AtlasLibrary) -> HintPictures:
	return HintPictures.new(atlas)

func _test_a_subject_wins_and_lays_its_layers_over_one_canvas(t: TestRunner, atlas: AtlasLibrary) -> void:
	var truck := EventPictures.silhouette_of(EventDef.Look.ARMY_TRUCK)
	t.check(truck.size() == 2, "an army truck's silhouette is its body and its wheels (%s)" % [truck])
	var body := atlas.region(truck[0])
	var picture := _pictures(atlas).of(HintKind.Kind.TURN_BACK, ThoughtPicture.overlaid(truck, body.get_size()))
	t.check(picture != null and picture.layer_count() == 2 and picture.size() == body.get_size(),
			"the picture is the body's size, one layer for each of the silhouette's")
	t.check(picture.texture(0) == body and picture.texture(1) == atlas.region(truck[1]),
			"back to front, the body then its wheels")
	t.check(picture.rect(0) == Rect2(Vector2.ZERO, body.get_size()) and picture.rect(1) == picture.rect(0),
			"on one canvas, as the badge lays them")
	var over_a_fixed := _pictures(atlas).of(HintKind.Kind.WAY_TO_PARK, ThoughtPicture.overlaid(truck, body.get_size()))
	t.check(over_a_fixed.layer_count() == 2, "a subject wins over the hint's own picture")

## **A subject's parts are laid where it places them**, each the region the atlas draws at the rectangle the
## subject gives it, and the picture is the subject's size: a pack side by side stays side by side in the cloud.
func _test_a_subjects_parts_are_laid_where_it_places_them(t: TestRunner, atlas: AtlasLibrary) -> void:
	var pair: Array[StringName] = [&"events/food_cart", &"events/cyclist"]
	var subject := ThoughtPicture.new()
	for name in pair:
		subject.beside(name, atlas.region(name).get_size())
	var picture := _pictures(atlas).of(HintKind.Kind.WALK_WIDE, subject)
	t.check(picture != null and picture.layer_count() == 2 and picture.size() == subject.size(),
			"one layer a part, the picture the subject's size (%s)" % [subject.size()])
	if picture == null or picture.layer_count() != 2:
		return
	for i in pair.size():
		t.check(picture.texture(i) == atlas.region(pair[i]) and picture.rect(i) == subject.rect(i),
				"part %d is its region, laid at the subject's rectangle (%s)" % [i, picture.rect(i)])

func _test_the_park_tree_is_the_way_to_the_park_and_back_to_the_route(t: TestRunner, atlas: AtlasLibrary) -> void:
	var tree := atlas.region(TreePictures.region(0))
	for kind: HintKind.Kind in [HintKind.Kind.WAY_TO_PARK, HintKind.Kind.BACK_TO_ROUTE]:
		var picture := _pictures(atlas).of(kind, _no_subject)
		t.check(picture != null and picture.layer_count() == 1 and picture.texture(0) == tree
				and picture.size() == tree.get_size(), "%s shows the park tree as the street draws it"
				% HintKind.id_of(kind))

## **The crosswalk's stripes are a glyph of their own, laid the way its street runs on the screen**:
## crossing the street shows the stripes between their curbs alone, its arrow lying on them; using the
## crosswalk shows a short band of them with the pram's own region standing on it, the one the stroller
## draws, at its own size, centred across the band and its foot on the band's line: in profile on the
## upright band, from the front on the stacked one. A way up or down (the street runs across the
## screen) is stacked, a way left or right, or none known, upright. The four glyphs share one canvas,
## so both bubbles fit their picture at one scale.
func _test_the_crosswalk_is_its_glyph_laid_the_way_its_street_runs(t: TestRunner,
		atlas: AtlasLibrary) -> void:
	var canvas := atlas.region(HintPictures.CROSSWALK_UPRIGHT)
	t.check(canvas != null, "the crosswalk glyphs are on the ui page")
	var upright_ways: Array[Vector2i] = [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT]
	var stacked_ways: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN]
	for way in upright_ways:
		_check_the_glyph(t, atlas, way, HintPictures.CROSSWALK_UPRIGHT,
				"cross_street with the way %s shows the upright stripes alone" % [way])
		_check_the_pram_on_its_band(t, atlas, way, HintPictures.CROSSWALK_BAND_UPRIGHT,
				&"illustrated/stroller/east", HintPictures.PRAM_FOOT_UPRIGHT,
				"use_zebra with the way %s stands the pram in profile on the upright band" % [way])
	for way in stacked_ways:
		_check_the_glyph(t, atlas, way, HintPictures.CROSSWALK_STACKED,
				"cross_street with the way %s shows the stacked stripes alone" % [way])
		_check_the_pram_on_its_band(t, atlas, way, HintPictures.CROSSWALK_BAND_STACKED,
				&"illustrated/stroller/south", HintPictures.PRAM_FOOT_STACKED,
				"use_zebra with the way %s stands the pram from the front on the stacked band" % [way])
	var glyphs: Array[StringName] = [HintPictures.CROSSWALK_UPRIGHT, HintPictures.CROSSWALK_STACKED,
			HintPictures.CROSSWALK_BAND_UPRIGHT, HintPictures.CROSSWALK_BAND_STACKED]
	for region in glyphs:
		t.check(atlas.region(region).get_size() == canvas.get_size(),
				"%s is drawn on the one canvas (%s)" % [region, atlas.region(region).get_size()])

## Checks that crossing the street, asked with the way across `way`, is `region` alone, laid whole at
## its size.
func _check_the_glyph(t: TestRunner, atlas: AtlasLibrary, way: Vector2i, region: StringName,
		what: String) -> void:
	var glyph := atlas.region(region)
	var picture := _pictures(atlas).of(HintKind.Kind.CROSS_STREET, _no_subject, way)
	t.check(picture != null and glyph != null and picture.layer_count() == 1
			and picture.texture(0) == glyph and picture.size() == glyph.get_size()
			and picture.rect(0) == Rect2(Vector2.ZERO, glyph.get_size()), what)

## Checks that using the crosswalk, asked with the way across `way`, is `band` laid whole and the
## pram's region `pram` over it at its own size, centred across the band, its lower edge on `foot` and
## no more of it above the picture than the two empty rows over its hood.
func _check_the_pram_on_its_band(t: TestRunner, atlas: AtlasLibrary, way: Vector2i, band: StringName,
		pram: StringName, foot: float, what: String) -> void:
	var ground := atlas.region(band)
	var body := atlas.region(pram)
	var picture := _pictures(atlas).of(HintKind.Kind.USE_ZEBRA, _no_subject, way)
	t.check(picture != null and ground != null and body != null and picture.layer_count() == 2
			and picture.size() == ground.get_size(), what + ": the band and the pram")
	if picture == null or picture.layer_count() != 2:
		return
	t.check(picture.texture(0) == ground and picture.rect(0) == Rect2(Vector2.ZERO, ground.get_size()),
			what + ": the band laid whole")
	var stands := picture.rect(1)
	t.check(picture.texture(1) == body and stands.size == body.get_size(),
			what + ": the pram is the stroller's own region at its own size")
	t.check(is_equal_approx(stands.end.y, foot)
			and is_equal_approx(stands.get_center().x, ground.get_size().x * 0.5)
			and Rect2(0.0, -2.0, ground.get_size().x, ground.get_size().y + 2.0).encloses(stands),
			what + ": centred, its foot on the band's line, inside the picture (%s)" % [stands])

## **The walk home shows what the street shows**: the pram's own region in profile and the mark that floats
## over it while the baby sleeps, each at its own size, the mark above the pram's front and the picture
## holding both.
func _test_the_walk_home_is_the_pram_with_its_sleeping_mark(t: TestRunner, atlas: AtlasLibrary) -> void:
	var picture := _pictures(atlas).of(HintKind.Kind.HEAD_HOME, _no_subject)
	var body := atlas.region(&"illustrated/stroller/east")
	var mark := atlas.region(StringName(Stroller.BABY_ZZZ))
	t.check(picture != null and body != null and mark != null and picture.layer_count() == 2,
			"the pram and the mark")
	if picture == null or picture.layer_count() != 2:
		return
	t.check(picture.texture(0) == body and picture.rect(0).size == body.get_size()
			and picture.texture(1) == mark and picture.rect(1).size == mark.get_size(),
			"each the game's own region at its own size")
	var pram := picture.rect(0)
	var zzz := picture.rect(1)
	t.check(zzz.position.y < pram.position.y and zzz.end.x > pram.end.x,
			"the mark stands above the pram and beyond its front (%s over %s)" % [zzz, pram])
	var whole := Rect2(Vector2.ZERO, picture.size())
	t.check(whole.encloses(pram) and whole.encloses(zzz), "and the picture holds both")

## The part of the closed street's own barriers that stands across the road, sign and all, and nothing beside it.
func _test_turn_back_with_no_body_is_the_closures_barrier_and_sign(t: TestRunner, atlas: AtlasLibrary) -> void:
	var picture := _pictures(atlas).of(HintKind.Kind.TURN_BACK, _no_subject)
	var barriers := atlas.region(StreetFilling.barrier(true, false).picture())
	t.check(picture != null and picture.layer_count() == 1 and picture.texture(0) == barriers,
			"the barriers the closed street stands, with their sign")
	t.check(picture.rect(0).size == barriers.get_size()
			and picture.rect(0).encloses(Rect2(Vector2.ZERO, picture.size())),
			"at their own size, the bubble's part of them inside the picture")

## A shut park's fence is its own panels edge to edge on one line, the park's sign on the middle one, and no closed street's barrier.
func _test_a_shut_parks_fence_is_the_parks_own(t: TestRunner, atlas: AtlasLibrary) -> void:
	var picture := _pictures(atlas).of(HintKind.Kind.TURN_BACK, HintPictures.the_parks_fence())
	var panel := atlas.region(ClosureMarker.FENCE_ACROSS)
	t.check(picture != null and picture.layer_count() == HintPictures.FENCE_PANELS + 1, "the fence's panels and its sign")
	for i in HintPictures.FENCE_PANELS:
		t.check(picture.texture(i) == panel and is_equal_approx(picture.rect(i).position.x, panel.get_size().x * i)
				and is_equal_approx(picture.rect(i).end.y, picture.size().y), "panel %d stands edge to edge on the line" % i)
	var on_it := picture.rect(HintPictures.FENCE_PANELS)
	t.check(picture.texture(HintPictures.FENCE_PANELS) == atlas.region(ParkFenceMarker.MOUNTED_SIGN)
			and is_equal_approx(on_it.get_center().x, picture.size().x * 0.5) and is_equal_approx(on_it.end.y, picture.size().y),
			"the park's sign stands in the middle, on the same line")

## **The chalk mark is the mark's own picture alone**, no ground tile under it, laid in the outline's
## near-black through the layer tint, twice over, and the picture is the mark's drawing and little more,
## so the bubble fits the drawing and not its empty border: the part it shows holds every pixel the
## baked mark has, with no more than two to spare on any side.
func _test_the_chalk_mark_stands_alone_in_the_outlines_ink(t: TestRunner, atlas: AtlasLibrary) -> void:
	var picture := _pictures(atlas).of(HintKind.Kind.CHALK_MARK, _no_subject)
	var mark := atlas.region(ContactPoint.MARK)
	t.check(picture != null and picture.layer_count() == HintPictures.CHALK_PASSES
			and picture.layer_count() > 1, "the chalk mark with no street under it, laid more than once")
	var shown := HintPictures.CHALK_DRAWING
	for i in picture.layer_count():
		t.check(picture.texture(i) == mark and picture.tint(i) == Palette.OUTLINE,
				"layer %d is the mark the game draws, in the outline's colour" % i)
		t.check(picture.rect(i) == Rect2(-shown.position, mark.get_size()),
				"and lies over the whole region, so the picture cuts its empty border (%s)" % [picture.rect(i)])
	t.check(picture.size() == shown.size, "the picture is the part shown (%s)" % [picture.size()])
	var page := atlas.page_image(ContactPoint.ATLAS_GROUP)
	var drawn := Rect2(BakedRegions.picture(page, ContactPoint.MARK).get_used_rect())
	t.check(drawn.has_area() and shown.encloses(drawn) and drawn.grow(2.0).encloses(shown),
			"which holds the whole drawing and little more (shown %s, drawn %s)" % [shown, drawn])

func _test_a_hint_with_neither_answers_null(t: TestRunner, atlas: AtlasLibrary) -> void:
	for kind: HintKind.Kind in [HintKind.Kind.WALK_WIDE, HintKind.Kind.WALK_THROUGH_HUT]:
		t.check(_pictures(atlas).of(kind, _no_subject) == null,
				"%s has no fixed picture and no subject: none" % HintKind.id_of(kind))
