extends RefCounted
## `HerPlace`: where she stands relative to a thing's street, on her side, crossing it or across it. A street
## is laid on a stand-in map (`FakeStreetMap`), so no city is built; the street the place is read against is
## the one `FarSidewalk` makes of her sidewalk's line.

func run(t: TestRunner) -> void:
	_test_each_place_of_the_street(t)
	_test_walking_along_her_own_street_through_a_junctions_stripes_is_still_her_side(t)
	_test_crossing_the_street_on_its_stripes_is_crossing_it(t)
	_test_a_street_with_no_far_side_has_only_her_side(t)
	_test_the_place_is_derived_once_a_frame(t)
	_test_a_diagonal_across_the_street_is_headed_across(t)

## A street down the screen with her sidewalk on the left: its first row `p + 4`, 24 rows long.
func _street() -> FakeStreetMap:
	var map := FakeStreetMap.new()
	map.lay_a_street(Vector2i(Lattices.up().period(), Lattices.across().period() + 4), 24, true)
	return map

func _place(map: FakeStreetMap) -> HerPlace:
	return HerPlace.new(FarSidewalk.new(map, _her(5), Vector2.DOWN), map)

## The middle of her two lanes, `tiles` down the street from its first row.
func _her(tiles: int) -> Vector2:
	return _at(1.0, tiles)

## The middle of the road's first tile, the lane nearer her, on the row `tiles` down.
func _on_the_road(tiles: int) -> Vector2:
	return _at(Lattices.up().road_start() + 0.5, tiles)

## The middle of the far sidewalk's first tile, on the row `tiles` down.
func _on_the_far_sidewalk(tiles: int) -> Vector2:
	return _at(Lattices.up().road_end() + 0.5, tiles)

## The point `across` tiles into the street, counted in tiles and their fractions, at the top of the row `tiles` down.
func _at(across: float, tiles: int) -> Vector2:
	return Lattices.px_at(Vector2(Lattices.up().period() + across, Lattices.across().period() + 4 + tiles))

func _frame(at: Vector2, heading: Vector2) -> HintFrame:
	return HintFrame.new(at, heading, 0.1, true)

## **Each place**: on her sidewalk, on the carriageway headed across and along it, and on the far sidewalk.
func _test_each_place_of_the_street(t: TestRunner) -> void:
	var place := _place(_street())
	t.check(place.at(_frame(_her(5), Vector2.DOWN)) == HerPlace.Kind.ON_HER_SIDE, "on her sidewalk she is on her side")
	t.check(place.at(_frame(_on_the_road(5), Vector2.RIGHT)) == HerPlace.Kind.CROSSING_IT,
			"on the carriageway headed across she is crossing it")
	t.check(place.at(_frame(_on_the_road(5), Vector2.DOWN)) == HerPlace.Kind.ON_HER_SIDE,
			"on the carriageway walking along it she is not")
	t.check(place.at(_frame(_on_the_road(5), Vector2.LEFT)) == HerPlace.Kind.ON_HER_SIDE,
			"nor headed back to her own sidewalk")
	t.check(place.at(_frame(_on_the_far_sidewalk(5), Vector2.DOWN)) == HerPlace.Kind.ACROSS_IT,
			"on the far sidewalk she is across, whichever way she heads")
	t.check(place.at(_frame(_on_the_road(5), Vector2.RIGHT + Vector2.DOWN * 0.3)) == HerPlace.Kind.CROSSING_IT,
			"a heading slanted across still heads across")
	t.check(place.at(_frame(_on_the_road(5), Vector2.RIGHT + Vector2.DOWN * 2.0)) == HerPlace.Kind.ON_HER_SIDE,
			"one slanted more along the street than across it does not")

## **Walking straight along her own street through a junction**: the tiles of her line that cross a side street's
## carriageway are stripes, but they cross that street and not this one.
func _test_walking_along_her_own_street_through_a_junctions_stripes_is_still_her_side(t: TestRunner) -> void:
	var map := _street()
	var row := Lattices.across().period() + 4 + 8
	map.lay(Vector2i(Lattices.up().period(), row), GameEnums.TileType.CROSSING)
	map.lay(Vector2i(Lattices.up().period() + 1, row), GameEnums.TileType.CROSSING)
	var place := _place(map)
	t.check(map.is_carriageway(Vector2i(Lattices.up().period() + 1, row)), "the stripes on her line are carriageway to the map")
	t.check(place.at(_frame(_her(8), Vector2.DOWN)) == HerPlace.Kind.ON_HER_SIDE,
			"walking down her own street over the stripes of a side street she is on her side")
	t.check(place.at(_frame(_her(8) + Vector2(-20.0, 0.0), Vector2.DOWN)) == HerPlace.Kind.ON_HER_SIDE,
			"also a little off her line")

