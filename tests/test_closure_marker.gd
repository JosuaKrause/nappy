extends RefCounted
## A closure's cause lies across the street it closes, whichever way the street runs. A headless
## draw pass makes no pixels to read (the **verify** skill), so this pins the two queries
## `ClosureMarker._draw_cause()` draws from — which picture, and where it stands — against the
## baked pictures' own sizes. Whether each picture reads as the thing it is lying the right way is
## a screenshot's question: the sheets under `docs/evidence/m187-closures-across-2026-09-23/`.

const ShadowChildren := preload("res://tests/shadow_children.gd")
const RecordingSceneryDrawer := preload("res://tests/recording_scenery_drawer.gd")

func run(t: TestRunner) -> void:
	await _test_a_cause_across_the_street_draws_its_shadow_from_the_shadow_page(t)
	_test_each_street_axis_has_its_own_picture(t)
	_test_a_cause_is_centred_on_the_street_it_closes(t)
	_test_a_crane_lies_down_the_screen_only(t)
	await _test_a_crane_tower_fits_its_block(t)
	await _test_a_crane_tower_casts_no_shadow(t)

## Across a north-south street a cause lies left to right, across an east-west one it lies down
## the screen, and the two are different pictures rather than one drawn for both.
func _test_each_street_axis_has_its_own_picture(t: TestRunner) -> void:
	for kind: int in ClosureMarker.CAUSES:
		var across := ClosureMarker.cause_picture(kind, true)
		var down := ClosureMarker.cause_picture(kind, false)
		t.check(down != &"" and down != across,
				"%s has its own picture for an east-west street (%s)"
				% [RoadClosure.display_name(kind), down])
		var across_size := AtlasTable.baked().native_size(across)
		var down_size := AtlasTable.baked().native_size(down)
		t.check(across_size.x > across_size.y,
				"%s's north-south picture lies across the screen (%s)"
				% [RoadClosure.display_name(kind), across_size])
		t.check(down_size.y > down_size.x,
				"%s's east-west picture lies down the screen (%s)"
				% [RoadClosure.display_name(kind), down_size])
	t.check(ClosureMarker.cause_picture(RoadClosure.Kind.CORDON, true) == &""
			and ClosureMarker.cause_picture(RoadClosure.Kind.CORDON, false) == &"",
			"a cordon leaves nothing in the road on either axis")

## Lying down the screen, a cause covers the same length of road its across picture spans, up
## from its feet — so the picture has to be at least that tall, and its feet have to stand far
## enough below the street's middle for that length to be centred on it, as the across picture is.
func _test_a_cause_is_centred_on_the_street_it_closes(t: TestRunner) -> void:
	for kind: int in ClosureMarker.CAUSES:
		var label := RoadClosure.display_name(kind)
		var lie := float(AtlasTable.baked().native_size(ClosureMarker.cause_picture(kind, true)).x)
		var tall := float(AtlasTable.baked().native_size(ClosureMarker.cause_picture(kind, false)).y)
		t.check(tall >= lie,
				"%s's east-west picture (%.0fpx tall) holds the %.0fpx of road it lies along"
				% [label, tall, lie])
		var feet := ClosureMarker.cause_feet(kind, false)
		var middle := feet.y - lie * 0.5
		t.check(is_zero_approx(feet.x) and is_zero_approx(middle),
				"%s's length of road down the screen is centred on the street (%.1f off)"
				% [label, middle])
		t.check(ClosureMarker.cause_feet(kind, true) == Vector2.ZERO,
				"%s across the screen stands on the street's middle" % label)

## **A cause lying across the screen casts one oval, drawn from the shadow page** by a node of its
## own; lying down the screen its shadow is a capsule no picture on the page is, and the panels, the
## sign and the posts cast none. `--polygon-shadows` takes the node away: the cause fills its own.
func _test_a_cause_across_the_street_draws_its_shadow_from_the_shadow_page(t: TestRunner) -> void:
	var cases := [
		[ClosureMarker.Piece.CAUSE, true, false, 1, "a cause lying across the screen"],
		[ClosureMarker.Piece.CAUSE, false, false, 0, "a cause lying down the screen"],
		[ClosureMarker.Piece.FENCE, true, false, 0, "a panel of barrier"],
		[ClosureMarker.Piece.CAUSE, true, true, 0, "a cause drawn as polygons"],
	]
	for case: Array in cases:
		var library := ShadowChildren.library(case[2] as bool)
		var marker := ClosureMarker.new()
		marker.stand_as(case[0] as ClosureMarker.Piece, RoadClosure.Kind.ROADWORKS, case[1] as bool)
		marker.use_atlas(library)
		t.add_child(marker)
		for i in 2:
			await t.get_tree().process_frame
		var shadows := ShadowChildren.of(marker)
		t.check(shadows.size() == case[3] as int,
				"%s has %d shadow nodes (%d)" % [case[4], case[3], shadows.size()])
		if case[3] as int == 1:
			t.check(library.pictures_asked().has(GroundShape.SHADOW_OVAL_PICTURE),
					"which draws the baked oval")
		marker.free()

