extends RefCounted
## `GroundPaving`, where the things that lie on the ground's floors are: on the game's streets, on roads of four and five
## tiles and on other widths a run may be started on, each crossing is whole bars on the middle of its road, a street's
## curbs run its whole length, its line is whole dashes and the bar before a crossing fills its half of the road, a street
## that ends has the curb go on over its mouth, a thing shows on its own floor alone, a route's curb is the tinted one,
## and a park's paths are laid without a gap and keep their stones where they come out.
##
## The maps are hand-made: a lattice laid with streets by the game's own writer (`StreetLayout.lay()`), with what the case
## needs painted on it. The region is a recorder, so what is read is the picture, the rectangle and the place its repeats
## start that the paving asks for; how a region draws them is `tests/test_scenery_region.gd`'s.

## A region that writes down what is laid over its tiles.
class Recorder extends SceneryRegion:
	var _put: Array[Dictionary] = []

	## Overrides SceneryRegion.put.
	func put(picture_source: int, rect: Rect2, anchor: Vector2) -> void:
		_put.append({"source": picture_source, "rect": rect, "anchor": anchor})

	## Every part laid of the pictures whose name begins with `named`.
	func parts_of(named: String) -> Array[Dictionary]:
		var sources: Array[int] = []
		for picture in GroundKit.names():
			if String(picture).begins_with(named):
				sources.append(GroundKit.source_of(picture))
		return _put.filter(func(part: Dictionary) -> bool: return part.source in sources)

	## Every part laid.
	func parts() -> Array[Dictionary]:
		return _put

func run(t: TestRunner) -> void:
	for lattice in _lattices():
		_test_a_crossing_is_whole_bars_on_the_middle_of_its_road(t, lattice)
		_test_a_street_has_its_curbs_and_its_line_all_along(t, lattice)
		_test_everything_stays_on_the_tile_it_is_laid_for(t, lattice)
	_test_a_street_that_ends_has_a_curb_over_its_mouth(t)
	_test_a_routes_curb_is_the_tinted_one(t)
	_test_nothing_of_a_street_is_on_a_precinct(t)
	_test_a_sidewalks_slabs_begin_at_the_houses(t)
	_test_the_main_roads_crossing_is_two_dotted_lines_and_none_at_the_tunnel(t)
	_test_every_curve_of_a_path_has_its_pictures(t)
	_test_a_way_keeps_its_stones_where_it_comes_out(t)
	_test_a_parks_paths_are_whole_from_its_sides_to_the_round_place(t)
	_test_a_playground_has_concrete_all_round(t)

func _lattices() -> Array[StreetLattice]:
	return [Lattices.game(), Lattices.nine_up_eight_across(8, 2),
			StreetLattice.new(CitySizes.read({"block": "11x12", "tile": "40x28", "streets-up": "96,176", "streets-across": "64,80"}))]

func _streets(lattice: StreetLattice) -> CityMap:
	var map := CityMap.new(lattice)
	StreetLayout.lay(map)
	return map

## What is laid over the tiles of `tiles` on the first day.
func _laid(map: CityMap, tiles: Rect2i, source := -1) -> Recorder:
	var region := Recorder.new()
	var paving := GroundPaving.new(map)
	for y in range(tiles.position.y, tiles.end.y):
		for x in range(tiles.position.x, tiles.end.x):
			var tile := Vector2i(x, y)
			var of_tile := GroundTiles.source_for(map, tile, 1) if source < 0 else source
			if of_tile >= 0:
				paving.lay_on(region, tile, map.grid().rect_of(Rect2i(tile, Vector2i.ONE)), of_tile)
	return region

## The least rectangle round `parts`, and how many px they cover together.
func _round(parts: Array[Dictionary]) -> Rect2:
	var whole: Rect2 = parts[0].rect if not parts.is_empty() else Rect2()
	for part in parts:
		whole = whole.merge(part.rect as Rect2)
	return whole

func _area(parts: Array[Dictionary]) -> float:
	var area := 0.0
	for part in parts:
		area += (part.rect as Rect2).get_area()
	return area

func _test_a_crossing_is_whole_bars_on_the_middle_of_its_road(t: TestRunner, lattice: StreetLattice) -> void:
	var map := _streets(lattice)
	var region := _laid(map, lattice.box_rect(Vector2i.ONE))
	var road := Vector2(lattice.up().middle_px(1), lattice.across().middle_px(1))
	for way: String in ["up", "across"]:
		var street := lattice.up() if way == "up" else lattice.across()
		var bars := _round(region.parts_of("crossing_" + way))
		var wide := bars.size.x if way == "up" else bars.size.y
		var middle := bars.get_center().x if way == "up" else bars.get_center().y
		var every := 24.0 if way == "up" else 16.0
		t.check(wide > street.road_px() - every and wide <= street.road_px() and is_zero_approx(fposmod(wide, every)),
				"a crossing over a road of %d px is as many whole bars as fit (%d px)" % [street.road_px(), wide])
		t.check(absf(middle - (road.x if way == "up" else road.y)) <= 0.5, "and lies on the road's middle")
	t.check(region.parts_of("corner_").size() > 0, "the box has its corners")
	region.free()

