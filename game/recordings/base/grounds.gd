extends RefCounted
## What the old game's own classes answer of the ground: the streets, a sidewalk, the lanes a body shuts, the shapes.

const Asking := preload("asking.gd")
const Inputs := Asking.Inputs
const Answers := Asking.Answers


func ask_all(a: Asking) -> void:
	a.ask("city sizes", func(i: Inputs, o: Answers) -> void:
		var sizes := _sizes(i, true)
		o.text(sizes.words())
		o.text(sizes.refusal()))
	a.ask("streets", _streets)
	a.ask("a sidewalk", _sidewalk)
	a.ask("shut lanes", _shut_lanes, 10)
	a.ask("shapes", _shapes)
	a.ask("shapes' outlines", _outlines, 10)
	a.ask("lines and outlines", _lines)
	a.ask("moving things", _moving)
	a.ask("ground rules", func(i: Inputs, o: Answers) -> void:
		var words: Array[String] = ["0.643,1", "1,1", "0.4,0.7", "0.39,1", "1", "a,1", "1e0,.5", "+0.9,1.0", "0.5,1.01", ""]
		var rule := GroundRule.read({"up-the-screen": words[i.whole(0, 9)]})
		o.text(rule.refusal()); o.text(rule.words()); o.yes(rule.same_as(GroundRule.shipped()))
		var way := i.place()
		o.place(rule.travel().of_seen(way)); o.place(rule.travel().seen(way)); o.number(rule.reach().length(way))
		o.number(rule.travel().pace(way)); o.place(rule.drawn().heading_of_seen(way))
		o.place(rule.drawn().heading_seen(way)); o.place(rule.travel().step(way, 3.7)))
	a.ask("boxes", _boxes, 10)


## The city's sizes: the game's, or others a city stands on, and with `any` ones it does not.
func _sizes(i: Inputs, any := false) -> CitySizes:
	var asked := {}
	var tiles: Array[String] = ["32x32", "28x48", "48x30", "40x44"]
	if any:
		tiles.append_array(["31x32", "32", "-32x32", "axb"])
	if i.yes():
		asked["tile"] = tiles[i.whole(0, tiles.size() - 1)]
	if i.yes():
		asked["block"] = "%dx%d" % [i.whole(9 if any else 10, 14), 13]
	for way: String in ["up", "across"]:
		if i.yes():
			var streets: Array[String] = ["64,64", "72,96", "80,128", "96,208", "64,144"]
			if any:
				streets.append_array(["65,96", "60,96", "64,300", "64,65", "64"])
			asked["streets-" + way] = streets[i.whole(0, streets.size() - 1)]
	if any and i.yes():
		asked["house-rows"] = str(i.whole(1, 7))
		asked["archways"] = str(i.whole(0, 3))
		asked["roof-reach"] = str(i.whole(-4, 40))
	return CitySizes.read(asked)


