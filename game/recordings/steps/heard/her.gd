extends Stroller
## **Her, with every order to her noted** before she takes it, by the line it has in `ports::HerOrder`.

const Notes := preload("res://game/recordings/steps/heard/notes.gd")


## Overrides Stroller._physics_process.
func _physics_process(delta: float) -> void:
	var before := Notes.enter("Her")
	super(delta)
	Notes.leave(before)


## 0 for a mark the crowd puts over her, 1 for one of the events.
static func _whose(source: StringName) -> int:
	return 1 if source == Notes.EVENTS else 0


## Overrides Stroller.shove.
func shove(impulse: Vector2) -> void:
	Notes.order(0, impulse.x, impulse.y)
	super(impulse)


## Overrides Stroller.detain.
func detain(seconds: float) -> void:
	Notes.order(1, seconds)
	super(seconds)


## Overrides Stroller.lead.
func lead(heading: Vector2, speed: float) -> void:
	Notes.order(2, heading.x, heading.y, speed)
	super(heading, speed)


## Overrides Stroller.release.
func release() -> void:
	Notes.order(3)
	super()


## Overrides Stroller.teleport_to.
func teleport_to(where: Vector2) -> void:
	Notes.order(4, where.x, where.y)
	super(where)


## Overrides Stroller.reset_at.
func reset_at(where: Vector2, look: Vector2 = Vector2.DOWN) -> void:
	Notes.order(5, where.x, where.y, look.x, look.y)
	super(where, look)


## Overrides Stroller.hide_for_inspection.
func hide_for_inspection() -> void:
	Notes.order(7)
	super()


## Overrides Stroller.show_after_inspection.
func show_after_inspection() -> void:
	Notes.order(8)
	super()


## Overrides Stroller.focus_camera_on.
func focus_camera_on(point: Vector2) -> void:
	Notes.order(9, point.x, point.y)
	super(point)


## Overrides Stroller.release_camera_focus.
func release_camera_focus() -> void:
	Notes.order(10)
	super()


## Overrides Stroller.shake_the_view.
func shake_the_view(share: float) -> void:
	Notes.order(11, share)
	super(share)


## Overrides Stroller.warn.
func warn(level: Alert, seconds: float, source: StringName = &"") -> void:
	Notes.order(12, level, seconds, _whose(source))
	super(level, seconds, source)


## Overrides Stroller.stand_down.
func stand_down(source: StringName) -> void:
	Notes.order(13, _whose(source))
	super(source)


## Overrides Stroller.mute_alert.
func mute_alert(muted: bool) -> void:
	Notes.order(14, 1.0 if muted else 0.0)
	super(muted)


## Overrides Stroller.go_into_the_dark.
func go_into_the_dark(share: float) -> void:
	Notes.order(15, share)
	super(share)