## **A crane closes only an east-west street**, so it has a base lying down the screen and nothing
## lying across; its base is centred on the street over the roadworks' length of road, whose footprint
## it keeps. No other kind has a tower, and none lies across.
func _test_a_crane_lies_down_the_screen_only(t: TestRunner) -> void:
	var crane := RoadClosure.Kind.CRANE
	var base := ClosureMarker.cause_picture(crane, false)
	t.check(base != &"" and ClosureMarker.cause_picture(crane, true) == &"",
			"a crane has a base lying down the screen (%s) and nothing lying across" % base)
	var lie := float(AtlasTable.baked().native_size(
			ClosureMarker.cause_picture(RoadClosure.Kind.ROADWORKS, true)).x)
	var base_size := AtlasTable.baked().native_size(base)
	t.check(float(base_size.y) >= lie,
			"the crane's base (%dpx tall) holds the %.0fpx of road it lies along" % [base_size.y, lie])
	t.check(is_zero_approx(ClosureMarker.cause_feet(crane, false).y - lie * 0.5),
			"the crane's base is centred on the street over the roadworks' length of road")
	t.check(ClosureMarker.tower_picture(crane, true) == &"",
			"a crane has no tower lying across the screen")
	for kind: int in ClosureMarker.CAUSES:
		t.check(ClosureMarker.tower_picture(kind, false) == &"",
				"%s has no tower" % RoadClosure.display_name(kind))

## **A crane's tower fits the ground behind the street**, read off what the tower piece lays through
## the drawer it is handed (`draw_through()`, a recording drawer here) once it is resident and a frame
## has drawn it: one picture, the tower's, no wider than the strip of building lots the planner asks
## for (`RoadClosure.CRANE_REACH_TILES`), its top no further up the screen than the far edge of the
## block north of the street, which is half the street's corridor and a block from the street's
## middle, and standing on the base above the street's middle rather than below it.
func _test_a_crane_tower_fits_its_block(t: TestRunner) -> void:
	var crane := RoadClosure.Kind.CRANE
	var recorder := RecordingSceneryDrawer.new()
	var library := AtlasLibrary.new()
	var marker := ClosureMarker.new()
	marker.stand_as(ClosureMarker.Piece.TOWER, crane, false)
	marker.use_atlas(library)
	marker.draw_through(recorder)
	t.add_child(marker)
	marker.residence().set_resident(true)
	for i in 2:
		await t.get_tree().process_frame
	var shown := recorder.shown_on(marker)
	var picture := library.region(ClosureMarker.tower_picture(crane, false))
	t.check(shown.size() == 1 and shown[0].texture == picture,
			"the tower lays one picture, the tower's (%d laid)" % shown.size())
	if shown.size() == 1:
		var tower: Rect2 = shown[0].rect
		var strip := float(RoadClosure.CRANE_REACH_TILES * Tuning.TILE_SIZE)
		t.check(tower.has_area() and tower.size.x <= strip,
				"the tower (%.0fpx wide) is no wider than the strip of lots behind it (%.0fpx)"
				% [tower.size.x, strip])
		var block_top := -float(Lattices.up().width() * Tuning.TILE_SIZE) * 0.5 \
				- float(Lattices.game().block() * Tuning.TILE_SIZE)
		t.check(tower.position.y >= block_top,
				"the tower's top (%.0f) stays inside the block north of the street (%.0f)"
				% [tower.position.y, block_top])
		t.check(tower.end.y < 0.0 and is_zero_approx(tower.get_center().x),
				"the tower stands up from the street's middle, above it (%s)" % tower)
	marker.free()

## **The tower never sizes a shadow**: it is a piece of its own, standing in the air over the roofs,
## and casts none; the base keeps its cause's shadow, read off the base's own picture.
func _test_a_crane_tower_casts_no_shadow(t: TestRunner) -> void:
	for polygons: bool in [false, true]:
		var library := ShadowChildren.library(polygons)
		var marker := ClosureMarker.new()
		marker.stand_as(ClosureMarker.Piece.TOWER, RoadClosure.Kind.CRANE, false)
		marker.use_atlas(library)
		t.add_child(marker)
		for i in 2:
			await t.get_tree().process_frame
		t.check(ShadowChildren.of(marker).is_empty(),
				"a crane's tower has no shadow node (polygon shadows %s)" % polygons)
		marker.free()
