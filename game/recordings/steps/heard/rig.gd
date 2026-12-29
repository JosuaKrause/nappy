extends RouteRig
## **The rig that walks her, and does not quit the game because a day is over**: the recorder ends a walk itself, which goes
## on past a section of the escape that is lost and until she is in the tunnel or across the bridge. One that finds no way
## or has come to its last target in mid-day quits as ever.


## Overrides RouteRig._quit.
func _quit() -> void:
	if _day.phase() != GameEnums.DayPhase.OVER:
		super()
