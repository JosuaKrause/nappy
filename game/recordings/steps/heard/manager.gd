extends EventManager
## **The live events, with what is asked of them noted.**

const Notes := preload("res://game/recordings/steps/heard/notes.gd")


## The thing it is put on is made already.
func _init() -> void:
	pass

const State := preload("res://game/recordings/steps/state.gd")


## Overrides EventManager._physics_process.
func _physics_process(delta: float) -> void:
	var before := Notes.enter("Events")
	super(delta)
	Notes.leave(before)


## What a list of events that was handed out says of each of them.
func _tell_now(handed: Array[EventInstance]) -> void:
	# What is read here is asked by nobody of the step.
	var part := Notes.part
	for event in handed:
		Notes.part = ""
		var body := event.body_position()
		var facing := event.facing_now()
		var velocity := event.travel_velocity()
		var phase: int = event.get("_phase")
		var said := [event.global_position.x, event.global_position.y, body.x, body.y, facing.x, facing.y, velocity.x,
				velocity.y, State.PHASES[phase], event.heard_within(), event.solid_reach()] + Notes.rect(event.drawn_rect()) \
				+ [int(event.ends_the_day()), int(event.is_waiting()), int(event.is_telegraphing()),
				int(event.is_past_its_warning())]
		Notes.part = part
		Notes.tell(0, "now", [Notes.event(event)], said)


## Overrides EventManager.instances.
func instances() -> Array[EventInstance]:
	var key := Notes.ask(0, "ids", [])
	var its := super()
	Notes.answer(0, key, [its.size()])
	if key != "":
		_tell_now(its)
	return its


## Overrides EventManager.bodies_on.
func bodies_on(stretch: Rect2) -> Array[EventInstance]:
	var key := Notes.ask(0, "bodies_on", Notes.rect(stretch))
	var its := super(stretch)
	Notes.answer(0, key, [its.size()] + its.map(func(event: EventInstance) -> int: return Notes.event(event)))
	if key != "":
		_tell_now(its)
	return its


## Overrides EventManager.rows_in_sight.
func rows_in_sight() -> Array[EventInstance]:
	var its := super()
	if Notes.listens(0):
		_tell_now(its)
	return its


## Overrides EventManager.doors_in_sight.
func doors_in_sight() -> Array[EventInstance]:
	var its := super()
	if Notes.listens(0):
		_tell_now(its)
	return its


## Overrides EventManager.bodies_centred_on.
func bodies_centred_on(stretch: Rect2) -> Array[EventInstance]:
	var its := super(stretch)
	if Notes.listens(0):
		_tell_now(its)
	return its


## Overrides EventManager.spawn_extra.
func spawn_extra(def: EventDef, at: Vector2, path := PackedVector2Array()) -> EventInstance:
	var sent := super(def, at, path)
	Notes.sends("spawns", def.id(), PackedVector2Array([at, sent.facing_now()]) + path)
	Notes.were_sent.append(sent.get_instance_id())
	return sent


## Overrides EventManager.draw_the_ground_round.
func draw_the_ground_round(at: Vector2, reach: float) -> bool:
	Notes.sends("draws", str(reach), PackedVector2Array([at]))
	return super(at, reach)


## Overrides EventManager.retire.
func retire(instance: EventInstance) -> void:
	if instance != null and is_instance_valid(instance):
		Notes.sends("retires", str(Notes.were_sent.find(instance.get_instance_id())), PackedVector2Array())
	super(instance)
