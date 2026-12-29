extends RefCounted
## `ParkFurniture`, what stands in a park and where: its middle, its benches, trash cans, lamps, flower beds and trees, on parks of
## every size a run may have, a quarter of them with each of the three things a middle has and a quarter with none.
##
## **It stands on a real `ParkLayout`**: what is held is where things stand beside a park's paths, and a stand-in for the layout
## would have to answer the whole of its geometry. The layout is plain arithmetic on the numbers it is handed, with a suite of its
## own (`tests/test_park_layout.gd`), and nothing here needs a map.

const FIRST := Vector2i(40, 60)
## A park of a block of ten by ten tiles, one of the game's, the two long ones and one of four blocks, in tiles, with how many
## blocks' worth of ground each has.
const SIZES: Dictionary[Vector2i, float] = {
	Vector2i(10, 10): 1.0, Vector2i(10, 12): 1.0, Vector2i(27, 10): 2.25, Vector2i(10, 26): 2.2, Vector2i(27, 26): 5.85,
}
const NUMBERS := 16
## Enough small parks for one with room for no lamp but by its edge.
const MANY := 200
## What the open place of park number so and so has in its middle, one after the other.
const MIDDLES: Array[StringName] = [&"fountain", &"statue", &"round_bed", &""]

func run(t: TestRunner) -> void:
	for size: Vector2i in SIZES:
		var parks: Array[ParkFurniture] = []
		for number in NUMBERS:
			parks.append(_furnished(size, number))
		_test_the_benches_stand_by_a_path_and_face_it(t, size, parks)
		_test_she_has_her_way_past_everything_solid(t, size, parks)
		_test_benches_stand_round_the_middle(t, size, parks)
		_test_every_second_bench_has_a_trash_can_at_its_end(t, size, parks)
		_test_beds_and_lamps_stand_beside_the_paths(t, size, parks)
		_test_the_trees_hide_nothing_and_are_no_more_than_before(t, size, parks)
		_test_a_walk_goes_round_what_stands(t, size, parks)
		_test_a_crown_hides_who_stands_behind_it(t, size, parks)
	_test_the_same_number_furnishes_the_same_park(t)
	_test_every_park_has_a_lamp_and_only_the_last_resort_is_by_the_edge(t)
	_test_only_trees_clear_of_a_fence_stand_behind_it(t)
	_test_something_solid_leaves_her_way_past_a_bench(t)
	_test_a_monument_hides_who_stands_behind_it_and_a_chaser_goes_round_it(t)

func _layout(size: Vector2i, number: int) -> ParkLayout:
	var none: Array[ParkLayout.Entrance] = []
	return ParkLayout.new(TileGrid.even(), Rect2i(FIRST, size), number, none, ParkLayout.Style.SWINGING, Rect2i(),
			MIDDLES[number % MIDDLES.size()])

func _furnished(size: Vector2i, number: int) -> ParkFurniture:
	var layout := _layout(size, number)
	return ParkFurniture.new(layout, number, SIZES[size], layout.laid_out())

## *(inbox #2672 in round-heron: "park benches and playgrounds should go next to paths")*: every bench has gravel or a playground right
## before its front and none under it, or the middle where the paths leave the open place too small for it, a small park has three and a park of four blocks six to twelve, one of them looks at a small
## playground and two at a large one wherever there is a place for one, and none stands on the open lawn.
func _test_the_benches_stand_by_a_path_and_face_it(t: TestRunner, size: Vector2i, parks: Array[ParkFurniture]) -> void:
	var wrong: Array[String] = []
	var ways := {}
	for number in parks.size():
		var layout := _layout(size, number)
		var benches := parks[number].benches()
		if benches.size() < 3 or benches.size() > 12 or SIZES[size] > 4.0 and benches.size() < 6:
			wrong.append("%d has %d benches" % [number, benches.size()])
		var by_the_playground := {}
		for spot in layout.bench_spots():
			if spot.looks_at_the_playground():
				by_the_playground[spot.at()] = true
		var there := 0
		for bench in benches:
			ways[bench.way()] = true
			there += int(by_the_playground.has(bench.at()))
			var foot := bench.foot()
			var before := Rect2(foot.position + ParkSeat.FACES[bench.way()] * (ParkLayout.HER_WAY if layout.middle() != &"" else 10.0), foot.size)
			if not layout.is_clear(foot) or layout.is_clear(before):
				wrong.append("%d at %s is not before a path" % [number, bench.at()])
			if parks[number].is_on_the_open_lawn(foot):
				wrong.append("%d at %s is on the open lawn" % [number, bench.at()])
		if there < (2 if layout.playground().size == ParkLayout.LARGE else mini(1, by_the_playground.size())):
			wrong.append("%d has %d at the playground" % [number, there])
	t.check(wrong.is_empty(), "every bench of a park of %s stands by a path and faces it (not %s)" % [size, wrong.slice(0, 4)])
	t.check(ways.size() == ParkSeat.FACES.size(), "and they face every way (%s)" % [ways.keys()])

