extends RefCounted
## `VehicleLamps`: which lamps of a vehicle on a call shine at a moment. What the player asked for (inbox #2681)
## is the order they come on in, each at once, that the ones before still glow, and that the police car's fade until
## they are dark just before they come on again (inbox #2698); and that no lamp comes on more than three times a
## second is what keeps them from harming whoever flashing harms. That a vehicle draws them is
## `tests/test_event_vehicle_lamps.gd`'s.

## The moments asked about are this far apart, well under the shortest turn, and half a step off the turns' own
## starts.
const TICK := 0.01
## The most a lamp may come on in a second.
const MOST_A_SECOND := 3

func run(t: TestRunner) -> void:
	_test_the_police_cars_bar_goes_from_the_tip_outward(t)
	_test_the_police_cars_bar_fades_until_a_lamp_comes_on_again(t)
	_test_the_fire_engines_go_white_and_then_red(t)
	_test_two_that_take_turns_never_shine_together(t)
	for look: EventDef.Look in [EventDef.Look.POLICE_CAR, EventDef.Look.FIRE_ENGINE]:
		var lamps := VehicleLamps.of(look)
		var name: String = EventDef.Look.keys()[look]
		_test_no_lamp_comes_on_too_often(t, lamps, name)
		_test_a_drawing_changes_with_the_lamps_and_only_then(t, lamps, name)
	t.check(VehicleLamps.of(EventDef.Look.ICE_CREAM_VAN) == null, "a vehicle that goes to no call has none")

func _moment(tick: int) -> float:
	return (tick + 0.5) * TICK

## The lamps of `among` that shine at full in the first `seconds`, in the order they come on.
func _turns(lamps: VehicleLamps, among: Array[StringName], seconds: float) -> Array[StringName]:
	var turns: Array[StringName] = []
	for tick in roundi(seconds / TICK):
		var shining := lamps.shining_at(_moment(tick))
		for lamp in shining:
			if lamp in among and shining[lamp] == 1.0 and (turns.is_empty() or turns[-1] != lamp):
				turns.append(lamp)
	return turns

## Every lamp that shines in four seconds, longer than any of its rounds.
func _all_of(lamps: VehicleLamps) -> Array[StringName]:
	var all: Array[StringName] = []
	for tick in roundi(4.0 / TICK):
		for lamp in lamps.shining_at(_moment(tick)):
			if lamp not in all:
				all.append(lamp)
	return all

## Its lamps whose name `belongs` says yes to.
func _named(lamps: VehicleLamps, belongs: Callable) -> Array[StringName]:
	return _all_of(lamps).filter(belongs)

## The tip, its two neighbors, the two ends; the ends blue in one round and white in the next, and no two
## neighbors of one color in a round.
func _test_the_police_cars_bar_goes_from_the_tip_outward(t: TestRunner) -> void:
	var lamps := VehicleLamps.of(EventDef.Look.POLICE_CAR)
	var bar := _named(lamps, func(lamp: StringName) -> bool: return lamp.begins_with("bar_"))
	var expected: Array[StringName] = [&"bar_3_red", &"bar_2_white", &"bar_4_white", &"bar_1_blue", &"bar_5_blue",
			&"bar_3_red", &"bar_2_red", &"bar_4_red", &"bar_1_white", &"bar_5_white"]
	t.check(_turns(lamps, bar, 1.0) == expected, "two rounds of the bar are %s (%s)" % [expected, _turns(lamps, bar, 1.0)])

## Each of its five lamps, in whichever color: at full on its turn, never brighter from there on and dark the moment
## before its next, never by a jump of more than a quarter; so at least three glow beside the one on its turn.
func _test_the_police_cars_bar_fades_until_a_lamp_comes_on_again(t: TestRunner) -> void:
	var lamps := VehicleLamps.of(EventDef.Look.POLICE_CAR)
	var fewest := 5
	for place in range(1, 6):
		var wrong := 0
		var rounds := 0
		var was := 0.0
		for tick in roundi(2.0 / TICK):
			var shining := lamps.shining_at(1.0 + _moment(tick))
			var own := shining.keys().filter(func(lamp: StringName) -> bool: return lamp.begins_with("bar_%d" % place))
			var now := 0.0 if own.is_empty() else shining[own[0]]
			wrong += 1 if own.size() > 1 else 0
			if tick > 0 and now > was:
				rounds += 1
				wrong += 0 if now == 1.0 and was == 0.0 else 1
			elif tick > 0:
				wrong += 0 if was - now <= 0.25 else 1
			fewest = mini(fewest, shining.keys().filter(func(lamp: StringName) -> bool: return lamp.begins_with("bar_")).size())
			was = now
		t.check(wrong == 0 and rounds >= 3, "lamp %d of the bar fades out before it comes on again (%d wrong of %d rounds)"
				% [place, wrong, rounds])
	t.check(fewest >= 4, "and at least four of the five shine at every moment (%d)" % fewest)

