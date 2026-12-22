extends RefCounted
## `TrafficSignals`' power: a lit spine junction holds its own traffic for part of the cycle, and once
## the power is out (what `Blackout` does, `tests/test_blackout.gd`) a light decides nothing though it
## still stands there, which leaves the junction to the crowd's own give-way rule exactly as a side
## street's is.
##
## Over a hand-drawn map of just the streets (`tests/fixtures/street_map.gd`); no city is built. What
## the traffic then does at a dark junction is the crowd's (`tests/test_crowd_streets.gd`).

const StreetMap := preload("res://tests/fixtures/street_map.gd")

func run(t: TestRunner) -> void:
	_test_a_dark_junction_is_negotiated(t)
	_test_amber_is_a_clearance_period(t)
	_test_the_cycle_is_timed_by_the_streets_that_cross_the_spine(t)
	_test_the_seconds_to_a_green_are_the_ones_until_it_comes(t)

## With no light, nothing but the crowd's own box rule decides a spine junction: a car with nobody
## crossing is let through on the spine exactly as on a side street, rather than held at a red that no
## longer shows.
func _test_a_dark_junction_is_negotiated(t: TestRunner) -> void:
	var map := StreetMap.full()
	var signals := TrafficSignals.new(map)
	var junction := Vector2i(map.main_road_corridor(), 3)
	var reds := 0
	# One cycle of the day's signal clock in 24 steps, as the crowd's ticks advance it.
	for i in 24:
		if not signals.green_for(junction, true):
			reds += 1
		signals.advance(Tuning.signal_cycle_seconds(Lattices.across().period_px()) / 24.0)
	t.check(reds > 0, "a lit spine junction holds its own traffic for part of the cycle (%d/24)"
			% reds)
	t.check(signals.is_signalled(junction), "and its lights decide it")
	signals.use_power(false)
	t.check(not signals.is_signalled(junction),
			"a dark one is left to the crowd's own give-way, the same as a side street's")
	t.check(signals.has_lights(junction), "though its lights still stand there")

## **Amber is a clearance period** (the crowd-traffic skill's signals contract): the arm that is
## losing its green shows amber, and the crossing arm stays red through it, so a car that was too
## close to stop has the amber to clear the box before anybody crosses its path. Two arms are never
## green together, and whenever one arm turns green the other has been off green for at least an
## amber, over two whole cycles at a spine junction.
func _test_amber_is_a_clearance_period(t: TestRunner) -> void:
	var map := StreetMap.full()
	var signals := TrafficSignals.new(map)
	var junction := Vector2i(map.main_road_corridor(), 3)
	var step := 0.05
	var cycle := Tuning.signal_cycle_seconds(Lattices.across().period_px())
	var amber := Tuning.signal_amber_seconds(Lattices.across().width_px())
	# Time of the last green of each arm (index 0 the main arm, 1 the side street's), -INF before.
	var last_green: Array[float] = [-INF, -INF]
	var both_green := 0
	var crossing_green_in_amber := 0
	var green_too_soon := 0
	var ambers: Array[int] = [0, 0]
	var now := 0.0
	while now < 2.0 * cycle:
		var main_green := signals.green_for(junction, true)
		var side_green := signals.green_for(junction, false)
		if main_green and side_green:
			both_green += 1
		if (signals.amber_for(junction, true) and side_green) \
				or (signals.amber_for(junction, false) and main_green):
			crossing_green_in_amber += 1
		if signals.amber_for(junction, true):
			ambers[0] += 1
		if signals.amber_for(junction, false):
			ambers[1] += 1
		# An arm turning green needs the other arm to have been off green for an amber, less one
		# sample of the clock's step.
		if main_green and now - last_green[1] < amber - step:
			green_too_soon += 1
		if side_green and now - last_green[0] < amber - step:
			green_too_soon += 1
		if main_green:
			last_green[0] = now
		if side_green:
			last_green[1] = now
		signals.advance(step)
		now += step
	t.check(ambers[0] > 0 and ambers[1] > 0,
			"each arm shows an amber before its red (%d and %d samples)" % [ambers[0], ambers[1]])
	t.check(both_green == 0, "the two arms are never green together (%d samples)" % both_green)
	t.check(crossing_green_in_amber == 0,
			"the crossing arm stays red through an arm's amber (%d samples)" % crossing_green_in_amber)
	t.check(green_too_soon == 0,
			"an arm turns green only an amber after the other left its green (%d samples)"
			% green_too_soon)

## **The cycle is built out of the distance between two junctions of the spine**, which is the period of the streets that
## cross it, the ones running across the screen: on a lattice whose streets across are six tiles wide on blocks of eight
## (14 tiles, 448 px between two junctions) and whose streets up are seven (15 tiles, 480 px), the main arm's green
## from the top of the cycle lasts what 448 px gives, not what the spine's own period gives.
func _test_the_cycle_is_timed_by_the_streets_that_cross_the_spine(t: TestRunner) -> void:
	var map := StreetMap.full(StreetMap.MAIN_ROAD, [], Lattices.seven_up_six_across(8, 2))
	var signals := TrafficSignals.new(map)
	var junction := Vector2i(map.main_road_corridor(), 0)
	var step := 0.01
	var green := 0.0
	while signals.green_for(junction, true) and green < 100.0:
		signals.advance(step)
		green += step
	var expected := Tuning.signal_main_green_seconds(448.0, 192.0)
	t.check(absf(green - expected) <= 2.0 * step,
			"the main arm is green for %.2f s, the 448 px between two junctions of the spine give %.2f s" % [green, expected])

## **The seconds to an arm's green are the ones that pass until it comes**, asked over two whole cycles, so across the
## wrap of the clock, at three junctions the wave reaches at different moments; and never where no light decides.
func _test_the_seconds_to_a_green_are_the_ones_until_it_comes(t: TestRunner) -> void:
	var map := StreetMap.full()
	var step := 0.05
	for row: int in [0, 1, 4]:
		var junction := Vector2i(map.main_road_corridor(), row)
		for vertical: bool in [true, false]:
			var signals := TrafficSignals.new(map)
			var said: Array[float] = []
			var worst := 0.0
			for i in 900:
				if signals.green_for(junction, vertical):
					for k in said.size():
						worst = maxf(worst, absf(said[k] - (said.size() - k) * step))
					said.clear()
					worst = maxf(worst, signals.seconds_until_green(junction, vertical))
				else:
					said.append(signals.seconds_until_green(junction, vertical))
				signals.advance(step)
			t.check(worst <= step + 0.001, "junction %d, %s arm: off by %.2f s at most" % [row, "main" if vertical else "side", worst])
	var dark := TrafficSignals.new(map)
	dark.use_power(false)
	t.check(dark.seconds_until_green(Vector2i(map.main_road_corridor(), 1), true) == INF, "with the power out, never")
