extends RefCounted
## Somebody drawn from a model (`ModelledFigure`), asked of the one there is, the policeman: that every
## picture of him and its shadow are baked, one for each of the eight ways, that a gait's picture is the
## ground he has covered and a pose that is none has one, and that his shadow is of the pose drawn, begins at
## his feet and falls to the south-west whichever way he faces. Who decides the pose is each owner's own
## suite (`tests/test_pursuer_look.gd`, `tests/test_cordon_officer.gd`).

const BakedRegions := preload("res://tests/baked_regions.gd")
const ModelledPictures := preload("res://tests/modelled_pictures.gd")
const RecordingGroundShadow := preload("res://tests/recording_ground_shadow.gd")

## The poses that are gaits, and those that are not.
const GAITS: Array[ModelledFigure.Pose] = [ModelledFigure.Pose.WALKING, ModelledFigure.Pose.RUNNING,
		ModelledFigure.Pose.HOLDING]
const STILL: Array[ModelledFigure.Pose] = [ModelledFigure.Pose.STANDING, ModelledFigure.Pose.ALERT,
		ModelledFigure.Pose.LUNGING]
## More ground than two cycles of any gait, in px.
const GROUND := 200
## Further than a standing man's foot reaches from the point between his feet, in px.
const FOOT_REACH := 6.0

func run(t: TestRunner) -> void:
	_test_every_picture_of_him_is_baked(t)
	_test_every_way_he_faces_is_a_picture_of_its_own(t)
	_test_a_gait_goes_by_the_ground_covered(t)
	_test_a_still_pose_is_one_picture_whatever_ground_he_covered(t)
	_test_he_passes_twice_a_cycle(t)
	_test_his_shadow_is_of_the_pose_drawn_and_falls_south_west(t)

## What he is shown in is on the page, and what the page holds of him is shown: a picture nothing draws is
## memory held for the life of the process.
func _test_every_picture_of_him_is_baked(t: TestRunner) -> void:
	var table := AtlasTable.baked()
	var shown := ModelledPictures.all(ModelledFigure.policeman())
	var canvases := {}
	var missing: Array[String] = []
	for picture: String in shown:
		if not table.has_region(StringName(picture)):
			missing.append(picture)
			continue
		canvases[table.native_size(StringName(picture))] = true
	t.check(missing.is_empty(), "every picture of him is baked (%s are not)" % [missing])
	t.check(canvases.size() == 1, "all on one canvas, so one offset stands them all (%s)" % [canvases.keys()])
	var his := BakedRegions.on(EventPictures.ATLAS_GROUP).filter(func(name: StringName) -> bool:
			return String(name).begins_with("illustrated/policeman/"))
	var unused := his.filter(func(name: StringName) -> bool: return not shown.has(String(name)))
	t.check(his.size() == shown.size() and unused.is_empty(),
			"and the page holds those and none of his that is never shown (%d of %d, %s)"
			% [his.size(), shown.size(), unused])

func _test_every_way_he_faces_is_a_picture_of_its_own(t: TestRunner) -> void:
	var figure := ModelledFigure.policeman()
	for pose: ModelledFigure.Pose in ModelledFigure.WORDS:
		var ways := {}
		for sector in 8:
			ways[figure.picture(pose, sector, 0.0)] = true
		t.check(ways.size() == 8, "'%s' has a picture for each way he faces (%d)"
				% [ModelledFigure.WORDS[pose], ways.size()])

