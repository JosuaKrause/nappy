extends RefCounted
## City generation guarantees from docs/CITY.md.
##
## A city that violates these is not merely ugly — it makes a run unwinnable in ways the
## player cannot see, so it is checked across many seeds rather than by looking at one.

const ParkLayoutSuite := preload("res://tests/test_park_layout.gd")

## Seeds the guarantee sweep validates. Two hundred is the one long loop in this suite that earns
## its minutes: `CityGenerator.validation_problems()` is the whole of `docs/CITY.md`'s layout
## contract, the failures it exists to catch are one-seed-in-a-hundred arrangements, and a city that
## fails it is a run nobody can win. Nothing else here needs a number anywhere near it.
const SEEDS_TO_VALIDATE := 200
## Seeds for the expensive route-redundancy sweep, which is O(segments x BFS).
const SEEDS_TO_STRESS := 3

## How many of `_seed(i)`'s cities are kept once generated.
##
## **Every loop in this file walks the same seed sequence from the same end**, so the twelve-seed
## checks, the twenty-four-seed checks and the sixty-seed one are all asking about cities the
## validate sweep above already built and threw away — nineteen loops regenerating the same maps,
## at a quarter of a second each, for two thirds of the suite's whole running time.
##
## Sixty-four rather than all two hundred because sixty is the largest any *other* loop here asks
## for, and a city is not small: keeping the sweep's whole tail alive would trade the minutes back
## for hundreds of megabytes to no purpose, since nothing ever asks for `_seed(120)` twice.
const CACHED_SEEDS := 64

var _cities := {}

## The lattice the case being run lays its cities out on: `run()` stands each of `_lattices()` here in turn.
var _lattice: StreetLattice = null

## The one number of the rows a building needs (`Tuning.MIN_BUILDING_ROWS`) the cities of the case being
## run are laid by, handed to the generator with the lattice.
var _least_rows := Lattices.game().sizes().house_rows()

## The number of archways each courtyard of the cases being run is cut with
## (`Tuning.COURTYARD_ARCHWAYS`), handed to the generator with the lattice.
var _archways := Lattices.game().sizes().archways()

## **The fixture of the city the rows are written for**: blocks of 10 on streets seven tiles wide up the screen and
## six across it, with the least rows of a building 4. A case on it asks of the generator's rows what no
## lattice of today's can: a floor and a roof of two rows in every lot, a court inside a block between pieces
## three rows deep, a front yard beside her doorstep. Nothing is built on it in the game.
const FIXTURE_BLOCK := 10
const FIXTURE_LEAST_ROWS := 4
## The archways of a courtyard on the fixture, as a number and not the generator's own
## (`Tuning.COURTYARD_ARCHWAYS`, one): the city the courts are written for has two, a way in by one
## street and out by another.
const FIXTURE_ARCHWAYS := 2
## The least rows on blocks of 8, as a number and not the game's own (`Tuning.MIN_BUILDING_ROWS`): four rows on each
## side of an alley across it do not fit a block of 8.
const LEAST_ROWS_ON_BLOCKS_OF_EIGHT := 2
## How many of `_seed(i)`'s cities the sweep that validates every guarantee checks on a lattice that nothing is
## built on in the game (the fixture, and streets of 7 and 6 on blocks of 8), the game's own keeping its 200.
const FIXTURE_SEEDS_TO_VALIDATE := 40

## How many seeds the sweep that validates every guarantee checks on the lattice being run.
var _seeds_to_validate := SEEDS_TO_VALIDATE

## **The lattices every case here is run on**: the game's, and one of streets seven tiles wide up the
## screen and six across it (`Lattices.seven_up_six_across()`), where a case that asks the wrong
## direction's width, or counts a period or a middle in even tiles, finds a city that is not the one
## it expected. Nothing is built on the second in the game; the generator has to make a whole city on it.
func _lattices() -> Array[StreetLattice]:
	return [Lattices.game(), Lattices.seven_up_six_across(8, 2)]

## The city for seed index `i`, generated once. Pristine: nothing in this file repaints, closes or
## holds anything on a generated map, which is what makes one copy safe to hand round.
func _map(i: int) -> CityMap:
	if i >= CACHED_SEEDS:
		return CityGenerator.generate(_seed(i), _lattice)
	if not _cities.has(i):
		_cities[i] = CityGenerator.generate(_seed(i), _lattice)
	var found: CityMap = _cities[i]
	return found

func run(t: TestRunner) -> void:
	_test_each_direction_of_a_street_is_read_where_the_generator_picks_one(t)
	var lattices := _lattices()
	for at in lattices.size():
		# The game's lattice, the first, validates every seed of the sweep; the others, which nothing is built
		# on in the game, the fixture's fewer.
		_stand_on(lattices[at], Lattices.game().sizes().house_rows() if at == 0 else LEAST_ROWS_ON_BLOCKS_OF_EIGHT,
				SEEDS_TO_VALIDATE if at == 0 else FIXTURE_SEEDS_TO_VALIDATE)
		_run_on_the_lattice(t)
		_test_a_calm_zone_is_a_route_rather_than_a_lap(t)
	var fixture := Lattices.seven_up_six_across(FIXTURE_BLOCK, 2)
	_stand_on(fixture, FIXTURE_LEAST_ROWS, FIXTURE_SEEDS_TO_VALIDATE)
	_run_on_the_lattice(t)
	_test_the_search_through_the_seeds_is_rare(t)
	_stand_on(fixture, FIXTURE_LEAST_ROWS, FIXTURE_SEEDS_TO_VALIDATE, FIXTURE_ARCHWAYS)
	_run_with_two_archways(t)
	_test_the_side_opposite_the_first_archway_has_room(t)

## Makes `lattice` the one the next cases lay their cities out on, by `least_rows`.
func _stand_on(lattice: StreetLattice, least_rows: int, seeds_to_validate: int,
		archways: int = Lattices.game().sizes().archways()) -> void:
	_lattice = Lattices.housed(lattice, least_rows, archways)
	_least_rows = least_rows
	_archways = archways
	_seeds_to_validate = seeds_to_validate
	_cities.clear()

## **The cases that hold on every lattice the generator is run on**, the game's, streets seven and six wide, and
## the fixture of blocks of 10 (`FIXTURE_BLOCK`) at the least rows 4. A calm zone's own relation to the
## sleep meter is left to its case: the meter's rate is set for the game's blocks.
func _run_on_the_lattice(t: TestRunner) -> void:
	_test_a_blocks_buildings_are_what_its_holes_leave(t)
	_test_layout_maths(t)
	_test_guarantees_hold_across_seeds(t)
	_test_determinism(t)
	_test_buildings_tile_the_blocks(t)
	_test_no_building_is_shallower_than_its_lots_least(t)
	_test_every_park_is_laid_out(t)
	_test_a_one_row_piece_is_a_validation_problem(t)
	_test_home_opens_onto_the_street(t)
	_test_a_precincts_own_ground_is_never_built_over(t)
	_test_no_alley_on_the_home_block(t)
	_test_the_home_is_in_the_middle_of_a_city_worth_walking(t)
	_test_calm_zones_are_one_lot_of_one_thing(t)
	_test_calm_is_never_at_the_edge_or_beside_the_spine(t)
	_test_no_two_calm_areas_are_in_each_others_ring(t)
	_test_a_dead_end_is_a_dead_end(t)
	_test_a_big_building_joins_two_blocks(t)
	_test_the_placements_make_what_they_roll(t)
	_test_no_single_street_closure_isolates_the_parks(t)
	_test_a_missing_arm_has_no_crossing_on_it(t)
	_test_nothing_goes_into_a_precinct(t)
	_test_a_precincts_end_is_a_t_junction(t)
	_test_no_precinct_lies_across_the_main_road(t)
	_test_bollards_stand_where_the_paving_begins(t)
	_test_an_alley_is_exactly_one_cell_wide(t)
	_test_a_quiet_square_has_its_monument_at_its_centre(t)
	_test_the_tutorials_ground_is_laid_and_nothing_lasting_is_built_on_it(t)
	_test_the_second_opinion_sees_a_tutorial_street_gone(t)
	_test_a_court_inside_a_block_leaves_the_rows_the_block_leaves(t)
	_test_a_front_yard_is_no_building_and_is_there_where_a_piece_cannot_hold_a_floor(t)
	_test_a_court_has_the_archways_it_was_handed_each_onto_a_street_of_its_own(t)

## **The cases a court's second archway can break**, on the fixture handed two: the generation guarantees,
## the pieces round a court and its archways (every one as deep as its lot's own least, every tile covered
## once), the court's own rows, the apartment complex, and the archways themselves. The rest of
## `_run_on_the_lattice()` does not read a court, so it is run once, with one.
func _run_with_two_archways(t: TestRunner) -> void:
	_test_guarantees_hold_across_seeds(t)
	_test_buildings_tile_the_blocks(t)
	_test_no_building_is_shallower_than_its_lots_least(t)
	_test_a_blocks_buildings_are_what_its_holes_leave(t)
	_test_a_court_inside_a_block_leaves_the_rows_the_block_leaves(t)
	_test_calm_zones_are_one_lot_of_one_thing(t)
	_test_a_court_has_the_archways_it_was_handed_each_onto_a_street_of_its_own(t)

# ------------------------------------------------------------------- pieces ---

## **Cutting a hole out of a block leaves the building pieces the cut shape implies.** The cut is
## the generator's own business (`_subtract` is called by no other game class), so it is read off
## what a generated city holds: `building_lots()` inside each single-block lot, against the holes
## the block's layout and the home name. A block with no hole is one building, the lot itself; a
## through-alley splits it into two slabs either side; a corner square leaves an L of two rects;
## the home's notch in the middle of the south edge leaves three pieces, each a building or, where it is
## shallower than the city's least rows, a front yard (`CityMap.front_yard_lots()`). A block a big building spans
## into its neighbour is left to `_test_a_big_building_joins_two_blocks`. Every piece lies inside the lot,
## clear of every hole, and the pieces and holes together are the lot's whole area.
## **A quiet square has a statue or a fountain at its centre, and she walks round its footing**
## (minty-hedgehog 11): across a sweep of seeds every quiet square has one, its footing the middle
## `CityGenerator.MONUMENT_FOOTING_TILES` square of the lot (on a side of odd length, which a square of two
## blocks and a street running up has on streets seven tiles wide, half a tile before its middle, as near as
## whole tiles stand), on no tile anybody can stand on, and the
## rest of the square all reached from her doorstep, so the square stays crossable and the footing
## takes nothing from the way to it. No other open calm lot has one, and the seed gives both kinds.
## Whether the city's guarantees hold with the footings standing is
## `_test_guarantees_hold_across_seeds()`'s, since the generator raises them in every city.
func _test_a_quiet_square_has_its_monument_at_its_centre(t: TestRunner) -> void:
	var squares := 0
	var odd_sides := 0
	var kinds := {}
	for i in 24:
		var map := _map(i)
		var from_home := map.walk_field(map.world_to_tile(map.doorstep_world_position()))
		for block: Vector2i in map.blocks_with_plans():
			var layout: BlockLayout = map.layout_of(block)
			if not layout.has_open_ground():
				continue
			var lot := layout.open_ground()
			var square := map.tile_at(lot.position) == GameEnums.TileType.QUIET_SQUARE
			t.check(layout.has_monument() == square,
					"seed %d lot %s: a %s has %s" % [_seed(i), block,
					"quiet square" if square else "calm lot of another kind",
					"a statue or a fountain" if layout.has_monument() else "none"])
			if not square:
				continue
			squares += 1
			kinds[layout.monument()] = true
			var footing := layout.monument_rect()
			var off := (Rect2(lot).get_center() - Rect2(footing).get_center()).abs()
			t.check(footing.size == Vector2i.ONE * CityGenerator.MONUMENT_FOOTING_TILES
					and off.x == (0.5 if lot.size.x % 2 == 1 else 0.0)
					and off.y == (0.5 if lot.size.y % 2 == 1 else 0.0),
					"seed %d lot %s: the footing %s stands at the centre of the square %s, half a tile off it on an odd side only"
					% [_seed(i), block, footing, lot])
			odd_sides += lot.size.x % 2 + lot.size.y % 2
			var solid := 0
			var reached := 0
			var open := 0
			for tile in map.rect_tiles(lot):
				if footing.has_point(tile):
					solid += int(not map.is_walkable(tile))
				else:
					open += 1
					reached += int(map.reaches(from_home, tile))
			t.check(solid == footing.get_area() and reached == open,
					"seed %d lot %s: %d of the footing's %d tiles are solid, and %d of the square's other %d are reached from her doorstep"
					% [_seed(i), block, solid, footing.get_area(), reached, open])
	t.check(squares > 0, "the sweep had quiet squares to ask (%d)" % squares)
	t.check((odd_sides > 0) == (_lattice.up().width() % 2 == 1),
			"squares with a side of odd length (%d found) are those of a lattice whose streets running up are odd"
			% odd_sides)
	t.check(kinds.has(BlockLayout.Monument.STATUE) and kinds.has(BlockLayout.Monument.FOUNTAIN),
			"the seed gives both a statue and a fountain across the sweep (%s)" % [kinds.keys()])

