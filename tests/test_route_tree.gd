extends RefCounted
## The day's corridor: `RouteTree`.
##
## What this has to hold is the construction's own promises, because every one of them is a
## promise placement will lean on and every one of them fails silently:
##
## - a branch **arrives** — its routes are connected chains of grid cells from a way into the
##   calm area to the doorstep, and nothing else looks different from a chain that stops halfway;
## - the two routes of one area **share no cell**, which is the whole of "same colours may not
##   merge" and the only reason a second route is worth offering at all;
## - different areas **do** share, because the sharing is what makes placement cheap and a tree
##   that has quietly become a star still passes everything else here;
## - and the same day grows the same tree, twice, on a different afternoon.
##
## **Which cases keep a generated city, and why** (a suite that builds a real city and is not a
## direct test of the city says so). The cases over `_days` (`BASE_SEED`, `SEEDS` cities, each planned
## on `DAYS`) hold the construction's promises of **every day the generator plans**: a route is a walk
## that arrives, it stays off shut streets, the main road, a carriageway and the alleys, it ends where it
## touches its area, no route crosses or runs beside another open park, a street holding only ends is
## off the tree, the two routes of one area share no cell, every reachable calm area is on the tree,
## a gap is a street between two strands, and the same day grows the same tree. Each is an exact
## guarantee swept over cities, and a sweep may fail on one city only: they stand on what the
## generator lays (the calm zones that absorb streets, the precincts, the main road, the arcs that
## spoil a park, the closures `ClosurePlanner` plans against the tree), none of which a drawn map
## lays at once, and each sweep's own count (`routes to ask`, `tiles examined`) is its premise check
## that it asked something. **Every other case is drawn**: the hand-laid map of five parks
## (`_grown_on_the_five_parks_map()`) under one roll, and `DrawnStreetMap` with parks and a power
## station for the cases that plan a day. A drawn case holds one interaction of the growth and fails
## under a mutation of the code it holds, and what the drawn map lacks is what the sweeps above are
## for. **A share over the cities** (how much of a day's ground two areas share, how many areas are
## offered two routes, how much of the rim a gap is, how many areas are reached another way on
## another day) **is a measurement and not a test**: `tests/probes/gentle_otter_route_tree_shares.gd`
## prints each, and the rule each stood in for is a drawn case with an exact answer.

## Enough seeds to catch a layout that only goes wrong in one arrangement, few enough that the
## suite stays quick. The work is per-day planning, not generation.
const SEEDS := 6
## The first of the seeds, each 31 on from the last.
const BASE_SEED := 4681
## The days the sweeps plan on each city.
const DAYS := [1, 5, 9, 14]

## One planned day, kept whole so every test below asks about the same thing.
class Day extends RefCounted:
	var map: CityMap
	var day: int
	var closures: Array[RoadClosure] = []
	var blocked := {}
	var home: StreetNetwork.Segment
	var areas: Array[ClosurePlanner.CalmArea] = []
	var tree: RouteTree
	## The same day grown a second time, taken **here** rather than in the test that compares
	## them: one `CityMap` is shared by every day of a seed and `repaint()` moves what is calm, so
	## asking a later test to re-grow day 1 asks it against day 14's city.
	var again: RouteTree
	## The edge (`CalmEdge`) of each area that is calm on this day, by its block. An edge is the same on
	## every day, since it reads what can be walked and never what a block is; which areas are calm is
	## the day's.
	var edges := {}
	## Tile -> true for every tile of an open calm area's ground and of the streets that hold a cell of its
	## edge, taken while the map was painted for this day: what R2 keeps a route off.
	var spared := {}

var _days: Array[Day] = []
## How many of the cities have a witness that goes through an alley, the premise of
## `_test_no_route_goes_through_an_alley()`.
var _witnesses_in_an_alley := 0
## The layout every city and every drawn map of the suite is on.
var _lattice: StreetLattice

## The suite on `lattice`, the game's unless `test_route_tree_seven_and_six.gd` hands another.
func _init(lattice := Lattices.game()) -> void:
	_lattice = lattice

func run(t: TestRunner) -> void:
	for i in SEEDS:
		var map := CityGenerator.generate(BASE_SEED + i * 31, _lattice)
		_test_no_route_goes_through_an_alley(t, map)
		for day: int in DAYS:
			_days.append(_plan(map, day))
	t.check(_witnesses_in_an_alley > 0, "a route could go through an alley: the witness does in %d of %d cities"
			% [_witnesses_in_an_alley, SEEDS])
	_test_a_route_is_a_walk_from_the_calm_to_the_door(t)
	_test_the_tree_only_uses_streets_that_are_there(t)
	_test_no_route_runs_along_the_main_road(t)
	_test_a_route_crosses_a_carriageway_only_at_a_junction(t)
	_test_a_route_ends_where_it_touches_its_area(t)
	_test_no_route_crosses_or_runs_beside_another_open_park(t)
	_test_a_merge_at_a_long_parks_side_does_not_touch_the_park_again(t)
	_test_the_rim_leaves_out_an_absorbed_street(t)
	_test_the_spur_may_walk_the_street_its_door_stands_on(t)
	_test_the_spur_takes_a_parks_street_before_the_main_road(t)
	_test_the_spur_goes_round_a_park_and_not_over_it(t)
	_test_the_spur_takes_the_main_road_where_nothing_else_is_left(t)
	_test_a_street_holding_only_ends_is_not_on_the_tree(t)
	_test_the_two_routes_of_one_area_share_no_cell(t)
	_test_a_tile_says_which_branches_it_carries(t)
	_test_different_areas_share_ground(t)
	_test_every_reachable_calm_area_is_on_the_tree(t)
	_test_a_gap_joins_two_parallel_strands(t)
	_test_a_gap_is_on_the_rim(t)
	_test_the_same_day_grows_the_same_tree(t)
	_test_a_different_day_is_a_different_way(t)
	_test_the_cells_ahead_follow_a_route_the_way_she_heads(t)
	_test_at_a_shared_cell_every_route_through_it_is_ahead(t)
	_test_off_the_tree_nothing_is_ahead_and_a_place_counts_as_ahead(t)
	_test_a_heading_turns_the_way_round_only_where_a_route_doubles_back(t)

# ----------------------------------------------------------------- the branch ---

## **A route to an area touches it in exactly one cell, its first, and ends at one of its
## junctions** (inbox #1950 in lilac-koala, the player: route calculations stop when they touch a park). Over the
## suite's days, for every route of every branch: its first cell is the one cell of its area's edge
## (`CalmEdge`, the cells outside the area that touch it); no cell is on the area's ground; none but
## the first is on one of the area's streets; and the cells it has in the boxes of the area's
## junctions are in one box. Most routes hold exactly one box: the one they step into from the end
## cell. A courtyard has no street and no junction, so its archway cell is the whole of its edge.
func _test_a_route_ends_where_it_touches_its_area(t: TestRunner) -> void:
	var asked := 0
	var in_one_box := 0
	for planned in _days:
		for branch in planned.tree.branches():
			var edge: CalmEdge = planned.edges.get(branch.area)
			var area := _area_of(planned, branch.area)
			if edge == null or area == null:
				continue
			var streets := {}
			for key in edge.streets():
				streets[key] = true
			var junctions := {}
			for junction in edge.junctions():
				junctions[junction] = true
			for route in branch.routes:
				asked += 1
				var touching := 0
				var in_ground := 0
				var on_streets := 0
				var boxes := {}
				for i in route.size():
					var cell: Vector2i = route[i]
					var tile := planned.map.route_cells().rect_of(cell).position
					if edge.touches(tile):
						touching += 1
						t.check(i == 0, "seed %d day %d: the cell of the edge is the first of the route (%d)"
								% [planned.map.city_seed(), planned.day, i])
					# A courtyard's end cell is the archway cell, which straddles the court's edge.
					if i > 0 and area.rect.has_point(tile):
						in_ground += 1
					var segment := planned.map.street_network().segment_containing(tile)
					if segment and streets.has(segment.key()) and i > 0:
						on_streets += 1
					var junction := _lattice.junction_at(tile)
					if junction != Vector2i(-1, -1) and junctions.has(junction):
						boxes[junction] = true
				var where := "seed %d day %d area %s" % [planned.map.city_seed(), planned.day,
						branch.area]
				t.check(touching == 1, "%s: a route touches its area in one cell (%d)" % [where, touching])
				t.check(in_ground == 0, "%s: no cell of a route is the area's ground (%d)" % [where, in_ground])
				t.check(on_streets == 0, "%s: no cell but the first is on the area's streets (%d)"
						% [where, on_streets])
				t.check(boxes.size() <= 1, "%s: a route is in at most one of the area's junction boxes (%d)"
						% [where, boxes.size()])
				if boxes.size() == 1:
					in_one_box += 1
	t.check(asked > 0, "there were routes to ask (%d)" % asked)
	t.check(in_one_box > 0, "some routes stepped into a junction box of their area (%d)" % in_one_box)

