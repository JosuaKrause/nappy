extends RefCounted
## `WayAcrossRule`: the question whether a way across the street stays, asked of a candidate a route piece a step. One interaction each, against a stand-in ground that answers what a case sets
## (`FakeRouteLineGround`): the geometry is `RouteLineGround`'s and has its own suite
## (`tests/test_route_line_ground.gd`).
##
## - **No ask for a row that counts against no line**, nor for a walk with no route tree.
## - **An ask is taken a piece at a time**: with three pieces touched, one the ground refuses at the
##   second, the ask is not done after the first, is refused after the second and never asks the third;
##   each answers what `allows()` answers, and a step on a finished ask changes nothing.
## - **A candidate every touched piece lets stand** is allowed after as many steps as pieces, and one that
##   touches none is done after a step.

const NONE: Array[EventPlan] = []
const AT := Vector2i(44, 44)

func run(t: TestRunner) -> void:
	_test_a_row_that_counts_against_no_line_has_no_ask(t)
	_test_a_walk_with_no_routes_has_no_ask(t)
	_test_an_ask_is_taken_a_piece_at_a_time(t)
	_test_a_candidate_every_piece_lets_stand_is_allowed(t)

func _candidate() -> EventPlan:
	return EventPlan.new(Shipped.rows().by_id("leaf_blower"), Vector2(1408.0, 1408.0))

func _test_a_row_that_counts_against_no_line_has_no_ask(t: TestRunner) -> void:
	var ground := FakeRouteLineGround.new().touching([0] as Array[int])
	var rule := WayAcrossRule.new(ground)
	var robbery := EventPlan.new(Shipped.rows().by_id("alley_robbery"), Vector2(1408.0, 1408.0))
	t.check(not robbery.counts_against_the_line() and rule.begin_ask(robbery, AT, NONE, NONE) == null
			and rule.allows(robbery, AT, NONE, NONE) and ground.asked_pieces().is_empty(),
			"a row that counts against no line has no ask and the ground is asked nothing")

func _test_a_walk_with_no_routes_has_no_ask(t: TestRunner) -> void:
	var ground := FakeRouteLineGround.new().touching([0] as Array[int]).without_routes()
	var rule := WayAcrossRule.new(ground)
	t.check(rule.begin_ask(_candidate(), AT, NONE, NONE) == null and rule.allows(_candidate(), AT, NONE, NONE),
			"a walk with no route tree is asked nothing")

func _test_an_ask_is_taken_a_piece_at_a_time(t: TestRunner) -> void:
	var ground := FakeRouteLineGround.new().touching([4, 7, 9] as Array[int]).refusing_the_ways_at([7] as Array[int])
	var rule := WayAcrossRule.new(ground)
	var ask := rule.begin_ask(_candidate(), AT, NONE, NONE)
	t.check(ask != null and not ask.is_done() and ground.asked_pieces().is_empty(),
			"making the ask does no judging")
	ask.advance()
	t.check(not ask.is_done() and ground.asked_pieces() == [4], "the first piece lets it stand and it goes on")
	ask.advance()
	t.check(ask.is_done() and not ask.allowed() and ground.asked_pieces() == [4, 7],
			"the second refuses it, and the third is never asked")
	ask.advance()
	t.check(ask.is_done() and not ask.allowed() and ground.asked_pieces() == [4, 7],
			"a step on an ask that is done changes nothing")
	t.check(not rule.allows(_candidate(), AT, NONE, NONE), "allows() answers what the finished ask answers")

func _test_a_candidate_every_piece_lets_stand_is_allowed(t: TestRunner) -> void:
	var ground := FakeRouteLineGround.new().touching([1, 2, 3] as Array[int])
	var rule := WayAcrossRule.new(ground)
	var ask := rule.begin_ask(_candidate(), AT, NONE, NONE)
	ask.advance()
	ask.advance()
	t.check(not ask.is_done(), "not done before the last piece")
	ask.advance()
	t.check(ask.is_done() and ask.allowed() and ground.asked_pieces() == [1, 2, 3]
			and rule.allows(_candidate(), AT, NONE, NONE), "allowed after the third, as allows() answers")
	var none := WayAcrossRule.new(FakeRouteLineGround.new())
	var empty := none.begin_ask(_candidate(), AT, NONE, NONE)
	empty.advance()
	t.check(empty.is_done() and empty.allowed(), "a candidate touching no piece is done after a step, allowed")
