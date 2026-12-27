extends RefCounted
## **The other parts of a step, each saying that it runs** while it does, so that what it asks is noted as asked in it.

const Notes := preload("res://game/recordings/steps/heard/notes.gd")


class OfBaby extends Baby:
	## Overrides Baby._physics_process.
	func _physics_process(delta: float) -> void:
		var before := Notes.enter("Baby")
		super(delta)
		Notes.leave(before)


class OfPosterWalls extends PosterWalls:
	## Overrides PosterWalls._physics_process.
	func _physics_process(delta: float) -> void:
		var before := Notes.enter("Posters")
		super(delta)
		Notes.leave(before)


class OfHintWatch extends HintWatch:
	## Overrides HintWatch._physics_process.
	func _physics_process(delta: float) -> void:
		var before := Notes.enter("Hints")
		super(delta)
		Notes.leave(before)


class OfTelemetryObserver extends TelemetryObserver:
	func _init() -> void:
		pass

	## Overrides TelemetryObserver._physics_process.
	func _physics_process(delta: float) -> void:
		var before := Notes.enter("Observers")
		super(delta)
		Notes.leave(before)


class OfContactPoint extends ContactPoint:
	## Overrides ContactPoint._physics_process.
	func _physics_process(delta: float) -> void:
		var before := Notes.enter("Contact")
		super(delta)
		Notes.leave(before)
