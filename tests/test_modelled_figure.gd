extends RefCounted
## Somebody drawn from a model (`ModelledFigure`), asked of each there is, the policeman, the robber and the
## guard: that every picture of him and its shadow are baked, that he has one for each way he can face, or the
## eastern one mirrored for the west where he is the same from both sides, that a gait's picture is the ground
## he has covered and a pose that is none has one, that walking he is drawn on the ground of the picture that
## shows, his shadow with him, and that his shadow is his own for every way, of the step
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
## The gaits that are walks.
const WALKS: Array[ModelledFigure.Pose] = [ModelledFigure.Pose.WALKING, ModelledFigure.Pose.HOLDING,
		ModelledFigure.Pose.CREEPING, ModelledFigure.Pose.RANTING]


## One man: the word his files carry, his poses that are gaits and those that are not, and those that are
## drawn mirrored going west. A gait is a run or, for the poses of `WALKS`, a walk, which has more pictures.
class Man:
	var word: String
	var figure: ModelledFigure
	var gaits: Array[ModelledFigure.Pose]
	var still: Array[ModelledFigure.Pose]
	var mirrored: Array[ModelledFigure.Pose]
	## The ground one walk of his covers, in px, and whether mirrored he goes on in the same picture.
	var ground_a_walk := ModelledFigure.WALK_CYCLE
	var goes_on_as_he_turns := false

	func _init(named: String, drawn: ModelledFigure, steps: Array[ModelledFigure.Pose],
			stands: Array[ModelledFigure.Pose], both_sides: Array[ModelledFigure.Pose]) -> void:
		word = named
		figure = drawn
		gaits = steps
		still = stands
		mirrored = both_sides

	## The same man, whose walk covers `ground` px and who does something of his own with his arms over it.
	func with_arms_of_his_own(ground: float) -> Man:
		ground_a_walk = ground
		goes_on_as_he_turns = true
		return self

	## How many walks one round of the pictures of `pose` is.
	func walks_a_round(pose: ModelledFigure.Pose) -> int:
		return ModelledFigure.RANT_WALKS if pose == ModelledFigure.Pose.RANTING else 1

	func poses() -> Array[ModelledFigure.Pose]:
		return still + gaits

	func walks() -> Array[ModelledFigure.Pose]:
		return gaits.filter(func(pose: ModelledFigure.Pose) -> bool: return pose in WALKS)

	## How many pictures `pose` has, facing one way.
	func pictures_of(pose: ModelledFigure.Pose) -> int:
		if pose in WALKS:
			return ModelledFigure.WALK_PICTURES * walks_a_round(pose)
		return ModelledFigure.RUN_PICTURES if pose in gaits else 1

	## How many shadows it has.
	func shadows_of(pose: ModelledFigure.Pose) -> int:
		return ModelledFigure.WALK_SHADOWS * walks_a_round(pose) if pose in WALKS else pictures_of(pose)


func _men() -> Array[Man]:
	var stands: Array[ModelledFigure.Pose] = [ModelledFigure.Pose.STANDING, ModelledFigure.Pose.ALERT,
			ModelledFigure.Pose.LUNGING]
	var guards_gaits: Array[ModelledFigure.Pose] = [ModelledFigure.Pose.WALKING, ModelledFigure.Pose.JOGGING,
			ModelledFigure.Pose.RUNNING, ModelledFigure.Pose.HOLDING]
	return [
		Man.new("policeman", ModelledFigure.policeman(), [ModelledFigure.Pose.WALKING,
				ModelledFigure.Pose.JOGGING, ModelledFigure.Pose.RUNNING, ModelledFigure.Pose.HOLDING], stands, []),
		Man.new("robber", ModelledFigure.robber(), [ModelledFigure.Pose.CREEPING,
				ModelledFigure.Pose.WALKING, ModelledFigure.Pose.RUNNING, ModelledFigure.Pose.FLEEING], stands,
				[ModelledFigure.Pose.STANDING, ModelledFigure.Pose.ALERT, ModelledFigure.Pose.LUNGING,
				ModelledFigure.Pose.CREEPING, ModelledFigure.Pose.WALKING, ModelledFigure.Pose.RUNNING]),
		Man.new("guard", ModelledFigure.guard(), guards_gaits, stands, stands + guards_gaits),
		Man.new("shouter", ModelledFigure.shouter(), [ModelledFigure.Pose.WALKING, ModelledFigure.Pose.RANTING], [],
				[ModelledFigure.Pose.WALKING, ModelledFigure.Pose.RANTING]).with_arms_of_his_own(ModelledFigure.SHUFFLE_CYCLE),
	]

