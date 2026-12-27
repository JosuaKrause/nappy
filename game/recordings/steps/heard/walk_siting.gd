extends WalkSiting
## **What picks a place before her, with what is asked of it noted.**

const Notes := preload("res://game/recordings/steps/heard/notes.gd")


## The thing it is put on is made already.
func _init() -> void:
	pass


## Overrides WalkSiting._is_free.
func _is_free(location: Location) -> bool:
	if location != null and Notes.listens(5):
		Notes.tell(5, "held_by", Notes.location(location), Notes.maybe_row(location.get("_plan") as EventPlan))
	return super(location)
