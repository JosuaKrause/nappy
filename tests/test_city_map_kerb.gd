extends RefCounted
## `StreetLattice.curb_beside()`: where the kerb runs beside the carriageway lane a point stands in, the
## place a row that spans the street stands its body (`EventDef.stands_at_its_kerb()`, the
## roadblock). It is the lattice's geometry, so it is asked of points on the first north-south street,
## the first east-west one, and the junction box where they meet, with no map;
## `kerb_across_from()` is asked of a generated one.

## A tile inside the first block, three tiles past the corridor on each axis: ground off the streets.
static func _off_the_corridors() -> Vector2i:
	return Lattices.game().box_size() + Vector2i.ONE * 3

const TILE := float(Tuning.TILE_SIZE)

func run(t: TestRunner) -> void:
	_test_the_road_across_from_each_sidewalk_tile(t)
	_test_a_lane_point_goes_to_its_own_kerb(t)
	_test_a_point_on_a_kerb_stays(t)
	_test_no_kerb_outside_one_corridors_carriageway(t)
	_test_a_lane_point_goes_to_the_middle_of_its_street(t)
	_test_the_road_across_from_each_sidewalk_tile_where_the_two_directions_differ(t)

## `CityMap.kerb_across_from()` on a generated map: from each of the two sidewalk tiles beside a
## kerb, on either side of a corridor and along either axis, it is the road tile against that kerb,
## the same tile from both, with the point's own place along the street kept. The first sidewalk
## tile found at each offset of the sidewalk bands is asked, so each of the eight answers is its own
## check; the generated map is the one that has corridors, junctions and blocks round them.
func _test_the_road_across_from_each_sidewalk_tile(t: TestRunner) -> void:
	var map := CityGenerator.generate(4242, Lattices.game())
	var near_road := Lattices.game().sidewalk()
	var asked := {}
	var size := map.size_in_tiles()
	for y in size.y:
		for x in size.x:
			var tile := Vector2i(x, y)
			var inward := map.pavement_inward(tile)
			if inward == Vector2i.ZERO:
				continue
			var along_x := inward.x != 0
			var street := Lattices.game().streets(along_x)
			var offset := street.offset_at(x if along_x else y)
			var key := "%s:%d" % ["x" if along_x else "y", offset]
			if asked.has(key) or not street.sidewalk_lanes().has(offset):
				continue
			asked[key] = true
			var base := (x if along_x else y) - offset
			var road := base + (near_road if offset < near_road else street.road_end() - 1)
			var at := map.tile_to_world(tile)
			var answer := map.kerb_across_from(at)
			var answered := map.world_to_tile(answer)
			var road_tile := Vector2i(road, y) if along_x else Vector2i(x, road)
			t.check(answered == road_tile and Tile.is_road(map.tile_type_at_world(answer)),
					"from the sidewalk tile at offset %d of an %s-axis corridor the road tile "
					% [offset, key.left(1)] + "against its kerb is at %s (it answers %s)"
					% [road_tile, answered])
			var along := y if along_x else x
			t.check(answer.y == at.y if along_x else answer.x == at.x,
					"%s keeps its place along the street (%d)" % [key, along])
	t.check(asked.size() == 8, "all eight sidewalk offsets were found and asked (%d)" % asked.size())
	var road := map.tile_to_world(_a_road_tile(map))
	t.check(map.kerb_across_from(road) == Vector2.INF, "a point on the carriageway has no kerb across")

## `kerb_across_from()` on streets seven tiles wide up the screen and six across it, hand-drawn: the street running
## up at x = 15 to 21 (sidewalk 15 and 16, road 17 to 19, sidewalk 20 and 21) and the one across at y = 14 to 19
## (sidewalk 14 and 15, road 16 and 17, sidewalk 18 and 19), each asked in a block's rows or columns. From both
## sidewalk tiles beside a kerb it is the road tile against it, so the counts of tiles to the road are the
## street's own and not the other direction's.
func _test_the_road_across_from_each_sidewalk_tile_where_the_two_directions_differ(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.seven_up_six_across(8, 2))
	Lattices.lay_a_street(map, Vector2i(15, 0), 12, true)
	Lattices.lay_a_street(map, Vector2i(22, 14), 8, false)
	var up_street := {15: 17, 16: 17, 20: 19, 21: 19}
	for x: int in up_street:
		var answered := map.world_to_tile(map.kerb_across_from(map.tile_to_world(Vector2i(x, 9))))
		t.check(answered == Vector2i(up_street[x], 9),
				"from the sidewalk at x = %d of a street seven wide the road is at x = %d (it answers %s)"
				% [x, up_street[x], answered])
	var across_street := {14: 16, 15: 16, 18: 17, 19: 17}
	for y: int in across_street:
		var answered := map.world_to_tile(map.kerb_across_from(map.tile_to_world(Vector2i(25, y))))
		t.check(answered == Vector2i(25, across_street[y]),
				"from the sidewalk at y = %d of a street six wide the road is at y = %d (it answers %s)"
				% [y, across_street[y], answered])