## **She and whoever is after her walk past everything solid**: round it on all sides there is her way (`ParkLayout.HER_WAY`), to the
## park's edge and to everything else, a trash can and the bench it stands at being one thing to walk round. No picture lies over
## another's foot, and none of it is on a path or on the open lawn but the middle, which stands in the open place.
func _test_she_has_her_way_past_everything_solid(t: TestRunner, size: Vector2i, parks: Array[ParkFurniture]) -> void:
	var tight: Array[String] = []
	var kinds := {}
	for number in parks.size():
		var layout := _layout(size, number)
		var solids := parks[number].solids()
		for thing in solids:
			kinds[thing.thing()] = true
			var foot := thing.foot()
			var round_it := foot.grow(ParkLayout.HER_WAY)
			var others := solids.filter(func(other: ParkFurniture.Standing) -> bool:
				return other != thing and other.foot().intersects(round_it) and not _are_one(thing, other) and not _are_one(other, thing))
			# Past the park's edge the ground goes on, and trees stand near it.
			if not layout.lawn().encloses(foot if thing is ParkFurniture.Planted else round_it) or not others.is_empty():
				tight.append("%d: %s at %s" % [number, thing.thing(), thing.at()])
			if thing.at() == layout.paths().meets() or parks[number].pieces().has(thing):
				continue
			if not layout.is_clear(foot) or parks[number].is_on_the_open_lawn(foot):
				tight.append("%d: %s at %s on a path or the lawn" % [number, thing.thing(), thing.at()])
	t.check(tight.is_empty(), "she has her way past everything solid in a park of %s (not %s)" % [size, tight.slice(0, 4)])
	# Which trees a handful of parks have is chance; that there are trunks among what was asked is not.
	t.check(kinds.has_all([&"bench", &"fountain", &"statue", &"round_bed", ParkFurniture.BIN])
			and ParkThings.TREES.any(func(tree: StringName) -> bool: return kinds.has(tree)),
			"of every kind (%s)" % [kinds.keys()])

## Whether `can` is the trash can that stands at the end of `bench`.
func _are_one(can: ParkFurniture.Standing, bench: ParkFurniture.Standing) -> bool:
	return can.thing() == ParkFurniture.BIN and bench is ParkFurniture.Bench and bench.walked_round().encloses(can.foot())

func _but_the_trees(park: ParkFurniture) -> Array[ParkFurniture.Standing]:
	return park.solids().filter(func(thing: ParkFurniture.Standing) -> bool: return not thing is ParkFurniture.Planted)

func _of(park: ParkFurniture, thing: StringName) -> Array[ParkFurniture.Standing]:
	return park.others().filter(func(one: ParkFurniture.Standing) -> bool: return one.thing() == thing)

## What the layout has room for in the middle stands where the paths meet, and benches stand round it and have it before them.
func _test_benches_stand_round_the_middle(t: TestRunner, size: Vector2i, parks: Array[ParkFurniture]) -> void:
	var wrong: Array[String] = []
	var straight := 0
	for number in parks.size():
		var layout := _layout(size, number)
		if layout.middle() == &"":
			continue
		var meets := layout.paths().meets()
		var middle := _of(parks[number], layout.middle()).filter(func(one: ParkFurniture.Standing) -> bool: return one.at() == meets)
		if middle.size() != 1:
			wrong.append("%d has no %s where its paths meet" % [number, layout.middle()])
		var round_it := 0
		for bench in parks[number].benches():
			var off := meets - bench.foot().get_center()
			var face := ParkSeat.FACES[bench.way()]
			var aside := (off - face * off.dot(face)).length()
			if off.dot(face) > 0.0 and off.length() < 140.0:
				round_it += 1
				straight += int(aside < 24.0)
		if round_it == 0:
			wrong.append("%d has no bench that faces the %s" % [number, layout.middle()])
	t.check(wrong.is_empty(), "benches of a park of %s stand round its middle (not %s)" % [size, wrong.slice(0, 4)])
	# A park of one block leaves a side out, where no path is in the way of a bench.
	t.check(straight > 0 or SIZES[size] > 1.0, "in a park of one block some have it straight before them")

