extends RefCounted
## What the seller, the man in the manhole and whoever has a set round do when (`VanCrewClock`): every step has its
## picture, only the hole is empty for part of a round, a van's clock is its own, and a set round is gone through in its
## order.

## The least a set round lasts, in seconds: the player's "loops of 6 seconds or more".
const LEAST_ROUND := 6.0

## Who works at a van: what to call them, the vehicle, and whether he is a seller.
const WHO: Array[Array] = [["the seller", &"ice_cream_truck", true], ["the man in the manhole", &"repair_van", false],
		["the cable worker", &"repair_van_cable", false], ["the power worker", &"repair_van_power", false]]

func run(t: TestRunner) -> void:
	for one in WHO:
		var called: String = one[0]
		var vehicle: StringName = one[1]
		var sells: bool = one[2]
		_test_a_round_is_drawn_and_a_vans_own(t, called, VehicleKit.of(vehicle), sells)
	_test_a_set_round_goes_in_its_order(t)
	for way: String in ["north", "south"]:
		var arm := VanCrewClock.shown(VehicleKit.of(&"ice_cream_truck").people(way), way, "holds_out")
		t.check(arm.picture().contains("_right_" if way == "north" else "_left_"),
				"heading %s the seller holds his cone out toward the houses" % way)

func _test_a_round_is_drawn_and_a_vans_own(t: TestRunner, who: String, kit: VehicleKit, sells: bool) -> void:
	var set_round := kit.worker_round()
	var clock := VanCrewClock.new(sells, 7, set_round)
	var again := VanCrewClock.new(sells, 7, set_round)
	var other := VanCrewClock.new(sells, 8, set_round)
	var apart := 0
	var without_a_picture: Array[String] = []
	var met: Dictionary[String, bool] = {}
	for tick in 60 * 60:
		var now := tick / 60.0
		var step := clock.step_at(now)
		met[step] = true
		apart += 1 if other.step_at(now) != step else 0
		for way in kit.headings():
			if (VanCrewClock.shown(kit.people(way), way, step) == null) != (step == VanCrewClock.GONE):
				without_a_picture.append(step)
	t.check(without_a_picture.is_empty(), "%s has a picture for every step he is seen in (%s)" % [who, without_a_picture])
	var in_a_hole := not sells and set_round.is_empty()
	t.check(met.has(VanCrewClock.GONE) == in_a_hole, "%s is out of sight for part of a round only in the hole" % who)
	t.check(met.size() >= 9, "%s goes through his steps in a minute (%d)" % [who, met.size()])
	t.check(apart > 600, "two of them do not move in step (%d ticks apart)" % apart)
	t.check(again.step_at(59.0) == clock.step_at(59.0), "%s is where he would be however often he is asked" % who)
	if set_round.is_empty():
		return
	var least := 0.0
	for beat in set_round:
		least += beat.held().x
	t.check(least >= LEAST_ROUND, "%s takes %.2f s at the least for a round" % [who, least])

## A round of three steps, held for a second each: whichever it is taken up at, the next is the next of the three, and
## after the last comes the first. Which it is taken up at is the van's own, so two that stream in together do not start
## their rounds together.
func _test_a_set_round_goes_in_its_order(t: TestRunner) -> void:
	var order: Array[String] = ["one", "two", "three"]
	var set_round: Array[VehicleKit.Beat] = []
	for step in order:
		set_round.append(VehicleKit.Beat.new(step, 1.0, 1.0))
	var clock := VanCrewClock.new(false, 3, set_round)
	var seen: Array[String] = []
	for second in 9:
		seen.append(clock.step_at(second + 0.5))
	var wrong := 0
	for n in range(1, seen.size()):
		wrong += 0 if seen[n] == order[(order.find(seen[n - 1]) + 1) % order.size()] else 1
	t.check(wrong == 0, "a set round goes in its order and then over again (%s)" % [seen])
	var begins: Dictionary[String, bool] = {}
	for roll in 20:
		begins[VanCrewClock.new(false, roll, set_round).step_at(0.5)] = true
	t.check(begins.size() == order.size(), "vans take a set round up at different steps (%s)" % [begins.keys()])
