extends ChaseWay
## **The way of one who chases, with what is asked of it noted.**

const Notes := preload("res://game/recordings/steps/heard/notes.gd")


## The thing it is put on is made already.
func _init() -> void:
	pass


## Overrides ChaseWay.keep_fresh.
func keep_fresh(her_at: Vector2, from: Vector2) -> void:
	var key := Notes.ask(1, "keep_fresh", Notes.mover(_mover) + [her_at.x, her_at.y, from.x, from.y])
	super(her_at, from)
	Notes.answer(1, key, [])


## Overrides ChaseWay.tiles_from.
func tiles_from(from: Vector2) -> int:
	var key := Notes.ask(1, "tiles_from", Notes.mover(_mover) + [from.x, from.y])
	var its := super(from)
	Notes.answer(1, key, [0] if its < 0 else [1, its])
	return its


## Overrides ChaseWay.tiles_straight_from.
func tiles_straight_from(from: Vector2) -> int:
	var key := Notes.ask(1, "tiles_straight_from", [from.x, from.y])
	var its := super(from)
	Notes.answer(1, key, [maxi(its, 0)])
	return its


## Overrides ChaseWay.way_from.
func way_from(from: Vector2) -> PackedVector2Array:
	var key := Notes.ask(1, "way_from", Notes.mover(_mover) + [from.x, from.y])
	var its := super(from)
	Notes.answer(1, key, Notes.places(its))
	return its


## Overrides ChaseWay.toward.
func toward(from: Vector2, her_at: Vector2, straight: Vector2) -> Vector2:
	var key := Notes.ask(1, "toward", Notes.mover(_mover) + [from.x, from.y, her_at.x, her_at.y, straight.x, straight.y])
	var its := super(from, her_at, straight)
	Notes.answer(1, key, [its.x, its.y])
	return its
