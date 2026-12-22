extends RefCounted
## A reproducible run choice reaches every player view and survives the day's lifecycle: the run
## keeps it, and the rig draws only the family it is handed.

const STROLLER_SCENE: PackedScene = preload("res://scenes/player/stroller.tscn")
## Her speeds over her walking speed that every set of pictures is asked at: standing, walking, running.
const GAITS: Array[float] = [0.0, 1.0, 1.8]

func run(t: TestRunner) -> void:
	_test_seeded_equal_choice_and_lifetime(t)
	_test_each_family_stays_in_its_own_poses(t)
	_test_every_family_source_is_a_baked_region(t)

func _test_seeded_equal_choice_and_lifetime(t: TestRunner) -> void:
	var state := RunState.new()
	var observed: Dictionary = {}
	for seed_value in range(1, 33):
		state.start_run(seed_value)
		var selected: bool = state.header().parent_is_father()
		observed[selected] = true
		state.header().set_day(9)
		state.calendar().begin_day()
		state.calendar().finish_day(GameEnums.DayResult.WON)
		state.calendar().begin_day()
		state.calendar().finish_day(GameEnums.DayResult.LOST_TIMEOUT)
		t.check(state.header().parent_is_father() == selected, "winning, retrying and starting days retain the choice")
		state.start_run(seed_value)
		t.check(state.header().parent_is_father() == selected, "replaying a seed reproduces the presentation")
	t.check(observed.size() == 2, "the seed sweep exercises both families")

## A rig of each family, handed its choice before it enters the tree, the way `main` hands it
## (`Stroller.draw_as_father()`), and no boot, run or city: every pose, state and facing stays in the chosen
## family, and standing aside, continuing, resetting and resolving either state never reroll it.
## **That `main` binds the choice before the first draw, on a day's way in and on the escape's, is
## `tests/test_main.gd`'s** (`_test_main_binds_the_family_before_the_first_draw`).
func _test_each_family_stays_in_its_own_poses(t: TestRunner) -> void:
	for male: bool in [false, true]:
		var rig: Stroller = STROLLER_SCENE.instantiate()
		rig.draw_as_father(male)
		var library := AtlasLibrary.new()
		rig.use_atlas(library)
		t.add_child(rig)
		rig.set_physics_process(false)
		rig.stand_aside()
		rig.step_back_in()
		rig.reset_at(Vector2.ZERO)
		for carrying: bool in [false, true]:
			if carrying:
				rig.use_carrying_rig()
			for direction in range(8):
				rig.reset_at(Vector2.ZERO, Vector2.from_angle(direction * PI / 4.0))
				for gait in GAITS:
					var pose := rig.pose(gait)
					t.check(pose.parent_source.contains("father" if male else "mother")
							and not pose.parent_source.contains("mother" if male else "father"),
							"every gait/state/facing stays in its selected family (%s)" % pose.parent_source)
					t.check(pose.view == direction and pose.parent_texture() != null,
							"the facing settles the view and the family resolves a picture for it")
			t.check(rig.pose(1.0).parent_source.contains("father") == male,
					"standing aside, continuing, resetting and resolving either state never reroll")
		rig.free()

## Every path the rig can draw is a name the bake actually knows — the completeness check
## `assets/atlases/membership.json` wants. **Which page each one is on is
## `tests/test_atlas_loading.gd`'s**, since that is a claim about what a run loads rather than
## about the presentation choice this suite is for; what the pixels of a region owe their caller
## is `tests/test_visuals.gd`'s. The marks over her head are on the UI's page, which
## `tests/test_atlas_loading.gd` checks.
func _test_every_family_source_is_a_baked_region(t: TestRunner) -> void:
	var sources: Array[String] = []
	for views: Array[String] in [
			Stroller.MOTHER_CARRYING_FRONT, Stroller.MOTHER_CARRYING_BACK,
			Stroller.MOTHER_CARRYING_SIDE, Stroller.MOTHER_CARRYING_FRONT_DIAGONAL,
			Stroller.MOTHER_CARRYING_BACK_DIAGONAL,
			Stroller.FATHER_CARRYING_FRONT, Stroller.FATHER_CARRYING_BACK,
			Stroller.FATHER_CARRYING_SIDE, Stroller.FATHER_CARRYING_FRONT_DIAGONAL,
			Stroller.FATHER_CARRYING_BACK_DIAGONAL]:
		sources.append_array(views)
	t.check(not sources.is_empty(), "the family exports at least one source")
	for male: bool in [false, true]:
		for sector in range(8):
			for gait in GAITS:
				var figure := PushingFigure.new(male)
				for _frame in PushingFigure.WALK_PICTURES:
					sources.append(figure.parent_picture(sector, gait, gait > 1.0))
					figure.cover(Vector2.RIGHT * PushingFigure.MOTHERS_WALK_CYCLE / PushingFigure.WALK_PICTURES, false,
							UnshortenedGround.new(1.0))
	for sector in range(8):
		for wheels in RollingWheels.PICTURES:
			sources.append(RollingWheels.picture(PushingFigure.stroller_region(sector), sector,
					wheels * RollingWheels.STEP))
	for path: String in sources:
		var name := StringName(path)
		t.check(AtlasTable.baked().has_region(name), "%s is baked" % path)
