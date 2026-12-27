extends ResistanceDirector
## **The resistance, with what is asked of it: that it runs is noted.**

const Notes := preload("res://game/recordings/steps/heard/notes.gd")


## Overrides ResistanceDirector.tick.
func tick(delta: float) -> void:
	var before := Notes.enter("Resistance")
	super(delta)
	Notes.leave(before)


## Overrides ResistanceDirector._on_contact_completed.
func _on_contact_completed(step_index: int) -> void:
	var before := Notes.enter("TaskDone")
	super(step_index)
	Notes.leave(before)
