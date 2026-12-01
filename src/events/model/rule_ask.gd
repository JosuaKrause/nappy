class_name RuleAsk
extends SteppedWork
## **One rule's answer for one candidate, under way** (`StreetRule.begin_ask()`): whether the rule
## lets the candidate stand (`allowed()`, once `is_done()`). A rule whose answer is one question
## answers it in its `allows()` and begins no ask; a rule whose answer is many (`RouteLineRule`'s
## floods, one a route piece) begins one, so a caller that can stop between two steps
## (`RoomAsk`, and the draws above it) is never held for more than one piece of the rule's work.
## `StreetRule.allows()` of such a rule is its ask finished in one call, so there is one
## implementation of the rule and "whole" is a way of running it.
##
## This class holds the answer and what an ask has in common; an implementation overrides
## `advance()` and `is_done()`, and says `_allowed = false` where it refuses. Model: no node.

var _allowed := true

## Whether the rule lets the candidate stand. Only once the ask is done.
func allowed() -> bool:
	assert(is_done(), "RuleAsk.allowed(): the ask is not done")
	return _allowed
