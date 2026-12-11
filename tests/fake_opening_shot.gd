extends OpeningShot
## An opening shot that does nothing but end when told, for a suite about what hears of its end
## (`MorningFade`) rather than the shot's own skip, which is `test_opening_shot.gd`'s. It is never
## put in the tree, so the shot's own setup does not run; a `Node`, freed by the suite that makes one.

## Hands the view back, as the shot's skip or its last second does.
func end() -> void:
	finished.emit()
