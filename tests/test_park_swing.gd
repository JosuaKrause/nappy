extends RefCounted
## `ParkSwing`: the pictures of who swings, who pushes and the seat, and how long each is held. Its table is compared with what
## the render wrote beside the pictures (`tests/park_people_places.gd`), and its pictures are asked for by the look that lays them
## (`ParkPersonLook`), on a bare canvas. When each comes is `tests/test_park_person_clock.gd`'s.

const Places := preload("res://tests/park_people_places.gd")
const RecordingAtlas := preload("res://tests/recording_atlas.gd")

func run(t: TestRunner) -> void:
	_test_the_places_are_the_ones_the_render_wrote(t)
	_test_a_swing_there_and_back_shows_every_picture_once(t)
	_test_the_empty_seat_swings_out(t)
	await _test_every_picture_is_baked_and_shown(t)

func _poses(rounds: Array[ParkPersonClock.Held]) -> Array[StringName]:
	var found: Array[StringName] = []
	for held in rounds:
		found.append(held.pose())
	return found

func _seconds(rounds: Array[ParkPersonClock.Held]) -> float:
	var passed := 0.0
	for held in rounds:
		passed += held.seconds()
	return passed

## **Everything is laid on its ground and every head on its shoulders**: the points are the ones the render wrote.
func _test_the_places_are_the_ones_the_render_wrote(t: TestRunner) -> void:
	var table := {
		["pictures", "seat"]: ParkSwing.SEAT_GROUND, ["pictures", "swings"]: ParkSwing.CHILD_GROUND,
		["pictures", "pushes"]: ParkSwing.PUSHER_GROUND, ["shadows", "swings"]: ParkSwing.CHILD_SHADOW_GROUND,
		["shadows", "pushes"]: ParkSwing.PUSHER_SHADOW_GROUND, ["pictures", "taken"]: ParkThings.ground(ParkThings.picture(ParkThing.SWINGS)),
		["shadows", "taken"]: ParkThings.shadow_ground(ParkThings.shadow(ParkThing.SWINGS)),
	}
	for of: Array in table:
		var among: String = of[0]
		var group: String = of[1]
		var written := Places.ground_point(among, group, Places.AT_THE_SWINGS)
		t.check(table[of] == written, "the ground point of %s among the %s (%s, written %s)" % [group, among, table[of], written])
	var heads := Places.heads(Places.AT_THE_SWINGS)
	var unlike := heads.keys().filter(func(pose: String) -> bool: return ParkSwing.head_at(StringName(pose)) != heads[pose])
	t.check(not heads.is_empty() and unlike.is_empty(), "every head is on its shoulders (not in %s)" % [unlike])

## One round shows each of its pictures in turn, and the one who pushes takes the same time over theirs, whatever the pace.
func _test_a_swing_there_and_back_shows_every_picture_once(t: TestRunner) -> void:
	for pace: float in [ParkSwing.PACE.x, ParkSwing.PACE.y]:
		var swings := ParkSwing.swinging(pace)
		var shown := {}
		for pose in _poses(swings):
			shown[pose] = true
		t.check(shown.size() == swings.size() and swings.size() == ParkSwing.PICTURES, "each picture comes once in a round")
		t.check(is_equal_approx(_seconds(swings), _seconds(ParkSwing.pushing(pace))), "and who pushes takes as long over a round")

## How far the seat of `pose` hangs from where it rests, in pictures.
func _off(pose: StringName) -> int:
	return absi(int(String(ParkSwing.seat(pose)).get_slice("_", 1)) - ParkSwing.PICTURES / 4)

