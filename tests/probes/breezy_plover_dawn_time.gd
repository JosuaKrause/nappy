extends RefCounted
## **What the large heaps cost where the run and the day start**, in ms, in the cities `SEEDS` (`401,402`): the walls left bare
## for them, worked out once a run (`City.before_a_large_heap()`), and the garbage of `DAY` put out (`City.put_out_the_garbage()`).
##
##     SEEDS=401,402,403 DAY=14 tools/test.sh probes/breezy_plover_dawn_time.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")

func run(t: TestRunner) -> void:
	for named in OS.get_environment("SEEDS").split(","):
		var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(int(named)))
		var booted: Boot.Booted = await seat.boot(t, "user://breezy_plover_time.json",
				["--seed", named, "--day", OS.get_environment("DAY"), "--player-view", "--no-focus-pause", "--invincible"])
		await Boot.press_title(t, booted.main)
		var city := Boot.city(booted.main)
		var events := booted.main.find_children("*", "EventManager", true, false)[0] as EventManager
		var began := Time.get_ticks_usec()
		var bare := city.before_a_large_heap().size()
		var walls := Time.get_ticks_usec() - began
		began = Time.get_ticks_usec()
		city.put_out_the_garbage(events.plans())
		print("TIME %s: %d tiles left bare in %.0f ms, the garbage put out in %.0f ms" % [named, bare, walls / 1000.0,
				(Time.get_ticks_usec() - began) / 1000.0])
		booted.free_all()
		seat.end()
	t.check(true, "ran")