func _test_a_blocks_buildings_are_what_its_holes_leave(t: TestRunner) -> void:
	var seen := {"plain": 0, "alley": 0, "corner": 0, "home": 0, "court": 0}
	for i in 40:
		var map := _map(i)
		for block: Vector2i in map.blocks_with_layouts():
			if map.lot_blocks(block).size != Vector2i.ONE:
				continue
			var layout: BlockLayout = map.layout_of(block)
			var lot := _lattice.block_rect(block)
			var holes: Array[Rect2i] = []
			var carved: Array[Rect2i] = [layout.square_rect(), layout.alley_rect()]
			carved.append_array(layout.passage_rects())
			for hole in carved:
				if hole.has_area():
					holes.append(hole)
			if layout.has_open_ground():
				if layout.open_ground() == lot:
					continue  # open ground, nothing built on it
				holes.append(layout.open_ground())
			if block == map.home_block_coordinate():
				holes.append(map.home_tile_rect())
			var pieces: Array[Rect2i] = []
			var joined := false
			for rect: Rect2i in _lots_and_front_yards(map):
				if lot.encloses(rect):
					pieces.append(rect)
				elif lot.intersects(rect):
					joined = true  # a big building spans this block and its neighbour
			if joined:
				continue
			var where := "seed %d: block %s" % [_seed(i), block]
			var hole_area := _area(holes)
			t.check(_area(pieces) + hole_area == lot.size.x * lot.size.y,
					"%s: its buildings, front yards and holes make up the lot (%d + %d of %d)"
					% [where, _area(pieces), hole_area, lot.size.x * lot.size.y])
			t.check(not _overlaps(pieces), "%s: its building pieces never overlap" % where)
			for piece in pieces:
				for hole in holes:
					t.check(not piece.intersects(hole),
							"%s: building %s stands clear of the hole %s" % [where, piece, hole])
			if holes.is_empty():
				seen.plain += 1
				t.check(pieces == [lot], "%s: with no hole the lot is one building" % where)
			elif holes.size() == 1 and layout.has_alley():
				seen.alley += 1
				t.check(pieces.size() == 2, "%s: a through-alley leaves two slabs (got %d)"
						% [where, pieces.size()])
			elif holes.size() == 1 and layout.has_square():
				seen.corner += 1
				t.check(pieces.size() == 2, "%s: a corner square leaves an L of two (got %d)"
						% [where, pieces.size()])
			elif holes.size() == 1 and block == map.home_block_coordinate():
				seen.home += 1
				t.check(pieces.size() == 3,
						"%s: the home's notch leaves three pieces, buildings or front yards (got %d)"
						% [where, pieces.size()])
			elif layout.has_open_ground():
				seen.court += 1
	for kind: String in seen:
		t.check(seen[kind] > 0, "some generated block is a %s one (%d found)" % [kind, seen[kind]])

## The lot of every building the city stands and every front yard beside her doorstep: the solid ground the
## generator cut into pieces.
func _lots_and_front_yards(map: CityMap) -> Array[Rect2i]:
	var pieces: Array[Rect2i] = []
	pieces.append_array(map.building_lots())
	pieces.append_array(map.front_yard_lots())
	return pieces

func _area(rects: Array[Rect2i]) -> int:
	var total := 0
	for rect: Rect2i in rects:
		total += rect.size.x * rect.size.y
	return total

func _overlaps(rects: Array[Rect2i]) -> bool:
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			if rects[i].intersects(rects[j]):
				return true
	return false

## `StreetSection.offset_at()` is the one piece of layout arithmetic everything else reads a tile through, so
## the three places its answer changes meaning are checked. Its own definition — that a period is a
## block plus a street, that a block is as many tiles square as it is built from — is not restated: those are
## `StreetSection.period()` and `StreetLattice.block_rect()` written out a second time, and would only ever go
## red because somebody resized the city on purpose.
func _test_layout_maths(t: TestRunner) -> void:
	for street: StreetSection in [_lattice.up(), _lattice.across()]:
		t.check(street.offset_at(0) == 0, "the map starts with a street corridor")
		t.check(street.offset_at(street.width()) == -1,
				"the first block starts where the corridor ends")
		t.check(street.offset_at(street.period()) == 0, "corridors repeat every period")

	var lot := _lattice.block_rect(Vector2i.ZERO)
	t.check(lot.position == Vector2i(_lattice.up().width(), _lattice.across().width()),
			"block 0 sits past the first street on each side")

# --------------------------------------------------------------- guarantees ---

func _test_guarantees_hold_across_seeds(t: TestRunner) -> void:
	var failures: Array[String] = []
	for i in _seeds_to_validate:
		var map := _map(i)
		var problems := CityGenerator.validation_problems(map)
		if not problems.is_empty():
			failures.append("seed %d: %s" % [_seed(i), problems[0]])
	t.check(failures.is_empty(), "every seed satisfies the generation guarantees: %s"
			% ", ".join(failures.slice(0, 3)))

func _test_determinism(t: TestRunner) -> void:
	for i in 5:
		var first := CityGenerator.generate(_seed(i), _lattice)
		var second := CityGenerator.generate(_seed(i), _lattice)
		t.check(first.walk_tiles() == second.walk_tiles(),
				"seed %d regenerates the identical map" % _seed(i))
		t.check(first.home_tile_rect() == second.home_tile_rect(), "seed %d puts the home back" % _seed(i))
		t.check(first.calm_blocks_now() == second.calm_blocks_now(), "seed %d keeps its parks" % _seed(i))

	var a := CityGenerator.generate(_seed(1), _lattice)
	var b := CityGenerator.generate(_seed(2), _lattice)
	t.check(a.walk_tiles() != b.walk_tiles(), "different seeds produce different cities")

func _test_buildings_tile_the_blocks(t: TestRunner) -> void:
	for i in 12:
		var map := _map(i)
		var building_tiles := map.tiles_of_type(GameEnums.TileType.BUILDING).size()
		t.check(_area(_lots_and_front_yards(map)) == building_tiles,
				"seed %d: building rects and front yards cover every BUILDING tile exactly once" % _seed(i))
		t.check(not _overlaps(_lots_and_front_yards(map)),
				"seed %d: no two buildings or front yards overlap" % _seed(i))

		var stray := 0
		for rect: Rect2i in map.building_lots():
			for tile in map.rect_tiles(rect):
				if map.tile_at(tile) != GameEnums.TileType.BUILDING:
					stray += 1
		t.check(stray == 0, "seed %d: no building sits on a walkable tile (%d did)" % [_seed(i), stray])

## **Every park is laid out, its playground beside a path and nothing on one** (inbox #2672 in round-heron): each has an open
## place its ways run to, sand that borders on one of them with a whole side and that no path runs under
## (`tests/test_park_layout.gd`, `faults()`), lying on the park's own tiles off its edge, no more trees than its ground is owed, and no
## crown and no bench over gravel or sand. The object the map hands out is one and the same each time.
func _test_every_park_is_laid_out(t: TestRunner) -> void:
	var parks := 0
	var benches := 0
	var wrong: Array[String] = []
	for i in CACHED_SEEDS:
		var map := _map(i)
		for block: Vector2i in map.blocks_with_plans():
			if map.starting_purpose(block) != GameEnums.BlockPurpose.PARK:
				continue
			parks += 1
			var layout := map.layout_of(block)
			var park := map.park_layout(block)
			var why := ParkLayoutSuite.faults(park, map.tile_rect_to_world(layout.open_ground()),
					map.tile_rect_to_world(layout.playground_rect()))
			if park.sand() != layout.playground_rect() or not layout.open_ground().grow(-1).encloses(park.sand()):
				why.append("its sand is not the one laid")
			if map.park_layout(block) != park:
				why.append("laid out twice")
			var trees := ParkTrees.planted(map, block, GameEnums.BlockPurpose.PARK)
			for tree in trees:
				if not park.is_clear(Sprites.standing_rect(tree.at(), TreePictures.drawn_size(tree.variant(), tree.scale()))):
					why.append("a tree over a path")
			for somebody in ParkPeople.placed(map, block, layout, ParkPeople.pictures_round(map, layout, trees)):
				if somebody.pose() == ParkPeople.Pose.SITTING:
					benches += 1
					if not park.is_clear(ParkPeople.bench_at(somebody.at())):
						why.append("a bench on a path")
			if not why.is_empty():
				wrong.append("%d %s: %s" % [_seed(i), block, why])
	t.check(parks > 0 and benches > parks / 2, "there are parks and benches to ask (%d, %d)" % [parks, benches])
	t.check(wrong.is_empty(), "every park is laid out (not %s)" % [wrong.slice(0, 6)])

## **No building is shallower than its own lot's least rows: every piece has a wall and a roof, courtyards
## included** (the player's rule for every building the city draws, inbox #1957 in minty-gecko). The
## least is the city's (`_least_rows`, the one number the generator was handed), except in a lot of one
## block with a court inside it, where the pieces beside the court are what the block leaves of its rows
## and never more than that number. A hole cut through a block leaves a piece shallower than that when it
## lands too few rows from an edge, and a courtyard's own cuts do it most (the bands north and south of its
## court, the strip beside its archway), so the sweep holds every piece of every city and not a list of the
## cuts it knows of. The tiles are still covered exactly once, since a piece joined to its neighbor takes the
## neighbor's tiles with it and drops none.
func _test_no_building_is_shallower_than_its_lots_least(t: TestRunner) -> void:
	var pieces := 0
	var courtyards := 0
	var beside_courts := 0
	for i in CACHED_SEEDS:
		var map := _map(i)
		courtyards += map.courtyard_lots().size()
		var shallow := 0
		for rect: Rect2i in map.building_lots():
			pieces += 1
			var least := _least_rows_of(map, rect)
			beside_courts += int(least != _least_rows)
			if rect.size.y < least:
				shallow += 1
		t.check(shallow == 0, "seed %d: no building piece is shallower than its lot's least (%d are)"
				% [_seed(i), shallow])
		t.check(_area(_lots_and_front_yards(map)) == map.tiles_of_type(GameEnums.TileType.BUILDING).size()
				and not _overlaps(_lots_and_front_yards(map)),
				"seed %d: the pieces still cover every BUILDING tile exactly once" % _seed(i))
	t.check(pieces > 0 and courtyards > 0,
			"the sweep had buildings and courtyards to ask (%d pieces, %d courtyards)" % [pieces, courtyards])
	if _lattice.across().block() < 2 * _least_rows + CityGenerator.COURTYARD_SIZE_TILES:
		t.check(beside_courts > 0, "and some piece stood beside a court the block leaves fewer rows round (%d)"
				% beside_courts)

