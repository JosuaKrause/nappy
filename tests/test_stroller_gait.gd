extends RefCounted
## The distance-driven contact/passing gait she walks with the baby in her arms. Pushing the stroller
## is `tests/test_pushing_figure.gd`'s.

## The library her pages are acquired on, handed to every rig through `Stroller.use_atlas()`.
var _library := AtlasLibrary.new()

func run(t: TestRunner) -> void:
	var rig := _rig(t)
	var samples := await _walk(t, rig, 80)
	_test_the_cycle_visits_contact_passing_contact_passing(t, samples)
	_test_every_frame_lasts_a_quarter_of_the_cycles_ground(t, samples)
	_test_idle_holds_the_passing_pose_from_every_phase(t, samples)
	rig.free()
	_test_each_view_has_three_distinct_poses(t)
	_test_every_view_draws_its_own_set(t)

## A rig in the tree, handed the suite's library (`use_atlas()`) so her own `_enter_tree()` acquires
## her page on it, and her own `_physics_process()` runs.
func _rig(t: TestRunner) -> Stroller:
	var rig := Stroller.new()
	rig.use_atlas(_library)
	rig.use_carrying_rig()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	rig.add_child(camera)
	t.add_child(rig)
	return rig

## One sample per real physics frame of her walking east with the move key held: the frame of her gait
## walking and standing, the picture of each, and how far the tick carried her.
func _walk(t: TestRunner, rig: Stroller, frames: int) -> Array[Dictionary]:
	var samples: Array[Dictionary] = []
	Input.action_press("move_right")
	for _i in frames:
		var before := rig.global_position
		await t.get_tree().physics_frame
		samples.append({
			"frame": rig.gait_frame(1.0),
			"idle": rig.gait_frame(0.0),
			"idle_source": rig.pose(0.0).parent_source,
			"moved": rig.global_position.distance_to(before),
		})
	Input.action_release("move_right")
	return samples

func _test_the_cycle_visits_contact_passing_contact_passing(t: TestRunner, samples: Array[Dictionary]) -> void:
	var frames: Array[int] = []
	for sample in samples:
		var frame: int = sample.frame
		if frames.is_empty() or frames[-1] != frame:
			frames.append(frame)
	t.check(frames.size() >= 8 and frames.slice(0, 8) == [0, 1, 2, 1, 0, 1, 2, 1],
			"two cycles are A, C, B, C, A, C, B, C (%s)" % [frames])

## A frame lasts a quarter of the ground one cycle covers, whatever her speed, to within the ground
## the tick that changes it covers.
func _test_every_frame_lasts_a_quarter_of_the_cycles_ground(t: TestRunner, samples: Array[Dictionary]) -> void:
	var quarter := TAU / 4.0 / Stroller.GAIT_RATE
	var ground := 0.0
	var changed_at := 0.0
	var changes := 0
	var even := true
	for i in range(1, samples.size()):
		var moved: float = samples[i].moved
		ground += moved
		if int(samples[i].frame) == int(samples[i - 1].frame):
			continue
		changes += 1
		# The first change is measured from the sample before the first, which the walk began on.
		even = even and (changes == 1 or absf(ground - changed_at - quarter) <= moved * 1.01)
		changed_at = ground
	t.check(even and changes >= 8, "every frame lasts %.1fpx of ground (%d changes)" % [quarter, changes])

func _test_idle_holds_the_passing_pose_from_every_phase(t: TestRunner, samples: Array[Dictionary]) -> void:
	var walked := {}
	var held := true
	for sample in samples:
		walked[sample.frame] = true
		held = held and int(sample.idle) == 1 \
				and String(sample.idle_source) == Stroller.MOTHER_CARRYING_SIDE[1]
	t.check(walked.size() == 3, "the walk visits all three poses")
	t.check(held, "standing settles on C from every one of them")

func _pose_families() -> Array[Array]:
	return [
		Stroller.MOTHER_CARRYING_SIDE,
		Stroller.MOTHER_CARRYING_FRONT_DIAGONAL,
		Stroller.MOTHER_CARRYING_FRONT,
		Stroller.MOTHER_CARRYING_BACK_DIAGONAL,
		Stroller.MOTHER_CARRYING_BACK,
	]

func _test_each_view_has_three_distinct_poses(t: TestRunner) -> void:
	for family in _pose_families():
		t.check(family.size() == 3, "each carrying view exposes A, C, and B")
		t.check(family[0] != family[1] and family[1] != family[2] and family[0] != family[2],
				"each carrying view has three pictures")

## The set each of the eight facings draws, an index of `_pose_families()`: the west ones share their
## partner's, mirrored.
const SET_BY_DIRECTION: Array[int] = [0, 1, 2, 1, 0, 3, 4, 3]

func _test_every_view_draws_its_own_set(t: TestRunner) -> void:
	var rig := _rig(t)
	for direction in range(8):
		rig.reset_at(Vector2.ZERO, Vector2.from_angle(direction * PI / 4.0))
		var pose := rig.pose(1.0)
		var expected: String = _pose_families()[SET_BY_DIRECTION[direction]][0]
		t.check(pose.view == direction and pose.parent_source == expected
				and pose.parent_texture() != null,
				"facing %d draws %s (%s)" % [direction * 45, expected, pose.parent_source])
		t.check(pose.mirrored == EightDirection.is_mirrored(direction),
				"and only the west facings are mirrored (%d)" % [direction * 45])
	rig.free()