## At most every second bench has a trash can, which stands at its end, in line with it, and no two benches share one.
func _test_every_second_bench_has_a_trash_can_at_its_end(t: TestRunner, size: Vector2i, parks: Array[ParkFurniture]) -> void:
	var wrong: Array[String] = []
	var cans := 0
	for number in parks.size():
		var here := _of(parks[number], ParkFurniture.BIN)
		cans += here.size()
		if here.size() > parks[number].benches().size() / 2:
			wrong.append("%d has %d" % [number, here.size()])
		for can in here:
			var at_it := parks[number].benches().filter(func(bench: ParkFurniture.Bench) -> bool: return _are_one(can, bench))
			if at_it.size() != 1:
				wrong.append("%d has one at %s and %d benches there" % [number, can.at(), at_it.size()])
				continue
			var bench: ParkFurniture.Bench = at_it[0]
			var off := can.foot().get_center() - bench.foot().get_center()
			if absf(off.dot(ParkSeat.FACES[bench.way()])) > 1.0 or can.foot().intersects(bench.foot()):
				wrong.append("%d has one not at its bench's end at %s" % [number, can.at()])
	t.check(wrong.is_empty(), "trash cans of a park of %s stand at the ends of benches (not %s)" % [size, wrong.slice(0, 4)])
	t.check(cans > parks.size() / 2, "and there are some (%d)" % cans)

## A flower bed and a lamp stand near a path and never on one; the lamps are 190 px apart or more, so their light is spread, and
## no lantern lies over a bench, a trash can, a bed, the middle or the playground.
func _test_beds_and_lamps_stand_beside_the_paths(t: TestRunner, size: Vector2i, parks: Array[ParkFurniture]) -> void:
	var wrong: Array[String] = []
	var beds := 0
	var lamps := 0
	for number in parks.size():
		var layout := _layout(size, number)
		var park := parks[number]
		for bed in _of(park, &"long_bed") + _of(park, &"round_bed"):
			if bed.at() == layout.paths().meets():
				continue
			beds += 1
			if not layout.is_clear(bed.foot().grow(6.0)) or layout.is_clear(bed.foot().grow(11.0)):
				wrong.append("%d: a bed at %s" % [number, bed.at()])
		var here := _of(park, &"park_lamp")
		lamps += here.size()
		for lamp in here:
			if not layout.is_clear(lamp.foot()) or layout.is_clear(lamp.foot().grow(11.0)) or park.is_on_the_open_lawn(lamp.foot()):
				wrong.append("%d: a lamp at %s" % [number, lamp.at()])
			var lantern := Rect2(lamp.drawn().position, Vector2(lamp.drawn().size.x, 24.0))
			if lantern.intersects(layout.play_ground()) \
					or _but_the_trees(park).any(func(thing: ParkFurniture.Standing) -> bool: return thing.drawn().intersects(lantern)):
				wrong.append("%d: the lantern at %s lies over something" % [number, lamp.at()])
			if here.any(func(other: ParkFurniture.Standing) -> bool: return other != lamp and other.at().distance_to(lamp.at()) < 190.0):
				wrong.append("%d: two lamps close together at %s" % [number, lamp.at()])
	t.check(wrong.is_empty(), "beds and lamps of a park of %s stand beside its paths (not %s)" % [size, wrong.slice(0, 4)])
	t.check(beds > 0 and lamps >= parks.size() / 2, "and there are some (%d, %d)" % [beds, lamps])

## Who stands behind a fountain or a statue is hidden by it, and nobody before it is; whoever chases her comes round it on the
## map's tiles, and over everything else he runs.
func _test_a_monument_hides_who_stands_behind_it_and_a_chaser_goes_round_it(t: TestRunner) -> void:
	var size := Vector2i(27, 26)
	var small := Vector2(4.0, 4.0)
	for number in MIDDLES.size():
		var layout := _layout(size, number)
		var park := _furnished(size, number)
		var high := park.solids().filter(func(thing: ParkFurniture.Standing) -> bool: return thing.stops_a_chaser())
		t.check(high.size() == (2 if layout.middle() in [&"fountain", &"statue"] else 1),
				"a chaser goes round a slide, a fountain and a statue and over the rest (%d, %s)" % [high.size(), layout.middle()])
		if high.size() == 1:
			continue
		var monument: ParkFurniture.Standing = high[1]
		t.check(monument.tiles_under(TileGrid.even()).has(TileGrid.even().tile_at(layout.paths().meets())),
				"the tile it stands on is one of those he keeps off")
		var behind := Vector2(monument.at().x, monument.drawn().position.y + 12.0)
		t.check(park.share_hidden(behind, small) == 1.0, "a %s hides who stands behind it" % layout.middle())
		t.check(park.share_hidden(monument.at() + Vector2(0.0, 24.0), small) == 0.0, "and not who stands before it")

