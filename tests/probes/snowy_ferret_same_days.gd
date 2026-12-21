extends RefCounted
## Measurement probe for the ground rule (`GroundRule`): **does a change to what asks it leave the shipped game as it was,
## tick for tick?** Not a suite: it prints rather than asserts, so it lives under tests/probes/ and runs only by name:
##
##     tools/test.sh probes/snowy_ferret_same_days.gd
##
## It boots each of DAYS and walks her by the keys of LEGS, with turns, diagonals, runs and stands in them. Every
## tick goes into the day's digest: her place, her speed and the picture of her step, both of the baby's meters, and the
## place and the velocity of every walker and car of the crowd and of every live event. `TICK` lines print the digest every
## PRINT_EVERY ticks and where she is, so **the `TICK` lines of two heads are the same where they play the same day**, and the
## first that differs says when they part. Run it twice on one head first: a line that differs there is the
## machine's and not the change's.

const Boot := preload("res://tests/booted_main.gd")
const SCRATCH_SAVE := "user://snowy_ferret_same_days_scratch.json"
## Each day's seed and number.
const DAYS: Array[Vector2i] = [Vector2i(4242, 4), Vector2i(166299, 9)]
const LEG_TICKS := 90
const PRINT_EVERY := 90
const LEGS: Array[Array] = [[&"move_down"], [&"move_right"], [&"move_right", &"move_down"], [&"move_down", &"run"], [],
		[&"move_left"], [&"move_left", &"move_up", &"run"], [&"move_up"], [&"move_right", &"run"], []]

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	for played in DAYS:
		var booted: Boot.Booted = await Boot.boot(t, SCRATCH_SAVE,
				Boot.config(["--seed", str(played.x), "--day", str(played.y), "--invincible", "--no-title"]), Callable(), true)
		await Boot.wait_out_her_door(t, booted.main)
		var digest := [0]
		var ticks := [0]
		for leg: Array in LEGS:
			_hold(leg)
			await PhysicsTicks.pass_ticks(t, LEG_TICKS, func(_ran: int) -> void:
				ticks[0] += 1
				digest[0] = hash([digest[0], _state_of(booted.main)])
				if ticks[0] % PRINT_EVERY == 0:
					print("TICK day %d seed %d: %d digest %d at %s" % [played.y, played.x, ticks[0], digest[0],
							Boot.player(booted.main).global_position]))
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
	var state := [her.global_position, her.current_speed(), her.gait_frame(1.0), baby.excitement_level(), baby.sleepiness_level()]
	for found: Node in main.find_children("*", "Crowd", true, false):
		for agent in (found as Crowd).agents():
			state.append_array([agent.global_position, agent.velocity()])
	for found: Node in main.find_children("*", "EventManager", true, false):
		for instance in (found as EventManager).instances():
			state.append_array([instance.row_id(), instance.global_position, instance.travel_velocity()])
	return state
