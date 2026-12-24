extends RefCounted
## What the restaurants and stalls cost a tick, their people's motion included: the game is booted, its crowd and the day's
## other events are taken off, `MANY` of each are put down round her, and the time a tick takes is printed with and without
## them. Not a suite: it prints and asserts nothing. The same file runs on a checkout whose people stand still.
##
##     godot --headless --path . --fixed-fps 60 res://tests/tests.tscn -- probes/curly_walrus_place_people_cost.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const SEED := 4242
const MANY := 12
const TICKS := 900
const ROUNDS := 4

func run(t: TestRunner) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var booted: Boot.Booted = await seat.boot(t, "user://curly_walrus_place_people_cost.json",
			["--seed", str(SEED), "--day", "1", "--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	var city := Boot.city(booted.main)
	var events := RunCity.events(city)
	var her := Boot.player(booted.main)
	her.set_physics_process(false)
	RunCity.crowd(city).clear()
	for id: String in ["", "cafe_tables", "market_stall"]:
		var best := INF
		for round_of_it in ROUNDS:
			for other: EventInstance in events.instances().duplicate():
				events.retire(other)
			if id != "":
				for n in MANY:
					events.spawn_extra(Shipped.rows().by_id(id), her.global_position + Vector2(200.0 * (n % 4) - 300.0, 160.0 * (n / 4) - 160.0))
			for tick in 60:
				await t.get_tree().physics_frame
			var began := Time.get_ticks_usec()
			for tick in TICKS:
				await t.get_tree().physics_frame
			best = minf(best, (Time.get_ticks_usec() - began) / float(TICKS))
		print("COST %s: %.1f us a tick (%d there, the best of %d)" % ["nothing" if id == "" else id, best, 0 if id == "" else MANY, ROUNDS])
	booted.free_all()
	seat.end()
	t.check(true, "ran")