func run(t: TestRunner) -> void:
	for man in _men():
		_test_every_picture_of_him_is_baked(t, man)
		_test_every_way_he_faces_is_his_own_or_the_east_mirrored(t, man)
		_test_a_mirrored_gait_takes_the_step_of_the_way_it_goes(t, man)
		_test_a_gait_goes_by_the_ground_covered(t, man)
		_test_a_still_pose_is_one_picture_whatever_ground_he_covered(t, man)
		_test_standing_he_moves_and_mirrored_his_left_is_the_pictures_right(t, man)
		_test_he_passes_twice_a_cycle(t, man)
		_test_walking_he_is_drawn_where_the_picture_belongs(t, man)
		_test_his_shadow_is_of_the_step_drawn_and_falls_south_west(t, man)
	_test_a_gait_has_as_many_pictures_as_it_is_handed(t)
	_test_every_picture_of_the_dogs_and_the_man_who_walks_one_is_baked(t)
	_test_their_feet_stay_put_as_the_camera_sees_the_ground(t)
	_test_a_running_dogs_paws_stay_put_and_it_flies_the_rest(t)
	_test_their_legs_go_on_as_they_turn(t)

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
	var his := BakedRegions.on(ModelledFigure.ATLAS_GROUP).filter(func(name: StringName) -> bool:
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
			var eastern := ModelledPictures.of(man.figure, pose, MIRROR_OF[sector])
			if his.size() != (eastern.size() if pose == ModelledFigure.Pose.STANDING else man.pictures_of(pose)):
				strangers.append("%d pictures %s" % [his.size(), GroundShadow.WAYS[sector]])
			for picture: String in his:
				if not eastern.has(picture):
					strangers.append(picture)
		t.check(strangers.is_empty(), "%s: each western way shows its eastern one's pictures (%s)"
				% [name, strangers])

## **A mirrored man's left leg is the right one of his picture**, so going west he is in the picture that going
## east he is in half a cycle later, whatever ground he has covered. The old man who shouts does something
## of his own with his arms over his walks, and goes on in the same picture.
func _test_a_mirrored_gait_takes_the_step_of_the_way_it_goes(t: TestRunner, man: Man) -> void:
	for pose in man.gaits:
		if pose not in man.mirrored:
			continue
		var off := 0
		for sector: int in MIRROR_OF:
			var pictures := man.pictures_of(pose)
			var on := 0 if man.goes_on_as_he_turns else pictures >> 1
			for ground in GROUND:
				var drawn := _step_of(man.figure.picture(pose, sector, ground))
				var east := _step_of(man.figure.picture(pose, MIRROR_OF[sector], ground))
				off += 1 if posmod(drawn - east, pictures) != on else 0
		t.check(off == 0, "%s '%s' is the step of the way he goes where it is mirrored (%d are not)"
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
			var frames := man.pictures_of(pose)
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
			{walking: ModelledFigure.Gait.new(32, 16, 64.0, true), running: ModelledFigure.Gait.new(8, 8, 64.0, false)}, both)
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

## The dog walker, his dog, the loose one and the one that comes at her, and the poses each has.
func _dogs_and_their_man() -> Dictionary[ModelledFigure, Array]:
	return {
		ModelledFigure.dog_walker(): ["dog-walker", ModelledFigure.Pose.WALKING],
		ModelledFigure.walked_dog(): ["walked-dog", ModelledFigure.Pose.WALKING, ModelledFigure.Pose.WALKING_BARKING],
		ModelledFigure.loose_dog(): ["loose-dog", ModelledFigure.Pose.RUNNING, ModelledFigure.Pose.RUNNING_BARKING],
		ModelledFigure.charging_dog(): ["charging-dog", ModelledFigure.Pose.SITTING, ModelledFigure.Pose.RISING,
				ModelledFigure.Pose.ALERT, ModelledFigure.Pose.ALERT_BARKING, ModelledFigure.Pose.RUNNING,
				ModelledFigure.Pose.JOGGING],
	}

## Every picture they are shown in is on the page and inside the box they are put down by, and the page holds none of
## theirs that is never shown. What is done on the spot goes by seconds, asked a hundredth at a time.
func _test_every_picture_of_the_dogs_and_the_man_who_walks_one_is_baked(t: TestRunner) -> void:
	var table := AtlasTable.baked()
	var theirs := _dogs_and_their_man()
	for figure: ModelledFigure in theirs:
		var word: String = theirs[figure][0]
		var shown := {}
		var missing := {}
		var outside := {}
		for pose: ModelledFigure.Pose in theirs[figure].slice(1):
			for sector in 8:
				for step in 1500:
					var ground := step * (0.01 if not figure.steps_between_ticks(pose) and step < 400 else 0.1)
					var name := figure.picture(pose, sector, ground)
					if shown.has(name + str(sector)):
						continue
					shown[name + str(sector)] = name
					if not table.has_region(StringName(name)):
						missing[name] = true
					elif not figure.box().grow(0.01).encloses(figure.filled(pose, sector, ground)):
						outside[name] = true
		var names := {}
		for name: String in shown.values():
			names[name] = true
		# What stands for a dog on a badge and in a thought.
		names["illustrated/%s/badge" % word] = true
		var page := ModelledFigure.DOGS_ATLAS_GROUP if word.ends_with("-dog") else ModelledFigure.ATLAS_GROUP
		var held := BakedRegions.on(page).filter(func(name: StringName) -> bool:
				return String(name).begins_with("illustrated/%s/" % word))
		var unused := held.filter(func(name: StringName) -> bool: return not names.has(String(name)))
		t.check(names.size() > 100 and missing.is_empty(), "every picture of the %s is baked (%s are not)" % [word, missing.keys()])
		t.check(unused.is_empty(), "and none is held that is never shown (%s)" % [unused])
		t.check(outside.is_empty(), "and none reaches out of the box it is put down by (%s)" % [outside.keys()])

## **Whichever way they walk, a foot stays where it was put down as the camera shows the ground**: while one picture shows
## they are drawn on one place, and a cycle covers as much less of the map up and down the screen as the camera shortens it.
func _test_their_feet_stay_put_as_the_camera_sees_the_ground(t: TestRunner) -> void:
	for figure: ModelledFigure in [ModelledFigure.dog_walker(), ModelledFigure.walked_dog()]:
		var walking := ModelledFigure.Pose.WALKING
		for sector in 8:
			var way := EightDirection.way(sector)
			var stands: Dictionary[String, Vector2] = {}
			var slid := 0.0
			for step in 140:
				var ground := step * 0.05
				var name := figure.picture(walking, sector, ground)
				var at := way * ground + figure.off_his_ground(walking, sector, ground)
				if stands.has(name):
					slid = maxf(slid, stands[name].distance_to(at))
				else:
					stands[name] = at
			t.check(slid < 0.01, "going %s nobody slides while one picture shows (%.2f px)" % [GroundShadow.WAYS[sector], slid])
		t.check(is_equal_approx(figure.ground_a_cycle(walking, 2), figure.ground_a_cycle(walking, 0) * sin(deg_to_rad(40.0))),
				"and going down the screen a cycle is as short as the camera shows it")

## **A dog that runs farther in a bound than its legs reach covers the rest in the air**: while a paw is down its pictures go
## by with the ground its legs cover, so that no paw slides, and still a bound is the whole of the cycle, in order.
func _test_a_running_dogs_paws_stay_put_and_it_flies_the_rest(t: TestRunner) -> void:
	var running := ModelledFigure.Pose.RUNNING
	var legs: Dictionary[ModelledFigure, float] = {
		ModelledFigure.loose_dog(): ModelledFigure.LOOSE_DOGS_LEGS,
		ModelledFigure.charging_dog(): ModelledFigure.CHARGING_DOGS_LEGS,
	}
	for dog in legs:
		t.check(dog.steps_between_ticks(running), "more than one picture of a bound goes by in a tick, so it is drawn between them")
		for sector: int in [0, 1, 2]:
			var cycle := dog.ground_a_cycle(running, sector)
			var reach := legs[dog] * ModelledFigure.ground_seen(sector)
			var steps := 2000
			var slid := 0.0
			var stood := 0
			var back := 0
			var share := 0.0
			for step in range(1, steps):
				var now := dog.into_a_cycle(running, sector, cycle * step / steps)
				back += 1 if now <= share else 0
				var flies := ModelledFigure.DOG_FLIES.any(func(flight: Vector2) -> bool:
						return now > flight.x and share < flight.y)
				if not flies:
					stood += 1
					slid += absf(cycle / steps - (now - share) * reach)
				share = now
			var name := "%s going %s" % [dog.picture(running, sector, 0.0).get_slice("/", 1), GroundShadow.WAYS[sector]]
			t.check(cycle > reach and stood > steps / 4 and slid < 0.05,
					"the %s: a bound is %.0f px for the %.0f its legs cover, and a paw that is down stays (%.2f px)"
					% [name, cycle, reach, slid])
			t.check(back == 0 and share > 0.99, "the %s: its pictures go by in order, once a bound (%d back, to %.2f)"
					% [name, back, share])

## **Who turns goes on in the step he is in**: at whatever ground he turns, and whichever way, his picture is the same one of
## its gait before and after, and he steps on from it by the ground he covers.
func _test_their_legs_go_on_as_they_turn(t: TestRunner) -> void:
	for figure: ModelledFigure in [ModelledFigure.dog_walker(), ModelledFigure.loose_dog()]:
		var gait := ModelledFigure.Pose.WALKING if figure.steps_between_ticks(ModelledFigure.Pose.WALKING) \
				else ModelledFigure.Pose.RUNNING
		var legs := ModelledFigure.Legs.new()
		var jumped := 0
		var covered := 100.0
		var sector := 0
		for turn in 24:
			var was := legs.ground(covered, sector) / figure.ground_a_cycle(gait, sector)
			sector = posmod(sector + (3 if turn % 2 == 0 else -1), 8)
			var now := legs.ground(covered, sector) / figure.ground_a_cycle(gait, sector)
			jumped += 0 if is_equal_approx(was, now) else 1
			var before := legs.ground(covered, sector)
			covered += 7.3
			jumped += 0 if is_equal_approx(legs.ground(covered, sector) - before, 7.3) else 1
		t.check(jumped == 0, "his legs go on from where they were as he turns (%d jumps)" % jumped)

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

## **Who stands has a small motion** (inbox #2880: "it's a general rule that living entities should have some form of movement
## or animation"), whichever way he faces, and the number a look compares is another one for every other picture and for no
## other reason. Going west in the eastern picture mirrored, the leg and the side his head turns to are the other ones there.
func _test_standing_he_moves_and_mirrored_his_left_is_the_pictures_right(t: TestRunner, man: Man) -> void:
	var standing := ModelledFigure.Pose.STANDING
	if standing not in man.still:
		return
	var other := {"left": "right", "right": "left"}
	var stands := StandingMotion.new()
	var by_step: Array[Dictionary] = [{}, {}, {}, {}, {}, {}, {}, {}]
	var wrong: Array[String] = []
	for n in 4000:
		stands.run_on(0.25)
		for sector in 8:
			var picture := man.figure.picture(standing, sector, 0.0, stands)
			var step := man.figure.standing_step(sector, stands)
			if by_step[sector].get_or_add(step, picture) != picture or step < 0 or step >= ModelledFigure.STANDS_STEP:
				wrong.append("%s is not the picture of step %d" % [picture, step])
			if not man.figure.is_mirrored(standing, sector):
				continue
			var words := man.figure.picture(standing, MIRROR_OF[sector], 0.0, stands).split("_")
			for at in words.size():
				words[at] = other.get(words[at], words[at])
			if "_".join(words) != picture:
				wrong.append("%s is not the mirror of %s" % [picture, "_".join(words)])
	for sector in 8:
		var pictures := by_step[sector].values()
		var different := {}
		for picture: String in pictures:
			different[picture] = true
		if different.size() != pictures.size() or different.size() < 2:
			wrong.append("facing %s, %d steps have %d pictures" % [GroundShadow.WAYS[sector], pictures.size(), different.size()])
	t.check(wrong.is_empty(), "the %s moves while he stands, a picture a step (%s)" % [man.word, wrong.slice(0, 3)])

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
			var shadows := man.shadows_of(pose)
			for part in shadows:
				var ground := part * GROUND / float(shadows)
				shadow.begin_cast()
				figure.cast_on(shadow, pose, sector, ground)
				shadow.end_cast()
				var cast := shadow.picture()
				var wanted := "%s_%s_%s" % [man.word, ModelledFigure.WORDS[pose], GroundShadow.WAYS[sector]]
				if pose in man.gaits:
					var step := _step_of(figure.picture(pose, sector, ground))
					var pictures := man.pictures_of(pose)
					if figure.is_mirrored(pose, sector) and not man.goes_on_as_he_turns:
						step -= pictures >> 1
					# A walk has a shadow for every other picture: the step's own, or that of the one beside it.
					var a_shadow := floori(float(pictures) / shadows)
					var apart := wrapi(step - _step_of(cast) * a_shadow, -(pictures >> 1), pictures >> 1)
					wanted += "_%d" % _step_of(cast) if absi(apart) < a_shadow else " of step %d" % step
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

## **While one picture of a walk shows, he is drawn on one place of the ground**, and in the next one picture's
## ground further on, so that the foot in the pictures stays where it stands. **So is his shadow**, by its own
## pictures, and it is never more than one of those of his from the ground he is drawn on. A run is drawn where he
## is, and so is a pose that is none.
func _test_walking_he_is_drawn_where_the_picture_belongs(t: TestRunner, man: Man) -> void:
	var figure := man.figure
	var shadow := RecordingGroundShadow.new(AtlasLibrary.new())
	shadow.begin_cast()
	figure.cast_on(shadow, man.poses()[0], 0, 0.0)
	shadow.end_cast()
	var under_him := shadow.picture_box().position
	var a_picture := man.ground_a_walk / ModelledFigure.WALK_PICTURES
	var a_shadow := man.ground_a_walk / ModelledFigure.WALK_SHADOWS
	for pose in man.poses():
		var walks := pose in man.walks()
		var name := "%s '%s'" % [man.word, ModelledFigure.WORDS[pose]]
		t.check(figure.steps_between_ticks(pose) == walks, "%s is%s drawn between ticks"
				% [name, "" if walks else " not"])
		var astray := 0.0
		var furthest := 0.0
		var shadow_astray := 0.0
		for sector: int in [0, 3, 6]:
			var way := EightDirection.way(sector)
			for tenth in GROUND * 10:
				var ground := tenth * 0.1
				var off := figure.off_his_ground(pose, sector, ground)
				shadow.begin_cast()
				figure.cast_on(shadow, pose, sector, ground)
				shadow.end_cast()
				var shadow_off := shadow.picture_box().position - under_him
				furthest = maxf(furthest, off.length())
				if not walks:
					shadow_astray = maxf(shadow_astray, shadow_off.length())
					continue
				var drawn := way * ground + off
				var gone := roundf(drawn.dot(way) / a_picture)
				astray = maxf(astray, drawn.distance_to(way * gone * a_picture))
				var step := _step_of(figure.picture(pose, sector, ground))
				if figure.is_mirrored(pose, sector) and not man.goes_on_as_he_turns:
					step -= ModelledFigure.WALK_PICTURES >> 1
				astray = maxf(astray, 0.0 if posmod(int(gone) - step, man.pictures_of(pose)) == 0 else INF)
				drawn = way * ground + shadow_off
				gone = roundf(drawn.dot(way) / a_shadow)
				shadow_astray = maxf(shadow_astray, drawn.distance_to(way * gone * a_shadow))
				shadow_astray = maxf(shadow_astray, 0.0 if posmod(int(gone) - _step_of(shadow.picture()),
						man.shadows_of(pose)) == 0 else INF)
		t.check(astray < 0.01 and shadow_astray < 0.01,
				"%s: he and his shadow are on their pictures' own place (%.3f and %.3f px off it)"
				% [name, astray, shadow_astray])
		t.check(furthest <= 0.5 * a_picture + 0.001 and (furthest > 0.25 * a_picture) == walks,
				"%s: which is %s (%.2f px)" % [name, "up to half a picture from where he is" if walks
				else "where he is", furthest])
	shadow.free()

## Which of a gait's pictures `picture` is, the number its name ends in.
static func _step_of(picture: String) -> int:
	return picture.get_slice("_", picture.get_slice_count("_") - 1).to_int()