## **R2: no route crosses another open park's ground or walks either sidewalk of one of its
## streets** (inbox #1950 in lilac-koala, the player: a street adjacent to a park is not on a route;
## inbox #2390 in jolly-otter: "parks are not meant as cut through. A route shouldn't go through it in
## the first place"). Over the suite's days, on every tree, no cell of a route but its first (the end
## cell, which stands on its own park's street, and on a street between two parks, on the other's too)
## is on the ground of an open calm area or on a tile of one of its streets, its own included, the
## street the power station's door stands on excepted (`_test_the_spur_may_walk_the_street_its_door_stands_on()`).
## A junction box is on none: a route crosses at a park's corner. A branch has no search that lets one in, so
## there is no tree the rule is allowed not to hold on; only the trunk and the spur, which are in no branch's
## routes but where a branch merged into them, may fall back on a park's street
## (`_test_the_spur_takes_a_parks_street_before_the_main_road()`).
func _test_no_route_crosses_or_runs_beside_another_open_park(t: TestRunner) -> void:
	var asked := 0
	var days_with_a_second_open_area := 0
	var on_spared_ground := 0
	for planned in _days:
		var open_areas := 0
		for area in planned.areas:
			if not area.block in planned.map.shut_calm():
				open_areas += 1
		if open_areas > 1:
			days_with_a_second_open_area += 1
		var door_street := _door_street_tiles(planned.map, planned.day)
		for branch in planned.tree.branches():
			for route in branch.routes:
				asked += 1
				for i in range(1, route.size()):
					var cell: Vector2i = route[i]
					for tile in _tiles_of(planned.map, cell):
						if planned.spared.has(tile) and not door_street.has(tile):
							on_spared_ground += 1
							break
	t.check(asked > 0, "there were routes to ask (%d)" % asked)
	t.check(days_with_a_second_open_area > 0, "some day had a second open calm area for a route to avoid (%d)"
			% days_with_a_second_open_area)
	t.check(on_spared_ground == 0, "no cell of a route but its first is on an open area's ground or streets (%d)"
			% on_spared_ground)

## The tiles of the street the power station's door stands on, on the day its door is a destination;
## none on any other day.
func _door_street_tiles(map: CityMap, day: int) -> Dictionary:
	var found := {}
	if day != Tuning.POWER_STATION_DAY or not map.has_power_station():
		return found
	for tile in map.rect_tiles(map.power_station_door_street().tile_rect()):
		found[tile] = true
	return found

## The doorstep's street on the hand-drawn map of the five parks, a horizontal street far from the parks and
## off the main road.
const DRAWN_HOME := Vector3i(2, 1, 0)
## The five parks of that map, as the cases that plan a day lay them too (`DrawnStreetMap`), and the block
## her home is on there. They stand closer than the generator lays calm ground (one on each diagonal block of the
## first), so that several branches meet in few streets; no case asks what the first one's own way is. The tree of a case that grows no day is grown on the same streets under
## `DRAWN_ROLL`, the roll every such case uses. Each asks something every roll answers
## (swept over rolls 0 up to 300, not kept: every check holds under every roll but one, the bound of
## `_test_different_areas_share_ground()`, which roll 171 breaks and whose comment says so). A second
## route is not among them: it is an offer, not a promise (`RouteTree`), the first walk can spend the
## ground the second needed on any map (a lone park is left with one route on 6 of 400 rolls), and the
## probe's `TWO` line measures it.
const DRAWN_PARKS: Array[Vector2i] = [Vector2i(8, 5), Vector2i(7, 4), Vector2i(9, 4), Vector2i(7, 6),
		Vector2i(9, 6)]
const DRAWN_HOME_BLOCK := Vector2i(2, 1)
const DRAWN_ROLL := 1950

## The hand-drawn map of the five parks, painted on streets and nothing else.
func _the_five_parks_map() -> CityMap:
	var map := StreetMap.full(StreetMap.MAIN_ROAD, [], _lattice)
	for block in DRAWN_PARKS:
		map.fill_rect(_lattice.block_rect(block), GameEnums.TileType.PARK)
	return map

## The tree grown on `map` (`_the_five_parks_map()`), the rolled order of the areas decided by `seed_value`.
func _grown_on(map: CityMap, seed_value: int, closed := {}) -> RouteTree:
	var areas: Array[ClosurePlanner.CalmArea] = []
	for block in DRAWN_PARKS:
		var area := ClosurePlanner.CalmArea.new()
		area.block = block
		area.rect = _lattice.block_rect(block)
		areas.append(area)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return RouteTree.grow(map, map.street_network().by_key(DRAWN_HOME), areas, closed,
			ReachabilityGrid.build(map, Mover.ground()), rng)

## The tree of the five parks' map, the rolled order of the areas decided by `seed_value`.
func _grown_on_the_five_parks_map(seed_value: int, closed := {}) -> RouteTree:
	return _grown_on(_the_five_parks_map(), seed_value, closed)

## The hand-drawn map of a long park with a street that ends against its side: the park of two blocks, the
## junction that street ends at, another park south of it, and the three streets that are dead ends (a wall across the
## end named, as the generator leaves one). The blocks either side of the street have an alley across them, so a
## way from the other park crosses the street in that junction's box, the street's only open end.
const LONG_PARK := Rect2i(8, 3, 2, 1)
const LONG_PARKS_JUNCTION := Vector2i(9, 4)
const LONG_PARKS_NEIGHBOR := Vector2i(9, 5)
const LONG_PARKS_DEAD_ENDS := {Vector3i(9, 4, 1): false, Vector3i(8, 5, 0): true, Vector3i(10, 5, 0): false}
## The rolls on which the other park's way stands on the cells of that box that touch the long park **and** a
## probe of the long park meets that way: one on the game's streets and one on those of the player's widths
## (`Lattices.the_players_streets()`), found by growing trees with the check in `RouteTree._end_is_clear()` taken out.
## About one roll in a thousand does, since a walk seldom keeps to the box's far row, so the case names them and
## checks that the way is there: on other streets it fails there and asks for a roll of its own.
const LONG_PARK_ROLLS: Array[int] = [1502, 18]

