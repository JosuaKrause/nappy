extends RefCounted
## The real-Main lifecycle of every scene recipe (the trailers, the tasks, the fire truck, the power
## station, the station door corner, the tear slide) and of the power station hall on a later day.
## What it checks is `tests/scene_recipe_lifecycle.gd`'s header.

const LIFECYCLE := preload("res://tests/scene_recipe_lifecycle.gd")

func run(t: TestRunner) -> void:
	await LIFECYCLE.new().lifecycle(t)
