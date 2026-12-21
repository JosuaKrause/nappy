extends "res://tests/pull_off_rig.gd"
## **The traffic fairness contract asked of a car's own way, case by case**: a real `Crowd` with one car on a map of
## nothing but streets, let go in front of her at every place the table names, straight on and committed to turns, on
## today's streets and the player's (`tests/pull_off_rig.gd`). Whether a car stands for her and when it sounds its
## horn are the car's (`CarStrategy`), what it sees of her the crowd's and where it drives its turn's (`CarTurn`),
## and the warning she gets is all three together, which is why this suite combines them, as
## `tests/test_tuning_fairness.gd` does for the rest of the contract. Its own suite, since its table is most of the
## time the two take.

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	await _test_where_its_way_covers_her_she_is_warned(t)

## Where her place beside a car's line runs in the table, in px toward the road's middle, the side a turn round
## swings to, and less than nothing toward its own kerb, the side a turn into a side street swings to.
const BESIDE: Array[float] = [0.0, 10.0, 14.0, 15.0, 18.0, 24.0, 28.0, -10.0, -14.0, -15.0, -18.0, -24.0, -28.0]
## How far in front of a car's nose she stands in the table, in px.
const AHEAD: Array[float] = [0.0, 10.0, 40.0, 60.0, 90.0]
## How many times real time the table's ticks are taken (`PhysicsTicks.pass_ticks_faster()`), and the sleep a
## headless engine takes every frame meanwhile (`OS.low_processor_usage_mode_sleep_usec`): together enough that a
## case is held up by the work of a tick rather than by the engine's own pace. Each tick steps the game as long as
## ever.
const TABLE_FASTER := 64
const TABLE_FRAME_SLEEP_USEC := 200
## How near the strike box (`CarStrike.hits()`) may come to her on the way a car drove, in px outside it, for the table
## to count her as touched rather than clear: half a px, under the one px between the strike's half width and the
## table's 15px, so a car going straight past her there is asked to be clear of her.
const GRAZE := 0.5

## **Wherever a car's own way covers her she is warned in time, and wherever it does not it neither stands nor sounds
## for her**: the table of cases the item's claim is held to. A car is let go `AHEAD` in front of her nose and
## `BESIDE` her line, each way it can be let go (`Way`), in both lanes of roads of 64, 96 and 128px, and she stands
## still. Where it strikes her, its way covered her, and its horn came at least the time to walk the road before the
## strike. Where the box it strikes with never came within `GRAZE` of her on the way it drove, it drives off at once,
## as from nobody, and sounds no horn at her at all. Between the two, where the box only touched her as it swung or
## pulled away, too slow to strike or between two ticks, either answer is fair and neither is asked. Each lane and
## way has cases struck and cases clear, so neither half holds by having nothing to ask.
func _test_where_its_way_covers_her_she_is_warned(t: TestRunner) -> void:
	var frame_sleep := OS.low_processor_usage_mode_sleep_usec
	OS.low_processor_usage_mode_sleep_usec = TABLE_FRAME_SLEEP_USEC
	for road: Array in roads_pulled_off_on():
		var lattice: StreetLattice = road[0]
		var vertical: bool = road[1]
		var street := lattice.streets(vertical)
		var needs := Tuning.required_horn_time(street.road_px())
		var map := StreetMap.full(StreetMap.MAIN_ROAD, [], lattice)
		for lane: int in street.road_lanes():
			for way: Way in Way.values():
				var struck := 0
				var spared := 0
				var touched := 0
				for beside: float in BESIDE:
					for from_nose: float in AHEAD:
						var met := await a_car_pulling_off_at_her(t, lattice, vertical, lane, Tuning.CAR_SPEED.x,
								from_nose, false, beside, way, map, TABLE_FASTER)
						var what := "a car let go %s in lane %d of a road of %.0fpx, her %.0fpx from its nose and %.0fpx beside its line" \
								% [Way.find_key(way), lane, street.road_px(), from_nose, beside]
						if met["strike"] >= 0.0:
							struck += 1
							t.check(met["horn"] >= 0.0 and met["strike"] - met["horn"] >= needs,
									"%s strikes her and warns her %s before, at least the %.2fs to walk the road (strike %.2fs)"
									% [what, warning(met), needs, met["strike"]])
						elif met["closest"] < GRAZE:
							touched += 1
						else:
							spared += 1
							t.check(met["drives"] >= 0.0 and met["drives"] <= 0.3 and met["horn"] < 0.0,
									"%s does not strike her, so drives off at once (%.2fs after) and sounds nothing at her (horn %.2fs)"
									% [what, met["drives"], met["horn"]])
				t.check(struck > 0 and spared > 0,
						"%s in lane %d of a road of %.0fpx strikes her in some cases (%d) and is clear of her in others (%d; %d touched her)"
						% [Way.find_key(way), lane, street.road_px(), struck, spared, touched])
	OS.low_processor_usage_mode_sleep_usec = frame_sleep