## **A route does not take over a way that touches its own park again** (inbox #1950 in lilac-koala, the player:
## route calculations stop when they touch a park). A junction where a street ends against the side of a park of two
## blocks holds cells of that park's edge, and a box is out of no probe's graph, so another park's way may stand
## there. A probe of the long park that meets that way further back does not end on it: every route of the long
## park touches it in one cell, its first.
func _test_a_merge_at_a_long_parks_side_does_not_touch_the_park_again(t: TestRunner) -> void:
	var map := DrawnStreetMap.drawn(3, [], [], Vector2i(5, 5), Vector2i(-1, -1), [], Vector2i.ONE,
			[LONG_PARKS_NEIGHBOR], _lattice, [LONG_PARK])
	for block: Vector2i in [Vector2i(8, 4), Vector2i(9, 4)]:
		var rect := _lattice.block_rect(block)
		map.fill_rect(Rect2i(rect.position + Vector2i(0, 4), Vector2i(rect.size.x, 2)), GameEnums.TileType.ALLEY)
	for key: Vector3i in LONG_PARKS_DEAD_ENDS:
		_wall_off(map, key, LONG_PARKS_DEAD_ENDS[key])
	var edge := CalmEdge.of(map, _lattice.blocks_rect(LONG_PARK))
	var grid := ReachabilityGrid.build(map, Mover.ground())
	var others_there := 0
	for roll in LONG_PARK_ROLLS:
		var rng := RandomNumberGenerator.new()
		rng.seed = roll
		var tree := RouteTree.grow(map, ClosurePlanner.home_street(map), ClosurePlanner.calm_areas(map),
				map.blocked_segments(), grid, rng)
		t.check(_branch_for(tree, LONG_PARK.position) != null, "roll %d: the long park has its branch" % roll)
		for branch in tree.branches():
			for route in branch.routes:
				var touching := 0
				for cell: Vector2i in route:
					if not edge.touches(map.route_cells().rect_of(cell).position):
						continue
					touching += 1
					if branch.area == LONG_PARKS_NEIGHBOR:
						t.check(_lattice.junction_at(map.route_cells().rect_of(cell).position) == LONG_PARKS_JUNCTION,
								"roll %d: the other park's way touches the long park in the junction's box alone" % roll)
						others_there += 1
				if branch.area == LONG_PARK.position:
					t.check(touching == 1, "roll %d: a route of the long park touches it in one cell (%d)"
							% [roll, touching])
	t.check(others_there > 0, "the other park's way stands on cells that touch the long park (%d)" % others_there)

## **The rim leaves out the streets a calm zone absorbed**: the streets beside the tree's streets, offered
## as places for a wall, are only streets the city has. The same tree grown with one of the rim's streets
## handed over as absorbed (`closed`, `CityMap.blocked_segments()`) has the same rim without it.
func _test_the_rim_leaves_out_an_absorbed_street(t: TestRunner) -> void:
	var rim := _grown_on_the_five_parks_map(1950).rim()
	t.check(rim.size() > 1, "the tree has a rim to leave a street out of (%d)" % rim.size())
	if rim.size() < 2:
		return
	var absorbed: Vector3i = rim[0]
	var without := _grown_on_the_five_parks_map(1950, {absorbed: true}).rim()
	t.check(not without.has(absorbed), "the absorbed street %s is not in the rim" % [absorbed])
	t.check(without.size() == rim.size() - 1,
			"and every other street of the rim stays (%d of %d)" % [without.size(), rim.size() - 1])

## The hand-drawn map of the spur: two parks, her home, and the power station over the blocks `(7, 3)`
## and `(8, 3)` with its door on the south street of `(7, 3)`, which is the north street of the park
## on `(7, 4)`, so every way from the door to the tree is along an open park's street.
const SPUR_PARKS: Array[Vector2i] = [Vector2i(7, 4), Vector2i(2, 4)]
const SPUR_HOME_BLOCK := Vector2i(5, 5)
const STATION_BLOCKS := Rect2i(7, 3, 2, 1)

## **The spur may walk the one street its door stands on, though it is an open park's**, and no other
## street beside a park, and nothing of a park's ground. On the hand-drawn map of the spur, on the last
## night, every way from the door to the tree starts along the street the door is on, which is the north
## street of the park on `(7, 4)`, and the nearest cell of the tree is down that park's west street: the
## tree reaches the door another way, each park keeps its branch, and no cell of
## the tree is on a park's ground or on a street of a park but the door's own and each route's first cell.
func _test_the_spur_may_walk_the_street_its_door_stands_on(t: TestRunner) -> void:
	var map := DrawnStreetMap.drawn(StreetMap.MAIN_ROAD, [], [], SPUR_HOME_BLOCK, Vector2i(-1, -1),
			[], Vector2i.ONE, SPUR_PARKS, _lattice)
	_stand_the_station(map, STATION_BLOCKS, STATION_BLOCKS.position)
	var tree := RouteTree.for_day(map, Tuning.POWER_STATION_DAY, null)
	for park in SPUR_PARKS:
		t.check(_branch_for(tree, park) != null, "the park %s has its branch" % park)
	t.check(_reaches_the_door(map, tree), "and the tree reaches the power station's door")
	var walked := _what_it_walks(map, tree)
	t.check(walked.park_ground == 0, "no cell of the tree is a park's ground (%d)" % walked.park_ground)
	t.check(walked.park_streets.is_empty(),
			"no cell of the tree is on a park's street but the door's and a route's first (%s)"
			% [walked.park_streets.keys()])

## The hand-drawn map of the last night's fallbacks, after city 602637: the main road is on corridor 3 and
## the power station stands over the blocks `(1, 8)` and `(2, 8)`, the street between them built over, with
## its door on the south street of `(2, 8)`, between junctions `(2, 9)` and `(3, 9)`, the second of them on
## the main road. It lies beside no park.
const FALLBACK_MAIN_ROAD := 3
const FALLBACK_HOME_BLOCK := Vector2i(5, 5)
const FALLBACK_STATION := Rect2i(1, 8, 2, 1)
const FALLBACK_DOOR_BLOCK := Vector2i(2, 8)

## **Where the spur has no way that keeps off the main road and every park's streets, it takes a park's street and
## not the main road** (PLAYTEST-22, the player: "a path should never go alongside the main road ... paths can
## only cross the main road"). West and south of the door are streets of the park on `(1, 9)`; across the main
## road is a street that ends against the side of a park of four blocks, whose own streets are the only ones that leave
## that junction. The tree reaches the door along a park's street, and no cell of it is on the main road between two
## junctions or on a park's ground.
func _test_the_spur_takes_a_parks_street_before_the_main_road(t: TestRunner) -> void:
	var map := DrawnStreetMap.drawn(FALLBACK_MAIN_ROAD, [], [], FALLBACK_HOME_BLOCK, Vector2i(-1, -1), [],
			Vector2i.ONE, [Vector2i(1, 9)], _lattice, [Rect2i(4, 8, 2, 2)])
	_stand_the_station(map, FALLBACK_STATION, FALLBACK_DOOR_BLOCK)
	var tree := RouteTree.for_day(map, Tuning.POWER_STATION_DAY, null)
	t.check(_reaches_the_door(map, tree), "the tree reaches the power station's door")
	var walked := _what_it_walks(map, tree)
	t.check(not walked.park_streets.is_empty(), "along a street beside a park (%s)" % [walked.park_streets.keys()])
	t.check(walked.main_road == 0, "and no cell of it is along the main road (%d)" % walked.main_road)
	t.check(walked.park_ground == 0, "and none is a park's ground (%d)" % walked.park_ground)

## **On its way along a park's streets the spur keeps off the park's ground** (inbox #2390 in jolly-otter, the
## player: "parks are not meant as cut through. A route shouldn't go through it in the first place"). The door's
## only way on is across the main road to the junction in the middle of the four-block park's west side, and the streets
## that leave the park's two west corners are dead ends, so the tree is on the park's far side and over the grass is as
## short as round it. The second park stands south of it or north; on the game's streets a search let onto the ground
## crosses it where the second park is south.
func _test_the_spur_goes_round_a_park_and_not_over_it(t: TestRunner) -> void:
	for other: Vector2i in [Vector2i(8, 9), Vector2i(8, 2)]:
		var map := DrawnStreetMap.drawn(FALLBACK_MAIN_ROAD, [], [], FALLBACK_HOME_BLOCK, Vector2i(-1, -1), [],
				Vector2i.ONE, [other], _lattice, [Rect2i(4, 8, 2, 2)])
		_stand_the_station(map, FALLBACK_STATION, FALLBACK_DOOR_BLOCK)
		_wall_off(map, Vector3i(1, 9, 0), false)
		_wall_off(map, Vector3i(2, 9, 1), true)
		_wall_off(map, Vector3i(3, 8, 0), false)
		_wall_off(map, Vector3i(4, 7, 1), false)
		_wall_off(map, Vector3i(3, 10, 0), false)
		_wall_off(map, Vector3i(4, 10, 1), true)
		var tree := RouteTree.for_day(map, Tuning.POWER_STATION_DAY, null)
		t.check(_reaches_the_door(map, tree), "second park %s: the tree reaches the power station's door" % other)
		var walked := _what_it_walks(map, tree)
		t.check(not walked.park_streets.is_empty(), "second park %s: along the four-block park's streets (%s)"
				% [other, walked.park_streets.keys()])
		t.check(walked.park_ground == 0, "second park %s: and over none of its ground (%d cells)"
				% [other, walked.park_ground])

