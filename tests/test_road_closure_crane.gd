extends RefCounted
## `RoadClosure.takes_a_crane()`, whose strip of lots behind a street is the whole bays of the fronts
## that cover the tower's width (`RoadClosure.CRANE_REACH`): over wider bays the strip is as many
## tiles as those bays make, so a street that takes a crane over bays of two tiles takes one over
## bays of one.
##
## **Over generated cities**, since what the strip must be whole building lots across is the
## generator's to say, and the relation asserted is exact: a wider strip contains the narrower.

const SEEDS := 12

func run(t: TestRunner) -> void:
	var narrow := FrontGrid.new(1, 1)
	var wide := FrontGrid.new(2, 2)
	var asked := 0
	var only_narrow := 0
	var only_wide := 0
	for i in SEEDS:
		var map := CityGenerator.generate(7000 + i * 131, Lattices.game())
		for street in map.street_segments():
			asked += 1
			var on_narrow := RoadClosure.takes_a_crane(map, street, narrow)
			var on_wide := RoadClosure.takes_a_crane(map, street, wide)
			only_narrow += 1 if on_narrow and not on_wide else 0
			only_wide += 1 if on_wide and not on_narrow else 0
	t.check(asked > 0, "there were streets to ask (%d)" % asked)
	t.check(only_wide == 0, "no street takes a crane over bays of two tiles and none over one (%d)" % only_wide)
	t.check(only_narrow > 0, "the strip over bays of two tiles is wider, and some street cannot take it (%d of %d)"
			% [only_narrow, asked])