## The first carriageway tile found by scanning from the map's corner.
func _a_road_tile(map: CityMap) -> Vector2i:
	var size := map.size_in_tiles()
	for y in size.y:
		for x in size.x:
			var tile := Vector2i(x, y)
			if Tile.is_road(map.tile_type_at_world(map.tile_to_world(tile))):
				return tile
	return Vector2i.ZERO

## A point in either carriageway lane goes across its street to the kerb on its own side, 64px or
## 128px from the corridor's edge, and stays where it was along the street.
func _test_a_lane_point_goes_to_its_own_kerb(t: TestRunner) -> void:
	for side in 2:
		var lane := Lattices.up().road_lanes()[side]
		var kerb := (Lattices.up().road_start() if side == 0 else Lattices.up().road_end()) * TILE
		var north_south := _centre(Vector2i(lane, _off_the_corridors().y)) + Vector2(3.0, 5.0)
		t.check(Lattices.game().curb_beside(north_south).is_equal_approx(Vector2(kerb, north_south.y)),
				"a point in the lane at %.0fpx across a north-south street goes to the kerb at %.0fpx"
				% [north_south.x, kerb])
		lane = Lattices.across().road_lanes()[side]
		kerb = (Lattices.across().road_start() if side == 0 else Lattices.across().road_end()) * TILE
		var east_west := _centre(Vector2i(_off_the_corridors().x, lane)) + Vector2(-4.0, 2.0)
		t.check(Lattices.game().curb_beside(east_west).is_equal_approx(Vector2(east_west.x, kerb)),
				"a point in the lane at %.0fpx across an east-west street goes to the kerb at %.0fpx"
				% [east_west.y, kerb])

## A point already on either kerb line is where asking again puts it, so a body moved there and
## stood again (`EventInstance.move_to()`) stays.
func _test_a_point_on_a_kerb_stays(t: TestRunner) -> void:
	var along := _centre(_off_the_corridors()).y
	for kerb: float in [Lattices.up().road_start() * TILE, Lattices.up().road_end() * TILE]:
		var on_it := Vector2(kerb, along)
		t.check(Lattices.game().curb_beside(on_it) == on_it, "a point on the kerb at %.0fpx stays" % kerb)
		var once := Lattices.game().curb_beside(on_it + Vector2(-9.0, 0.0))
		t.check(Lattices.game().curb_beside(once) == once,
				"a point 9px short of the kerb at %.0fpx, stood twice, stays where once put it" % kerb)

## `StreetLattice.street_middle_beside()`: a point in either carriageway lane goes to the middle of its
## street, whichever lane, on either axis, with its place along the street kept; a sidewalk, a
## junction box and ground off the streets stay.
func _test_a_lane_point_goes_to_the_middle_of_its_street(t: TestRunner) -> void:
	for side in 2:
		var north_south := _centre(Vector2i(Lattices.up().road_lanes()[side], _off_the_corridors().y)) + Vector2(3.0, 5.0)
		t.check(Lattices.game().street_middle_beside(north_south).is_equal_approx(Vector2(Lattices.up().middle() * TILE, north_south.y)),
				"a point in the lane at %.0fpx across a north-south street goes to its middle" % north_south.x)
		var east_west := _centre(Vector2i(_off_the_corridors().x, Lattices.across().road_lanes()[side])) + Vector2(-4.0, 2.0)
		t.check(Lattices.game().street_middle_beside(east_west).is_equal_approx(Vector2(east_west.x, Lattices.across().middle() * TILE)),
				"a point in the lane at %.0fpx across an east-west street goes to its middle" % east_west.y)
	var sidewalk := _centre(Vector2i(1, _off_the_corridors().y))
	t.check(Lattices.game().street_middle_beside(sidewalk) == sidewalk, "a sidewalk point stays")
	var box_middle := _centre(Vector2i(Lattices.game().sidewalk(), Lattices.game().sidewalk()))
	t.check(Lattices.game().street_middle_beside(box_middle) == box_middle, "a junction box point stays")
	var block := _centre(_off_the_corridors())
	t.check(Lattices.game().street_middle_beside(block) == block, "a point off the streets stays")

## No kerb is beside a sidewalk, a junction box (in both corridors at once, with no one kerb) or
## ground off the streets: the point is kept.
func _test_no_kerb_outside_one_corridors_carriageway(t: TestRunner) -> void:
	var sidewalk := _centre(Vector2i(1, _off_the_corridors().y))
	t.check(Lattices.game().curb_beside(sidewalk) == sidewalk, "a sidewalk point stays")
	var box_middle := _centre(Vector2i(Lattices.game().sidewalk(), Lattices.game().sidewalk()))
	t.check(Lattices.game().curb_beside(box_middle) == box_middle, "a point in a junction box's middle stays")
	var zebra := _centre(Vector2i(Lattices.game().sidewalk(), 0))
	t.check(Lattices.game().curb_beside(zebra) == zebra, "a point on a junction box's zebra stays")
	var block := _centre(_off_the_corridors())
	t.check(Lattices.game().curb_beside(block) == block, "a point off the streets stays")

## The centre of `tile` in world space: tiles are `Tuning.TILE_SIZE` square from the origin.
func _centre(tile: Vector2i) -> Vector2:
	return (Vector2(tile) + Vector2(0.5, 0.5)) * TILE
