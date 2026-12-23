extends RefCounted
## What the seller and the man in the manhole do when (`VanCrewClock`): every step has its picture, the hole is empty for
## part of a round, and a van's clock is its own.

func run(t: TestRunner) -> void:
	for sells: bool in [true, false]:
		var kit := VehicleKit.of(&"ice_cream_truck" if sells else &"repair_van")
		var clock := VanCrewClock.new(sells, 7)
		var again := VanCrewClock.new(sells, 7)
		var other := VanCrewClock.new(sells, 8)
		var apart := 0
		var without_a_picture: Array[String] = []
		var met: Dictionary[String, bool] = {}
		for tick in 60 * 60:
			var now := tick / 60.0
			var step := clock.step_at(now)
			met[step] = true
			apart += 1 if other.step_at(now) != step else 0
			for way in kit.headings():
				if (VanCrewClock.shown(kit.people(way), way, step) == null) != (step == VanCrewClock.GONE) and step not in without_a_picture:
					without_a_picture.append(step)
		var who := "the seller" if sells else "the man in the manhole"
		t.check(without_a_picture.is_empty(), "%s has a picture for every step he is seen in (%s)" % [who, without_a_picture])
		t.check(met.has(VanCrewClock.GONE) != sells, "%s is out of sight for part of a round only in the hole" % who)
		t.check(met.size() >= 9, "%s goes through his steps in a minute (%d)" % [who, met.size()])
		t.check(apart > 600, "two of them do not move in step (%d ticks apart)" % apart)
		t.check(again.step_at(59.0) == clock.step_at(59.0), "%s is where he would be however often he is asked" % who)
	for way: String in ["north", "south"]:
		var arm := VanCrewClock.shown(VehicleKit.of(&"ice_cream_truck").people(way), way, "holds_out")
		t.check(arm.picture().contains("_right_" if way == "north" else "_left_"),
				"heading %s the seller holds his cone out toward the houses" % way)
