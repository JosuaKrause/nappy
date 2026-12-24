extends RefCounted
## `ParkPersonLook`: the pictures one of a park's people is drawn with. Drawn onto a bare canvas with a
## stand-in for the clock, so each case says how the person is held; the picture names asked for are read,
## and where they are laid is compared with what the render wrote beside them
## (`tests/park_people_places.gd`). Who sits is asked facing the viewer, the one way whose pictures are of this family: the
## bench, and who sits facing any other way, are `tests/test_park_kit.gd`'s.

const Places := preload("res://tests/park_people_places.gd")
const RecordingAtlas := preload("res://tests/recording_atlas.gd")
const RecordingDrawer := preload("res://tests/recording_scenery_drawer.gd")

## A clock that stands where the case puts it.
class StoppedClock extends ParkPersonClock:
	var _stopped_pose: StringName
	var _stopped_look: StringName
	var _is_up: bool

	func _init(in_pose: StringName, with_look: StringName, up: bool) -> void:
		super(ParkPeople.Pose.STANDING, 0)
		_stopped_pose = in_pose
		_stopped_look = with_look
		_is_up = up

	## Overrides ParkPersonClock.pose.
	func pose() -> StringName:
		return _stopped_pose

	## Overrides ParkPersonClock.breathes_in.
	func breathes_in() -> bool:
		return _is_up

	## Overrides ParkPersonClock.look.
	func look() -> StringName:
		return _stopped_look

func run(t: TestRunner) -> void:
	_test_the_places_are_the_ones_the_render_wrote(t)
	_test_a_head_is_laid_on_its_shoulders_and_a_breath_lifts_it(t)
	_test_a_childs_play_lies_on_the_ground_kept_for_it(t)
	await _test_every_picture_of_them_is_there_and_shown(t)

func _everybody() -> Array[ParkPersonLook]:
	var found: Array[ParkPersonLook] = []
	for who in ParkPersonLook.GROWN_UPS:
		found.append(ParkPersonLook.new(ParkPeople.Pose.SITTING, who, ParkPersonLook.SOUTH))
		for way in ParkPersonLook.WAYS:
			found.append(ParkPersonLook.new(ParkPeople.Pose.STANDING, who, way))
	for who in ParkPersonLook.CHILDREN:
		for way in ParkPersonLook.WAYS:
			for play in ParkPersonClock.PLAYS:
				found.append(ParkPersonLook.new(ParkPeople.Pose.CHILD, who, way, play))
	return found

## Every pose the clock can hold somebody like `look` in.
func _poses(look: ParkPersonLook) -> Array[StringName]:
	var found: Array[StringName] = []
	match look.kind():
		ParkPeople.Pose.SITTING:
			found.append_array([ParkPersonClock.RESTS, ParkPersonClock.LEANS, ParkPersonClock.CROSSES])
			for number: int in [1, 2, 3]:
				found.append(StringName("to_lean_%d" % number))
				found.append(StringName("to_cross_%d" % number))
		ParkPeople.Pose.STANDING:
			found.append_array(ParkPersonClock.ON_A_LEG)
			found.append(ParkPersonClock.ON_BOTH)
		ParkPeople.Pose.CHILD:
			for play in ParkPersonClock.PLAYS:
				for part: Array in ParkPersonClock.STROKES[play]:
					found.append(part[0])
				found.append(ParkPersonClock.RESTS_IN[play])
	return found

