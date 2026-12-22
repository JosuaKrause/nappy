extends RefCounted
## Measurement probe for the ground rule (`GroundRule`): **does a change to what asks it leave the shipped game as it was,
## tick for tick?** Not a suite: it prints rather than asserts, so it lives under tests/probes/ and runs only by name:
##
##     tools/test.sh probes/snowy_ferret_same_days.gd
##
## It boots each of DAYS and walks her by the keys of LEGS, with turns, diagonals, runs and stands in them. Every
## tick goes into the day's digest: her place and her speed, both of the baby's meters, and the
## place and the velocity of every walker and car of the crowd and of every live event. The picture of her step has a digest
## of its own, `step`, since it is drawn and nothing in the day asks it. `TICK` lines print both every PRINT_EVERY ticks and
## where she is, so **the `TICK` lines of two heads are the same where they play the same day**, and the
## first that differs says when they part. Run it twice on one head first: a line that differs there is the
## machine's and not the change's.
##
## **Each day is played `whole`, with `--invincible`**, so that nothing ends it and every leg is walked; but that flag
## freezes the excitement meter, and what a run or a noise costs her moves nothing in it. **So the first is played once more
## `charged`, without it**, for as long as she lasts: the meter moves by every source and every run, its level stands in
## each line, and an `ENDED` line says the tick the day was lost on, where the play stops. It is played last, since a day
## booted after a lost one in the same process does not repeat to the last bit.

const Boot := preload("res://tests/booted_main.gd")
const SCRATCH_SAVE := "user://snowy_ferret_same_days_scratch.json"
## Each day's seed and number.
const DAYS: Array[Vector2i] = [Vector2i(4242, 4), Vector2i(166299, 9)]
## The pace the picture of her step is asked at: the run's goes with the ticks alone, and the walk's is picked anew in
## every drawn frame, which is no part of the day.
const RUNNING := Tuning.RUN_SPEED / Tuning.WALK_SPEED
const LEG_TICKS := 90
const PRINT_EVERY := 90
const LEGS: Array[Array] = [[&"move_down"], [&"move_right"], [&"move_right", &"move_down"], [&"move_down", &"run"], [],
		[&"move_left"], [&"move_left", &"move_up", &"run"], [&"move_up"], [&"move_right", &"run"], []]

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	for played in DAYS:
		await _play(t, played, "whole", ["--invincible"])
	await _play(t, DAYS[0], "charged", [])

func _play(t: TestRunner, played: Vector2i, how: String, flags: Array) -> void:
	var booted: Boot.Booted = await Boot.boot(t, SCRATCH_SAVE,
			Boot.config(["--seed", str(played.x), "--day", str(played.y), "--no-title"] + flags), Callable(), true)
	await Boot.wait_out_her_door(t, booted.main)
	var day := Boot.day(booted.main)
	var said := "day %d seed %d %s" % [played.y, played.x, how]
	var digest := [0]
	var step := [0]
	var ticks := [0]
	for leg: Array in LEGS:
		if not day.is_running():
			break
		_hold(leg)
		await PhysicsTicks.pass_ticks(t, LEG_TICKS, func(_ran: int) -> bool:
			ticks[0] += 1
			digest[0] = hash([digest[0], _state_of(booted.main)])
			step[0] = hash([step[0], Boot.player(booted.main).gait_frame(RUNNING)])
			var over := not day.is_running()
			if over or ticks[0] % PRINT_EVERY == 0:
				print("%s %s: %d digest %d step %d at %s, excitement %.4f" % ["ENDED" if over else "TICK", said, ticks[0],
						digest[0], step[0], Boot.player(booted.main).global_position, Boot.baby(booted.main).excitement_level()])
			return over)
	_hold([])
	booted.free_all()

static func _hold(keys: Array) -> void:
	for key: StringName in [&"move_left", &"move_right", &"move_up", &"move_down", &"run"]:
		if key in keys:
			Input.action_press(key)
		else:
			Input.action_release(key)

static func _state_of(main: Node) -> Array:
	var her := Boot.player(main)
	var baby := Boot.baby(main)
	var state := [her.global_position, her.current_speed(), baby.excitement_level(), baby.sleepiness_level()]
	for found: Node in main.find_children("*", "Crowd", true, false):
		for agent in (found as Crowd).agents():
			state.append_array([agent.global_position, agent.velocity()])
	for found: Node in main.find_children("*", "EventManager", true, false):
		for instance in (found as EventManager).instances():
			state.append_array([instance.row_id(), instance.global_position, instance.travel_velocity()])
	return state
