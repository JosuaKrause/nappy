extends OpeningShot
## An opening shot that does nothing but be cut short when told, for a suite about what hears of it
## (`MorningFade`) rather than the shot's own skip, which is `test_opening_shot.gd`'s. It is never
## put in the tree, so the shot's own setup does not run; a `Node`, freed by the suite that makes one.

## Is cut to her door, as a press on the way there does.
func cut() -> void:
	cut_short.emit()