## The white inner ones, one side and the other, and then the red outer ones the same way.
func _test_the_fire_engines_go_white_and_then_red(t: TestRunner) -> void:
	var lamps := VehicleLamps.of(EventDef.Look.FIRE_ENGINE)
	var row := _named(lamps, func(lamp: StringName) -> bool: return String(lamp).is_valid_int())
	var expected: Array[StringName] = [&"3", &"2", &"4", &"1"]
	t.check(_turns(lamps, row, 0.5) == expected, "a round of the roof's row is %s (%s)"
			% [expected, _turns(lamps, row, 0.5)])
	# The two before still glow, the older the fainter, and nothing older does.
	var shining := lamps.shining_at(0.3)
	t.check(shining[&"4"] == 1.0 and shining[&"2"] < 1.0 and shining[&"3"] < shining[&"2"] and shining[&"3"] > 0.0
			and not shining.has(&"1"), "the two before still glow, the older the fainter (%s)" % shining)

func _test_two_that_take_turns_never_shine_together(t: TestRunner) -> void:
	var pairs := {VehicleLamps.of(EventDef.Look.POLICE_CAR): [[&"grille_left", &"grille_right"]],
			VehicleLamps.of(EventDef.Look.FIRE_ENGINE): [[&"m_left", &"m_right"], [&"front_left", &"front_right"],
					[&"rear_red", &"rear_blue"]]}
	for lamps: VehicleLamps in pairs:
		for pair: Array in pairs[lamps]:
			var wrong := 0
			for tick in 200:
				var shining := lamps.shining_at(_moment(tick))
				wrong += 0 if shining.has(pair[0]) != shining.has(pair[1]) else 1
			t.check(wrong == 0, "of %s one shines at every moment and never both (%d)" % [pair, wrong])

## Over ten seconds, in every second of them.
func _test_no_lamp_comes_on_too_often(t: TestRunner, lamps: VehicleLamps, name: String) -> void:
	var second := roundi(1.0 / TICK)
	var most := 0
	for lamp in _all_of(lamps):
		var came_on: Array[int] = []
		var was := 0.0
		for tick in 10 * second:
			var now: float = lamps.shining_at(_moment(tick)).get(lamp, 0.0)
			if now > was:
				came_on.append(tick)
			was = now
		for from in came_on:
			most = maxi(most, came_on.filter(func(at: int) -> bool: return at >= from and at < from + second).size())
	t.check(most <= MOST_A_SECOND, "%s: no lamp comes on more than %d times in a second (%d)" % [name, MOST_A_SECOND, most])

## Another number for every other set of lamps, or a vehicle would show the lamps of a moment ago; the same while they
## are the same, or it would be drawn again for nothing. Never 0, which says that none is on.
func _test_a_drawing_changes_with_the_lamps_and_only_then(t: TestRunner, lamps: VehicleLamps, name: String) -> void:
	var wrong := 0
	var highest := 0
	var set_of := {}
	for tick in 1000:
		var drawing := lamps.drawing_at(_moment(tick))
		var shining := lamps.shining_at(_moment(tick))
		wrong += 0 if set_of.get_or_add(drawing, shining) == shining else 1
		wrong += 0 if set_of.values().count(shining) == 1 else 1
		wrong += 1 if drawing <= 0 else 0
		highest = maxi(highest, drawing)
	t.check(wrong == 0, "%s: a number is one set of lamps and a set one number (%d)" % [name, wrong])
	t.check(set_of.size() > 1 and highest < EventLook.LAMPS_STEP, "%s: and fits the key's place for it (%d of %d)"
			% [name, highest, EventLook.LAMPS_STEP])
