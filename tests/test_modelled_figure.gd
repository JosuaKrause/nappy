extends RefCounted
## Somebody drawn from a model (`ModelledFigure`), asked of each there is, the policeman, the robber and the
## guard: that every picture of him and its shadow are baked, that he has one for each way he can face, or the
## eastern one mirrored for the west where he is the same from both sides, that a gait's picture is the ground
## he has covered and a pose that is none has one, and that his shadow is his own for every way, of the step
## drawn, begins at his feet and falls to the south-west. Who decides the pose is each owner's own suite
## (`tests/test_pursuer_look.gd`, `tests/test_event_views.gd`, `tests/test_cordon_officer.gd`).

const BakedRegions := preload("res://tests/baked_regions.gd")
const ModelledPictures := preload("res://tests/modelled_pictures.gd")
const RecordingGroundShadow := preload("res://tests/recording_ground_shadow.gd")

## More ground than two cycles of any gait, in px.
const GROUND := 250
## Further than a standing man's foot reaches from the point between his feet, in px.
const FOOT_REACH := 6.0
## The eastern way each western one is the mirror of, by `GroundShadow.WAYS`' order.
const MIRROR_OF: Dictionary[int, int] = {3: 1, 4: 0, 5: 7}


## One man: the word his files carry, his poses that are gaits and those that are not, and those that are
## drawn mirrored going west.
class Man:
	var word: String
	var figure: ModelledFigure
	var gaits: Array[ModelledFigure.Pose]
	var still: Array[ModelledFigure.Pose]
	var mirrored: Array[ModelledFigure.Pose]

	func _init(named: String, drawn: ModelledFigure, steps: Array[ModelledFigure.Pose],
			stands: Array[ModelledFigure.Pose], both_sides: Array[ModelledFigure.Pose]) -> void:
		word = named
		figure = drawn
		gaits = steps
		still = stands
		mirrored = both_sides

	func poses() -> Array[ModelledFigure.Pose]:
		return still + gaits


func _men() -> Array[Man]:
	var stands: Array[ModelledFigure.Pose] = [ModelledFigure.Pose.STANDING, ModelledFigure.Pose.ALERT,
			ModelledFigure.Pose.LUNGING]
	var guards_gaits: Array[ModelledFigure.Pose] = [ModelledFigure.Pose.WALKING, ModelledFigure.Pose.JOGGING,
			ModelledFigure.Pose.RUNNING, ModelledFigure.Pose.HOLDING]
	return [
		Man.new("policeman", ModelledFigure.policeman(), [ModelledFigure.Pose.WALKING,
				ModelledFigure.Pose.RUNNING, ModelledFigure.Pose.HOLDING], stands, []),
		Man.new("robber", ModelledFigure.robber(), [ModelledFigure.Pose.CREEPING,
				ModelledFigure.Pose.WALKING, ModelledFigure.Pose.RUNNING, ModelledFigure.Pose.FLEEING], stands,
				[ModelledFigure.Pose.STANDING, ModelledFigure.Pose.ALERT, ModelledFigure.Pose.LUNGING,
				ModelledFigure.Pose.CREEPING, ModelledFigure.Pose.WALKING, ModelledFigure.Pose.RUNNING]),
		Man.new("guard", ModelledFigure.guard(), guards_gaits, stands, stands + guards_gaits),
	]

func run(t: TestRunner) -> void:
	for man in _men():
		_test_every_picture_of_him_is_baked(t, man)
		_test_every_way_he_faces_is_his_own_or_the_east_mirrored(t, man)
		_test_a_mirrored_gait_takes_the_step_of_the_way_it_goes(t, man)
		_test_a_gait_goes_by_the_ground_covered(t, man)
		_test_a_still_pose_is_one_picture_whatever_ground_he_covered(t, man)
		_test_he_passes_twice_a_cycle(t, man)
		_test_his_shadow_is_of_the_step_drawn_and_falls_south_west(t, man)
	_test_a_gait_has_as_many_pictures_as_it_is_handed(t)