## **Where not even a park's street is left, the spur takes the main road**, since a door off the tree is worse
## than a way along a bad street. The three streets the door's two junctions open onto beside the main road are dead ends
## (a wall across the near end, as the generator leaves one), and the parks are elsewhere.
func _test_the_spur_takes_the_main_road_where_nothing_else_is_left(t: TestRunner) -> void:
	var map := DrawnStreetMap.drawn(FALLBACK_MAIN_ROAD, [], [], FALLBACK_HOME_BLOCK, Vector2i(-1, -1), [],
			Vector2i.ONE, [Vector2i(8, 2), Vector2i(1, 3)], _lattice)
	_stand_the_station(map, FALLBACK_STATION, FALLBACK_DOOR_BLOCK)
	_wall_off(map, Vector3i(1, 9, 0), false)
	_wall_off(map, Vector3i(2, 9, 1), true)
	_wall_off(map, Vector3i(3, 9, 0), true)
	var tree := RouteTree.for_day(map, Tuning.POWER_STATION_DAY, null)
	t.check(_reaches_the_door(map, tree), "the tree reaches the power station's door")
	var walked := _what_it_walks(map, tree)
	t.check(walked.main_road > 0, "along the main road (%d cells)" % walked.main_road)
	t.check(walked.park_ground == 0, "and no cell of it is a park's ground (%d)" % walked.park_ground)

## Stands the power station over the two blocks of `blocks`, the street between them built over as the
## generator leaves it, with its door on the south street of `door_block`.
func _stand_the_station(map: CityMap, blocks: Rect2i, door_block: Vector2i) -> void:
	var between := map.street_network().beside_block(blocks.position, StreetNetwork.Side.EAST)
	map.mark_street_absent(between.key())
	map.fill_rect(between.tile_rect(), GameEnums.TileType.BUILDING)
	var lot := _lattice.block_rect(door_block)
	var door := Rect2i(lot.position.x + (lot.size.x - CityMap.POWER_STATION_DOOR_TILES) / 2,
			lot.end.y, CityMap.POWER_STATION_DOOR_TILES, 1)
	map.record_power_station(blocks, map.street_network().segment_containing(door.position).key(), door)

## Makes the street `key` names a dead end: out of the lattice, with a wall across its end at its first junction
## (`at_a`) or at its second.
func _wall_off(map: CityMap, key: Vector3i, at_a: bool) -> void:
	map.mark_street_absent(key)
	map.fill_rect(map.street_network().by_key(key).mouth_rect(at_a), GameEnums.TileType.BUILDING)

## Whether a cell of `tree` is one of the tiles in front of the power station's door.
func _reaches_the_door(map: CityMap, tree: RouteTree) -> bool:
	for tile in map.rect_tiles(map.power_station_door_tiles()):
		if tree.carries_a_route(tile):
			return true
	return false

## Which ground a tree stands on that a branch may not walk: how many of its cells are a park's ground, how many
## are on the main road outside a junction's box, and the streets beside a park it walks, the door's own street and
## each route's first cell left out.
class Walked extends RefCounted:
	var park_ground := 0
	var main_road := 0
	var park_streets := {}

func _what_it_walks(map: CityMap, tree: RouteTree) -> Walked:
	var walked := Walked.new()
	var ends := {}
	for branch in tree.branches():
		for route in branch.routes:
			ends[route[0]] = true
	var park_streets := {}
	for area in ClosurePlanner.calm_areas(map):
		for key in CalmEdge.of(map, area.rect).streets():
			if key != map.power_station_door_street().key():
				park_streets[key] = true
	for cell in tree.cells():
		var tile := _walkable_tile_of(map, cell)
		if Tile.is_calm(map.tile_at(tile)):
			walked.park_ground += 1
		if _lattice.junction_at(tile) == Vector2i(-1, -1) \
				and map.street_kind_at(true, tile) == GameEnums.StreetKind.MAIN:
			walked.main_road += 1
		var segment := map.street_network().segment_containing(tile)
		if segment and park_streets.has(segment.key()) and not ends.has(cell):
			walked.park_streets[segment.key()] = true
	return walked

## **A street holding only the end of a route is not on the tree**, at the street grain: it is not
## on the tree, not walked and not marked for the kerb, while the end cell is still carried at the
## cell grain. A street a route runs through is on the tree. The spur to the power station's door
## (day 14) is route ground of its own and is left out of the first half.
func _test_a_street_holding_only_ends_is_not_on_the_tree(t: TestRunner) -> void:
	var only_ends := 0
	for planned in _days:
		var network := planned.tree.network()
		var through := {}
		var ends := {}
		for branch in planned.tree.branches():
			for route in branch.routes:
				for i in route.size():
					var cell: Vector2i = route[i]
					var tile := _walkable_tile_of(planned.map, cell)
					var segment := network.segment_containing(tile)
					if segment == null:
						continue
					if i == 0:
						ends[segment.key()] = tile
					else:
						through[segment.key()] = true
		for key: Vector3i in through:
			t.check(planned.tree.is_on_the_tree(key), "seed %d day %d: a street a route runs through is on the tree"
					% [planned.map.city_seed(), planned.day])
		if planned.day == Tuning.POWER_STATION_DAY:
			continue
		for key: Vector3i in ends:
			if through.has(key):
				continue
			only_ends += 1
			var segment := network.by_key(key)
			var tile: Vector2i = ends[key]
			t.check(not planned.tree.is_on_the_tree(key) and not planned.tree.walks_the_street(segment)
					and not planned.tree.marks_the_kerb_at(tile),
					"seed %d day %d: the street %s holds only the end of a route, so it is off the walk"
					% [planned.map.city_seed(), planned.day, key])
			t.check(planned.tree.carries_a_route(tile),
					"seed %d day %d: the end cell on %s is still route ground"
					% [planned.map.city_seed(), planned.day, key])
	t.check(only_ends > 0, "there were streets holding only an end (%d)" % only_ends)

## The tiles of `cell`, in reading order.
func _tiles_of(map: CityMap, cell: Vector2i) -> Array[Vector2i]:
	return map.rect_tiles(map.route_cells().rect_of(cell))

## A tile of `cell` a person can stand on: a tile of a cell may be built over,
## which the tree reads as no node, so a question about the cell asks a tile that has one.
func _walkable_tile_of(map: CityMap, cell: Vector2i) -> Vector2i:
	for tile in _tiles_of(map, cell):
		if map.is_walkable(tile):
			return tile
	return map.route_cells().rect_of(cell).position

## A route is an ordered chain of grid cells, and it goes from a way into the calm area to the
## doorstep. Checked by walking it: consecutive cells have to be joined by a grid edge, the first
## cell has to be exactly one of the area's own ways in — that is where the walk started — and the
## last has to be a grid-step from the doorstep, since the home's own cells are never part of a
## route (a door is not a route). A route that merely *contains* the right cells would pass a set
## comparison.
func _test_a_route_is_a_walk_from_the_calm_to_the_door(t: TestRunner) -> void:
	var routes := 0
	for planned in _days:
		var home_nodes := _home_nodes(planned)
		for branch in planned.tree.branches():
			var area := _area_of(planned, branch.area)
			t.check(area != null, "seed %d day %d: %s is a calm area on today's map"
					% [planned.map.city_seed(), planned.day, branch.area])
			if not area:
				continue
			var access := _access_nodes(planned, area)
			t.check(not access.is_empty(),
					"seed %d day %d: %s is a calm area with ways in"
					% [planned.map.city_seed(), planned.day, branch.area])
			for route: Array in branch.routes:
				routes += 1
				t.check(not route.is_empty(), "seed %d day %d: %s's route is not empty"
						% [planned.map.city_seed(), planned.day, branch.area])
				if route.is_empty():
					continue
				var first := _node_of_cell(planned, route[0])
				t.check(access.has(first), "seed %d day %d: %s's route starts at a way in"
						% [planned.map.city_seed(), planned.day, branch.area])
				var seen := {}
				for i in route.size():
					var cell: Vector2i = route[i]
					t.check(not seen.has(cell),
							"seed %d day %d: %s's route never visits a cell twice"
							% [planned.map.city_seed(), planned.day, branch.area])
					seen[cell] = true
					if i > 0:
						t.check(_grid_adjacent(planned, route[i - 1], cell),
								"seed %d day %d: %s's route runs cell to adjacent cell (%s -> %s)"
								% [planned.map.city_seed(), planned.day, branch.area,
								route[i - 1], cell])
				var last := _node_of_cell(planned, route[route.size() - 1])
				t.check(_adjacent_to_any(planned, last, home_nodes),
						"seed %d day %d: %s's route ends a grid-step from the doorstep"
						% [planned.map.city_seed(), planned.day, branch.area])
	t.check(routes > SEEDS * DAYS.size() * 4,
			"the days planned enough routes to be worth checking (%d)" % routes)

