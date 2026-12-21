extends RefCounted
## **The one object that owns the city's fixtures, the street trees and the crossings' lamps** (`CityFixtures`): what it
## answers about fixtures it is handed, on a grid whose tiles differ in size where a tile is asked for, and
## how a map hands it out (`WorldMap.fixtures()`, `CityMap.lay_fixtures()`).
##
## The fixtures are plain values built here. The placers are the real ones, and three generated cities are
## laid, where the case is that a finished map's owner holds exactly what they lay on it: that
## spans the generator, the placers and the owner, and no fake of any could show it. Where a tree may stand is
## `tests/test_blocks.gd`'s, and where a lamp may `tests/test_street_fixture_plan.gd`'s.

const SEEDS: Array[int] = [4242, 77, 90210]
const TREE := Fixture.Kind.STREET_TREE
const LAMP := Fixture.Kind.STREET_LAMP
const HERE := Vector3i(2, 3, 0)
const THERE := Vector3i(4, 1, 1)

func run(t: TestRunner) -> void:
	_test_a_fixture_is_found_by_its_kind_and_its_street(t)
	_test_the_nearest_on_a_street_comes_first(t)
	_test_a_thing_in_a_crossing_is_on_no_street(t)
	_test_the_day_is_refused_every_tile_a_fixture_reaches(t)
	_test_a_body_over_a_foot_is_found(t)
	_test_what_it_hands_out_cannot_be_written(t)
	_test_a_finished_city_holds_what_the_placers_laid(t)
	_test_it_is_laid_once_and_again_only_when_the_map_says(t)
	_test_a_scenes_map_holds_the_trees_it_lists(t)
	_test_a_map_that_is_no_city_holds_nothing(t)

static func _tree(at: Vector2, street := HERE, reach := 0.0) -> Fixture:
	return Fixture.new(TREE, at, Vector2i((at / 32.0).floor()), street, Vector2.ONE * reach)

static func _even() -> TileGrid:
	return TileGrid.new(TileAxis.new([32] as Array[int]), TileAxis.new([32] as Array[int]))

static func _said(fixtures: Array[Fixture]) -> Array[String]:
	var said: Array[String] = []
	for fixture in fixtures:
		said.append("%s" % [[fixture.kind(), fixture.place(), fixture.tile(), fixture.is_on_a_street(),
				fixture.street() if fixture.is_on_a_street() else Vector3i.ZERO, fixture.faces(),
				fixture.refused_extent()]])
	return said

func _test_a_fixture_is_found_by_its_kind_and_its_street(t: TestRunner) -> void:
	var standing: Array[Fixture] = [_tree(Vector2(48, 48)), _tree(Vector2(400, 48), THERE),
			_tree(Vector2(144, 48))]
	var owner := CityFixtures.new(standing, _even())
	t.check(owner.of_kind(TREE) == standing, "the trees are the ones handed in, in their order")
	t.check(owner.streets_with(TREE) == {HERE: true, THERE: true},
			"and the streets with one are the two they stand on: %s" % owner.streets_with(TREE))

func _test_the_nearest_on_a_street_comes_first(t: TestRunner) -> void:
	var near := _tree(Vector2(144, 48))
	var far := _tree(Vector2(48, 48))
	var elsewhere := _tree(Vector2(176, 48), THERE)
	var standing: Array[Fixture] = [far, elsewhere, near]
	var owner := CityFixtures.new(standing, _even())
	var to := Vector2(176, 48)
	var ordered: Array[Fixture] = [near, far]
	t.check(owner.nearest_first(TREE, HERE, to) == ordered,
			"a street's trees come nearest first, and none of another street's")
	t.check(owner.nearest(TREE, HERE, to) == near, "the nearest is the first of them")
	t.check(owner.nearest(TREE, Vector3i(9, 9, 0), to) == null
			and owner.nearest_first(TREE, Vector3i(9, 9, 0), to).is_empty(),
			"a street with no tree has no nearest one")

