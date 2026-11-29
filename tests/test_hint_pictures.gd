extends RefCounted
## `HintPictures`: which in-game picture each hint shows, over the real region table (the pages the
## pictures are regions of are acquired here) and a ground that answers the tiles set on it. A
## subject wins over a hint's fixed picture, each hint with none answers its fixed picture's layers
## where the street takes them from, and a hint with neither answers null.

## The street's tiles as far as the suite lays them: a plain 32x32 texture for a source it names.
class _Ground extends GroundTilePictures:
	var _laid := {}

	func lay(source_id: int) -> Texture2D:
		var texture := PlaceholderTexture2D.new()
		texture.size = Vector2(32.0, 32.0)
		_laid[source_id] = texture
		return texture

	## Overrides GroundTilePictures.tile.
	func tile(source_id: int) -> Texture2D:
		var texture: Texture2D = _laid.get(source_id)
		return texture

const NO_SUBJECT: Array[StringName] = []
const GROUPS: Array[StringName] = [&"events", &"street_kit", &"decoration"]

func run(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	for group in GROUPS:
		atlas.acquire(group)
	_test_a_subject_wins_and_lays_its_layers_over_one_canvas(t, atlas)
	_test_a_subject_is_laid_in_the_colours_it_is_given(t, atlas)
	_test_the_park_tree_is_the_way_to_the_park_and_back_to_the_route(t, atlas)
	_test_the_crosswalk_is_four_tiles_two_by_two(t, atlas)
	_test_turn_back_with_no_body_is_the_closures_barrier_and_sign(t, atlas)
	_test_the_chalk_mark_stands_alone_in_the_outlines_ink(t, atlas)
	_test_a_hint_with_neither_answers_null(t, atlas)
	for group in GROUPS:
		atlas.release(group)

func _pictures(atlas: AtlasLibrary, lay_the_street := true) -> HintPictures:
	var ground := _Ground.new()
	if lay_the_street:
		ground.lay(GroundTiles.CROSSING_V)
	return HintPictures.new(atlas, ground)

func _test_a_subject_wins_and_lays_its_layers_over_one_canvas(t: TestRunner, atlas: AtlasLibrary) -> void:
	var lorry := EventPictures.silhouette_of(EventDef.Look.LORRY)
	t.check(lorry.size() == 2, "a lorry's silhouette is its body and its wheels (%s)" % [lorry])
	var picture := _pictures(atlas).of(HintKind.Kind.TURN_BACK, lorry)
	var body := atlas.region(lorry[0])
	t.check(picture != null and picture.layer_count() == 2 and picture.size() == body.get_size(),
			"the picture is the body's size, one layer for each of the silhouette's")
	t.check(picture.texture(0) == body and picture.texture(1) == atlas.region(lorry[1]),
			"back to front, the body then its wheels")
	t.check(picture.rect(0) == Rect2(Vector2.ZERO, body.get_size()) and picture.rect(1) == picture.rect(0),
			"on one canvas, as the badge lays them")
	var over_a_fixed := _pictures(atlas).of(HintKind.Kind.WAY_TO_PARK, lorry)
	t.check(over_a_fixed.layer_count() == 2, "a subject wins over the hint's own picture")

## **A crowd body is laid in the colour the street draws it in**: the tints handed with the subject, one
## to a layer back to front, white for a layer with none.
func _test_a_subject_is_laid_in_the_colours_it_is_given(t: TestRunner, atlas: AtlasLibrary) -> void:
	var lorry := EventPictures.silhouette_of(EventDef.Look.LORRY)
	var tints: Array[Color] = [Color.CRIMSON]
	var picture := _pictures(atlas).of(HintKind.Kind.WALK_WIDE, lorry, tints)
	t.check(picture.tint(0) == Color.CRIMSON and picture.tint(1) == Color.WHITE,
			"the first layer in its colour, the layer above it in white")
	var untinted := _pictures(atlas).of(HintKind.Kind.WALK_WIDE, lorry)
	t.check(untinted.tint(0) == Color.WHITE and untinted.tint(1) == Color.WHITE,
			"a subject with no tints is laid as it is")

func _test_the_park_tree_is_the_way_to_the_park_and_back_to_the_route(t: TestRunner, atlas: AtlasLibrary) -> void:
	var tree := atlas.region(TreePictures.region(0))
	for kind: HintKind.Kind in [HintKind.Kind.WAY_TO_PARK, HintKind.Kind.BACK_TO_ROUTE]:
		var picture := _pictures(atlas).of(kind, NO_SUBJECT)
		t.check(picture != null and picture.layer_count() == 1 and picture.texture(0) == tree
				and picture.size() == tree.get_size(), "%s shows the park tree as the street draws it"
				% HintKind.id_of(kind))

func _test_the_crosswalk_is_four_tiles_two_by_two(t: TestRunner, atlas: AtlasLibrary) -> void:
	for kind: HintKind.Kind in [HintKind.Kind.USE_ZEBRA, HintKind.Kind.CROSS_STREET]:
		var ground := _Ground.new()
		var tile := ground.lay(GroundTiles.CROSSING_V)
		var picture := HintPictures.new(atlas, ground).of(kind, NO_SUBJECT)
		t.check(picture != null and picture.layer_count() == 4 and picture.size() == Vector2(64.0, 64.0),
				"%s shows four crosswalk tiles, two by two" % HintKind.id_of(kind))
		var corners: Array[Vector2] = []
		for i in picture.layer_count():
			corners.append(picture.rect(i).position)
			t.check(picture.texture(i) == tile and picture.rect(i).size == Vector2(32.0, 32.0),
					"layer %d is the street's crosswalk tile at its own size" % i)
		var wanted: Array[Vector2] = [Vector2(0, 0), Vector2(32, 0), Vector2(0, 32), Vector2(32, 32)]
		t.check(corners == wanted, "the four tiles tile the picture (%s)" % [corners])
	t.check(_pictures(atlas, false).of(HintKind.Kind.USE_ZEBRA, NO_SUBJECT) == null,
			"with no crosswalk tile in the street's set, there is no picture")

func _test_turn_back_with_no_body_is_the_closures_barrier_and_sign(t: TestRunner, atlas: AtlasLibrary) -> void:
	var picture := _pictures(atlas).of(HintKind.Kind.TURN_BACK, NO_SUBJECT)
	var panel := atlas.region(ClosureMarker.FENCE_ACROSS)
	var sign_picture := atlas.region(ClosureMarker.SIGN)
	t.check(picture != null and picture.layer_count() == HintPictures.CLOSURE_PANELS + 1,
			"the closure's panels and its sign")
	for i in HintPictures.CLOSURE_PANELS:
		t.check(picture.texture(i) == panel and picture.rect(i).position.x == panel.get_size().x * i
				and is_equal_approx(picture.rect(i).end.y, picture.size().y - HintPictures.SIGN_DROP),
				"panel %d stands edge to edge on the ground line" % i)
	var sign_rect := picture.rect(HintPictures.CLOSURE_PANELS)
	var middle := picture.rect(HintPictures.CLOSURE_PANELS / 2)
	t.check(picture.texture(HintPictures.CLOSURE_PANELS) == sign_picture
			and is_equal_approx(sign_rect.get_center().x, middle.get_center().x),
			"the sign stands on the middle panel")
	t.check(is_equal_approx(sign_rect.end.y, picture.size().y) and sign_rect.position.y >= 0.0,
			"its foot two pixels below the panels', as the street stands it, inside the picture")

## **The chalk mark is the mark's own picture alone**, no ground tile under it, laid in the outline's
## near-black through the layer tint, twice over, and the picture is the mark's drawing with a pixel of
## margin, so the bubble fits the drawing and not its empty border.
func _test_the_chalk_mark_stands_alone_in_the_outlines_ink(t: TestRunner, atlas: AtlasLibrary) -> void:
	var ground := _Ground.new()
	var picture := HintPictures.new(atlas, ground).of(HintKind.Kind.CHALK_MARK, NO_SUBJECT)
	var mark := atlas.region(ContactPoint.MARK)
	t.check(picture != null and picture.layer_count() == HintPictures.CHALK_PASSES
			and picture.layer_count() > 1, "the chalk mark with no street under it, laid more than once")
	var margin := HintPictures.CHALK_MARGIN
	for i in picture.layer_count():
		t.check(picture.texture(i) == mark and picture.tint(i) == Palette.OUTLINE,
				"layer %d is the mark the game draws, in the outline's colour" % i)
		t.check(picture.rect(i) == Rect2(Vector2(-margin, -margin), mark.get_size()),
				"and lies over the whole region, so the picture cuts its empty border (%s)" % [picture.rect(i)])
	t.check(picture.size() == mark.get_size() - Vector2(margin, margin) * 2.0,
			"the picture is the mark's drawing and a margin (%s)" % [picture.size()])
	t.check(HintPictures.new(atlas, ground).of(HintKind.Kind.CHALK_MARK, NO_SUBJECT) != null,
			"a street with no ground tile at all still answers it")

func _test_a_hint_with_neither_answers_null(t: TestRunner, atlas: AtlasLibrary) -> void:
	for kind: HintKind.Kind in [HintKind.Kind.WALK_WIDE, HintKind.Kind.WALK_THROUGH_HUT]:
		t.check(_pictures(atlas).of(kind, NO_SUBJECT) == null,
				"%s has no fixed picture and no subject: none" % HintKind.id_of(kind))
