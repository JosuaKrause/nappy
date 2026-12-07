class_name HintWatcher
extends RefCounted
## **One hint's question**, asked every tick by `HintWatch`: does the hint apply now. A watcher
## keeps its own arming (a hint that applied and is still true does not ask again), is handed only
## what its question needs, and knows no other watcher: the order they win in is `HintWatch`'s list.
##
## `asks()` never changes what the watcher is armed for: a hint that loses to another is neither
## shown nor counted and asks again next tick. `shown()` is called only for the hint that wins.
## `begin_walk()` arms it afresh at every walk's start, so a retried day is taught again.

## The hint this watcher asks for.
func kind() -> HintKind.Kind:
	return HintKind.Kind.WAY_TO_PARK

## **The very thing this hint is about, now**, as the pictures it is shown small as
## (`EventInstance.silhouette()`, `ExcitementSource.silhouette()`), back to front: the barrier she is
## against, the thing under the amber caret, the door in sight. Read the tick the hint applies; empty where the hint has
## no such thing, and its picture is then the one it always has (`HintPictures`).
func subject() -> Array[StringName]:
	return []

## The colour each of `subject()`'s pictures is drawn in in the street, back to front: a crowd
## body's coat or paint on its first layer. Empty where every picture is drawn as it is.
func subject_tints() -> Array[Color]:
	return []

## Whether the hint shows every time its moment comes, rather than a few times (`HintLedger`).
func every_time() -> bool:
	return false

## Called by `HintWatch` at the start of every walk, a retry included, with the walk's tutorial
## route (null on a walk that has none): the watcher forgets the last walk and is armed again.
func begin_walk(_route: TutorialRoute) -> void:
	pass

## **The screen direction this hint's arrow points**: one of up, down, left or right, a way she can
## walk from where she stands, read from the world and never from the way she faces; zero where the
## hint has no arrow, or no direction is true now. Read the tick the hint applies and every tick
## its bubble is up (`HintWatch`). A watcher whose hint is its arrow does not ask while this is zero.
func direction() -> Vector2i:
	return Vector2i.ZERO

## **Whether the arrow this hint's bubble carries has stopped being true**, so that `HintWatch` takes
## the arrow off the cloud that tick (an arrow is true or it is not there) and the bubble becomes
## obsolete. An arrow she is following is true: it stays to the end. Asked each tick only of the
## watcher whose bubble is up (`HintWatch`).
func is_over(_frame: HintFrame) -> bool:
	return false

## **Whether she already does what this hint asks**, so that a bubble standing for it is obsolete:
## `HintWatch` gives it `OBSOLETE_SECONDS` and then lets it fade, never taking it away at once, and
## gives its time back if she stops doing it before the fade begins. Asked each tick only of the
## watcher whose bubble is up (`HintWatch`), after `asks()`, which does not answer true while this
## does: a thought is never put up for a move she is making (inbox #2043 in dappled-hawk). A hint
## that asks no move is never obsolete.
func is_obsolete(_frame: HintFrame) -> bool:
	return false

## Whether the hint applies this tick. Overrides pass the frame's own answer.
func asks(_frame: HintFrame) -> bool:
	return false

## Called when this watcher's hint wins and goes up, so it can disarm.
func shown() -> void:
	pass
