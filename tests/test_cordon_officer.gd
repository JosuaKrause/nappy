extends RefCounted
## One of day 12's cordon officers (`CordonOfficer`): he walks in the modelled policeman's walk by the
## ground he covers and stands in his standing picture, each way he can face, and his shadow is a node of his
## own drawn from the shadow page, of the same pose, which `--polygon-shadows` takes away. Walking he is drawn in
## every frame, between two ticks as well, in the step of the ground he is drawn on. How the
## cordon stands and moves him is `tests/test_park_cordon.gd`'s.

const ShadowChildren := preload("res://tests/shadow_children.gd")
const RecordingGroundShadow := preload("res://tests/recording_ground_shadow.gd")
const ModelledPictures := preload("res://tests/modelled_pictures.gd")
const DrawnBetweenTicks := preload("res://tests/drawn_between_ticks.gd")

func run(t: TestRunner) -> void:
	await _test_he_walks_while_he_covers_ground_and_stands_while_he_does_not(t)
	await _test_he_moves_a_little_while_he_stands(t)
	await _test_he_steps_between_two_ticks(t)
	await _test_his_shadow_is_drawn_from_the_shadow_page(t)
	await _test_with_poles_he_is_drawn_carrying_them(t)

## With the barrier's poles he is drawn as the man carrying them with the arm that drops them laid over him, in the
## step and over the shadow of his plain walk; and he turns by quarters, since he goes along a park's four sides.
func _test_with_poles_he_is_drawn_carrying_them(t: TestRunner) -> void:
	var figure := ModelledFigure.policeman()
	var places := HandPlaces.new()
	var shadow := RecordingGroundShadow.new(AtlasLibrary.new())
	var wrong: Array[String] = []
	for is_right: bool in [true, false]:
		var carried := CarriedPoles.new(is_right, places)
		var library := ShadowChildren.library()
		var officer := CordonOfficer.new()
		officer.use_atlas(library)
		officer.carry_poles(is_right, places)
		officer.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		t.add_child(officer)
		await t.get_tree().process_frame
		var covered := 0.0
		for leg: Array in [[Vector2.RIGHT, 0], [Vector2(1.0, 1.0).normalized(), 0], [Vector2.DOWN, 2], [Vector2.LEFT, 4],
				[Vector2.UP, 6]]:
			var way: Vector2 = leg[0]
			var sector: int = leg[1]
			library.pictures_asked()
			officer.walk(way, 5.0)
			covered += 5.0
			await t.get_tree().process_frame
			var number := figure.frame(ModelledFigure.Pose.WALKING, covered)
			_cast(figure, shadow, ModelledFigure.Pose.WALKING, sector, covered)
			var asked := library.pictures_asked()
			for wanted: StringName in [carried.him(sector, number), carried.arm(sector, CarriedPoles.HOLDING, number),
					shadow.picture()]:
				if not asked.has(wanted):
					wrong.append("%s going %s: %s" % [wanted, way, asked])
			var hand := officer.position + figure.off_his_ground(ModelledFigure.Pose.WALKING, sector, covered) \
					+ carried.hand(sector, CarriedPoles.HOLDING, number)
			if officer.hand().distance_to(hand) > 0.01:
				wrong.append("his hand going %s is %.1f px off" % [way, officer.hand().distance_to(hand)])
		officer.free()
	shadow.free()
	t.check(wrong.is_empty(), "he carries the poles in his own steps, by quarters (%s)" % [wrong.slice(0, 3)])

func _test_he_walks_while_he_covers_ground_and_stands_while_he_does_not(t: TestRunner) -> void:
	var figure := ModelledFigure.policeman()
	var shadow := RecordingGroundShadow.new(AtlasLibrary.new())
	var wrong: Array[String] = []
	for sector in 8:
		var library := ShadowChildren.library()
		var officer := CordonOfficer.new()
		officer.use_atlas(library)
		# Drawn where his last tick put him: between two ticks is the next test's.
		officer.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		t.add_child(officer)
		await t.get_tree().process_frame
		var way := Vector2.from_angle(deg_to_rad(sector * 45.0))
		var covered := 0.0
		for step: float in [1.3, 11.0, 11.0, 11.0, 11.0, 0.0]:
			library.pictures_asked()
			officer.walk(way, step)
			covered += step
			await t.get_tree().process_frame
			var pose := ModelledFigure.Pose.WALKING if step > 0.0 else ModelledFigure.Pose.STANDING
			var his := figure.picture(pose, sector, covered)
			_cast(figure, shadow, pose, sector, covered)
			var asked := library.pictures_asked()
			if not asked.has(StringName(his)) or not asked.has(shadow.picture()) or asked.size() != 2:
				wrong.append("%s after %.1f: %s" % [GroundShadow.WAYS[sector], covered, asked])
		officer.free()
	shadow.free()
	t.check(wrong.is_empty(), "he is drawn in his walk by the ground he covers and standing when he stops, "
			+ "over the long shadow of the same step and no oval (%s)" % [wrong])

