extends RefCounted
## Evidence probe for leafy-magpie, nobody of the crowd is driven through at a crossing: the real game booted on a day, her
## stood on the sidewalk at a corner, and the day's own cars and people round her, the same corner and the same seconds on
## every revision this file runs on, so that one clip can be laid beside another. Not a suite: it draws.
##
## `SHOTS` is the folder the pictures go to, every third frame of `SECONDS` (10) seconds, `AFTER` (12) seconds after she came
## there, in a folder a junction. `AT` names the junctions (`8,5;6,4`), one of the main road's if it is not given.
##
##     AT=8,5 SHOTS=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/leafy_magpie_ten_seconds.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const SEED := 4242
const DAY := 2

func run(t: TestRunner) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var booted: Boot.Booted = await seat.boot(t, "user://leafy_magpie_ten_seconds.json",
			["--seed", str(SEED), "--day", str(DAY), "--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	var map := Boot.city(booted.main).map()
	var her := Boot.player(booted.main)
	var up := map.lattice().up()
	var across := map.lattice().across()
	var said := OS.get_environment("AT")
	for one in (said if said != "" else "%d,2" % map.main_road_corridor()).split(";"):
		var at := Vector2i(one.get_slice(",", 0).to_int(), one.get_slice(",", 1).to_int())
		her.reset_at(Vector2(up.start_px(at.x) + up.px_of(up.road_start()) - 40.0, across.start_px(at.y) + across.px_of(across.road_end()) + 36.0),
				Vector2.RIGHT)
		# Nothing moves her, whatever the display's keys or pointer say.
		her.set_physics_process(false)
		await _pass(t, 90 + 60 * _number("AFTER", 12))
		print("SHOT at ", at, " of a city whose main road is ", map.main_road_corridor())
		var folder := "%s/%s" % [OS.get_environment("SHOTS"), one]
		DirAccess.make_dir_recursive_absolute(folder)
		for tick in 60 * _number("SECONDS", 10):
			await t.get_tree().physics_frame
			if tick % 3 != 0:
				continue
			await RenderingServer.frame_post_draw
			t.get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [folder, floori(tick / 3.0)], 0.95)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame

func _number(named: String, otherwise: int) -> int:
	return OS.get_environment(named).to_int() if OS.has_environment(named) else otherwise
