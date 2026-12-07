class_name SunnyTapirDogWalker
extends RefCounted
## Measurement probe for the day-1 dog walker's send (sunny-tapir, send the dog walker earlier): where she stands
## when lesson (3)'s dog walker is created, first in sight and first wholly in view, and how long he takes to reach
## her. Not a suite: it prints numbers, so it lives under `tests/probes/`, and runs only by name:
##
##     tools/test.sh probes/sunny_tapir_dog_walker.gd
##
## It walks day 1's tutorial route to the park on each of the city suites' 24 seeds with
## `CurlyPuffinSight.Walk` (bare, the view's focus told where the camera looks each tick, as the game tells it),
## so its `DOGWALKER` lines are the ones `tests/probes/curly_puffin_sight.gd` prints and are read the same way.
## Filter its output with `grep '^DOGWALKER'`.

func run(t: TestRunner) -> void:
	for seed_value: int in CurlyPuffinSight.Rig.seeds():
		CurlyPuffinSight.Walk.new(t, seed_value, 1, CurlyPuffinSight.Mode.BARE).walk()
	t.check(true, "a probe asserts nothing")
