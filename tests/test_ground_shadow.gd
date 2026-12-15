extends RefCounted
## `GroundShadow`, one object's contact shadow drawn from its picture: it is drawn on the shadow
## layer whatever its parent's, it holds the shadow page while it is in the tree and gives it back
## when it leaves, and it redraws when what it is cast, ovals or a rendered picture, differs and not
## otherwise. Which picture somebody casts and which way it falls are their own suites'
## (`tests/test_walker_figure.gd`, `tests/test_car_views.gd`).
## Built with a library of its own (`AtlasLibrary`) watched through the run log (`PageLog`); its
## ovals are plain values, built as they are.

const PageLog := preload("res://tests/atlas_page_log.gd")
const BakedRegions := preload("res://tests/baked_regions.gd")
const RecordingAtlas := preload("res://tests/recording_atlas.gd")

func run(t: TestRunner) -> void:
	_test_it_is_drawn_on_the_shadow_layer(t)
	_test_it_holds_the_shadow_page_while_in_the_tree(t)
	await _test_it_redraws_only_when_its_cast_changes(t)
	_test_a_shadow_is_built_under_its_owner_unless_the_library_draws_polygons(t)
	await _test_a_cast_of_several_parts_is_one_shadow(t)
	await _test_a_rendered_shadow_takes_the_ovals_place(t)
	await _test_one_cast_holds_pictures_beside_ovals(t)
	_test_a_whole_shadow_cast_inside_a_begun_cast_is_part_of_it(t)
	_test_each_sector_is_named_the_way_it_faces(t)

func _test_it_is_drawn_on_the_shadow_layer(t: TestRunner) -> void:
	var standing := Node2D.new()
	DrawLayer.draw_on(standing, DrawLayer.Layer.ENTITIES)
	var shadow := GroundShadow.new(AtlasLibrary.new())
	standing.add_child(shadow)
	t.add_child(standing)
	var reference := Node2D.new()
	DrawLayer.draw_on(reference, DrawLayer.Layer.SHADOWS)
	t.check(shadow.z_index == reference.z_index and not shadow.z_as_relative,
			"a shadow is drawn on the shadow layer, not on its standing parent's")
	t.check(shadow.z_index < standing.z_index, "which is under the standing thing it belongs to")
	reference.free()
	standing.free()

