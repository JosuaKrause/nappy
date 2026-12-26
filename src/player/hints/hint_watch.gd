class_name HintWatch
extends Node
## **Asks the hints' watchers every tick and puts the winner in the bubble over her**
## (`ThoughtBubble`): "a bubble over the mother holding an icon, no words", a few times per lesson
## at the moment it applies (curly-moose #819). One bubble at a time, the watchers' order being the
## priority (`SimulationBuilder` lists them): a hint that loses is neither shown nor counted, so it
## keeps its shows for a moment it wins, and **a higher hint that comes to apply replaces a lower one
## that is up once that one has stood `STAND_SECONDS`, or at once when the higher one pre-empts**
## (`HintWatcher.pre_empts()`: turn back, back to route and the crosswalk, which correct what she does now).
## **The exclamation mark wins over every bubble**: while it is up the bubble waits, since the mark is the only cue that gives an instruction about danger (**cues**), and one about a thing in the street that could no longer go up when the mark comes down (she no longer sees its thing, or does what it asks: `HintWatcher.comes_back()`) does not come back; a thought about her or the way does. A show is
## counted in the run's `HintLedger` and said in the run log.
##
## **What the cloud says is reported through one place** (`_raise_the_bubble()` and
## `_lower_the_bubble()`), so the cloud and the report cannot drift apart: `EventBus.thought_put_up`
## carries the hint's id and the arrow's direction whenever either changes, `thought_taken_down`
## when the cloud comes down. The HUD says the same thought in words (`HintWords`); the cloud holds
## none. A replacement reports the new hint going up and no coming down between.
##
## **Each walk begins afresh** (`begin_walk()`, from the day director with the walk's tutorial
## route): every watcher is armed again and a bubble the last walk left up comes down, so a retried
## day is taught again and nothing of yesterday's route is asked about today. **The bubble is the
## watch's**, handed to it (`setup()`), stood over her while the watch has her and freed with the
## watch.
##
## **A bubble leaves by fading, never by a cut** (inbox #2043 in dappled-hawk: "it shouldn't abruptly go
## away but after like a second obsolete bubbles can go away"). When the showing watcher says she
## already does what the bubble asks (`HintWatcher.is_obsolete()`), or that the arrow it carries has
## stopped being true (`is_over()`: the arrow comes off the cloud that tick, an arrow being true or
## not there), the bubble's time left becomes at most `OBSOLETE_SECONDS`; if she stops doing it before the
## fade begins, the bubble has its time back. **The last `FADE_SECONDS` of any bubble's time, timed out
## or obsolete, the cloud fades** (`ThoughtBubble.fade_to()`) and her words with it
## (`EventBus.thought_leaving`); once the fade has begun the bubble is gone whatever she does.
## A higher hint that pre-empts still replaces a fading bubble at once, any other hint once the bubble has stood
## `STAND_SECONDS` (a bubble obsolete at 0.1 s fades from 0.7 s to 1.1 s, and in that time such a hint waits), and
## the exclamation mark still hides it.
##
## **A show she barely saw is not counted**: a bubble that had stood less than `COUNTED_AFTER_SECONDS`
## when it was replaced by a higher hint, or when it became obsolete (judged at that moment, since
## its obsolete second keeps it up past the count), gives its show back to the ledger. A bubble that
## flashes (she turns at once from a barrier a step from the junction it opens from, or the way-back bubble is
## replaced a tick later by the crosswalk's, which pre-empts) leaves the lesson its three shows.
##
## **A lesson whose show stays counted through a lost day** (`HintWatcher.stays_through_a_lost_day()`) is
## counted the other way round: nothing as its bubble goes up, and its show once the bubble has stood that
## second without having become obsolete, so that nothing she barely saw, a walk that ends inside the second
## included, is ever left in the count.

