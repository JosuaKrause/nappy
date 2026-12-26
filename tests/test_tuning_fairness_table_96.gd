extends "res://tests/way_table_rig.gd"
## **The traffic fairness contract asked of a car's own way on the player's road of 96px, across the screen**: the
## table of places beside and in front of her, straight on and committed to turns (`tests/way_table_rig.gd`), on that
## road alone.

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	await holds_the_table_on(t, roads_pulled_off_on()[1])