## A day shuts streets and the tree must stay off every one of them, or a corridor down one is
## guidance to walk into a barrier.
##
## **Not off every *absent* street any more.** The streets the tree walks (`streets_on_the_walk()`,
## the day's walk as `RouteSource` asks it) are every segment a cell of the tree resolves to,
## including one a calm zone painted over — and the tree can legitimately cut across exactly that
## ground now, since it is walkable park rather than a barrier. `planned.blocked`
## conflates absent and closed-today; only the closed half is still a real exclusion.
func _test_the_tree_only_uses_streets_that_are_there(t: TestRunner) -> void:
	for planned in _days:
		for segment in planned.tree.streets_on_the_walk():
			var key := segment.key()
			if not planned.map.has_street(key):
				continue
			t.check(not planned.blocked.has(key),
					"seed %d day %d: the tree stays off shut streets (%s)"
					% [planned.map.city_seed(), planned.day, key])
			t.check(key != planned.home.key(),
					"seed %d day %d: and off the doorstep itself, which is not a route"
					% [planned.map.city_seed(), planned.day])

## *(2026-09-03, playtest 22: "a path should never go alongside the main road — main road by
## itself can be considered a blocker — paths can only cross the main road"; 2026-09-14, the
## player: "why not just remove the street tiles and main street blocks from the graph entirely?")*
##
## The spine is out of the graph the growth walks, everywhere but at a junction — so the claim is
## no longer *no two consecutive cells step along it* but the stronger and simpler *no route cell
## stands on it at all unless it is inside a junction box*, which is where crossing is legal and
## where a zebra or a signalled line stands.
##
## **Restated independently of `RouteTree`'s own filter rather than calling it**, for the reason
## `_home_nodes` above is restated rather than exposed: a check that shares the rule's own code
## cannot catch the rule being wrong. Which corridor is the main road and which tiles are a
## junction box are asked of `CityMap.street_kind_at` and `StreetLattice.junction_at` directly, and every
## tile of a route's cell is asked rather than its origin alone, so a cell half on the spine could
## not slip through.
func _test_no_route_runs_along_the_main_road(t: TestRunner) -> void:
	for planned in _days:
		if planned.map.main_road_corridor() < 0:
			continue
		for branch in planned.tree.branches():
			for route: Array in branch.routes:
				for cell: Vector2i in route:
					for tile in _tiles_of(planned.map, cell):
						if planned.map.street_kind_at(true, tile) != GameEnums.StreetKind.MAIN:
							continue
						t.check(_lattice.junction_at(tile) != Vector2i(-1, -1),
								("seed %d day %d: %s's route stands on the main road only where " +
								"it crosses at a junction (%s)")
								% [planned.map.city_seed(), planned.day, branch.area, tile])

## **No route goes through an alley, on any day.** *(inbox #2668 in fluffy-panda, the player: "if you exit an
## alley there is no obvious next direction to go"; "let's take the alleys out of the route planning".)*
## On every day of the run, the tutorial's own with its route, no cell of the tree (a branch, the trunk,
## the spur) holds a tile of a through-alley, asked of `CityMap.alley_lots()` and the tile's type tile by
## tile. An alley whose street the tree walks is still reached (`RouteTree.reaches_the_alley()`), so it
## is the planning that leaves them out and not the city. A courtyard's archway is paved as an alley and
## is none.
##
## **It cannot pass vacuously**: the generator's witness, grown on the same city by the same code, does
## go through one, which is counted over the days' cities by `_witnesses_in_an_alley`.
func _test_no_route_goes_through_an_alley(t: TestRunner, map: CityMap) -> void:
	var alleys := {}
	for rect in map.alley_lots():
		for tile in map.rect_tiles(rect):
			if map.tile_at(tile) == GameEnums.TileType.ALLEY:
				alleys[tile] = true
	var walks := TutorialWalks.on(map)
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		var state := CityState.new()
		state.begin_day(map.plans_by_block(), day)
		map.repaint(state)
		var tree := RouteTree.for_day(map, day, walks.route_for(DaySpec.for_day(day).tutorial_walk()))
		var held := _tiles_held_in(tree, map, alleys)
		t.check(held.is_empty(), "seed %d day %d: no route goes through an alley (%s)"
				% [map.city_seed(), day, held.slice(0, 3)])
		var reached := map.alley_lots().filter(func(rect: Rect2i) -> bool:
			return alleys.has(rect.position) and tree.reaches_the_alley(map, rect))
		t.check(not reached.is_empty(), "seed %d day %d: an alley beside a route is still reached"
				% [map.city_seed(), day])
	if not _tiles_held_in(RouteTree.for_the_run(map), map, alleys).is_empty():
		_witnesses_in_an_alley += 1

## The tiles of `wanted` the cells of `tree` hold.
func _tiles_held_in(tree: RouteTree, map: CityMap, wanted: Dictionary) -> Array[Vector2i]:
	var held: Array[Vector2i] = []
	for cell: Vector2i in tree.cells():
		for tile in _tiles_of(map, cell):
			if wanted.has(tile):
				held.append(tile)
	return held

## **A route crosses a carriageway only at a junction.** *(2026-09-13, PLAYTEST-69: "the routing
## should only cross the street at intersections. in block crossings are possible in game but
## shouldn't be counted on by the routing algorithm"; 2026-09-14, the player: "why not just remove
## the street tiles and main street blocks from the graph entirely?")*
##
## **What is asserted is the ground, not the crossing**, which is how the rule is stated: a cell on
## a carriageway between two junctions is out of the graph the growth walks, so a route that never
## stands on one cannot cross mid-block whatever order its cells are in. Asking about the ground
## also catches the thing a crossing check would miss — a route running *along* a carriageway,
## which is worse than one crossing it.
##
## The carriageway is read off the tile's own type as well as its offset, because a four-block calm
## zone paints grass over the street between its blocks and those tiles sit at a road offset while
## being somewhere she walks; a precinct has no carriageway at all. Both are ground the corridor is
## meant to be able to take.
##
## **It cannot pass vacuously**: a sample whose routes never went near a street would satisfy it
## having checked nothing, so the tiles actually examined are counted and asserted.
func _test_a_route_crosses_a_carriageway_only_at_a_junction(t: TestRunner) -> void:
	var street_tiles := 0
	var on_a_carriageway := 0
	var first := ""
	for planned in _days:
		for branch in planned.tree.branches():
			for route: Array in branch.routes:
				for cell: Vector2i in route:
					for tile in _tiles_of(planned.map, cell):
						var segment := planned.map.street_network().segment_containing(tile)
						if not segment:
							continue   # a junction box, or ground off the lattice
						street_tiles += 1
						var street := _lattice.streets(not segment.horizontal)
						if not street.is_road(street.offset_at(tile.y if segment.horizontal else tile.x)):
							continue
						var type := planned.map.tile_at(tile)
						if type != GameEnums.TileType.ROAD \
								and type != GameEnums.TileType.CROSSING:
							continue   # a calm zone's absorbed street, which is grass
						on_a_carriageway += 1
						if first == "":
							first = "seed %d day %d, %s, tile %s on street %s" \
									% [planned.map.city_seed(), planned.day, branch.area, tile,
									segment.key()]
	t.check(street_tiles > 500,
			"the days sampled run their routes down streets at all (%d tiles)" % street_tiles)
	t.check(on_a_carriageway == 0,
			"and no route cell stands on a carriageway between two junctions (%d does%s)"
			% [on_a_carriageway, "" if first == "" else ": " + first])