func _test_a_street_has_its_curbs_and_its_line_all_along(t: TestRunner, lattice: StreetLattice) -> void:
	var map := _streets(lattice)
	var block := lattice.block_rect(Vector2i.ONE)
	var up := Rect2i(lattice.up().start_of(1), block.position.y, lattice.up().width(), block.size.y)
	var across := Rect2i(block.position.x, lattice.across().start_of(1), block.size.x, lattice.across().width())
	for runs_up: bool in [true, false]:
		var tiles := up if runs_up else across
		var street := lattice.streets(runs_up)
		var ground := map.grid().rect_of(tiles)
		var region := _laid(map, tiles)
		var low := (ground.position.x if runs_up else ground.position.y) + street.sidewalk_px()
		var places := {"curb_e" if runs_up else "curb_s": low - 8.0, "curb_w" if runs_up else "curb_n": low + street.road_px()}
		for picture: String in places:
			var parts := region.parts_of(picture)
			var strip := _round(parts)
			t.check(is_equal_approx(strip.position.x if runs_up else strip.position.y, places[picture] as float),
					"%s lies at its place across the street (%s)" % [picture, strip])
			t.check(is_equal_approx(strip.size.y if runs_up else strip.size.x, ground.size.y if runs_up else ground.size.x)
					and is_equal_approx(_area(parts), strip.get_area()), "and runs the whole block with no gap, once")
		var line := _round(region.parts_of("line_up" if runs_up else "line_across"))
		var from := line.position.x if runs_up else line.position.y
		var long := line.size.y if runs_up else line.size.x
		var room := ground.size.y if runs_up else ground.size.x
		var off := line.get_center() - ground.get_center()
		t.check(is_equal_approx(from, low + street.road_px() * 0.5 - 6.0) and is_zero_approx(fposmod(long, 64.0))
				and long > room - 64.0 and absf(off.y if runs_up else off.x) <= 0.5,
				"the line is as many whole dashes as the block has room for, on its middle (%s in %d px)" % [line, room])
		# The bar of the cars that go to the lower or the right end, on their half of the road.
		var bar := region.parts_of("stop_south" if runs_up else "stop_east")
		var whole := _round(bar)
		var wide := whole.size.x if runs_up else whole.size.y
		t.check(_area(bar) >= whole.get_area() and wide > street.road_px() * 0.5 - 14.0 and wide < street.road_px() * 0.5,
				"the bar before the crossing fills its half of the road (%d of %d px)" % [wide, street.road_px() * 0.5])
		region.free()

func _test_everything_stays_on_the_tile_it_is_laid_for(t: TestRunner, lattice: StreetLattice) -> void:
	var map := _streets(lattice)
	var tiles := lattice.with_the_streets_round(lattice.block_rect(Vector2i.ONE))
	var strays := 0
	var asked := 0
	for y in range(tiles.position.y, tiles.end.y):
		for x in range(tiles.position.x, tiles.end.x):
			var one := Rect2i(x, y, 1, 1)
			var region := _laid(map, one)
			for part in region.parts():
				asked += 1
				strays += int(not map.grid().rect_of(one).encloses(part.rect as Rect2))
			region.free()
	t.check(asked > 0 and strays == 0, "a tile draws only what is over it (%d of %d stray)" % [strays, asked])

## The street running up ends at the one running across: its arm's mouth is sidewalk on the map.
func _test_a_street_that_ends_has_a_curb_over_its_mouth(t: TestRunner) -> void:
	var lattice := Lattices.game()
	var map := _streets(lattice)
	var box := lattice.box_rect(Vector2i.ONE)
	var mouth := Rect2i(box.position.x + lattice.up().road_start(), box.position.y, lattice.up().road(), lattice.sidewalk())
	map.fill_rect(mouth, GameEnums.TileType.SIDEWALK)
	var region := _laid(map, mouth)
	var curb := _round(region.parts_of("curb_s"))
	var ground := map.grid().rect_of(mouth)
	t.check(is_equal_approx(curb.size.x, ground.size.x) and is_equal_approx(curb.end.y, ground.end.y),
			"the curb goes on over the mouth, along the road (%s in %s)" % [curb, ground])
	t.check(region.parts_of("crossing").is_empty(), "and no crossing leads into it")
	region.free()
	var corners := _laid(map, box)
	t.check(corners.parts_of("ramp_").size() > 0, "a corner with one crossing has one lowered curb")
	corners.free()