## What he is shown in is on the page, and what the page holds of him is shown: a picture nothing draws is
## memory held for the life of the process.
func _test_every_picture_of_him_is_baked(t: TestRunner, man: Man) -> void:
	var table := AtlasTable.baked()
	var shown := {}
	for pose in man.poses():
		shown.merge(ModelledPictures.of(man.figure, pose))
	var canvases := {}
	var missing: Array[String] = []
	for picture: String in shown:
		if not table.has_region(StringName(picture)):
			missing.append(picture)
			continue
		canvases[table.native_size(StringName(picture))] = true
	t.check(missing.is_empty(), "every picture of the %s is baked (%s are not)" % [man.word, missing])
	t.check(canvases.size() == 1, "all on one canvas, so one offset stands them all (%s)" % [canvases.keys()])
	var his := BakedRegions.on(EventPictures.ATLAS_GROUP).filter(func(name: StringName) -> bool:
			return String(name).begins_with("illustrated/%s/" % man.word))
	var unused := his.filter(func(name: StringName) -> bool: return not shown.has(String(name)))
	t.check(his.size() == shown.size() and unused.is_empty(),
			"and the page holds those and none of his that is never shown (%d of %d, %s)"
			% [his.size(), shown.size(), unused])

func _test_every_way_he_faces_is_his_own_or_the_east_mirrored(t: TestRunner, man: Man) -> void:
	for pose in man.poses():
		var name := "%s '%s'" % [man.word, ModelledFigure.WORDS[pose]]
		var ways := {}
		var mirrored: Array[int] = []
		for sector in 8:
			ways[man.figure.picture(pose, sector, 0.0)] = true
			if man.figure.is_mirrored(pose, sector):
				mirrored.append(sector)
		if pose not in man.mirrored:
			t.check(ways.size() == 8 and mirrored.is_empty(),
					"%s has a picture for each way he faces, none mirrored (%d, %s)" % [name, ways.size(), mirrored])
			continue
		t.check(mirrored == MIRROR_OF.keys(), "%s is mirrored going west and no other way (%s)" % [name, mirrored])
		var east := {}
		for sector in 8:
			if sector not in MIRROR_OF:
				east.merge(ModelledPictures.of(man.figure, pose, sector))
		var strangers: Array[String] = []
		for sector: int in MIRROR_OF:
			var his := ModelledPictures.of(man.figure, pose, sector)
			if his.size() != (ModelledFigure.FRAMES if pose in man.gaits else 1):
				strangers.append("%d pictures %s" % [his.size(), GroundShadow.WAYS[sector]])
			for picture: String in his:
				if not ModelledPictures.of(man.figure, pose, MIRROR_OF[sector]).has(picture):
					strangers.append(picture)
		t.check(strangers.is_empty(), "%s: each western way shows its eastern one's pictures (%s)"
				% [name, strangers])

## **A mirrored man's left leg is the right one of his picture**, so going west he is in the picture that going
## east he is in half a cycle later, whatever ground he has covered.
func _test_a_mirrored_gait_takes_the_step_of_the_way_it_goes(t: TestRunner, man: Man) -> void:
	for pose in man.gaits:
		if pose not in man.mirrored:
			continue
		var off := 0
		for sector: int in MIRROR_OF:
			for ground in GROUND:
				var drawn := _step_of(man.figure.picture(pose, sector, ground))
				var east := _step_of(man.figure.picture(pose, MIRROR_OF[sector], ground))
				off += 1 if posmod(drawn - east, ModelledFigure.FRAMES) != ModelledFigure.STEP_FRAMES else 0
		t.check(off == 0, "%s '%s' is half a cycle on where it is mirrored (%d are not)"
				% [man.word, ModelledFigure.WORDS[pose], off])

## The frames come in order, each once a cycle, and a cycle is the same wherever on the route it starts.
func _test_a_gait_goes_by_the_ground_covered(t: TestRunner, man: Man) -> void:
	var figure := man.figure
	for pose in man.gaits:
		for sector: int in [0, 4]:
			var order: Array[String] = []
			for tenth in GROUND * 10:
				var now := figure.picture(pose, sector, tenth * 0.1)
				if order.is_empty() or order[-1] != now:
					order.append(now)
			var name := "%s '%s' going %s" % [man.word, ModelledFigure.WORDS[pose], GroundShadow.WAYS[sector]]
			var frames := ModelledFigure.FRAMES
			var once := {}
			for i in frames:
				once[order[i]] = true
			t.check(once.size() == frames, "%s goes through every picture before it repeats one" % name)
			var repeats := order.size() > frames
			for i in range(frames, order.size()):
				repeats = repeats and order[i] == order[i - frames]
			t.check(repeats, "%s then goes through them again in the same order" % name)
			var steps_agree := true
			for ground in GROUND:
				steps_agree = steps_agree and (figure.step(pose, ground) == figure.step(pose, ground + 1.0)) \
						== (figure.picture(pose, sector, ground) == figure.picture(pose, sector, ground + 1.0))
			t.check(steps_agree, "%s: his step changes exactly when his picture does" % name)

