extends RefCounted
## `--start-escape` and the escape's brief: a capture rig has the section's brief pressed for it, so
## a `--walk` is not held behind a brief nobody answers and then walks (the brief's pause makes the
## touch controls let go of every direction, which the rig holds again); a person's plain
## `--start-escape` keeps its brief; `--route`'s own walker still starts the day. Driven through the
## real `main.tscn` (`tests/booted_main.gd`), booted as each flag set is, because the wiring in
## `main.gd` is what is tested.

const Boot := preload("res://tests/booted_main.gd")
const UI := preload("res://tests/ui_screens.gd")
const _SCRATCH_SAVE := "user://test_escape_rig_brief_scratch.json"
## A rig that never reaches its capture, so a headless boot does not quit.
const _RIG := ["--screenshot", "scratch_unused.png", "--after", "600"]

func run(t: TestRunner) -> void:
	await _test_a_rig_is_past_the_brief_and_walks(t)
	await _test_a_plain_escape_keeps_its_brief(t)
	await _test_a_route_walker_starts_the_day(t)

func _test_a_rig_is_past_the_brief_and_walks(t: TestRunner) -> void:
	var booted: Boot.Booted = await Boot.boot(t, _SCRATCH_SAVE,
			Boot.config(["--start-escape"] + _RIG + ["--walk", "west"]))
	var her := Boot.player(booted.main)
	var start := her.global_position
	for i in 90:
		await UI.frames(t)
	var screen := Boot.summary(booted.main)
	t.check(screen != null and not screen.is_showing(),
			"the escape's brief has been pressed for the rig, not left standing")
	t.check(not booted.main.get_tree().paused, "so the tree is running behind it")
	t.check(Boot.interior(booted.main) != null, "in the building")
	t.check(Boot.day(booted.main).seconds_left() < Boot.day(booted.main).seconds_total(),
			"the section's clock is running")
	t.check(her.global_position.x < start.x - 20.0,
			"and the walk happens: she is %.0f px west of where she began" % (start.x - her.global_position.x))
	Input.action_release("move_left")
	booted.free_all()

func _test_a_plain_escape_keeps_its_brief(t: TestRunner) -> void:
	var booted: Boot.Booted = await Boot.boot(t, _SCRATCH_SAVE, Boot.config(["--start-escape"]))
	for i in 20:
		await UI.frames(t)
	var screen := Boot.summary(booted.main)
	t.check(screen != null and screen.is_showing(), "a person's escape stands behind its brief")
	t.check(booted.main.get_tree().paused, "with the tree paused over it")
	booted.free_all()

func _test_a_route_walker_starts_the_day(t: TestRunner) -> void:
	var booted: Boot.Booted = await Boot.boot(t, _SCRATCH_SAVE,
			Boot.config(["--start-escape", "--route", "tunnel"]))
	for i in 20:
		await UI.frames(t)
	var screen := Boot.summary(booted.main)
	t.check(screen != null and not screen.is_showing(), "the route walker has answered the brief")
	t.check(Boot.day(booted.main).is_running(), "and the section is under way")
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down"]:
		Input.action_release(action)
	booted.free_all()