## The frames come in order, each once a cycle, and a cycle is the same wherever on the route it starts.
func _test_a_gait_goes_by_the_ground_covered(t: TestRunner) -> void:
	var figure := ModelledFigure.policeman()
	for pose in GAITS:
		var order: Array[String] = []
		for tenth in GROUND * 10:
			var now := figure.picture(pose, 0, tenth * 0.1)
			if order.is_empty() or order[-1] != now:
				order.append(now)
		var name: String = ModelledFigure.WORDS[pose]
		var frames := ModelledFigure.FRAMES
		var once := {}
		for i in frames:
			once[order[i]] = true
		t.check(once.size() == frames, "'%s' goes through every picture before it repeats one" % name)
		var repeats := order.size() > frames
		for i in range(frames, order.size()):
			repeats = repeats and order[i] == order[i - frames]
		t.check(repeats, "'%s' then goes through them again in the same order" % name)
		var steps_agree := true
		for ground in GROUND:
			steps_agree = steps_agree and (figure.step(pose, ground) == figure.step(pose, ground + 1.0)) \
					== (figure.picture(pose, 0, ground) == figure.picture(pose, 0, ground + 1.0))
		t.check(steps_agree, "'%s': his step changes exactly when his picture does" % name)

func _test_a_still_pose_is_one_picture_whatever_ground_he_covered(t: TestRunner) -> void:
	var figure := ModelledFigure.policeman()
	var steps := {}
	for pose in STILL:
		var shown := {}
		for ground in GROUND:
			shown[figure.picture(pose, 2, float(ground))] = true
		steps[figure.step(pose, 0.0)] = true
		t.check(shown.size() == 1, "'%s' is one picture (%d)" % [ModelledFigure.WORDS[pose], shown.size()])
	t.check(steps.size() == STILL.size(), "and each is another step for whoever redraws him")

func _test_he_passes_twice_a_cycle(t: TestRunner) -> void:
	var figure := ModelledFigure.policeman()
	for pose in GAITS:
		var first := figure.picture(pose, 0, 0.0)
		var left := false
		var turns := 0
		var before := figure.is_passing(pose, 0.0)
		for tenth in GROUND * 10:
			var now := figure.is_passing(pose, tenth * 0.1)
			turns += 1 if now != before else 0
			before = now
			var picture := figure.picture(pose, 0, tenth * 0.1)
			left = left or picture != first
			if left and picture == first:
				break
		t.check(turns == 4, "'%s' passes one leg by the other twice in its cycle (%d turns)"
				% [ModelledFigure.WORDS[pose], turns])

func _test_his_shadow_is_of_the_pose_drawn_and_falls_south_west(t: TestRunner) -> void:
	var figure := ModelledFigure.policeman()
	var shadow := RecordingGroundShadow.new(AtlasLibrary.new())
	var other_pose: Array[StringName] = []
	var astray: Array[StringName] = []
	var off_his_feet: Array[StringName] = []
	var out_of_the_box: Array[StringName] = []
	for pose: ModelledFigure.Pose in ModelledFigure.WORDS:
		for sector in 8:
			for eighth in 8 if pose in GAITS else 1:
				var ground := eighth * GROUND / 8.0
				shadow.begin_cast()
				figure.cast_on(shadow, pose, sector, ground)
				shadow.end_cast()
				var cast := shadow.picture()
				if String(cast).get_file() != "policeman_" + figure.picture(pose, sector, ground).get_file():
					other_pose.append(cast)
				if not figure.shadow_box().encloses(shadow.picture_box()):
					out_of_the_box.append(cast)
				var middle := shadow.picture_middle()
				if middle.x >= 0.0 or middle.y <= 0.0:
					astray.append(cast)
				if pose == ModelledFigure.Pose.STANDING:
					var nearest := INF
					for dark in shadow.dark_ground():
						nearest = minf(nearest, dark.length())
					if nearest > FOOT_REACH:
						off_his_feet.append(cast)
	t.check(other_pose.is_empty(), "every shadow is of the picture drawn (%s)" % [other_pose])
	t.check(out_of_the_box.is_empty(), "and within the box he is put down out of sight by (%s)" % [out_of_the_box])
	t.check(astray.is_empty(), "every one falls to the south-west (%s)" % [astray])
	t.check(off_his_feet.is_empty(), "and standing, it begins at his feet (%s)" % [off_his_feet])
	shadow.free()
