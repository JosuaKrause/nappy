class_name RoomAsk
extends SteppedWork
## **The day's rules asked of one candidate, under way** (`StreetInvalidation.begin_room()`): the
## room it has among what the walk has placed, or `-INF` where a rule refuses it (`room()`, once
## `is_done()`), and whether only the ground refused it (`was_refused_by_the_ground_alone()`).
## **A step is one rule's answer**, or one step of a rule that answers in steps (`RuleAsk`): the
## rules after a rule are not asked until the ask is taken on, and the first to refuse ends it. The
## room round a candidate no rule refused is worked out in the step of the last rule's answer, so
## no step is spent on nothing but the room. The whole ask is this one finished in a call
## (`StreetInvalidation.room()`).
##
## Handed the rules, the candidate, where it stands and what it is judged among, how the room
## round a candidate is weighed (`StreetInvalidation.room_around()`) and what to tell where a rule
## refuses (`(rule: StreetRule) -> void`, the count of what each rule refuses). Model: no node.

var _rules: Array[StreetRule]
var _candidate: EventPlan
var _tile: Vector2i
var _placed: Array[EventPlan]
var _around: Array[EventPlan]
var _weighs_room: Callable
var _when_refused: Callable
## The rule the ask is at, and its ask where it answers in steps.
var _at := 0
var _current: RuleAsk = null
var _over := false
var _room := -INF
var _by_the_ground_alone := false

func _init(rules: Array[StreetRule], candidate: EventPlan, tile: Vector2i,
		placed: Array[EventPlan], around: Array[EventPlan], weighs_room: Callable,
		when_refused: Callable) -> void:
	_rules = rules
	_candidate = candidate
	_tile = tile
	_placed = placed
	_around = around
	_weighs_room = weighs_room
	_when_refused = when_refused

## **An ask answered already**: the room is `room` (`-INF` for a refusal), `by_the_ground_alone`
## whether the refusal reads no plan. The pacing man whose beat walls a route's sidewalk, and a
## stand-in judge's, have no rule left to ask.
static func answered(room: float, by_the_ground_alone: bool) -> RoomAsk:
	var ask := RoomAsk.new([] as Array[StreetRule], null, Vector2i.ZERO, [] as Array[EventPlan],
			[] as Array[EventPlan], Callable(), Callable())
	ask._room = room
	ask._by_the_ground_alone = by_the_ground_alone
	ask._over = true
	return ask

## Overrides SteppedWork.advance.
##
## One rule's answer: the next rule is asked whole, or its ask takes a step. Nothing on an ask
## that is over.
func advance() -> void:
	if _over:
		return
	if _at >= _rules.size():
		_pass()
		return
	var rule := _rules[_at]
	if _current == null:
		_current = rule.begin_ask(_candidate, _tile, _placed, _around)
		if _current == null:
			_answered(rule, rule.allows(_candidate, _tile, _placed, _around))
			return
	_current.advance()
	if _current.is_done():
		var allowed := _current.allowed()
		_current = null
		_answered(rule, allowed)

## Overrides SteppedWork.is_done.
func is_done() -> bool:
	return _over

## **The room the candidate has**, `-INF` where a rule refused it. Only once the ask is done.
func room() -> float:
	assert(_over, "RoomAsk.room(): the ask is not done")
	return _room

## **Whether the candidate was refused by something that reads no plan**: by the ground alone (a
## pacing beat that walls a route's sidewalk, the calm ground, the doors), so it is refused among
## any plans, and a caller asking the same candidate again among others can leave it out. False for
## a candidate that has room. Only once the ask is done.
func was_refused_by_the_ground_alone() -> bool:
	assert(_over, "RoomAsk.was_refused_by_the_ground_alone(): the ask is not done")
	return _by_the_ground_alone

## `rule` answered `allowed`: a refusal ends the ask, an answer to the last rule gives the room.
func _answered(rule: StreetRule, allowed: bool) -> void:
	if not allowed:
		_by_the_ground_alone = not rule.reads_the_plans()
		_over = true
		if _when_refused.is_valid():
			_when_refused.call(rule)
		return
	_at += 1
	if _at >= _rules.size():
		_pass()

## No rule refused the candidate: its room is what stands round it.
func _pass() -> void:
	_room = _weighs_room.call(_candidate, _placed)
	_over = true