## **A head sits on its shoulders**: the point of each picture that is laid on the ground, and the place of
## the head in every pose, are the ones the render wrote.
func _test_the_places_are_the_ones_the_render_wrote(t: TestRunner) -> void:
	var of := {ParkPeople.Pose.SITTING: "sitter", ParkPeople.Pose.STANDING: "stander",
			ParkPeople.Pose.CHILD: "child"}
	var shadow_of := {ParkPeople.Pose.STANDING: "stander", ParkPeople.Pose.CHILD: "child"}
	for kind: ParkPeople.Pose in of:
		_same(t, ParkPersonLook.GROUND[kind], Places.ground_point("pictures", of[kind]),
				"the ground point of a %s" % of[kind])
	for kind: ParkPeople.Pose in shadow_of:
		_same(t, ParkPersonLook.SHADOW_GROUND[kind], Places.ground_point("shadows", shadow_of[kind]),
				"and of the shadow of a %s" % shadow_of[kind])
	_same(t, ParkPersonLook.GROUND_ON_FOOT, Places.ground_point("pictures", "foot"), "of a child on foot")
	_same(t, ParkPersonLook.SHADOW_GROUND_ON_FOOT, Places.ground_point("shadows", "foot"), "and of its shadow")
	_same(t, ParkPersonLook.MIDDLE_OF_A_HEAD, Places.ground_point("pictures", "head"), "the middle of a head")
	var written := Places.heads()
	var unlike: Array[String] = []
	for look in _everybody():
		for pose in _poses(look):
			var named := "%s_%s" % [look.way(), pose]
			var arms := ""
			if look.kind() == ParkPeople.Pose.STANDING:
				arms = "_cup" if look.who() in ParkPersonLook.WITH_A_CUP else "_loose"
			var at: Vector2 = ParkPersonLook.HEAD_AT.get(named, Vector2.INF)
			if at != written.get("%s_%s%s" % [of[look.kind()], named, arms], Vector2.ZERO):
				unlike.append(named)
	for named: String in ParkPersonLook.HEAD_ON_FOOT_AT:
		if ParkPersonLook.HEAD_ON_FOOT_AT[named] != written.get("child_%s" % named, Vector2.INF):
			unlike.append("on foot %s" % named)
	t.check(not written.is_empty() and unlike.is_empty(),
			"every head is where its shoulders are (not in %s)" % [unlike])