## The fewest rows deep the building piece `lot` of `map` is, read off the block's own layout: the city's number
## (`_least_rows`), or what a block with a court inside it leaves of its rows on each side where that is
## less. Worked out here and not asked of `CityGenerator._least_rows_in()`, which the sweep is holding.
func _least_rows_of(map: CityMap, lot: Rect2i) -> int:
	var block := _lattice.block_of(lot.position)
	var layout := map.layout_of(block)
	if layout == null or not _lattice.block_rect(block).encloses(lot) or not layout.has_open_ground() \
			or map.starting_purpose(block) != GameEnums.BlockPurpose.COURTYARD:
		return _least_rows
	return mini(_least_rows, (_lattice.across().block() - layout.open_ground().size.y) / 2)

## **A piece the join pass cannot join is a problem the second opinion names**, so `generate()` takes
## the next seed rather than ship a one-row building: a one-row lot added to a generated city is
## named, and the city as generated names none.
func _test_a_one_row_piece_is_a_validation_problem(t: TestRunner) -> void:
	var map := CityGenerator.generate(_seed(0), _lattice)
	var whole := CityGenerator.validation_problems(map)
	t.check(whole.is_empty(), "the city as generated names no problem: %s" % [whole])
	var shallow := Rect2i(Vector2i.ZERO, Vector2i(3, 1))
	map.add_building_lot(shallow)
	var problems := CityGenerator.validation_problems(map)
	t.check(problems.any(func(problem: String) -> bool: return problem.contains("row deep")),
			"a lot one row deep is named a problem: %s" % [problems])

	# And a front yard that is not solid ground with nothing built over it: one on a street, one over a building.
	var walkable_yard := map.copy()
	walkable_yard.add_front_yard(Rect2i(Vector2i.ZERO, Vector2i(2, 2)))
	var built_over_yard := map.copy()
	built_over_yard.add_front_yard(map.building_lots()[0])
	for case: Array in [[walkable_yard, "walkable ground"], [built_over_yard, "built over"]]:
		var yard_map: CityMap = case[0]
		var wanted: String = case[1]
		var yard_problems := CityGenerator.validation_problems(yard_map)
		var named := false
		for problem in yard_problems:
			named = named or (problem.contains("front yard") and problem.contains(wanted))
		t.check(named, "a front yard that is %s is named a problem: %s" % [wanted, yard_problems])

func _test_home_opens_onto_the_street(t: TestRunner) -> void:
	for i in 12:
		var map := _map(i)
		for tile in map.rect_tiles(map.home_tile_rect()):
			t.check(map.tile_at(tile) == GameEnums.TileType.HOME,
					"seed %d: the home rect is all HOME tiles" % _seed(i))
		var doorstep := Vector2i(map.home_tile_rect().position.x, map.home_tile_rect().end.y)
		t.check(map.is_walkable(doorstep),
				"seed %d: the tile outside the front door is walkable" % _seed(i))

## `docs/DECISIONS.md`, M53, "found and not fixed": seed 24757 had two tiles inside a precinct
## span built over, because `CityGenerator._place_hard_blockers` never asked whether a big
## building's footprint landed on a precinct's own paving, and the calm-zone placement never asked
## either — an apartment complex absorbs its streets *solid*, the same as a big building's mass,
## which is what actually built over the corridor on that seed. `CityGenerator._touches_a_precinct`
## is the fix: checked at candidate time, before a pair or a zone's footprint is accepted, so a
## precinct's own ground is never offered in the first place rather than repaired once it is taken.
##
## No exemption for a hard blocker here or in `_test_nothing_goes_into_a_precinct`: every tile in
## a span's own band is asserted walkable with nothing excused, and this one also pins the seed
## that showed the gap.
##
## Guarded against vacuity by counting the precincts and the big buildings actually found across
## the seeds checked — a list that happened to roll neither would pass this by having nothing to
## check.
func _test_a_precincts_own_ground_is_never_built_over(t: TestRunner) -> void:
	var seeds := 40
	# The sweep's own cities, plus the one seed that is here by name rather than by index. Built as
	# `[map, seed]` pairs rather than as a set of seed numbers so the forty come out of `_map()`,
	# which the guarantee sweep above has already generated and kept.
	var checked: Array = [[CityGenerator.generate(24757, _lattice), 24757]]
	for i in seeds:
		checked.append([_map(i), _seed(i)])
	var precincts_found := 0
	var big_buildings_found := 0
	for pair: Array in checked:
		var map: CityMap = pair[0]
		var seed_value: int = pair[1]
		precincts_found += map.precinct_stretches().size()
		big_buildings_found += map.big_building_pairs().size()
		for span in map.precinct_stretches():
			for tile in map.rect_tiles(Lattices.precinct_paving(span, _lattice)):
				t.check(map.is_walkable(tile),
						"seed %d: %s in precinct %s is walkable" % [seed_value, tile, span])
	t.check(precincts_found > 0,
			"at least one precinct was found across the %d cities checked" % checked.size())
	t.check(big_buildings_found > 0,
			"at least one big building was found across the %d cities checked" % checked.size())

## `docs/DECISIONS.md`, M100, "Nothing on the home block": no alley is carved into the home block at all,
## decided where alleys are rolled (`CityGenerator._build_block`) rather than slid sideways
## afterwards. Guarded against vacuity — zero on the home block proves nothing if the city rolled
## none anywhere — by also counting alleys elsewhere.
func _test_no_alley_on_the_home_block(t: TestRunner) -> void:
	var on_home_block := 0
	var elsewhere := 0
	for i in 60:
		var map := _map(i)
		var home_lot := map.lot_rect(map.home_block_coordinate())
		for alley in map.alley_lots():
			if home_lot.intersects(alley):
				on_home_block += 1
			else:
				elsewhere += 1
	t.check(on_home_block == 0,
			"no alley tile lies inside the home block's lot (%d found)" % on_home_block)
	t.check(elsewhere > 0, "alleys still exist elsewhere in the city (%d found)" % elsewhere)

## **The home is in the middle, and the walk out is still long.** *(Playtest 11, finding 4: "I spawn
## too often at the edge leaving only a few ways into the rest of the city.")*
##
## These are two rules that used to compete for the same thing — the walk out has to be long enough
## to matter — and the competition was settled by walking the home *outward* until it was far
## enough from calm ground. Measured over ten seeds on the old 7x7 lattice it landed 1.97 blocks off
## centre and was central in four of ten, which puts the doorstep against the boundary, where half
## the directions out are a wall.
##
## Asserted together and over many seeds, because that is the whole claim: an odd lattice wide
## enough that the middle is still a long walk from anywhere calm. Either one alone is easy — a home
## in the middle of a small city has a park next door, and a home a long way from a park is a home in
## a corner.
func _test_the_home_is_in_the_middle_of_a_city_worth_walking(t: TestRunner) -> void:
	# The walk asked for is the same number of periods whatever the lattice: 30 tiles over the mean period
	# of 14 the number is set on, taken over this lattice's own.
	var mean_period := float(_lattice.up().period() + _lattice.across().period()) / 2.0
	var walk := CityGenerator.MIN_HOME_TO_PARK_TILES * mean_period \
			/ float(CityGenerator.HOME_TO_PARK_REFERENCE_PERIOD_TILES)
	for i in 24:
		var map := _map(i)
		# The map's own measurement, not a second one: it is taken from inside the home rather
		# than from the doorstep, so a private version of this sum reads one tile short and fails
		# on about one seed in twenty-four while the guarantee itself holds.
		var distance := map.home_to_nearest_calm()
		t.check(distance >= walk,
				"seed %d: and calm ground is still %d tiles away, against the %d asked for"
				% [_seed(i), distance, walk])

## M21. A multi-block calm zone is several blocks of *one* thing — one lot, one arc, one entry in
## everything that counts calm areas — and the ground under it is unbroken.
##
## The failure this is really guarding against is a zone that is four calm blocks that happen to
## be adjacent. That would count as four calm areas, so the closure planner would think a day
## with two ways into one park had four; the calm area dawn keeps clean (`DawnCalmKeptClean`)
## would be a quarter of it; and M24 would spoil the corner she settled in and call the job done.
##
## **The shape is a rolled one since M52 and the count is not.** Every zone's footprint has to be a
## shape the catalogue offers, and at least one of them has to be the square — that is M21's own
## guarantee, which is about a calm area with a *route* through it rather than about multi-block
## calm in general, and the placement pass keeps it by placing the square first.
##
## **And `zone_rects` is every multi-block lot, which is not the same thing as every park.** An
## apartment complex is four blocks of *building* with a court in the middle, so it is one lot with
## one arc like a zone and its ground is the opposite of a zone's. Everything above the split below
## is true of both; everything below it is asked of the right kind. Counting the dictionary and
## calling the answer "calm zones" is the mistake this split exists to stop — it would have let a
## city satisfy M21 with a thing you cannot walk across.
func _test_calm_zones_are_one_lot_of_one_thing(t: TestRunner) -> void:
	for i in 12:
		var map := _map(i)
		var squares := 0
		var open_zones := 0
		var complexes := 0
		for anchor: Vector2i in map.zone_anchors():
			var footprint: Rect2i = map.zone_footprint(anchor)
			t.check(Tuning.CALM_ZONE_SHAPES.has(footprint.size),
					"seed %d: zone %s has a shape the city offers (%s)"
					% [_seed(i), anchor, footprint.size])

			# One lot: the anchor has the arc and the layout, and the others have neither.
			var members := 0
			for y in range(footprint.position.y, footprint.end.y):
				for x in range(footprint.position.x, footprint.end.x):
					var block := Vector2i(x, y)
					members += 1
					t.check(map.anchor_of(block) == anchor,
							"seed %d: block %s belongs to zone %s" % [_seed(i), block, anchor])
					t.check((block == anchor) == map.has_plan_for(block),
							"seed %d: only the anchor of zone %s has an arc" % [_seed(i), anchor])
			t.check(members == footprint.size.x * footprint.size.y,
					"seed %d: zone %s covers %d blocks" % [_seed(i), anchor, members])

			if map.starting_purpose(anchor) == GameEnums.BlockPurpose.COURTYARD:
				complexes += 1
				_check_apartment_complex(t, map, anchor, _seed(i))
				continue

			open_zones += 1
			if footprint.size == Vector2i.ONE * Tuning.CALM_ZONE_BLOCKS:
				squares += 1

			# One piece of ground: every tile of the lot, streets between the blocks included, but a
			# quiet square's statue or fountain footing, which is solid ground she walks round
			# (`_test_a_quiet_square_has_its_monument_at_its_centre()`).
			var kinds := {}
			var footing := map.layout_of(anchor).monument_rect()
			for tile in map.rect_tiles(map.lot_rect(anchor)):
				kinds[map.tile_at(tile)] = true
				t.check(map.is_walkable(tile) or footing.has_point(tile),
						"seed %d: zone %s is walkable throughout, at %s" % [_seed(i), anchor, tile])
			for kind: GameEnums.TileType in kinds:
				t.check(kind == GameEnums.TileType.PLAYGROUND or Tile.is_calm(kind),
						"seed %d: zone %s is calm ground and nothing else (found %s)"
						% [_seed(i), anchor, GameEnums.TileType.keys()[kind]])

		t.check(open_zones >= CityGenerator.MIN_CALM_ZONES and open_zones <= Tuning.MAX_CALM_ZONES,
				"seed %d has %d open calm zones, wanted %d..%d" % [_seed(i), open_zones,
				CityGenerator.MIN_CALM_ZONES, Tuning.MAX_CALM_ZONES])
		t.check(squares >= 1, "seed %d has a %d-block-square calm zone"
				% [_seed(i), Tuning.CALM_ZONE_BLOCKS])
		t.check(complexes <= Tuning.MAX_APARTMENT_COMPLEXES,
				"seed %d has %d apartment complexes, at most %d"
				% [_seed(i), complexes, Tuning.MAX_APARTMENT_COMPLEXES])

		# The main road is the street the city cannot afford to lose a stretch of: it is the
		# noise floor, it is the thing that has to be crossed, and it is what a player learns
		# first. A zone may take any corridor but that one.
		#
		# **It is one street and one axis, which is the half this used to get wrong.** Until M52 it
		# also protected `CrowdLanes.arterial_index` on the east-west axis, which is not an arterial
		# — there is one main road and it runs north to south. That guard was written when the city
		# had east and west exits opening onto that corridor; playtest 14 deleted them, and what was
		# left was a rule nobody had taken, asserted here against a constant rather than against the
		# map. It is gone from `_zone_fits` and gone from here with it.
		for key: Vector3i in map.blocked_segments():
			# Zone-absorbed streets only. The absent streets stopped being the zone set in M50 —
			# a dead end is absent too, for the opposite reason, and so is an apartment complex's
			# — and this sentence is about zones. Asserting it over the whole set was the identity
			# standing in for the property, which is a mistake this project can now name.
			if map.is_hard_blocker(key) or key.z == 0:
				continue
			t.check(key.x != map.main_road_corridor(),
					"seed %d: no zone swallowed a stretch of the main road (%s did)"
					% [_seed(i), key])