func _test_a_routes_curb_is_the_tinted_one(t: TestRunner) -> void:
	var lattice := Lattices.game()
	var map := _streets(lattice)
	var block := lattice.block_rect(Vector2i.ONE)
	var curb := Rect2i(lattice.up().start_of(1) + lattice.up().curb_lanes()[0], block.position.y + 1, 1, 1)
	var region := _laid(map, curb, GroundTiles.route_twin_of(GroundTiles.SIDEWALK_KERB_E))
	t.check(region.parts().any(func(part: Dictionary) -> bool:
			return part.source == GroundKit.tinted_source_of(&"curb_e")) and region.parts_of("curb_e").is_empty(),
			"a curb on her route is the yellow one")
	region.free()

func _test_nothing_of_a_street_is_on_a_precinct(t: TestRunner) -> void:
	var lattice := Lattices.game()
	var block := lattice.block_rect(Vector2i.ONE)
	var region := _laid(_streets(lattice), Rect2i(lattice.up().start_of(1), block.position.y, lattice.up().width(), block.size.y),
			GroundTiles.PRECINCT)
	t.check(region.parts().is_empty(), "a precinct has no curb, line or cover (%d)" % region.parts().size())
	region.free()

## In every street, whatever a block measures, a course of slabs begins at the low edge of the street, which is the wall of the
## houses there.
func _test_a_sidewalks_slabs_begin_at_the_houses(t: TestRunner) -> void:
	for lattice in _lattices():
		var paving := GroundPaving.new(_streets(lattice))
		for index in 3:
			var tile := Vector2i(lattice.up().start_of(index), lattice.across().start_of(index))
			var from := paving.floor_from(tile, GroundTiles.SIDEWALK)
			var street := Vector2(lattice.up().start_px(index), lattice.across().start_px(index))
			t.check(is_zero_approx(fposmod(street.x - from.x, 32.0)) and is_zero_approx(fposmod(street.y - from.y, 20.0)),
					"the slabs of street %d start at its edge" % index)

func _test_the_main_roads_crossing_is_two_dotted_lines_and_none_at_the_tunnel(t: TestRunner) -> void:
	var lattice := Lattices.game()
	var map := CityMap.new(lattice)
	map.lay_main_road(1)
	StreetLayout.lay(map)
	var road := Rect2i(lattice.up().start_of(1) + lattice.up().road_start(), 0, lattice.up().road(), lattice.sidewalk())
	for number: int in [1, 0]:
		var arm := Rect2i(road.position + Vector2i(0, lattice.across().start_of(number)), road.size)
		var region := _laid(map, arm)
		var ground := map.grid().rect_of(arm)
		if number == 0:
			t.check(region.parts_of("crossing_").is_empty() and not region.parts_of("line_main").is_empty(),
					"the main road's last tiles before the tunnel are road, with its line")
		else:
			var north := _round(region.parts_of("crossing_main_n"))
			var south := _round(region.parts_of("crossing_main_s"))
			t.check(is_equal_approx(north.position.y, ground.position.y) and is_equal_approx(south.end.y, ground.end.y)
					and region.parts_of("crossing_up").is_empty(), "the main road's crossing is a dotted line at each of its edges")
		region.free()

## Every curve a park's path may take has a picture each way it can go, as long as the curve and as wide as the path beside what
## it goes aside, so that it meets the straight lengths before and after it.
func _test_every_curve_of_a_path_has_its_pictures(t: TestRunner) -> void:
	var up := GroundKit.size_of(&"path_up").x
	var across := GroundKit.size_of(&"path_across").y
	for far: int in ParkPaths.CURVES:
		var long: int = ParkPaths.CURVES[far]
		for end: String in ["e", "w"]:
			t.check(GroundKit.size_of(StringName("path_up_%d_%s" % [far, end])) == Vector2(up + far, long),
					"a path up that goes %d px to the %s has its picture" % [far, end])
		for end: String in ["n", "s"]:
			t.check(GroundKit.size_of(StringName("path_across_%d_%s" % [far, end])) == Vector2(long, across + far),
					"a path across that goes %d px to the %s has its picture" % [far, end])

