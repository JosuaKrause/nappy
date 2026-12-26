extends RefCounted
## One of a closed park's people walking out (`ParkLeaver`), as they are drawn: a grown-up as the crowd's
## modelled person, a child as the modelled child who played there, up on their feet and stepping, and each
## with the long shadow of their own model under them. How they are walked out is
## `tests/test_park_cordon.gd`'s.

const RecordingAtlas := preload("res://tests/recording_atlas.gd")
const DrawnWalk := preload("res://tests/drawn_walk.gd")

func run(t: TestRunner) -> void:
	await _test_each_casts_the_long_shadow_of_who_they_are(t)
	await _test_a_child_gets_up_and_steps(t)
	await _test_a_grown_ups_foot_stays_put_between_ticks(t)

func _walker(t: TestRunner, atlas: AtlasLibrary, kind: ParkPeople.Pose, who: StringName) -> ParkLeaver:
	var walker := ParkLeaver.new()
	walker.dress(atlas, ParkPersonLook.new(kind, who, ParkPersonLook.SOUTH), Color.WHITE)
	t.add_child(walker)
	return walker

func _test_each_casts_the_long_shadow_of_who_they_are(t: TestRunner) -> void:
	for kind: ParkPeople.Pose in ParkPeople.Pose.values():
		var atlas := RecordingAtlas.new()
		var is_a_child := kind not in [ParkPeople.Pose.SITTING, ParkPeople.Pose.STANDING]
		var who := ParkPersonLook.CHILDREN[0] if is_a_child else ParkPersonLook.GROWN_UPS[0]
		var walker := _walker(t, atlas, kind, who)
		await t.get_tree().process_frame
		var asked := atlas.pictures_asked()
		t.check(asked.any(func(name: StringName) -> bool: return String(name).contains("long-shadows")),
				"who has just got up has a shadow already")
		walker.walk(Vector2.LEFT, 2.0)
		await t.get_tree().process_frame
		asked.append_array(atlas.pictures_asked())
		var casts := "long-shadows/park_child" if is_a_child else "long-shadows/walker"
		t.check(asked.any(func(name: StringName) -> bool: return String(name).contains(casts)),
				"%s casts a long shadow of their own (%s)" % [ParkPeople.Pose.find_key(kind), asked])
		t.check(not asked.has(GroundShape.SHADOW_OVAL_PICTURE), "and no oval")
		walker.free()

## **The child who walks out is the child who played, on their feet**: no picture of a child kneeling or
## digging is drawn of it, its head is its own, and over a few steps of ground it is drawn in both steps of
## its walk, facing the way it goes.
func _test_a_child_gets_up_and_steps(t: TestRunner) -> void:
	var headings := {ParkPersonLook.SOUTH: Vector2.DOWN, ParkPersonLook.EAST: Vector2.RIGHT,
			ParkPersonLook.WEST: Vector2.LEFT, ParkPersonLook.NORTH: Vector2.UP}
	for who in ParkPersonLook.CHILDREN:
		for way: StringName in headings:
			var atlas := RecordingAtlas.new()
			var walker := _walker(t, atlas, ParkPeople.Pose.CHILD, who)
			await t.get_tree().process_frame
			# The first steps turn it the way it goes.
			walker.walk(headings[way], 2.0)
			await t.get_tree().process_frame
			atlas.pictures_asked()
			for _step in 20:
				walker.walk(headings[way], 2.0)
				await t.get_tree().process_frame
			var asked := atlas.pictures_asked().map(func(name: StringName) -> String:
					return String(name).get_file())
			var drawn := asked.filter(func(name: String) -> bool: return name.begins_with("child_"))
			t.check(asked.has("child_%s_steps_1_coat" % way) and asked.has("child_%s_steps_2_coat" % way)
					and asked.has("head_%s_%s_open" % [way, who]),
					"%s walks %s on both feet (%s)" % [who, way, asked])
			t.check(drawn.all(func(name: String) -> bool:
					return name.contains("_steps_") or name.contains("_stands_")),
					"and is never drawn at play")
			walker.walk(headings[way], 0.0)
			await t.get_tree().process_frame
			t.check(atlas.pictures_asked().any(func(name: StringName) -> bool:
					return String(name).ends_with("child_%s_stands_coat" % way)), "stopped, both feet are down")
			walker.free()

## A grown-up on the way out is drawn as the crowd's walkers are: in every frame, between two ticks as well, on
## the ground of the picture that shows.
func _test_a_grown_ups_foot_stays_put_between_ticks(t: TestRunner) -> void:
	for way: Vector2 in [Vector2.LEFT, Vector2.DOWN]:
		var atlas := RecordingAtlas.new()
		var walker := _walker(t, atlas, ParkPeople.Pose.SITTING, ParkPersonLook.GROWN_UPS[0])
		var walk := DrawnWalk.new(walker, atlas, func(delta: float) -> void:
			var moved := Tuning.PEDESTRIAN_SPEED.y * delta
			walker.position += way * moved
			walker.walk(way, moved))
		await walk.watch(t, 6)
		t.check(walk.apart_within_a_tick() > 0.4, "going %s, frames are drawn well apart within one tick (%.2f of it)"
				% [way, walk.apart_within_a_tick()])
		t.check(walk.astray(way) < 0.05, "going %s, every one of %d drawn frames is on its picture's own ground (%.3f px off)"
				% [way, walk.frames(), walk.astray(way)])
		walk.free()
		walker.free()
