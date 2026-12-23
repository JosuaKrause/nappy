class_name SeenThingWatcher
extends HintWatcher
## **A thought about a thing to avoid she has just seen** on her own side (hint `walk_wide`, the sound lines or the
## arrow across the street beside the picture). It asks `SeenThings` for the nearest thing ahead that no thought has spoken for,
## and the thought goes up the first time it is asked: **never at the amber caret**, which the thought
## about a noise used to wait for (inbox #2045 in teal-gecko: "triggering a bubble at orange is way too
## late. the bubble / the routing decision should happen when seeing an obstacle").
##
## **Counted in the ledger under the hint and the thing's row** (`walk_wide/dog_walker`), once a run, so a lost attempt
## gives it back and a retried day teaches again.
## One thing gets one thought: `SeenThings` offers a thing no more once it is spoken for.
##
## **Not while she already does it, and how it comes down early** (inbox #2043 in dappled-hawk): a thing to
## cross for is no longer asked once she is crossing its street or is across it (`HerPlace`: on the carriageway or
## the stripes of its street headed across, or on its far sidewalk; not while she is on the street before the turn
## into it, nor while she walks along her own street through a junction's stripes), and its thought is obsolete then; every thought about a thing is obsolete once the thing is
## behind her or out of her view: a thought never stands for what she cannot see.
##
## **A thing to cross for names its way** (inbox #2393 in jolly-otter): the street it stands on, across to its far sidewalk
## (`FarSidewalk.way_across()`), the slim arrow beside its picture in place of the sound lines, or the U-turn arrow where
## the far sidewalk lies behind the way she walks as the thought goes up (her heading turned 45 degrees or more from
## the street's line, away from the far sidewalk: `FarSidewalk.is_headed_from_the_far_side()`,
## the U-turn arrow being the sign of a way back). Her heading picks the drawing and never the direction. The arrow is
## over (`is_over()`) when crossing is no longer the answer (`SeenThings.is_still_to_cross_for()`), unless she follows
## it: crossing that street toward the far sidewalk or across it. An arrow that has come off stays off for that cloud. *Keep away* names no way and keeps the sound lines.

## The most shows a thing's own row gets in a run.
const ONCE_A_RUN := 1

var _things: SeenThings
var _candidate: SeenThing = null
var _standing: SeenThing = null
## The thing the last thought to cross for spoke for, while its leave to cross lasts (`sent_her_across()`); null for none.
var _leave: SeenThing = null
## Where she stood as that thought went up.
var _leave_from := Vector2.ZERO
## Her place on the tick `asks()` was last called.
var _asked_from := Vector2.ZERO
## Her heading on the tick `asks()` was last called: it picks the arrow's drawing for a thing to cross for.
var _heading := Vector2.DOWN
## Whether the standing thing's arrow has come off as untrue: it stays off until the next `shown()`.
var _came_off := false

## A watcher of what `things` sorts.
func _init(things: SeenThings) -> void:
	_things = things

## Overrides HintWatcher.kind.
func kind() -> HintKind.Kind:
	return HintKind.Kind.WALK_WIDE

## Overrides HintWatcher.begin_walk.
func begin_walk(route: TutorialRoute) -> void:
	_things.begin_walk(route)
	_candidate = null
	_standing = null
	_leave = null
	_came_off = false
	_heading = Vector2.DOWN

## The thing the thought is about, as its thought picture shows it.
##
## Overrides HintWatcher.subject.
func subject() -> ThoughtPicture:
	return _candidate.picture() if _candidate != null else ThoughtPicture.new()

## Overrides HintWatcher.about.
func about() -> StringName:
	return SeenCase.id_of(_standing.case()) if _standing != null else &""

## Overrides HintWatcher.thing.
func thing() -> int:
	return _standing.id() if _standing != null and _standing.is_standing() else 0

## Overrides HintWatcher.called.
func called() -> StringName:
	return _standing.called() if _standing != null else &""

## The hint and the thing's row.
##
## Overrides HintWatcher.counted_as.
func counted_as() -> StringName:
	var hint := HintKind.id_of(kind())
	if _candidate == null:
		return hint
	return StringName("%s/%s" % [hint, _candidate.row()])

## Overrides HintWatcher.shows_a_run.
func shows_a_run() -> int:
	return ONCE_A_RUN

## Overrides HintWatcher.counts_per_thing.
func counts_per_thing() -> bool:
	return true

## For a thing to cross for, the street's way across: a way she walks, or a way back where the far sidewalk lies
## behind the way she walks. None for *keep away*.
##
## Overrides HintWatcher.way.
func way() -> ThoughtWay:
	if _candidate == null or _candidate.case() != SeenCase.Kind.CROSS:
		return ThoughtWay.none()
	var street := _candidate.place().street()
	if street.is_headed_from_the_far_side(_heading):
		return ThoughtWay.back(street.way_across())
	return ThoughtWay.walk(street.way_across())