## **Where a way comes out it keeps its whole row of stones**, and nothing laid after the stones lies over them: parks of one
## block, whose open place is the small one, and of a larger block, whose open place is the large one.
func _test_a_way_keeps_its_stones_where_it_comes_out(t: TestRunner) -> void:
	var asked := {}
	var covered := 0
	for size: String in ["10x10", "18x18"]:
		var lattice := StreetLattice.new(CitySizes.read({"block": size}))
		var map := _streets(lattice)
		var blocks: Array[Vector2i] = []
		for number in 6:
			var block := Vector2i(1 + number % 6, 2)
			_lay_a_park(map, block)
			blocks.append(block)
		var region := _laid(map, _rects_round(lattice, blocks))
		var parts := region.parts()
		var stones := region.parts_of("mouth_")
		for index in parts.size():
			if not parts[index] in stones:
				continue
			for later in range(index + 1, parts.size()):
				covered += int((parts[later].rect as Rect2).intersects(parts[index].rect as Rect2))
		var row := GroundKit.size_of(&"mouth_n").x * GroundKit.size_of(&"mouth_n").y
		var level := GroundKit.size_of(&"mouth_e").x * GroundKit.size_of(&"mouth_e").y
		var rows := 0.0
		for block in blocks:
			var paths := map.park_layout(block).paths()
			asked[paths.place()] = true
			for way in paths.runs():
				rows += row if way.toward().x == 0 else level
		t.check(rows > 0.0 and is_equal_approx(_area(stones), rows), "blocks of %s: every way has a whole row where it comes out (%d px of %d)"
				% [size, int(_area(stones)), int(rows)])
		region.free()
	t.check(asked.has(&"small") and asked.has(&"large"), "a small and a large open place were asked (%s)" % [asked.keys()])
	t.check(covered == 0, "nothing lies over the stones (%d parts do)" % covered)

## The least rectangle of tiles round `blocks`.
func _rects_round(lattice: StreetLattice, blocks: Array[Vector2i]) -> Rect2i:
	var whole := lattice.block_rect(blocks[0])
	for block in blocks:
		whole = whole.merge(lattice.block_rect(block))
	return whole

## The lot of `block` as a park, with the playground its layout gives it, as the generator carves one.
func _lay_a_park(map: CityMap, block: Vector2i) -> void:
	var tiles := map.lattice().block_rect(block)
	map.fill_rect(tiles, GameEnums.TileType.PARK)
	var layout := BlockLayout.new()
	layout.carve_open_ground(tiles)
	map.carve_block(block, layout)
	layout.carve_playground(map.park_layout(block).playground())
	map.fill_rect(layout.playground_rect(), GameEnums.TileType.PLAYGROUND)
	map.plan_block(block, BlockPlan.of(GameEnums.BlockPurpose.PARK))

## A park on a hand-made map. Where the ways run is `tests/test_park_layout.gd`'s;
## here they are laid: gravel all the way from each side a way comes out on to the round place, with a row of setts at the side.
func _test_a_parks_paths_are_whole_from_its_sides_to_the_round_place(t: TestRunner) -> void:
	var lattice := Lattices.game()
	var map := _streets(lattice)
	var block := Vector2i(2, 2)
	var tiles := lattice.block_rect(block)
	_lay_a_park(map, block)
	var paths := map.park_layout(block).paths()
	var region := _laid(map, tiles)
	t.check(paths.runs().size() > 1 and not region.parts_of("round_").is_empty(), "the park has paths that meet")
	var gravel := region.parts_of("path_") + region.parts_of("round_")
	for way in paths.runs():
		var points := way.points()
		var bare := 0
		for index in range(1, points.size()):
			for step in 21:
				var at := points[index - 1].lerp(points[index], step / 20.0)
				bare += int(not gravel.any(func(part: Dictionary) -> bool: return (part.rect as Rect2).grow(0.5).has_point(at)))
		t.check(bare == 0, "a way is gravel from end to end (%d places bare)" % bare)
	t.check(region.parts_of("mouth_").size() >= paths.runs().size(), "and has its setts where it comes out")
	region.free()

## A playground's floor begins at its own corner, with a band of concrete along every side, whatever its
## tiles measure and whichever of the two floors it has.
func _test_a_playground_has_concrete_all_round(t: TestRunner) -> void:
	for lattice in _lattices():
		var map := _streets(lattice)
		var block := Vector2i(2, 2)
		_lay_a_park(map, block)
		var tiles := map.layout_of(block).playground_rect()
		var ground := map.tile_rect_to_world(tiles)
		var region := _laid(map, tiles)
		for side: String in ["n", "s", "w", "e"]:
			var band := _round(region.parts_of("play_edge_" + side))
			var long := band.size.x if side in ["n", "s"] else band.size.y
			t.check(ground.encloses(band) and is_equal_approx(long, ground.size.x if side in ["n", "s"] else ground.size.y),
					"the concrete runs the whole %s side (%s of %s)" % [side, band, ground])
		t.check(GroundPaving.new(map).floor_from(tiles.position, GroundTiles.play_floor_of(map, block)) == ground.position,
				"its floor begins at its corner")
		region.free()
