class_name HeadHomeWatcher
extends HintWatcher
## **The walk home**: the first time the baby falls asleep, the bubble holds her thought of turning back
## (inbox #2853 in spotted-squirrel: "we should have a thought bubble the first time the baby falls asleep
## along the lines of she's asleep let's head back home"), as a symbol for home and an arrow (inbox #2871:
## "instead of repeating the stroller with zzz in the bubble put a home symbol and an arrow").
##
## **The arrow points the next step of her way home on foot from where she stands** (`WayHome`), the slim one, or the
## U-turn one where that step lies behind the way she faces (`ThoughtWay.going()`), and **it is there only where
## following it is right**: anywhere else the symbol stands alone, since an arrow that sends her into the road or
## against a barrier is undone by her next thought. The standing cloud takes the step anew each tick, so the arrow
## turns with the way, goes the tick it would be wrong and comes back once it is right again, but never before the
## symbol has stood alone for `HintWatch.STAND_SECONDS`, so that neither flickers. A step that is still true is kept,
## so the arrow of an open park does not go back and forth between two ways equally short. **The arrow says what to do
## from where she faces now**: the U-turn while the step lies behind her, the slim one once she has turned to it, each
## with the hold of `ThoughtWay.going()`.
##
## **Once in a run, and it waits for its moment**: it asks on every tick the baby sleeps, and its one show is
## counted only once she has seen it and then stays counted through a lost day
## (`stays_through_a_lost_day()`), since the way home is where a day is often lost. A day tried again says it
## only if she never saw it. The run is what the ledger counts: a last nerve spent before day 4 begins the run
## again at day 1 with an empty ledger (`RunCalendar._go_back_to_the_checkpoint()`), and it is said again.
##
## **It comes although she may already be walking home**, and turning home does not end it: it says what
## just happened, and its arrow then points ahead of her (the filer's reading of inbox #2853 in spotted-squirrel
## beside inbox #2043 in dappled-hawk, open to the player's overturn).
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
var _home: WayHome
## Whether this walk's first question is still to come, and whether that question found her asleep.
var _is_the_first_question := true
var _is_silent := false
## Where she stood and her heading as of the last tick this watcher was asked.
var _at := Vector2.ZERO
var _heading := Vector2.ZERO
## Whether she was steering herself then.
var _is_walking := false
## Whether this watcher's cloud stands, and the way its arrow says, none for no arrow.
var _stands := false
var _standing := ThoughtWay.none()
## How long the standing cloud's symbol has stood alone, in seconds.
var _alone_for := 0.0

func _init(map: CityMap, sleeps: Callable, home: WayHome) -> void:
	_map = map
	_sleeps = sleeps
	_home = home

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
	_home.begin_walk()
	cloud_down()

## Overrides HintWatcher.get_ready.
func get_ready() -> void:
	_home.get_ready()

## The next step of her way home from where she stood when last asked; none where walking on that way is not right, and
## while the symbol has not yet stood alone for its second.
##
## Overrides HintWatcher.way.
func way() -> ThoughtWay:
	var now := _way_now()
	if _stands:
		_stand(now)
	return now

func _stand(now: ThoughtWay) -> void:
	if now.is_none() and not _standing.is_none():
		_alone_for = 0.0
	_standing = now

## The way home from where she stands and faces as last asked, holding to what a standing arrow says.
func _way_now() -> ThoughtWay:
	var step := _home.toward(_at, _heading, _standing.direction(), _is_walking)
	if _stands and _standing.is_none() and _alone_for < HintWatch.STAND_SECONDS:
		return ThoughtWay.none()
	return ThoughtWay.going(step, _heading, _standing)

## Overrides HintWatcher.asks.
func asks(frame: HintFrame) -> bool:
	_at = frame.position()
	_alone_for += frame.delta()
	_heading = frame.heading()
	_is_walking = frame.is_walking()
	_home.carry_on()
	if _is_silent:
		return false
	var asleep: bool = _sleeps.call()
	if _is_the_first_question:
		_is_the_first_question = false
		_is_silent = asleep
		return false
	return asleep and _map.tile_type_at_world(frame.position()) != GameEnums.TileType.HOME

## Overrides HintWatcher.shown.
func shown() -> void:
	_standing = _way_now()
	_stands = true
	_alone_for = 0.0

## Overrides HintWatcher.cloud_down.
func cloud_down() -> void:
	_stands = false
	_standing = ThoughtWay.none()

## The standing cloud's arrow is the next step from where she stands now, not from where it went up.
##
## Overrides HintWatcher.stands_again.
func stands_again() -> bool:
	return true

## Whether the arrow says another thing than her way home from where she stands and faces, which happens only in
## the second the cloud has left once she has woken: while the baby sleeps the cloud takes each tick's way
## (`stands_again()`).
##
## Overrides HintWatcher.is_over.
func is_over(_frame: HintFrame) -> bool:
	if _standing.is_none():
		return false
	var now := _way_now()
	return now.direction() != _standing.direction() or now.manner() != _standing.manner()

## Whether she has woken, so that the line is no longer true.
##
## Overrides HintWatcher.is_obsolete.
func is_obsolete(_frame: HintFrame) -> bool:
	return not bool(_sleeps.call())