## Casts onto `shadow` what `figure` casts in `pose` facing `sector` after `ground` px.
static func _cast(figure: ModelledFigure, shadow: GroundShadow, pose: ModelledFigure.Pose, sector: int,
		ground: float) -> void:
	shadow.begin_cast()
	figure.cast_on(shadow, pose, sector, ground)
	shadow.end_cast()

## In every frame the engine draws between two ticks he is in the picture of the ground he is drawn on, and his
## shadow lies where that ground's does.
func _test_he_steps_between_two_ticks(t: TestRunner) -> void:
	var figure := ModelledFigure.policeman()
	var walking := ModelledFigure.Pose.WALKING
	for sector: int in [0, 3, 6]:
		var way := EightDirection.way(sector)
		var library := ShadowChildren.library()
		var officer := CordonOfficer.new()
		officer.use_atlas(library)
		t.add_child(officer)
		var his_shadow := ShadowChildren.of(officer)[0]
		var expected := RecordingGroundShadow.new(AtlasLibrary.new())
		var covered := [0.0, 0.0]
		var pictures := {}
		var off := {"pictures": 0, "shadow": 0.0, "wanted": ""}
		var watch := DrawnBetweenTicks.new(officer, func(delta: float) -> void:
			var moved := 80.0 * delta
			covered[0] = covered[1]
			covered[1] += moved
			officer.position += way * moved
			officer.walk(way, moved),
		func(fraction: float) -> void:
			var ground := lerpf(float(covered[0]), float(covered[1]), fraction)
			# What the library was asked for since is the last frame's drawing.
			var asked := library.pictures_asked()
			if off["wanted"] != "":
				off["pictures"] += 0 if asked.has(StringName(str(off["wanted"]))) else 1
			off["wanted"] = figure.picture(walking, sector, ground)
			pictures[off["wanted"]] = true
			_cast(figure, expected, walking, sector, ground)
			off["shadow"] = maxf(float(off["shadow"]), his_shadow.outlines(Vector2.ZERO)[0][0].distance_to(
					expected.picture_box().position)))
		await watch.watch(t, 6)
		t.check(watch.apart_within_a_tick() > 0.4 and pictures.size() > 6,
				"going %s, frames are drawn well apart within one tick (%.2f of it, %d pictures)"
				% [way, watch.apart_within_a_tick(), pictures.size()])
		t.check(off["pictures"] == 0 and float(off["shadow"]) < 0.01,
				"going %s, every one is of the ground he is drawn on (%d are not), and his shadow (%.3f px off)"
				% [way, off["pictures"], off["shadow"]])
		watch.free()
		officer.free()
		expected.free()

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

## Standing, he is no statue (inbox #2880: "it's a general rule that living entities should have some form of movement or
## animation"), and two who stand by each other are not in step.
func _test_he_moves_a_little_while_he_stands(t: TestRunner) -> void:
	var stands := ModelledPictures.of(ModelledFigure.policeman(), ModelledFigure.Pose.STANDING, 2)
	var men: Array[CordonOfficer] = []
	var libraries: Array[ShadowChildren.RecordingAtlas] = []
	var seen: Array[Array] = [[], []]
	for n in 2:
		var library := ShadowChildren.library()
		var officer := CordonOfficer.new()
		officer.use_atlas(library)
		officer.position = Vector2(100.0 + 30.0 * n, 100.0)
		t.add_child(officer)
		men.append(officer)
		libraries.append(library)
	var was := Engine.time_scale
	Engine.time_scale = 10.0
	var until := Time.get_ticks_msec() + 1500
	while Time.get_ticks_msec() < until:
		await t.get_tree().process_frame
		for n in 2:
			for picture: StringName in libraries[n].pictures_asked():
				if stands.has(String(picture)):
					seen[n].append(picture)
	Engine.time_scale = was
	for officer in men:
		officer.free()
	t.check(seen[0].size() > 3 and seen[1].size() > 3, "he is drawn standing in one picture after another (%s)" % [seen])
	t.check(seen[0] != seen[1], "and two of them each in their own")
