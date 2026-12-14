extends RefCounted
## One of a closed park's people walking out (`ParkLeaver`), as the shadow under them: a grown-up is
## drawn as the crowd's modelled person and casts the long shadow of that model, and a child, who keeps
## a drawing, keeps the oval. How they are walked out is `tests/test_park_cordon.gd`'s.

const RecordingAtlas := preload("res://tests/recording_atlas.gd")

func run(t: TestRunner) -> void:
	await _test_only_the_modelled_cast_a_long_shadow(t)

func _test_only_the_modelled_cast_a_long_shadow(t: TestRunner) -> void:
	for pose: ParkPeople.Pose in ParkPeople.Pose.values():
		var atlas := RecordingAtlas.new()
		var walker := ParkLeaver.new()
		walker.dress(atlas, pose, Color.WHITE)
		t.add_child(walker)
		await t.get_tree().process_frame
		_check_the_shadow(t, atlas.pictures_asked(), pose)
		walker.walk(Vector2.LEFT, 2.0)
		await t.get_tree().process_frame
		var walking := atlas.pictures_asked()
		if pose != ParkPeople.Pose.CHILD:
			_check_the_shadow(t, walking, pose)
		t.check(not walking.has(GroundShape.SHADOW_OVAL_PICTURE), "an oval is not drawn again as they walk")
		walker.free()

func _check_the_shadow(t: TestRunner, asked: Array[StringName], pose: ParkPeople.Pose) -> void:
	var long := asked.any(func(name: StringName) -> bool: return String(name).contains("long-shadows"))
	var child := pose == ParkPeople.Pose.CHILD
	t.check(long != child and asked.has(GroundShape.SHADOW_OVAL_PICTURE) == child,
			"%s casts %s (%s)" % [ParkPeople.Pose.find_key(pose),
			"an oval" if child else "a long shadow", asked])