func _test_it_holds_the_shadow_page_while_in_the_tree(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	var pages := PageLog.new(atlas)
	var shadow := GroundShadow.new(atlas)
	t.check(pages.loads(GroundShape.SHADOW_GROUP) == 0, "a shadow out of the tree holds nothing")
	t.add_child(shadow)
	t.check(pages.held(GroundShape.SHADOW_GROUP), "in the tree it holds the shadow page")
	t.check(atlas.region(GroundShape.SHADOW_OVAL_PICTURE) != null,
			"so the picture it draws its ovals from is there")
	t.remove_child(shadow)
	t.check(pages.releases(GroundShape.SHADOW_GROUP) == 1, "and out of it again it gives the page back")
	shadow.free()
	pages.stop()

func _test_it_redraws_only_when_its_cast_changes(t: TestRunner) -> void:
	var shadow := GroundShadow.new(AtlasLibrary.new())
	var drawn: Array[int] = [0]
	shadow.draw.connect(func() -> void: drawn[0] += 1)
	t.add_child(shadow)
	var feet: Array[Rect2] = [Rect2(-7.0, -3.0, 14.0, 6.0)]
	shadow.cast(feet)
	await t.get_tree().process_frame
	var first := drawn[0]
	t.check(first >= 1, "a cast shadow is drawn")
	var same: Array[Rect2] = [Rect2(-7.0, -3.0, 14.0, 6.0)]
	shadow.cast(same)
	await t.get_tree().process_frame
	t.check(drawn[0] == first, "the same ovals again draw nothing")
	var moved: Array[Rect2] = [Rect2(-7.0, 1.0, 14.0, 6.0)]
	shadow.cast(moved)
	await t.get_tree().process_frame
	t.check(drawn[0] == first + 1, "a moved oval draws it again")
	var pair: Array[Rect2] = [Rect2(-12.0, 0.0, 8.0, 4.0), Rect2(4.0, 0.0, 8.0, 4.0)]
	shadow.cast(pair)
	await t.get_tree().process_frame
	t.check(drawn[0] == first + 2, "and so does a second oval")
	shadow.free()

## `GroundShadow.under()` is how every object but her, the pram and the crowd builds its shadow: a
## child of its owner, and none where the library draws shadows as polygons (`--polygon-shadows`) or
## there is no library.
func _test_a_shadow_is_built_under_its_owner_unless_the_library_draws_polygons(t: TestRunner) -> void:
	var owner := Node2D.new()
	var shadow := GroundShadow.under(owner, AtlasLibrary.new())
	t.check(shadow != null and shadow.get_parent() == owner, "a shadow is a child of its owner")
	var polygons := AtlasLibrary.new()
	polygons.use_polygon_shadows(true)
	t.check(GroundShadow.under(owner, polygons) == null, "none while the library draws polygons")
	polygons.use_polygon_shadows(false)
	t.check(GroundShadow.under(owner, polygons) != null, "and one again when it does not")
	t.check(GroundShadow.under(owner, null) == null, "none with no library")
	owner.free()

## An object that puts a shadow down in several places in one drawing casts them between
## `begin_cast()` and `end_cast()`: the same casts again draw nothing, and a drawing that casts one
## less is a change.
func _test_a_cast_of_several_parts_is_one_shadow(t: TestRunner) -> void:
	var shadow := GroundShadow.new(AtlasLibrary.new())
	var drawn: Array[int] = [0]
	shadow.draw.connect(func() -> void: drawn[0] += 1)
	t.add_child(shadow)
	var body: Array[Rect2] = [Rect2(-7.0, -3.0, 14.0, 6.0)]
	var dog: Array[Rect2] = [Rect2(20.0, -3.0, 18.0, 7.0)]
	shadow.begin_cast()
	shadow.cast_more(body)
	shadow.cast_more(dog)
	shadow.end_cast()
	await t.get_tree().process_frame
	var first := drawn[0]
	t.check(first >= 1, "a shadow of two parts is drawn")
	shadow.begin_cast()
	shadow.cast_more(body)
	shadow.cast_more(dog)
	shadow.end_cast()
	await t.get_tree().process_frame
	t.check(drawn[0] == first, "the same two parts again draw nothing")
	shadow.begin_cast()
	shadow.cast_more(body)
	shadow.end_cast()
	await t.get_tree().process_frame
	t.check(drawn[0] == first + 1, "a drawing that leaves a part out draws it again")
	shadow.free()

## A rendered shadow is the one picture it was cast, redrawn when the picture or its place differs, and
## each cast replaces the one before it whole, ovals and picture alike.
func _test_a_rendered_shadow_takes_the_ovals_place(t: TestRunner) -> void:
	var pictures: Array[StringName] = []
	pictures.assign(BakedRegions.on(GroundShape.SHADOW_GROUP).filter(
			func(name: StringName) -> bool: return name != GroundShape.SHADOW_OVAL_PICTURE))
	t.check(pictures.size() > 1, "there are rendered shadows to cast")
	var atlas := RecordingAtlas.new()
	var shadow := GroundShadow.new(atlas)
	var drawn: Array[int] = [0]
	shadow.draw.connect(func() -> void: drawn[0] += 1)
	t.add_child(shadow)
	var feet: Array[Rect2] = [Rect2(-7.0, -3.0, 14.0, 6.0)]
	shadow.cast(feet)
	shadow.cast_picture(pictures[0], Vector2(-26.0, -7.0))
	await t.get_tree().process_frame
	t.check(atlas.pictures_asked() == [pictures[0]], "a picture cast over ovals is all that is drawn")
	t.check(shadow.outlines(Vector2.ZERO).size() == 1, "and all the debug view traces")
	var first := drawn[0]
	shadow.cast_picture(pictures[0], Vector2(-26.0, -7.0))
	await t.get_tree().process_frame
	t.check(drawn[0] == first, "the same picture again draws nothing")
	shadow.cast_picture(pictures[1], Vector2(-26.0, -7.0))
	await t.get_tree().process_frame
	t.check(drawn[0] == first + 1, "another picture draws it again")
	shadow.cast_picture(pictures[1], Vector2(-26.0, -6.0))
	await t.get_tree().process_frame
	t.check(drawn[0] == first + 2, "and so does another place")
	atlas.pictures_asked()
	shadow.cast(feet)
	await t.get_tree().process_frame
	t.check(atlas.pictures_asked() == [GroundShape.SHADOW_OVAL_PICTURE],
			"ovals cast over a picture are all that is drawn")
	shadow.cast_picture(pictures[1], Vector2(-26.0, -6.0))
	shadow.begin_cast()
	shadow.end_cast()
	t.check(shadow.outlines(Vector2.ZERO).is_empty(), "a drawing that casts nothing takes the picture away")
	shadow.free()

## A man drawn from a model beside somebody drawn by hand cast a picture and an oval in one drawing: both
## are drawn, the same two again draw nothing, and a new picture draws them again.
func _test_one_cast_holds_pictures_beside_ovals(t: TestRunner) -> void:
	var pictures: Array[StringName] = []
	pictures.assign(BakedRegions.on(GroundShape.SHADOW_GROUP).filter(
			func(name: StringName) -> bool: return name != GroundShape.SHADOW_OVAL_PICTURE))
	var atlas := RecordingAtlas.new()
	var shadow := GroundShadow.new(atlas)
	var drawn: Array[int] = [0]
	shadow.draw.connect(func() -> void: drawn[0] += 1)
	t.add_child(shadow)
	var feet: Array[Rect2] = [Rect2(20.0, -3.0, 14.0, 6.0)]
	var cast_both := func(picture: StringName) -> void:
		shadow.begin_cast()
		shadow.cast_picture_more(picture, Vector2(-35.0, -6.0))
		shadow.cast_more(feet)
		shadow.end_cast()
	cast_both.call(pictures[0])
	await t.get_tree().process_frame
	var asked := atlas.pictures_asked()
	t.check(asked.has(pictures[0]) and asked.has(GroundShape.SHADOW_OVAL_PICTURE),
			"the picture and the oval are both drawn (%s)" % [asked])
	t.check(shadow.outlines(Vector2.ZERO).size() == 2, "and the debug view traces both")
	var first := drawn[0]
	cast_both.call(pictures[0])
	await t.get_tree().process_frame
	t.check(drawn[0] == first, "the same two again draw nothing")
	cast_both.call(pictures[1])
	await t.get_tree().process_frame
	t.check(drawn[0] == first + 1, "another picture beside the same oval draws them again")
	shadow.free()

## The word a sector's shadow is named by says the way `EightDirection` has it face, north being up the
## screen: two words swapped would give somebody walking east the shadow of one walking west.
func _test_each_sector_is_named_the_way_it_faces(t: TestRunner) -> void:
	for sector in GroundShadow.WAYS.size():
		var faces := Vector2.from_angle(deg_to_rad(sector * 45.0)).snapped(Vector2(0.1, 0.1))
		var word := GroundShadow.WAYS[sector]
		t.check(EightDirection.nearest(faces) == sector and word.contains("east") == (faces.x > 0.0)
				and word.contains("west") == (faces.x < 0.0)
				and word.contains("south") == (faces.y > 0.0)
				and word.contains("north") == (faces.y < 0.0),
				"sector %d faces %s and is named %s" % [sector, faces, word])

## A shadow cast whole (`cast_picture()`, `cast()`) by somebody drawing between `begin_cast()` and
## `end_cast()` is a part of that cast: the end of it neither drops it nor what was cast before it.
func _test_a_whole_shadow_cast_inside_a_begun_cast_is_part_of_it(t: TestRunner) -> void:
	var picture := StringName(BakedRegions.on(GroundShape.SHADOW_GROUP).filter(
			func(name: StringName) -> bool: return name != GroundShape.SHADOW_OVAL_PICTURE)[0])
	var shadow := GroundShadow.new(AtlasLibrary.new())
	var first: Array[Rect2] = [Rect2(-7.0, -3.0, 14.0, 6.0)]
	var second: Array[Rect2] = [Rect2(20.0, -3.0, 18.0, 7.0)]
	shadow.begin_cast()
	shadow.cast_more(first)
	shadow.cast_picture(picture, Vector2(-5.0, -6.0))
	shadow.cast(second)
	shadow.end_cast()
	t.check(shadow.outlines(Vector2.ZERO).size() == 3,
			"both ovals and the picture are the shadow (%d of 3)" % shadow.outlines(Vector2.ZERO).size())
	shadow.cast_picture(picture, Vector2(-5.0, -6.0))
	t.check(shadow.outlines(Vector2.ZERO).size() == 1, "and once it is ended a picture is the whole of it")
	shadow.free()
