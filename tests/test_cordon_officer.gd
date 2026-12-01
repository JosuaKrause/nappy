extends RefCounted
## One of day 12's cordon officers (`CordonOfficer`): his contact shadow is a node of his own drawn
## from the shadow page, on the ground under him, and `--polygon-shadows` takes the node away. How the
## cordon stands and moves him is `tests/test_park_cordon.gd`'s.

const ShadowChildren := preload("res://tests/shadow_children.gd")

func run(t: TestRunner) -> void:
	await _test_his_shadow_is_drawn_from_the_shadow_page(t)

func _test_his_shadow_is_drawn_from_the_shadow_page(t: TestRunner) -> void:
	for polygons: bool in [false, true]:
		var library := ShadowChildren.library(polygons)
		var officer := CordonOfficer.new()
		officer.use_atlas(library)
		t.add_child(officer)
		officer.walk(Vector2.RIGHT, 3.0)
		await t.get_tree().process_frame
		var shadows := ShadowChildren.of(officer)
		if polygons:
			t.check(shadows.is_empty(), "drawn as polygons he has no shadow node")
		else:
			t.check(shadows.size() == 1, "he has one shadow node (%d)" % shadows.size())
			t.check(library.pictures_asked().has(GroundShape.SHADOW_OVAL_PICTURE),
					"which draws the baked oval")
		officer.free()