func _streets(i: Inputs, o: Answers) -> void:
	var lattice := StreetLattice.new(_sizes(i))
	var place := i.ground()
	var tile := i.cell(-30, 280)
	var junction := i.cell(-1, 12)
	var vertical := i.yes()
	var corner := i.cell(0, 1)
	o.cell(lattice.map_tiles()); o.rect(lattice.block_rect(junction)); o.cell(lattice.block_of(tile))
	o.rect(lattice.blocks_rect(Rect2i(junction, Vector2i(2, 3)))); o.rect(lattice.box_rect(junction))
	o.place(lattice.box_middle(junction)); o.rect(lattice.corner_rect(junction, corner))
	o.place(lattice.curb_corner(junction, corner)); o.cell(lattice.junction_at(tile)); o.cell(lattice.offsets_at(tile))
	o.number(lattice.road_px_at(tile)); o.whole(lattice.street_at(vertical, tile.x))
	o.cell(lattice.sidewalk_side_at(tile)); o.cell(lattice.streets_before(tile))
	var rect := lattice.street_rect(junction, vertical)
	o.rect(rect)
	for band in lattice.sidewalk_bands(rect, vertical):
		o.rect(band)
	o.rect(lattice.with_the_streets_round(rect)); o.number(lattice.tightest_turn()); o.place(lattice.curb_beside(place))
	o.place(lattice.street_middle_beside(place)); o.whole(lattice.widest_street())
	for value: float in [lattice.widest_street_px(), lattice.widest_road_px(), lattice.narrowest_sidewalk_px(),
			lattice.widest_sidewalk_px(), lattice.nearest_far_lane_px(), lattice.longest_period_px()]:
		o.number(value)
	var street := lattice.streets(vertical)
	var offset := i.whole(0, street.width() - 1)
	for lanes: Array[int] in [street.curb_lanes(), street.sidewalk_lanes(), street.road_lanes()]:
		for lane in lanes:
			o.whole(lane)
	var lane := street.lane(offset)
	o.yes(lane != null)
	if lane != null:
		o.number(lane.line()); o.place(lane.band()); o.number(lane.curb_side()); o.yes(lane.is_inner())
	o.number(street.far_lane_px()); o.number(street.frontage_tile_px()); o.number(street.road_px())
	o.yes(street.is_on_the_sidewalk_of(tile.x, tile.x + offset)); o.whole(street.block_middle(junction.x))
	o.number(street.middle_px(junction.x)); o.whole(street.coordinate_at(place.x)); o.number(street.into_px(place.x))
	o.number(street.sidewalk_middle_px(offset)); o.number(street.px_of(tile.y))
	var grid := lattice.grid()
	o.cell(grid.tile_at(place)); o.place(grid.start_of(tile)); o.place(grid.size_of(tile)); o.place(grid.middle_of(tile))
	o.number(grid.span_from(place, vertical, offset)); o.rect(grid.rect_of(Rect2i(tile, corner + Vector2i(1, 4))))
	var outward: Vector2i = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT][i.whole(0, 3)]
	o.number(grid.size_beyond(rect, outward)); o.whole(grid.most_tiles_in(absf(place.x)))
	o.number(Building.door_reach(lattice)); o.number(SealPlanner.alley_mouth_body_reach(lattice, vertical))


func _sidewalk(i: Inputs, o: Answers) -> void:
	var lattice := StreetLattice.new(_sizes(i))
	var junction := i.cell(0, 10)
	var key := Vector3i(junction.x, junction.y, i.whole(0, 1))
	var side := StreetSide.new(lattice, key, lattice.streets(key.z == 1).curb_lanes()[i.whole(0, 1)])
	o.whole(side.lane()); o.cell(side.toward_the_road()); o.rect(side.tiles()); o.rect(side.ground())
	o.rect(side.curb_lane()); o.cell(side.block()); o.rect(side.stretch(i.yes(), i.whole(1, 4), 2))
	var x := i.between(1.0, 90.0)
	var foot := side.foot_at(i.between(0.0, 4000.0), Vector2(x, 17.3), i.between(0.0, 20.0))
	o.rect(foot); o.rect(side.cross_section(foot, i.whole(0, 3)))
	o.rect(side.ground_before(Rect2i(side.tiles().position + i.cell(-2, 2), Vector2i(2, 1)), 1))


func _shut_lanes(i: Inputs, o: Answers) -> void:
	var lanes := ShutLanes.new(StreetLattice.new(_sizes(i)))
	for _body in 2:
		var at := i.ground()
		lanes.shut_by(_shape(i), at, _way(i))
	for tiles: Array[Vector2i] in [lanes.up(), lanes.across()]:
		o.whole(tiles.size())
		for tile in tiles:
			o.cell(tile)


func _shape(i: Inputs) -> GroundShape:
	var long := i.between(0.0, 90.0)
	var wide := i.between(0.0, 60.0)
	match i.whole(0, 3):
		0: return GroundShape.point(wide)
		1: return GroundShape.segment(long, wide)
		2: return GroundShape.band(long)
	return GroundShape.rect(Vector2(long, wide))


func _way(i: Inputs) -> Vector2:
	var ways: Array[Vector2] = [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP, Vector2(1, 1), Vector2.ZERO]
	var way := i.whole(0, 9)
	if way < 6:
		return ways[way]
	var x := i.between(-3.0, 3.0)
	return Vector2(x, i.between(-3.0, 3.0))


func _shapes(i: Inputs, o: Answers) -> void:
	var shape := _shape(i)
	var way := _way(i)
	var at := i.ground()
	var x := i.between(-120.0, 120.0)
	var point := at + Vector2(x, i.between(-120.0, 120.0))
	var velocity := _way(i) * i.between(0.0, 150.0)
	o.number(shape.reach()); o.yes(shape.covers(point, at, way)); o.place(shape.nearest_to(point, at, way))
	x = i.between(1.0, 90.0)
	o.yes(shape.reaches_over(Rect2(point, Vector2(x, 40.0)), at, way)); o.number(shape.distance_to_spine(point - at))
	o.number(shape.field_distance(at, way, velocity, point))
	for tile in shape.tiles_under(TileGrid.even(), at, way):
		o.cell(tile)
	o.number(Field.falloff(absf(x), 3.0, 20.0, 60.0))