## A lamp in a junction's box is found by its kind, is on no street's list, the street of the key a key's
## default would name included, and refuses the day the one tile it stands on.
func _test_a_thing_in_a_crossing_is_on_no_street(t: TestRunner) -> void:
	var lamp := Fixture.in_a_crossing(LAMP, Vector2(80, 48), Vector2i(2, 1), Vector2i.LEFT)
	var standing: Array[Fixture] = [_tree(Vector2(400, 48)), lamp]
	var owner := CityFixtures.new(standing, _even())
	t.check(not lamp.is_on_a_street() and lamp.faces() == Vector2i.LEFT, "it says so, and which way it faces")
	t.check(owner.of_kind(LAMP) == ([lamp] as Array[Fixture]) and owner.streets_with(LAMP).is_empty(),
			"no street has a lamp: %s" % owner.streets_with(LAMP))
	for street: Vector3i in [HERE, Vector3i.ZERO]:
		t.check(owner.nearest(LAMP, street, Vector2.ZERO) == null, "and none is nearest on the street %s" % street)
	t.check(owner.refused_tiles().has(Vector2i(2, 1)) and not owner.refused_tiles().has(Vector2i(3, 1))
			and not owner.refused_tiles().has(Vector2i(1, 1)), "the day is refused its own tile and no more")

## Columns of 40 and 24 px by turns and rows of 48 and 16: the tile's own ground and everything the
## extent reaches over, whatever the size of the tiles it reaches.
func _test_the_day_is_refused_every_tile_a_fixture_reaches(t: TestRunner) -> void:
	var grid := TileGrid.new(TileAxis.new([40, 24] as Array[int]), TileAxis.new([48, 16] as Array[int]))
	var pole := Fixture.new(TREE, Vector2(20, 136), Vector2i(0, 4), HERE, Vector2.ZERO)
	# From (54, 44) to (114, 68), past its own tile on all four sides: columns 1 (40 to 64), 2 and
	# 3 (104 to 128), rows 0 (0 to 48), 1 and 2 (64 to 112).
	var wide := Fixture.new(TREE, Vector2(84, 56), Vector2i(2, 1), HERE, Vector2(30, 12))
	var standing: Array[Fixture] = [pole, wide]
	var refused := CityFixtures.new(standing, grid).refused_tiles()
	t.check(refused == {Vector2i(0, 4): true,
			Vector2i(1, 0): true, Vector2i(2, 0): true, Vector2i(3, 0): true,
			Vector2i(1, 1): true, Vector2i(2, 1): true, Vector2i(3, 1): true,
			Vector2i(1, 2): true, Vector2i(2, 2): true, Vector2i(3, 2): true},
			"a thing with no reach refuses its own tile and another every tile it reaches: %s" % refused)

## Two lamps and a tree, and a body of two pieces: it is found over either lamp's foot (12 by 8 px) by
## either of its pieces, clear of them it is not, and over a tree it is not asked.
func _test_a_body_over_a_foot_is_found(t: TestRunner) -> void:
	var standing: Array[Fixture] = [
			Fixture.in_a_crossing(LAMP, Vector2(80, 48), Vector2i(2, 1), Vector2i.LEFT),
			Fixture.in_a_crossing(LAMP, Vector2(1480, 48), Vector2i(46, 1), Vector2i.LEFT),
			_tree(Vector2(700, 48))]
	var owner := CityFixtures.new(standing, _even())
	var shape := GroundShape.point(20.0)
	var cases: Array[Array] = [[80.0, true], [105.0, true], [106.0, false], [1460.0, true], [700.0, false]]
	for of_it in cases:
		var x: float = of_it[0]
		var far := StandingPiece.new(Vector2(400, 400), shape, Vector2.RIGHT, _even())
		var near := StandingPiece.new(Vector2(x, 48), shape, Vector2.RIGHT, _even())
		t.check(owner.has_a_foot_under([far, near] as Array[StandingPiece]) == of_it[1],
				"a body 20 px round at %d px is over a foot: %s" % [x, of_it[1]])
	t.check(not owner.has_a_foot_under([] as Array[StandingPiece]), "a row with no body is over none")