## **Crossing the thing's street on its stripes**: the crosswalk of its own street, laid across it.
func _test_crossing_the_street_on_its_stripes_is_crossing_it(t: TestRunner) -> void:
	var map := _street()
	var row := Lattices.across().period() + 4 + 6
	for offset in range(Lattices.up().road_start(), Lattices.up().road_end()):
		map.lay(Vector2i(Lattices.up().period() + offset, row), GameEnums.TileType.CROSSING)
	var place := _place(map)
	t.check(place.at(_frame(_on_the_road(6), Vector2.RIGHT)) == HerPlace.Kind.CROSSING_IT,
			"on the stripes across its street, headed across, she is crossing it")
	t.check(place.at(_frame(_on_the_road(6), Vector2.DOWN)) == HerPlace.Kind.ON_HER_SIDE,
			"walking along the street on the stripes she is not")

## **No far side, no crossing**: a street whose far sidewalk is not there has no place across it.
func _test_a_street_with_no_far_side_has_only_her_side(t: TestRunner) -> void:
	var map := _street()
	for row in 24:
		for offset in range(Lattices.up().road_end(), Lattices.up().width()):
			map.lay(Vector2i(Lattices.up().period() + offset, Lattices.across().period() + 4 + row),
					GameEnums.TileType.BUILDING)
	var place := _place(map)
	t.check(place.at(_frame(_on_the_road(5), Vector2.RIGHT)) == HerPlace.Kind.ON_HER_SIDE,
			"with no far sidewalk she is not crossing it on the carriageway")

## **A diagonal toward the far sidewalk is headed across** (`FarSidewalk.ACROSS_SLACK`): both keyboard diagonals exactly,
## and as `Stroller._turn_toward()` turns her onto them, where the two components are equal only to within float noise;
## a diagonal back toward her own sidewalk is not, and walking along the street still reads her side.
func _test_a_diagonal_across_the_street_is_headed_across(t: TestRunner) -> void:
	var place := _place(_street())
	var at := _on_the_road(5)
	for diagonal: Vector2 in [Vector2(1.0, 1.0), Vector2(1.0, -1.0)]:
		t.check(place.at(_frame(at, diagonal.normalized())) == HerPlace.Kind.CROSSING_IT,
				"the exact diagonal %s toward the far sidewalk is crossing it" % diagonal)
		var facing := Vector2.DOWN
		var every_frame_crosses := true
		for _i in 240:
			var step := Stroller.FACING_TURN_SPEED / 60.0
			facing = facing.rotated(clampf(angle_difference(facing.angle(), diagonal.angle()), -step, step)).normalized()
			if place.at(_frame(at, facing)) != HerPlace.Kind.CROSSING_IT and _i > 30:
				every_frame_crosses = false
		t.check(every_frame_crosses, "turned onto %s the way the game turns her, every frame reads crossing it" % diagonal)
	t.check(place.at(_frame(at, Vector2(-1.0, 1.0).normalized())) == HerPlace.Kind.ON_HER_SIDE,
			"a diagonal back toward her own sidewalk is not")
	t.check(place.at(_frame(_her(5), Vector2(1.0, 1.0).normalized())) == HerPlace.Kind.ON_HER_SIDE,
			"on her own sidewalk a diagonal is still her side")
	t.check(place.at(_frame(at, Vector2.DOWN)) == HerPlace.Kind.ON_HER_SIDE, "and walking along the street is her side")

## **A place is derived once a frame**: the same frame is not read twice, a new one is.
func _test_the_place_is_derived_once_a_frame(t: TestRunner) -> void:
	var map := _street()
	var place := _place(map)
	var frame := _frame(_on_the_road(5), Vector2.RIGHT)
	t.check(place.at(frame) == HerPlace.Kind.CROSSING_IT, "crossing it")
	map.lay(Vector2i(Lattices.up().period() + Lattices.up().road_start(), Lattices.across().period() + 4 + 5),
			GameEnums.TileType.SIDEWALK)
	t.check(place.at(frame) == HerPlace.Kind.CROSSING_IT, "the frame already read is not read again")
	t.check(place.at(_frame(_on_the_road(5), Vector2.RIGHT)) == HerPlace.Kind.ON_HER_SIDE,
			"the next frame is")
