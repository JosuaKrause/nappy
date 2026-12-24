extends RefCounted
## `UpperWindows`, the windows a dumpster's chute can hang from: which of them are near a point, on its line alone, and in
## what order. The points here are plain numbers.

func run(t: TestRunner) -> void:
	var windows := UpperWindows.new()
	t.check(windows.count() == 0 and windows.near(Vector2.ZERO, 1000.0).is_empty(), "with no house there is none")
	for x: float in [100.0, 164.0, 228.0, 400.0]:
		windows.add(Vector2(x, 50.0))
	windows.add(Vector2(170.0, 90.0))
	t.check(windows.count() == 5, "each is kept (%d)" % windows.count())
	t.check(windows.near(Vector2(170.0, 50.0), 96.0) == ([164.0, 228.0, 100.0] as Array[float]),
			"the nearest first, those of the line alone and none past the reach (%s)" % [windows.near(Vector2(170.0, 50.0), 96.0)])
	t.check(windows.near(Vector2(132.0, 51.0), 40.0) == ([100.0, 164.0] as Array[float]), "the western of two as near first")
	t.check(windows.near(Vector2(170.0, 60.0), 96.0).is_empty(), "none on a line between two")