## How long a bubble stays up, in seconds.
const SHOW_SECONDS := 4.0
## How long, in seconds, a standing bubble stands before another thought replaces it, unless the new one
## pre-empts (`HintWatcher.pre_empts()`): a thought that is replaced within a fraction of a second is the flood the
## player warned of (inbox #2040 in dappled-hawk). The waiting thought is asked every tick and goes up when the second
## is over if it still holds.
const STAND_SECONDS := 1.0
## How long, in seconds, a bubble its watcher takes down early must have stood to count as a show.
const COUNTED_AFTER_SECONDS := 1.0
## How long, in seconds, a bubble stands once it is obsolete: she does what it asks, or the arrow it
## carries is no longer true.
const OBSOLETE_SECONDS := 1.0
## How long, in seconds, the end of every bubble's time is a fade.
const FADE_SECONDS := 0.4

var _ledger: HintLedger
var _pictures: HintPictures
var _signs: HintSigns
var _watchers: Array[HintWatcher] = []
var _trace := RunTrace.new()
var _player: Stroller = null
var _bubble: ThoughtBubble = null
var _showing: HintWatcher = null
## The picture and the sign the winner of this tick has, and the ones the bubble stands with now.
var _winning_picture: HintPicture = null
var _winning_sign: HintSign = null
var _winning_way := ThoughtWay.none()
## The way the standing watcher states this tick when it asks again while its cloud stands, null when it does not.
var _standing_asks_again: ThoughtWay = null
var _shown_picture: HintPicture = null
var _shown_sign: HintSign = null
## Whether the showing bubble is lowered under the exclamation mark.
var _waits_under_the_mark := false
## The way the showing watcher stated as the cloud went up, or the one it stated when it asked again
## under its own cloud, and the direction and manner its arrow has now: the way's while the watcher says it is
## true, none once it has stopped being.
var _shown_way := ThoughtWay.none()
var _shown_direction := Vector2i.ZERO
var _shown_manner := ThoughtWay.Manner.NONE
var _show_seconds := SHOW_SECONDS
var _counted_after := COUNTED_AFTER_SECONDS
var _obsolete_seconds := OBSOLETE_SECONDS
var _fade_seconds := FADE_SECONDS
var _left := 0.0
## How long the showing bubble has been obsolete, in seconds; negative while it is not.
var _obsolete_for := -1.0
## How long the showing bubble had stood when it last became obsolete, in seconds.
var _stood_when_obsolete := 0.0
## Whether the fade of the showing bubble has been reported (`EventBus.thought_leaving`).
var _leaving_reported := false
## The signals the watch reports the cloud on (`EventBus`'s script), so the bus it is handed has a
## class.
const _BUS := preload("res://src/autoload/event_bus.gd")
## The bus the cloud is reported on, handed in by `use_bus()`; none reports nothing.
var _bus: _BUS = null
## The hint, the arrow direction, the case and the thing last reported as standing, `&""` and zero while the
## cloud is down.
var _reported := &""
var _reported_direction := Vector2i.ZERO
var _reported_about := &""
var _reported_thing := 0
var _reported_called := &""
## The id the showing bubble's show is counted under in the ledger (`HintWatcher.counted_as()`).
var _counted := &""
## Whether the showing bubble's show is in the ledger: from the moment it goes up, or, for a lesson whose
## show stays through a lost day, from the moment she has seen it.
var _is_counted := false

## Hands the watch the bus it reports what the cloud says on.
func use_bus(bus: _BUS) -> void:
	_bus = bus

## Hands the watch the run's trace its shows are said in.
func equip(trace: RunTrace) -> void:
	_trace = trace

## Hands the watch the ledger it counts in, the watchers it asks, highest priority first, the
## pictures their hints show (`HintPictures`), the signs they carry beside them (`HintSigns`), the
## bubble it draws in, how long a bubble stays up, how long one its watcher takes down early must
## have stood to count as a show, how long an obsolete bubble stands, and how long a bubble's end
## fades.
func setup(ledger: HintLedger, watchers: Array[HintWatcher], pictures: HintPictures,
		signs: HintSigns, bubble: ThoughtBubble, show_seconds := SHOW_SECONDS,
		counted_after := COUNTED_AFTER_SECONDS, obsolete_seconds := OBSOLETE_SECONDS,
		fade_seconds := FADE_SECONDS) -> void:
	_ledger = ledger
	_watchers = watchers
	_pictures = pictures
	_signs = signs
	_bubble = bubble
	_show_seconds = show_seconds
	_counted_after = counted_after
	_obsolete_seconds = obsolete_seconds
	_fade_seconds = fade_seconds

