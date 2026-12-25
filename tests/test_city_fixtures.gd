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
	_test_ground_over_a_trees_pit_is_found(t)
	_test_what_it_hands_out_cannot_be_written(t)
	_test_a_finished_city_holds_what_the_placers_laid(t)
	_test_it_is_laid_once_and_again_only_when_the_map_says(t)
	_test_a_scenes_map_holds_the_trees_it_lists(t)
	_test_a_map_that_is_no_city_holds_nothing(t)
	_test_the_game_lays_its_own_kinds_and_a_caller_any(t)
	for runs_up: bool in [false, true]:
		for low: bool in [true, false]:
			_test_what_may_stand_beside_a_body(t, runs_up, low)
			_test_a_figure_steps_aside_at_a_body(t, runs_up, low)
			_test_the_walkers_go_round_every_tile_a_body_takes(t, runs_up, low)
	_test_a_box_hides_the_ground_behind_it(t)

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

## A tree at (700, 48), whose pit is 32 px a side, and a lamp: ground that reaches into the pit from the tile beside it
## lies over it, ground up to its edge does not, and neither does ground over the lamp.
func _test_ground_over_a_trees_pit_is_found(t: TestRunner) -> void:
	var standing: Array[Fixture] = [_tree(Vector2(700, 48)),
			Fixture.in_a_crossing(LAMP, Vector2(80, 48), Vector2i(2, 1), Vector2i.LEFT)]
	var owner := CityFixtures.new(standing, _even())
	var cases: Array[Array] = [[Rect2(540, 30, 145, 30), true], [Rect2(539, 30, 145, 30), false],
			[Rect2(620, 64, 145, 30), false], [Rect2(20, 30, 145, 30), false]]
	for of_it in cases:
		var ground: Rect2 = of_it[0]
		t.check(owner.has_a_pit_under(ground) == of_it[1], "%s lies over a tree's pit: %s" % [ground, of_it[1]])
	t.check(not CityFixtures.none().has_a_pit_under(cases[0][0] as Rect2), "a map with no tree has no pit")

func _test_what_it_hands_out_cannot_be_written(t: TestRunner) -> void:
	var standing: Array[Fixture] = [_tree(Vector2(48, 48))]
	var owner := CityFixtures.new(standing, _even())
	t.check(owner.of_kind(TREE).is_read_only() and owner.streets_with(TREE).is_read_only()
			and owner.refused_tiles().is_read_only(), "the lists and sets every reader shares are read-only")

func _test_a_finished_city_holds_what_the_placers_laid(t: TestRunner) -> void:
	for seed_value in SEEDS:
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var lamps := StreetFixturePlan.laid_on(map, [] as Array[Fixture], [LAMP] as Array[Fixture.Kind])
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

# ------------------------------------------------------------------ beside a body ---

## A side of the game's streets, and a mailbox on it 80 px from its low end.
static func _side(runs_up: bool, low: bool) -> StreetSide:
	return StreetSide.new(Lattices.game(), Vector3i(4, 3, 1 if runs_up else 0),
			Lattices.game().streets(runs_up).curb_lanes()[0 if low else 1])

static func _on(side: StreetSide, kind: Fixture.Kind, along := 80.0) -> Fixture:
	var row := FixtureKinds.of(kind)
	var from := (side.ground().position.y if side.runs_up() else side.ground().position.x) + along
	return Fixture.on_a_side(kind, side.foot_at(from, row.foot(side.runs_up()), row.behind_the_road(side.runs_up())),
			side, side.toward_the_road())

## A place on `side`, `behind` px behind its road and `along` px on from `from`.
static func _at(side: StreetSide, from: Fixture, along: float, behind: float) -> Vector2:
	var toward := Vector2(side.toward_the_road())
	var edge := side.ground().end if toward.x + toward.y > 0.0 else side.ground().position
	return Vector2(edge.x - toward.x * behind, from.place().y + along) if side.runs_up() \
			else Vector2(from.place().x + along, edge.y - toward.y * behind)

static func _disc(at: Vector2, radius: float) -> Array[StandingPiece]:
	return [StandingPiece.new(at, GroundShape.point(radius), Vector2.RIGHT, Lattices.game().grid())]

func _test_the_game_lays_its_own_kinds_and_a_caller_any(t: TestRunner) -> void:
	var map := StreetMap.full()
	map.generated_from(4242)
	map.lay_fixtures()
	var every: Array[Fixture.Kind] = []
	every.assign(Fixture.Kind.values())
	t.check(not map.fixtures().of_kind(LAMP).is_empty(), "the game lays the crossings' lamps")
	for kind in every:
		t.check(kind in FixtureKinds.laid() or map.fixtures().of_kind(kind).is_empty(),
				"%s is not laid by the game" % Fixture.Kind.find_key(kind))
	map.lay_fixtures([Fixture.Kind.HYDRANT] as Array[Fixture.Kind])
	t.check(not map.fixtures().of_kind(Fixture.Kind.HYDRANT).is_empty() and map.fixtures().of_kind(LAMP).is_empty(),
			"handed in alone, the hydrants are laid and the lamps are not")