func _outlines(i: Inputs, o: Answers) -> void:
	var shape := _shape(i)
	var way := _way(i)
	var at := i.ground()
	o.places(shape.field_outline(at, way, _way(i) * i.between(0.0, 150.0), i.between(1.0, 200.0), i.whole(3, 40)))
	o.places(shape.field_outline(at, way, Vector2.ZERO, 30.0, i.whole(3, 40))); o.places(shape.shadow_outline(at, way))
	for oval in shape.paired_shadow_ovals(at, way, 3.3):
		o.rect(oval)
	for outline in shape.paired_shadow_outlines(at, way, 3.3):
		o.places(outline)
	for oval in shape.shadow_ovals(at):
		o.rect(oval)


func _corner(i: Inputs) -> Vector2:
	if i.yes():
		return Vector2(i.cell(-3, 3)) * 16.0
	var x := i.between(-60.0, 60.0)
	return Vector2(x, i.between(-60.0, 60.0))


func _lines(i: Inputs, o: Answers) -> void:
	var corners := PackedVector2Array()
	for _nth in i.whole(4, 9):
		corners.append(_corner(i))
	var a := corners[0]
	var b := corners[1]
	var c := corners[2]
	var d := corners[3]
	o.place(Geometry2D.get_closest_point_to_segment(a, b, c))
	o.places(Geometry2D.get_closest_points_between_segments(a, b, c, d))
	var crossing: Variant = Geometry2D.segment_intersects_segment(a, b, c, d)
	o.yes(crossing != null)
	if crossing != null:
		o.place(crossing as Vector2)
	var place := _corner(i)
	o.yes(Geometry2D.is_point_in_polygon(place, corners)); o.yes(Geometry2D.is_polygon_clockwise(corners))
	o.places(Geometry2D.convex_hull(corners))
	for triangles: PackedInt32Array in [Geometry2D.triangulate_polygon(corners),
			Geometry2D.triangulate_polygon(Geometry2D.convex_hull(corners))]:
		o.whole(triangles.size())
		for corner in triangles:
			o.whole(corner)


func _moving(i: Inputs, o: Answers) -> void:
	var way := _way(i)
	var sector := i.whole(0, 7)
	var travelled := i.between(-300.0, 900.0)
	var share := i.between(0.0, 1.2)
	o.whole(EightDirection.nearest(way)); o.whole(EightDirection.update(sector, way, 0.5))
	o.place(EightDirection.way(sector)); o.yes(EightDirection.is_mirrored(sector)); o.whole(EightDirection.mirror_of(sector))
	o.number(WheelBob.lift(travelled, share)); o.text(RollingWheels.picture("wheel", sector, travelled))
	o.number(RollingWheels.lift(travelled, share)); o.whole(RollingWheels.drawing(travelled, share))
	var stride := Stride.new(2 * i.whole(1, 9), i.between(5.0, 90.0))
	o.whole(stride.picture_after(travelled)); o.number(stride.to_its_picture(share))
	var step := DrawnStep.new()
	step.take(travelled)
	step.take(share)
	step.show_between_ticks(0.3)
	o.number(step.shown()); o.number(step.at_the_tick())
	var front := FrontGrid.new(i.whole(1, 4), i.whole(1, 4))
	o.whole(front.bays_in(sector * 3)); o.whole(front.floors_in(sector)); o.number(front.width_of(sector))
	var places := FrontPlaces.new()
	for _nth in 6:
		var x := 8.0 * i.whole(-9, 9)
		places.add(Vector2(x, i.whole(-4, 4)))
	for x in places.near(Vector2(4.0, 0.0), 50.0):
		o.number(x)


func _boxes(i: Inputs, o: Answers) -> void:
	var rects: Array[Rect2] = []
	for _nth in i.whole(0, 30):
		rects.append(i.rect())
	var area := i.rect()
	area = area.grow(i.between(0.0, 900.0))
	for index in RectBuckets.new(rects).near(area):
		o.whole(index)