## The apartment complex, which is the zone mechanism with the opposite ground. *(M52.)*
##
## Three things, and each is a way it would stop being what it is for. It is a **mass** — the lot
## is building apart from its court and the one archway through it, so the calm inside is calm you
## have to find rather than calm you can see from the street. Its court is **bigger than a
## single-block courtyard's**, or it is a light well in a building twenty-two tiles across. And the
## streets it took are **built over**, not painted with grass: absent from the lattice like a
## zone's, and solid ground, which is what tells the crowd and the telemetry map it is a wall.
func _check_apartment_complex(t: TestRunner, map: CityMap, anchor: Vector2i, seed_value: int) -> void:
	var layout: BlockLayout = map.layout_of(anchor)
	t.check(layout.open_ground().size.x == layout.open_ground().size.y
			and layout.open_ground().size.x > CityGenerator.COURTYARD_SIZE_TILES,
			"seed %d: complex %s has a square court %s tiles across, more than a single block's"
			% [seed_value, anchor, layout.open_ground().size])
	# The mass round the court holds a period less two tiles of building from side to side, whatever the block.
	var mass := map.lot_rect(anchor).size - layout.open_ground().size
	t.check(mass == Vector2i(_lattice.up().period() - 2, _lattice.across().period() - 2),
			"seed %d: complex %s holds %s tiles of building round its court, a period less two" % [seed_value, anchor, mass])
	t.check(not layout.passage_rects().is_empty(),
			"seed %d: complex %s has an archway into it" % [seed_value, anchor])

	var lot := map.lot_rect(anchor)
	t.check(lot.encloses(layout.open_ground()),
			"seed %d: complex %s keeps its court inside the mass" % [seed_value, anchor])
	var north := layout.open_ground().position.y - lot.position.y
	var south := lot.end.y - layout.open_ground().end.y
	t.check(north >= _least_rows and south >= _least_rows and north % (_least_rows / 2) == 0,
			"seed %d: complex %s leaves %d rows of building north of its court and %d south, at least %d, the north on a multiple of half of that"
			% [seed_value, anchor, north, south, _least_rows])
	var walkable := 0
	for tile in map.rect_tiles(lot):
		if map.is_walkable(tile):
			walkable += 1
	var inside := layout.open_ground().get_area()
	for archway in layout.passage_rects():
		inside += archway.get_area()
	t.check(walkable == inside,
			"seed %d: complex %s is solid apart from its court and archway (%d walkable of %d)"
			% [seed_value, anchor, walkable, inside])

	var footprint: Rect2i = map.zone_footprint(anchor)
	var span := footprint.size
	var absorbed := span.x * (span.y - 1) + span.y * (span.x - 1)
	var built := 0
	for key: Vector3i in map.blocked_segments():
		if not _lattice.blocks_rect(footprint).encloses(map.street_network().by_key(key).tile_rect()):
			continue
		built += 1
		t.check(map.is_hard_blocker(key),
				"seed %d: the street %s the complex %s took is built over"
				% [seed_value, key, anchor])
		for tile in map.rect_tiles(map.street_network().by_key(key).tile_rect()):
			t.check(not map.is_walkable(tile) or layout.open_ground().has_point(tile)
					or _in_an_archway(layout, tile),
					"seed %d: %s inside complex %s is solid" % [seed_value, tile, anchor])
	t.check(built == absorbed,
			"seed %d complex %s took its %d inside streets (found %d)"
			% [seed_value, anchor, absorbed, built])

## The claim M21 exists to make good, as a relationship rather than a number.
##
## Playtest 03 watched the traced player walk in a circle inside a courtyard for twenty seconds.
## That is what the rules ask for and no balance pass removes it: standing still *drains*
## sleepiness, so progress requires motion, and a calm block is ten tiles across. The fix has
## to be geometric — the calm has to be big enough that filling the meter is a matter of walking
## somewhere rather than of walking round.
##
## So: crossing a zone corner to corner has to be worth a real share of a full meter, and it must
## not be the whole of it — if a traverse filled the meter, arriving would be the whole game.
##
## **And the other half of this test was rewritten in M52 rather than repaired.** It used to say a
## single block is *not* worth that share — "which is why one is a lap" — and that was the right
## sentence while every calm area filled at one rate. The rate is a curve over the lot's width now
## (`Tuning.sleepiness_calm_multiplier`), and the whole point of the curve is that **a small area
## pays about as much per traverse of itself as a big one does**. Restating the old assertion
## against the new rate would have been asserting the thing that was just deliberately removed, so
## what is checked instead is the property the curve is *for*: the two sizes are within half of each
## other in traverses-per-meter, where before the change they were 2.75x apart.
##
## Note what did **not** move, because it is the reason M21 exists and the curve does not repeal it:
## a block is still a lap and a zone is still a route. The curve pays for the lap; it does not make
## the block bigger.
func _test_a_calm_zone_is_a_route_rather_than_a_lap(t: TestRunner) -> void:
	var zone_blocks := Tuning.CALM_ZONE_BLOCKS * Tuning.CALM_ZONE_BLOCKS
	var fill := Tuning.METER_MAX / Tuning.sleepiness_gain_calm(zone_blocks)
	var block_fill := Tuning.METER_MAX / Tuning.sleepiness_gain_calm(1)
	var zone := (Tuning.CALM_ZONE_BLOCKS * _lattice.block_size()
			+ (Tuning.CALM_ZONE_BLOCKS - 1) * _lattice.box_size()) * Tuning.TILE_SIZE
	var block_px := _lattice.up().block() * Tuning.TILE_SIZE
	var zone_cross := Vector2(zone).length() / Tuning.WALK_SPEED
	var block_cross := sqrt(2.0) * block_px / Tuning.WALK_SPEED
	t.check(zone_cross > fill * 0.25,
			"crossing a calm zone (%.1fs) is a quarter of a full meter (%.1fs) or better"
			% [zone_cross, fill])
	t.check(zone_cross < fill,
			"and a zone is still not a whole meter in one traverse (%.1fs of %.1fs)"
			% [zone_cross, fill])

	# Traverses of itself to fill the meter, for each size. The curve exists to bring these
	# together; a ratio far from 1 in either direction is a size that is the obviously right or
	# obviously wrong destination for a reason that is not about what it is.
	var zone_laps := fill / zone_cross
	var block_laps := block_fill / block_cross
	t.check(maxf(zone_laps, block_laps) / minf(zone_laps, block_laps) < 1.5,
			"a small calm area costs about what a zone does per traverse of itself "
			+ "(%.1f laps against %.1f)" % [block_laps, zone_laps])
	t.check(block_laps > 1.0 and zone_laps > 1.0,
			"and neither size is filled by one traverse (%.1f, %.1f)" % [block_laps, zone_laps])

	# **And the rectangle sits between them, which is the claim M52 added the shape on.** A 2x1 is
	# a length rather than a diagonal — you walk it end to end — so its traverse is the long side
	# and nothing else, and the curve pays it for two blocks. If this ever falls outside the two
	# above, a rectangle has stopped being a calm area of its own and become either the obvious
	# choice or the one nobody walks to.
	var strip_fill := Tuning.METER_MAX / Tuning.sleepiness_gain_calm(Tuning.CALM_ZONE_BLOCKS)
	for long_side: int in [zone.x, zone.y]:
		var strip_laps := strip_fill / (float(long_side) / Tuning.WALK_SPEED)
		t.check(strip_laps > 1.0 and strip_laps < maxf(block_laps, zone_laps) * 1.5,
				"a 2x1 calm zone costs about what the other two do per traverse of itself "
				+ "(%.1f laps, against %.1f and %.1f)" % [strip_laps, block_laps, zone_laps])

## The street lattice is never cut by generation, so closing any one street segment must
## still leave a way to a park. This is the property that lets Act IV drop barricades
## without silently making a day unwinnable.
##
## The home's own doorstep is exempt, and has to be: the home is a notch in a block with a
## single exit, so sealing the street outside the front door seals the player in no matter
## how well connected the rest of the city is. That is a constraint on where Act IV may
## place a barricade, not a flaw in the layout — see docs/CITY.md.
func _test_no_single_street_closure_isolates_the_parks(t: TestRunner) -> void:
	for i in SEEDS_TO_STRESS:
		var map := _map(i)
		var parks := map.calm_tiles()
		var doorstep := Vector2i(map.home_tile_rect().position.x, map.home_tile_rect().end.y)
		var worst := ""
		for segment in _street_segments(map):
			if segment.has_point(doorstep):
				continue
			var blocked := {}
			for tile in map.rect_tiles(segment):
				blocked[tile] = true
			var reachable := map.walk_field(map.home_tile_rect().position, blocked)
			var found := false
			for park_tile in parks:
				if map.reaches(reachable, park_tile):
					found = true
					break
			if not found:
				worst = "closing %s cuts the home off from every park" % segment
				break
		t.check(worst == "", "seed %d: no single street closure isolates the parks (%s)"
				% [_seed(i), worst])

## Each stretch of corridor running alongside one block, in both orientations — the unit a
## barricade or a roadblock would close.
func _street_segments(map: CityMap) -> Array[Rect2i]:
	var segments: Array[Rect2i] = []
	for row in Tuning.CITY_BLOCKS.y + 1:
		for column in Tuning.CITY_BLOCKS.x + 1:
			if row < Tuning.CITY_BLOCKS.y:
				segments.append(_lattice.street_rect(Vector2i(column, row), false))
			if column < Tuning.CITY_BLOCKS.x:
				segments.append(_lattice.street_rect(Vector2i(column, row), true))
	return segments

## The streets `map` walled at one end, read off the ground the city says was built over
## (`CityMap.streets_built_over()`, street to the rect built over, which the telemetry map draws): a
## dead end's rect is the wall across one end of its street, where a landmark or an apartment complex
## builds the whole street over. Told apart by that rect rather than by which ends stay walkable
## (`RegionPlanner._dead_end_ground_region()`'s rule), since a solid apartment complex's absorbed
## cross leaves its middle junction walkable and would read as one walkable end.
func _dead_ends_of(map: CityMap) -> Array[Vector3i]:
	var dead_ends: Array[Vector3i] = []
	var built_over := map.streets_built_over()
	for key: Vector3i in built_over:
		if built_over[key] != map.street_network().by_key(key).tile_rect():
			dead_ends.append(key)
	return dead_ends

