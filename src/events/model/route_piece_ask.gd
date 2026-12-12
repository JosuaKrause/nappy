class_name RoutePieceAsk
extends RuleAsk
## **A rule's question asked of one candidate over the route pieces its reach touches, a piece a
## step** (`RouteLineGround.pieces_touched_by()`): each step asks the question of the next piece, and
## a piece it answers no for ends the ask refused. The pieces are fetched in the first step, so making
## the ask does no judging. A list announced between two steps is read where it stands: the answer is
## the same, only the cost differs. Both route-ground rules (`RouteLineRule`, `WayAcrossRule`) ask
## through it, so "a piece a step" is written once. Model: no node.

var _ground: RouteLineGround
var _candidate: EventPlan
## Answers whether the candidate may stand at the piece with the index it is given.
var _question: Callable
var _pieces := PackedInt32Array()
var _fetched := false
## The next piece to ask.
var _index := 0
var _over := false

func _init(ground: RouteLineGround, candidate: EventPlan, question: Callable) -> void:
	_ground = ground
	_candidate = candidate
	_question = question

## Overrides SteppedWork.advance.
##
## One piece's question at most.
func advance() -> void:
	if _over:
		return
	if not _fetched:
		_pieces = _ground.pieces_touched_by(_candidate)
		_fetched = true
	if _index >= _pieces.size():
		_over = true
		return
	var allows: bool = _question.call(_pieces[_index])
	if not allows:
		_allowed = false
		_over = true
		return
	_index += 1
	_over = _index >= _pieces.size()

## Overrides SteppedWork.is_done.
func is_done() -> bool:
	return _over
