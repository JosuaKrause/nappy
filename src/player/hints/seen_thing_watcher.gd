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
## **Counted in the ledger under the hint and the thing's row** (`walk_wide/dog_walker`), once a run, so a
## lost attempt gives it back and a retried day teaches again; *fine, quiet* is counted under its case,
## three a run (`Tuning.HINT_SHOWS_PER_LESSON`), since a scaffold, a skip and a van are one lesson
## (the plan's section 3.4).
##
## **Not while she already does it, and how it comes down early** (inbox #2043 in dappled-hawk): a thing to
## cross for is no longer asked once she is on the carriageway or has crossed, and its thought is
## obsolete then; the cross, between and keep-away thoughts are obsolete once the thing is behind her.
## *Not that way* and the harmless thoughts stand their time: they ask no move.

## The most shows a thing's own row gets in a run.
const ONCE_A_RUN := 1
## How far across the street the thing must stand from her for her to be across from it: the far
## sidewalk's middle is 128 px from her own.
const ACROSS_PX := 96.0

var _things: SeenThings
var _map: CityMap
var _hint := HintKind.Kind.WALK_WIDE
var _cases: Array[SeenCase.Kind] = []
var _where := SeenThings.Where.ANYWHERE
var _candidate: SeenThing = null
var _standing: SeenThing = null

## A watcher for `hint` about the things of `cases` standing `where`.
func _init(things: SeenThings, map: CityMap, hint: HintKind.Kind, cases: Array[SeenCase.Kind],
		where: SeenThings.Where) -> void:
	_things = things
	_map = map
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

## The thing the thought is about, as it is shown small.
##
## Overrides HintWatcher.subject.
func subject() -> Array[StringName]:
	return _candidate.silhouette() if _candidate != null else []

## Overrides HintWatcher.about.
func about() -> StringName:
	return SeenCase.id_of(_standing.case()) if _standing != null else &""

## Overrides HintWatcher.thing.
func thing() -> int:
	return _standing.id() if _standing != null and _standing.is_standing() else 0

## The hint and the thing's row, or the case for *fine, quiet*.
##
## Overrides HintWatcher.counted_as.
func counted_as() -> StringName:
	var hint := HintKind.id_of(_hint)
	if _candidate == null:
		return hint
	if _candidate.case() == SeenCase.Kind.FINE_QUIET:
		return StringName("%s/%s" % [hint, SeenCase.id_of(_candidate.case())])
	return StringName("%s/%s" % [hint, _candidate.row()])

## Overrides HintWatcher.shows_a_run.
func shows_a_run() -> int:
	if _candidate != null and _candidate.case() == SeenCase.Kind.FINE_QUIET:
		return Tuning.HINT_SHOWS_PER_LESSON
	return ONCE_A_RUN

## Overrides HintWatcher.counts_per_thing.
func counts_per_thing() -> bool:
	return true

## A harmless thought waits for the quiet after another.
##
## Overrides HintWatcher.rests_after_another.
func rests_after_another() -> bool:
	return _hint == HintKind.Kind.WALK_PAST

## Overrides HintWatcher.asks.
func asks(frame: HintFrame) -> bool:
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
	if _map.is_carriageway(_map.world_to_tile(frame.position())):
		return true
	return absf(to_it.dot(thing.way().orthogonal())) > ACROSS_PX