## **A tree hides events**, so a park has no more than the ten a block it had when they were strewn over it (PLAYTEST-58), and
## some; and no crown lies over a path, the playground, anything solid or the open lawn.
func _test_the_trees_hide_nothing_and_are_no_more_than_before(t: TestRunner, size: Vector2i, parks: Array[ParkFurniture]) -> void:
	var wrong: Array[String] = []
	for number in parks.size():
		var layout := _layout(size, number)
		var trees := parks[number].trees()
		var solids := _but_the_trees(parks[number])
		if trees.is_empty() or trees.size() > roundi(10.0 * SIZES[size]):
			wrong.append("%d has %d" % [number, trees.size()])
		for tree in trees:
			var crown := tree.drawn()
			if not layout.is_clear(crown) or parks[number].is_on_the_open_lawn(crown) \
					or solids.any(func(thing: ParkFurniture.Standing) -> bool: return thing.drawn().intersects(crown)):
				wrong.append("%d hides something at %s" % [number, tree.at()])
			if not layout.lawn().has_point(tree.at()):
				wrong.append("%d stands off the lawn at %s" % [number, tree.at()])
	t.check(wrong.is_empty(), "the trees of a park of %s hide nothing she walks by (not %s)" % [size, wrong.slice(0, 4)])

## Whoever walks through a park goes through nothing solid: from every bench, sat on, and from every corner of the lawn, to the middle
## of every side, and to a place right behind the first bench. Who sits leaves their own bench by its front.
func _test_a_walk_goes_round_what_stands(t: TestRunner, size: Vector2i, parks: Array[ParkFurniture]) -> void:
	var walks := 0
	var led := 0
	var through := 0
	var backwards := 0
	for number in parks.size():
		var lawn := _layout(size, number).lawn()
		var benches := parks[number].benches()
		var starts := PackedVector2Array([lawn.position, lawn.end, Vector2(lawn.end.x, lawn.position.y), Vector2(lawn.position.x, lawn.end.y)])
		for bench in benches:
			starts.append(bench.at())
		var behind := benches[0].foot().get_center() - ParkSeat.FACES[benches[0].way()] * (benches[0].foot().size * 0.5 + Vector2.ONE * 5.0)
		for start in starts:
			for to: Vector2 in [behind, Vector2(lawn.get_center().x, lawn.position.y), Vector2(lawn.get_center().x, lawn.end.y),
					Vector2(lawn.position.x, lawn.get_center().y), Vector2(lawn.end.x, lawn.get_center().y)]:
				var way := parks[number].way_round_what_stands(start, to)
				walks += 1
				led += 1 if way.size() > 1 else 0
				var at := start
				for point in way:
					for thing in parks[number].solids():
						if at == start and thing.at() == start:
							backwards += 1 if (point - at).dot(ParkSeat.FACES[(thing as ParkFurniture.Bench).way()]) <= 0.0 else 0
						elif _crosses(at, point, thing.foot()):
							through += 1
					at = point
				t.check(at == to, "the walk ends where it was to go")
	t.check(led > 0 and led < walks, "%s: some of the walks are led round a bench (%d of %d)" % [size, led, walks])
	t.check(through == 0, "%s: no walk goes through anything solid (%d do)" % [size, through])
	t.check(backwards == 0, "%s: nobody gets up through their back rest (%d do)" % [size, backwards])

## A tree is drawn over whoever stands farther up the screen than its foot, and over nobody nearer the viewer. A small figure
## in the middle of a crown is hidden whole, and the same figure is not once it stands nearer than every tree; one as wide as
## the park is hidden in part.
func _test_a_crown_hides_who_stands_behind_it(t: TestRunner, size: Vector2i, parks: Array[ParkFurniture]) -> void:
	var small := Vector2(4.0, 4.0)
	var wrong: Array[String] = []
	for number in parks.size():
		var lawn := _layout(size, number).lawn()
		var nearest := -INF
		for tree in parks[number].trees():
			nearest = maxf(nearest, tree.at().y)
			var behind := tree.at() + Vector2(0.0, tree.drawn().size.y * -0.6 if tree.thing() != &"bush" else -6.0)
			if parks[number].share_hidden(behind, small) < 1.0:
				wrong.append("%d shows who is behind the %s at %s" % [number, tree.thing(), tree.at()])
		for tree in parks[number].trees():
			if parks[number].share_hidden(Vector2(tree.at().x, nearest), small) > 0.0:
				wrong.append("%d hides who stands before every tree" % number)
		var wide := parks[number].share_hidden(Vector2(lawn.get_center().x, lawn.position.y), Vector2(lawn.size.x, 90.0))
		if wide >= 1.0:
			wrong.append("%d hides the whole width of the park" % number)
	t.check(wrong.is_empty(), "the trees of a park of %s hide who is behind them and nobody else (not %s)" % [size, wrong.slice(0, 4)])

