class_name ShotClipProbe
extends RefCounted
## Plays one city's opening shot to its end and prints the drawn frames it runs between, for a clip cut from the
## engine's movie of the run. Not a suite. `CLIP_SEED` is the city, `CLIP_AFTER` the ticks played after she has
## stepped out:
##
##     CLIP_SEED=7 godot --path . --resolution 1280x720 --write-movie <folder>/f.png --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/woolly_lynx_shot_clip.gd

const Boot := preload("res://tests/booted_main.gd")
const Seat := preload("res://tests/seat.gd")

func run(t: TestRunner) -> void:
	var seat := Seat.new(t)
	var booted: Boot.Booted = await seat.boot(t, "user://shot_clip.json", ["--seed", OS.get_environment("CLIP_SEED"),
			"--player-view", "--no-focus-pause"])
	await Boot.press_title_button(t, booted.main)
	await Boot.wait_for_the_opening_shot(booted.main)
	print("CLIP begins %d" % Engine.get_frames_drawn())
	var shot := booted.main.find_children("*", "OpeningShot", false, false)[0] as OpeningShot
	while is_instance_valid(shot) and shot.is_running():
		await t.get_tree().physics_frame
	print("CLIP she steps out %d" % Engine.get_frames_drawn())
	for _tick in int(OS.get_environment("CLIP_AFTER")):
		await t.get_tree().physics_frame
	print("CLIP ends %d" % Engine.get_frames_drawn())
	booted.free_all()
	seat.end()
