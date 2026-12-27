extends DoorHolds
## **The huts as the events ask for them, with what is asked of them noted.**

const Notes := preload("res://game/recordings/steps/heard/notes.gd")


## Overrides DoorHolds.huts.
func huts() -> Array[WalkerDoorHold]:
	var key := Notes.ask(2, "huts", [])
	var its := super()
	Notes.answer(2, key, [its.size()])
	return its