func _crosses(from: Vector2, to: Vector2, ground: Rect2) -> bool:
	var steps := ceili(from.distance_to(to))
	for step in steps + 1:
		if ground.has_point(from.lerp(to, float(step) / maxf(1.0, steps))):
			return true
	return false

func _places(park: ParkFurniture) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for bench in park.benches():
		found.append(bench.at())
	for thing in park.others():
		found.append(thing.at())
	for tree in park.trees():
		found.append(tree.at())
	return found

func _test_the_same_number_furnishes_the_same_park(t: TestRunner) -> void:
	var size := Vector2i(10, 12)
	t.check(_places(_furnished(size, 3)) == _places(_furnished(size, 3)), "the same number furnishes the same park")
	var layout := _layout(size, 3)
	t.check(_places(ParkFurniture.new(layout, 4, 1.0, layout.laid_out())) != _places(ParkFurniture.new(layout, 5, 1.0, layout.laid_out())),
			"and another number another")

## No park is dark, and a lamp nearer the edge than her way is one that stands alone, so no park that has another one is changed by it.
func _test_every_park_has_a_lamp_and_only_the_last_resort_is_by_the_edge(t: TestRunner) -> void:
	var dark := 0
	var by_the_edge := 0
	var beside_others := 0
	for size: Vector2i in [Vector2i(10, 10), Vector2i(10, 12)]:
		for number in MANY:
			var park := _furnished(size, number)
			var farther_in := _layout(size, number).lawn().grow(-ParkLayout.HER_WAY)
			var lamps := _of(park, &"park_lamp")
			dark += int(lamps.is_empty())
			for lamp in lamps:
				if not farther_in.encloses(lamp.foot()):
					by_the_edge += 1
					beside_others += int(lamps.size() > 1)
	t.check(dark == 0, "every small park has a lamp (%d have none)" % dark)
	t.check(by_the_edge > 0 and beside_others == 0, "one by the edge is the only one there (%d, %d not)" % [by_the_edge, beside_others])

## The line round a park the run fences stands along its edge: no bench stands there, and the trees that would are left out.
func _test_only_trees_clear_of_a_fence_stand_behind_it(t: TestRunner) -> void:
	var fence := Tuning.CLOSURE_BARRIER_DEPTH
	var size := Vector2i(10, 12)
	var left_out := 0
	var wrong := 0
	for number in NUMBERS:
		var park := _furnished(size, number)
		var behind_it := _layout(size, number).lawn().grow(-fence)
		var trees := park.trees_within_a_fence(fence)
		left_out += park.trees().size() - trees.size()
		for tree in trees:
			wrong += int(not behind_it.has_point(tree.at()) or not park.trees().has(tree))
		for bench in park.benches():
			wrong += int(not behind_it.encloses(bench.foot()))
	t.check(left_out > 0 and wrong == 0, "nothing stands on the line of a fence (%d trees left out, %d things on it)" % [left_out, wrong])

func _test_something_solid_leaves_her_way_past_a_bench(t: TestRunner) -> void:
	var park := _furnished(Vector2i(10, 12), 3)
	var reach := 9.0
	var asked := 0
	for bench in park.benches():
		var before := ParkSeat.FACES[bench.way()]
		var front := bench.foot().get_center() + before * bench.foot().size * 0.5
		var past := front + before * (reach + ParkLayout.HER_WAY + 0.1)
		t.check(not park.leaves_her_way(front + before * (reach + ParkLayout.HER_WAY - 0.1), reach), "a body nearer a bench than her way is refused")
		if (park.solids() + park.others()).all(func(other: ParkFurniture.Standing) -> bool:
				return other == bench or not other.foot().grow(reach + ParkLayout.HER_WAY).has_point(past)):
			asked += 1
			t.check(park.leaves_her_way(past, reach), "and one she passes is not")
	t.check(asked > 0, "of the benches with nothing else before them (%d)" % asked)