## **Same colours may not merge.** The two probes from one area can never become one path, so
## where a second route exists at all the area is reached two genuinely distinct ways. This is
## the property the whole colour mechanism exists to maintain.
func _test_the_two_routes_of_one_area_share_no_cell(t: TestRunner) -> void:
	var pairs := 0
	for planned in _days:
		for branch in planned.tree.branches():
			if branch.routes.size() < 2:
				continue
			pairs += 1
			var first := {}
			for cell: Vector2i in branch.routes[0]:
				first[cell] = true
			for cell: Vector2i in branch.routes[1]:
				t.check(not first.has(cell),
						"seed %d day %d: %s's two routes share no cell (%s)"
						% [planned.map.city_seed(), planned.day, branch.area, cell])
	t.check(pairs > 0, "some area was offered a choice (%d)" % pairs)

## **`branches_on` is the telemetry's question.** *(Playtest 17.)* The telemetry has to be able
## to say she left one route and joined another — *"technically it's leaving a path and entering a
## new path"* — which a tile that only knows whether it is "on" cannot: two tiles each carrying one
## branch look identical whether it is the same branch or not. So the answer is a set of real
## branch indices, or "she switched" would be reported off a number nobody could check.
func _test_a_tile_says_which_branches_it_carries(t: TestRunner) -> void:
	var named := 0
	for planned in _days:
		for cell in planned.tree.cells():
			var tile := _walkable_tile_of_cell(planned, cell)
			var branches := planned.tree.branches_on(tile)
			t.check(not branches.is_empty(),
					"seed %d day %d: a cell on the tree names at least one branch (%s)"
					% [planned.map.city_seed(), planned.day, cell])
			for colour in branches:
				t.check(colour >= 0 and colour < planned.tree.branches().size(),
						"seed %d day %d: %s carries a branch that exists (%d of %d)"
						% [planned.map.city_seed(), planned.day, tile, colour,
						planned.tree.branches().size()])
			named += 1
		t.check(planned.tree.branches_on(planned.home.tile_rect().position).is_empty(),
				"seed %d day %d: the doorstep street carries no branch"
				% [planned.map.city_seed(), planned.day])
	t.check(named > 0, "there were cells to ask (%d)" % named)

## **Different colours merge, and that is the point.** A tree whose branches share nothing is a
## star: no bundles, no chokepoints, and a fan-out as wide as the number of destinations. Every
## other test here passes on a star, which is why this one asks for the merge itself. On the
## hand-drawn map of five parks, far from the doorstep, under the one roll: the branches of two areas
## carry a cell together, and the tree's cells are fewer than three fifths of what its routes add up
## to. A probe that only ends at the doorstep walks its own way there, so a star's cells are nearly
## as many as its routes'. **The bound of three fifths is read off `DRAWN_ROLL`**: over rolls 0 up to
## 400 the real tree's ratio runs from about 0.28 to 0.62, so one roll in a few hundred breaks it and the
## bound has no margin the rules give; a failure after a change to the growth is investigated (is the tree
## sharing less, or did the draws move?) and the bound is not loosened to pass.
func _test_different_areas_share_ground(t: TestRunner) -> void:
	var map := _the_five_parks_map()
	var tree := _grown_on(map, DRAWN_ROLL)
	var shared := 0
	for cell in tree.cells():
		if tree.branches_on(map.route_cells().rect_of(cell).position).size() >= 2:
			shared += 1
	var route_cells := 0
	for branch in tree.branches():
		for route: Array in branch.routes:
			route_cells += route.size()
	t.check(shared > 0, "some stretch is carried by two areas (%d cells)" % shared)
	t.check(tree.cells().size() * 5 < route_cells * 3,
			"the tree is fewer cells than its routes add up to (%d cells, %d on the routes)"
			% [tree.cells().size(), route_cells])

## Everything the day can still reach gets a corridor, because the guidance is the **set** of
## offers and the player chooses. An area with no way in today legitimately has no branch —
## which is one a closure has sealed, or one whose ways in a calm zone absorbed, or one right
## next door to the home.
func _test_every_reachable_calm_area_is_on_the_tree(t: TestRunner) -> void:
	for planned in _days:
		_check_every_reachable_area_is_on_the_tree(t, planned)

func _check_every_reachable_area_is_on_the_tree(t: TestRunner, planned: Day) -> void:
	var home_nodes := _home_nodes(planned)
	for area in planned.areas:
		if planned.map.street_network().route_count(planned.home, area.access, planned.blocked, 1) < 1:
			continue
		var branch := _branch_for(planned.tree, area.block)
		# A calm area next door to the home is arrived at without walking anywhere, so it has
		# no corridor and is not a branch. See `RouteTree._is_no_route`.
		if not branch:
			var access := _access_nodes(planned, area)
			var next_to_home := false
			for node: int in access:
				if home_nodes.has(node):
					next_to_home = true
					break
			if next_to_home:
				continue
		t.check(branch != null,
				"seed %d day %d: calm area %s is reachable, so it is on the tree"
				% [planned.map.city_seed(), planned.day, area.block])

# ------------------------------------------------------------------- the gaps ---

## **A gap is the one street between two strands of corridor that run alongside each other.**
## *(M55, playtest 17 finding 2.)* The definition is re-derived here from `StreetNetwork` and
## `is_on_the_tree` rather than from the grid `gaps()` walks, so the two have to agree by meaning
## and not merely by sharing an implementation. Unaffected by the move to cells: a gap is still a
## whole street, found and checked at the segment level.
##
## Three clauses, and each is a way the answer could be quietly useless. It is **off the tree** —
## a placement on it would otherwise be a wall across the route. It is a **real street today**, or
## it is somewhere a calm zone absorbed and nothing can stand there. And a street of the tree
## **crosses each of its two ends**, which is the whole of *"only directly adjacent paths (with a
## single street connecting both) counts"* — at right angles, because a tree street running
## straight on through the junction is one strand carrying on rather than two lying alongside.
func _test_a_gap_joins_two_parallel_strands(t: TestRunner) -> void:
	var total := 0
	for planned in _days:
		for key in planned.tree.gaps():
			total += 1
			var segment := planned.map.street_network().by_key(key)
			t.check(segment != null and not planned.tree.is_on_the_tree(key),
					"seed %d day %d: the gap %s is a street off the tree"
					% [planned.map.city_seed(), planned.day, key])
			t.check(not planned.map.blocked_segments().has(key),
					"seed %d day %d: and one the city still has (%s)"
					% [planned.map.city_seed(), planned.day, key])
			if not segment:
				continue
			for junction: Vector2i in [segment.a, segment.b]:
				t.check(_crossed_by_the_tree(planned, junction, key.z),
						"seed %d day %d: and a strand of corridor runs across %s of it"
						% [planned.map.city_seed(), planned.day, junction])
	t.check(total > 50, "the days sampled have gaps in them at all (%d)" % total)

## **A gap is a street of the rim**: a street beside the tree's own is where a wall is offered, and
## a gap is one of them. (How much of the rim the gaps are is a measurement, the probe's.)
func _test_a_gap_is_on_the_rim(t: TestRunner) -> void:
	for planned in _days:
		var rim := {}
		for key in planned.tree.rim():
			rim[key] = true
		for key in planned.tree.gaps():
			t.check(rim.has(key), "seed %d day %d: the gap %s is on the rim"
					% [planned.map.city_seed(), planned.day, key])

