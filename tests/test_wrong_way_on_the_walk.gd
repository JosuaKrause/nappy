extends RefCounted
## **No tick of the real walk from the door into the tutorial park asks the wrong-way bubble**
## (speckled-elk #1811: a bubble that told her she was going the wrong way while she was on the correct
## path). **Combined, and on real cities, for a stated reason**: the guarantee spans the generated city,
## `TutorialRoute`'s answers on it, the real `WayToRoute` and the watcher, and is met only on a walk;
## a hand-laid route cannot say whether the route's end and the park come apart (the walk's last
## stretch to the park must stay beside it), which is the failure this holds.
##
## The walk is `tests/tutorial_walk_rig.gd`'s (door, along the day's branch, into the park), which the
## rig steps at walking speed and hands each step to a real `BackToRouteWatcher` over the rig's own
## map and route, every step in the order the game asks (`asks()` then `is_over()`). Two seeds, one
## of each turn of the route's bend (it leaves the door east or west, then turns north or south), the
## suite adding what two walks of the rig cost.

const Rig := preload("res://tests/tutorial_walk_rig.gd")
## Seeds of the rig whose routes mirror each other both ways: east then north, west then south.
const SEEDS: Array[int] = [4400, 5150]

func run(t: TestRunner) -> void:
	for seed_value in SEEDS:
		var tally := {"steps": 0, "asked": 0, "park": 0}
		var watching := func(map: CityMap, route: TutorialRoute) -> Callable:
			var watcher := BackToRouteWatcher.new(map, WayToRoute.new(map), ShutStreets.new(map))
			watcher.begin_walk(route)
			return func(at: Vector2, facing: Vector2, seconds: float) -> void:
				var frame := HintFrame.new(at, facing, seconds)
				tally["steps"] += 1
				if watcher.asks(frame):
					tally["asked"] += 1
				watcher.is_over(frame)
				if route.has_in_its_park(map.world_to_tile(at)):
					tally["park"] += 1
		Rig.walk(t, seed_value, Rig.AS_IN_PLAY, Tuning.WALK_SPEED, watching)
		t.check(int(tally["steps"]) > 50, "seed %d: the walk had steps (%d)" % [seed_value, tally["steps"]])
		t.check(int(tally["asked"]) == 0,
				"seed %d: no tick of the walk from the door to the park asks the wrong-way bubble (%d of %d did)"
				% [seed_value, tally["asked"], tally["steps"]])
		t.check(int(tally["park"]) > 0, "seed %d: she stood in the park on the way out" % seed_value)