func _test_what_it_hands_out_cannot_be_written(t: TestRunner) -> void:
	var standing: Array[Fixture] = [_tree(Vector2(48, 48))]
	var owner := CityFixtures.new(standing, _even())
	t.check(owner.of_kind(TREE).is_read_only() and owner.streets_with(TREE).is_read_only()
			and owner.refused_tiles().is_read_only(), "the lists and sets every reader shares are read-only")

func _test_a_finished_city_holds_what_the_placers_laid(t: TestRunner) -> void:
	for seed_value in SEEDS:
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var lamps := StreetFixturePlan.lamps_at_crossings(map)
		t.check(not lamps.is_empty() and _said(map.fixtures().of_kind(LAMP)) == _said(lamps),
				"seed %d: the generated map's lamps are the %d its placer stands" % [seed_value, lamps.size()])
		var planted := StreetTrees.planted(map)
		t.check(not planted.is_empty() and _said(map.fixtures().of_kind(TREE)) == _said(planted),
				"seed %d: the generated map's trees are the %d its placer plants on it"
				% [seed_value, planted.size()])
		var restored := CityMap.restored(map.capture(), map.lattice())
		t.check(_said(restored.fixtures().of_kind(TREE)) == _said(planted),
				"seed %d: and the map restored from its facts has the same" % seed_value)
		for tree in planted:
			t.check(map.fixtures().refused_tiles().has(tree.tile()),
					"seed %d: the day is refused the pit at %s" % [seed_value, tree.tile()])

## The placer makes new objects each time it is asked, so the same object twice is one planting.
func _test_it_is_laid_once_and_again_only_when_the_map_says(t: TestRunner) -> void:
	var tile := Lattices.game().box_rect(Vector2i(3, 3)).end + Vector2i(3, -2)
	var map := DrawnStreetMap.drawn(5, [tile])
	var first := map.fixtures()
	var tree := first.of_kind(TREE)[0]
	t.check(map.fixtures() == first and map.fixtures().of_kind(TREE)[0] == tree,
			"asked twice, the map answers the same owner and the same tree")
	var twin := map.copy()
	t.check(twin.fixtures() == first, "a copy of the map shares it")
	var none: Array[Vector2i] = []
	twin.set_recipe_trees(none)
	t.check(twin.fixtures().of_kind(TREE)[0] == tree, "nothing is planted anew by a change to the list alone")
	twin.lay_fixtures()
	t.check(twin.fixtures().of_kind(TREE).is_empty() and map.fixtures().of_kind(TREE)[0] == tree,
			"laid again, the copy holds its own and the first map is untouched")

func _test_a_scenes_map_holds_the_trees_it_lists(t: TestRunner) -> void:
	var box := Lattices.game().box_rect(Vector2i(3, 3))
	var listed: Array[Vector2i] = [box.end + Vector2i(3, -2), box.end + Vector2i(5, -2)]
	var map := DrawnStreetMap.drawn(5, listed)
	var tiles: Array[Vector2i] = []
	for tree in map.fixtures().of_kind(TREE):
		tiles.append(tree.tile())
		t.check(tree.place() == map.tile_to_world(tree.tile()), "the tree stands in the middle of its tile")
	t.check(tiles == listed, "the trees are the ones the scene lists: %s" % [tiles])

func _test_a_map_that_is_no_city_holds_nothing(t: TestRunner) -> void:
	for map: WorldMap in [InteriorMap.build(), WorldMap.open_ground()]:
		t.check(map.fixtures() != null and map.fixtures().of_kind(TREE).is_empty()
				and map.fixtures().streets_with(TREE).is_empty() and map.fixtures().refused_tiles().is_empty(),
				"nothing stands on it, and no tile is refused")
		t.check(map.fixtures() == map.fixtures(), "and it answers the one empty owner")