## Starts a walk: every watcher armed afresh with the walk's tutorial route (null for none), and
## the bubble down, and the shows each hint has left said in the run log. The day director calls it at
## each walk's start, a retry included.
func begin_walk(route: TutorialRoute) -> void:
	for watcher in _watchers:
		watcher.begin_walk(route)
	_take_down()
	_trace.note("plan", "hint shows left: %s" % _shows_left_summary())

## Has every watcher work out now what its first question of the walk needs, the day being planned.
func get_ready() -> void:
	for watcher in _watchers:
		watcher.get_ready()

## What each watcher's hint has left to show, in the watchers' order: a number of shows for a hint the
## ledger limits (`Tuning.HINT_SHOWS_PER_LESSON`), `every time` for one that shows whenever it applies, and
## for a hint counted per thing (a row or a case) what is spent so far (`walk_wide spent dog_walker 1`,
## `spent none` for nothing yet).
func _shows_left_summary() -> String:
	var parts: Array[String] = []
	var listed := {}
	for watcher in _watchers:
		var id := HintKind.id_of(watcher.kind())
		if listed.has(id):
			continue
		listed[id] = true
		if watcher.counts_per_thing():
			parts.append("%s %s" % [id, _spent_under(id)])
		else:
			parts.append("%s %s" % [id, "every time" if watcher.every_time()
					else str(_ledger.shows_left(id, watcher.shows_a_run()))])
	return ", ".join(parts)

func _spent_under(hint: StringName) -> String:
	var spent := _ledger.shown_under(hint)
	if spent.is_empty():
		return "spent none"
	var names: Array[String] = []
	for thing in spent:
		names.append("%s %d" % [thing, spent[thing]])
	names.sort()
	return "spent " + ", ".join(names)

## Hands the watch her, and stands the bubble over her head. Called each time she walks the world;
## the same her again changes nothing.
func use_player(player: Stroller) -> void:
	_player = player
	if _bubble == null or player == null:
		return
	var parent := _bubble.get_parent()
	if parent == player:
		return
	if parent != null:
		parent.remove_child(_bubble)
	player.add_child(_bubble)

func _exit_tree() -> void:
	_report_down()
	if is_instance_valid(_bubble):
		_bubble.queue_free()

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_bubble) and not _bubble.is_inside_tree():
		_bubble.free()

func _physics_process(delta: float) -> void:
	if _player == null or _bubble == null:
		return
	var frame := HintFrame.new(_player.global_position, _player.facing_direction(), delta,
			_player.steering_direction() != Vector2.ZERO, _player.is_led())
	var winner := _asked_in_order(frame)
	_follow_its_own_new_ask()
	if _player.alert_level() != Stroller.Alert.NONE:
		_lower_the_bubble()
		_waits_under_the_mark = _showing != null
		return
	if _waits_under_the_mark:
		_waits_under_the_mark = false
		if not _showing.comes_back(frame):
			if _showing.is_obsolete(frame):
				_stood_when_obsolete = _show_seconds - _left
				_end_early()
			else:
				_give_back_if_barely_seen("withheld")
				_take_down()
			return
	if _showing != null and (winner == null or _rank(winner) >= _rank(_showing) or _must_wait_for_the_standing(winner)):
		_keep_showing(frame)
		return
	if winner != null:
		_put_up(winner)

## The standing watcher asked again this tick (the same hint applying once more under its own cloud, a second
## press into a barrier): it is told, and where it answers that the cloud's way moves with its asking
## (`HintWatcher.stands_again()`), the cloud carries the way it states now and the watcher's `is_over()` judges that
## way. Any other watcher's cloud keeps the way it went up with, since the way such a watcher states when it asks
## again is not the one it judges. Run before the exclamation mark's return, so a press that completes under the
## mark is not lost. The cloud is the same one: its picture, its show and its time stand.
func _follow_its_own_new_ask() -> void:
	if _standing_asks_again == null:
		return
	if _showing.stands_again():
		_shown_way = _standing_asks_again