## Hard blockers. *(M50 step 1.)*
##
## The thing that makes this worth a test of its own is that a dead end is a claim made on the
## **lattice** and paid for on the **tiles**, and the two can disagree in both directions. A
## street missing from the graph whose ground still goes through is not a dead end, it is a
## routing bug the player walks straight past; a street whose ground stops but which the graph
## still offers is a route into a wall. So every clause below is checked on the tiles, against a
## fact stated on the graph.
##
## That every city has one is the other half: a city with no dead ends in it silently loses the whole
## milestone, and every check here would still pass. How many a city gets, and how the placement
## is asked for them, is `_test_the_placements_make_what_they_roll`; the average a generated city
## comes to is a measurement, `tests/probes/gentle_otter_city_counts.gd`.
func _test_a_dead_end_is_a_dead_end(t: TestRunner) -> void:
	var seeds := 12
	for i in seeds:
		var map := _map(i)
		var home := ClosurePlanner.home_street(map)
		var calm := {}
		for anchor in map.calm_blocks_now():
			var lot := map.lot_blocks(anchor)
			for y in range(lot.position.y, lot.end.y):
				for x in range(lot.position.x, lot.end.x):
					calm[Vector2i(x, y)] = true

		var dead_ends := _dead_ends_of(map)
		t.check(not dead_ends.is_empty(), "seed %d has dead ends at all" % _seed(i))
		t.check(dead_ends.size() <= Tuning.MAX_CUL_DE_SACS,
				"seed %d has at most %d of them (%d)"
				% [_seed(i), Tuning.MAX_CUL_DE_SACS, dead_ends.size()])

		for key: Vector3i in dead_ends:
			var segment := map.street_network().by_key(key)
			t.check(not map.has_street(key),
					"seed %d: dead end %s is out of the lattice too" % [_seed(i), key])
			t.check(key != home.key(),
					"seed %d: and is not the street outside the front door" % _seed(i))

			# The ground stops. One strip across the corridor is built over, and it is at an end
			# rather than in the middle — a wall in the middle would be two dead ends and a street
			# nobody can see the shape of.
			var rect := segment.tile_rect()
			# The wall is a building: two tiles along a street running across, and on one running up as many
			# rows deep as a building here needs, since the rows are what shows as its wall and its roof.
			var wall_tiles := CityGenerator.CUL_DE_SAC_WALL_TILES if segment.horizontal \
					else maxi(CityGenerator.CUL_DE_SAC_WALL_TILES, _least_rows)
			var blocked_rows := 0
			var along := rect.size.x if segment.horizontal else rect.size.y
			for step in along:
				var walkable := 0
				for across in (rect.size.y if segment.horizontal else rect.size.x):
					var tile := rect.position + (Vector2i(step, across) if segment.horizontal
							else Vector2i(across, step))
					if map.is_walkable(tile):
						walkable += 1
				if walkable == 0:
					blocked_rows += 1
					t.check(step < wall_tiles or step >= along - wall_tiles,
							"seed %d: the wall in %s is at one end of it" % [_seed(i), key])
			t.check(blocked_rows == wall_tiles,
					"seed %d: dead end %s is walled %d tiles deep (found %d)"
					% [_seed(i), key, wall_tiles, blocked_rows])
			t.check(blocked_rows < along,
					"seed %d: and is still a street you can walk into" % _seed(i))

			# And it is none of the three things a dead end would stop being. The spine has to go
			# through, a precinct is a place rather than a road, and a street with calm down one
			# side of it is a doorway whatever the graph says.
			t.check(map.street_kind_at(not segment.horizontal,
					rect.position + rect.size / 2) == GameEnums.StreetKind.ORDINARY,
					"seed %d: %s is an ordinary street, not the spine or a precinct"
					% [_seed(i), key])
			var block := Vector2i(key.x, key.y)
			var opposite := block + (Vector2i.UP if segment.horizontal else Vector2i.LEFT)
			t.check(not calm.has(block) and not calm.has(opposite),
					"seed %d: %s does not run alongside calm ground" % [_seed(i), key])

## **The two placements make exactly as many as they rolled when the lattice has room for them**,
## which a generated city cannot show: its reachability gate may lawfully refuse a candidate, so one
## city's count is the roll less what was refused (how a generated city averages is the probe's,
## `tests/probes/gentle_otter_city_counts.gd`). The placements run here on a drawn lattice, a
## `CityMap` filled in through the writers the generator uses with every street in it and every block
## housing, where nothing is refused. `CityGenerator._place_dead_ends()` and `_place_big_buildings()`
## are handed what they take (a route tree with no street on it, no calm area to keep reachable, a
## seeded roll): a private call is the one way to ask them alone, and the generator's own suite is the
## one that makes it.
##
## The roll is the placement's first draw from its rng, so a second rng with the same seed gives it:
## the count must equal that draw, `MIN_CUL_DE_SACS` to `Tuning.MAX_CUL_DE_SACS` for the dead ends and
## `MIN_BIG_BUILDINGS` to `MAX_BIG_BUILDINGS` for the landmarks, **the power station one of them**
## (`docs/CITY.md`, "The power station": the roll counts it, so the ordinary ones are one fewer). A
## lattice with three streets left to take gets three dead ends, never a made-up fourth.
func _test_the_placements_make_what_they_roll(t: TestRunner) -> void:
	for roll in 40:
		var wanted_dead_ends := _roll_of(roll, CityGenerator.MIN_CUL_DE_SACS, Tuning.MAX_CUL_DE_SACS)
		var map := _drawn_lattice()
		t.check(_place_dead_ends_on(map, roll) == wanted_dead_ends,
				"roll %d: %d dead ends, as many as the %d it drew" % [roll,
				_dead_ends_of(map).size(), wanted_dead_ends])

		var wanted_landmarks := _roll_of(roll, CityGenerator.MIN_BIG_BUILDINGS,
				CityGenerator.MAX_BIG_BUILDINGS)
		var landmarks := _drawn_lattice()
		_place_big_buildings_on(landmarks, roll)
		var pairs := landmarks.big_building_pairs()
		t.check(pairs.size() == wanted_landmarks,
				"roll %d: %d landmarks, the power station among them, as many as the %d it drew"
				% [roll, pairs.size(), wanted_landmarks])
		t.check(landmarks.has_power_station() and pairs.has(landmarks.power_station_blocks()),
				"roll %d: and the power station is one of them" % roll)

	var scarce := _drawn_lattice()
	var left: Array[Vector3i] = [Vector3i(1, 1, 0), Vector3i(2, 3, 1), Vector3i(8, 8, 0)]
	for segment in scarce.street_network().segments():
		if not left.has(segment.key()):
			scarce.mark_street_absent(segment.key())
	t.check(_place_dead_ends_on(scarce, 7) == left.size(),
			"three streets left to take: three dead ends (%d)" % _dead_ends_of(scarce).size())

