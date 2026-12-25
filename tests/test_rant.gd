extends RefCounted
## When the old man who shouts rants and when he mutters (`Rant`), asked as he walks over the beat of his noise.

const WALK := ModelledFigure.SHUFFLE_CYCLE
const RANT := ModelledFigure.RANT_WALKS * ModelledFigure.SHUFFLE_CYCLE
const MUTTERS := ModelledFigure.Pose.WALKING
const RANTS := ModelledFigure.Pose.RANTING
## The steps he is asked at, the length of a tick.
const TICK := 1.0 / 60.0

func run(t: TestRunner) -> void:
	_test_he_rants_while_his_noise_is_loud(t)
	_test_a_rant_begins_and_ends_with_a_walk_and_is_whole(t)
	_test_asked_twice_he_answers_the_same(t)

## His row as the catalogue has it.
func _row() -> EventDef:
	return Shipped.rows().by_id("homeless_yeller")

## What he is heard and seen as over `seconds` at `pace`, one `[covered, beat, pose, ground of the pose]` a tick.
func _walked(pace: float, seconds: float, sets_out_at := 0.0) -> Array[Array]:
	var rant := Rant.new()
	var told: Array[Array] = []
	for tick in int(seconds / TICK):
		var age := sets_out_at + tick * TICK
		var covered := tick * TICK * pace
		var beat := _row().field().into_a_beat(age)
		var pose := rant.pose_at(covered, beat)
		told.append([covered, beat, pose, rant.ground_of_the_pose(covered)])
	return told

## **What is seen of him is what is heard**: at his own pace every beat has one rant, his noise is louder while he rants than
## while he mutters, and he rants at the top of every beat, whenever he set out.
func _test_he_rants_while_his_noise_is_loud(t: TestRunner) -> void:
	var row := _row()
	for sets_out_at: float in [0.0, 0.3, 0.7, 1.4, 2.6, 4.1]:
		var loud := {MUTTERS: [], RANTS: []}
		var at_the_top := {}
		var beats := 6
		for told in _walked(row.route().speed(), beats * row.pulses_every(), sets_out_at):
			var beat: float = told[1]
			(loud[told[2]] as Array).append(row.peak_through(beat * row.pulses_every(), 0.0))
			if absf(beat - 0.5) < 0.002:
				at_the_top[told[2]] = true
		var mean := func(of: Array) -> float: return of.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / maxi(1, of.size())
		t.check(mean.call(loud[RANTS]) > 1.5 * mean.call(loud[MUTTERS]), "setting out at %.1f s: he is louder ranting (%.1f) than muttering (%.1f)"
				% [sets_out_at, mean.call(loud[RANTS]), mean.call(loud[MUTTERS])])
		t.check(at_the_top.keys() == [RANTS], "and every beat's top finds him ranting (%s)" % [at_the_top.keys()])

## He goes from one to the other only where a walk ends, at any pace of his, and a rant is never cut short.
func _test_a_rant_begins_and_ends_with_a_walk_and_is_whole(t: TestRunner) -> void:
	for pace: float in [20.0, _row().route().speed(), 60.0]:
		var before: Array = []
		var astray := 0
		var rants := 0
		for told in _walked(pace, 40.0):
			var into: float = told[3]
			if told[2] == RANTS:
				astray += 0 if into >= 0.0 and into < RANT else 1
			if not before.is_empty() and told[2] != before[2]:
				var a_step := pace * TICK + 0.001
				astray += 0 if fposmod(told[0], WALK) <= a_step else 1
				if told[2] == RANTS:
					rants += 1
					astray += 0 if into <= a_step else 1
				else:
					astray += 0 if (before[3] as float) >= RANT - a_step else 1
			before = told
		t.check(rants > 2 and astray == 0, "at %d px/s he rants %d times, each whole and from one walk's end to another's (%d are not)"
				% [pace, rants, astray])

## Whoever draws him on a second canvas asks again, a little on in the beat, and is told the same.
func _test_asked_twice_he_answers_the_same(t: TestRunner) -> void:
	var rant := Rant.new()
	var first := rant.pose_at(WALK, 0.19)
	t.check(first == MUTTERS and rant.pose_at(WALK, 0.21) == first, "the end of a walk decides once")
	t.check(rant.pose_at(2.0 * WALK, 0.39) == RANTS and rant.pose_at(3.0 * WALK, 0.6) == RANTS, "a rant goes on past the top")
	t.check(rant.pose_at(4.0 * WALK, 0.8) == MUTTERS, "and is over after its walks")
