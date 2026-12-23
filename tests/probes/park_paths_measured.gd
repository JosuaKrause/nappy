extends RefCounted
## What the parks of generated cities have, over the forty cities of seeds 100 to 139 on each of two block sizes and over seeds 1
## to 99 on the game's: how many have paths; which round place, and how many of those would have room for a larger one; how many
## sides of the park the round place itself reaches, and how many are only joined to the sand; how many round places have a way
## to the sand; how many curves a way has; how many trunks, benches and statues are drawn on the gravel (which is none), and how
## many benches are when a park's people make room for the opening shot's squirrels; and what working the ways out costs. Run by
## name (`tools/test.sh probes/park_paths_measured.gd`); prints only.

const FORTY := [100, 140]
const HUNDRED := [1, 100]

func run(_t: TestRunner) -> void:
	_measure(FORTY, {})
	_measure(FORTY, {"block": "10x10"})
	_measure(HUNDRED, {})

func _measure(seeds: Array, sizes: Dictionary) -> void:
	var counts := {}
	var bare: Array[String] = []
	var worst := 0
	var spent := 0
	var parks := 0
	for city_seed in range(int(seeds[0]), int(seeds[1])):
		var map := CityGenerator.generate(city_seed, StreetLattice.new(CitySizes.read(sizes)))
		for block: Vector2i in map.blocks_with_plans():
			var layout := map.layout_of(block)
			if map.starting_purpose(block) != GameEnums.BlockPurpose.PARK or not layout.has_open_ground():
				continue
			var started := Time.get_ticks_usec()
			var paths := ParkPaths.of_park(map, block)
			var took := Time.get_ticks_usec() - started
			parks += 1
			spent += took
			worst = maxi(worst, took)
			var big := layout.open_ground().get_area() > map.lattice().block_size().x * map.lattice().block_size().y
			_count(counts, "%s place=%s" % ["big" if big else "one", paths.place()])
			_count_benches(counts, map, block, paths)
			if paths.place() == &"":
				bare.append("%d %s" % [city_seed, block])
				continue
			var reached := 0
			var beside_the_sand := 0
			var to_the_sand := 0
			for way in paths.runs():
				reached += int(not way.begins_at_the_sand() and not way.ends_at_the_sand())
				beside_the_sand += int(way.begins_at_the_sand())
				to_the_sand += int(way.ends_at_the_sand())
				_count(counts, "curves of a way=%d" % way.curves())
			_count(counts, "a larger place would have had room=%s" % _has_room_for_a_larger(map, block, paths.place()))
			_count(counts, "sides the round place reaches=%d" % reached)
			_count(counts, "sides joined to the sand alone=%d" % beside_the_sand)
			_count(counts, "sides joined in all=%d" % (reached + beside_the_sand))
			if layout.has_playground():
				_count(counts, "sand, the round place has a way to it=%s" % (to_the_sand > 0))
				_count(counts, "sand, with pieces that touch nothing else=%s" % (to_the_sand == 0 and beside_the_sand > 0))
			_count(counts, "things on a path=%d" % _on_a_path(map, block, paths))
	counts.sort()
	print("PARKS %s %s: %d, mean %.1f ms, worst %.1f ms, bare %d: %s" % [seeds, sizes, parks, spent / 1000.0 / parks,
			worst / 1000.0, bare.size(), bare])
	for name: String in counts:
		print("PARKS   %s: %d" % [name, counts[name]])

func _count(counts: Dictionary, name: String, by := 1) -> void:
	counts[name] = counts.get(name, 0) + by

## Counts the benches of the park with the squirrels' group standing in its middle, as the opening shot's has it, and those of
## them drawn over the gravel.
func _count_benches(counts: Dictionary, map: CityMap, block: Vector2i, paths: ParkPaths) -> void:
	var layout := map.layout_of(block)
	var standing := ParkPeople.pictures_round(map, layout, ParkTrees.planted(map, block, GameEnums.BlockPurpose.PARK))
	standing.append(Rect2(map.tile_rect_to_world(layout.open_ground()).get_center(), Vector2.ZERO).grow(64.0))
	for somebody in ParkPeople.placed(map, block, layout, standing, paths.ground()):
		if somebody.pose() == ParkPeople.Pose.SITTING:
			_count(counts, "benches round the squirrels")
			_count(counts, "benches round the squirrels, on a path", int(_covers(paths, ParkPeople.bench_at(somebody.at()))))

## The ground the park's trunks, benches and statue are drawn over, read off where they stand and how high the pictures show them.
func _things_of(map: CityMap, block: Vector2i) -> Array[Rect2]:
	var layout := map.layout_of(block)
	var trees := ParkTrees.planted(map, block, GameEnums.BlockPurpose.PARK)
	var things: Array[Rect2] = []
	for tree in trees:
		things.append(Sprites.standing_rect(tree.at(), TreePictures.trunk_size(tree.variant(), tree.scale())))
	for somebody in ParkPeople.placed(map, block, layout, ParkPeople.pictures_round(map, layout, trees)):
		if somebody.pose() == ParkPeople.Pose.SITTING:
			things.append(ParkPeople.bench_at(somebody.at()))
	if layout.has_monument():
		things.append(map.tile_rect_to_world(layout.monument_rect()))
	return things

## How many of the park's things are drawn over the gravel.
func _on_a_path(map: CityMap, block: Vector2i, paths: ParkPaths) -> int:
	return _things_of(map, block).filter(func(thing: Rect2) -> bool: return _covers(paths, thing)).size()

## Whether a round place larger than `place` would lie clear of everything somewhere in the middle half of the lawn, however few
## sides it reached from there. Looked for every 8 px, with 20 px of grass at the lawn's edge and 8 at the sand.
func _has_room_for_a_larger(map: CityMap, block: Vector2i, place: StringName) -> bool:
	var layout := map.layout_of(block)
	var lawn := map.tile_rect_to_world(layout.open_ground())
	var things := _things_of(map, block)
	for named: StringName in ParkPaths.PLACES:
		if named == place:
			return false
		var half: Vector2 = ParkPaths.PLACES[named]
		for y in range(int(-lawn.size.y * 0.25), int(lawn.size.y * 0.25), 8):
			for x in range(int(-lawn.size.x * 0.25), int(lawn.size.x * 0.25), 8):
				var at := lawn.get_center() + Vector2(x, y)
				var whole := Rect2(at - half, half * 2.0)
				if not lawn.grow(-20.0).encloses(whole) or layout.has_playground() \
						and whole.grow(8.0).intersects(map.tile_rect_to_world(layout.playground_rect())):
					continue
				if things.all(func(thing: Rect2) -> bool: return ((at.clamp(thing.position, thing.end) - at) / half).length() >= 1.0):
					return true
	return false

func _covers(paths: ParkPaths, thing: Rect2) -> bool:
	if paths.place() == &"":
		return false
	if ((paths.meets().clamp(thing.position, thing.end) - paths.meets()) / (ParkPaths.PLACES[paths.place()] as Vector2)).length() < 1.0:
		return true
	return paths.runs().any(func(way: ParkPaths.Way) -> bool:
		return way.ground().any(func(gravel: Rect2) -> bool: return gravel.intersects(thing)))
