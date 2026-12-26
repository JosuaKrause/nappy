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
const BESIDE: Array[float] = [0.0, 10.0, 18.0, 28.0, 29.5, 32.0, 40.0, -10.0, -18.0, -28.0, -29.5, -32.0, -40.0]
## How far in front of a car's nose she stands in the table, in px.
const AHEAD: Array[float] = [0.0, 10.0, 40.0, 60.0, 90.0]
## How many times real time the table's ticks are taken (`PhysicsTicks.pass_ticks_faster()`), and the sleep a
## headless engine takes every frame meanwhile (`OS.low_processor_usage_mode_sleep_usec`): together enough that a
## case is held up by the work of a tick rather than by the engine's own pace. Each tick steps the game as long as
## ever.
const TABLE_FASTER := 64
const TABLE_FRAME_SLEEP_USEC := 200
## How long a car stands before its case is over, in seconds: nothing but her holds it, and she does not move, so what it
## does not do in the first second it does not do. That it stands for good is `tests/test_tuning_fairness.gd`'s.
const STANDS_AT_MOST := 1.5
## **A car sets off only where its own way does not touch her, and is clear of her then**: the table of cases the item's
## claim is held to, on `road` (one of `roads_pulled_off_on()`). A car is let go `AHEAD` in front of her nose and `BESIDE`
## her line, each way it can be let go (`Way`), in both lanes of the road, and she stands still. Where it sets off it does
## so at once, as from nobody, and drives its way without touching her (`VehicleTouch`), or, where her place is further
## on than its horn's travel, warns her at least the time to walk the road before it does. Where it stands, it stands for
## as long as she is there; and so it does wherever she is on the road at the crosswalk its turn goes over, since
## whoever is there is waited for (`CrosswalkWish`), the car rolling up to the ground she walks over at the most. On a straight, which of the two it is follows from how far beside its line she is. Each lane
## and way has cases of both, so neither half holds by having nothing to ask.
func holds_the_table_on(t: TestRunner, road: Array) -> void:
	var frame_sleep := OS.low_processor_usage_mode_sleep_usec
	OS.low_processor_usage_mode_sleep_usec = TABLE_FRAME_SLEEP_USEC
	stands_at_most = STANDS_AT_MOST
	var lattice: StreetLattice = road[0]
	var vertical: bool = road[1]
	var street := lattice.streets(vertical)
	var needs := Tuning.required_horn_time(street.road_px())
	var map := StreetMap.full(StreetMap.MAIN_ROAD, [], lattice)
	var keeps_over := maxf(0.0, street.road_px() * 0.25 - TheCar.footprint().half_width(vertical))
	for lane: int in street.road_lanes():
		for way: Way in Way.values():
			var stood := 0
			var went := 0
			for beside: float in BESIDE:
				for from_nose: float in AHEAD:
					var met := await a_car_pulling_off_at_her(t, lattice, vertical, lane, Tuning.CAR_SPEED.x,
							from_nose, false, beside, way, map, TABLE_FASTER)
					var what := "a car let go %s in lane %d of a road of %.0fpx, her %.0fpx from its nose and %.0fpx beside its line" \
							% [Way.find_key(way), lane, street.road_px(), from_nose, beside]
					if met["on the crosswalk it turns onto"]:
						t.check(met["strike"] < 0.0 and met["past her"] < 0.0,
								"%s is on the crosswalk it turns onto, so it stands short of her (strike %.2fs, past her %.2fs)"
								% [what, met["strike"], met["past her"]])
					if met["strike"] >= 0.0:
						t.check(met["horn"] >= 0.0 and met["strike"] - met["horn"] >= needs,
								"%s strikes her and warns her %s before, at least the %.2fs to walk the road (strike %.2fs)"
								% [what, warning(met), needs, met["strike"]])
					if met["moves"] < 0.0:
						stood += 1
					else:
						went += 1
						t.check(met["drives"] >= 0.0 and met["drives"] <= 0.3, "%s sets off at once (%.2fs after)" % [what, met["drives"]])
					# Between the two her stroller is touched on one side of her and not on the other, and toward the curb
					# it keeps over for her by what its lane has (`LaneBerth`).
					var touched_within := 30.0 - (keeps_over if beside < 0.0 else 0.0)
					if way == Way.STRAIGHT and (absf(beside) < touched_within or absf(beside) >= 40.0):
						t.check((met["moves"] < 0.0) == (absf(beside) < touched_within), "%s stands only where its way touches her" % what)
			t.check(stood > 0 and went > 0,
					"%s in lane %d of a road of %.0fpx stands for her in some cases (%d) and drives past her in others (%d)"
					% [Way.find_key(way), lane, street.road_px(), stood, went])
	OS.low_processor_usage_mode_sleep_usec = frame_sleep
