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
		marker.stand_as(case[0] as ClosureMarker.Piece, RoadClosure.Kind.CRASH, case[1] as bool)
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
