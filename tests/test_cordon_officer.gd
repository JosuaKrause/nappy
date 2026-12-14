extends RefCounted
## One of day 12's cordon officers (`CordonOfficer`): he walks in the modelled policeman's walk by the
## ground he covers and stands in his standing picture, each way he can face, and his shadow is a node of his
## own drawn from the shadow page, of the same pose, which `--polygon-shadows` takes away. How the
## cordon stands and moves him is `tests/test_park_cordon.gd`'s.

const ShadowChildren := preload("res://tests/shadow_children.gd")

func run(t: TestRunner) -> void:
	await _test_he_walks_while_he_covers_ground_and_stands_while_he_does_not(t)
	await _test_his_shadow_is_drawn_from_the_shadow_page(t)

func _test_he_walks_while_he_covers_ground_and_stands_while_he_does_not(t: TestRunner) -> void:
	var figure := ModelledFigure.policeman()
	var wrong: Array[String] = []
	for sector in 8:
		var library := ShadowChildren.library()
		var officer := CordonOfficer.new()
		officer.use_atlas(library)
		t.add_child(officer)
		var way := Vector2.from_angle(deg_to_rad(sector * 45.0))
		var covered := 0.0
		for step: float in [1.3, 11.0, 11.0, 11.0, 11.0, 0.0]:
			library.pictures_asked()
			officer.walk(way, step)
			covered += step
			await t.get_tree().process_frame
			var pose := ModelledFigure.Pose.WALKING if step > 0.0 else ModelledFigure.Pose.STANDING
			var his := figure.picture(pose, sector, covered)
			var shadow := "illustrated/long-shadows/policeman_" + his.get_file()
			var asked := library.pictures_asked()
			if not asked.has(StringName(his)) or not asked.has(StringName(shadow)) or asked.size() != 2:
				wrong.append("%s after %.1f: %s" % [GroundShadow.WAYS[sector], covered, asked])
		officer.free()
	t.check(wrong.is_empty(), "he is drawn in his walk by the ground he covers and standing when he stops, "
			+ "over the long shadow of the same picture and no oval (%s)" % [wrong])

func _test_his_shadow_is_drawn_from_the_shadow_page(t: TestRunner) -> void:
	for polygons: bool in [false, true]:
		var officer := CordonOfficer.new()
		officer.use_atlas(ShadowChildren.library(polygons))
		t.add_child(officer)
		officer.walk(Vector2.RIGHT, 3.0)
		await t.get_tree().process_frame
		var shadows := ShadowChildren.of(officer)
		t.check(shadows.size() == (0 if polygons else 1), "he has %s shadow node (%d)"
				% ["no" if polygons else "one", shadows.size()])
		officer.free()