## Whether the arrow of the standing thing to cross for has stopped being true (and stays off for that cloud: an arrow
## that came off is not one she follows, so stepping onto the road does not put it back): she does not follow it (crossing that
## street toward the far sidewalk, or across it) and crossing is no longer the answer to the thing
## (`SeenThings.is_still_to_cross_for()`). Judges the thing that stands, never the candidate `way()` answers for.
##
## Overrides HintWatcher.is_over.
func is_over(frame: HintFrame) -> bool:
	if _standing == null or _standing.case() != SeenCase.Kind.CROSS:
		return false
	if _came_off:
		return true
	if _standing.place().at(frame) != HerPlace.Kind.ON_HER_SIDE:
		return false
	_came_off = not _things.is_still_to_cross_for(_standing)
	return _came_off

## **Whether she crosses as the last thought to cross told her to** (inbox #2393 in jolly-otter): on the carriageway of
## the street that thing stands on, headed for the far sidewalk. A thought that follows does not undo it: she is not told
## to stay off the road she was told to cross (`UseZebraWatcher`). **The leave is for that one crossing**: it ends once she
## is past the thing, has crossed once or is farther from where the thought went up than a crosswalk is looked for
## (`_end_the_leave()`), so a later step off the curb is her own. Neither the thing walking past her nor that distance
## ends it while she is on her way over.
func sent_her_across(frame: HintFrame) -> bool:
	_end_the_leave(frame)
	return _leave != null and _leave.place().at(frame) == HerPlace.Kind.CROSSING_IT

## Drops the leave to cross once she stands on the far sidewalk of its street, or, while she is not on her way over, once
## its thing is gone or behind her or she is farther from where its thought went up than a crosswalk is looked for:
## the crosswalk she may have walked back to is within that. Asked every tick (`asks()`), and again where the leave is read, which `HintWatch`
## does before it asks this watcher.
func _end_the_leave(frame: HintFrame) -> void:
	if _leave == null:
		return
	var place := _leave.place().at(frame)
	if place == HerPlace.Kind.ACROSS_IT \
			or (place == HerPlace.Kind.ON_HER_SIDE
					and (not _leave.is_standing() or _is_behind(_leave, frame) or _is_out_of_reach(frame))):
		_leave = null

## Overrides HintWatcher.asks.
func asks(frame: HintFrame) -> bool:
	_heading = frame.heading()
	_asked_from = frame.position()
	_end_the_leave(frame)
	_things.look(frame)
	_candidate = _things.nearest()
	return _candidate != null and not _holds(_candidate, frame)

## Whether she is already done with the standing thought's thing, or sees nothing of it any more.
##
## Overrides HintWatcher.is_obsolete.
func is_obsolete(frame: HintFrame) -> bool:
	return _standing != null and (not _things.is_in_sight(_standing) or _holds(_standing, frame))

## Whether she still sees the thing ahead of her on her side of the street, as she had to for the thought to go up.
##
## Overrides HintWatcher.comes_back.
func comes_back(frame: HintFrame) -> bool:
	return not is_obsolete(frame) and _things.is_still_named(_standing)

## Overrides HintWatcher.shown.
func shown() -> void:
	_standing = _candidate
	_came_off = false
	if _standing != null:
		_things.spend(_standing)
		if _standing.case() == SeenCase.Kind.CROSS:
			_leave = _standing
			_leave_from = _asked_from

## Overrides HintWatcher.show_given_back.
func show_given_back() -> void:
	if _standing != null:
		_things.give_back(_standing)

## Whether the thought's test holds: the thing is gone or behind her, she has crossed to the other side of its street, or she
## already crosses the street of a thing to cross for.
func _holds(thing: SeenThing, frame: HintFrame) -> bool:
	if not thing.is_standing():
		return true
	if _is_behind(thing, frame):
		return true
	if thing.case() != SeenCase.Kind.CROSS:
		return thing.place().at(frame) == HerPlace.Kind.ACROSS_IT
	return thing.place().at(frame) != HerPlace.Kind.ON_HER_SIDE

## Whether `thing`, which stands, is behind her along the way it was sorted on.
func _is_behind(thing: SeenThing, frame: HintFrame) -> bool:
	return (thing.event().body_position() - frame.position()).dot(thing.way()) < 0.0

## Whether she is farther from where the thought to cross went up than a crosswalk is looked for.
func _is_out_of_reach(frame: HintFrame) -> bool:
	return not _things.is_within_a_crosswalks_reach(_leave_from, frame.position())
