class_name HeadHomeWatcher
extends HintWatcher
## **The walk home**: the first time the baby falls asleep, the bubble holds her thought of turning back
## (inbox #2853 in spotted-squirrel: "we should have a thought bubble the first time the baby falls asleep
## along the lines of she's asleep let's head back home").
##
## **Once in a run, and it waits for its moment**: it asks on every tick the baby sleeps, and its one show is
## counted only once she has seen it and then stays counted through a lost day
## (`stays_through_a_lost_day()`), since the way home is where a day is often lost. A day tried again says it
## only if she never saw it. The run is what the ledger counts: a last nerve spent before day 4 begins the run
## again at day 1 with an empty ledger (`RunCalendar._go_back_to_the_checkpoint()`), and it is said again.
##
## **It comes although she may already be walking home**, and turning home does not end it: it says what
## just happened, not a move to make (the filer's reading of inbox #2853 in spotted-squirrel beside inbox #2043
## in dappled-hawk, open to the player's overturn).
##
## **A walk that starts with the baby asleep asks nothing** (the escape, asleep from the start at every section
## and retry: `DaySpec.starts_with_the_baby_asleep()`), even where she wakes and sleeps again on it: the walk's
## first question settles it. **Nor on her own doorstep**, where the day is won on the same tick she falls
## asleep and there is no way home to head.
##
## The baby stands outside this layer's reach at the time the watchers are built, so the watcher is handed a
## narrow reader of her: `sleeps`, which takes nothing and answers whether she is asleep. `main` binds it.

var _map: CityMap
var _sleeps: Callable
## Whether this walk's first question is still to come, and whether that question found her asleep.
var _is_the_first_question := true
var _is_silent := false

func _init(map: CityMap, sleeps: Callable) -> void:
	_map = map
	_sleeps = sleeps

## Overrides HintWatcher.kind.
func kind() -> HintKind.Kind:
	return HintKind.Kind.HEAD_HOME

## Overrides HintWatcher.shows_a_run.
func shows_a_run() -> int:
	return 1

## Overrides HintWatcher.stays_through_a_lost_day.
func stays_through_a_lost_day() -> bool:
	return true

## Overrides HintWatcher.begin_walk.
func begin_walk(_route: TutorialRoute) -> void:
	_is_the_first_question = true
	_is_silent = false

## Overrides HintWatcher.asks.
func asks(frame: HintFrame) -> bool:
	if _is_silent:
		return false
	var asleep: bool = _sleeps.call()
	if _is_the_first_question:
		_is_the_first_question = false
		_is_silent = asleep
		return false
	return asleep and _map.tile_type_at_world(frame.position()) != GameEnums.TileType.HOME

## Whether she has woken, so that the line is no longer true.
##
## Overrides HintWatcher.is_obsolete.
func is_obsolete(_frame: HintFrame) -> bool:
	return not bool(_sleeps.call())
