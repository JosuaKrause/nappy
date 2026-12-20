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

## **The very thing this hint is about, now**, as the picture it is shown small as: the barrier she is
## against and the door in sight as the badge draws each (`EventInstance.silhouette()`, over one canvas),
## the thing she has seen ahead as a thought about it shows it (`EventInstance.thought_picture()`). Read
## the tick the hint applies; no parts where the hint has no such thing, and its picture is then the one
## it always has (`HintPictures`).
func subject() -> ThoughtPicture:
	return ThoughtPicture.new()

## Whether the hint shows every time its moment comes, rather than a few times (`HintLedger`).
func every_time() -> bool:
	return false

## The id this hint's shows are counted under in the run's `HintLedger`, and said in the run log: the
## hint's own id, or one that names the thing the thought is about (`walk_wide/dog_walker`), so each
## thing is taught once; a hint with two kinds of thought about one row has an id for each
## (`walk_wide/not_that_way/dog_walker`). Read the tick the hint applies, before `shown()`.
func counted_as() -> StringName:
	return HintKind.id_of(kind())

## How many times the ledger lets `counted_as()` show in a run (`Tuning.HINT_SHOWS_PER_LESSON`, a
## few times for each lesson, unless a hint says otherwise).
func shows_a_run() -> int:
	return Tuning.HINT_SHOWS_PER_LESSON

## Whether this hint's shows are counted under the thing it is about (a row or a case), not under the hint:
## a thing's thought is shown once a run for each thing.
func counts_per_thing() -> bool:
	return false

## **Whether this hint corrects what she does this moment** (pressed against a barrier, off the route, on the
## carriageway away from the stripes), so that it replaces a standing thought at once; any other hint waits
## until the standing thought has stood `HintWatch.STAND_SECONDS`.
func pre_empts() -> bool:
	return false

## **Whether the thought standing now asks no move of her** (a thing to keep off a way she does not go), so that a thought
## that asks a move takes its place at once, not after `HintWatch.STAND_SECONDS`: a thing she has to act on does not wait
## on one she has not.
func stands_asking_no_move() -> bool:
	return false

## Whether this hint, a thought that asks a move, takes the place of a standing thought that asks none at once
## (`stands_asking_no_move()`), as a thing to cross for does. The sidewalk-is-blocked thought does not: it waits its
## second like any thought, so a lesson's *not that way* is not cut short by a body that shuts her sidewalk.
func replaces_one_that_asks_no_move_at_once() -> bool:
	return true

## Whether this hint waits out `HintWatch.REST_SECONDS` after another thought comes down before it goes
## up: a thought that asks no move, which must not follow hard on one that did.
func rests_after_another() -> bool:
	return false

## Whether this hint, where it rests (`rests_after_another()`), rests only after a thought that asks her to cross
## (`is_a_cross_thought()`): the crowding it is kept from is a cross thought's, and after any other thought its moment
## is short and would pass in the rest.
func rests_only_after_a_cross() -> bool:
	return false

## Whether the thought standing now asks her to cross the street (the thing's *cross*, or the sidewalk that is blocked).
func is_a_cross_thought() -> bool:
	return false

## **The case of the thing the standing thought is about** (`SeenCase.id_of()`), which the words are
## chosen by; empty for a hint about no thing seen. Read every tick the bubble is up, after `shown()`.
func about() -> StringName:
	return &""

## The instance id of the node the thing the standing thought is about stands on, zero for a thought
## about no thing. Read every tick the bubble is up, after `shown()`.
func thing() -> int:
	return 0

## **The key of what she calls the thing the standing thought is about** (`ThoughtSpec.called_as()`), which her
## words name it by; empty for a thought about no thing. Read every tick the bubble is up, after `shown()`.
func called() -> StringName:
	return &""

## Called when the show this watcher put up is given back to the ledger (it was replaced, or came down,
## before she could see it), so the watcher may ask for the same moment again.
func show_given_back() -> void:
	pass

## Called by `HintWatch` at the start of every walk, a retry included, with the walk's tutorial
## route (null on a walk that has none): the watcher forgets the last walk and is armed again.
func begin_walk(_route: TutorialRoute) -> void:
	pass

## **The way this hint names for the thing it is asking about now**: one of the four screen directions and how
## she goes it, a way she can walk from where she stands, read from the world and never from the way she faces;
## `ThoughtWay.none()` where the hint names no way or none is true now. **Read the tick the hint applies**
## (`HintWatch`), before `shown()`, and the arrow the cloud carries follows from it until `is_over()` says it
## has stopped being true. A watcher whose hint is its arrow does not ask while this is none. It answers for the
## candidate, the thing it asks about this tick; `is_over()` answers for the one that stands.
func way() -> ThoughtWay:
	return ThoughtWay.none()

## **The step across the street a crosswalk picture shows**, so that its stripes are laid the way its street
## runs on the screen (up or down for a street that runs across it, left or right for one that runs up it);
## zero where the hint shows no crosswalk or none is known. A picture's fact and no arrow's: it names no way.
func across_the_street() -> Vector2i:
	return Vector2i.ZERO

## **Whether the arrow this hint's bubble carries has stopped being true**, so that `HintWatch` takes
## the arrow off the cloud that tick (an arrow is true or it is not there) and the bubble becomes
## obsolete. An arrow she is following is true: it stays to the end. It judges the way that stands, the one
## the cloud carries (`shown()`, or `stands_again()`), never the candidate `way()` answers for. Asked each
## tick only of the watcher whose bubble is up (`HintWatch`).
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

## Called when this watcher's hint wins and goes up, so it can disarm, and the way it stated that tick is the
## one that stands.
func shown() -> void:
	pass

## **Called by `HintWatch` when this watcher's cloud comes down, whatever the reason** (its time, its obsolete second, another
## thought that takes its place, a walk that begins): the one way a watcher that asks again for its own cloud knows it no longer
## stands. A cloud lowered under the exclamation mark is not down: it comes back, and this is not called. A question
## (`is_over()`, `is_obsolete()`) is never how a watcher knows, since it is also asked on the tick a cloud ends early.
func cloud_down() -> void:
	pass

## **Called when this watcher asks again while its own cloud stands** (the same hint, applying once more, as a
## second press into a barrier does). **Answers whether the cloud's way moves with it**: true where the way it states
## now is the one that stands, so that the cloud takes it and `is_over()` judges it from then on (only turn back, whose
## second press is the press the cloud is about; the way to the park, whose watcher asks again for its own cloud each tick it stands so that the cloud carries the route's next step from where she stands); false, the default, where the cloud keeps the way it went up with,
## since the way this watcher states when it asks again is not the one its `is_over()` judges (the wrong way's
## watcher, armed again off the route; a thing seen, which asks about another thing once its own is spent). It
## disarms nothing and counts no show: it is the same cloud.
func stands_again() -> bool:
	return false
