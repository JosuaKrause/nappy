class_name HintWatcher
extends RefCounted
## **One hint's question**, asked every tick by `HintWatch`: does the hint apply now. A watcher keeps its own arming (a hint that applied and is still true does not ask
## again), is handed only what its question needs, and knows no other watcher: the order they win in
## is `HintWatch`'s list.
##
## `asks()` never changes what the watcher is armed for: a hint that loses to another is neither
## shown nor counted and asks again next tick. `shown()` is called only for the hint that wins.
## `begin_walk()` arms it afresh at every walk's start, so a retried day is taught again.

## The hint this watcher asks for.
func kind() -> HintKind.Kind:
	return HintKind.Kind.WAY_TO_PARK

## Whether the hint shows every time its moment comes, rather than a few times (`HintLedger`).
func every_time() -> bool:
	return false

## Called by `HintWatch` at the start of every walk, a retry included, with the walk's tutorial
## route (null on a walk that has none): the watcher forgets the last walk and is armed again.
func begin_walk(_route: TutorialRoute) -> void:
	pass

## Whether the hint applies this tick. Overrides pass the frame's own answer.
func asks(_frame: HintFrame) -> bool:
	return false

## Called when this watcher's hint wins and goes up, so it can disarm.
func shown() -> void:
	pass