## The first watcher whose hint applies this tick, has shows left and has a picture to show, or
## null; its picture, its way and the sign that follows from it are held as `_winning_picture`,
## `_winning_way` and `_winning_sign`. A hint with no
## picture to show (the ground it shows is not there) is neither shown nor counted, and leaves the
## bubble to the hints below it.
## Every watcher is asked each tick, so a watcher that tracks the moment (the time she has been off
## the route) keeps its own count.
func _asked_in_order(frame: HintFrame) -> HintWatcher:
	var winner: HintWatcher = null
	_winning_picture = null
	_winning_sign = null
	_winning_way = ThoughtWay.none()
	_standing_asks_again = null
	for watcher in _watchers:
		var applies := watcher.asks(frame)
		if applies and watcher == _showing:
			_standing_asks_again = watcher.way()
		if applies and winner == null and _has_shows_left(watcher):
			var picture := _pictures.of(watcher.kind(), watcher.subject(), watcher.across_the_street())
			if picture != null:
				winner = watcher
				_winning_picture = picture
				_winning_way = watcher.way()
				_winning_sign = _signs.of(watcher.kind(), _winning_way)
	return winner

## Whether the standing bubble has stood less than `STAND_SECONDS` and `winner` does not pre-empt it.
func _must_wait_for_the_standing(winner: HintWatcher) -> bool:
	return not winner.pre_empts() and _show_seconds - _left < STAND_SECONDS

func _rank(watcher: HintWatcher) -> int:
	return _watchers.find(watcher)

func _has_shows_left(watcher: HintWatcher) -> bool:
	return watcher.every_time() or _ledger.has_shows_left(watcher.counted_as(), watcher.shows_a_run())

func _put_up(watcher: HintWatcher) -> void:
	if _showing != null:
		_give_back_if_barely_seen("replaced")
		_showing.cloud_down()
	var id := HintKind.id_of(watcher.kind())
	var counted := watcher.counted_as()
	_is_counted = not watcher.stays_through_a_lost_day()
	var shows := _ledger.record_show(counted) if _is_counted else 0
	watcher.shown()
	_counted = counted
	_showing = watcher
	_left = _show_seconds
	_obsolete_for = -1.0
	_leaving_reported = false
	_shown_picture = _winning_picture
	_shown_sign = _winning_sign
	_shown_way = _winning_way
	_shown_direction = _shown_way.direction()
	_shown_manner = _shown_way.manner()
	_raise_the_bubble()
	var about := watcher.about()
	_trace.note("cue", "thought bubble: %s (%s)%s" % [counted,
			"show %d" % shows if _is_counted else "counted once seen",
			"" if about == &"" else ", case %s" % about])

## Stands the bubble on: down when its time is out or, once it is obsolete, its second is; with the
## arrow of the way it stands with, kept until the watcher says it is untrue and off while it does, the
## same picture; fading over the last `_fade_seconds` of its time. The way is not read again under the
## cloud, bar the one thing its own watcher asking again says (`_follow_its_own_new_ask()`): an arrow she
## is following stays to the end, and one that stopped being true was not re-pointed (**cues**).
func _keep_showing(frame: HintFrame) -> void:
	_left -= frame.delta()
	if _left <= 0.0:
		_take_down()
		return
	var arrow_untrue := _showing.is_over(frame)
	_follow_the_obsolescence(arrow_untrue or _showing.is_obsolete(frame), frame.delta())
	_count_once_seen()
	var left := _time_left()
	if left <= 0.0:
		_end_early()
		return
	var way := ThoughtWay.none() if arrow_untrue else _shown_way
	if way.direction() != _shown_direction or way.manner() != _shown_manner:
		_shown_direction = way.direction()
		_shown_manner = way.manner()
		_shown_sign = _signs.of(_showing.kind(), way)
	_raise_the_bubble()
	_fade(left)

## Counts the show of a lesson that is counted only once seen, when its bubble has stood
## `_counted_after` seconds; one that became obsolete first is not seen, unless it stops being
## obsolete again.
func _count_once_seen() -> void:
	if _is_counted or _obsolete_for >= 0.0 or _show_seconds - _left < _counted_after:
		return
	_is_counted = true
	var shows := _ledger.record_show(_counted, true)
	_trace.note("cue", "thought bubble: %s seen (show %d)" % [_counted, shows])

