extends RefCounted
## What a tick and a drawn frame cost on `DAY` with her walking along her street, in ms: the middle and the slowest of 1200, to lay
## beside another branch's.
##
##     DAY=13 tools/test.sh probes/curly_walrus_garbage_tick.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")

func run(t: TestRunner) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(4242))
	var booted: Boot.Booted = await seat.boot(t, "user://curly_walrus_tick.json",
			["--seed", "4242", "--day", OS.get_environment("DAY"), "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	var ticks: Array[float] = []
	var frames: Array[float] = []
	for n in 1200:
		if n % 300 == 0:
			Input.action_release("move_left" if n % 600 == 300 else "move_right")
			Input.action_press("move_right" if n % 600 == 300 else "move_left")
		await t.get_tree().process_frame
		ticks.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		frames.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	Input.action_release("move_left")
	Input.action_release("move_right")
	ticks.sort()
	frames.sort()
	print("TICK day %s: tick %.2f middle %.2f slowest, frame %.2f middle %.2f slowest" % [OS.get_environment("DAY"),
			ticks[600], ticks[1199], frames[600], frames[1199]])
	booted.free_all()
	seat.end()
	t.check(true, "ran")