## The first draw of a fresh rng seeded `roll`, from `low` to `high`: the number a placement seeded the
## same way rolls first.
func _roll_of(roll: int, low: int, high: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = roll
	return rng.randi_range(low, high)

## The block in the middle of the lattice, which the generator's placements take the home to be on.
func _middle_block() -> Vector2i:
	return (Tuning.CITY_BLOCKS - Vector2i.ONE) / 2

## A lattice with every street in it and every block housing, with its plans and carves written the
## way the generator writes them.
func _drawn_lattice() -> CityMap:
	var map := CityMap.new(_lattice)
	for y in Tuning.CITY_BLOCKS.y:
		for x in Tuning.CITY_BLOCKS.x:
			var block := Vector2i(x, y)
			map.plan_block(block, BlockPlan.of(GameEnums.BlockPurpose.RESIDENTIAL))
			map.carve_block(block, BlockLayout.new())
	return map

## Runs the dead-end placement on `map` with the roll `roll` seeds; how many dead ends it left.
func _place_dead_ends_on(map: CityMap, roll: int) -> int:
	var home := map.street_network().beside_block(_middle_block(), StreetNetwork.Side.SOUTH)
	var areas: Array[ClosurePlanner.CalmArea] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = roll
	CityGenerator._place_dead_ends(map, home, areas, FakeRouteTree.new(map), {}, rng)
	return _dead_ends_of(map).size()

## Runs the landmark placement, the power station with it, on `map` with the roll `roll` seeds.
func _place_big_buildings_on(map: CityMap, roll: int) -> void:
	var purposes := {}
	var block_rects := {}
	for y in Tuning.CITY_BLOCKS.y:
		for x in Tuning.CITY_BLOCKS.x:
			var block := Vector2i(x, y)
			purposes[block] = GameEnums.BlockPurpose.RESIDENTIAL
			var none: Array[Rect2i] = []
			block_rects[block] = none
	var home := map.street_network().beside_block(_middle_block(), StreetNetwork.Side.SOUTH)
	var areas: Array[ClosurePlanner.CalmArea] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = roll
	CityGenerator._place_big_buildings(map, purposes, block_rects, home, areas,
			FakeRouteTree.new(map), {}, rng)

## The other hard blocker: two blocks joined into one mass, with the street between them built
## over. *(M50, corrected 2026-08-31: "a big building just connects two blocks… I want one that
## just connects two blocks (closes one road)".)*
##
## Three clauses, and the first two are the ones a picture would not settle. **The mass is solid
## from lot to lot across the street between** — a landmark with a walkable strip left through the
## middle of it is two buildings with a road between them, which is every other pair in the city.
## **Every other street round the pair survives**, which is the correction itself: the first
## version took the whole ring, so one roll of the dice removed four streets and made an island.
## And a big building **is not a dead end**, so the two are told apart in `built_over`, because
## they are absent for opposite reasons and the picture draws them differently.
##
## Its lots never re-open either. `tests/test_blocks.gd` holds that in general — the walkable set
## is identical tile for tile across every block arc — and here the mechanism is that each block's
## `BlockLayout` is empty, so a repaint finds nothing to paint back.
func _test_a_big_building_joins_two_blocks(t: TestRunner) -> void:
	var seeds := 12
	for i in seeds:
		var map := _map(i)
		var dead_ends := _dead_ends_of(map)
		t.check(not map.big_building_pairs().is_empty(), "seed %d has a landmark in it" % _seed(i))
		t.check(map.big_building_pairs().size() <= CityGenerator.MAX_BIG_BUILDINGS,
				"seed %d has at most %d (%d)"
				% [_seed(i), CityGenerator.MAX_BIG_BUILDINGS, map.big_building_pairs().size()])

		for pair: Rect2i in map.big_building_pairs():
			t.check(pair.size == Vector2i(2, 1) or pair.size == Vector2i(1, 2),
					"seed %d: the landmark %s is two neighbouring blocks" % [_seed(i), pair])
			for block: Vector2i in [pair.position, pair.end - Vector2i.ONE]:
				t.check(map.starting_purpose(block) == GameEnums.BlockPurpose.BIG_BUILDING,
						"seed %d: block %s is a big building for the whole run" % [_seed(i), block])
				var layout: BlockLayout = map.layout_of(block)
				t.check(layout != null and not layout.has_open_ground(),
						"seed %d: and has nothing carved into it to repaint" % _seed(i))

			# Solid across the whole footprint, the street between included.
			for tile in map.rect_tiles(_lattice.blocks_rect(pair)):
				t.check(not map.is_walkable(tile),
						"seed %d: the mass at %s is solid at %s" % [_seed(i), pair, tile])

			# One street gone, and it is the one between them — derived here as the street both
			# blocks' own rings have in common, rather than restated from the generator's rule.
			var ring := {}
			for segment in map.street_network().around_blocks(Rect2i(pair.position, Vector2i.ONE)):
				ring[segment.key()] = true
			var between := Vector3i.ZERO
			for segment in map.street_network().around_blocks(Rect2i(pair.end - Vector2i.ONE,
					Vector2i.ONE)):
				if ring.has(segment.key()):
					between = segment.key()
			t.check(not map.has_street(between),
					"seed %d: the street %s between them is out of the lattice"
					% [_seed(i), between])
			t.check(map.is_hard_blocker(between),
					"seed %d: and out of it because it was built over" % _seed(i))
			t.check(not dead_ends.has(between),
					"seed %d: and is not counted as a dead end" % _seed(i))

			# And nothing else round the pair was taken *by the landmark*. A dead end may still sit
			# on one of them, which is legitimate city and is why the exception is named.
			for segment in map.street_network().around_blocks(pair):
				t.check(map.has_street(segment.key()) or dead_ends.has(segment.key()),
						"seed %d: %s round the landmark %s is still a street"
						% [_seed(i), segment.key(), pair])

			# Every junction round the pair is still a crossroads: what was removed is the road
			# between two of them and not the grid around it.
			for corner in map.rect_tiles(Rect2i(pair.position, pair.size + Vector2i.ONE)):
				var junction: Vector2i = _lattice.box_rect(corner).get_center()
				t.check(map.is_street(junction),
						"seed %d: the junction at %s is still a junction" % [_seed(i), corner])

## M53: **the lattice draws a full crossroads wherever two corridors cross, whether or not the
## arms of it are streets.** Stated once over "ground that stopped being a street" — a zone's
## absorbed corridor, a dead end's plug and a big building's mass — rather than three times, this
## checks the one visible promise a crossing makes: no zebra leads to ground that is not a street.
##
## `CityGenerator._seal_stub_crossings` is the fix, called from all three placements over the
## footprint that just stopped being a street. Checked here over every one of them rather than by
## re-deriving which junctions are affected, because the set of "ground that stopped being a
## street" is exactly `zone_rects` (as tile rects) plus `built_over` (which already includes the
## zones that are apartment complexes) plus every dead end and big building's own wall or mass.
func _test_a_missing_arm_has_no_crossing_on_it(t: TestRunner) -> void:
	var seeds := 12
	for i in seeds:
		var map := _map(i)
		var footprints: Array[Rect2i] = []
		for anchor: Vector2i in map.zone_anchors():
			footprints.append(_lattice.blocks_rect(map.zone_footprint(anchor)))
		for key: Vector3i in map.streets_built_over():
			footprints.append(map.streets_built_over()[key])
		for footprint in footprints:
			for tile in map.rect_tiles(footprint.grow(_lattice.sidewalk())):
				if footprint.has_point(tile) or not map.in_bounds(tile):
					continue
				t.check(map.tile_at(tile) != GameEnums.TileType.CROSSING,
						"seed %d: a crossing at %s leads into ground %s that stopped being a street"
						% [_seed(i), tile, footprint])

## **Nothing goes into a precinct.** *(Playtest 16, finding 2, restated 2026-09-02: "there should
## be no zebra cross markings or cars in a pedestrianized precinct… nothing should go in.")* A
## precinct's own band is paving by construction; what this checks is the band a street crossing
## it internally used to zebra across for the whole six-tile width of the precinct's corridor.
##
## Stated over the **rect a span owns** — the same bounds `CityMap.street_kind` tests, so a
## corridor that crosses the span anywhere inside it, on either axis, is inside this rect too —
## rather than over one seed's junction, which is the shape that let the original bug hide behind
## whichever axis a test happened to look from.
func _test_nothing_goes_into_a_precinct(t: TestRunner) -> void:
	var seeds := 25
	for i in seeds:
		var map := _map(i)
		t.check(not map.precinct_stretches().is_empty(),
				"seed %d: a city has at least one precinct" % _seed(i))
		for span in map.precinct_stretches():
			for tile in map.rect_tiles(Lattices.precinct_paving(span, _lattice)):
				var type := map.tile_at(tile)
				t.check(type != GameEnums.TileType.ROAD and type != GameEnums.TileType.CROSSING,
						"seed %d: %s in precinct %s has no carriageway on it (found %s)"
						% [_seed(i), tile, span, type])
				# A big building or a calm zone refuses a footprint on a precinct's own ground
				# before it is accepted (`_the_pair_is_free`, `_zone_fits`), so every tile of the
				# band is walkable with nothing excused.
				t.check(map.is_walkable(tile),
						"seed %d: %s in precinct %s is still walkable" % [_seed(i), tile, span])

## Playtest 37: the crossroads at each end of a span loses its arm into the precinct. The spur —
## the crossing street's own precinct-side sidewalk, over the precinct corridor's road band — is
## pavement rather than `CROSSING`, and the box's own centre stays `ROAD` **where a driveable
## street actually crosses there** — a T for a car to turn at, not a severed one.
##
## Not every end has one to check: a calm zone can absorb the crossing corridor, a dead end can
## wall it, or a big building can build over it, all on the crossing street rather than on the
## precinct's own band, which nothing may take. Asserted only where `is_street` says the crossing
## is still there.
func _test_a_precincts_end_is_a_t_junction(t: TestRunner) -> void:
	var seeds := 25
	var sidewalk := _lattice.sidewalk()
	for i in seeds:
		var map := _map(i)
		for span in map.precinct_stretches():
			var vertical := span.x == 1
			var street := _lattice.streets(vertical)
			var crossing := _lattice.cross_streets(vertical)
			var across_lo := street.start_of(span.y) + street.road_start()
			var ends := [
				{"box": crossing.start_of(span.z), "spur": crossing.road_end()},
				{"box": crossing.start_of(span.w + 1), "spur": 0},
			]
			for end: Dictionary in ends:
				var box_start: int = end["box"]
				var spur := _along_across_rect(vertical, box_start + int(end["spur"]),
						sidewalk, across_lo, street.road())
				for tile in map.rect_tiles(spur):
					t.check(map.tile_at(tile) != GameEnums.TileType.CROSSING,
							"seed %d: %s at span %s's box loses its arm into the precinct"
							% [_seed(i), tile, span])
				var centre := _along_across_rect(vertical, box_start + crossing.road_start(),
						crossing.road(), across_lo, street.road())
				var centre_tiles := map.rect_tiles(centre)
				if not map.is_street(centre_tiles[0]):
					continue
				for tile in centre_tiles:
					t.check(map.tile_at(tile) == GameEnums.TileType.ROAD,
							"seed %d: %s at span %s's box is still a real junction"
							% [_seed(i), tile, span])

## **The main road is never a dead end for cars**: its carriageway is road or crossing over its whole length, the
## southern shore's end included, so no precinct is paved across it. A precinct may end at it, and the sweep
## counts the cities where one does, so that the guarantee is not passing on spans that never come near. Every
## city of the sweep still has its two precincts, each three blocks long.
func _test_no_precinct_lies_across_the_main_road(t: TestRunner) -> void:
	var beside := 0
	for i in _seeds_to_validate:
		var map := _map(i)
		var spans := map.precinct_stretches()
		t.check(spans.size() == 2, "seed %d: a city has two precincts (%d)" % [_seed(i), spans.size()])
		var spine := map.main_road_corridor()
		for span in spans:
			t.check(span.w - span.z + 1 == Tuning.PRECINCT_BLOCKS,
					"seed %d: precinct %s is %d blocks long" % [_seed(i), span, Tuning.PRECINCT_BLOCKS])
			if span.x == 0 and (span.z == spine or span.w == spine - 1):
				beside += 1
		var street := _lattice.up()
		var middle := street.start_of(spine) + street.road_start() + street.road() / 2
		var paved := 0
		for y: int in map.size_in_tiles().y:
			var type := map.tile_at(Vector2i(middle, y))
			if type != GameEnums.TileType.ROAD and type != GameEnums.TileType.CROSSING:
				paved += 1
		t.check(paved == 0, "seed %d: the main road is paved on %d rows by precincts %s" % [_seed(i), paved, spans])
	t.check(beside > 0, "some precinct ends at the main road (%d)" % beside)

## `along`/`across` rather than `x`/`y`, the same swap `_test_nothing_goes_into_a_precinct`'s own
## rect does — a vertical span's corridor is the *x* band and its along-coordinate is *y*.
func _along_across_rect(vertical: bool, along_lo: int, along_size: int,
		across_lo: int, across_size: int) -> Rect2i:
	return Rect2i(Vector2i(across_lo, along_lo), Vector2i(across_size, along_size)) if vertical \
			else Rect2i(Vector2i(along_lo, across_lo), Vector2i(along_size, across_size))

## Every precinct span gets a line of posts at each end, standing exactly where the paving
## begins: `CityMap.post_positions()` is geometry alone, so this holds it without a scene.
func _test_bollards_stand_where_the_paving_begins(t: TestRunner) -> void:
	var seeds := 25
	for i in seeds:
		var map := _map(i)
		var positions := map.post_positions()
		for span in map.precinct_stretches():
			var vertical := span.x == 1
			var corridor: int = span.y
			var street := _lattice.streets(vertical)
			var crossing := _lattice.cross_streets(vertical)
			var lo := crossing.start_of(span.z) + crossing.road_end()
			var hi := crossing.start_of(span.w + 1) + crossing.road_start()
			var rows := {}
			for at in positions:
				var tile := map.world_to_tile(at)
				var across: int = tile.x if vertical else tile.y
				if street.index_at(across) != corridor:
					continue
				var along: int = tile.y if vertical else tile.x
				if along != lo and along != hi - 1:
					continue
				rows[along] = true
				t.check(map.street_kind_at(vertical, tile) == GameEnums.StreetKind.PEDESTRIAN,
						"seed %d: a bollard in span %s stands on paving" % [_seed(i), span])
				t.check(street.is_road(street.offset_at(across)),
						"seed %d: a bollard in span %s stands on the carriageway, not the pavement"
						% [_seed(i), span])
				var step := 1 if along == hi - 1 else -1
				var beyond := Vector2i(tile.x, tile.y + step) if vertical \
						else Vector2i(tile.x + step, tile.y)
				t.check(map.street_kind_at(vertical, beyond) != GameEnums.StreetKind.PEDESTRIAN,
						"seed %d: the row just past a bollard in span %s is still paving"
						% [_seed(i), span])
			t.check(rows.size() == 2,
					"seed %d: span %s gets exactly two rows of bollards (got %d)"
					% [_seed(i), span, rows.size()])

## An alley is `ALLEY_WIDTH_TILES` (2) tiles wide, and its offset from the lot edge is rolled even
## so it lands exactly on a cell's edge — one cell wide to the route search, never two. The cells of a
## block are two tiles wide from the block's own edge (`RouteCells`), so an even offset is what starts
## the alley on one.
func _test_an_alley_is_exactly_one_cell_wide(t: TestRunner) -> void:
	var checked := 0
	for i in 40:
		var map := _map(i)
		for alley in map.alley_lots():
			checked += 1
			var vertical := alley.size.x == Tuning.ALLEY_WIDTH_TILES
			var cell := map.route_cells().rect_of(map.route_cells().cell_of(alley.position))
			var is_one_cell := cell.position.x == alley.position.x and cell.size.x == alley.size.x \
					if vertical else cell.position.y == alley.position.y and cell.size.y == alley.size.y
			t.check(is_one_cell, "seed %d: alley %s is one route cell wide (%s)" % [_seed(i), alley, cell])
	t.check(checked > 0, "some generated city has an alley to check (%d found)" % checked)

	# The roll behind it: the offset from the block's edge is even and leaves at least two tiles of
	# building either side, which is the range `_alley_rect` asks `_even_offset` for, and an alley across
	# the block (east to west) lies on a multiple of half the least rows, at least that many rows from the
	# block's north edge and from its south edge.
	var rolled := 0
	for i in 40:
		var map := _map(i)
		for block: Vector2i in map.blocks_with_layouts():
			var alley: Rect2i = (map.layout_of(block) as BlockLayout).alley_rect()
			if not alley.has_area():
				continue
			rolled += 1
			var lot := _lattice.block_rect(block)
			var vertical := alley.size.x == Tuning.ALLEY_WIDTH_TILES
			var offset := alley.position.x - lot.position.x if vertical \
					else alley.position.y - lot.position.y
			t.check(offset % 2 == 0, "seed %d: alley %s sits an even %d from the block's edge"
					% [_seed(i), alley, offset])
			t.check(offset >= 2 and offset <= (lot.size.x if vertical else lot.size.y) - Tuning.ALLEY_WIDTH_TILES - 2,
					"seed %d: alley %s leaves two tiles of building either side (offset %d)"
					% [_seed(i), alley, offset])
			if not vertical:
				t.check(offset >= _least_rows and offset % (_least_rows / 2) == 0
						and lot.size.y - Tuning.ALLEY_WIDTH_TILES - offset >= _least_rows,
						"seed %d: alley %s across the block lies %d rows from its north edge, on a multiple of half of %d, and leaves %d of building south"
						% [_seed(i), alley, offset, _least_rows,
						lot.size.y - Tuning.ALLEY_WIDTH_TILES - offset])
	t.check(rolled > 0, "some block's layout holds an alley (%d found)" % rolled)

## **The tutorial's ground is laid in every generated city, and nothing lasting stands on it**
## (inbox #1838 in merry-wombat): the park is a one-block park with a playground, the blocks round the route are plain
## single-block residential, no marked street is built over by a dead end, a big building, the power
## station or an apartment complex, and no precinct's paving touches a marked street or a junction box
## of the route. Barriers placed at dawn are not asked: nothing here is a day.
##
## Guarded against vacuity by counting what the placement had to refuse: the precinct stretches whose
## paving lies within a street's width of the kept ground, and the hard-blocked streets that meet a
## marked street at a junction, since a sweep whose cities rolled none beside the ground would pass
## by having nothing to refuse.
func _test_the_tutorials_ground_is_laid_and_nothing_lasting_is_built_on_it(t: TestRunner) -> void:
	var blockers_beside := 0
	var precincts_beside := 0
	for i in 24:
		var map := _map(i)
		var ground := map.tutorial_ground()
		t.check(ground != null, "seed %d: the city has a tutorial ground" % _seed(i))
		if ground == null:
			continue
		for park in ground.park_blocks():
			var layout := map.layout_of(park)
			t.check(map.starting_purpose(park) == GameEnums.BlockPurpose.PARK
					and map.lot_blocks(park) == Rect2i(park, Vector2i.ONE)
					and layout != null and layout.has_playground(),
					"seed %d: the tutorial park %s is a one-block park with a playground" % [_seed(i), park])
		var apart := (ground.park_blocks()[1] - ground.park_blocks()[0]).abs()
		t.check(maxi(apart.x, apart.y) >= 2,
				"seed %d: neither tutorial park is in the other's ring (%s)" % [_seed(i), ground.park_blocks()])
		for block in ground.plain_blocks():
			t.check(map.starting_purpose(block) == GameEnums.BlockPurpose.RESIDENTIAL
					and map.lot_blocks(block) == Rect2i(block, Vector2i.ONE),
					"seed %d: the block %s beside the route is plain residential" % [_seed(i), block])
		for key in ground.marked_streets():
			t.check(map.has_street(key) and not map.is_hard_blocker(key),
					"seed %d: the marked street %s is a street and is built over by nothing" % [_seed(i), key])
			var marked_street := map.street_network().by_key(key)
			var ordinary := true
			for tile in map.rect_tiles(marked_street.tile_rect()):
				ordinary = ordinary and map.street_kind_at(not marked_street.horizontal, tile) \
						== GameEnums.StreetKind.ORDINARY
			t.check(ordinary, "seed %d: the marked street %s is ordinary along all of it" % [_seed(i), key])
		var marked_junctions := {}
		for key in ground.marked_streets():
			var marked := map.street_network().by_key(key)
			marked_junctions[marked.a] = true
			marked_junctions[marked.b] = true
		for segment in map.street_network().segments():
			if map.is_hard_blocker(segment.key()) \
					and (marked_junctions.has(segment.a) or marked_junctions.has(segment.b)):
				blockers_beside += 1
		for span in map.precinct_stretches():
			var paving := Lattices.precinct_paving(span, _lattice)
			for kept in ground.paving_kept_off():
				t.check(not kept.intersects(paving),
						"seed %d: precinct %s paves nothing the tutorial keeps (%s)" % [_seed(i), span, kept])
				if _lattice.with_the_streets_round(kept).intersects(paving):
					precincts_beside += 1
	t.check(blockers_beside > 0 and precincts_beside > 0,
			("the sweep met hard-blocked streets (%d) and precinct paving (%d) beside the ground " +
			"to keep off it") % [blockers_beside, precincts_beside])

## **The second opinion asks the city that came out** and not the placement that made it, so a
## marked street taken out of the lattice after the fact is a problem it names, and so is the second
## walk's own park street, which only the second walk's route stands on.
func _test_the_second_opinion_sees_a_tutorial_street_gone(t: TestRunner) -> void:
	var map := CityGenerator.generate(_seed(0), _lattice)
	var whole := CityGenerator.validation_problems(map)
	t.check(whole.is_empty(), "the city as generated holds every guarantee: %s" % [whole])
	var key := map.tutorial_ground().marked_streets()[0]
	var copy := map.copy()
	map.mark_street_absent(key)
	var problems := CityGenerator.validation_problems(map)
	t.check(problems.any(func(problem: String) -> bool: return problem.contains("tutorial")),
			"a marked street taken out of the lattice is named a tutorial problem: %s" % [problems])
	copy.mark_street_absent(copy.tutorial_ground().walks()[1].park_street_key())
	var second := CityGenerator.validation_problems(copy)
	t.check(second.any(func(problem: String) -> bool: return problem.contains("tutorial")),
			"the second walk's park street taken out is named a tutorial problem: %s" % [second])

## The blocks a rect of blocks covers, row by row.
func _blocks_in(blocks: Rect2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for y in range(blocks.position.y, blocks.end.y):
		for x in range(blocks.position.x, blocks.end.x):
			found.append(Vector2i(x, y))
	return found

func _seed(index: int) -> int:
	# Spread the seeds out; consecutive integers are what generate() retries with.
	return 1000 + index * 7919

## **No calm area touches the outer ring of blocks, and none sits in either block column beside the
## main road.** *(M52, built from M47's entry; playtest 16 finding 4: "this map shows multiple calm
## zones at the edge of the map which should be impossible".)*
##
## Stated over `map.calm_blocks_now()` and every block of every lot, for the same reason the ring test
## below is: that list is what the telemetry map outlines, and the outlines in the outer column are
## what the player was looking at when they said it. A rule checked over the *placement* path would
## have agreed with the placement path — three of them place calm and it took one shared question
## over a footprint to stop them drifting.
##
## Measured over 40 seeds: **4.42 calm areas per city touched the edge and 1.50 sat beside the
## spine** before the rule, both zero after, with open calm per city unmoved inside its 5–7 band
## (8.85 areas of which 3.00 courtyards → 8.43 of which 2.55) and generation retries per city
## falling 0.50 → 0.00 — because a courtyard beside the front door used to fail the home-distance
## guarantee and roll the whole map again.
func _test_calm_is_never_at_the_edge_or_beside_the_spine(t: TestRunner) -> void:
	var last := Tuning.CITY_BLOCKS - Vector2i.ONE
	for i in 24:
		var map := _map(i)
		for anchor in map.calm_blocks_now():
			var lot := map.lot_blocks(anchor)
			for block in _blocks_in(lot):
				t.check(block.x > 0 and block.y > 0 and block.x < last.x and block.y < last.y,
						"seed %d: calm area %s has a block at the map edge (%s)"
						% [_seed(i), anchor, block])
				t.check(block.x != map.main_road_corridor() and block.x != map.main_road_corridor() - 1,
						"seed %d: calm area %s has a block beside the main road (%s, spine %d)"
						% [_seed(i), anchor, block, map.main_road_corridor()])

## **No two calm areas are anywhere in each other's eight-block ring, corners included, whatever
## kind of calm they are.** *(Playtest 14 finding 7, and the 2026-08-31 re-report off a telemetry
## map: "I see two diagonally adjacent parks — that bug is still not fixed?")*
##
## Asserted here rather than only inside `CityGenerator.validation_problems()`, and that is the
## point of it existing at all: the guarantee check was **both** of the things that were wrong. It
## skipped every lot that was not `_OPEN_CALM`, so a courtyard was not a calm area as far as the
## guarantee went, and it stepped `RIGHT` and `DOWN` only, so it had never looked at a diagonal —
## including through M49, which fixed the diagonal in the placement rule and left the guarantee
## checking the old shape. A test that only called the guarantee check would have agreed with it
## about both.
##
## So this walks the whole ring itself, over `map.calm_blocks_now()` — the list the closure planner, the
## park rules and the telemetry picture all use, which is the list the player is looking at.
##
## Measured before the fix: 10 cities in 40 had at least one pair, 12 side by side and 8 diagonal,
## and every one of them was courtyard-to-courtyard. It costs one extra generation attempt in
## forty and takes calm areas per city from 9.22 to 9.18.
func _test_no_two_calm_areas_are_in_each_others_ring(t: TestRunner) -> void:
	for i in 24:
		var map := _map(i)
		var owner := {}
		for block in map.calm_blocks_now():
			var lot := map.lot_blocks(block)
			for y in range(lot.position.y, lot.end.y):
				for x in range(lot.position.x, lot.end.x):
					owner[Vector2i(x, y)] = block
		for member: Vector2i in owner:
			for dy: int in [-1, 0, 1]:
				for dx: int in [-1, 0, 1]:
					var neighbour: Vector2i = member + Vector2i(dx, dy)
					if not owner.has(neighbour) or owner[neighbour] == owner[member]:
						continue
					t.check(false,
							"seed %d: calm areas %s (%s) and %s (%s) meet at %s"
							% [_seed(i), owner[member],
							GameEnums.BlockPurpose.keys()[map.starting_purpose(owner[member])],
							owner[neighbour],
							GameEnums.BlockPurpose.keys()[map.starting_purpose(owner[neighbour])],
							member])

# ------------------------------------------------------ the rows a building needs ---

## **A court inside one block keeps its size and leaves the same rows of building north and south of it**:
## what the block leaves (`(rows - court) / 2`) and never more than the city's least rows, so a court is
## there on a lattice whose blocks are longer, with the house on each side of it as deep as its lot's own
## least allows. Where the block leaves no more than the least, the two are the same number and the court
## lies exactly between them.
func _test_a_court_inside_a_block_leaves_the_rows_the_block_leaves(t: TestRunner) -> void:
	var courts := 0
	var cities_with_a_court := 0
	for i in 40:
		var map := _map(i)
		var courts_before := courts
		for block: Vector2i in map.blocks_with_layouts():
			if map.starting_purpose(block) != GameEnums.BlockPurpose.COURTYARD \
					or map.lot_blocks(block).size != Vector2i.ONE:
				continue
			courts += 1
			var court := (map.layout_of(block) as BlockLayout).open_ground()
			var lot := _lattice.block_rect(block)
			var leaves := (lot.size.y - court.size.y) / 2
			var north := court.position.y - lot.position.y
			var south := lot.end.y - court.end.y
			var where := "seed %d: the court of block %s" % [_seed(i), block]
			t.check(court.size == Vector2i.ONE * CityGenerator.COURTYARD_SIZE_TILES,
					"%s keeps its size (%s)" % [where, court.size])
			t.check(north >= mini(_least_rows, leaves) and south >= mini(_least_rows, leaves),
					"%s leaves %d rows of building north and %d south, at least %d" %
					[where, north, south, mini(_least_rows, leaves)])
			if leaves <= _least_rows:
				t.check(north == south,
						"%s leaves the same rows north and south where the block leaves no more than the least (%d, %d)"
						% [where, north, south])
		cities_with_a_court += int(courts > courts_before)
	t.check(courts > 0, "some generated city has a court inside a block to ask (%d found)" % courts)
	# A rule that can only be kept by laying no court is caught here (the plan's "most cities have a
	# court"): three cities in four is far under what the cuts lay and far over what a rule that leaves
	# the courts a small chance each would.
	t.check(cities_with_a_court * 4 >= 40 * 3,
			"at least three cities in four have a court inside a block (%d of 40)" % cities_with_a_court)

## **A front yard is a lot of its own kind and no building** (inbox #1957 in minty-gecko: a building has at
## least one wall and one roof; a walled yard is no building): of the two pieces beside her doorstep, one
## that can hold the city's least rows is a building and one that cannot is a front yard, solid as the
## building would be, with no building over it. So where a piece (`HOME_SIZE_TILES.y` rows deep) is
## shallower than the least every city has two, and where it is not every city has none.
func _test_a_front_yard_is_no_building_and_is_there_where_a_piece_cannot_hold_a_floor(t: TestRunner) -> void:
	var yards_found := 0
	var cities := 40
	for i in cities:
		var map := _map(i)
		var home := map.home_tile_rect()
		var beside_buildings := 0
		for lot: Rect2i in map.building_lots():
			if _is_beside_the_doorstep(lot, home):
				beside_buildings += 1
				t.check(lot.size.y >= _least_rows,
						"seed %d: the building %s beside her doorstep holds the least rows %d"
						% [_seed(i), lot, _least_rows])
		var yards := map.front_yard_lots()
		yards_found += yards.size()
		t.check(beside_buildings + yards.size() == 2,
				"seed %d: the two pieces beside her doorstep are each a building or a front yard (%d, %d)"
				% [_seed(i), beside_buildings, yards.size()])
		for yard in yards:
			t.check(_is_beside_the_doorstep(yard, home) and yard.size.y < _least_rows,
					"seed %d: the front yard %s lies beside her doorstep and cannot hold %d rows"
					% [_seed(i), yard, _least_rows])
			for tile in map.rect_tiles(yard):
				t.check(map.tile_at(tile) == GameEnums.TileType.BUILDING and not map.is_walkable(tile)
						and not map.lot_at(tile).has_area(),
						"seed %d: the front yard's tile %s is solid, and no building stands over it"
						% [_seed(i), tile])
	var expected := 2 * cities if CityGenerator.HOME_SIZE_TILES.y < _least_rows else 0
	t.check(yards_found == expected,
			"the pieces beside her doorstep, %d rows deep, are front yards where the least is %d rows (%d of %d)"
			% [CityGenerator.HOME_SIZE_TILES.y, _least_rows, yards_found, expected])

## **A court has the archways it was handed, each onto a street of its own** (the player's "inner court
## yards should have two entrances", PLAYTEST-24 1). Every court has the number of archways the city was laid by
## (`_archways`); each is one tile wide and runs from the court to an edge of its lot, onto a walkable tile;
## and the archways of one court are on different sides of it, so that each opens onto a street of its own.
## Where the city is laid by two they are on opposite sides, in every court.
func _test_a_court_has_the_archways_it_was_handed_each_onto_a_street_of_its_own(t: TestRunner) -> void:
	var courts := 0
	for i in 40:
		var map := _map(i)
		for block: Vector2i in map.blocks_with_layouts():
			if map.starting_purpose(block) != GameEnums.BlockPurpose.COURTYARD:
				continue
			var layout: BlockLayout = map.layout_of(block)
			var lot := map.lot_rect(block)
			var court := layout.open_ground()
			var archways := layout.passage_rects()
			var where := "seed %d: the court of block %s" % [_seed(i), block]
			courts += 1
			t.check(archways.size() == _archways,
					"%s has the %d archways it was handed (%d)" % [where, _archways, archways.size()])
			var sides := {}
			var streets := {}
			for archway in archways:
				t.check(mini(archway.size.x, archway.size.y) == 1 and lot.encloses(archway),
						"%s has an archway one tile wide inside its lot (%s)" % [where, archway])
				var side := _side_of(archway, court)
				t.check(side >= 0, "%s has an archway beside the court (%s)" % [where, archway])
				var outside := _tile_beyond_the_lot(archway, lot, side)
				t.check(not lot.has_point(outside) and map.is_walkable(outside),
						"%s has an archway that reaches the lot's edge at %s, onto a walkable tile (%s)"
						% [where, archway, outside])
				sides[side] = true
				# An apartment complex's archway lands in the middle of its side, where the street it
				# absorbed meets the street beyond: a junction, which no street holds, so the side names it.
				var street := map.street_network().segment_containing(outside)
				streets[street.key() if street else Vector3i(-1, side, -1)] = true
			t.check(sides.size() == archways.size() and streets.size() == archways.size(),
					"%s has each archway on a side of its own, onto a street of its own (%d sides, %d streets of %d)"
					% [where, sides.size(), streets.size(), archways.size()])
			if archways.size() == 2:
				t.check(_side_of(archways[0], court) ^ 1 == _side_of(archways[1], court),
						"%s has its two archways on opposite sides" % where)
	t.check(courts > 0, "the sweep had courts to ask (%d)" % courts)

## **The side opposite the first archway has room**, on the game's blocks of 10 at
## its least of 2 rows, and at the plan's least of 4. Every court, of one block or of an apartment
## complex, has both archways, on opposite sides; and a city that is valid with one archway is valid with two,
## so that no piece the second archway leaves is left shallow (`CityGenerator._without_shallow_pieces()`).
const OPPOSITE_PAIRS := [Vector2i(10, 2), Vector2i(10, 4)]
const OPPOSITE_SEEDS := 3

func _test_the_side_opposite_the_first_archway_has_room(t: TestRunner) -> void:
	var single := 0
	var joined := 0
	var validated := 0
	for pair: Vector2i in OPPOSITE_PAIRS:
		var block_size := pair.x
		var least := pair.y
		# The game's own widths, and the same streets of seven tiles up and six across on square tiles.
		var lattice := Lattices.game() if pair == OPPOSITE_PAIRS[0] \
				else Lattices.seven_up_six_across(block_size, 2)
		for seed_value in OPPOSITE_SEEDS:
			var seed_of_the_city := seed_value * 977 + 31
			var where := "blocks of %d, least %d, seed %d" % [block_size, least, seed_of_the_city]
			var map := CityGenerator.generate(seed_of_the_city, Lattices.housed(lattice, least, 2))
			var with_one := CityGenerator.generate(seed_of_the_city, Lattices.housed(lattice, least, 1))
			# `generate()` takes the next seed when a city is refused, so a second archway that broke
			# the seed would otherwise be hidden by the next seed's city: the two are the seed's own.
			if with_one.city_seed() == seed_of_the_city \
					and CityGenerator.validation_problems(with_one).is_empty():
				validated += 1
				t.check(map.city_seed() == seed_of_the_city,
						"%s: a seed valid with one archway is not given up with two" % where)
				t.check(CityGenerator.validation_problems(map).is_empty(),
						"%s: a city valid with one archway is valid with two" % where)
			for block: Vector2i in map.blocks_with_layouts():
				if map.starting_purpose(block) != GameEnums.BlockPurpose.COURTYARD:
					continue
				var layout: BlockLayout = map.layout_of(block)
				var archways := layout.passage_rects()
				var is_single := map.lot_blocks(block).size == Vector2i.ONE
				single += int(is_single)
				joined += int(not is_single)
				t.check(archways.size() == 2 and _side_of(archways[0], layout.open_ground()) ^ 1
						== _side_of(archways[1], layout.open_ground()),
						"%s: the court of block %s has two archways on opposite sides" % [where, block])
	t.check(single > 0 and joined > 0,
			"courts of one block (%d) and of an apartment complex (%d) were asked" % [single, joined])
	t.check(validated > 0, "some city was valid with one archway to hold the two to (%d)" % validated)

## Whether `tile` is in one of the archways of `layout`.
func _in_an_archway(layout: BlockLayout, tile: Vector2i) -> bool:
	for archway in layout.passage_rects():
		if archway.has_point(tile):
			return true
	return false

## Which side of `court` the archway `archway` is on: 0 north, 1 south, 2 west, 3 east, or -1 where it is on none.
func _side_of(archway: Rect2i, court: Rect2i) -> int:
	var across := archway.position.x >= court.position.x and archway.position.x < court.end.x
	var along := archway.position.y >= court.position.y and archway.position.y < court.end.y
	if across and archway.end.y == court.position.y:
		return 0
	if across and archway.position.y == court.end.y:
		return 1
	if along and archway.end.x == court.position.x:
		return 2
	if along and archway.position.x == court.end.x:
		return 3
	return -1

## The tile just past the edge of `lot` that the archway `archway`, on `side` of its court, opens onto.
func _tile_beyond_the_lot(archway: Rect2i, lot: Rect2i, side: int) -> Vector2i:
	match side:
		0:
			return Vector2i(archway.position.x, lot.position.y - 1)
		1:
			return Vector2i(archway.position.x, lot.end.y)
		2:
			return Vector2i(lot.position.x - 1, archway.position.y)
		_:
			return Vector2i(lot.end.x, archway.position.y)

## Whether `piece` is one of the two pieces of the home block beside the doorstep `home`: in its rows, against it
## to the west or to the east.
func _is_beside_the_doorstep(piece: Rect2i, home: Rect2i) -> bool:
	return piece.position.y >= home.position.y and piece.end.y <= home.end.y \
			and (piece.end.x == home.position.x or piece.position.x == home.end.x)

## **The search through the seeds after a seed's own is rare**: `generate()` moves on to the next seed when
## a city fails its guarantees (`CityMap.city_seed()` is the seed the city was laid from), and a rule that
## only some seeds can keep is a rule that has moved the search, whose cost `generate()` hides. A few
## cities in forty may move on, as fewer than one in a hundred does on the game's lattice; a rule that cannot be
## kept by many seeds moves a good share of them.
func _test_the_search_through_the_seeds_is_rare(t: TestRunner) -> void:
	var moved := 0
	for i in 40:
		moved += int(_map(i).city_seed() != _seed(i))
	t.check(moved <= 4, "at most one city in ten took a later seed than its own (%d of 40)" % moved)

# ----------------------------------------------------- a street's direction ---

## **A lattice whose two directions differ in every number the generator picks between**: streets of 11 tiles
## up the screen (period 19) and 6 across it (period 14) on blocks of 8, so that a pick of the wrong
## direction's street lands on a different tile or a different count whichever way it is swapped. The
## places are written out below by hand from those numbers, never taken from the generator's own answer.
func _the_lattice_of_two_widths() -> StreetLattice:
	return Lattices.of(8, 2, 2, 7)

## **Two places where the generator picks a direction's street, and a lattice of equal widths cannot tell
## the right pick from the wrong one**: how far from the home a calm footprint must stand, by the period of
## the street running up for the blocks along the screen and of the one running across for the blocks down it
## (`_too_near_the_home()`), and the tiles a precinct's paving owns, its street's width and its place from
## the streets that cross it (`_precinct_rect()`).
##
## The least walk to a park is 36 tiles on this lattice (30 over a reference period of 14, taken over the mean
## of 19 and 14 and rounded up), so the home clearance is `ceil((36 + 8) / period)` blocks a direction: 44 over
## 19 is 3 along the screen, 44 over 14 is 4 down it. A single block is near the home where it is closer than
## that in both, so one 2 along and 3 down is near, and one 3 along and 1 down, or 1 along and 4 down, is not. The paving of a span (its
## direction, its street, its first and last block) runs from the box before its first block to the box past
## its last: a vertical span on street 2 over blocks 1 to 2 is the 11 wide street at 38 from 20 to 42 down;
## a horizontal one the 6 tall street at 28 from 30 to 57 along.
func _test_each_direction_of_a_street_is_read_where_the_generator_picks_one(t: TestRunner) -> void:
	var lattice := _the_lattice_of_two_widths()
	var home := (Tuning.CITY_BLOCKS - Vector2i.ONE) / 2
	for case: Array in [[Vector2i(2, 3), true], [Vector2i(3, 1), false], [Vector2i(1, 4), false],
			[Vector2i(3, 3), false], [Vector2i(0, 0), true]]:
		var away: Vector2i = case[0]
		for toward: Vector2i in [Vector2i(1, 1), Vector2i(-1, -1)]:
			var footprint := Rect2i(home + away * toward, Vector2i.ONE)
			t.check(CityGenerator._too_near_the_home(footprint, lattice) == case[1],
					"a block %s from the home is %s it on streets 11 up and 6 across"
					% [away * toward, "near" if case[1] else "clear of"])
	t.check(CityGenerator._precinct_rect(Vector4i(1, 2, 1, 2), lattice) == Rect2i(38, 20, 11, 22),
			"a precinct running up on street 2 over blocks 1 to 2 paves 38, 20, 11 by 22 on streets 11 up and 6 across (%s)"
			% CityGenerator._precinct_rect(Vector4i(1, 2, 1, 2), lattice))
	t.check(CityGenerator._precinct_rect(Vector4i(0, 2, 1, 2), lattice) == Rect2i(30, 28, 27, 6),
			"a precinct running across on street 2 over blocks 1 to 2 paves 30, 28, 27 by 6 on streets 11 up and 6 across (%s)"
			% CityGenerator._precinct_rect(Vector4i(0, 2, 1, 2), lattice))
