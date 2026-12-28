extends EventInstance
## **A live event, with what is asked of it, and what it asks, noted.**

const Notes := preload("res://game/recordings/steps/heard/notes.gd")


## Overrides EventInstance.step.
func step(delta: float) -> void:
	Notes.asker = "event"
	Notes.which_asker = maxi(Notes.event(self), 0)
	super(delta)
	Notes.asker = ""
	Notes.which_asker = 0


## Overrides EventInstance.loudest_at.
func loudest_at(point: Vector2) -> float:
	var key := Notes.ask(0, "loudest_at", [Notes.event(self), point.x, point.y])
	var its := super(point)
	Notes.answer(0, key, [its])
	# One who passes beside it takes the mean over its beat: that product is a question of its own.
	if key != "" and _is_asked_in(&"pass_net_beside"):
		Notes.tell(0, "mean_at", [Notes.event(self), point.x, point.y], [its * mean_over_its_beat()])
	return its


static func _is_asked_in(function: StringName) -> bool:
	for backtrace in Engine.capture_script_backtraces():
		for frame in mini(backtrace.get_frame_count(), 4):
			if backtrace.get_frame_function(frame) == String(function):
				return true
	return false


## Overrides EventInstance.holds_off.
func holds_off(centre: Vector2, radius: float) -> bool:
	if Notes.listens(0) and Notes.part == "Hints":
		var pieces := standing_pieces()
		var said := [0] if pieces.is_empty() else [1, pieces.size()]
		for piece in pieces:
			var middle := piece.center()
			var axis := piece.axis()
			said.append_array([middle.x, middle.y, axis.x, axis.y, piece.ground_shape().reach()])
		Notes.tell(0, "stance", [Notes.event(self)], said)
	return super(centre, radius)


## Overrides EventInstance.closes_on.
func closes_on(point: Vector2) -> bool:
	var key := Notes.ask(0, "closes_on", [Notes.event(self), point.x, point.y])
	var its := super(point)
	Notes.answer(0, key, [int(its)])
	return its


## Overrides EventInstance.field_reaches.
func field_reaches(point: Vector2) -> bool:
	var key := Notes.ask(0, "field_reaches", [Notes.event(self), point.x, point.y])
	var its := super(point)
	Notes.answer(0, key, [int(its)])
	return its


## Overrides EventInstance.go_in_at.
func go_in_at(way_in: WayIn, holds: DoorHolds) -> void:
	Notes.sends("goes in", str(Notes.were_sent.find(get_instance_id())), PackedVector2Array())
	super(way_in, holds)