## Whether a street of the tree meets this junction at right angles to a street running `along`.
func _crossed_by_the_tree(planned: Day, junction: Vector2i, along: int) -> bool:
	for segment in planned.map.street_network().at_junction(junction):
		var key := segment.key()
		if key.z != along and planned.tree.is_on_the_tree(key):
			return true
	return false

# ------------------------------------------------------------- the same day ---

## A run is learnable or it is nothing, and the tree is now part of what a day *is*: the
## scheduler places against it and `TelemetryMap` draws it, so if the two grew different trees
## the picture would be of a plan nobody used.
func _test_the_same_day_grows_the_same_tree(t: TestRunner) -> void:
	for planned in _days:
		var again := planned.again
		t.check(again.branches().size() == planned.tree.branches().size(),
				"seed %d day %d: the same day grows the same number of branches"
				% [planned.map.city_seed(), planned.day])
		for i in mini(again.branches().size(), planned.tree.branches().size()):
			t.check(again.branches()[i].area == planned.tree.branches()[i].area
					and _cells(again.branches()[i]) == _cells(planned.tree.branches()[i]),
					"seed %d day %d: and the same cells for %s"
					% [planned.map.city_seed(), planned.day, planned.tree.branches()[i].area])

## *"A route to a calm area is not stable across days, and that is the mechanism rather than a
## side effect."* The hard blockers are what she learns; the day is what she reads. On the
## hand-drawn map of five parks and her home, the fourteen days each grow a tree of their own.
func _test_a_different_day_is_a_different_way(t: TestRunner) -> void:
	var map := DrawnStreetMap.drawn(StreetMap.MAIN_ROAD, [], [], DRAWN_HOME_BLOCK, Vector2i(-1, -1),
			[], Vector2i.ONE, DRAWN_PARKS, _lattice)
	var trees := {}
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		var cells := RouteTree.for_day(map, day, null).cells()
		cells.sort()
		trees[cells] = true
	t.check(trees.size() == Tuning.RUN_LENGTH_DAYS, "each of the %d days grows its own tree (%d different)"
			% [Tuning.RUN_LENGTH_DAYS, trees.size()])

# ------------------------------------------------------------------ helpers ---

## The branch that reaches the calm area anchored at `area`, or null.
func _branch_for(tree: RouteTree, area: Vector2i) -> RouteTree.Branch:
	for branch in tree.branches():
		if branch.area == area:
			return branch
	return null

## A day, planned the way the game plans it: the city becomes today's city first, because which
## blocks are calm is what the tree is grown from.
func _plan(map: CityMap, day: int) -> Day:
	var planned := Day.new()
	planned.map = map
	planned.day = day
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	map.repaint(state)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("closures:%d:%d" % [map.city_seed(), day])
	# The tree first and the closures against it, which is the order `City.start_day` uses since M50
	# step 2 and the reason `planned.blocked` below can still include the closures: a wall is placed
	# off the corridor, so a corridor grown before the barriers went up is still walkable after.
	planned.tree = RouteTree.for_day(map, day, null)
	planned.again = RouteTree.for_day(map, day, null)
	planned.closures = ClosurePlanner.plan_day(Shipped.rows(), map,
			DaySpec.for_day(day), rng, planned.tree)
	var closed := {}
	for closure in planned.closures:
		closed[closure.street_key()] = true
	planned.blocked = map.blocked_segments(closed)
	planned.home = ClosurePlanner.home_street(map)
	planned.areas = ClosurePlanner.calm_areas(map)
	for area in planned.areas:
		planned.edges[area.block] = CalmEdge.of(map, area.rect)
	for area in planned.areas:
		if area.block in map.shut_calm():
			continue
		for tile in map.rect_tiles(area.rect):
			if Tile.is_calm(map.tile_at(tile)):
				planned.spared[tile] = true
		var edge: CalmEdge = planned.edges[area.block]
		for key in edge.streets():
			var segment := map.street_network().by_key(key)
			if segment:
				for tile in map.rect_tiles(segment.tile_rect()):
					planned.spared[tile] = true
	return planned

const _NEIGHBOUR_OFFSETS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]

## Every grid node bordering the home street's own tiles — restated independently of
## `RouteTree.grow`, which computes the same thing, rather than exposed from it.
func _home_nodes(planned: Day) -> Dictionary:
	var found := {}
	for tile in planned.map.rect_tiles(planned.home.tile_rect()):
		var node := planned.tree.reachability_grid().node_at(tile)
		if node >= 0:
			found[node] = true
	return found

## Every grid node bordering `area`'s own calm ground from outside it — restated independently of
## `RouteTree._access_nodes` for the same reason.
##
## **Reads `planned.tree.reachability_grid()` and nothing off `planned.map` itself.** `_plan()` shares one `map`
## across every day of a seed and repaints it for each in turn, so by the time the tests run it
## holds whichever day was planned last — `Tile.is_calm(planned.map.tile_at(tile))` would ask
## today's question of a map painted for a different day. `area` already being in `planned.areas`
## is the day-correct fact that every tile of `area.rect` was calm the day it was planned; the
## frozen grid built at that same moment is what answers "walkable" without asking the map again.
func _access_nodes(planned: Day, area: ClosurePlanner.CalmArea) -> Dictionary:
	var found := {}
	for tile in planned.map.rect_tiles(area.rect):
		for offset in _NEIGHBOUR_OFFSETS:
			var neighbour := tile + offset
			if area.rect.has_point(neighbour):
				continue
			var node := planned.tree.reachability_grid().node_at(neighbour)
			if node >= 0:
				found[node] = true
	return found

func _area_of(planned: Day, block: Vector2i) -> ClosurePlanner.CalmArea:
	for area in planned.areas:
		if area.block == block:
			return area
	return null

## A walkable tile of `cell`, whichever one it is. **Never assume the origin (north-west) tile is
## the walkable one** — a one-tile building sliver can sit in any corner, and a cell whose sliver
## happens to be its own north-west tile would otherwise look unwalkable from every check here.
func _walkable_tile_of_cell(planned: Day, cell: Vector2i) -> Vector2i:
	var tiles := _tiles_of(planned.map, cell)
	for tile in tiles:
		if planned.tree.reachability_grid().node_at(tile) >= 0:
			return tile
	return tiles[0]

func _node_of_cell(planned: Day, cell: Vector2i) -> int:
	return planned.tree.reachability_grid().node_at(_walkable_tile_of_cell(planned, cell))

func _grid_adjacent(planned: Day, a: Vector2i, b: Vector2i) -> bool:
	var target := _node_of_cell(planned, b)
	for edge: Array in planned.tree.reachability_grid().neighbours(_node_of_cell(planned, a)):
		if (edge[0] as int) == target:
			return true
	return false

func _adjacent_to_any(planned: Day, node: int, targets: Dictionary) -> bool:
	for edge: Array in planned.tree.reachability_grid().neighbours(node):
		if targets.has(edge[0]):
			return true
	return false

func _cells(branch: RouteTree.Branch) -> Array:
	var found: Array = []
	for route: Array in branch.routes:
		found.append_array(route)
	return found

# --------------------------------------------------------------- the way ahead ---

## How far down a route the way ahead is asked in the first test, a few blocks.
const AHEAD_LIMIT := 1500.0

## The longest route of any branch of `tree`.
func _longest_route_in(tree: RouteTree) -> Array:
	var best: Array = []
	for branch in tree.branches():
		for route: Array in branch.routes:
			if route.size() > best.size():
				best = route
	return best

## The way along `route` from `index` the cells ahead are asked for, as a heading: toward the cell a
## block away on the side `step` names (-1 toward the calm area, +1 toward the doorstep), which is
## what the tree itself reads a direction of travel against.
func _heading_toward(tree: RouteTree, route: Array, index: int, step: int) -> Vector2:
	var here := tree.cell_centre(route[index])
	var toward := tree.cell_centre(route[index + step * 8]) - here
	return toward.normalized()

## Every cell of every route that holds `cell`, as a set.
func _cells_of_routes_through(tree: RouteTree, cell: Vector2i) -> Dictionary:
	var found := {}
	for branch in tree.branches():
		for route: Array in branch.routes:
			if route.has(cell):
				for on_it: Vector2i in route:
					found[on_it] = true
	return found

