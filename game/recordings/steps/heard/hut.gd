extends WalkerDoorHold
## **A hut on a sidewalk, with what is asked of it noted.**

const Notes := preload("res://game/recordings/steps/heard/notes.gd")


## The thing it is put on is made already.
func _init() -> void:
	pass

## Its place among the day's huts.
var _hut := -1


func be_the_hut(number: int) -> void:
	_hut = number


## Overrides WalkerDoorHold.stands_at.
func stands_at() -> Vector2:
	var key := Notes.ask(2, "stands_at", [_hut])
	var its := super()
	Notes.answer(2, key, [its.x, its.y])
	return its


## Overrides WalkerDoorHold.seen_from.
func seen_from() -> float:
	var key := Notes.ask(2, "seen_from", [_hut])
	var its := super()
	Notes.answer(2, key, [its])
	return its


## Overrides WalkerDoorHold.in_front_of.
func in_front_of(place: Vector2, forward: Vector2, vertical: bool, reach: float) -> float:
	var key := Notes.ask(2, "in_front_of", [_hut, place.x, place.y, forward.x, forward.y, reach])
	var its := super(place, forward, vertical, reach)
	Notes.answer(2, key, [0] if its == INF else [1, its])
	return its


## Overrides WalkerDoorHold.join.
func join(walker: Node2D) -> void:
	var key := Notes.ask(2, "join", [_hut] + Notes.who(walker))
	super(walker)
	Notes.answer(2, key, [])


## Overrides WalkerDoorHold.place_of.
func place_of(walker: Node2D) -> int:
	var key := Notes.ask(2, "place_of", [_hut] + Notes.who(walker))
	var its := super(walker)
	Notes.answer(2, key, [0] if its < 0 else [1, its])
	return its


## Overrides WalkerDoorHold.admit.
func admit(walker: Node2D) -> bool:
	var key := Notes.ask(2, "admit", [_hut] + Notes.who(walker))
	var its := super(walker)
	Notes.answer(2, key, [int(its)])
	return its


## Overrides WalkerDoorHold.release.
func release(walker: Node2D) -> void:
	var key := Notes.ask(2, "leave", [_hut] + Notes.who(walker))
	super(walker)
	Notes.answer(2, key, [])


## Overrides WalkerDoorHold.committed.
func committed() -> int:
	var key := Notes.ask(2, "committed", [_hut])
	var its := super()
	Notes.answer(2, key, [its])
	return its
