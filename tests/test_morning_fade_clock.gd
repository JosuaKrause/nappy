extends RefCounted
## `MorningFadeClock`, the timing of the morning fade from the title to the park: its phases and
## their order, the cover each shows, and where a skip lands, read by stepping the clock itself (a
## pure counter of the seconds it is handed, so there is nothing to mock). The layer that draws it is
## `test_morning_fade.gd`'s.

## A step small enough to see every frame of a phase: a sixtieth of a second.
const STEP := 1.0 / 60.0

func run(t: TestRunner) -> void:
	_test_the_fade_goes_to_black_then_comes_up_through_morning_colours_to_normal(t)
	_test_a_skip_lands_on_the_normal_picture_and_none_is_asked_of_the_black(t)

## **The phases and their order, and what the cover is across them.** Stepped a frame at a time from
## the start: the title is covered more with every step until it is black, and the one step that
## reaches black says so, once; then the park comes up, the cover falling with every step to nothing
## and its colour going from black to the morning colour and holding it; and the clock is done on
## the last. A cover that never reached black, that was warm before it, that tinted the picture at
## the end or that fell in a different order fails one of these.
func _test_the_fade_goes_to_black_then_comes_up_through_morning_colours_to_normal(
		t: TestRunner) -> void:
	var clock := MorningFadeClock.new()
	var phases: Array[MorningFadeClock.Phase] = [clock.phase()]
	var blacks := 0
	var covers: Array[Color] = [clock.cover()]
	var at_black := -1
	for step in ceili((MorningFadeClock.OUT_SECONDS + MorningFadeClock.IN_SECONDS) / STEP) + 4:
		if clock.advance(STEP):
			blacks += 1
			at_black = covers.size()
		if clock.phase() != phases.back():
			phases.append(clock.phase())
		covers.append(clock.cover())
	t.check(phases == [MorningFadeClock.Phase.OUT, MorningFadeClock.Phase.IN, MorningFadeClock.Phase.DONE],
			"the phases run out, in, done and in that order (%s)" % [phases])
	t.check(blacks == 1 and at_black > 0, "black is reached once (%d times)" % blacks)
	if at_black <= 0:
		return
	var darkening := true
	for i in range(1, at_black + 1):
		darkening = darkening and covers[i].a >= covers[i - 1].a and covers[i].r == 0.0
	t.check(darkening and covers[0].a == 0.0 and covers[1].a > 0.0 and covers[at_black / 2].a < 1.0 and is_equal_approx(covers[at_black].a, 1.0),
			"the title is covered more with every step, in black, until the cover is whole")
	var lifting := true
	var warm_seen := false
	var biggest_fall := 0.0
	for i in range(at_black + 1, covers.size()):
		lifting = lifting and covers[i].a < covers[i - 1].a
		biggest_fall = maxf(biggest_fall, covers[i - 1].a - covers[i].a)
		warm_seen = warm_seen or covers[i].is_equal_approx(Color(MorningFadeClock.MORNING, covers[i].a))
		if covers[i].a <= 0.0:
			break
	t.check(lifting, "the park comes up with every step, the cover falling")
	t.check(warm_seen, "through the morning colour, not only from black to clear")
	# No step falls by much more than an even fall over the rise does, the last into done included:
	# a cover that stops short of clear and drops away in one frame is a pop at the end.
	var even_fall := STEP / MorningFadeClock.IN_SECONDS
	t.check(biggest_fall <= even_fall * 1.5,
			"no step of the rise falls by more than an even fall, the last one included (%.3f of %.3f)"
			% [biggest_fall, even_fall])
	t.check(covers[covers.size() - 1].a == 0.0 and clock.phase() == MorningFadeClock.Phase.DONE,
			"and the end is the normal picture with no cover at all (%.3f)"
			% covers[covers.size() - 1].a)
	var seconds_in := float(covers.size() - 1 - at_black) * STEP
	t.check(absf(seconds_in - MorningFadeClock.IN_SECONDS) < 0.1 + 3.0 * STEP,
			"the park takes about its length to come up from black (%.2f s)" % seconds_in)

## **A skip lands on the normal picture at any point of the park's coming up**, the cover gone at
## once and the clock done; a skip before black does nothing, since there is no park to land on, and
## the fade still reaches black after it.
func _test_a_skip_lands_on_the_normal_picture_and_none_is_asked_of_the_black(
		t: TestRunner) -> void:
	var fractions: Array[float] = [0.0, 0.25, 0.6, 0.95]
	for fraction in fractions:
		var clock := MorningFadeClock.new()
		clock.advance(MorningFadeClock.OUT_SECONDS)
		clock.advance(MorningFadeClock.IN_SECONDS * fraction)
		clock.skip()
		t.check(clock.phase() == MorningFadeClock.Phase.DONE and clock.cover().a == 0.0,
				"a skip %.0f%% into the park's coming up lands on the normal picture"
				% (fraction * 100.0))
	var early := MorningFadeClock.new()
	early.advance(MorningFadeClock.OUT_SECONDS * 0.5)
	early.skip()
	t.check(early.phase() == MorningFadeClock.Phase.OUT and early.cover().a > 0.0,
			"a skip before black changes nothing")
	t.check(early.advance(MorningFadeClock.OUT_SECONDS), "and black is still reached after it")