## **Standing on a route and heading toward the calm, what is ahead is that route's own cells toward
## the calm, in the order she walks them**: every cell answered is on a route through the cell she
## stands on, the distance to each grows along the route and none passes the limit; heading home
## answers the cells on the doorstep's side instead. On the longest route of the hand-drawn map of
## five parks, from the middle of it.
func _test_the_cells_ahead_follow_a_route_the_way_she_heads(t: TestRunner) -> void:
	var tree := _grown_on_the_five_parks_map(DRAWN_ROLL)
	var route := _longest_route_in(tree)
	t.check(route.size() >= 24, "there is a route long enough to stand on (%d cells)" % route.size())
	if route.size() < 24:
		return
	var index := route.size() / 2
	var at := tree.cell_centre(route[index])
	var through := _cells_of_routes_through(tree, route[index])
	var ahead := tree.cells_ahead(at, _heading_toward(tree, route, index, -1), AHEAD_LIMIT)
	t.check(ahead.has(route[index - 1]), "heading toward the calm, the next cell of her route is ahead")
	var nearest := float(ahead.get(route[index - 1], INF))
	var no_nearer := true
	var held := 0
	for k in range(1, index + 1):
		var cell: Vector2i = route[index - k]
		if not ahead.has(cell):
			break
		held += 1
		no_nearer = no_nearer and float(ahead[cell]) >= nearest
	t.check(no_nearer and held >= 3 and float(ahead[route[index - held]]) > nearest,
			"the next cell is the nearest and the cells beyond it are further, over at least three (%d)"
			% held)
	var on_a_route := true
	var within := true
	for cell: Vector2i in ahead:
		on_a_route = on_a_route and through.has(cell)
		within = within and float(ahead[cell]) <= AHEAD_LIMIT
	t.check(on_a_route, "every cell answered is on a route through her cell")
	t.check(within, "and none is further than the limit")
	var home := tree.cells_ahead(at, _heading_toward(tree, route, index, 1), AHEAD_LIMIT)
	t.check(home.has(route[index + 1]), "heading home, the next cell on the doorstep's side is ahead")
	t.check(home.keys() != ahead.keys(), "and the two ways answer different cells")

## **Where several routes cross the cell she stands on, each of them is ahead**: the way that agrees
## with her heading is taken on every route through the cell, so a branch she could take there is not
## left out of what she is walking toward. On the hand-drawn map of five parks, at the first cells
## two routes share.
func _test_at_a_shared_cell_every_route_through_it_is_ahead(t: TestRunner) -> void:
	var tree := _grown_on_the_five_parks_map(DRAWN_ROLL)
	var seen := {}
	for branch in tree.branches():
		for route: Array in branch.routes:
			for cell: Vector2i in route:
				seen[cell] = int(seen.get(cell, 0)) + 1
	var checked := 0
	for cell: Vector2i in seen:
		if int(seen[cell]) < 2 or checked >= 6:
			continue
		checked += 1
		var ahead := tree.cells_ahead(tree.cell_centre(cell), Vector2.RIGHT, INF)
		for branch in tree.branches():
			for route: Array in branch.routes:
				var index := route.find(cell)
				if index < 0 or route.size() < 2:
					continue
				var next_to_it := false
				for step: int in [-1, 1]:
					var neighbour := index + step
					if neighbour >= 0 and neighbour < route.size() and ahead.has(route[neighbour]):
						next_to_it = true
				t.check(next_to_it, "a route through the shared cell %s has a cell ahead of her" % cell)
	t.check(checked > 0, "the tree has a cell two routes share (%d)" % checked)

## **Off the tree there is nothing ahead, and a place counts as ahead**, so a placement is left where
## it is for a corner she cuts across a park or an alley rather than moved for it. On the hand-drawn
## map of five parks, on the first tile off the tree that a person can stand on.
func _test_off_the_tree_nothing_is_ahead_and_a_place_counts_as_ahead(t: TestRunner) -> void:
	var map := _the_five_parks_map()
	var tree := _grown_on(map, DRAWN_ROLL)
	var off := Vector2.INF
	for x in range(0, map.size_in_tiles().x, 5):
		for y in range(0, map.size_in_tiles().y, 5):
			if tree.branches_on(Vector2i(x, y)).is_empty() \
					and tree.reachability_grid().node_at(Vector2i(x, y)) >= 0:
				off = map.tile_to_world(Vector2i(x, y))
				break
		if off != Vector2.INF:
			break
	t.check(off != Vector2.INF, "there is ground off the tree to stand on")
	var route := _longest_route_in(tree)
	var somewhere := tree.cell_centre(route[route.size() / 2])
	t.check(tree.cells_ahead(off, Vector2.RIGHT, INF).is_empty(), "off the tree nothing is ahead")
	t.check(tree.is_ahead(off, Vector2.RIGHT, somewhere), "and a place counts as ahead of her there")

## **A corner turns the way round only where the route doubles back**: a route turns every block or
## two, and her heading leaves the line of the route by a good way at each turning, yet the cells
## ahead are the same set whichever way within 30 degrees of hers she heads, and a place a block down
## the route stays ahead, wherever she is more than 60 degrees nearer one way of every route through
## the cell than the other (`_is_decisive()`). **Not further than that, and no rule of the tree could
## be**: where a route doubles back inside the block each way it is read over, its two ways are
## fewer than 60 degrees apart, a heading 30 degrees off one way is as near the other, and "the way
## she is going" there is the tree's pick of the nearer. On the longest route of the hand-drawn map of
## five parks, which runs straight through most of it. Whether it doubles back anywhere is the roll's
## (82 of 300 rolls draw a longest route that does not), so the cells that do are skipped and not asked for.
func _test_a_heading_turns_the_way_round_only_where_a_route_doubles_back(t: TestRunner) -> void:
	var tree := _grown_on_the_five_parks_map(DRAWN_ROLL)
	var route := _longest_route_in(tree)
	var asked := 0
	var doubling_back := 0
	for index in range(8, route.size() - 10, 4):
		var at := tree.cell_centre(route[index])
		var square := _heading_toward(tree, route, index, 1)
		if not _is_decisive(tree, square, route[index]):
			doubling_back += 1
			continue
		asked += 1
		var ahead := tree.cells_ahead(at, square, INF)
		var place := tree.cell_centre(route[index + 10])
		for turn: float in [-30.0, -15.0, 15.0, 30.0]:
			var heading := square.rotated(deg_to_rad(turn))
			var label := "cell %d, %.0f degrees off square" % [index, turn]
			var turned := tree.cells_ahead(at, heading, INF)
			t.check(turned.size() == ahead.size() and turned.has(route[index + 10]),
					"%s: the same cells are ahead (%d of %d)" % [label, turned.size(), ahead.size()])
			t.check(tree.is_ahead(at, heading, place),
					"%s: and a place a block down the route is still ahead" % label)
	t.check(asked > 0, "there were cells to turn a corner on (%d)" % asked)
	t.check(asked > doubling_back * 4,
			"most cells of a route are not where it doubles back (%d against %d)" % [asked, doubling_back])

## Whether her heading `heading`, standing on `cell`, is more than 60 degrees nearer one way of every
## route through it than the other, so that a turn of 30 degrees either side cannot change which way
## it is: her heading's angle to each way moves by at most the turn, so two ways further apart than
## twice the turn, in how near they are, keep their order. A route with one way (it begins or ends
## at the cell) has nothing to be nearer.
func _is_decisive(tree: RouteTree, heading: Vector2, cell: Vector2i) -> bool:
	for branch in tree.branches():
		for route: Array in branch.routes:
			var index := route.find(cell)
			if index < 0:
				continue
			var ways: Array[float] = []
			for step: int in [-1, 1]:
				var toward := tree.cell_centre(route[clampi(index + step * 8, 0, route.size() - 1)]) \
						- tree.cell_centre(cell)
				if toward.length_squared() >= 1.0:
					ways.append(rad_to_deg(absf(heading.angle_to(toward))))
			if ways.size() == 2 and absf(ways[0] - ways[1]) <= 61.0:
				return false
	return true
