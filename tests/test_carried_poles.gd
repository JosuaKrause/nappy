extends RefCounted
## The pictures of an officer carrying the barrier's poles (`CarriedPoles`) and the table that says where they go
## (`HandPlaces`), **held together because one render writes both**: every picture named is on the baked page, and
## every one has its place in the table the game ships.

func run(t: TestRunner) -> void:
	_test_every_picture_is_baked_and_has_its_place(t)

func _test_every_picture_is_baked_and_has_its_place(t: TestRunner) -> void:
	var baked := AtlasTable.baked()
	var places := HandPlaces.new()
	var missing: Array[String] = []
	var outside: Array[String] = []
	var asked := 0
	for is_right: bool in [true, false]:
		var carried := CarriedPoles.new(is_right, places)
		for sector: int in [0, 2, 4, 6]:
			for number in CarriedPoles.STANDING + 1:
				var him := carried.him(sector, number)
				if not baked.has_region(him):
					missing.append(him)
				for state in CarriedPoles.STATES.size():
					asked += 1
					var arm := carried.arm(sector, state, number)
					if not baked.has_region(arm):
						missing.append(arm)
						continue
					var drawn := Rect2(carried.corner(sector, state), baked.native_size(arm))
					# An empty hand may be behind him, where no picture of it is; one with a pole in it is seen.
					if CarriedPoles.has_a_pole(state) and not drawn.grow(2.0).has_point(
							carried.hand(sector, state, number)):
						outside.append(arm)
	t.check(asked > 0 and missing.is_empty(), "every picture is on the page (%d asked, missing %s)"
			% [asked, missing.slice(0, 5)])
	t.check(outside.is_empty(), "and a hand with a pole in it is in the picture of its arm (%d are not, %s)"
			% [outside.size(), outside.slice(0, 5)])