## Starts the bubble's obsolete second when she does what it asks, gives its time back when she stops
## doing it before the fade has begun, and counts the second on.
func _follow_the_obsolescence(obsolete: bool, seconds: float) -> void:
	if _obsolete_for >= 0.0:
		if not obsolete and _obsolete_seconds - _obsolete_for > _fade_seconds:
			_obsolete_for = -1.0
		else:
			_obsolete_for += seconds
	elif obsolete:
		_obsolete_for = 0.0
		_stood_when_obsolete = _show_seconds - _left
		_trace.note("cue", "thought bubble: %s obsolete after %.2f s" % [
				HintKind.id_of(_showing.kind()), _show_seconds - _left])

## How long the showing bubble has left: its show's time, or its obsolete second's if that is less.
func _time_left() -> float:
	if _obsolete_for < 0.0:
		return _left
	return minf(_left, _obsolete_seconds - _obsolete_for)

## Fades the cloud over the last `_fade_seconds` of its `left`, and says once that it is leaving.
func _fade(left: float) -> void:
	if left > _fade_seconds:
		return
	_bubble.fade_to(left / _fade_seconds)
	if _leaving_reported:
		return
	_leaving_reported = true
	if is_instance_valid(_bus):
		_bus.thought_leaving.emit(left)

## Takes down a bubble whose obsolete second is out; one that had not stood `_counted_after` seconds
## when it became obsolete refunds its show in the ledger, so that the walk home's dog walker is taught again, but is not
## given back to its watcher: she did what the thought asked, and the thing is not offered again.
func _end_early() -> void:
	if _stood_when_obsolete < _counted_after:
		_trace.note("cue", "thought bubble: %s taken down after %.2f s, %s" % [_counted, _stood_when_obsolete,
				"its show given back" if _is_counted else "not counted"])
		_give_the_show_back()
	_take_down()

## Gives the showing bubble's show back to the ledger, and its thing back to its watcher, if it goes before it has stood
## `_counted_after` seconds: a higher hint replaces it, or it does not come back from under the exclamation mark. The run
## log says so and `how` it went.
func _give_back_if_barely_seen(how: String) -> void:
	var stood := _show_seconds - _left
	if stood >= _counted_after:
		return
	_trace.note("cue", "thought bubble: %s %s after %.2f s, %s" % [_counted, how, stood,
			"its show given back" if _is_counted else "not counted"])
	_give_the_show_back()
	_showing.show_given_back()

## Refunds the showing bubble's show where it is in the ledger: one not counted yet has nothing to give back.
func _give_the_show_back() -> void:
	if _is_counted:
		_ledger.refund_show(_counted)

func _take_down() -> void:
	if _showing != null:
		_showing.cloud_down()
	_showing = null
	_waits_under_the_mark = false
	_obsolete_for = -1.0
	_shown_picture = null
	_shown_sign = null
	_shown_way = ThoughtWay.none()
	_shown_direction = Vector2i.ZERO
	_shown_manner = ThoughtWay.Manner.NONE
	_lower_the_bubble()

## Stands the showing hint's picture and sign in the bubble and reports the hint and its arrow's
## direction if either is not what was last reported.
func _raise_the_bubble() -> void:
	_bubble.put_up(_shown_picture, _shown_sign)
	var id := HintKind.id_of(_showing.kind())
	var about := _showing.about()
	var thing := _showing.thing()
	var called := _showing.called()
	if id == _reported and _shown_direction == _reported_direction and about == _reported_about \
			and thing == _reported_thing and called == _reported_called:
		return
	_reported = id
	_reported_direction = _shown_direction
	_reported_about = about
	_reported_thing = thing
	_reported_called = called
	if is_instance_valid(_bus):
		_bus.thought_put_up.emit(id, _shown_direction, about, thing, called)

## Takes the bubble down and reports it, unless no cloud was reported standing.
func _lower_the_bubble() -> void:
	if is_instance_valid(_bubble):
		_bubble.take_down()
	_report_down()

func _report_down() -> void:
	if _reported == &"":
		return
	_reported = &""
	_reported_direction = Vector2i.ZERO
	_reported_about = &""
	_reported_thing = 0
	_reported_called = &""
	_leaving_reported = false
	if is_instance_valid(_bus):
		_bus.thought_taken_down.emit()