## Beside a mailbox: ground alone may come to 8 px of its foot; a body may not share its cross-section, and may stand two
## clear tiles along from it, or right past the cross-section where it shuts the curb lane too.
func _test_what_may_stand_beside_a_body(t: TestRunner, runs_up: bool, low: bool) -> void:
	var side := _side(runs_up, low)
	var box := _on(side, Fixture.Kind.MAILBOX)
	var lamp := _on(side, Fixture.Kind.SIDE_LAMP, 220.0)
	var owner := CityFixtures.new([box, lamp] as Array[Fixture], Lattices.game().grid())
	var half := (box.foot().size.y if runs_up else box.foot().size.x) * 0.5
	var lamps_half := (lamp.foot().size.y if runs_up else lamp.foot().size.x) * 0.5
	var word := "up %s, low %s: " % [runs_up, low]
	for body: bool in [false, true]:
		t.check(not owner.may_stand(_disc(_at(side, box, half + 13.0, 12.0), 6.0), body),
				word + "nothing comes to 7 px of the foot, a body %s" % body)
		t.check(owner.may_stand(_disc(_at(side, lamp, lamps_half + 15.0, 10.0), 6.0), body),
				word + "a lamp's foot is kept 8 px from and no more, a body %s" % body)
		t.check(owner.may_stand(_disc(_at(side, box, 0.0, 50.0), 6.0), body) == not body,
				word + "ground across the sidewalk may, a body in the cross-section may not")
		t.check(owner.may_stand(_disc(_at(side, box, half + 40.0, 50.0), 6.0), body) == not body,
				word + "a body by the houses a tile along leaves no room to step back")
	t.check(owner.may_stand(_disc(_at(side, box, half + 71.0, 50.0), 6.0), true), word + "two clear tiles along one may stand")
	t.check(owner.may_stand(_disc(_at(side, box, half + 35.0, 30.0), 20.0), true),
			word + "one that shuts the curb lane too may stand past the cross-section")

## Zero until 24 px before the foot, all of the way past it beside it, the same on both sides, and nothing on the road
## or for somebody who passes it already.
func _test_a_figure_steps_aside_at_a_body(t: TestRunner, runs_up: bool, low: bool) -> void:
	var side := _side(runs_up, low)
	var box := _on(side, Fixture.Kind.MAILBOX)
	var owner := CityFixtures.new([box, _on(side, Fixture.Kind.SIDE_LAMP, 200.0)] as Array[Fixture], Lattices.game().grid())
	var half := (box.foot().size.y if runs_up else box.foot().size.x) * 0.5
	var toward := Vector2(side.toward_the_road())
	var radius := 10.0
	var beside := owner.step_aside(_at(side, box, 0.0, 16.0), radius)
	var word := "up %s, low %s: " % [runs_up, low]
	t.check(beside.dot(toward) < 0.0 and is_zero_approx(beside.cross(toward)), word + "toward the houses (%s)" % beside)
	var there := _at(side, box, 0.0, 16.0) + beside
	t.check(not Rect2(there, Vector2.ZERO).grow(radius - 0.1).intersects(box.foot()), word + "which clears the foot")
	for way: float in [-1.0, 1.0]:
		var middle := owner.step_aside(_at(side, box, way * (half + radius + 12.0), 16.0), radius)
		t.check(middle.is_equal_approx(beside * 0.5), word + "half of it 12 px before and after (%s)" % middle)
		t.check(owner.step_aside(_at(side, box, way * (half + radius + 24.0), 16.0), radius) == Vector2.ZERO,
				word + "none 24 px off")
	t.check(owner.step_aside(_at(side, box, 0.0, 50.0), radius) == Vector2.ZERO
			and owner.step_aside(_at(side, box, 0.0, -10.0), radius) == Vector2.ZERO
			and owner.step_aside(_at(side, box, 120.0, 16.0), radius) == Vector2.ZERO,
			word + "and none by the houses, on the road or beside a lamp")

## A hydrant with its posts from 20 px into a tile, which it leaves for the next: both tiles, the curb lane's alone; one
## that takes 3 px of the next has its own.
func _test_the_walkers_go_round_every_tile_a_body_takes(t: TestRunner, runs_up: bool, low: bool) -> void:
	var side := _side(runs_up, low)
	var long := FixtureKinds.of(Fixture.Kind.HYDRANT).foot(runs_up)
	var size := long.y if runs_up else long.x
	for over: float in [3.0, 5.0]:
		var hydrant := _on(side, Fixture.Kind.HYDRANT, 128.0 - size + over)
		var tiles := CityFixtures.new([hydrant] as Array[Fixture], Lattices.game().grid()).tiles_walked_round()
		var last := side.tile_at(side.curb_lane().position + (Vector2(1, 129) if runs_up else Vector2(129, 1)))
		t.check(tiles.has(last) == (over > 4.0), "up %s, low %s: %s px of a tile are walked round: %s"
				% [runs_up, low, over, tiles.keys()])
		t.check(not tiles.is_empty() and tiles.keys().all(func(tile: Vector2i) -> bool:
			return side.curb_lane().has_point(Lattices.game().grid().middle_of(tile))), "in the curb lane alone")

func _test_a_box_hides_the_ground_behind_it(t: TestRunner) -> void:
	var box := _on(_side(false, true), Fixture.Kind.MAILBOX)
	var owner := CityFixtures.new([box, _on(_side(false, false), Fixture.Kind.HYDRANT)] as Array[Fixture],
			Lattices.game().grid())
	var top := Vector2(box.place().x, box.foot().position.y)
	t.check(owner.hides(top + Vector2(0, -19)) and not owner.hides(top + Vector2(0, -21))
			and not owner.hides(top + Vector2(12, -10)) and not owner.hides(Vector2(top.x, box.foot().end.y + 2)),
			"a mailbox hides 20 px up the screen from its foot, as wide as it is, and nothing before it")
	t.check(owner.standing_in(Rect2(top + Vector2(-2, -19), Vector2(4, 4))) == ([box] as Array[Fixture])
			and owner.standing_in(Rect2(top + Vector2(40, -19), Vector2(4, 4))).is_empty(),
			"and is found by that ground")
