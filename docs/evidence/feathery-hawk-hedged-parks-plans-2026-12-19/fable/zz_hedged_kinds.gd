extends RefCounted
## Measurement probe for the design of hedged parks (the queue entry feathery-hawk): **which calm
## areas a generated city has to hedge**, city by city, over 200 cities of today's lattice. Prints
## one `CITY` line a city in the first 40 and the `COUNT` lines over all of them: cities by how many
## one-block parks they have that are neither a tutorial park nor day 12's swing park, by how many
## one-block forests, by both together, and with day 2's tutorial park counted in; and whether a
## playground of such a park reaches the park's outer ring of tiles, where a hedge would stand. One
## line counts the design's own rule: every park of one block but day 1's and the swing park.
##
## Not a suite: it prints rather than asserts. Run by name, copied to `tests/probes/`:
##
##     tools/test.sh probes/zz_hedged_kinds.gd

const CITIES := 200
const FIRST_SEED := 20011
const SEED_STEP := 7907

static func _count(to: Dictionary, key: Variant) -> void:
	to[key] = int(to.get(key, 0)) + 1

func run(t: TestRunner) -> void:
	var by_parks := {}
	var by_forests := {}
	var by_both := {}
	var by_both_and_second := {}
	var by_the_rule := {}
	var hedged_total := 0
	var day_two_hedged := 0
	var kinds := {}
	var playground_on_ring := 0
	var playgrounds := 0
	var second_is_swing := 0
	var first_is_swing := 0
	var sides_with_a_street := {}
	for i in CITIES:
		var seed_value := FIRST_SEED + SEED_STEP * i
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var walks := TutorialWalks.on(map)
		var first_park := Vector2i(-1, -1)
		var second_park := Vector2i(-1, -1)
		var first_route := walks.route_for(DaySpec.TutorialWalk.FIRST)
		if first_route:
			first_park = first_route.park_block()
		var second_route := walks.route_for(DaySpec.TutorialWalk.SECOND)
		if second_route:
			second_park = second_route.park_block()
		var state := CityState.new()
		state.begin_day(map.plans_by_block(), 1)
		map.repaint(state)
		var parks := 0
		var forests := 0
		var second := 0
		var hedged := 0
		var line := ""
		for area in ClosurePlanner.calm_areas(map):
			var plan: BlockPlan = map.plans_by_block()[area.block]
			var one_block := map.lot_rect(area.block) == map.lattice().block_rect(area.block)
			var purpose: String = GameEnums.BlockPurpose.keys()[plan.starting_purpose()]
			var kind := "%s%s" % [purpose, "" if one_block else " zone"]
			if one_block and plan.starting_purpose() == GameEnums.BlockPurpose.PARK:
				if area.block == first_park:
					kind = "PARK day 1"
					if plan.is_swing_park():
						first_is_swing += 1
				elif area.block == second_park:
					kind = "PARK day 2"
					if plan.is_swing_park():
						second_is_swing += 1
					else:
						second += 1
				elif plan.is_swing_park():
					kind = "PARK swing"
				else:
					kind = "PARK other"
					parks += 1
				if area.block != first_park and not plan.is_swing_park():
					hedged += 1
					if area.block == second_park:
						day_two_hedged += 1
				var layout := map.layout_of(area.block)
				if layout and layout.has_playground():
					playgrounds += 1
					var inner := area.rect.grow(-1)
					if not inner.encloses(layout.playground_rect()):
						playground_on_ring += 1
			elif one_block and plan.starting_purpose() == GameEnums.BlockPurpose.FOREST:
				forests += 1
			if one_block and (kind == "PARK other" or kind == "FOREST"):
				# How many of its four sides have a street the city has, whole.
				var with_street := 0
				for key in CalmEdge.of(map, area.rect).streets():
					if map.has_street(key):
						with_street += 1
				_count(sides_with_a_street, with_street)
			_count(kinds, kind)
			line += "%s, " % kind
		_count(by_parks, parks)
		_count(by_forests, forests)
		_count(by_both, parks + forests)
		_count(by_both_and_second, parks + forests + second)
		_count(by_the_rule, hedged)
		hedged_total += hedged
		if i < 40:
			print("CITY %d: %s" % [seed_value, line])
	print("COUNT over %d cities, calm areas by kind: %s" % [CITIES, kinds])
	print("COUNT cities by parks of one block that are no tutorial park and not the swing park: %s"
			% by_parks)
	print("COUNT cities by forests of one block: %s" % by_forests)
	print("COUNT cities by both together: %s" % by_both)
	print("COUNT cities by both and day 2's tutorial park where it is not the swing park: %s"
			% by_both_and_second)
	print("COUNT the design's rule, every park of one block but day 1's and the swing park: cities by how many %s, %d parks, day 2's park among them in %d cities"
			% [by_the_rule, hedged_total, day_two_hedged])
	print("COUNT day 1's park is the swing park in %d cities, day 2's in %d" % [first_is_swing,
			second_is_swing])
	print("COUNT playgrounds in one-block parks %d, reaching the park's outer ring %d"
			% [playgrounds, playground_on_ring])
	print("COUNT such parks and forests by how many streets round them the city has: %s"
			% sides_with_a_street)
	t.check(CITIES > 0, "there were cities to ask")
