extends RefCounted
## Probe h5 (feathery-hawk, the merged plan): where day 2's drawn line ends at its park, against the sides a hedge
## with two gaps would leave open. The line ends on the first sidewalk cell of the street along the park, beside its
## last junction (`TutorialRoute._the_end_cell()`). For each city whose day 2 park the rule hedges (a park of one
## block that is neither day 1's nor the swing's), each of the four turns of two sides that meet and both pairs of
## facing sides is laid as a hedge, and the walk from the end cell onto the nearest gap tile is counted on empty
## streets. A turn is sorted by the side the line ends on: that side has a gap; only the other side at the line's
## corner has one; neither (the back corner). Needs h1 beside it in tests/probes/. Prints, asserts nothing.
##     H_BLOCK=10 H_SEEDS=100 tools/test.sh probes/h5_day_two_line.gd     (H_BLOCK unset: today's city)

const H1 := preload("res://tests/probes/h1_ways_in.gd")
const SIDE_NAMES := {Vector2i.UP: "north", Vector2i.RIGHT: "east", Vector2i.DOWN: "south", Vector2i.LEFT: "west"}
const CLASSES: Array[String] = ["the line's side has a gap", "only the other side at the line's corner has one",
		"neither (the back corner)"]

## The side of `rect` the cell `cell` lies beside.
static func _side_of(rect: Rect2i, cell: Rect2i) -> Vector2i:
	if cell.end.y <= rect.position.y: return Vector2i.UP
	if cell.position.y >= rect.end.y: return Vector2i.DOWN
	if cell.end.x <= rect.position.x: return Vector2i.LEFT
	return Vector2i.RIGHT

## The side a way in lies on.
static func _way_side(rect: Rect2i, way: Array) -> Vector2i:
	var first: Vector2i = way[0]
	var second: Vector2i = way[1]
	if first.y == second.y:
		return Vector2i.UP if first.y == rect.position.y else Vector2i.DOWN
	return Vector2i.LEFT if first.x == rect.position.x else Vector2i.RIGHT

func run(t: TestRunner) -> void:
	var made := 0
	var hedged := 0
	var not_hedged := {}
	var line_side := {}
	var by_class := {}
	var rolled := {}
	var facing := {"north and south": [] as Array[int], "east and west": [] as Array[int]}
	var facing_class := {"north and south": {}, "east and west": {}}
	for name in CLASSES:
		by_class[name] = [] as Array[int]
		rolled[name] = 0
	for i in H1.SEEDS:
		var map := CityGenerator.generate(4400 + i * 31, H1.lattice())
		if map == null:
			continue
		made += 1
		var walks := TutorialWalks.on(map)
		var first := walks.route_for(DaySpec.for_day(1).tutorial_walk())
		var second := walks.route_for(DaySpec.for_day(2).tutorial_walk())
		if first == null or second == null:
			not_hedged["no day 2 walk"] = int(not_hedged.get("no day 2 walk", 0)) + 1
			continue
		var block := second.park_block()
		var why := ""
		if map.starting_purpose(block) != GameEnums.BlockPurpose.PARK: why = "not a park"
		elif block == first.park_block(): why = "day 1's park"
		elif block == CityGenerator.swing_park(map): why = "the swing's park"
		elif map.layout_of(block).open_ground().size != Vector2i.ONE * map.lattice().block(): why = "more than one block"
		if why != "":
			not_hedged[why] = int(not_hedged.get(why, 0)) + 1
			continue
		var rect := ClosurePlanner.calm_area_rect(map, block)
		var cell := second._the_end_cell()
		if not cell.has_area():
			not_hedged["no end cell"] = int(not_hedged.get("no end cell", 0)) + 1
			continue
		hedged += 1
		var side := _side_of(rect, cell)
		line_side[SIDE_NAMES[side]] = int(line_side.get(SIDE_NAMES[side], 0)) + 1
		# The other side of the park that ends at the line's corner: the one the cell's middle is nearest the end of.
		var middle := cell.get_center()
		var other := Vector2i.ZERO
		if side.y != 0:
			other = Vector2i.LEFT if middle.x < rect.get_center().x else Vector2i.RIGHT
		else:
			other = Vector2i.UP if middle.y < rect.get_center().y else Vector2i.DOWN
		var base: Array[Vector2i] = []
		for tile: Vector2i in map.post_tiles():
			base.append(tile)
		var own_roll := absi(hash("%d:%s" % [map.city_seed(), block])) % 4
		for layout in 6:
			var ways := H1._ways_in(rect, "mid2adj", layout) if layout < 4 else H1._ways_in(rect, "mid2opp", layout - 4)
			var posts := base.duplicate()
			posts.append_array(H1._hedge(rect, ways))
			map._blocked.lay_posts(posts)
			var best := -1
			for tile in map.rect_tiles(cell):
				if not map.is_walkable(tile): continue
				var field := map.walk_field(tile)
				for way: Array in ways:
					for gap: Vector2i in way:
						if map.reaches(field, gap) and (best < 0 or map.distance_at(field, gap) < best):
							best = map.distance_at(field, gap)
			var sides: Array[Vector2i] = []
			for way: Array in ways:
				sides.append(_way_side(rect, way))
			var name := CLASSES[0] if sides.has(side) else (CLASSES[1] if sides.has(other) else CLASSES[2])
			if layout < 4:
				(by_class[name] as Array[int]).append(best)
				if layout == own_roll: rolled[name] += 1
			else:
				var pair := "north and south" if layout == 4 else "east and west"
				(facing[pair] as Array[int]).append(best)
				var counts: Dictionary = facing_class[pair]
				counts[name] = int(counts.get(name, 0)) + 1
		map._blocked.lay_posts(base)
	print("H5 block %d, cities %d, day 2's park hedged by the rule in %d; not hedged: %s" % [H1.lattice().block(), made, hedged, not_hedged])
	print("H5 the side of the park the line ends on: %s" % line_side)
	for name in CLASSES:
		print("H5 two sides that meet, %s: tiles from the end cell onto a gap: %s" % [name, H1._stats(by_class[name])])
	print("H5 two sides that meet, the turn rolled from the seed: %s" % rolled)
	for pair: String in facing:
		print("H5 facing sides, %s: tiles from the end cell onto a gap: %s; %s" % [pair, H1._stats(facing[pair]), facing_class[pair]])
	t.check(true, "printed")
