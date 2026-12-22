extends "res://tests/pull_off_rig.gd"
## **The traffic fairness contract asked of a car's own way, case by case**: a real `Crowd` with one car on a map of
## nothing but streets, let go in front of her at every place the table names, straight on and committed to turns
## (`tests/pull_off_rig.gd`). Whether a car stands for her and when it sounds its horn are the car's (`CarStrategy`),
## what it sees of her the crowd's and where it drives its turn's (`CarTurn`), and the warning she gets is all three
## together, which is why the suites that ask it combine them, as `tests/test_tuning_fairness.gd` does for the rest of
## the contract. One suite a road (`tests/test_tuning_fairness_table_64.gd`, `_96.gd` and `_128.gd`), since the table
## on one road is as long as a suite should take.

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
## to count her as touched rather than clear. Under the 1px by which the table's 15px lies outside the strike's half
## width, so a car going straight past her there is asked to be clear of her; over how near a car comes that passes
## her between two ticks where its box only grazes her, mostly as its arc turns the box's corner away from her (up
## to 0.78px, her 15px beside a turn round 70px on). The way a car asks is swept a px at a time: where the sweep finds
## it covering her the touched car stands and sounds (0.65px, her 10px in front of a turn round 10px on and 14px to
## its kerb's side), and where it does not the car drives off at once and passes her with its horn's band sounding.
const GRAZE := 0.9

## **Wherever a car's own way covers her she is warned in time, and wherever it does not it neither stands nor sounds
## for her**: the table of cases the item's claim is held to, on `road` (one of `roads_pulled_off_on()`). A car is let
## go `AHEAD` in front of her nose and `BESIDE` her line, each way it can be let go (`Way`), in both lanes of the road,
## and she stands still. Where it strikes her, its way covered her, and its horn came at least the time to walk the road
## before the strike. Where the box it strikes with never came within `GRAZE` of her on the way it drove, it drives off
## at once, as from nobody, unless she is on the road at the crosswalk its turn goes over, where it stands for her as long
## as she is there, and sounds no horn at her while it stands; on the move its horn's band, twice as wide
## as its strike (`CarStrategy.HORN_HALF_WIDTH`), sounds at her beside its way while she is on the road, and does on a
## straight, where every place beside its line the table names is inside that band. With her 40px or more from its
## nose, that horn waits until the car is fast enough to strike: a car inching off beside her slower than that counts
## its horn from its middle at the speed it has, as on main, which does not reach her that far ahead.
## Between the two, where the box only grazed her between two ticks (`GRAZE`), either answer is fair and neither is
## asked: the car stands and sounds where its swept way covers her, and drives off at once, its band sounding as it
## passes, where it does not; the two lanes of a road can answer one place differently. Each lane and way has cases
## struck and cases clear, so neither half holds by having nothing to ask.
func holds_the_table_on(t: TestRunner, road: Array) -> void:
	var frame_sleep := OS.low_processor_usage_mode_sleep_usec
	OS.low_processor_usage_mode_sleep_usec = TABLE_FRAME_SLEEP_USEC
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
			var waited := 0
			for beside: float in BESIDE:
				for from_nose: float in AHEAD:
					var met := await a_car_pulling_off_at_her(t, lattice, vertical, lane, Tuning.CAR_SPEED.x,
							from_nose, false, beside, way, map, TABLE_FASTER)
					var what := "a car let go %s in lane %d of a road of %.0fpx, her %.0fpx from its nose and %.0fpx beside its line" \
							% [Way.find_key(way), lane, street.road_px(), from_nose, beside]
					if met["on the crosswalk it turns onto"]:
						# Whoever is on the road at a crosswalk is waited for as long as she is there (`CrosswalkWish`).
						waited += 1
						t.check(met["strike"] < 0.0 and met["drives"] < 0.0,
								"%s is on the crosswalk it turns onto, so it stands for her (strike %.2fs, drives %.2fs)"
								% [what, met["strike"], met["drives"]])
					elif met["strike"] >= 0.0:
						struck += 1
						t.check(met["horn"] >= 0.0 and met["strike"] - met["horn"] >= needs,
								"%s strikes her and warns her %s before, at least the %.2fs to walk the road (strike %.2fs)"
								% [what, warning(met), needs, met["strike"]])
					elif met["closest"] < GRAZE:
						touched += 1
					else:
						spared += 1
						t.check(met["drives"] >= 0.0 and met["drives"] <= 0.3
								and (met["horn"] < 0.0 or met["horn"] >= met["moves"]),
								"%s does not strike her (its box %.2fpx from her at the nearest), so drives off at once (%.2fs after) and sounds nothing at her while it stands (horn %.2fs, moves %.2fs)"
								% [what, met["closest"], met["drives"], met["horn"], met["moves"]])
						if way == Way.STRAIGHT and met["on the road"]:
							t.check(met["horn"] >= 0.0,
									"%s, on the road inside its horn's band of %.0fpx, hears its horn as it passes her (horn %.2fs)"
									% [what, CarStrategy.HORN_HALF_WIDTH, met["horn"]])
							t.check(from_nose < 40.0 or met["horn"] >= met["drives"],
									"%s, beside its path, hears no horn while it inches off below a speed that can strike (horn %.2fs, fast enough %.2fs)"
									% [what, met["horn"], met["drives"]])
			t.check((struck > 0 or waited > 0) and spared > 0,
					"%s in lane %d of a road of %.0fpx strikes her in some cases (%d) and is clear of her in others (%d; %d touched her)"
					% [Way.find_key(way), lane, street.road_px(), struck, spared, touched])
	OS.low_processor_usage_mode_sleep_usec = frame_sleep