## **A gait rendered in more pictures needs its own number and nothing else**: a man handed 32 for his walk
## goes through 32, is half of them on where he is mirrored, passes one leg by the other twice, and his
## step tells every one of them from every picture of his other gaits.
func _test_a_gait_has_as_many_pictures_as_it_is_handed(t: TestRunner) -> void:
	var walking := ModelledFigure.Pose.WALKING
	var running := ModelledFigure.Pose.RUNNING
	var both: Array[ModelledFigure.Pose] = [walking]
	var man := ModelledFigure.new("policeman", 7.0, Vector2.ZERO,
			{walking: Stride.new(32, 64.0), running: Stride.new(8, 64.0)}, both)
	var shown := {}
	var steps := {}
	var turns := 0
	var half_on := true
	for tick in 64:
		var ground := float(tick)
		shown[man.picture(walking, 0, ground)] = true
		steps[man.step(walking, ground)] = true
		steps[man.step(running, ground)] = true
		turns += 1 if man.is_passing(walking, ground) != man.is_passing(walking, ground + 1.0) else 0
		half_on = half_on and posmod(_step_of(man.picture(walking, 4, ground))
				- _step_of(man.picture(walking, 0, ground)), 32) == 16
	t.check(shown.size() == 32 and half_on, "32 pictures of a walk, a mirrored one 16 on (%d)" % shown.size())
	t.check(turns == 4, "one leg passes the other twice (%d turns)" % turns)
	t.check(steps.size() == 40, "every picture of both gaits is a step of its own (%d)" % steps.size())

func _test_a_still_pose_is_one_picture_whatever_ground_he_covered(t: TestRunner, man: Man) -> void:
	var steps := {}
	for pose in man.still:
		for sector: int in [2, 4]:
			var shown := {}
			for ground in GROUND:
				shown[man.figure.picture(pose, sector, float(ground))] = true
			t.check(shown.size() == 1, "%s '%s' is one picture (%d)"
					% [man.word, ModelledFigure.WORDS[pose], shown.size()])
		steps[man.figure.step(pose, 0.0)] = true
	t.check(steps.size() == man.still.size(), "and each is another step for whoever redraws him")

func _test_he_passes_twice_a_cycle(t: TestRunner, man: Man) -> void:
	var figure := man.figure
	for pose in man.gaits:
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
		t.check(turns == 4, "%s '%s' passes one leg by the other twice in its cycle (%d turns)"
				% [man.word, ModelledFigure.WORDS[pose], turns])

## The shadow is named for the way he faces and the step he is in, which a mirrored picture is not.
func _test_his_shadow_is_of_the_step_drawn_and_falls_south_west(t: TestRunner, man: Man) -> void:
	var figure := man.figure
	var shadow := RecordingGroundShadow.new(AtlasLibrary.new())
	var other: Array[String] = []
	var astray: Array[StringName] = []
	var off_his_feet: Array[StringName] = []
	var out_of_the_box: Array[StringName] = []
	for pose in man.poses():
		for sector in 8:
			for eighth in ModelledFigure.FRAMES if pose in man.gaits else 1:
				var ground := eighth * GROUND / 8.0
				shadow.begin_cast()
				figure.cast_on(shadow, pose, sector, ground)
				shadow.end_cast()
				var cast := shadow.picture()
				var wanted := "%s_%s_%s" % [man.word, ModelledFigure.WORDS[pose], GroundShadow.WAYS[sector]]
				if pose in man.gaits:
					var step := _step_of(figure.picture(pose, sector, ground))
					if figure.is_mirrored(pose, sector):
						step = posmod(step - ModelledFigure.STEP_FRAMES, ModelledFigure.FRAMES)
					wanted += "_%d" % step
				if String(cast).get_file() != wanted:
					other.append("%s, not %s" % [cast, wanted])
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
	t.check(other.is_empty(), "every shadow of the %s is of the way he faces and the step drawn (%s)"
			% [man.word, other])
	t.check(out_of_the_box.is_empty(), "and within the box he is put down out of sight by (%s)" % [out_of_the_box])
	t.check(astray.is_empty(), "every one falls to the south-west (%s)" % [astray])
	t.check(off_his_feet.is_empty(), "and standing, it begins at his feet (%s)" % [off_his_feet])
	shadow.free()

## Which of a gait's pictures `picture` is, the number its name ends in.
static func _step_of(picture: String) -> int:
	return picture.get_slice("_", picture.get_slice_count("_") - 1).to_int()