## **A head is laid on its shoulders, and a breath lifts it by a pixel**, the hands and legs staying where they
## are: read off what a recording drawer is told to lay, for everybody in every pose.
func _test_a_head_is_laid_on_its_shoulders_and_a_breath_lifts_it(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	atlas.acquire(ParkFigure.CROWD_ATLAS)
	atlas.acquire(ParkThing.PARK_ATLAS)
	var canvas := Node2D.new()
	var group := {ParkPeople.Pose.SITTING: "sitter", ParkPeople.Pose.STANDING: "stander",
			ParkPeople.Pose.CHILD: "child"}
	var heads := Places.heads()
	var middle := Places.ground_point("pictures", "head")
	var off: Array[String] = []
	var laid := 0
	for look in _everybody():
		for pose in _poses(look):
			for up: bool in [false, true]:
				if up and (look.kind() == ParkPeople.Pose.CHILD or ParkPersonClock.is_on_the_way(pose)):
					continue
				var drawer := RecordingDrawer.new()
				look.draw_on(canvas, drawer, atlas.region,
						StoppedClock.new(pose, ParkPersonClock.AHEAD, up), Color.WHITE)
				var told := drawer.draws.slice(-3)
				var coat: Rect2 = told[0].rect
				var trim: Rect2 = told[1].rect
				var head: Rect2 = told[2].rect
				var named := "%s_%s_%s" % [group[look.kind()], look.way(), pose]
				if look.kind() == ParkPeople.Pose.STANDING:
					named += "_cup" if look.who() in ParkPersonLook.WITH_A_CUP else "_loose"
				var ground := coat.position + Places.ground_point("pictures", group[look.kind()])
				var wanted := ground + heads[named] + (Vector2.UP if up else Vector2.ZERO)
				laid += 1
				if trim.position != coat.position or head.position + middle != wanted:
					off.append("%s%s" % [named, " breathing in" if up else ""])
	t.check(laid > 0 and off.is_empty(), "every head is laid on its shoulders, %d of them (not %s)" % [laid, off])
	canvas.free()
	atlas.release(ParkFigure.CROWD_ATLAS)
	atlas.release(ParkThing.PARK_ATLAS)

## **What a child digs lies on the ground kept for it** (`PLAY_GROUND`), which the placing keeps on the sand
## and clear of everybody: every drawn pixel of the pail, the hole and the heaps is inside it.
func _test_a_childs_play_lies_on_the_ground_kept_for_it(t: TestRunner) -> void:
	var outside: Array[String] = []
	var ground_point: Vector2 = ParkPersonLook.GROUND[ParkPeople.Pose.CHILD]
	for way in ParkPersonLook.WAYS:
		var kept: Rect2 = ParkPersonLook.PLAY_GROUND[way]
		for play in ParkPersonClock.PLAYS:
			var picture := Image.load_from_file(ProjectSettings.globalize_path(
					"%s/child_%s_%s_left.png" % [Places.PICTURES, way, play]))
			var drawn := Rect2(picture.get_used_rect())
			drawn.position -= ground_point
			if not drawn.has_area() or not kept.encloses(drawn):
				outside.append("%s %s: %s" % [way, play, drawn])
	t.check(outside.is_empty(), "what a child digs is inside the ground kept for it (not %s)" % [outside])

## **Every picture the game can ask for is baked, and none is baked that it never asks for**: everybody in
## every pose, breath and look, what each leaves behind, and both children on foot every way.
func _test_every_picture_of_them_is_there_and_shown(t: TestRunner) -> void:
	var atlas := RecordingAtlas.new()
	atlas.acquire(ParkFigure.CROWD_ATLAS)
	atlas.acquire(ParkThing.PARK_ATLAS)
	var canvas := Node2D.new()
	var drawer := SceneryDrawer.new()
	var shadow := GroundShadow.under(canvas, atlas)
	var draw_all := func() -> void:
		for look in _everybody():
			look.draw_what_stays(canvas, drawer, atlas.region)
			for pose in _poses(look):
				for up: bool in [false, true]:
					if up and (look.kind() == ParkPeople.Pose.CHILD or ParkPersonClock.is_on_the_way(pose)):
						continue
					for seen: StringName in [ParkPersonClock.AHEAD, ParkPersonClock.EYES_SHUT,
							ParkPersonClock.TURNED[0], ParkPersonClock.TURNED[1]]:
						look.draw_on(canvas, drawer, atlas.region, StoppedClock.new(pose, seen, up), Color.WHITE)
			if look.kind() == ParkPeople.Pose.CHILD:
				for sector in ParkPersonLook.WAY_BY_SECTOR.size():
					for frame in ParkPersonLook.WALK.size():
						look.draw_on_foot(canvas, drawer, atlas.region, sector, frame, Color.WHITE)
	canvas.draw.connect(draw_all)
	t.add_child(canvas)
	await t.get_tree().process_frame
	# Each shadow on a frame of its own, since a shadow draws only the last it was given.
	for look in _everybody():
		look.cast_what_stays(shadow)
		await t.get_tree().process_frame
		if look.who() != ParkPersonLook.CHILDREN[0] and look.kind() == ParkPeople.Pose.CHILD:
			continue
		for pose in _poses(look):
			look.cast_on(shadow, pose)
			await t.get_tree().process_frame
	var child := _everybody()[-1]
	for sector in ParkPersonLook.WAY_BY_SECTOR.size():
		for frame in ParkPersonLook.WALK.size():
			child.cast_on_foot(shadow, sector, frame)
			await t.get_tree().process_frame
	var asked := {}
	for name in atlas.pictures_asked():
		asked[name] = true
	var table := AtlasTable.baked()
	var missing := asked.keys().filter(func(name: StringName) -> bool: return not table.has_region(name))
	var never_shown := Places.every_picture().filter(func(name: StringName) -> bool:
			return not asked.has(name))
	t.check(asked.size() > 100 and missing.is_empty(),
			"every picture asked for is baked (%d, not %s)" % [asked.size(), missing])
	t.check(never_shown.is_empty(), "and every one installed is shown (not %s)" % [never_shown])
	canvas.free()
	atlas.release(ParkFigure.CROWD_ATLAS)
	atlas.release(ParkThing.PARK_ATLAS)

func _same(t: TestRunner, got: Variant, wanted: Variant, what: String) -> void:
	t.check(got == wanted, "%s (%s, wanted %s)" % [what, got, wanted])
