class_name SeenThingWatcher
extends HintWatcher
## **A thought about a thing she has just seen**, one class and three instances by configuration
## (`SimulationBuilder`): a thing to avoid on her own sidewalk and one to avoid elsewhere (hint
## `walk_wide`, the sound lines beside the picture), and a harmless one (hint `walk_past`, the picture
## alone). It asks `SeenThings` for the nearest thing ahead in its cases that no thought has spoken for,
## and the thought goes up the first time it is asked: **never at the amber caret**, which the thought
## about a noise used to wait for (inbox #2045 in teal-gecko: "triggering a bubble at orange is way too
## late. the bubble / the routing decision should happen when seeing an obstacle").
##
## **Counted in the ledger three ways**, so a lost attempt gives it back and a retried day teaches again: a
## thing she passes under the hint and the thing's row (`walk_wide/dog_walker`), once a run; a thing *not that
## way* under its own id (`walk_wide/not_that_way/dog_walker`), once a run apart from the row's passing thought, so
## a second thing of the row, to cross for or keep away from, still gets its thought; and *fine, quiet* under its
## case, three a run (`Tuning.HINT_SHOWS_PER_LESSON`), since a scaffold, a skip and a van are one lesson
## (the plan's section 3.4). One thing still gets one thought: `SeenThings` offers a thing no more once it is spoken for.
##
## **Not while she already does it, and how it comes down early** (inbox #2043 in dappled-hawk): a thing to
## cross for is no longer asked once she is crossing its street or is across it (`HerPlace`: on the carriageway or
## the stripes of its street headed across, or on its far sidewalk; not while she is on the street before the turn
## into it, nor while she walks along her own street through a junction's stripes), and its thought is obsolete then; the cross and keep-away thoughts are obsolete once the thing is behind her.
## *Not that way* and the harmless thoughts stand their time: they ask no move.
##
## **A thing to cross for names its way** (inbox #2393 in jolly-otter): the street it stands on, across to its far sidewalk
## (`FarSidewalk.way_across()`), the slim arrow beside its picture in place of the sound lines, or the U-turn arrow where
## the far sidewalk lies behind the way she walks as the thought goes up (her heading turned more than 45 degrees from
## the street's line, away from the far sidewalk: `FarSidewalk.is_headed_from_the_far_side()`,
## the U-turn arrow being the sign of a way back). Her heading picks the drawing and never the direction. The arrow is
## over (`is_over()`) when crossing is no longer the answer (`SeenThings.is_still_to_cross_for()`), unless she follows
## it: crossing that street toward the far sidewalk or across it. An arrow that has come off stays off for that cloud. The other cases name no way and keep the sound lines
## or the picture alone.

## The most shows a thing's own row gets in a run.
const ONCE_A_RUN := 1

var _things: SeenThings
var _hint := HintKind.Kind.WALK_WIDE
var _cases: Array[SeenCase.Kind] = []
var _where := SeenThings.Where.ANYWHERE
var _candidate: SeenThing = null
var _standing: SeenThing = null
## Her heading on the tick `asks()` was last called: it picks the arrow's drawing for a thing to cross for.
var _heading := Vector2.DOWN
## Whether the standing thing's arrow has come off as untrue: it stays off until the next `shown()`.
var _came_off := false

## A watcher for `hint` about the things of `cases` standing `where`.
func _init(things: SeenThings, hint: HintKind.Kind, cases: Array[SeenCase.Kind],
		where: SeenThings.Where) -> void:
	_things = things
	_hint = hint
	_cases = cases
	_where = where

## Overrides HintWatcher.kind.
func kind() -> HintKind.Kind:
	return _hint

## Overrides HintWatcher.begin_walk.
func begin_walk(route: TutorialRoute) -> void:
	_things.begin_walk(route)
	_candidate = null
	_standing = null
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

## The hint and the thing's row; the hint, the case and the row for a thing *not that way*; the hint and the
## case for *fine, quiet*.
##
## Overrides HintWatcher.counted_as.
func counted_as() -> StringName:
	var hint := HintKind.id_of(_hint)
	if _candidate == null:
		return hint
	if _candidate.case() == SeenCase.Kind.FINE_QUIET:
		return StringName("%s/%s" % [hint, SeenCase.id_of(_candidate.case())])
	if _candidate.case() == SeenCase.Kind.NOT_THAT_WAY:
		return StringName("%s/%s/%s" % [hint, SeenCase.id_of(_candidate.case()), _candidate.row()])
	return StringName("%s/%s" % [hint, _candidate.row()])

## Overrides HintWatcher.shows_a_run.
func shows_a_run() -> int:
	if _candidate != null and _candidate.case() == SeenCase.Kind.FINE_QUIET:
		return Tuning.HINT_SHOWS_PER_LESSON
	return ONCE_A_RUN

## Overrides HintWatcher.counts_per_thing.
func counts_per_thing() -> bool:
	return true

## A harmless thought and a *not that way* one wait for the quiet after another: neither asks a move, and neither is
## put up hard on the heels of a lesson.
##
## Overrides HintWatcher.rests_after_another.
func rests_after_another() -> bool:
	return _hint == HintKind.Kind.WALK_PAST \
			or (_candidate != null and _candidate.case() == SeenCase.Kind.NOT_THAT_WAY)

## A *not that way* thought rests only after a thought that asks her to cross: the crowding is the cross thought's, and
## after another thought its moment is short.
##
## Overrides HintWatcher.rests_only_after_a_cross.
func rests_only_after_a_cross() -> bool:
	return _candidate != null and _candidate.case() == SeenCase.Kind.NOT_THAT_WAY

## Whether the thought standing is a thing to cross for.
##
## Overrides HintWatcher.is_a_cross_thought.
func is_a_cross_thought() -> bool:
	return _standing != null and _standing.case() == SeenCase.Kind.CROSS

## Whether the thought standing is *not that way*, which asks no move.
##
## Overrides HintWatcher.stands_asking_no_move.
func stands_asking_no_move() -> bool:
	return _standing != null and _standing.case() == SeenCase.Kind.NOT_THAT_WAY

## For a thing to cross for, the street's way across: a way she walks, or a way back where the far sidewalk lies
## behind the way she walks. None for every other case.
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

## Overrides HintWatcher.asks.
func asks(frame: HintFrame) -> bool:
	_heading = frame.heading()
	_things.look(frame)
	_candidate = _things.nearest(_cases, _where)
	return _candidate != null and not _holds(_candidate, frame)

## Whether she is already done with the standing thought's thing.
##
## Overrides HintWatcher.is_obsolete.
func is_obsolete(frame: HintFrame) -> bool:
	if _standing == null:
		return false
	if not _standing.is_standing():
		return true
	return _holds(_standing, frame)

## Overrides HintWatcher.shown.
func shown() -> void:
	_standing = _candidate
	_came_off = false
	if _standing != null:
		_things.spend(_standing)

## Overrides HintWatcher.show_given_back.
func show_given_back() -> void:
	if _standing != null:
		_things.give_back(_standing)

## Whether the thought's test holds: for a case that asks a move, she already makes it or the thing
## is behind her; for one that asks none, never.
func _holds(thing: SeenThing, frame: HintFrame) -> bool:
	var kind := thing.case()
	if not SeenCase.ends_behind_her(kind):
		return false
	if not thing.is_standing():
		return true
	var to_it := thing.event().body_position() - frame.position()
	if to_it.dot(thing.way()) < 0.0:
		return true
	if kind != SeenCase.Kind.CROSS:
		return false
	return thing.place().at(frame) != HerPlace.Kind.ON_HER_SIDE