## **The empty seat goes on from where its child left it, never jumps, goes less and less far and hangs still within seconds**,
## wherever in the swing it was left.
func _test_the_empty_seat_swings_out(t: TestRunner) -> void:
	var wrong: Array[String] = []
	var longest := 0.0
	for number in ParkSwing.PICTURES:
		var left := StringName("swings_%d" % number)
		var out := ParkSwing.swinging_out(left)
		var poses := _poses(out)
		if ParkSwing.seat(poses[0]) != ParkSwing.seat(left):
			wrong.append("%s begins at %s" % [left, poses[0]])
		for at in range(1, poses.size()):
			var from := int(String(poses[at - 1]).get_slice("_", 1))
			var to := int(String(poses[at]).get_slice("_", 1))
			if absi(to - from) > 2:
				wrong.append("%s jumps from %d to %d" % [left, from, to])
		var half := poses.size() / 2
		var early := poses.slice(0, half).map(_off)
		var late := poses.slice(half).map(_off)
		if late.max() >= early.max():
			wrong.append("%s does not die down (%s, then %s)" % [left, early.max(), late.max()])
		if _off(poses[-1]) != 0 or out[-1].seconds() != INF:
			wrong.append("%s ends at %s" % [left, poses[-1]])
		longest = maxf(longest, _seconds(out.slice(0, -1)))
	t.check(wrong.is_empty(), "the seat swings out from wherever it is left (not %s)" % [wrong.slice(0, 6)])
	t.check(longest < 10.0, "and hangs still within %.1fs" % longest)

## **Every picture asked for is baked, and none is installed that is never asked for**: both children on the swing and behind it
## at every moment, the seat once it is left, and the swings while somebody has the seat, each with its shadow.
func _test_every_picture_is_baked_and_shown(t: TestRunner) -> void:
	var atlas := RecordingAtlas.new()
	atlas.acquire(ParkFigure.CROWD_ATLAS)
	var canvas := Node2D.new()
	var drawer := SceneryDrawer.new()
	var shadow := GroundShadow.under(canvas, atlas)
	var left: Array[StringName] = []
	for number in ParkSwing.PICTURES / 2 + 1:
		left.append_array(_poses(ParkSwing.swinging_out(StringName("swings_%d" % number))))
	var kinds := {ParkPeople.Pose.CHILD_SWINGING: _poses(ParkSwing.swinging(1.0)), ParkPeople.Pose.CHILD_PUSHING: _poses(ParkSwing.pushing(1.0))}
	var draw_all := func() -> void:
		for who in ParkPersonLook.CHILDREN:
			for kind: ParkPeople.Pose in kinds:
				var look := ParkPersonLook.new(kind, who, ParkPersonLook.SOUTH)
				var poses: Array[StringName] = kinds[kind]
				for pose in poses:
					look.draw_on(canvas, drawer, atlas.region, StoppedAt.new(kind, pose), Color.WHITE)
				for pose in left:
					look.draw_what_stays(canvas, drawer, atlas.region, pose)
	canvas.draw.connect(draw_all)
	t.add_child(canvas)
	await t.get_tree().process_frame
	# Each shadow on a frame of its own, since a shadow draws only the last it was given.
	for kind: ParkPeople.Pose in kinds:
		var look := ParkPersonLook.new(kind, ParkPersonLook.CHILDREN[0], ParkPersonLook.SOUTH)
		var poses: Array[StringName] = kinds[kind]
		for pose in poses:
			look.cast_on(shadow, pose)
			await t.get_tree().process_frame
	var swung := ParkPersonLook.new(ParkPeople.Pose.CHILD_SWINGING, ParkPersonLook.CHILDREN[0], ParkPersonLook.SOUTH)
	var cast := {}
	for pose in left:
		if not cast.has(pose):
			cast[pose] = true
			swung.cast_what_stays(shadow, pose)
			await t.get_tree().process_frame
	var asked := {ParkSwing.taken(): true, ParkSwing.taken_shadow(): true}
	for name in atlas.pictures_asked():
		asked[name] = true
	var table := AtlasTable.baked()
	var missing := asked.keys().filter(func(name: StringName) -> bool: return not table.has_region(name))
	var never_shown := Places.every_picture(Places.AT_THE_SWINGS).filter(func(name: StringName) -> bool: return not asked.has(name))
	t.check(asked.size() > 100 and missing.is_empty(), "every picture asked for is baked (%d, not %s)" % [asked.size(), missing])
	t.check(never_shown.is_empty(), "and every one installed is shown (not %s)" % [never_shown])
	canvas.free()
	atlas.release(ParkFigure.CROWD_ATLAS)

## A clock that stands at one pose.
class StoppedAt extends ParkPersonClock:
	var _at: StringName

	func _init(kind: ParkPeople.Pose, in_pose: StringName) -> void:
		super(kind, 0)
		_at = in_pose

	## Overrides ParkPersonClock.pose.
	func pose() -> StringName:
		return _at
