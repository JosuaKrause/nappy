extends RefCounted
## `SealPlanner`: every street off the day's tree carries a seal (a share of them from the gatehouse
## day), the tree, the doorstep and the main road never do, and sealing never breaks the day's own
## winnability.
##
## `docs/DECISIONS.md`, "Place a seal off the tree, on every segment" is the design;
## `src/routes/seal_planner.gd` is the implementation. The winnability check here is a hard
## assertion rather than a measurement on purpose — `SealPlanner`'s own class doc explains why: a
## seal never stands on tree ground or the doorstep, so nothing it does can cut the one route the
## day already guarantees, and a failure here would mean that construction itself is broken rather
## than an unlucky placement to repair.
##
## **The winnability check is stated over the main road, not merely over reachability.** *(Playtest
## 22, finding 5: "she could reach one, along the spine... reachable is not survivable.")* A plain
## flood fill from the doorstep passed on the run that found this bug, along a route that used the
## main road — physically connected is not the same claim as winnable, and the old assertion had no
## way to tell the two apart. `_test_a_day_is_reachable_without_the_main_road` is the restatement;
## see its own doc for exactly what it proves and what it does not.
##
## **One private method is called directly, `SealPlanner._thin_soft_pairs()`**, the pass that drops a body
## from a few soft pairs. Its only public caller, `plan_day()`, plans a whole day on a tree; the one
## case that calls it asks about the draw alone, with hand-made pairs and a seeded generator, so no day
## has to be planned for it.
##
## **Why it builds generated cities and combines modules.** Its subject is a guarantee about the
## day's composition, which no one module holds alone: a seal stands off the tree `RouteTree` grew,
## beside the closures `ClosurePlanner` chose, and the day-1 cases add the route
## `TutorialRoute.on()` read off the laid ground, which decides where the tree grows and which side streets get
## a seal. Whether nothing leaves that route past its first block is a question about all four
## together on the ground a real city has (absent streets, their leftover pavement, alleys, street
## trees), the cases where it has been found to fail, so the cases plan the day as the dawn does
## (`_plan_tutorial_day()`) on cities the generator made, over the city suites' seeds. The pedestrian
## streets' cases ask what a seal leaves open across a precinct the way the crowd and she meet it,
## the footprint the crowd steers round (`EventSpawner.footprint_of()`) and the solid pieces that
## hold her off (`WalkGround`), on a drawn city (`DrawnStreetMap`) with two precincts, as the street
## beside a fallen tree's pit and the end cell of a route are drawn, so no seed is searched for.

const Reach := preload("res://tests/seal_reach_rig.gd")
const SEEDS := 6
## The drawn city of the case where a street's one tree pit stands beside its junction with the main
## road: the main road on corridor `ONE_PIT_MAIN_ROAD`, and on the street `ONE_PIT_STREET` that leaves its
## east side, one street tree, on the second tile of the street from the junction box, whose fallen
## tree's disc covers the carriageway, on its sidewalk's curb tile (`_one_pit_tile()`). The day is one the
## game's seal plan fells trees on.
const ONE_PIT_MAIN_ROAD := 8
const ONE_PIT_STREET := Vector3i(8, 1, 0)
const ONE_PIT_DAY := 11
## A second pit on that street, into it from its first tile: with both, no place on it has room for a burst water main, and the
## fallen tree of either reaches the main road, so day 1 has no other picture that shuts the street whole.
const SECOND_PIT := Vector2i(2, 4)
const BASE_SEED := 71717
## The day the power station's street is sealed on, which offers every vehicle a seal stands, and by how many draws.
const DOOR_DAY := 5
const DOOR_DRAWS := 60
## How many draws of day 2's seals ask the drawn walk's mouths.
const MOUTH_DRAWS := 12
## A day whose one other picture that shuts a street without a tree is the crash.
const CRASH_DAY := 2
## No tile: what `_first_leak()` answers when the flood stays on the allowed ground.
const NO_TILE := Vector2i(-1, -1)

var _maps: Array[CityMap] = []

## The run's mast sites on each city as it was built, worked out once and kept for the run as
## the game does (`EventWorld.work_out_mast_sites()`), by the city's seed.
var _mast_sites := {}

func _masts_of(map: CityMap) -> Array[MastSites.Site]:
	var sites: Array[MastSites.Site] = _mast_sites[map.city_seed()]
	return sites

func run(t: TestRunner) -> void:
	for i in SEEDS:
		_maps.append(CityGenerator.generate(BASE_SEED + i * 91, Lattices.game()))
		_mast_sites[_maps[i].city_seed()] = MastSites.compute(Shipped.rows(),
				_maps[i])
	_test_off_tree_streets_are_sealed(t)
	_test_the_tree_and_the_doorstep_are_never_sealed(t)
	_test_the_main_road_is_never_sealed(t)
	_test_no_seal_body_reaches_the_main_road_carriageway(t)
	_test_the_tree_itself_is_untouched(t)
	_test_the_doorstep_reaches_the_corridor(t)
	_test_a_day_is_reachable_without_the_main_road(t)
	_test_alley_mouths_sealed_only_when_disconnected_from_the_tree(t)
	_test_candidate_shapes(t)
	_test_day_one_has_a_working_soft_pair(t)
	_test_a_soft_pairs_vans_head_with_their_lanes(t)
	_test_thinning_leaves_a_walkable_line(t)
	_test_thinning_takes_a_body_from_few_pairs_and_leaves_most_whole(t)
	_test_the_doorstep_still_reaches_the_corridor_after_thinning(t)
	_test_hard_seals_cover_the_street_edge_to_edge(t)
	_test_the_wrecks_of_a_seal_stand_one_after_the_other(t)
	_test_what_shuts_a_street_leaves_no_strip_across_a_street_of_any_width(t)
	_test_a_soft_seal_leaves_the_roadway_of_a_street_of_any_width(t)
	_test_whole_scene_hard_seals_place_a_single_body(t)
	_test_a_placed_crash_keeps_its_two_car_bodies(t)
	_test_a_crash_holds_its_street_as_shut_by_its_noise(t)
	_test_squeezing_past_a_crash_costs_more_than_half_the_meter(t)
	_test_no_seal_body_stands_in_a_street_tree(t)
	_test_no_vehicle_of_a_seal_stands_across_the_power_stations_door(t)
	_test_nobody_who_looks_on_at_a_crash_narrows_a_way_in(t)
	_test_no_seal_reaches_over_a_building(t)
	_test_a_fallen_tree_seal_only_seals_a_tree_lined_street(t)
	_test_the_catalogue_sees_a_seal_at_a_route_junction(t)
	_test_day_one_seals_each_side_street_at_its_mouth(t)
	_test_day_two_seals_each_side_street_at_its_mouth(t)
	_test_day_two_stands_the_crash_in_the_mouth_straight_on_at_the_bend(t)
	_test_a_tree_across_the_crash_tile_leaves_the_mouth_a_soft_pair(t)
	_test_each_sidewalk_of_a_mouth_takes_a_place_of_its_own(t)
	_test_a_chute_hangs_from_a_window_or_not_at_all(t)
	_test_what_leans_on_a_house_has_one_behind_it(t)
	_test_a_sited_seal_keeps_to_its_houses_corner(t)
	_test_a_mouth_takes_a_thing_as_far_in_as_its_drawing_asks(t)
	_test_the_burst_main_stands_before_no_door_where_its_street_has_room(t)
	_test_what_takes_a_mains_place_is_moved_off_the_doors(t)
	_test_a_burst_main_with_no_room_gives_way(t)
	_test_day_one_walls_every_alley_mouth_on_a_lesson_street(t)
	_test_nothing_leaves_the_tutorial_route_past_its_first_block(t)
	_test_the_car_accident_seals_from_day_two(t)
	_test_day_two_walk_is_left_open(t)
	_test_a_seal_stands_clear_of_the_end_cell_of_a_route(t)
	_test_a_street_with_an_end_cell_at_each_end_takes_a_narrower_seal(t)
	_test_no_seal_covers_an_end_cell_on_a_real_day(t)
	_test_a_pedestrian_street_beside_an_end_cell_keeps_its_seal_clear_of_it(t)
	_test_no_soft_seal_stands_on_a_pedestrian_street(t)
	_test_a_street_kept_open_for_the_engine_keeps_its_road(t)
	_test_a_seal_closes_a_pedestrian_street_wall_to_wall(t)
	_test_a_pedestrian_street_has_more_than_one_picture_on_every_day(t)
	_test_a_closed_street_has_no_seal_and_every_other_keeps_its_own(t)
	_test_a_region_wall_stands_over_no_light_and_in_no_pit(t)
	_test_a_region_wall_keeps_to_its_reach_and_the_doors_open(t)

# ------------------------------------------------------------------------ setup ---

## The streets a case has the day keep open for the fire's engine.
class _Kept extends FireStreets:
	var keys := {}

	## Overrides FireStreets.keeps_open.
	func keeps_open(key: Vector3i) -> bool:
		return keys.has(key)

## A walk that ends at a park on the tiles it is handed: the end cell of a route to the park, on a
## street the walk does not run along (`RouteSource.end_tiles()`), carried like any cell of it.
class _EndCells extends RouteSource:
	var tiles := {}
	## Cells the walk carries that are no end cell, the box it runs through at the other end.
	var carried := {}

	## Overrides RouteSource.end_tiles.
	func end_tiles() -> Dictionary:
		return tiles

	## Overrides RouteSource.carries_a_route.
	func carries_a_route(tile: Vector2i) -> bool:
		return tiles.has(tile) or carried.has(tile)

## The end cell of a route at one end of `segment`: the two by two tiles of its first (`far` false) or
## last cell along the street.
func _end_cell_of(map: CityMap, segment: StreetNetwork.Segment, far: bool) -> _EndCells:
	var rect := segment.tile_rect()
	var walk := _EndCells.new()
	var origin := rect.position
	if far:
		origin = Vector2i(rect.end.x - 2, rect.position.y) if segment.horizontal \
				else Vector2i(rect.position.x, rect.end.y - 2)
	for tile in map.rect_tiles(Rect2i(origin, Vector2i(2, 2))):
		walk.tiles[tile] = true
	return walk

## **A seal stands clear of the end cell of a route where the street lets it.** A works fence's bodies,
## with hers beside them, reach 3.4 tiles, so one at the middle of an eight-tile street covers the
## second tile of an end cell beside the street's box, at the street's near end or its far one: the
## seal is sited at the nearest tile whose bodies clear it. Asked on streets of square tiles and blocks
## of eight (`Lattices.square_tiles()`), since on the game's blocks of ten the middle is too far from
## either end cell for the case to arise.
func _test_a_seal_stands_clear_of_the_end_cell_of_a_route(t: TestRunner) -> void:
	var map := StreetMap.full(StreetMap.MAIN_ROAD, [] as Array[Vector4i], Lattices.square_tiles())
	var rows := Shipped.square_tile_rows()
	var segment := map.street_network().by_key(Vector3i(3, 3, 0))
	var fence := SealPlanner.candidate_named("works_fence_seal")
	var middle := SealPlanner.seal_street(rows, map, segment, fence, RouteSource.new(),
			{}, [] as Array[Vector2i], false)
	for far: bool in [false, true]:
		var where := "far" if far else "near"
		var walk := _end_cell_of(map, segment, far)
		t.check(_covers(map, middle.bodies(), walk.tiles),
				"the case is real: a works fence at the street's middle covers the %s end cell" % where)
		var moved := SealPlanner.seal_street(rows, map, segment, fence, walk, {},
				[] as Array[Vector2i], false)
		t.check(not moved.bodies().is_empty() and not _covers(map, moved.bodies(), walk.tiles),
				"told the %s end cell, the seal's bodies cover none of it" % where)

## **A street with an end cell at each end is sealed with a narrower picture, or not at all.** A walk
## (`_EndCells`) that ends at a park at both ends of each of a city's streets standing apart leaves no site
## on an eight-tile street to a body reaching 3.4 tiles (the works fence, the car crash, the
## fallen tree, whose sites are its pits), so `plan_day()` gives the street the narrowest picture of the day
## that has one, and a street where no
## picture of the day has one carries no seal: one whose standing trees stand on every site a narrow picture would clear
## both end cells from, and a pedestrian street before the burnt-out car is offered, whose two pictures, the works fence and the
## burst water main, are both too long. Each
## of the suite's cities is planned on one day of each set of pictures the run offers from day 2
## (`_days_of_each_offer()`), twice off the same random stream, which the picture swap draws nothing
## from: with a walk that ends nowhere and with this one. No seal covers an end cell; every street that
## was handed a fallen tree, which has pits and none that clears both end cells, takes another picture; a
## street left unsealed is one lined with trees or a pedestrian one. The street the power station's door faces is left
## out: nothing may stand across its middle either, which leaves no pair room between two end cells, and that door has a case
## of its own (`_test_no_vehicle_of_a_seal_stands_across_the_power_stations_door()`). The case is real in the first
## plan: some street was handed a fallen tree and some seal covered an end cell.
func _test_a_street_with_an_end_cell_at_each_end_takes_a_narrower_seal(t: TestRunner) -> void:
	var fallen_streets := 0
	var covered_without := 0
	var sealed := 0
	var before_the_wrecks := Shipped.rows().by_id("burnt_out_car").own_first_day()
	for map in _maps:
		var lined := map.fixtures().streets_with(Fixture.Kind.STREET_TREE)
		for day in _days_of_each_offer():
			_repaint_for(map, day)
			var spec := DaySpec.for_day(day)
			var streets := _streets_apart(map, spec)
			var both := _end_cells_at_both_ends_of(map, streets)
			var plain := SealPlanner.plan_day(Shipped.rows(), map, spec, _EndCells.new(),
					_seal_rng(map, day))
			var open_ground: Array[EventPlan] = plain.duplicate()
			var kept := SealPlanner.plan_day(Shipped.rows(), map, spec, both, _seal_rng(map, day))
			for segment in streets:
				var before := _standing_on(map, segment, open_ground)
				if before.is_empty():
					continue
				sealed += 1
				var after := _standing_on(map, segment, kept)
				var where := "seed %d day %d street %s" % [map.city_seed(), day, segment.key()]
				if _covers(map, before, both.tiles):
					covered_without += 1
				if after.is_empty():
					t.check(lined.has(segment.key()) or day < before_the_wrecks and TutorialRoute.is_a_precinct(map, segment),
							"%s: a street left unsealed is one whose trees stand on the narrow pictures' sites, or a precinct before the burnt-out cars" % where)
					continue
				t.check(not _covers(map, after, both.tiles),
						"%s: told the walk, no body of its seal (%s) covers an end cell" % [where, _ids_of(after)])
				if _has_row(before, "fallen_tree"):
					fallen_streets += 1
					t.check(not _has_row(after, "fallen_tree"),
							"%s: a street with pits and none clear of both end cells takes no fallen tree" % where)
	t.check(sealed > 0, "there were sealed streets to ask (%d)" % sealed)
	t.check(fallen_streets > 0, "the case is real: some street was handed a fallen tree (%d)" % fallen_streets)
	t.check(covered_without > 0, "and without the walk some seal covers an end cell (%d)" % covered_without)

## The first day from day 2 of each set of pictures the run offers a street (`SealPlanner.offers()`, on
## a pedestrian street or not, lined with trees or not): which pictures a street may take is all a day
## changes about the swap to a narrower one, so one day of each set reaches every case of it.
func _days_of_each_offer() -> Array[int]:
	var seen := {}
	var days: Array[int] = []
	for day in range(2, Tuning.RUN_LENGTH_DAYS + 1):
		var offered: Array[String] = []
		for candidate in SealPlanner.candidates():
			for has_trees: bool in [false, true]:
				for on_a_precinct: bool in [false, true]:
					if SealPlanner.offers(Shipped.rows(), candidate, day, has_trees, on_a_precinct):
						offered.append("%s:%s:%s" % [candidate.id, has_trees, on_a_precinct])
		var key := ",".join(offered)
		if not seen.has(key):
			seen[key] = true
			days.append(day)
	return days

## The streets of `map` the day's plan seals, but the one the power station's door faces, that stand apart from one
## another (no two within six tiles), greedily in the
## network's order: a route's end cell stands at the end of one street at a time, and the end cells of
## two streets that meet would stand side by side.
func _streets_apart(map: CityMap, spec: DaySpec) -> Array[StreetNetwork.Segment]:
	var chosen: Array[StreetNetwork.Segment] = []
	for segment in map.street_network().segments():
		if not SealPlanner.may_seal(map, spec, _EndCells.new(), segment) \
				or segment.key() == map.power_station_door_street().key():
			continue
		var apart := true
		for other in chosen:
			if segment.tile_rect().grow(6).intersects(other.tile_rect()):
				apart = false
				break
		if apart:
			chosen.append(segment)
	return chosen

## A walk whose end cells stand at the first and the last cell of each of `streets`.
func _end_cells_at_both_ends_of(map: CityMap, streets: Array[StreetNetwork.Segment]) -> _EndCells:
	var walk := _EndCells.new()
	for segment in streets:
		for far: bool in [false, true]:
			walk.tiles.merge(_end_cell_of(map, segment, far).tiles)
	return walk

## The bodies of `bodies` standing inside `segment`'s rect.
func _standing_on(map: CityMap, segment: StreetNetwork.Segment, bodies: Array[EventPlan]) -> Array[EventPlan]:
	var rect := map.tile_rect_to_world(segment.tile_rect())
	var found: Array[EventPlan] = []
	for body in bodies:
		if rect.has_point(body.placed_at()):
			found.append(body)
	return found

func _has_row(bodies: Array[EventPlan], row_id: String) -> bool:
	for body in bodies:
		if body.row_id() == row_id:
			return true
	return false

## Whether a body of `bodies`, with her own beside it, covers a tile of `tiles`.
func _covers(map: CityMap, bodies: Array[EventPlan], tiles: Dictionary) -> bool:
	for body in bodies:
		var ground := _model_ground(map, body)
		for tile: Vector2i in tiles:
			if _keeps_her_off(body, ground, map.tile_to_world(tile)):
				return true
	return false

## The rectangle `body` is solid on where it is one that stands on the ground its model covers; no area for every other.
func _model_ground(map: CityMap, body: EventPlan) -> Rect2:
	return BodyStance.of_plan(map, body).parked_ground() if body.stands_on_its_ground() else Rect2()

## Whether `body`, solid on `ground` (`_model_ground()`), keeps her middle off `point`: with her own body beside that
## rectangle, and beside its blocking radius for a body with none.
func _keeps_her_off(body: EventPlan, ground: Rect2, point: Vector2) -> bool:
	if ground.has_area():
		return point.distance_to(point.clamp(ground.position, ground.end)) <= Tuning.PLAYER_BODY_RADIUS
	return point.distance_to(body.body_at()) <= body.blocking_radius() + Tuning.PLAYER_BODY_RADIUS

## **No seal covers a tile of a route's end cell, on any day** (inbox #1950 in lilac-koala: a route stops where it
## touches its park, and the end cell is where it touches): on every day of the run on the suite's cities, every seal body, with hers beside it, is clear of every tile `RouteTree.end_tiles()`
## answers.
func _test_no_seal_covers_an_end_cell_on_a_real_day(t: TestRunner) -> void:
	var beside := 0
	for map in _maps:
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			var ends := _tree_for(map, day).end_tiles()
			for body in _seals_for(map, day):
				var segment := map.street_network().segment_containing(map.world_to_tile(
						body.placed_at()))
				if segment and _holds_an_end_tile(map, segment, ends):
					beside += 1
				t.check(_end_tiles_covered_by(map, body, ends).is_empty(),
						"seed %d day %d: the %s at %s covers no tile of an end cell (it covers %s)"
						% [map.city_seed(), day, body.row_id(), map.world_to_tile(body.body_at()),
						_end_tiles_covered_by(map, body, ends)])
	t.check(beside > 0, "there were seal bodies on streets beside an end cell to ask (%d)" % beside)

## The days a pedestrian street offers only the burst main and the works fence, the pictures before the
## burnt-out car.
const _END_CELL_DAYS: Array[int] = [1, 2]

## **A pedestrian street beside an end cell still carries its seal, clear of the end cell, where no site
## clears the whole walk.** The drawn city's precinct street `(1, 11, 0)` holds the end cell of a route
## at its east end and, at its west end, the junction box the route runs through and the first cell of the street, which it
## runs through too. On a day that offers
## it only the burst main and the works fence, the same picture at the street's middle covers the end
## cell and no site clears the whole walk, so the seal stands where it clears the end cell alone, its
## own bodies reaching a cell the walk carries (the box at the street's other end). Asked on streets of
## square tiles and blocks of eight (`Lattices.square_tiles()`), as the case above is.
func _test_a_pedestrian_street_beside_an_end_cell_keeps_its_seal_clear_of_it(t: TestRunner) -> void:
	var map := DrawnStreetMap.drawn(_PRECINCT_MAIN_ROAD, [], _PRECINCT_SPANS, Vector2i(-1, -1),
			Vector2i(-1, -1), [], Vector2i.ONE, [], Lattices.square_tiles())
	var rows := Shipped.square_tile_rows()
	var street := map.street_network().by_key(Vector3i(1, 11, 0))
	var walk := _end_cell_of(map, street, true)
	walk.carried.merge(_end_cell_of(map, street, false).tiles)
	for tile in map.rect_tiles(map.lattice().box_rect(street.a)):
		walk.carried[tile] = true
	var ends := walk.end_tiles()
	for day in _END_CELL_DAYS:
		var seals := SealPlanner.plan_day(rows, map, DaySpec.for_day(day), walk,
				_seal_rng(map, day))
		var shown := 0
		for group: Array in _seals_on_precincts(map, seals):
			var segment: StreetNetwork.Segment = group[0]
			var bodies: Array[EventPlan] = group[2]
			if not _holds_an_end_tile(map, segment, ends):
				continue
			var middle := SealPlanner.seal_street(rows, map, segment,
					_candidate_of(bodies[0].row_id()), RouteSource.new(), {},
					[] as Array[Vector2i], false)
			if not _covers(map, middle.bodies(), ends) or not _reaches_the_walk(map, bodies, walk):
				continue
			shown += 1
			t.check(not _covers(map, bodies, ends),
					"day %d: the pedestrian street %s keeps its seal (%s) clear of the end cell its middle would cover"
					% [day, segment.key(), _ids_of(bodies)])
		t.check(shown > 0,
				"day %d: the case is real, a pedestrian street beside an end cell carries a seal whose picture at its middle covers it and that reaches the walk where it stands (%d)"
				% [day, shown])

## The tiles of `ends` that `body`, with her own beside it, covers: the measure
## `_covers()` uses (`_keeps_her_off()`).
func _end_tiles_covered_by(map: CityMap, body: EventPlan, ends: Dictionary) -> Array[Vector2i]:
	var reach := body.blocking_radius() + Tuning.PLAYER_BODY_RADIUS
	var around := int(ceil(reach / Tuning.TILE_SIZE))
	var at := map.world_to_tile(body.body_at())
	var ground := _model_ground(map, body)
	var found: Array[Vector2i] = []
	for y in range(at.y - around, at.y + around + 1):
		for x in range(at.x - around, at.x + around + 1):
			var tile := Vector2i(x, y)
			if ends.has(tile) and _keeps_her_off(body, ground, map.tile_to_world(tile)):
				found.append(tile)
	return found

## Whether a body of `bodies`, with her own beside it, covers a cell `tree` carries.
func _reaches_the_walk(map: CityMap, bodies: Array[EventPlan], tree: RouteSource) -> bool:
	for body in bodies:
		var ground := _model_ground(map, body)
		var reach := body.blocking_radius() + Tuning.PLAYER_BODY_RADIUS
		var around := int(ceil(reach / Tuning.TILE_SIZE))
		var at := map.world_to_tile(body.body_at())
		for y in range(at.y - around, at.y + around + 1):
			for x in range(at.x - around, at.x + around + 1):
				var tile := Vector2i(x, y)
				if tree.carries_a_route(tile) and _keeps_her_off(body, ground, map.tile_to_world(tile)):
					return true
	return false

## Whether a tile of `ends` stands on `segment` or in the two tiles beyond either end of it.
func _holds_an_end_tile(map: CityMap, segment: StreetNetwork.Segment, ends: Dictionary) -> bool:
	for tile in map.rect_tiles(segment.tile_rect().grow(2)):
		if ends.has(tile):
			return true
	return false

## The one tree of `ONE_PIT_STREET`: the second tile of the street from the main road's junction box, on
## the low sidewalk's curb tile.
static func _one_pit_tile() -> Vector2i:
	return Vector2i(Lattices.up().end_of(ONE_PIT_MAIN_ROAD) + 1, Lattices.across().start_of(ONE_PIT_STREET.y) + 1)

## **A burst water main never stands where it has no room**, in a street tree or in a body that stands already, and its street takes
## another picture. Two streets of day 1, where nothing else shuts a street whole: one with a pit at two places
## (`SECOND_PIT`), and one with a row of wrecks in its middle in the place of the region's wall. Of the draws that stand a main on
## the first with one pit alone, each stands a pair of the day on its sidewalks with both (or the body the thinning leaves of one),
## clear of the pits.
func _test_a_burst_main_with_no_room_gives_way(t: TestRunner) -> void:
	var one: Array[Vector2i] = [_one_pit_tile()]
	var both: Array[Vector2i] = [_one_pit_tile(), _one_pit_tile() - Vector2i.ONE + SECOND_PIT]
	var with_room := DrawnStreetMap.drawn(ONE_PIT_MAIN_ROAD, one)
	var map := DrawnStreetMap.drawn(ONE_PIT_MAIN_ROAD, both)
	var street := map.street_network().by_key(ONE_PIT_STREET)
	var beside := map.street_network().by_key(ONE_PIT_STREET + Vector3i(2, 2, 0))
	var wall := SealPlanner.seal_street(Shipped.rows(), map, beside, _candidate_of("burnt_out_car"), RouteSource.new(),
			map.fixtures().refused_tiles(), [] as Array[Vector2i], true).bodies()
	var none: Array[EventPlan] = []
	var gave_way := 0
	var at_the_wall := 0
	for i in 40:
		var plain := _day_one(with_room, i, none)
		var seals := _day_one(map, i, wall)
		var here := _standing_on(map, street, seals)
		var name := "draw %d" % i
		for body in here:
			t.check(not map.fixtures().has_a_pit_under(body.body_ground().box()), "%s: '%s' stands in no tree" % [name, body.row_id()])
		if _has_row(_standing_on(with_room, street, plain), "burst_water_main"):
			gave_way += 1
			t.check(not here.is_empty() and not _has_row(here, "burst_water_main"),
					"%s: a street with no room for the main has a pair in its place (%s)" % [name, _ids_of(here)])
		var by_the_wall := _standing_on(map, beside, seals)
		at_the_wall += int(_has_row(_standing_on(with_room, beside, plain), "burst_water_main"))
		for body in by_the_wall:
			t.check(not wall.any(func(other: EventPlan) -> bool: return body.shares_ground_with(other)),
					"%s: '%s' shares no ground with what stands already" % [name, body.row_id()])
	t.check(gave_way > 0 and at_the_wall > 0, "the cases are real: mains stand there where they have room (%d, %d)" % [gave_way, at_the_wall])

## Day 1's seals on `map` by the `i`th draw, `wall` standing already.
func _day_one(map: CityMap, i: int, wall: Array[EventPlan]) -> Array[EventPlan]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("no-room:%d" % i)
	var none: Array[EventPlan] = []
	return SealPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(1), FakeRouteTree.new(map), rng, {}, null, null, none, wall)

## The hard picture whose one row is `row_id`.
func _candidate_of(row_id: String) -> SealPlanner.Candidate:
	for candidate in SealPlanner.candidates():
		if candidate.strength == SealPlanner.Strength.HARD and candidate.def_ids[0] == row_id:
			return candidate
	return null

## Where a hard seal's bodies stand across `segment`: the spacing the planner gives a hard seal
## (`StreetSpread.of_a_row()`), over the street's whole tile rect.
func _hard_positions(map: CityMap, segment: StreetNetwork.Segment, def: EventDef) -> Array[Vector2]:
	return StreetSpread.of_a_row(map.tile_rect_to_world(segment.tile_rect()), segment.horizontal, def.body())

## A fresh morning on `map`: day `day`'s ground, with nothing held from the day a check before planned.
func _repaint_for(map: CityMap, day: int) -> void:
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	map.repaint(state)
	map.clear_day_holds()

func _seal_rng(map: CityMap, day: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("seals:%d:%d" % [map.city_seed(), day])
	return rng

## `RouteTree.for_day()` and `SealPlanner.plan_day()`'s own answers for a (map, day) pair, shared
## by the read-only checks below rather than recomputed once per test — **M125: measured at
## ~124ms a pair**, and eight of this file's tests ask the same 84 (seed, day) pairs (six maps,
## every day) independently, which was the great majority of the suite's cost. Keyed on
## `map.city_seed()` for the same reason `test_checkpoints.gd`'s own cache is.
##
## **Not used by `_test_the_tree_itself_is_untouched` or `_test_the_doorstep_still_reaches_the_
## corridor_after_thinning`**, which both call `SealPlanner.plan_day` directly: the first asks
## whether *this very call* mutates the tree, and the second is stated "asked anyway rather than
## left as an inference" — a cache hit would make either one a no-op that had already happened
## somewhere else in the suite, which is exactly the vacuous-by-sharing failure a cache like this
## can introduce.
var _tree_cache: Dictionary = {}
var _seal_cache: Dictionary = {}

var _tutorial_cache: Dictionary = {}

## The run's tutorial route on a day whose spec walks one, null on every other day: what the game
## hands the day's tree and seals (`main` works the walks out once from the city, `City` hands the
## day's on for that day alone).
func _tutorial_for(map: CityMap, day: int) -> TutorialRoute:
	var walk := DaySpec.for_day(day).tutorial_walk()
	if walk == DaySpec.TutorialWalk.NONE:
		return null
	if not _tutorial_cache.has(map.city_seed()):
		_tutorial_cache[map.city_seed()] = TutorialWalks.on(map)
	var walks: TutorialWalks = _tutorial_cache[map.city_seed()]
	return walks.route_for(walk)

func _tree_for(map: CityMap, day: int) -> RouteTree:
	var key := "%d:%d" % [map.city_seed(), day]
	if not _tree_cache.has(key):
		_repaint_for(map, day)
		_tree_cache[key] = RouteTree.for_day(map, day, _tutorial_for(map, day))
	return _tree_cache[key]

func _seals_for(map: CityMap, day: int) -> Array[EventPlan]:
	var key := "%d:%d" % [map.city_seed(), day]
	if not _seal_cache.has(key):
		var tree := _tree_for(map, day)
		_seal_cache[key] = SealPlanner.plan_day(Shipped.rows(), map,
				DaySpec.for_day(day), tree, _seal_rng(map, day),
				{}, null, _tutorial_for(map, day), [] as Array[EventPlan], [] as Array[EventPlan], _windows_on(map))
	return _seal_cache[key]

## Every real, non-home, non-spine, off-tree street — what a day's seals are supposed to cover
## exactly — and on the day she walks the tutorial route every side street off it past its first
## block, which is sealed at its mouth even where a branch runs along its far half.
func _candidate_segments(map: CityMap, tree: RouteTree,
		home: StreetNetwork.Segment, tutorial: TutorialRoute = null) -> Dictionary:
	var found := {}
	for segment in map.street_network().segments():
		var key := segment.key()
		if not map.has_street(key) or tree.is_on_the_tree(key):
			continue
		if home and key == home.key():
			continue
		if map.is_main_road(not segment.horizontal, segment.a.x):
			continue
		# The street along the tutorial park stays open and empty on the day she walks the route.
		if tutorial and tutorial.leaves_open(segment):
			continue
		found[key] = true
	if tutorial:
		for mouth in tutorial.side_street_mouths():
			var segment: StreetNetwork.Segment = mouth[0]
			found[segment.key()] = true
	return found

## Every street a plan's position actually resolves to. A plan whose position is not on any
## street — an alley mouth — contributes nothing here on purpose; see `_sealed_alley_tiles`.
func _sealed_segments(map: CityMap, planned: Array[EventPlan]) -> Dictionary:
	var found := {}
	for plan in planned:
		var segment := map.street_network().segment_containing(map.world_to_tile(
				plan.placed_at()))
		if segment:
			found[segment.key()] = true
	return found

# ---------------------------------------------------------------------- the core ---

## How far the share of streets sealed while the region wall stands may sit from
## `SealPlanner.GATEHOUSE_DAY_SEAL_SHARE`, over one seed's days with the wall — about a thousand
## rolls, so a share honoured by the roll lands well inside this and one not honoured at all (every
## street sealed, or none) lands well outside it.
const _SEAL_SHARE_TOLERANCE := 0.1

## The whole point: a seal stands on every off-tree, real, non-home street, and nowhere else — on a
## day the region wall does not stand. While it stands (`DaySpec.region_wall_stands()`),
## `SealPlanner.GATEHOUSE_DAY_SEAL_SHARE` of those streets carry one (azure-puffin, point 4: "fewer
## of all three"), so there the check is the share sealed over the seed's days with the wall, and
## still never a seal off the candidates. Which days those are is the day's spec's answer, the one
## the planner is handed, not a comparison with the day number made here. A street where no picture of
## the day stands clear of a route's end cell carries no seal either (`SealPlanner.plan_day()`): a
## pedestrian street, offered no narrow picture before the burnt-out car, or one lined with trees, whose
## trees can stand on every narrow site (the case
## `_test_a_street_with_an_end_cell_at_each_end_takes_a_narrower_seal` holds). So a street of either kind
## beside an end cell may be missing its seal here, and an ordinary street never is. On a day the wall
## stands, a street of that kind is left out of the share altogether, sealed or not: whether it carries
## a seal there is the share's roll and the end cells together, so counting it either way would move the
## share by something other than the roll (sealed, a seal the fallback took looks like one the roll
## kept; unsealed, it looks like one the roll dropped). Which streets those are is decided by the
## street and the tree, never by whether the plan sealed it, so leaving them out biases the share
## neither way.
func _test_off_tree_streets_are_sealed(t: TestRunner) -> void:
	for map in _maps:
		var walled_candidates := 0
		var walled_sealed := 0
		var lined := map.fixtures().streets_with(Fixture.Kind.STREET_TREE)
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			var tree := _tree_for(map, day)
			var home := ClosurePlanner.home_street(map)
			var candidates := _candidate_segments(map, tree, home, _tutorial_for(map, day))
			var planned := _seals_for(map, day)
			var sealed := _sealed_segments(map, planned)

			var missing := 0
			var excused := 0
			for key: Vector3i in candidates:
				if _may_go_unsealed_beside_an_end_cell(map, key, tree, lined):
					excused += 1
				elif not sealed.has(key):
					missing += 1
			if DaySpec.for_day(day).region_wall_stands():
				walled_candidates += candidates.size() - excused
				walled_sealed += candidates.size() - excused - missing
			else:
				t.check(missing == 0,
						"seed %d day %d: %d off-tree streets carry no seal (of %d candidates)"
						% [map.city_seed(), day, missing, candidates.size()])

			var extra := 0
			for key: Vector3i in sealed:
				if not candidates.has(key):
					extra += 1
			t.check(extra == 0,
					"seed %d day %d: %d seals stand on a street that was never a candidate"
					% [map.city_seed(), day, extra])
		t.check(walled_candidates > 0,
				"seed %d: the days with the region wall had off-tree streets to seal (%d)"
				% [map.city_seed(), walled_candidates])
		var share := float(walled_sealed) / maxf(1.0, float(walled_candidates))
		t.check(absf(share - SealPlanner.GATEHOUSE_DAY_SEAL_SHARE) <= _SEAL_SHARE_TOLERANCE,
				"seed %d: with the region wall %.2f of the off-tree streets are sealed (%d of %d), "
				% [map.city_seed(), share, walled_sealed, walled_candidates]
				+ "the share asked for is %.2f" % SealPlanner.GATEHOUSE_DAY_SEAL_SHARE)

## Whether the street `key` may carry no seal for want of a picture clear of a route's end cell: it holds
## a tile of an end cell of `tree` and is a pedestrian street or one lined with trees (`lined`).
func _may_go_unsealed_beside_an_end_cell(map: CityMap, key: Vector3i, tree: RouteTree,
		lined: Dictionary) -> bool:
	var segment := map.street_network().by_key(key)
	if not _holds_an_end_tile(map, segment, tree.end_tiles()):
		return false
	return lined.has(key) or TutorialRoute.is_a_precinct(map, segment)

func _test_the_tree_and_the_doorstep_are_never_sealed(t: TestRunner) -> void:
	for map in _maps:
		for day: int in [1, 7, 14]:
			var tree := _tree_for(map, day)
			var home := ClosurePlanner.home_street(map)
			var planned := _seals_for(map, day)
			# A seal at a side street's mouth off the tutorial route stands on the route's kept
			# ground, which no branch takes, even where a branch runs along the street's far half.
			var tutorial := _tutorial_for(map, day)
			var kept: Dictionary = tutorial.kept_ground() if tutorial else {}
			for plan in planned:
				var tile := map.world_to_tile(plan.placed_at())
				var segment := map.street_network().segment_containing(tile)
				if not segment or kept.has(tile):
					continue
				t.check(not tree.is_on_the_tree(segment.key()),
						"seed %d day %d: a seal stands on the corridor itself, at %s"
						% [map.city_seed(), day, segment.key()])
				t.check(not (home != null and segment.key() == home.key()),
						"seed %d day %d: a seal stands on the doorstep's own street"
						% [map.city_seed(), day])

## The main road is refused as a seal candidate outright — see `CityMap.is_main_road` (which the planner asks) and
## its class doc, "The main road is exempt too". Checked over every real vertical segment at
## `map.main_road_corridor()`'s own corridor index, not only the ones sampled for the other
## tests, since a seal here would wall the one street the design deliberately leaves open to
## cross.
func _test_the_main_road_is_never_sealed(t: TestRunner) -> void:
	for map in _maps:
		if map.main_road_corridor() < 0:
			continue
		for day: int in [1, 7, 14]:
			var planned := _seals_for(map, day)
			var sealed := _sealed_segments(map, planned)
			for segment in map.street_network().segments():
				if not map.is_main_road(not segment.horizontal, segment.a.x):
					continue
				t.check(not sealed.has(segment.key()),
						"seed %d day %d: a seal stands on the main road at %s"
						% [map.city_seed(), day, segment.key()])

## **No seal's body reaches the main road's carriageway**, on every day that does not seal it
## (inbox #1186 in gentle-owl: its traffic runs unhindered). A fallen tree at a side street's end
## puts its body's disc into the junction box the main road's cars cross. The drawn city holds a street,
## `ONE_PIT_STREET`, with one tree beside the junction, which is that case: it is reached through the
## seam the game sites a seal by (`SealPlanner.seal_street()`), where the disc covers the carriageway
## unless the planner is told to keep it open, and through `SealPlanner.plan_day()` on day 11 across
## many draws of its random stream, since whether a draw rolls the fallen tree for that street is
## chance. The city suites' maps are asked alongside.
func _test_no_seal_body_reaches_the_main_road_carriageway(t: TestRunner) -> void:
	var one_pit: Array[Vector2i] = [_one_pit_tile()]
	var map := DrawnStreetMap.drawn(ONE_PIT_MAIN_ROAD, one_pit)
	var segment := map.street_network().by_key(ONE_PIT_STREET)
	var tree := FakeRouteTree.new(map)
	var fallen := SealPlanner.candidate_named(SealPlanner.FALLEN_TREE_SEAL_ID)
	t.check(segment != null and fallen != null, "the one-pit street and the fallen tree exist")
	if segment == null or fallen == null:
		return
	var trees := map.fixtures().refused_tiles()
	var left_alone := SealPlanner.seal_street(Shipped.rows(), map, segment, fallen, tree, trees,
			[] as Array[Vector2i], false)
	t.check(_covers_the_main_road(map, left_alone.bodies()),
			"the case is real: its only pit's fallen tree reaches the carriageway unless told not to")
	var kept_open := SealPlanner.seal_street(Shipped.rows(), map, segment, fallen, tree, trees,
			[] as Array[Vector2i], true)
	t.check(not _covers_the_main_road(map, kept_open.bodies()),
			"told to keep the main road open, the fallen tree's bodies do not reach it")
	var draws := 0
	for i in 40:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("one-pit:%d" % i)
		var planned := SealPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(ONE_PIT_DAY),
				tree, rng, {}, null, null)
		draws += planned.size()
		t.check(not _stands_on(map, segment, planned, "fallen_tree"),
				"draw %d of day %d: the street whose every pit reaches the main road is handed the fallen tree"
				% [i, ONE_PIT_DAY])
		t.check(not _covers_the_main_road(map, planned),
				"draw %d of day %d: a seal body reaches the main road's carriageway" % [i, ONE_PIT_DAY])
	t.check(draws > 0, "there were seal bodies to ask (%d)" % draws)
	var asked := 0
	for other in _maps:
		for day in range(Tuning.REGION_WALL_FIRST_DAY, Tuning.RUN_LENGTH_DAYS + 1):
			if DaySpec.for_day(day).seals_off_the_main_road():
				continue
			var bodies := _seals_for(other, day)
			asked += bodies.size()
			t.check(not _covers_the_main_road(other, bodies),
					"seed %d day %d: a seal body reaches the main road's carriageway"
					% [other.city_seed(), day])
	t.check(asked > 0, "there were seal bodies to ask on the suite's maps (%d)" % asked)

## Whether a body of row `row_id` stands inside `segment`'s rect.
func _stands_on(map: CityMap, segment: StreetNetwork.Segment, bodies: Array[EventPlan],
		row_id: String) -> bool:
	var rect := map.tile_rect_to_world(segment.tile_rect())
	for body in bodies:
		if body.row_id() == row_id and rect.has_point(body.placed_at()):
			return true
	return false

## Whether any of `bodies` has its disc over the main road's carriageway.
func _covers_the_main_road(map: CityMap, bodies: Array[EventPlan]) -> bool:
	for body in bodies:
		if map.main_road_has_any_of(body.shut_ground().tiles_within(map.grid())):
			return true
	return false

## `SealPlanner` only ever reads `tree.is_on_the_tree()` — it must never grow, shrink or move what
## the tree itself carries.
func _test_the_tree_itself_is_untouched(t: TestRunner) -> void:
	for map in _maps:
		var day := 5
		_repaint_for(map, day)
		var tree := RouteTree.for_day(map, day, null)
		var before := tree.cells()
		SealPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day), tree,
				_seal_rng(map, day))
		var after := tree.cells()
		t.check(before.size() == after.size(),
				"seed %d: sealing does not add or remove tree cells (%d before, %d after)"
				% [map.city_seed(), before.size(), after.size()])
		var before_set := {}
		for cell in before:
			before_set[cell] = true
		var moved := 0
		for cell in after:
			if not before_set.has(cell):
				moved += 1
		t.check(moved == 0,
				"seed %d: sealing does not change which cells the tree carries" % map.city_seed())

# ------------------------------------------------------------------- the doorstep ---

## Playtest 22, finding 5: `SealPlanner.plan_day` exempts the home street itself, but nothing used
## to protect the join between it and the rest of the tree — every street the home street led to
## could be off-tree and therefore sealed. `RouteTree._grow_the_trunk()` is the fix: it always
## finds a way from the home street to a cell already on the tree, so at least one of the streets
## meeting the home street's own two junctions is `is_on_the_tree()` — which is exactly the ground
## `SealPlanner` never seals. Checked directly against `is_on_the_tree()` rather than against
## `SealPlanner`'s output, because the guarantee belongs to the tree and holds before any seal is
## placed at all.
func _test_the_doorstep_reaches_the_corridor(t: TestRunner) -> void:
	var total := 0
	for map in _maps:
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			var home := ClosurePlanner.home_street(map)
			var tree := _tree_for(map, day)
			if tree.branches().is_empty():
				continue
			total += 1
			var joined := false
			for junction: Vector2i in [home.a, home.b]:
				for segment in map.street_network().at_junction(junction):
					if segment.key() != home.key() and tree.is_on_the_tree(segment.key()):
						joined = true
			t.check(joined,
					"seed %d day %d: a street meeting the doorstep's own junctions is on the tree"
					% [map.city_seed(), day])
	t.check(total > 0, "there were days with a tree to ask about (%d)" % total)

# ------------------------------------------------------------------ winnability ---

func _add_circle(map: CityMap, blocked: Dictionary, at: Vector2, radius: float) -> void:
	if radius <= 0.0:
		return
	var reach := ceili(radius / float(Tuning.TILE_SIZE))
	var centre := map.world_to_tile(at)
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var tile := centre + Vector2i(dx, dy)
			if map.tile_to_world(tile).distance_to(at) <= radius:
				blocked[tile] = true

## Every tile a seal plan obstructs, on top of today's closures — the physical, tile-level ground
## she may not stand on with every seal and every closure in place. Shared by both winnability
## checks below so the two only differ in what they flood against, not in how they build `blocked`.
## Not routed through `_seals_for`'s cache: the original pipeline plans a day's seals *after*
## its closures are already on the map (`map.close_streets(closures)` runs first), while the
## cache's first fill (from `_test_off_tree_streets_are_sealed`) plans them against a map
## with no closures applied at all. Sharing the two would silently change which ground a seal
## sees as taken on the one test that actually composes seals with closures.
func _blocked_for_day(map: CityMap, day: int, tree: RouteTree) -> Dictionary:
	var closure_rng := RandomNumberGenerator.new()
	closure_rng.seed = hash("closures:%d:%d" % [map.city_seed(), day])
	var closures := ClosurePlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day),
			closure_rng, tree)
	map.close_streets(closures)
	var seals := SealPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day), tree,
			_seal_rng(map, day))
	var blocked := map.closed_tile_set().duplicate()
	for plan in seals:
		_add_circle(map, blocked, plan.placed_at(), plan.obstructs_within())
	return blocked

## Every tile of `map.main_road_corridor()`'s own band, the width of the corridor and the height of the map —
## the same rect `CityMap.street_kind_at(true, tile)` answers `MAIN` for, built directly rather
## than swept tile by tile, since the band is a single rect by construction.
func _main_road_tiles(map: CityMap) -> Dictionary:
	var blocked := {}
	if map.main_road_corridor() < 0:
		return blocked
	var rect := Rect2i(Vector2i(map.main_road_corridor() * Lattices.up().period(), 0),
			Vector2i(Lattices.up().width(), map.size_in_tiles().y))
	for tile in map.rect_tiles(rect):
		blocked[tile] = true
	return blocked

func _some_calm_is_reached(map: CityMap, grid: ReachabilityGrid, blocked: Dictionary) -> bool:
	var reached := grid.flood([map.home_tile_rect().position], blocked)
	for tile in map.calm_tiles():
		if grid.reaches(tile, blocked, reached):
			return true
	return false

## Restates playtest 22's finding 5 as a number rather than a word: not merely "reachable", but
## reachable **without setting foot on the main road at all** — the one street whose excitement
## decay multiplier is `City.EXCITEMENT_DECAY_MAIN_ROAD_MULTIPLIER` (0.6, against an ordinary
## street's 1.0 and calm's 2.2), and the ground the reported run was forced onto: "the only way out
## was alongside the main road which basically ends the day."
##
## **What this proves and what it does not.** It proves the day never *requires* the main road to
## reach calm — the exact harm reported — by showing calm stays reachable even when the whole spine
## is removed from the walkable graph on top of every seal and closure. **It does not simulate the
## day**: the crowd and the events actually standing on whichever route she does take are not
## counted here, only the static ground. A route that avoids the spine could in principle still
## cost more than the meter allows before she arrives — full survivability needs the day's own event
## and crowd simulation over the static graph this test builds, which is a real gap and is named
## rather than closed here.
func _test_a_day_is_reachable_without_the_main_road(t: TestRunner) -> void:
	for map in _maps:
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			var tree := _tree_for(map, day)
			var blocked := _blocked_for_day(map, day, tree)
			for tile: Vector2i in _main_road_tiles(map):
				blocked[tile] = true
			var grid := ReachabilityGrid.build(map)
			t.check(_some_calm_is_reached(map, grid, blocked),
					("seed %d day %d: some calm area is reachable without the main road " +
					"(decay ×%.1f, the ground playtest 22's run was forced onto)")
					% [map.city_seed(), day, City.EXCITEMENT_DECAY_MAIN_ROAD_MULTIPLIER])

# ------------------------------------------------------------------------ alleys ---

## An alley that touches the tree at either end is **never** walled — that half of the rule is
## absolute. One that touches it at neither end is only a *candidate*, sealed with chance
## `SealPlanner.ALLEY_MOUTH_SEAL_CHANCE` rather than certainly — *(playtest 25, finding 5: "the
## probability of blocking off alleys should be way lower")* — so no check is made of how many are.
## Re-derives the same rule `SealPlanner._seal_alley_mouths` uses, which is what catches the rule
## and the placement drifting apart from each other rather than only catching one of them being
## wrong on its own.
func _test_alley_mouths_sealed_only_when_disconnected_from_the_tree(t: TestRunner) -> void:
	var candidates := 0
	for map in _maps:
		for day: int in [1, 4, 7, 10, 14]:
			var tree := _tree_for(map, day)
			var planned := _seals_for(map, day)
			# On day 1 an alley with a mouth on a lesson street is walled there whatever the tree
			# says (`_test_day_one_walls_every_alley_mouth_on_a_lesson_street`).
			var on_the_route := {}
			var tutorial := _tutorial_for(map, day)
			if tutorial:
				for mouth in tutorial.alley_mouths():
					var alley: Rect2i = mouth[0]
					on_the_route[alley.position] = true
			var off_street_tiles := {}
			for plan in planned:
				var tile := map.world_to_tile(plan.placed_at())
				if not map.street_network().segment_containing(tile):
					off_street_tiles[tile] = true

			for rect in map.alley_lots():
				if map.tile_at(rect.position) != GameEnums.TileType.ALLEY \
						or on_the_route.has(rect.position):
					continue
				var vertical := rect.size.x < rect.size.y
				var block := map.block_at(map.tile_rect_to_world(rect).get_center())
				var side_a: int = StreetNetwork.Side.NORTH if vertical else StreetNetwork.Side.WEST
				var side_b: int = StreetNetwork.Side.SOUTH if vertical else StreetNetwork.Side.EAST
				var segment_a := map.street_network().beside_block(block, side_a)
				var segment_b := map.street_network().beside_block(block, side_b)
				var rejoins := (segment_a != null and tree.is_on_the_tree(segment_a.key())) \
						or (segment_b != null and tree.is_on_the_tree(segment_b.key()))
				var sealed_here := false
				for tile: Vector2i in off_street_tiles:
					if rect.has_point(tile):
						sealed_here = true
						break
				t.check(not (sealed_here and rejoins),
						"seed %d day %d: alley at %s is sealed although it rejoins the tree"
						% [map.city_seed(), day, rect.position])
				if not rejoins:
					candidates += 1
	t.check(candidates > 0, "at least one disconnected alley was sampled (%d)" % candidates)

# --------------------------------------------------------------------- candidates ---

func _test_candidate_shapes(t: TestRunner) -> void:
	for candidate in SealPlanner.candidates():
		var wanted := 1 if candidate.strength == SealPlanner.Strength.HARD else 2
		t.check(candidate.def_ids.size() == wanted,
				"seal candidate %s names %d def(s), want %d for its strength"
				% [candidate.id, candidate.def_ids.size(), wanted])
		for id in candidate.def_ids:
			var def := Shipped.rows().by_id(id)
			t.check(def != null, "seal candidate %s names an unknown row %s" % [candidate.id, id])
			if def:
				t.check(def.obstructs_within() > 0.0,
						"seal candidate %s's row %s obstructs nothing, so it cannot seal anything"
						% [candidate.id, id])

## The milestone's own requirement: the catalogue can seal a street from day 1, with nothing new
## drawn. Asked of the day the game plans (`plan_day` on day 1's spec), which is what the dawn
## calls, rather than of the planner's private gate: some planned seal standing on a street (an
## alley's mouth can be walled with a soft picture's row too) is one of a soft picture's rows.
func _test_day_one_has_a_working_soft_pair(t: TestRunner) -> void:
	var soft_ids := {}
	for candidate in SealPlanner.candidates():
		if candidate.strength == SealPlanner.Strength.SOFT:
			for id in candidate.def_ids:
				soft_ids[id] = true
	var has_soft := false
	for map in _maps:
		for plan in _seals_for(map, 1):
			# A pair stands on a street; an alley's mouth may be walled with a soft picture's row too.
			var on_a_street := not map.alley_at(map.world_to_tile(plan.placed_at())).has_area()
			if plan.is_placed() and soft_ids.has(plan.row_id()) and on_a_street:
				has_soft = true
	t.check(has_soft, "day 1 has at least one working soft seal pair")

## The vans of a soft pair are placed by the planner itself rather than by the plan builder, and head
## the way the traffic beside their own sidewalk goes like every parked vehicle (inbox #2332 in pebbly-otter), so
## the pair's two point opposite ways. Asked of every van day 1's seals stand on a sidewalk.
func _test_a_soft_pairs_vans_head_with_their_lanes(t: TestRunner) -> void:
	var headings := {}
	for map in _maps:
		for plan in _seals_for(map, 1):
			if not plan.is_placed() or not plan.row().is_parked_along_its_street():
				continue
			var way := CrowdLanes.way_beside(map, map.world_to_tile(plan.placed_at()))
			if way == Vector2.ZERO:
				continue
			headings[way] = true
			if plan.faces() != way:
				t.check(false, "%s at %s heads %s, not with its lane (%s)"
						% [plan.row_id(), map.world_to_tile(plan.placed_at()), plan.faces(), way])
	t.check(headings.size() == 4,
			"day 1's vans stand on every side of a street, headed with its lane (%s)" % [headings.keys()])

# ---------------------------------------------------------------------- thinning ---

## Whether dropping one body of a soft pair (`SealPlanner._thin_soft_pairs`) actually leaves a
## walkable line, checked against the pram's own collision circle rather than assumed.
##
## `SealPlanner._place_soft` puts one body per pavement and never touches the road — a soft seal
## is "both pavements taken, the carriageway still there to be risked" (`docs/CITY.md`, "Sealing
## the tree"). So the untouched side of a thinned pair, the street less one
## pavement, the far pavement plus the whole carriageway, was never obstructed by this seal
## at all — not merely cleared of the surviving body, never touched by either one. Confirmed rather
## than assumed by checking every soft candidate's own `obstructs_within()` stays within its own
## pavement, so the surviving body can never bleed across into the
## side the thinning pass just opened.
func _test_thinning_leaves_a_walkable_line(t: TestRunner) -> void:
	var checked := 0
	var untouched_width := Lattices.across().width_px() - Lattices.game().narrowest_sidewalk_px()
	var own_pavement := Lattices.game().narrowest_sidewalk_px()
	t.check(untouched_width >= Tuning.PLAYER_BODY_RADIUS * 2.0,
			"the pram (%.0fpx across) fits the %.0fpx a thinned pair's far side never touches"
			% [Tuning.PLAYER_BODY_RADIUS * 2.0, untouched_width])
	for candidate in SealPlanner.candidates():
		if candidate.strength != SealPlanner.Strength.SOFT:
			continue
		for id in candidate.def_ids:
			var def := Shipped.rows().by_id(id)
			if not def:
				continue
			for street: StreetSection in [Lattices.game().up(), Lattices.game().across()]:
				checked += 1
				# One solid on the ground its model covers is measured on each street, and every other by its disc.
				var on_its_ground := def.body().stands_on_its_ground()
				var across := def.body().half_across_its_street(street.runs_up()) if on_its_ground else def.obstructs_within()
				var own := street.sidewalk_px() if on_its_ground else own_pavement
				t.check(across * 2.0 <= own,
						("seal candidate %s's row %s obstructs %.0fpx across, more than its own " +
						"%.0fpx pavement — it could reach the side thinning opens")
						% [candidate.id, id, across * 2.0, own])
	t.check(checked > 0, "at least one soft candidate's geometry was checked (%d)" % checked)

## **The sense of the thinning roll**: a pair loses one body when the roll falls *under*
## `SealPlanner.SEAL_THINNING_FRACTION`, so most pairs stand whole and a few lose a body. A
## pass that thinned when the roll fell above it would take a body from almost every pair, the walls
## the pass exists to stop reading as guardrails.
##
## The fraction is not restated: two hundred hand-made soft pairs go through one seeded draw, and
## the case holds that some lost a body and that fewer than half did (the header says why the pass
## is called directly).
func _test_thinning_takes_a_body_from_few_pairs_and_leaves_most_whole(t: TestRunner) -> void:
	var map := CityMap.new(Lattices.game())
	var segment := StreetNetwork.Segment.new(Lattices.game(), Vector2i(2, 2), true)
	var candidate: SealPlanner.Candidate = null
	for each in SealPlanner.candidates():
		if each.strength == SealPlanner.Strength.SOFT:
			candidate = each
			break
	var pairs: Array = []
	var pair_count := 200
	for i in pair_count:
		var bodies: Array[EventPlan] = []
		for id in candidate.def_ids:
			bodies.append(EventPlan.new(Shipped.rows().by_id(id), Vector2.ZERO))
		pairs.append(SealPlanner.SitedSeal.new(segment, candidate, bodies))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var kept := SealPlanner._thin_soft_pairs(map, pairs, rng)
	var thinned := pair_count * 2 - kept.size()
	t.check(thinned > 0, "some of %d soft pairs lose a body (%d did)" % [pair_count, thinned])
	t.check(thinned * 2 < pair_count,
			"fewer than half of %d soft pairs lose a body (%d did)" % [pair_count, thinned])

## Item 1's guarantee — the doorstep reaches the corridor — restated after the thinning pass
## rather than before it, per `docs/TODO.md`: trivially true if the pass is what it claims to be,
## since thinning only ever removes seal bodies and the doorstep-to-corridor join is a fact about
## `RouteTree`, which `SealPlanner` never touches (`_test_the_tree_itself_is_untouched`). Asserted
## anyway rather than left as an inference.
func _test_the_doorstep_still_reaches_the_corridor_after_thinning(t: TestRunner) -> void:
	for map in _maps:
		var day := 6
		_repaint_for(map, day)
		var home := ClosurePlanner.home_street(map)
		var tree := RouteTree.for_day(map, day, null)
		if tree.branches().is_empty():
			continue
		# Sealing (and its thinning pass) is run for its side effect on
		# `map.closed_tile_set()`/RNG consumption alone; the guarantee below is asked of the
		# tree, which sealing never edits.
		SealPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day), tree,
				_seal_rng(map, day))
		var joined := false
		for junction: Vector2i in [home.a, home.b]:
			for segment in map.street_network().at_junction(junction):
				if segment.key() != home.key() and tree.is_on_the_tree(segment.key()):
					joined = true
		t.check(joined,
				"seed %d day %d: the doorstep still reaches the corridor once seals are thinned"
				% [map.city_seed(), day])

# ----------------------------------------------------------------- hard coverage ---

## The first real street the map offers, for the two checks below — the geometry they check does
## not depend on which street it is, only that it is one `map.has_street` actually carries.
func _first_real_segment(map: CityMap) -> StreetNetwork.Segment:
	for segment in map.street_network().segments():
		if map.has_street(segment.key()):
			return segment
	return null

## `StreetSpread.of_a_row()`'s contract for a hard seal: a hard seal's bodies span the street's whole
## width with no gap between them, whatever the row's own `obstructs_within()` is — see
## `seal_planner.gd`'s class doc, "no gap between them." The burnt-out cars stand end to end instead and have a case of
## their own. Checked directly for every `HARD`
## candidate, including all four dedicated hard-seal pictures, rather than trusted from the
## arithmetic alone.
func _test_hard_seals_cover_the_street_edge_to_edge(t: TestRunner) -> void:
	var map := _maps[0]
	var segment := _first_real_segment(map)
	t.check(segment != null, "the map has at least one real street to check hard seals against")
	if not segment:
		return
	var width := Lattices.game().streets(not segment.horizontal).width_px()
	var world := map.tile_rect_to_world(segment.tile_rect())
	var checked := 0
	for candidate in SealPlanner.candidates():
		if candidate.strength != SealPlanner.Strength.HARD:
			continue
		var def := Shipped.rows().by_id(candidate.def_ids[0])
		if not def or def.body().half_of_a_place_in_a_row(true) > 0.0:
			continue
		checked += 1
		var positions := _hard_positions(map, segment, def)
		t.check(positions.size() > 0, "hard seal %s places at least one body" % candidate.id)
		var along: Array[float] = []
		for pos in positions:
			along.append(pos.y - world.position.y if segment.horizontal else pos.x - world.position.x)
		along.sort()
		var radius := def.obstructs_within()
		t.check(along[0] - radius <= 0.0,
				"hard seal %s's first body reaches the near kerb (%.1f - %.1f <= 0)"
				% [candidate.id, along[0], radius])
		t.check(along[-1] + radius >= width,
				"hard seal %s's last body reaches the far kerb (%.1f + %.1f >= %.0f)"
				% [candidate.id, along[-1], radius, width])
		for i in range(along.size() - 1):
			t.check(along[i] + radius >= along[i + 1] - radius,
					"hard seal %s's bodies %d and %d touch with no gap" % [candidate.id, i, i + 1])
	t.check(checked >= 5, "and every hard candidate was checked (%d)" % checked)

## **The burnt-out cars of a seal stand in a row from house to house, none over the next and no two neighbors the same
## wreck, and nobody gets through**, on a street of any width running either way: read off the seal the day's pass sites
## and the ground each wreck's own model covers. What is left over lies at the two walls, narrower than she is wide. A
## walker of the crowd goes down a lane whose tile has its middle open (`GroundShape.tiles_under()`), so on the streets
## the game has a wreck stands over the middle of every tile from wall to wall.
func _test_the_wrecks_of_a_seal_stand_one_after_the_other(t: TestRunner) -> void:
	var candidate := _candidate_of("burnt_out_car")
	for lattice in SpanningStreets.lattices():
		var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice)
		var map := SpanningStreets.map_of(lattice)
		for horizontal: bool in [true, false]:
			var segment := SpanningStreets.street_of(lattice, horizontal)
			var width := segment.section().width_px()
			var starts := map.tile_rect_to_world(segment.tile_rect()).position
			var name := "a street of %.0fpx running %s" % [width, "across the screen" if horizontal else "up it"]
			var bodies := SealPlanner.seal_street(rows, map, segment, candidate, RouteSource.new(),
					{}, [] as Array[Vector2i], false).bodies()
			t.check(bodies.size() >= 3, "%s: there is a row of wrecks (%d)" % [name, bodies.size()])
			var ends := 0.0
			var before := &""
			var open_to_the_crowd: Array[int] = []
			open_to_the_crowd.assign(range(segment.section().width()))
			for plan in bodies:
				var wreck := plan.row().body().vehicles()[0]
				var ground := VehicleFootprint.of(wreck)
				var half := ground.half_length(true) if horizontal else ground.half_width(true)
				var at := plan.placed_at() - starts
				var middle := at.y if horizontal else at.x
				t.check(middle - half >= ends - 0.01, "%s: the wreck at %.1f stands over nothing before it, which ends at %.1f"
						% [name, middle, ends])
				t.check(middle - half - ends < 2.0 * Tuning.PLAYER_BODY_RADIUS,
						"%s: she does not fit before the wreck at %.1f (%.1fpx)" % [name, middle, middle - half - ends])
				t.check(wreck != before, "%s: the wreck at %.1f is another than the one before it (%s)" % [name, middle, wreck])
				ends = middle + half
				before = wreck
				open_to_the_crowd = open_to_the_crowd.filter(func(offset: int) -> bool:
					var tile := segment.tile_rect().position + (Vector2i(0, offset) if horizontal else Vector2i(offset, 0))
					var at_its_middle := map.tile_to_world(tile) - starts
					return absf((at_its_middle.y if horizontal else at_its_middle.x) - middle) > half + 0.01)
			t.check(ends <= width + 0.01 and width - ends < 2.0 * Tuning.PLAYER_BODY_RADIUS,
					"%s: she does not fit between the last one and the wall (%.1f of %.1f)" % [name, ends, width])
			if lattice == Lattices.game():
				t.check(open_to_the_crowd.is_empty(), "%s: no walker finds a lane open past the row (tiles %s)"
						% [name, open_to_the_crowd])

## **What shuts a street leaves no strip of 28px across it, on a street of any width, and a whole
## scene stands once**: every hard seal as the day's pass sites it (`SealPlanner.seal_street()`),
## the escape's craters, which are the one picture of the escape no day has, and a closure's
## barrier, on a street of each width of `SpanningStreets`' lattices running either way. The fallen
## tree, the burst main, the works fence, the collapsed frontage and the crash are one picture
## across the whole street (`BodySpec.Span.WHOLE_STREET`), so each stands exactly one body whatever
## the street's width, where a reach written for the widest street and spread over a narrower would
## stand two scenes beside each other; the others are spread by their own reach. Hand-laid ground,
## since the case is the street's width and no seed lays a street of every width.
func _test_what_shuts_a_street_leaves_no_strip_across_a_street_of_any_width(t: TestRunner) -> void:
	var whole_scenes: Array[String] = ["fallen_tree", "car_accident", "burst_water_main", "works_fence",
			"collapsed_frontage"]
	var craters := SealPlanner.Candidate.new()
	craters.id = "the escape's craters"
	craters.strength = SealPlanner.Strength.HARD
	craters.def_ids = ["impact_crater"]
	var pictures := SealPlanner.candidates()
	pictures.append(craters)
	for lattice in SpanningStreets.lattices():
		var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice)
		var map := SpanningStreets.map_of(lattice)
		for horizontal: bool in [true, false]:
			var segment := SpanningStreets.street_of(lattice, horizontal)
			var section := segment.section()
			var name := "a street of %d tiles running %s" % [section.width(),
					"across the screen" if horizontal else "up it"]
			var checked := 0
			for candidate in pictures:
				if candidate.strength != SealPlanner.Strength.HARD:
					continue
				var seal := SealPlanner.seal_street(rows, map, segment, candidate, RouteSource.new(),
						{}, [] as Array[Vector2i], false)
				var bodies := seal.bodies()
				var gap := SpanningStreets.widest_gap(segment, SpanningStreets.reaches_of(map, segment, bodies))
				t.check(not bodies.is_empty() and gap < 28.0,
						"%s: the hard seal %s leaves no strip of 28px across it (%.0f of %d bodies)"
						% [name, candidate.id, gap, bodies.size()])
				if whole_scenes.has(candidate.def_ids[0]):
					t.check(bodies.size() == 1,
							"%s: %s is one scene across the street and stands one body (%d)"
							% [name, candidate.def_ids[0], bodies.size()])
				checked += 1
			t.check(checked >= 5, "%s: every hard seal was checked (%d)" % [name, checked])
			var barrier := RoadClosure.new(RoadClosure.Kind.ROADWORKS, segment)
			var mouth := barrier.mouth_rects()[0]
			var mouth_px := map.tile_rect_to_world(mouth).size
			var across_mouth := mouth_px.y if horizontal else mouth_px.x
			t.check(is_equal_approx(barrier.barrier_width(), across_mouth)
					and is_equal_approx(across_mouth, section.width_px()),
					"%s: a closure's barrier is as wide as its mouth, the street (%.0f of %.0f)"
					% [name, barrier.barrier_width(), section.width_px()])

## **A soft seal leaves the roadway of a street of any width open**: the strip between the two bodies of each soft
## pair as the day's pass sites it, read off their solid pieces. **No body of one reaches over the curb's line**, so
## the narrowest strip any pair leaves is the road, worked out by hand: what fills a sidewalk is as wide as it on either kind of
## street.
func _test_a_soft_seal_leaves_the_roadway_of_a_street_of_any_width(t: TestRunner) -> void:
	# Each lattice's narrowest strip, for its street running up and then for the one running across.
	var by_hand: Array[Array] = [
		[Lattices.square_tiles(), 64.0, 64.0],
		[Lattices.seven_up_six_across(8, 2), 96.0, 64.0],
		[Lattices.nine_up_eight_across(8, 2), 160.0, 128.0],
		[Lattices.the_players_streets(), 128.0, 96.0],
	]
	for row: Array in by_hand:
		var lattice: StreetLattice = row[0]
		var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice)
		var map := SpanningStreets.map_of(lattice)
		for horizontal: bool in [false, true]:
			var strip: float = row[2 if horizontal else 1]
			var segment := SpanningStreets.street_of(lattice, horizontal)
			var narrowest := INF
			var by := ""
			for candidate in SealPlanner.candidates():
				if candidate.strength != SealPlanner.Strength.SOFT:
					continue
				var seal := SealPlanner.seal_street(rows, map, segment, candidate, RouteSource.new(),
						{}, [] as Array[Vector2i], false)
				var left := SpanningStreets.widest_gap(segment,
						SpanningStreets.pieces_of(map, segment, seal.bodies()))
				if left < narrowest:
					narrowest = left
					by = candidate.id
			t.close_to(narrowest, strip, "a road of %.0fpx running %s: the narrowest strip a soft pair leaves (%s)"
					% [segment.section().road_px(), "across the screen" if horizontal else "up it", by])

## `fallen_tree`, `car_accident`, `burst_water_main`, `works_fence` and `collapsed_frontage` reach
## half the street (`BodySpec.Span.WHOLE_STREET`: 120px of a street of 240px, 144 of one of 288), so
## `StreetSpread.of_a_row()` places exactly one body spanning it edge to edge, rather than repeating the
## scene several times across the street. See each row's own class doc in `event_catalogue.gd`; the
## street of any width is `_test_what_shuts_a_street_leaves_no_strip_across_a_street_of_any_width()`.
func _test_whole_scene_hard_seals_place_a_single_body(t: TestRunner) -> void:
	var map := _maps[0]
	var segment := _first_real_segment(map)
	if not segment:
		return
	for id: String in ["fallen_tree", "car_accident", "burst_water_main", "works_fence",
			"collapsed_frontage"]:
		var def := Shipped.rows().by_id(id)
		t.check(def != null, "'%s' is a real catalogue row" % id)
		if not def:
			continue
		var positions := _hard_positions(map, segment, def)
		t.check(positions.size() == 1,
				"'%s' is one continuous scene, so it places exactly one body (got %d)"
				% [id, positions.size()])

## **A placed seal is a copy of its catalogue row drafted again, and it keeps the body.**
## `SealPlanner.sealed_variant` starts from `EventDef.redraft()`, which holds every part of the
## row, its body among them (a body holds `RefCounted`s, which a `Resource`'s copy could not
## store). Dropped, a crash falls back to one body spanning the street and **nothing fails**: it
## simply seals the gaps its picture shows, which is the defect this milestone exists to remove,
## wearing a green suite. Every other row has no parts to lose, so this is stated over the one that
## does, on the only path it is ever placed by.
func _test_a_placed_crash_keeps_its_two_car_bodies(t: TestRunner) -> void:
	var expected := Shipped.rows().by_id("car_accident").body().declared_pieces() \
			.size()
	var found := 0
	for map in _maps:
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			for plan in _seals_for(map, day):
				if plan.row_id() != "car_accident":
					continue
				found += 1
				t.check(plan.row().body().declared_pieces().size() == expected,
						"seed %d day %d: a placed crash still carries its %d car bodies (%d)"
						% [map.city_seed(), day, expected, plan.row().body().declared_pieces().size()])
				t.check(plan.ground_shape() != null,
						"seed %d day %d: and the band its field and picture are stated over"
						% [map.city_seed(), day])
	t.check(found > 0, "some day across the sweep sealed a street with a crash (%d)" % found)

## **A street a crash seals is held as shut by its noise, and no other hard seal's is** *(PLAYTEST-01 12: "block off
## all other roads with events that cause excitement overload")*: asked of the day's own plan, on day 2, whose route names
## a mouth for the crash, and on a later day, and of an authored seal.
func _test_a_crash_holds_its_street_as_shut_by_its_noise(t: TestRunner) -> void:
	var map := _maps[0]
	for day: int in [2, 5]:
		var held := HeldStreets.new()
		var plans := SealPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day), _tree_for(map, day), _seal_rng(map, day),
				{}, held, _tutorial_for(map, day))
		var by_noise := {}
		for plan in plans:
			if plan.row_id() == "car_accident":
				by_noise[map.street_network().segment_containing(map.world_to_tile(plan.placed_at())).key()] = true
		var answered := held.keys().filter(func(key: Vector3i) -> bool: return held.is_shut_by_noise(key))
		t.check(not by_noise.is_empty() and answered.size() == by_noise.size() and by_noise.has_all(answered)
				and held.size() > by_noise.size(),
				"day %d: of %d streets held for a hard seal, the %d with a crash are shut by its noise (%d)"
				% [day, held.size(), by_noise.size(), answered.size()])
	var street := SpanningStreets.street_of(Lattices.game(), true)
	for id: String in ["car_accident_seal", "burst_main_seal"]:
		var ground := SpanningStreets.map_of(Lattices.game())
		SealPlanner.seal_street(Shipped.rows(), ground, street, SealPlanner.candidate_named(id), RouteSource.new(), {},
				[] as Array[Vector2i], false).stand_whole(ground)
		t.check(ground.held_streets().is_for(street.key(), HeldStreets.Why.SEAL)
				and ground.held_streets().is_shut_by_noise(street.key()) == (id == "car_accident_seal"),
				"an authored %s holds its street, by its noise where it is the crash" % id)

## **The gap in a crash is a price, not a way through.** *(2026-09-12: "it should emanate an
## excitement field that prevents the player from walking past it".)* The body is the two cars, so
## the debris and the two pavements are walkable ground; what stands in the way instead is the
## field, and the promise is that squeezing through costs more than half the meter — the
## `Tuning.METER_MAX / 2` line `tests/crowd_rig.gd` draws between *expensive* and *fatal*, taken
## deliberately on the fatal side.
##
## **Walked, not asserted about the constant.** `EventCatalogue.CAR_ACCIDENT_INTENSITY` is set from
## `tests/probes/m118_crash_gap.gd`, which walks the same lines and prints them; this holds the
## thing that number was chosen for, so a change to the falloff shape, the radii or the parts fails
## here rather than passing a number back to itself. The **cheapest** open line is what it measures:
## a guarantee about a price is a guarantee about the price she can actually get.
##
## **And it is the same price on both kinds of street**: she walks across the band, so how wide the
## street is does not enter it, and the walk is the same steps on both.
func _test_squeezing_past_a_crash_costs_more_than_half_the_meter(t: TestRunner) -> void:
	# A drawn city, whose streets are open from end to end: on a generated one a cul-de-sac's wall may stand
	# in the street, and a wall muffles the crash on the lines behind it.
	var map := DrawnStreetMap.drawn(_CRASH_MAIN_ROAD)
	var crash := Shipped.rows().by_id("car_accident")
	var checked := 0
	var prices := PackedFloat32Array()
	for vertical: bool in [false, true]:
		var at := _middle_of_an_open_street(map, vertical)
		t.check(at != Vector2.INF, "the drawn city has a %s street" % ["east-west" if vertical else "north-south"])
		# The row as long as the street it stands on makes it, as a plan holds it (`EventPlan`).
		var fitted := crash.on_the_street_at(at)
		var instance := EventInstance.new()
		instance.setup(fitted, at, PackedVector2Array(), Vector2.RIGHT,
				EventSurroundings.new().reading(Shipped.rows()).on(map))
		# Past its own telegraph, so the field is the rate the row states rather than the damped one
		# a telegraph holds it to. Never added to the tree: `contribution_at()` is a pure query.
		instance.restore(EventSave.aged(10.0))
		t.check(instance.solid_axis() == (Vector2.DOWN if vertical else Vector2.RIGHT),
				"the rig stands on a %s street" % ["east-west" if vertical else "north-south"])
		var cheapest := INF
		var lanes := 0
		var offset := -fitted.obstructs_within() + Tuning.PLAYER_BODY_RADIUS
		while offset <= fitted.obstructs_within() - Tuning.PLAYER_BODY_RADIUS:
			if not _blocked_at(instance, offset):
				lanes += 1
				cheapest = minf(cheapest, _crash_pass_cost(instance, offset))
			offset += 2.0
		checked += lanes
		t.check(lanes > 0, "there is a gap to squeeze through at all (%d lines)" % lanes)
		t.check(cheapest > Tuning.METER_MAX / 2.0,
				("the cheapest way past a %s crash costs %.1f of a %d meter, past the half "
				+ "that separates expensive from fatal")
				% ["east-west" if vertical else "north-south", cheapest, int(Tuning.METER_MAX)])
		prices.append(cheapest)
		instance.free()
	t.check(checked > 0, "and there were lines to walk (%d)" % checked)
	t.check(absf(prices[0] - prices[1]) < 0.01,
			"the crash costs the same to squeeze past on both kinds of street (%.3f up, %.3f across)"
			% [prices[0], prices[1]])

## The middle of the first street of `map` that runs across the screen (`across`) or up it and is not the main road,
## in the world, or `INF` for none: the middle of its own ground both ways, as a seal stands on it.
func _middle_of_an_open_street(map: CityMap, across: bool) -> Vector2:
	for segment in map.street_network().segments():
		if segment.horizontal == across and map.has_street(segment.key()) \
				and not map.main_road_has_any_of(ShutGround.disc(map.tile_rect_to_world(segment.tile_rect()).get_center(), 1.0).tiles_within(map.grid())):
			return map.tile_rect_to_world(segment.tile_rect()).get_center()
	return Vector2.INF

## One step of the walk past a crash, in seconds.
const CRASH_WALK_STEP := 1.0 / 60.0

## Whether her centre may stand `offset` along the scene's own spread axis, clear of every car by
## her own body radius.
func _blocked_at(instance: EventInstance, offset: float) -> bool:
	var vertical := instance.solid_axis() == Vector2.DOWN
	for piece in instance.standing_pieces():
		var delta := piece.center() - instance.global_position
		var along: float = delta.y if vertical else delta.x
		var shape := piece.ground_shape()
		var half := shape.reach()
		if shape.is_rect():
			half = shape.rect_half_extents().y if vertical else shape.rect_half_extents().x
		if absf(offset - along) < half + Tuning.PLAYER_BODY_RADIUS:
			return true
	return false

## What one straight crossing of the sealed street at `offset` puts on the meter: the crash's field
## less the walking decay, integrated at `WALK_SPEED` from 8px outside where it is heard
## (`EventDef.heard_within()`) to as far outside it again. Not from the row's whole reach
## (`EventDef.field_reach()`), which counts half the street's width although the line crosses the
## band: the walk prices the crash, and not the quiet ground a wider street would add to it.
## The same arithmetic `tests/crowd_rig.gd` prices a main-road crossing with.
func _crash_pass_cost(instance: EventInstance, offset: float) -> float:
	var step := CRASH_WALK_STEP
	var vertical := instance.solid_axis() == Vector2.DOWN
	var across := Vector2.RIGHT if vertical else Vector2.DOWN
	var along := Vector2.DOWN if vertical else Vector2.RIGHT
	var reach: float = instance.row().heard_within() + 8.0
	var walker: Vector2 = instance.global_position + along * offset - across * reach
	var paid := 0.0
	var travelled := 0.0
	while travelled < reach * 2.0:
		walker += across * Tuning.WALK_SPEED * step
		travelled += Tuning.WALK_SPEED * step
		paid += (instance.source().contribution_at(walker) - Tuning.EXCITEMENT_DECAY_WALKING) * step
	return paid

# ------------------------------------------------------------------ street trees ---

## **A seal never stands in a street tree** — `docs/CITY.md`, "Street trees". A seal does not go
## through `RowGround.tiles_for()`, because `plan_day` puts one on every off-tree street
## whether or not the catalogue would have been offered that tile, so the refusal lives in
## `SealPlanner._seal_along_tile` instead and this is what holds it. Stated over a whole run of
## days rather than one, since which street gets which picture is a daily roll.
##
## A parked vehicle is asked for the whole ground it lies on as well as for its tile, since it is several tiles long.
##
## `fallen_tree` is excluded by name and checked by the test below instead: it is the one body in
## the game that stands **on** a pit.
func _test_no_seal_body_stands_in_a_street_tree(t: TestRunner) -> void:
	var checked := 0
	var vehicles := 0
	for map in _maps:
		var trees := map.fixtures().refused_tiles()
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			for plan in _seals_for(map, day):
				if plan.row_id() == "fallen_tree":
					continue
				checked += 1
				var tile := map.world_to_tile(plan.placed_at())
				t.check(not trees.has(tile),
						"seed %d day %d: seal '%s' stands in a street tree at %s"
						% [map.city_seed(), day, plan.row_id(), tile])
				if plan.stands_on_its_ground():
					vehicles += 1
					t.check(not map.fixtures().has_a_pit_under(plan.shut_ground().box()),
							"seed %d day %d: the seal's '%s' at %s lies over no tree's pit"
							% [map.city_seed(), day, plan.row_id(), tile])
	t.check(checked > 0 and vehicles > 0,
			"there were seal bodies to check (%d, %d of them parked vehicles)" % [checked, vehicles])

## **No vehicle a seal stands shuts the power station's door**, where the neighbor goes in to work every morning
## (minty-hedgehog #449). The door lies at the middle of its street, where a seal stands first, and a parked vehicle or a
## row of burnt-out cars there covers both its tiles. On a drawn city with the station on it, its door's street alone is
## sealed, by `DOOR_DRAWS` draws of a day that offers the delivery van, the moving van and the burnt-out car: it is sealed
## every time, each vehicle leaves her a tile of the door's to stand on, and none reaches over the crossing street
## instead. The vans and the wrecks still stand there, and the moving van, which has no room beside the door, never.
func _test_no_vehicle_of_a_seal_stands_across_the_power_stations_door(t: TestRunner) -> void:
	var map := DrawnStreetMap.with_a_station(8, Vector2i(3, 5), Rect2i(5, 6, 2, 1))
	var street := map.power_station_door_street()
	var others := {}
	for segment in map.street_network().segments():
		if segment.key() != street.key():
			others[segment.key()] = true
	var along := map.tile_rect_to_world(street.tile_rect())
	var unsealed := 0
	var vehicles := {}
	for draw in DOOR_DRAWS:
		var rng := RandomNumberGenerator.new()
		rng.seed = draw
		var bodies := SealPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(DOOR_DAY), RouteSource.new(), rng, others)
		if bodies.is_empty():
			unsealed += 1
		for body in bodies:
			if not body.shuts_a_rectangle():
				continue
			vehicles[body.row_id()] = true
			var open := 0
			for tile in map.rect_tiles(map.power_station_door_tiles()):
				if not body.shut_ground().is_within(map.tile_to_world(tile), Tuning.PLAYER_BODY_RADIUS):
					open += 1
			var box := body.shut_ground().box()
			t.check(open > 0 and box.position.x >= along.position.x and box.end.x <= along.end.x,
					"draw %d: the seal's '%s' at %s leaves a tile of the station's door (%d) and stays in its street"
					% [draw, body.row_id(), map.world_to_tile(body.placed_at()), open])
	t.check(unsealed == 0, "the station's street is sealed by every draw (%d of %d not)" % [unsealed, DOOR_DRAWS])
	t.check(vehicles.has("delivery_van") and vehicles.has("burnt_out_car") and not vehicles.has("moving_van"),
			"the delivery van and the burnt-out car stand there and the moving van does not (%s)" % [vehicles.keys()])

## **No seal stands over a building**, with its body or with the ground its picture is drawn over
## (`tests/seal_reach_rig.gd`'s measure). *(Inbox #785 in minty-lemur, 2026-10-18: "I saw wood on the roof for
## example")* A street's cross-section ends at the buildings either side, so a hard seal's outer
## pieces stand flush with its edges (`StreetSpread.of_a_row()`); the barricade, wider than
## half a share of the street, is the row that reached over them. Every seal of every day, on every
## map.
func _test_no_seal_reaches_over_a_building(t: TestRunner) -> void:
	var checked := 0
	var barricades := 0
	for map in _maps:
		var ground := WalkGround.new(map)
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			for plan in _seals_for(map, day):
				checked += 1
				if plan.row_id() == "barricade":
					barricades += 1
				var body := Reach.body_overhang(map, ground, plan)
				var drawn := Reach.drawing_overhang(map, plan)
				t.check(body <= 0.5 and drawn <= 0.5,
						"seed %d day %d: seal '%s' at %s keeps off the buildings (body %.1fpx, drawing %.1fpx over)"
						% [map.city_seed(), day, plan.row_id(), map.world_to_tile(plan.placed_at()), body,
						drawn])
	t.check(checked > 0 and barricades > 0,
			"there were seals to ask about (%d, %d of them barricade pieces)" % [checked, barricades])

## *(2026-09-11, the player: "fallen trees should only be possible on streets with trees and one
## spot should be empty (the fallen tree's spot)".)* Two halves, and the second is what makes the
## first worth having: the seal is **offered** only on a street `StreetTrees` planted — a gate, not
## a weight — and the tree it puts in the road takes one of that street's own pits, which is empty
## for the day.
##
## Exactly one pit of the street, and the seal's own scene covers it: a fallen tree that emptied
## two pits would be two trees, and one that emptied a pit the scene does not reach would be a tree
## that fell somewhere she cannot see. The seal is one body spanning the whole carriageway
## (`_test_whole_scene_hard_seals_place_a_single_body`), so its position is the middle of the road
## and the pit is at the kerb — "covers it" is measured against the body's own
## `obstructs_within()`, not against the tile it stands on.
## Not routed through `_seals_for`'s cache: `map.is_tree_pit_emptied()` below reads the map's own
## live per-day bookkeeping, which only matches the day this loop is on when the plan was *just*
## made for it — a cached plan from earlier in the suite answers for a pit some other day's
## planning (and repainting) has since moved on from.
func _test_a_fallen_tree_seal_only_seals_a_tree_lined_street(t: TestRunner) -> void:
	var found := 0
	var reach := Shipped.rows().by_id("fallen_tree").obstructs_within()
	for map in _maps:
		var lined := map.fixtures().streets_with(Fixture.Kind.STREET_TREE)
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			_repaint_for(map, day)
			var tree := RouteTree.for_day(map, day, _tutorial_for(map, day))
			var planned := SealPlanner.plan_day(Shipped.rows(), map,
					DaySpec.for_day(day), tree, _seal_rng(map, day),
					{}, null, _tutorial_for(map, day))
			var felled := {}
			for plan in planned:
				if plan.row_id() != "fallen_tree":
					continue
				found += 1
				var tile := map.world_to_tile(plan.placed_at())
				var segment := map.street_network().segment_containing(tile)
				t.check(segment != null and lined.has(segment.key()),
						"seed %d day %d: a fallen tree seals %s, which has no trees on it"
						% [map.city_seed(), day, tile])
				if segment:
					felled[segment.key()] = plan.placed_at()
			for key: Vector3i in felled:
				var at: Vector2 = felled[key]
				var empty := 0
				for pit in map.fixtures().of_kind(Fixture.Kind.STREET_TREE):
					if pit.street() != key or not map.is_tree_pit_emptied(pit.tile()):
						continue
					empty += 1
					t.check(pit.place().distance_to(at) <= reach,
							"seed %d day %d: the empty pit at %s is %.0fpx from the fallen tree, "
							% [map.city_seed(), day, pit.tile(), pit.place().distance_to(at)]
							+ "outside its own %.0fpx scene" % reach)
				t.check(empty == 1,
						"seed %d day %d: street %s has %d empty pits, want exactly the one the tree fell from"
						% [map.city_seed(), day, key, empty])
	t.check(found > 0, "some day across the sweep felled a tree across a street (%d)" % found)

# --------------------------------------------------------------------------- M129 ---

## **A catalogue row's placement sees a seal or the region wall already reaching a route
## junction.** Before this, `EventScheduler.build_day`'s own three candidate-loop rules
## (the line rule, `RouteLineRule`, among them) only ever asked a new candidate about *other
## catalogue rows*: `SealPlanner.plan_day` and `RegionPlanner.plan_day` both run before
## `build_day`, so their bodies were never in the `already` array the rules check against, and a
## seal or the wall reaching a crossing from one street out (`docs/DECISIONS.md`, M129, "the four
## rules": *"the seals `SealPlanner` places before the scheduler runs reach crossings the rules
## never see, the same question one step out"*) was invisible to the very rule written to keep a
## route junction open. `build_day`'s `standing` argument threads the day's seals and the region
## wall's own bodies into the three rules — not into `StreetInvalidation.room_around()`'s spacing, which stays asked
## of the catalogue's own rows alone — see `EventScheduler.build_day()`'s own doc.
##
## **What this proves.** Once `build_day` is handed `standing` the way `EventManager.start_day`
## already does, every row **it places** leaves every route junction it reaches still open
## beside the day's seals and the region wall, asked the exact question
## `RouteLineRule`'s flood implies at a junction, over the day's whole final set
## rather than only each row's own insertion moment: sound because nothing after insertion ever
## *adds* obstruction at a junction (no pass removes or moves a placed row, and every body any
## phase places is asked the same route rules), so a junction the rule kept open at every insertion is open in the finished set
## too, however the finished set is re-asked.
##
## **Checked against `main`'s own scheduler, not only asserted here.** With `standing` accepted by
## `build_day` but not yet threaded into the three rules — the placement code this branch changes,
## reverted, `standing`'s own reachability use elsewhere left alone — this assertion fails, on
## catalogue rows only (`cafe_tables`, `ice_cream_van`, `busker`, `market_stall`, `leaf_blower`),
## never on a seal or a wall body: the gap this test guards is real and this test catches it. With
## the fix, zero failures.
##
## **Checked over `rows` — `build_day`'s own output — and not over `standing` itself.** A seal or
## a wall body is never asked this question at its own placement, on either side of this branch:
## `SealPlanner.plan_day` and `RegionPlanner.plan_day` do not ask the day's rules for their own
## bodies at all — a seal and the region wall are structure, placed to close a street by design
## (`SealPlanner`'s own class doc: *"the corridor … is the day's only free way through;
## everything else in the lattice is closed"*; `RegionPlanner`'s: *"there is no case where the
## wall makes a route worse"*, stated over reachability) — and this branch does not change that.
## Two boundary walls meeting at the same junction, or a seal standing where a wall's mouth also
## reaches, can still close a junction between them, which is a fact about the wall's and the
## seals' own placement rather than about the catalogue's — found by widening exactly this test's
## own assertion to cover `standing` as well as `rows`: every failure it turned up was a
## `roadblock` wall body reaching a junction alongside another wall or a seal, never a catalogue
## row. That combination is `tests/probes/m129_zero_cost_line.gd`'s own to measure and
## `docs/TODO.md`'s to carry forward, not this test's to assert against.
##
## **What it does not prove**: whether a zero-cost line exists end to end — that is the probe's
## own question, over the sidewalk and the pacing rules too, not only the junction one, and over
## whether a walk actually connects rather than whether each junction locally does.
func _test_the_catalogue_sees_a_seal_at_a_route_junction(t: TestRunner) -> void:
	var checked := 0
	for map in _maps:
		for day: int in [1, 5, 9, 13]:
			_repaint_for(map, day)
			var tree := RouteTree.for_day(map, day, _tutorial_for(map, day))
			var region_plan := RegionPlanner.plan_day(Shipped.rows(), map,
					DaySpec.for_day(day), tree)
			var closure_rng := RandomNumberGenerator.new()
			closure_rng.seed = hash("closures:%d:%d" % [map.city_seed(), day])
			var closures := ClosurePlanner.plan_day(Shipped.rows(), map,
					DaySpec.for_day(day), closure_rng, tree, region_plan)
			map.close_streets(closures)
			map.clear_day_holds()
			for closure in closures:
				map.hold_segment(closure.street_key(), HeldStreets.Why.CLOSURE)
			for segment in region_plan.wall_segments():
				map.hold_segment(segment.key(), HeldStreets.Why.WALL)
			for segment in region_plan.door_segments():
				map.hold_segment(segment.key(), HeldStreets.Why.DOOR)
			for segment in map.street_network().around_blocks(Rect2i(map.home_block_coordinate(), Vector2i.ONE)):
				map.hold_segment(segment.key(), HeldStreets.Why.HOME)
			var boundary := {}
			for segment in region_plan.wall_segments():
				boundary[segment.key()] = true
			for segment in region_plan.door_segments():
				boundary[segment.key()] = true
			for rect in region_plan.walled_alleys():
				boundary[rect.position] = true
			var seals := SealPlanner.plan_day(Shipped.rows(), map,
					DaySpec.for_day(day), tree, _seal_rng(map, day), boundary,
					map.held_streets(), _tutorial_for(map, day))
			var standing: Array[EventPlan] = []
			standing.append_array(seals)
			standing.append_array(region_plan.wall_plans())

			var no_one_shots: Array[String] = []
			var no_scars: Array[Dictionary] = []
			var no_calm: Array[Vector2i] = []
			var events_rng := RandomNumberGenerator.new()
			events_rng.seed = hash("events:%d:%d" % [map.city_seed(), day])
			var rows := GameDawn.of(DaySpec.for_day(day), events_rng, map) \
					.masts(_masts_of(map)).calm(CalmAreas.of(map, no_calm)) \
					.spent(no_one_shots).scars(no_scars).on(tree).standing(standing) \
					.plan().placements()

			var corridor := Corridor.of(tree)
			# The background every row is checked against: the day's own final set beside the
			# seals and the wall — everything `standing` stands for plus everything `build_day`
			# placed with it in view — of which what counts against a line is what a crossing's
			# ground is taken by.
			var everything: Array[EventPlan] = rows.duplicate()
			everything.append_array(standing)
			var counted: Array[EventPlan] = []
			for plan: EventPlan in everything:
				if plan.counts_against_the_line():
					counted.append(plan)
			for junction in corridor.route_junctions():
				var box := Lattices.game().box_rect(junction)
				var world := map.tile_rect_to_world(box)
				var here: Array[EventPlan] = []
				var a_row_reaches := false
				for plan in counted:
					if plan.distance_from(world.get_center()) \
							> plan.line_reach() + world.size.length() * 0.5:
						continue
					here.append(plan)
					a_row_reaches = a_row_reaches or plan in rows
				# Only a crossing a catalogue row reaches is asked: a seal or a wall body is never
				# asked at its own placement (see above).
				if not a_row_reaches:
					continue
				# And only a crossing a route cell stands in: the corridor's list also names the far
				# end of a street a route leaves by an alley or a park cut short of it, which the rule
				# leaves be (`RouteLineGround`).
				if not _crossed_by_a_route(corridor, box):
					continue
				checked += 1
				t.check(_the_crossing_is_walkable(map, corridor, junction, box, here),
						("seed %d day %d: a route junction at %s is left closed beside the " +
						"day's own seals and the region wall (covered by %s)")
						% [map.city_seed(), day, junction, _ids_of(here)])
	t.check(checked > 0, "there were route junctions a catalogue row reaches to check (%d)"
			% checked)

## The ids of the rows in `rows`, for a failure message.
func _ids_of(rows: Array[EventPlan]) -> String:
	var ids := {}
	for plan in rows:
		ids[plan.row_id()] = true
	return ", ".join(PackedStringArray(ids.keys()))

## Whether a route cell stands in `box`.
func _crossed_by_a_route(corridor: Corridor, box: Rect2i) -> bool:
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			if corridor.carries_a_route(Vector2i(x, y)):
				return true
	return false

## Whether a route cell stands on the street leaving the box of `junction` in the direction `step`, in the row of
## tiles touching the box.
func _street_is_walked_to(corridor: Corridor, junction: Vector2i, step: Vector2i) -> bool:
	var unit := Vector2i(signi(step.x), signi(step.y))
	for edge in Lattices.box_edge(junction, step):
		if corridor.carries_a_route(edge + unit):
			return true
	return false

## Whether a line can still cross the junction box `box` of `junction`: take every row's reach off
## the box and ask whether what is left joins every route street that meets it, and has somewhere
## free in it. The test's own statement of the rule `EventScheduler` refuses a candidate by, and
## the same one `test_events_placement.gd` states: the scheduler's asker is private, and what it
## answers is the finished day's, which both ask of the rows that are down.
##
## Both halves matter. A box with somewhere free left in it is not a crossing if the free ground is
## a corner cut off from the streets, and a box whose two arms are each free is not a crossing if
## nothing joins them, which is why this is a flood fill rather than a count.
func _the_crossing_is_walkable(map: CityMap, corridor: Corridor, junction: Vector2i, box: Rect2i,
		rows: Array[EventPlan]) -> bool:
	var free := {}
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var tile := Vector2i(x, y)
			if not map.is_open(tile):
				continue
			var taken := false
			for plan in rows:
				if plan.denies(map.tile_to_world(tile), plan.line_reach()):
					taken = true
					break
			if not taken:
				free[tile] = true
	if free.is_empty():
		return false
	var arms: Array = []
	for segment in map.street_network().at_junction(junction):
		if corridor.depth(segment.tile_rect().position) != 0:
			continue
		var step := segment.other_end(junction) - junction
		if not _street_is_walked_to(corridor, junction, step):
			continue
		var open_here: Array[Vector2i] = []
		for tile in Lattices.box_edge(junction, step):
			if free.has(tile):
				open_here.append(tile)
		if open_here.is_empty():
			return false
		arms.append(open_here)
	if arms.size() < 2:
		return true
	var reached := {}
	var queue: Array[Vector2i] = []
	for tile: Vector2i in arms[0]:
		reached[tile] = true
		queue.append(tile)
	var head := 0
	while head < queue.size():
		var at: Vector2i = queue[head]
		head += 1
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = at + step
			if free.has(next) and not reached.has(next):
				reached[next] = true
				queue.append(next)
	for i in range(1, arms.size()):
		var joined := false
		for tile: Vector2i in arms[i]:
			if reached.has(tile):
				joined = true
				break
		if not joined:
			return false
	return true

## **Nothing but its barriers shuts a closed street, and closing it changes no other street's seal** (PLAYTEST-49, "inside fully
## blocked streets (eg tree) restaurants etc can still spawn which is silly"). Every tenth street the day seals is closed, on a day
## with the region wall, on one without and on a day she walks a tutorial route, whose mouths are sealed by a rule of their own.
func _test_a_closed_street_has_no_seal_and_every_other_keeps_its_own(t: TestRunner) -> void:
	for map: CityMap in _maps:
		for day: int in [1, 3, 9]:
			_repaint_for(map, day)
			var spec := DaySpec.for_day(day)
			var walk := _tutorial_for(map, day)
			var tree := RouteTree.for_day(map, day, walk)
			var plain := SealPlanner.plan_day(Shipped.rows(), map, spec, tree, _seal_rng(map, day), {}, null, walk)
			var streets := {}
			for n in range(0, plain.size(), 10):
				var segment := map.street_network().segment_containing(map.world_to_tile(plain[n].placed_at()))
				if segment != null:
					streets[segment.key()] = true
			for key: Vector3i in streets:
				map.hold_segment(key, HeldStreets.Why.CLOSURE)
			var left := SealPlanner.plan_day(Shipped.rows(), map, spec, tree, _seal_rng(map, day), {}, null, walk)
			map.clear_day_holds()
			t.check(not streets.is_empty() and _off(map, left, streets) == _off(map, left, {}),
					"day %d: nothing stands on any of the %d closed streets" % [day, streets.size()])
			t.check(_off(map, left, streets) == _off(map, plain, streets), "day %d: every other street has the seal it had" % day)

## Which bodies of `seals` stand where, leaving out those on `streets`.
func _off(map: CityMap, seals: Array[EventPlan], streets: Dictionary) -> Array[String]:
	var said: Array[String] = []
	for body in seals:
		var segment := map.street_network().segment_containing(map.world_to_tile(body.placed_at()))
		if segment == null or not streets.has(segment.key()):
			said.append("%s %s" % [body.row_id(), body.placed_at()])
	return said

# ------------------------------------------------------------- the tutorial route ---

## The seals of a tutorial day (`day` 1 or 2, `tutorial` the route it walks) and every plan they need,
## planned fresh in the order the dawn plans them (the tree with the route, the region plan, the
## closures, the seals) so `CityMap.soft_sealed_tiles()` and `closed_tile_set()` hold that day's and
## nobody else's when the caller reads them; `spent` the calm areas she settled in before, handed over
## as `DayDirector` hands them. The caller puts the map's closures back with `close_streets([])`.
func _plan_tutorial_day(map: CityMap, day: int, tutorial: TutorialRoute,
		spent: Array[Vector2i] = []) -> Array[EventPlan]:
	map.set_spent_calm(spent)
	_repaint_for(map, day)
	var spec := DaySpec.for_day(day)
	var tree := RouteTree.for_day(map, day, tutorial)
	var region_plan := RegionPlanner.plan_day(Shipped.rows(), map, spec, tree)
	var closure_rng := RandomNumberGenerator.new()
	closure_rng.seed = hash("closures:%d:%d" % [map.city_seed(), day])
	map.close_streets(ClosurePlanner.plan_day(Shipped.rows(), map, spec, closure_rng,
			tree, region_plan))
	return SealPlanner.plan_day(Shipped.rows(), map, spec, tree, _seal_rng(map, day),
			{}, null, tutorial, [] as Array[EventPlan], [] as Array[EventPlan], _windows_on(map))

## Where along its street a tile stands, on the street's own along axis.
func _along(segment: StreetNetwork.Segment, tile: Vector2i) -> int:
	return tile.x if segment.horizontal else tile.y

## The seal bodies on `segment` she meets within half its length of its `at_a` mouth: with her own body before one, her
## middle gets no further in than that.
func _bodies_at_mouth(map: CityMap, seals: Array[EventPlan], segment: StreetNetwork.Segment,
		at_a: bool) -> Array[EventPlan]:
	var found: Array[EventPlan] = []
	var street := map.tile_rect_to_world(segment.tile_rect())
	for plan in seals:
		if not street.has_point(plan.placed_at()):
			continue
		var box := plan.shut_ground().box()
		var gap := box.position - street.position if at_a else street.end - box.end
		var long := street.size.x if segment.horizontal else street.size.y
		if (gap.x if segment.horizontal else gap.y) <= long * 0.5 + Tuning.PLAYER_BODY_RADIUS:
			found.append(plan)
	return found

## The player's ask for day 1, past the tutorial route's first block: every side street sealed,
## both its sidewalks blocked and the street open *(gentle-owl #1253, the player: "doesn't have to
## be a full hard seal -- street can be open -- just both sidewalks need to be blocked")*. Each
## side street's mouth on the route carries a whole soft pair (never thinned, never the delivery
## van or the moving van, the rows of lessons (2) and (4), nor a pair reaching past one sidewalk lane across her line, such as the
## café tables, which can refuse a lesson's tiles), or across a precinct the burst water main,
## standing far enough in that no body, with her own beside it, reaches the route's junction box.
func _test_day_one_seals_each_side_street_at_its_mouth(t: TestRunner) -> void:
	_ask_each_mouth_of_a_tutorial_day(t, 1)

## **Day 2's route is closed at its mouths as day 1's is** (the day-2 route hands the planner the same
## mouths of its five streets): each side street off it carries the same whole soft pair, but the mouth
## the route names a picture for, which the next case asks.
func _test_day_two_seals_each_side_street_at_its_mouth(t: TestRunner) -> void:
	_ask_each_mouth_of_a_tutorial_day(t, 2)

func _ask_each_mouth_of_a_tutorial_day(t: TestRunner, day: int) -> void:
	var mouths := 0
	var lesson_vans: Array[String] = [TutorialLessons.SHUTS_HER_FIRST_SIDEWALK, TutorialLessons.SHUTS_HER_SIDEWALK]
	for map in _maps:
		var tutorial := _tutorial_for(map, day)
		t.check(tutorial != null, "seed %d: day %d has a tutorial route" % [map.city_seed(), day])
		if not tutorial:
			continue
		var seals := _plan_tutorial_day(map, day, tutorial)
		map.close_streets([] as Array[RoadClosure])
		for mouth in tutorial.side_street_mouths():
			var segment: StreetNetwork.Segment = mouth[0]
			var at_a: bool = mouth[1]
			if tutorial.named_mouths().has(TutorialRoute.mouth_key(segment, at_a)):
				continue
			mouths += 1
			var bodies := _bodies_at_mouth(map, seals, segment, at_a)
			var junction := segment.a if at_a else segment.b
			var box := map.tile_rect_to_world(Lattices.game().box_rect(junction))
			t.check(not TutorialRoute.is_a_precinct(map, segment),
					"seed %d: side street %s of the laid route is not a precinct" % [map.city_seed(),
					segment.key()])
			var shut := {}
			for plan in bodies:
				var tile := map.world_to_tile(plan.placed_at()) - segment.tile_rect().position
				shut[(tile.y if segment.horizontal else tile.x) < segment.section().road_start()] = true
			t.check(shut.size() == 2,
					"seed %d: side street %s has a thing on either sidewalk at its mouth (%d bodies)"
					% [map.city_seed(), segment.key(), bodies.size()])
			for plan in bodies:
				t.check(not plan.row_id() in lesson_vans,
						"seed %d: no side street of the route is sealed with a lesson's own van (%s, %s)"
						% [map.city_seed(), plan.row_id(), segment.key()])
				t.check(plan.line_reach() <= Lattices.game().nearest_far_lane_px(),
						"seed %d: the %s at %s's mouth reaches %.0fpx across her line, no more "
						% [map.city_seed(), plan.row_id(), segment.key(), plan.line_reach()]
						+ "than a lane, so it cannot refuse a lesson's tiles")
				var at := plan.body_at()
				var nearest := Vector2(clampf(at.x, box.position.x, box.end.x),
						clampf(at.y, box.position.y, box.end.y))
				t.check(not plan.shut_ground().is_within(nearest, Tuning.PLAYER_BODY_RADIUS - 0.5),
						"seed %d: the %s at %s's mouth keeps out of the route's junction box"
						% [map.city_seed(), plan.row_id(), segment.key()])
	t.check(mouths > 0, "there were side streets off day %d's tutorial route to ask (%d)" % [day, mouths])

## **The loud car accident stands in the mouth straight on at the bend** (the mouth day 2's route names a
## picture for, `TutorialRoute.named_mouths()`), and in no other mouth of the route: where it stands, the
## junction box and her line through it are clear of the crash's field (no box tile centre within the
## row's `heard_within()` of a body, along the street), no body with hers beside it reaches a cell the day's
## tree carries, and it stands on the mouth's half of the street, the route's kept ground. A guard that
## some city stood it, so a day that never stood it does not pass for one that did.
func _test_day_two_stands_the_crash_in_the_mouth_straight_on_at_the_bend(t: TestRunner) -> void:
	var stood := 0
	for map in _maps:
		stood += _ask_the_named_mouth_of_day_two(t, map)
	t.check(stood > 0, "the crash stands in the named mouth on some city (%d of %d)" % [stood, _maps.size()])

## Plans day 2 on `map` and asks of its named mouth, where the crash stands, the field, walk and
## kept-ground questions above, that no other mouth carries it, and that the run log says a refused tile
## only where the crash does not stand. Answers how many of the route's named mouths carried the crash.
func _ask_the_named_mouth_of_day_two(t: TestRunner, map: CityMap) -> int:
	var route := _tutorial_for(map, 2)
	t.check(route != null, "seed %d: day 2 has a tutorial route" % map.city_seed())
	if route == null:
		return 0
	var seals := _plan_tutorial_day(map, 2, route)
	var tree := RouteTree.for_day(map, 2, route)
	map.close_streets([] as Array[RoadClosure])
	var named := route.named_mouths()
	t.check(named.size() == 1, "seed %d: day 2's route names one mouth (%d)" % [map.city_seed(), named.size()])
	var crash := Shipped.rows().by_id("car_accident")
	var carrying := 0
	for mouth in route.side_street_mouths():
		var segment: StreetNetwork.Segment = mouth[0]
		var at_a: bool = mouth[1]
		var key := TutorialRoute.mouth_key(segment, at_a)
		var crashes := 0
		var bodies := _bodies_at_mouth(map, seals, segment, at_a)
		for body in bodies:
			crashes += 1 if body.row_id() == crash.id() else 0
		if not named.has(key):
			t.check(crashes == 0, "seed %d: no mouth the route does not name carries the crash (%s)"
					% [map.city_seed(), segment.key()])
			continue
		carrying += 1 if crashes > 0 else 0
		if crashes == 0:
			continue
		var junction := segment.a if at_a else segment.b
		var box := map.rect_tiles(Lattices.game().box_rect(junction))
		for body in bodies:
			var at := body.body_at()
			for tile in box:
				var offset := map.tile_to_world(tile) - at
				t.check(absf(offset.x if segment.horizontal else offset.y) > crash.heard_within(),
						"seed %d: the bend's box tile %s is outside the crash's field along the street"
						% [map.city_seed(), tile])
			var reach := body.blocking_radius() + Tuning.PLAYER_BODY_RADIUS
			var tiles := int(ceil(reach / Tuning.TILE_SIZE))
			var centre := map.world_to_tile(at)
			for y in range(centre.y - tiles, centre.y + tiles + 1):
				for x in range(centre.x - tiles, centre.x + tiles + 1):
					var tile := Vector2i(x, y)
					if map.tile_to_world(tile).distance_to(at) <= reach:
						t.check(not tree.carries_a_route(tile),
								"seed %d: a crash body, with her own beside it, reaches no cell the tree carries (%s)"
								% [map.city_seed(), tile])
			t.check(route.kept_ground().has(map.world_to_tile(at)),
					"seed %d: the crash stands on the route's kept ground" % map.city_seed())
	var notes := SealPlanner.named_mouth_notes(map, seals, route, 2)
	t.check(notes.size() == (0 if carrying > 0 else 1) and (carrying > 0 or notes[0].contains("refused")),
			"seed %d: the run log says a named picture was refused its tile, and only then (%s)"
			% [map.city_seed(), notes])
	return carrying

## The drawn city of the case where a street tree stands across the crash's tile: the main road on
## corridor 8, day 2's walk laid by hand (`_second_walk()`) along street `(2, 5, 0)` and on down
## `(3, 5, 1)`, so that the street `(3, 5, 0)`, straight on at the bend, is the mouth the walk names the loud
## crash for, and one tree on that street's kerb, on the crash's tile.
const _CRASH_MAIN_ROAD := 8
const _CRASH_BEND := Vector2i(3, 5)

## Day 2's walk, laid by hand on `map` (`TutorialRoute.new()`) with the layout day 2 has
## (`TutorialLessons.layout_for()`): the first street runs east into the bend and the second turns south
## from it, so the street straight on at junction 1 names the loud crash.
func _second_walk(map: CityMap) -> TutorialRoute:
	var network := map.street_network()
	var streets: Array[StreetNetwork.Segment] = [network.by_key(Vector3i(2, 5, 0)),
			network.by_key(Vector3i(3, 5, 1))]
	var junctions: Array[Vector2i] = [Vector2i(2, 5), _CRASH_BEND, Vector2i(3, 6)]
	return TutorialRoute.new(map, network.by_key(Vector3i(1, 5, 0)), streets, junctions,
			Vector2i.ZERO, Rect2i(), null, [] as Array[StreetNetwork.Segment], Rect2i(),
			TutorialLessons.layout_for(DaySpec.TutorialWalk.SECOND))

## **A street tree across the crash's tile leaves its mouth a whole soft pair**, never a narrower picture
## and never the tile stepped past the tree: on the drawn city, whose named mouth has a tree on the
## crash's tile (a guard that it does), the mouth takes the rolled pair, and the run log says so.
func _test_a_tree_across_the_crash_tile_leaves_the_mouth_a_soft_pair(t: TestRunner) -> void:
	var probe := DrawnStreetMap.drawn(_CRASH_MAIN_ROAD)
	var mouth := probe.street_network().by_key(Vector3i(_CRASH_BEND.x, _CRASH_BEND.y, 0))
	# The tile the planner stands the crash on: past its field along the street and past its bodies and
	# hers as long as this street makes them (`SealPlanner._seal_a_named_mouth()`).
	var crash := Shipped.rows().by_id("car_accident")
	var fitted := crash.on_the_street_at(probe.tile_rect_to_world(mouth.tile_rect()).get_center())
	var steps := maxi(ceili(crash.heard_within() / float(Tuning.TILE_SIZE) - 0.5),
			ceili((fitted.obstructs_within() + Tuning.PLAYER_BODY_RADIUS) / float(Tuning.TILE_SIZE) - 0.5))
	var crash_tile := Vector2i(mouth.mouth_rect(true).position.x + steps, mouth.tile_rect().position.y + 1)
	var tree: Array[Vector2i] = [crash_tile]
	var map := DrawnStreetMap.drawn(_CRASH_MAIN_ROAD, tree)
	var route := _second_walk(map)
	t.check(map.fixtures().refused_tiles().has(crash_tile),
			"a street tree stands across the crash's tile in the named mouth")
	t.check(route.named_mouths().size() == 1, "day 2's walk names one mouth (%d)" % route.named_mouths().size())
	var walk := FakeRouteTree.new(map)
	var route_streets: Array[Vector3i] = []
	var carried: Array[Vector2i] = []
	for segment in route.lesson_streets():
		route_streets.append(segment.key())
		carried.append_array(map.rect_tiles(segment.tile_rect()))
	walk.set_routes(route_streets, route.junctions()).set_carried_tiles(carried)
	_repaint_for(map, 2)
	var seals := SealPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(2), walk,
			_seal_rng(map, 2), {}, null, route)
	var asked := 0
	for entry in route.side_street_mouths():
		var segment: StreetNetwork.Segment = entry[0]
		var at_a: bool = entry[1]
		if not route.named_mouths().has(TutorialRoute.mouth_key(segment, at_a)):
			continue
		asked += 1
		var bodies := _bodies_at_mouth(map, seals, segment, at_a)
		t.check(not _has_row(bodies, "car_accident") and bodies.size() == 2,
				"the named mouth whose tile a tree stands on carries a whole soft pair (%d bodies: %s)"
				% [bodies.size(), _ids_of(bodies)])
	t.check(asked == 1, "the named mouth was asked (%d)" % asked)
	var notes := SealPlanner.named_mouth_notes(map, seals, route, 2)
	t.check(notes.size() == 1 and notes[0].contains("refused"),
			"the run log says a named picture was refused its tile (%s)" % [notes])

## A side street of the hand-laid walk whose mouth no picture is named for.
const _TWO_TREES_STREET := Vector3i(3, 6, 0)

## **A tree on one sidewalk of a mouth moves nothing on the other**: on the drawn city a pit stands on the third tile in
## from the route's box on the upper sidewalk and on the fourth on the lower, which leaves no line across the street free
## for a pair, so each sidewalk has its body at a place of its own, over neither pit, and both are met in the mouth's half.
func _test_each_sidewalk_of_a_mouth_takes_a_place_of_its_own(t: TestRunner) -> void:
	var tiles := DrawnStreetMap.drawn(_CRASH_MAIN_ROAD).street_network().by_key(_TWO_TREES_STREET).tile_rect()
	var curbs := Lattices.across().curb_lanes()
	var trees: Array[Vector2i] = [tiles.position + Vector2i(2, curbs[0]), tiles.position + Vector2i(3, curbs[1])]
	var map := DrawnStreetMap.drawn(_CRASH_MAIN_ROAD, trees)
	var route := _second_walk(map)
	_repaint_for(map, 2)
	var seals := SealPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(2), RouteSource.new(), _seal_rng(map, 2), {},
			null, route)
	var bodies := _bodies_at_mouth(map, seals, map.street_network().by_key(_TWO_TREES_STREET), true)
	t.check(bodies.size() == 2, "the mouth has its two bodies (%s)" % _ids_of(bodies))
	if bodies.size() != 2:
		return
	for body in bodies:
		t.check(not map.fixtures().has_a_pit_under(body.shut_ground().box()), "the %s lies over no pit" % body.row_id())
	t.check(not is_equal_approx(bodies[0].placed_at().x, bodies[1].placed_at().x), "each where its own sidewalk has room")

## A window in every bay but the first of each house, and none on about every third house: what
## a city's fronts would say, so that a dumpster finds one below which it stands, or has to go to the next bay, or finds none.
## No house stands here, only the map.
static func _windows_on(map: CityMap) -> FrontPlaces:
	var windows := FrontPlaces.new()
	var grid := FrontGrid.new()
	for lot in map.building_lots():
		if (lot.position.x + lot.position.y) % 3 == 0:
			continue
		var front := map.tile_rect_to_world(lot)
		for bay in range(1, grid.bays_in(lot.size.x)):
			windows.add(Vector2(front.position.x + (bay + 0.5) * grid.bay_width(), front.end.y))
	return windows

## **A chute hangs from a window or not at all**: the middle of a dumpster turned to its house is below a window that was
## handed in, it stood within a bay and a half of there with none handed in, and it is the same seal otherwise. With
## none handed in no chute hangs, and some dumpsters with a house behind them find none and stand without one.
func _test_a_chute_hangs_from_a_window_or_not_at_all(t: TestRunner) -> void:
	var hung := 0
	var moved := 0
	var without := 0
	for map in _maps:
		var windows := _windows_on(map)
		for day: int in [1, 5]:
			var tree := _tree_for(map, day)
			var seals := _seals_for(map, day)
			_repaint_for(map, day)
			var plain := SealPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day), tree, _seal_rng(map, day),
					{}, null, _tutorial_for(map, day))
			var name := "seed %d day %d" % [map.city_seed(), day]
			t.check(plain.size() == seals.size(), "%s: as many bodies with windows as with none" % name)
			for i in mini(plain.size(), seals.size()):
				if seals[i].row().body().fills_as() != &"dumpster":
					t.check(seals[i].row_id() == plain[i].row_id() and seals[i].placed_at() == plain[i].placed_at(),
							"%s: the %s stands where it stood" % [name, plain[i].row_id()])
					continue
				var stance := BodyStance.of_plan(map, seals[i])
				t.check(not BodyStance.of_plan(map, plain[i]).filling_picture().hangs_from_a_window(),
						"%s: with no window handed in no chute hangs" % name)
				if not stance.filling_picture().hangs_from_a_window():
					without += int(stance.sidewalk_place() == SidewalkFilling.Place.UPPER)
					continue
				hung += 1
				var foot := Vector2(stance.center().x, stance.footprint().position.y)
				t.check(windows.near(foot, 0.5).size() == 1, "%s: the chute at %s hangs from a window" % [name, foot])
				var by := absf(seals[i].placed_at().x - plain[i].placed_at().x)
				moved += int(by > 32.0)
				t.check(by <= 96.0 and seals[i].placed_at().y == plain[i].placed_at().y,
						"%s: it was moved %.0f px along its street" % [name, by])
	t.check(hung > 0 and moved > 0 and without > 0,
			"some hang, some went to the next bay and some have no window (%d, %d, %d)" % [hung, moved, without])

## A door in one bay of each house, as a city's fronts would say it. No house stands here, only the map.
static func _doors_on(map: CityMap) -> FrontPlaces:
	var doors := FrontPlaces.new()
	var grid := FrontGrid.new()
	for lot in map.building_lots():
		var front := map.tile_rect_to_world(lot)
		var bay := (lot.position.x * 7 + lot.position.y) % maxi(1, grid.bays_in(lot.size.x))
		doors.add(Vector2(front.position.x + (bay + 0.5) * grid.bay_width(), front.end.y))
	return doors

## **The burst water main has room for all of its ground, and stands before a house's door only where its street has no
## other place for it**: it ends inside its street, reaches no tree's pit, and leaves her a place before every door handed in, or, on a
## street with no pit and no alley, every place along it is before one. With none handed in the same streets are sealed, and
## every street that had a pair on its sidewalks keeps it, asked of those no alley opens onto, whose mouths have seals of
## their own.
##
## **What takes its place is quiet for the most part**: a crash, the one loud picture that shuts a street, is asked last.
func _test_the_burst_main_stands_before_no_door_where_its_street_has_room(t: TestRunner) -> void:
	var stood := 0
	var moved := 0
	var elsewhere := 0
	var gave_way := 0
	var loud := 0
	var shuts_all: Array[String] = []
	for seal in SealPlanner.candidates():
		if seal.strength == SealPlanner.Strength.HARD:
			shuts_all.append_array(seal.def_ids)
	for map in _maps:
		var doors := _doors_on(map)
		for day: int in [1, 5]:
			var tree := _tree_for(map, day)
			_repaint_for(map, day)
			var none: Array[EventPlan] = []
			var plain := SealPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day), tree, _seal_rng(map, day),
					{}, null, _tutorial_for(map, day))
			var seals := SealPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day), tree, _seal_rng(map, day),
					{}, null, _tutorial_for(map, day), none, none, null, doors)
			var name := "seed %d day %d" % [map.city_seed(), day]
			t.check(_sealed_segments(map, plain).keys() == _sealed_segments(map, seals).keys(),
					"%s: the same streets are sealed with doors as with none" % name)
			var was := _pictures_by_street(map, plain)
			var now := _pictures_by_street(map, seals)
			for segment in map.street_network().segments():
				var key := segment.key()
				if not was.has(key) or was[key] == now[key] or _opens_onto_an_alley(map, segment):
					continue
				gave_way += 1
				loud += int(now[key] == "car_accident")
				t.check(was[key] in shuts_all, "%s: only what shuts a whole street gives way (%s)" % [name, was[key]])
			var before := {}
			for body in plain:
				if body.row_id() == "burst_water_main":
					before[map.street_network().segment_containing(map.world_to_tile(body.placed_at())).key()] = body.placed_at()
			for body in seals:
				if body.row_id() != "burst_water_main":
					continue
				var segment := map.street_network().segment_containing(map.world_to_tile(body.placed_at()))
				var street := map.tile_rect_to_world(segment.tile_rect())
				var ground := body.body_ground().box()
				stood += 1
				moved += int(before.get(segment.key(), body.placed_at()) != body.placed_at())
				t.check(street.encloses(ground), "%s: the main at %s ends inside its street" % [name, body.placed_at()])
				t.check(ground.size.y >= street.size.y - 0.01 if segment.horizontal else ground.size.x >= street.size.x - 0.01,
						"%s: and reaches from house to house (%s of %s)" % [name, ground, street])
				t.check(not map.fixtures().has_a_pit_under(ground), "%s: and reaches no tree's pit" % name)
				if segment.horizontal and not _doors_before(doors, street, ground).is_empty():
					elsewhere += 1
					t.check(not _has_a_place_before_no_door(map, segment, doors, body, tree),
							"%s: the main at %s stands before a door for want of another place" % [name, body.placed_at()])
	t.check(stood > 20 and moved > 0 and gave_way > 0 and elsewhere * 4 < stood,
			"mains stood, some were moved, some gave way and few stand before a door (%d, %d, %d, %d)"
			% [stood, moved, gave_way, elsewhere])
	t.check(loud * 2 < gave_way, "and most of what took a main's place is quiet (%d of %d are not)" % [loud, gave_way])

## **Whoever looks on at a crash leaves her own width free, in one piece, at every alley's mouth**: on drawn streets beside an
## alley at each place along its block in turn, the crash is sited where he does, at the middle of its street wherever he
## does so there. The middle is read off the same streets with no alley, so that he would narrow some of the mouths shows
## that the crash was moved for him.
func _test_nobody_who_looks_on_at_a_crash_narrows_a_way_in(t: TestRunner) -> void:
	var crash := SealPlanner.candidate_named("car_accident_seal")
	var block := Vector2i(3, 5)
	var plain := StreetMap.full(StreetMap.MAIN_ROAD)
	var her_width := Tuning.PLAYER_BODY_RADIUS * 2.0
	var moved := 0
	var left := 0
	for row in range(0, plain.lattice().block_rect(block).size.y - 1):
		var map := DrawnStreetMap.with_an_alley_across(StreetMap.MAIN_ROAD, block, row)
		var alley := map.alley_lots()[0]
		for side: StreetNetwork.Side in [StreetNetwork.Side.WEST, StreetNetwork.Side.EAST]:
			var segment := map.street_network().beside_block(block, side)
			var beside := alley.position.x - 1 if side == StreetNetwork.Side.WEST else alley.end.x
			var mouth := map.tile_rect_to_world(Rect2i(beside, alley.position.y, 1, alley.size.y))
			var at: Array[Vector2] = []
			var free: Array[float] = []
			for on: CityMap in [plain, map]:
				var sited := SealPlanner.seal_street(Shipped.rows(), on, segment, crash, RouteSource.new(), {},
						[] as Array[Vector2i], true)
				at.append(sited.bodies()[0].placed_at())
				free.append(_left_free_by_who_looks_on(map, sited.bodies()[0], mouth))
			var name := "an alley at row %d, the street on side %d" % [row, side]
			t.check(free[1] >= her_width, "%s: whoever looks on leaves her %.0f px of the mouth" % [name, free[1]])
			if free[0] < her_width:
				moved += 1
				t.check(absf(at[1].y - at[0].y) <= mouth.size.y, "%s: and the crash is moved no further than it must" % name)
			else:
				left += 1
				t.check(at[1] == at[0], "%s: he is in nobody's way, and the crash stands where it would" % name)
	t.check(moved > 0 and left > 0, "some crashes are moved and some are not (%d, %d)" % [moved, left])

## The widest stretch of `mouth`, the tiles of a street that runs up before an alley, that nobody round the crash `body`
## stands on.
func _left_free_by_who_looks_on(map: CityMap, body: EventPlan, mouth: Rect2) -> float:
	var free := mouth.size.y
	for somebody: StandingPiece in BodyStance.of_plan(map, body).pieces().slice(CarCrash.cars().size()):
		var radius := somebody.ground_shape().reach()
		var feet := somebody.center()
		if feet.distance_to(feet.clamp(mouth.position, mouth.end)) < radius:
			free = minf(free, maxf(feet.y - radius - mouth.position.y, mouth.end.y - feet.y - radius))
	return free

## **A picture that takes a burst main's place is moved along its street until it stands before no door**, as the main itself
## is: on drawn streets whose doors leave no main a place, one of them where somebody looks on at a crash in the middle of its
## street, every crash that takes a main's place stands before no door, and none in the middle.
func _test_what_takes_a_mains_place_is_moved_off_the_doors(t: TestRunner) -> void:
	var map := DrawnStreetMap.drawn(ONE_PIT_MAIN_ROAD, [] as Array[Vector2i])
	var by_the_houses := CarCrash.on(false).feet().reduce(func(a: Vector2, b: Vector2) -> Vector2: return a if a.y < b.y else b) as Vector2
	var doors := FrontPlaces.new()
	for segment in map.street_network().segments():
		var street := map.tile_rect_to_world(segment.tile_rect())
		if segment.horizontal:
			for n in range(-1, 2):
				doors.add(Vector2(street.get_center().x + by_the_houses.x + n * 100.0, street.position.y))
	var tree := FakeRouteTree.new(map)
	var none: Array[EventPlan] = []
	var in_its_place := 0
	for i in 5:
		var plans: Array[Array] = []
		for handed: FrontPlaces in [null, doors]:
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("doors:%d" % i)
			plans.append(SealPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(CRASH_DAY), tree, rng, {}, null, null, none, none,
					null, handed))
		var was := _pictures_by_street(map, plans[0])
		for body: EventPlan in plans[1]:
			var segment := map.street_network().segment_containing(map.world_to_tile(body.placed_at()))
			if body.row_id() != "car_accident" or not segment.horizontal or was.get(segment.key(), "") != "burst_water_main":
				continue
			in_its_place += 1
			var street := map.tile_rect_to_world(segment.tile_rect())
			t.check(_doors_before(doors, street, Rect2(body.placed_at() + by_the_houses - Vector2(8.0, 8.0), Vector2(16.0, 16.0))).is_empty(),
					"draw %d: whoever looks on at the crash at %s stands before no door" % [i, body.placed_at()])
			t.check(absf(body.placed_at().x - street.get_center().x) > 8.0, "and the crash is moved off the middle of its street")
	t.check(in_its_place > 0, "crashes took a main's place (%d)" % in_its_place)

static func _opens_onto_an_alley(map: CityMap, segment: StreetNetwork.Segment) -> bool:
	return map.rect_tiles(segment.tile_rect().grow(1)).any(func(tile: Vector2i) -> bool: return Tile.is_alley(map.tile_at(tile)))

## The row that seals each street of `map`, by the street: a hard seal's one, and the first of a pair's.
static func _pictures_by_street(map: CityMap, seals: Array[EventPlan]) -> Dictionary[Vector3i, String]:
	var found: Dictionary[Vector3i, String] = {}
	for body in seals:
		var segment := map.street_network().segment_containing(map.world_to_tile(body.placed_at()))
		if segment != null and not found.has(segment.key()):
			found[segment.key()] = body.row_id()
	return found

## The doors of `doors` on the upper side of `street` that `ground` leaves her no place before.
static func _doors_before(doors: FrontPlaces, street: Rect2, ground: Rect2) -> Array[float]:
	return doors.near(Vector2(ground.get_center().x, street.position.y),
			ground.size.x * 0.5 + Tuning.PLAYER_BODY_RADIUS - 0.5)

## Whether `body` has another place on `segment`, clear of both ends, of every cell `route` carries and of what stands on the
## sidewalks (a mailbox, a hydrant), before none of `doors`: asked of a street with no pit and no alley, and answered false for
## any other, whose places are fewer.
static func _has_a_place_before_no_door(map: CityMap, segment: StreetNetwork.Segment, doors: FrontPlaces, body: EventPlan,
		route: RouteSource) -> bool:
	var street := map.tile_rect_to_world(segment.tile_rect())
	var long := body.body_ground().box().size.x
	if map.fixtures().has_a_pit_under(street) or _opens_onto_an_alley(map, segment):
		return false
	var at := street.position.x + Tuning.PLAYER_BODY_RADIUS + 8.0
	while at + long < street.end.x - Tuning.PLAYER_BODY_RADIUS - 8.0:
		# A place is looked for in steps of 8 px, so a gap has to be that much longer than the thing.
		var there := EventPlan.new(body.row(), Vector2(at + long * 0.5, body.placed_at().y))
		if _doors_before(doors, street, Rect2(at - 4.0, street.position.y, long + 8.0, street.size.y)).is_empty() \
				and not map.fixtures().has_a_foot_under(BodyStance.of_plan(map, there).pieces()) \
				and not there.shut_ground().tiles_within(map.grid(), Tuning.PLAYER_BODY_RADIUS).any(
						func(tile: Vector2i) -> bool: return route.carries_a_route(tile)):
			return true
		at += 4.0
	return false

## **What leans on a house has one behind it, all along** (`SidewalkFilling.Picture.leans_on_a_front()`): the scaffolding, and
## the dumpster whose chute hangs from a window, which stands without the chute everywhere else.
func _test_what_leans_on_a_house_has_one_behind_it(t: TestRunner) -> void:
	var asked := {}
	for map in _maps:
		for day: int in [1, 5]:
			for body in _seals_for(map, day):
				if body.row().body().fills_as() == &"":
					continue
				var stance := BodyStance.of_plan(map, body)
				if not stance.filling_picture().leans_on_a_front():
					continue
				asked[body.row_id()] = true
				var ground := stance.footprint()
				var back := -1.0 if stance.sidewalk_place() != SidewalkFilling.Place.RIGHT else 1.0
				for along: float in [0.02, 0.5, 0.98]:
					var behind := Vector2(ground.position.x - 4.0 if back < 0.0 else ground.end.x + 4.0,
							lerpf(ground.position.y, ground.end.y, along)) if stance.sidewalk_place() in [SidewalkFilling.Place.LEFT, SidewalkFilling.Place.RIGHT] \
							else Vector2(lerpf(ground.position.x, ground.end.x, along), ground.position.y - 4.0)
					t.check(map.tile_at(map.world_to_tile(behind)) == GameEnums.TileType.BUILDING,
							"seed %d day %d: the %s at %s has a house behind it"
							% [map.city_seed(), day, body.row_id(), map.world_to_tile(body.placed_at())])
	t.check(asked.has("scaffolding") and asked.has("skip"), "both that lean on a house were asked (%s)" % [asked.keys()])

## **A seal's thing ends at its house's corner at the latest where it is sited along its street** (inbox #2847 in
## gentle-sparrow: "they should at most be flush"): the restaurant's tables, the dug-up sidewalk, the dumpsters and the
## scaffolding, on a street running across and on one running up, at both ends. Trees take every line of tiles across the
## street but one, the middle among them. With the first line that keeps the thing to its house left free, the pair steps
## along to it; with only the line nearer the junction box free, it does not stand there. On the drawn city, on the game's
## blocks, ten tiles wide and twelve deep.
func _test_a_sited_seal_keeps_to_its_houses_corner(t: TestRunner) -> void:
	var map := DrawnStreetMap.drawn(StreetMap.MAIN_ROAD)
	# The picture, the rows it stands there, whether its street runs across the screen, and the first line it may stand
	# on counted from the junction box at the street's low end (the left one, or the top one) and from the one at its high
	# end, the line beside the box being 0.
	for case: Array in [
		["cafe_pair", ["cafe_tables", "cafe_tables"], true, 2, 2],
		["cafe_pair", ["cafe_tables", "cafe_tables"], false, 2, 1],
		["construction_pair", ["construction", "construction"], true, 2, 2],
		["construction_pair", ["construction", "construction"], false, 2, 2],
		["skip_scaffolding_pair", ["skip", "skip"], true, 2, 2],
		["skip_scaffolding_pair", ["scaffolding", "skip"], true, 2, 2],
		["skip_scaffolding_pair", ["scaffolding", "skip"], false, 5, 2],
	]:
		var pair := SealPlanner.candidate_named(case[0])
		var across: bool = case[2]
		var ids: Array = case[1]
		var segment := _street_sealed_with(map, pair, across, ids)
		var name := "%s of %s on a street running %s" % [pair.id, ids, "across" if across else "up"]
		t.check(segment != null, "a drawn street is sealed with the %s" % name)
		if segment == null:
			continue
		var length := _lines_of(segment)
		for end in 2:
			var first: int = case[3 + end]
			var line := first if end == 0 else length - 1 - first
			var nearer := line - 1 if end == 0 else line + 1
			var box := "low" if end == 0 else "high"
			var free: Array[int] = [line]
			var stood := _lines_sealed(map, segment, pair, free)
			t.check(stood == free, "the %s stands %d lines from the %s box (lines %s)" % [name, first, box, stood])
			var inward: Array[int] = [nearer]
			var passed := _lines_sealed(map, segment, pair, inward)
			t.check(not passed.has(nearer), "the %s does not stand %d lines from the %s box (lines %s)"
					% [name, first - 1, box, passed])

## The lines of tiles across `segment`, one for each tile along it.
func _lines_of(segment: StreetNetwork.Segment) -> int:
	var rect := segment.tile_rect()
	return rect.size.x if segment.horizontal else rect.size.y

## The first street of `map` off its main road and its edges that runs as `across` says and is sealed by `pair` with the
## rows `ids`, the upper or left sidewalk's first, or null: which rows a pair of two kinds stands is the street's own.
func _street_sealed_with(map: CityMap, pair: SealPlanner.Candidate, across: bool, ids: Array) -> StreetNetwork.Segment:
	for segment in map.street_network().segments():
		if segment.horizontal != across or segment.a.x < 1 or segment.a.y < 1 or segment.a.x >= StreetMap.MAIN_ROAD - 1:
			continue
		var sited := SealPlanner.seal_street(Shipped.rows(), map, segment, pair, RouteSource.new(), {},
				[] as Array[Vector2i], false)
		var stood: Array[String] = []
		for body in sited.bodies():
			stood.append(body.row_id())
		if stood == Array(ids, TYPE_STRING, &"", null):
			return segment
	return null

## The lines of `segment` the bodies of `pair` stand on, counted from its low end, each once, with trees on every line
## across it but those of `free`.
func _lines_sealed(map: CityMap, segment: StreetNetwork.Segment, pair: SealPlanner.Candidate,
		free: Array[int]) -> Array[int]:
	var rect := segment.tile_rect()
	var trees := {}
	for line in _lines_of(segment):
		if free.has(line):
			continue
		for over in (rect.size.y if segment.horizontal else rect.size.x):
			trees[rect.position + (Vector2i(line, over) if segment.horizontal else Vector2i(over, line))] = true
	var sited := SealPlanner.seal_street(Shipped.rows(), map, segment, pair, RouteSource.new(), trees,
			[] as Array[Vector2i], false)
	var found: Array[int] = []
	for body in sited.bodies():
		var line := _along(segment, map.world_to_tile(body.placed_at())) - _along(segment, rect.position)
		if not found.has(line):
			found.append(line)
	return found

## **A mouth of the tutorial's walk takes a thing as far in from its junction box as its drawing asks**: on the drawn city
## with day 2's walk laid by hand, over `MOUTH_DRAWS` draws of day 2's seals of the streets it has a mouth on, everything
## at a mouth that fills its sidewalk, the market stall apart, has from its middle to the route's box at least its reach
## that way (`SidewalkFilling.reach_along_its_street()`). The scaffolding below a crossing, whose drawing stands furthest
## above its ground, is among them.
func _test_a_mouth_takes_a_thing_as_far_in_as_its_drawing_asks(t: TestRunner) -> void:
	var map := DrawnStreetMap.drawn(_CRASH_MAIN_ROAD)
	var route := _second_walk(map)
	_repaint_for(map, 2)
	var others := {}
	for segment in map.street_network().segments():
		others[segment.key()] = true
	for mouth in route.side_street_mouths():
		var segment: StreetNetwork.Segment = mouth[0]
		others.erase(segment.key())
	var stood := {}
	var scaffolding_below_a_crossing := 0
	for draw in MOUTH_DRAWS:
		var rng := RandomNumberGenerator.new()
		rng.seed = draw
		var seals := SealPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(2), RouteSource.new(), rng, others, null,
				route)
		for mouth in route.side_street_mouths():
			var segment: StreetNetwork.Segment = mouth[0]
			var at_a: bool = mouth[1]
			var street := map.tile_rect_to_world(segment.tile_rect())
			for body in _bodies_at_mouth(map, seals, segment, at_a):
				var fills := body.row().body().fills_as()
				if fills == &"" or fills == &"market_stall":
					continue
				stood[body.row_id()] = true
				if body.row_id() == "scaffolding" and at_a and not segment.horizontal:
					scaffolding_below_a_crossing += 1
				var from := body.placed_at() - street.position if at_a else street.end - body.placed_at()
				var room := from.x if segment.horizontal else from.y
				var reach := SidewalkFilling.of(fills).reach_along_its_street(not segment.horizontal)
				var toward_the_box := reach.x if at_a else reach.y
				t.check(room >= toward_the_box, "draw %d: the %s at %s's mouth stands %.0fpx from the box, %.0fpx its reach"
						% [draw, body.row_id(), segment.key(), room, toward_the_box])
	t.check(stood.has("construction") and stood.has("skip") and scaffolding_below_a_crossing > 0,
			"the cases are real: the mouths took %s, the scaffolding below a crossing %d times"
			% [stood.keys(), scaffolding_below_a_crossing])

## Every through-alley mouth on a lesson street is walled on day 1, with no roll: the alley touches
## the tree, so the ordinary rule would leave it open as a way off the route. The wall fills the alley from one house to
## the other and begins where the alley does, so that there is no pocket to step into before it, and it stands on the
## ground of nothing that shuts the street beside it.
func _test_day_one_walls_every_alley_mouth_on_a_lesson_street(t: TestRunner) -> void:
	var asked := 0
	for map in _maps:
		var tutorial := _tutorial_for(map, 1)
		if not tutorial:
			continue
		var seals := _seals_for(map, 1)
		for mouth in tutorial.alley_mouths():
			var rect: Rect2i = mouth[0]
			var at_start: bool = mouth[1]
			var vertical := rect.size.x < rect.size.y
			var alley := map.tile_rect_to_world(rect)
			var wall: EventPlan = null
			for plan in seals:
				if not alley.has_point(plan.placed_at()):
					continue
				var box := plan.shut_ground().box()
				var across := box.position.x <= alley.position.x + 0.5 and box.end.x >= alley.end.x - 0.5 if vertical \
						else box.position.y <= alley.position.y + 0.5 and box.end.y >= alley.end.y - 0.5
				var gap := box.position - alley.position if at_start else alley.end - box.end
				if across and absf(gap.y if vertical else gap.x) < 1.0:
					wall = plan
			asked += 1
			t.check(wall != null, "seed %d: the alley %s is walled from house to house where it begins on a lesson street"
					% [map.city_seed(), rect])
			t.check(wall == null or not seals.any(func(other: EventPlan) -> bool:
					return other != wall and wall.shares_ground_with(other)),
					"seed %d: and the wall of the alley %s stands on nobody else's ground" % [map.city_seed(), rect])
	t.check(asked > 0, "some alley opens on a lesson street (%d)" % asked)

## The seeds the day-1 guarantee is held over: the city suites' own (`tests/test_route_tree.gd`,
## `tests/routes_closures_rig.gd` and this suite's), each as its own sweep builds them, so a
## city the other suites plan is one this guarantee has flooded.
static func _guarantee_seeds() -> Array[int]:
	var found: Array[int] = []
	for i in 6:
		found.append(4400 + i * 31)
	for i in 12:
		found.append(5150 + i * 13)
	for i in SEEDS:
		found.append(BASE_SEED + i * 91)
	return found

## **The guarantee, on the full walkable tile graph** rather than the one `RouteTree` grows on, which
## leaves out the main road and would pass a route that leaks along it. On day 1's plan (the tree,
## the closures and the seals), every walkable tile is joined to its neighbours, the main road's
## sidewalks, alleys, squares, courtyards and calm ground included; closed are the soft-sealed
## sidewalk tiles, the closures, every tile whose centre a body's disc keeps her centre off, and
## every carriageway tile between two junction boxes (a carriageway is crossed only in a junction
## box, PLAYTEST-69). With the doorstep's street and its two junction boxes taken out, a flood from
## the lesson streets reaches nothing but the lesson streets and their junction boxes, each side
## street's half nearest the route (the seal's ground and the tiles between it and the route,
## `TutorialRoute.kept_ground()`), the pavement of a street the city does not have, and the tutorial park, where it stops. And from the first
## block, on the same graph, a calm area besides the tutorial park is reachable.
##
## **Each mouth seal is then taken away in turn**, its bodies and its soft-sealed tiles with any
## day-1 closure on the same street, and the same flood must leak: a seal the guarantee would not
## miss is one this check cannot see. On a side street with both ends on the route whose one seal
## reaches over the other mouth's stub, the two are taken away together.
func _test_nothing_leaves_the_tutorial_route_past_its_first_block(t: TestRunner) -> void:
	_ask_what_leaves_the_route(t, 1, false, 1)
	_ask_what_leaves_the_route(t, 2, false, DAY_TWO_SEED_STRIDE)
	_ask_what_leaves_the_route(t, 2, true, DAY_TWO_SEED_STRIDE)

## Day 2's flood is asked of every this-many-th seed of the day-1 sweep, in each of its two settings: the
## flood is the suite's dearest case, and day 2's route is day 1's four streets and one more.
const DAY_TWO_SEED_STRIDE := 4

## **Day 2's guarantee is day 1's, over its route** (the second walk's five streets, the second park's
## street and the spur left open): the flood stops at both parks, the first one she remembers
## included, which is spoiled when `first_park_spent` (she settled there on day 1,
## `CityMap.set_spent_calm()`) and clean when she settled elsewhere; the route is handed either way.
func _ask_what_leaves_the_route(t: TestRunner, day: int, first_park_spent: bool,
		stride: int) -> void:
	var asked := 0
	var removed := 0
	var label := "day %d%s" % [day, " with the first park spent" if first_park_spent else ""]
	var seeds := _guarantee_seeds()
	for index in range(0, seeds.size(), stride):
		var seed_value := seeds[index]
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var tutorial := _tutorial_for(map, day)
		var first := _tutorial_for(map, 1)
		t.check(tutorial != null, "seed %d: %s has a tutorial route" % [seed_value, label])
		if not tutorial:
			continue
		var spent: Array[Vector2i] = []
		if first_park_spent:
			spent.append(first.park_block())
		var seals := _plan_tutorial_day(map, day, tutorial, spent)
		var closed: Dictionary = map.closed_tile_set().duplicate()
		var soft: Dictionary = map.soft_sealed_tiles().duplicate()
		map.close_streets([] as Array[RoadClosure])
		var home := ClosurePlanner.home_street(map)
		var doorstep := {}
		for tile in map.rect_tiles(home.tile_rect()):
			doorstep[tile] = true
		for junction: Vector2i in [home.a, home.b]:
			for tile in map.rect_tiles(Lattices.game().box_rect(junction)):
				doorstep[tile] = true
		var parks: Array[Rect2i] = []
		for area in ClosurePlanner.calm_areas(map):
			if area.block == tutorial.park_block() or (day == 2 and area.block == first.park_block()):
				parks.append(area.rect)
		var allowed := _allowed_on_a_tutorial_day(map, tutorial, parks)
		# The route's walked ground: its lesson streets and junction boxes (the first box, the
		# doorstep's, is taken out with the doorstep's street).
		var sources: Array[Vector2i] = []
		sources.assign(_route_ground(map, tutorial).keys())
		var blocked := _blocked_on_day_one(map, closed, soft, seals)
		var leak := _first_leak(map, sources, blocked, doorstep, parks, allowed)
		asked += 1
		t.check(leak == NO_TILE,
				"seed %d, %s: nothing leaves the tutorial route past its first block (it reaches %s)"
				% [seed_value, label, leak])
		var mouths := tutorial.side_street_mouths()
		var mouth_count := {}
		for mouth in mouths:
			var key: Vector3i = (mouth[0] as StreetNetwork.Segment).key()
			mouth_count[key] = int(mouth_count.get(key, 0)) + 1
		for mouth in mouths:
			var segment: StreetNetwork.Segment = mouth[0]
			var at_a: bool = mouth[1]
			removed += 1
			var both := false
			var one_end: Array[bool] = [at_a]
			var opened := _leak_without(map, sources, closed, soft, seals, segment, one_end,
					doorstep, parks, allowed)
			# A side street with both ends on the route may be short enough that the seal at
			# one mouth reaches over the other's stub too: the street is still sealed, and taking
			# both away is what has to show.
			if opened == NO_TILE and int(mouth_count[segment.key()]) == 2:
				both = true
				var both_ends: Array[bool] = [true, false]
				opened = _leak_without(map, sources, closed, soft, seals, segment, both_ends,
						doorstep, parks, allowed)
			t.check(opened != NO_TILE,
					("seed %d, %s: with the seal at %s's mouth taken away%s, and any closure on that "
					+ "street, the route leaks") % [seed_value, label, segment.key(),
					" (with the other mouth's)" if both else ""])
		if day != 1:
			continue
		var from_home := map.rect_tiles(home.tile_rect())
		var calm_elsewhere := false
		for tile: Vector2i in _flood_day_one(map, from_home, blocked, {}, parks):
			if Tile.is_calm(map.tile_at(tile)) and not parks[0].has_point(tile):
				calm_elsewhere = true
				break
		t.check(calm_elsewhere,
				"seed %d: a calm area besides the tutorial park is reachable from the first block"
				% seed_value)
	t.check(asked > 0, "there were tutorial routes to flood (%d, %s)" % [asked, label])
	t.check(removed > 0, "there were mouth seals to take away (%d, %s)" % [removed, label])

## The first tile the day-1 flood reaches outside `allowed` with the seals at `segment`'s mouths
## `ends` (`true` for its `a` end) taken away, their bodies and their soft-sealed tiles, and with
## any closure on `segment` lifted: a day-1 closure across the same street closes it as well as
## a seal does, so it goes with the seal, or the seal's absence would be unseen behind it.
func _leak_without(map: CityMap, sources: Array[Vector2i], closed: Dictionary, soft: Dictionary,
		seals: Array[EventPlan], segment: StreetNetwork.Segment, ends: Array[bool],
		out: Dictionary, parks: Array[Rect2i], allowed: Dictionary) -> Vector2i:
	var unclosed: Dictionary = closed.duplicate()
	for tile: Vector2i in closed:
		if segment.tile_rect().has_point(tile):
			unclosed.erase(tile)
	var without: Dictionary = soft.duplicate()
	var kept: Array[EventPlan] = seals.duplicate()
	for at_a in ends:
		for plan in _bodies_at_mouth(map, seals, segment, at_a):
			kept.erase(plan)
			for tile: Vector2i in soft:
				if plan.shut_ground().is_within(map.tile_to_world(tile), 0.0):
					without.erase(tile)
	return _first_leak(map, sources, _blocked_on_day_one(map, unclosed, without, kept), out, parks,
			allowed)

## The route's ground past the doorstep's street, as a set: its lesson streets, sidewalks and
## carriageway, and the junction box at each end of each, the one it leaves the doorstep's
## street at among them.
static func _route_ground(map: CityMap, tutorial: TutorialRoute) -> Dictionary:
	var found := {}
	for unit in tutorial.units_past_the_first_block():
		for tile in map.rect_tiles(unit):
			found[tile] = true
	return found

## What the day-1 flood may reach: the route's walked ground (`_route_ground()`), the tutorial
## park, each side street's stub short of the row its mouth seal stands on, and the pavement of a
## street the city does not have (`CityMap.has_street()`), a dead end allowed as such, with
## anything past it still asked.
func _allowed_on_a_tutorial_day(map: CityMap, tutorial: TutorialRoute,
		parks: Array[Rect2i]) -> Dictionary:
	var allowed := _route_ground(map, tutorial)
	for park in parks:
		for tile in map.rect_tiles(park):
			allowed[tile] = true
	# The route's kept ground holds each side street's half nearest the route, where the seal stands.
	for tile: Vector2i in tutorial.kept_ground():
		allowed[tile] = true
	for segment in map.street_network().segments():
		if not map.has_street(segment.key()):
			for tile in map.rect_tiles(segment.tile_rect()):
				if not Tile.is_calm(map.tile_at(tile)):
					allowed[tile] = true
	return allowed

## The tiles day 1 closes to her: `closed` and `soft` (the closures' and the soft seals' tiles),
## and every tile whose centre a body of `seals` keeps her centre off.
func _blocked_on_day_one(map: CityMap, closed: Dictionary, soft: Dictionary,
		seals: Array[EventPlan]) -> Dictionary:
	var blocked: Dictionary = closed.duplicate()
	blocked.merge(soft)
	for plan in seals:
		if plan.blocking_radius() <= 0.0:
			continue
		for tile in plan.shut_ground().tiles_within(map.grid(), Tuning.PLAYER_BODY_RADIUS):
			blocked[tile] = true
	return blocked

## The first tile the day-1 flood from `sources` reaches outside `allowed`, or `NO_TILE`: the
## flood stops there, since one tile off the route is the whole answer.
func _first_leak(map: CityMap, sources: Array[Vector2i], blocked: Dictionary, out: Dictionary,
		parks: Array[Rect2i], allowed: Dictionary) -> Vector2i:
	var reached := _flood_day_one(map, sources, blocked, out, parks, allowed)
	for tile: Vector2i in reached:
		if not allowed.has(tile):
			return tile
	return NO_TILE

## Every walkable tile reached from `sources`, joined four ways, never onto `blocked` or `out`,
## crossing a carriageway only in a junction box, and stopping at the tutorial park's ground; with
## `allowed` given, stopping as soon as it reaches a tile outside it.
func _flood_day_one(map: CityMap, sources: Array[Vector2i], blocked: Dictionary, out: Dictionary,
		parks: Array[Rect2i], allowed: Dictionary = {}) -> Dictionary:
	var seen := {}
	var queue: Array[Vector2i] = []
	for tile in sources:
		if _floods_onto(map, tile, blocked, out) and not seen.has(tile):
			seen[tile] = true
			queue.append(tile)
	var head := 0
	while head < queue.size():
		var tile := queue[head]
		head += 1
		if _holds(parks, tile):
			continue
		for offset: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = tile + offset
			if seen.has(next) or not _floods_onto(map, next, blocked, out):
				continue
			seen[next] = true
			if not allowed.is_empty() and not allowed.has(next):
				return seen
			queue.append(next)
	return seen

func _holds(rects: Array[Rect2i], tile: Vector2i) -> bool:
	for rect in rects:
		if rect.has_point(tile):
			return true
	return false

func _floods_onto(map: CityMap, tile: Vector2i, blocked: Dictionary, out: Dictionary) -> bool:
	if not map.in_bounds(tile) or not map.is_walkable(tile) or blocked.has(tile) or out.has(tile):
		return false
	return not (Tile.is_road(map.tile_at(tile)) and Lattices.game().junction_at(tile) == Vector2i(-1, -1))

## The loud car accident seals no street on day 1 and does from day 2 *(minty-dolphin #834, the
## player: "yes, let's keep things light on day 1. move it to day 2")*.
func _test_the_car_accident_seals_from_day_two(t: TestRunner) -> void:
	var later := 0
	for map in _maps:
		for plan in _seals_for(map, 1):
			t.check(plan.row_id() != "car_accident",
					"seed %d: no car accident seals a street on day 1" % map.city_seed())
		for day: int in [2, 3]:
			for plan in _seals_for(map, day):
				later += 1 if plan.row_id() == "car_accident" else 0
	t.check(later > 0, "a car accident seals a street on day 2 or 3 somewhere (%d bodies)" % later)

## **Day 2's walk is left open**: on the day the second walk is handed in, its lesson streets (day 1's
## four and the leg) and the streets it leaves open (both parks' own streets, `TutorialRoute.leaves_open()`,
## two of them) carry no barrier at all, no seal body, no soft-sealed tile and no closure, so the walk
## still leads to the second park and the spur is a way to nowhere she can take, while every other street
## off the tree still carries a seal and a step off the route meets one (the mouths and the flood,
## `_test_day_two_seals_each_side_street_at_its_mouth` and
## `_test_nothing_leaves_the_tutorial_route_past_its_first_block`). The one street that may carry none
## is the one every day's plan may leave unsealed (`_may_go_unsealed_beside_an_end_cell()`): a
## pedestrian or tree-lined street holding a route's end cell, where no picture of the day stands clear
## of that cell, since a seal over it would shut the one way onto the park.
func _test_day_two_walk_is_left_open(t: TestRunner) -> void:
	var day := 2
	var asked := 0
	for map in _maps:
		var route := _tutorial_for(map, day)
		if route == null:
			continue
		asked += 1
		var tree := _tree_for(map, day)
		var sealed := _sealed_segments(map, _seals_for(map, day))
		var on_the_walk := 0
		for segment in route.lesson_streets():
			if sealed.has(segment.key()):
				on_the_walk += 1
		var lined := map.fixtures().streets_with(Fixture.Kind.STREET_TREE)
		var missing := 0
		for key: Vector3i in _candidate_segments(map, tree, ClosurePlanner.home_street(map), route):
			if sealed.has(key) or _may_go_unsealed_beside_an_end_cell(map, key, tree, lined):
				continue
			var segment := map.street_network().by_key(key)
			if segment != null and (route.leaves_open(segment) or _is_on(route, key)):
				continue
			missing += 1
		t.check(on_the_walk == 0, "seed %d day %d: no seal stands on the walk (%d do)"
				% [map.city_seed(), day, on_the_walk])
		_ask_the_streets_left_open(t, map, route, day, sealed)
		t.check(missing == 0,
				"seed %d day %d: every other street off the tree is sealed (%d are not)"
				% [map.city_seed(), day, missing])
	t.check(asked > 0, "there were second walks to ask (%d)" % asked)

## The streets `route` leaves open (two on day 2) carry no barrier on `day`: no seal body of
## `sealed` (the streets the day's seals stand on), no soft-sealed tile and no closed tile on the
## day planned afresh, closures included.
func _ask_the_streets_left_open(t: TestRunner, map: CityMap, route: TutorialRoute, day: int,
		sealed: Dictionary) -> void:
	_plan_tutorial_day(map, day, route)
	var soft: Dictionary = map.soft_sealed_tiles()
	var closed: Dictionary = map.closed_tile_set()
	var left_open := 0
	for segment in map.street_network().segments():
		if not route.leaves_open(segment):
			continue
		left_open += 1
		t.check(not sealed.has(segment.key()),
				"seed %d day %d: no seal stands on %s, a street the route leaves open"
				% [map.city_seed(), day, segment.key()])
		for tile in map.rect_tiles(segment.tile_rect()):
			t.check(not soft.has(tile) and not closed.has(tile),
					"seed %d day %d: no soft seal or closure covers %s of %s, left open"
					% [map.city_seed(), day, tile, segment.key()])
	map.close_streets([] as Array[RoadClosure])
	t.check(left_open == 2, "seed %d: day %d's route leaves two streets open (%d)"
			% [map.city_seed(), day, left_open])

func _is_on(route: TutorialRoute, key: Vector3i) -> bool:
	for segment in route.lesson_streets():
		if segment.key() == key:
			return true
	return false

# ------------------------------------------------------- the pedestrian streets ---

## Every seal body standing on a pedestrian street in `planned`, grouped by street and by the
## tile it stands at along it: each entry is the segment, the tile along it and its bodies.
func _seals_on_precincts(map: CityMap, planned: Array[EventPlan]) -> Array[Array]:
	var groups := {}
	var found: Array[Array] = []
	for plan in planned:
		var segment := map.street_network().segment_containing(map.world_to_tile(
				plan.placed_at()))
		if segment == null or not TutorialRoute.is_a_precinct(map, segment):
			continue
		var along := _along(segment, map.world_to_tile(plan.placed_at()))
		var key := "%s:%d" % [segment.key(), along]
		if not groups.has(key):
			var entry: Array = [segment, along, [] as Array[EventPlan]]
			groups[key] = entry
			found.append(entry)
		var group: Array = groups[key]
		var bodies: Array[EventPlan] = group[2]
		bodies.append(plan)
	return found

## **A street kept open for the fire's engine is sealed on its sidewalks alone** (`FireStreets.keeps_open()`): with every
## street the day seals whole kept open, none is held for a seal, each still carries one but where no pair has a site on it,
## and no body of the day's seals shuts a tile of its road.
func _test_a_street_kept_open_for_the_engine_keeps_its_road(t: TestRunner) -> void:
	var day := 3
	for map in _maps:
		var tree := _tree_for(map, day)
		_repaint_for(map, day)
		var before := HeldStreets.new()
		SealPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day), tree, _seal_rng(map, day), {}, before)
		var kept := _Kept.new()
		for key: Vector3i in before.keys():
			if not TutorialRoute.is_a_precinct(map, map.street_network().by_key(key)):
				kept.keys[key] = true
		var after := HeldStreets.new()
		var seals := SealPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day), tree, _seal_rng(map, day), {}, after,
				null, [] as Array[EventPlan], [] as Array[EventPlan], null, null, kept)
		var whole := 0
		for key: Vector3i in after.keys():
			whole += int(kept.keys.has(key))
		var sealed := {}
		var on_the_road := 0
		for body in seals:
			var street := map.street_network().segment_containing(map.world_to_tile(body.placed_at()))
			if street == null or not kept.keys.has(street.key()):
				continue
			sealed[street.key()] = true
			for tile in body.shut_ground().tiles_within(map.grid()):
				on_the_road += int(map.is_carriageway(tile))
		t.check(kept.keys.size() > 10 and whole == 0 and on_the_road == 0,
				"seed %d: of %d streets kept open none is sealed whole (%d) and no road is shut (%d tiles)"
				% [map.city_seed(), kept.keys.size(), whole, on_the_road])
		t.check(sealed.size() >= kept.keys.size() - 2, "and %d of them carry a pair on their sidewalks" % sealed.size())

## **No soft seal stands on a pedestrian street** *(tiny-lark #931, the player's "(c)")*: a
## precinct has no traffic, so a soft pair's open middle lanes would be risked for nothing. Asked
## of every seal body on a precinct, on every day of the suite's cities.
func _test_no_soft_seal_stands_on_a_pedestrian_street(t: TestRunner) -> void:
	var soft_rows := {}
	for candidate in SealPlanner.candidates():
		if candidate.strength == SealPlanner.Strength.SOFT:
			for id in candidate.def_ids:
				soft_rows[id] = candidate.id
	var on_precincts := 0
	for map in _maps:
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			for group: Array in _seals_on_precincts(map, _seals_for(map, day)):
				var segment: StreetNetwork.Segment = group[0]
				var bodies: Array[EventPlan] = group[2]
				on_precincts += 1
				for body in bodies:
					t.check(not soft_rows.has(body.row_id()),
							"seed %d day %d: the pedestrian street %s carries no soft seal (%s of %s)"
							% [map.city_seed(), day, segment.key(), body.row_id(),
							soft_rows.get(body.row_id(), "")])
	t.check(on_precincts > 0, "there were seals on pedestrian streets to ask (%d)" % on_precincts)

## The drawn city of the case where a seal left the middle two lanes of a pedestrian street open: the
## main road on corridor 8, a precinct three blocks long on the horizontal street line 11 and another on
## the vertical one 6, each from its first block, every other street ordinary, and the days on which the
## seal pictures a pedestrian street is offered differ.
const _PRECINCT_MAIN_ROAD := 8
const _PRECINCT_SPANS: Array[Vector4i] = [Vector4i(0, 11, 0, 2), Vector4i(1, 6, 0, 2)]
const _PRECINCT_GAP_DAYS: Array[int] = [2, 3, 4, 5, 6, 7, 8, 10, 11, 12, 13]
## How far either side of a seal's own tile a way past it is looked for, in tiles.
const _PAST_A_SEAL := 3

## **A seal on a pedestrian street closes it wall to wall** (the M64 record: a hard seal spans the
## street frontage to frontage and nothing gets past it): on the drawn city, whose every street off the
## day's tree is sealed, and on each day a different picture is offered, no lane of a precinct is left
## open past a seal for a walker, and no line along it for her. A walker's lane is open where no body's
## footprint (`EventSpawner.footprint_of()`, what the crowd steers round) and no soft-sealed tile touches
## it within `_PAST_A_SEAL` tiles; her line is open where her centre passes the same stretch with no
## solid piece holding it off (`WalkGround.Solid.stops_her_at()`).
func _test_a_seal_closes_a_pedestrian_street_wall_to_wall(t: TestRunner) -> void:
	var map := DrawnStreetMap.drawn(_PRECINCT_MAIN_ROAD, [], _PRECINCT_SPANS)
	var asked := 0
	for day in _PRECINCT_GAP_DAYS:
		_repaint_for(map, day)
		var planned := SealPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day),
				FakeRouteTree.new(map), _seal_rng(map, day))
		var footprint := {}
		for plan in planned:
			for tile in EventSpawner.footprint_of(BodyStance.of_plan(map, plan)):
				footprint[tile] = true
		var soft := map.soft_sealed_tiles()
		var ground := WalkGround.new(map, planned)
		for group: Array in _seals_on_precincts(map, planned):
			var segment: StreetNetwork.Segment = group[0]
			var along: int = group[1]
			var bodies: Array[EventPlan] = group[2]
			asked += 1
			var lanes := _lanes_open_past(segment, along, footprint, soft)
			t.check(lanes.is_empty(),
					"day %d: the seal on the pedestrian street %s (%s) leaves no lane open "
					% [day, segment.key(), _ids_of(bodies)]
					+ "to walkers (open: %s)" % [lanes])
			var line := _her_line_past(map, segment, along, ground, bodies)
			t.check(line < 0.0,
					"day %d: the seal on the pedestrian street %s (%s) leaves her no line "
					% [day, segment.key(), _ids_of(bodies)]
					+ "past it (one at %.0fpx across)" % line)
	t.check(asked > 0, "there were seals on pedestrian streets to ask (%d)" % asked)

## The lanes across `segment` that no footprint and no soft-sealed tile touches within
## `_PAST_A_SEAL` tiles of `along`.
func _lanes_open_past(segment: StreetNetwork.Segment, along: int, footprint: Dictionary,
		soft: Dictionary) -> Array[int]:
	var rect := segment.tile_rect()
	var open: Array[int] = []
	for lane in Lattices.game().streets(not segment.horizontal).width():
		var clear := true
		for step in range(-_PAST_A_SEAL, _PAST_A_SEAL + 1):
			var tile := Vector2i(along + step, rect.position.y + lane) if segment.horizontal \
					else Vector2i(rect.position.x + lane, along + step)
			if rect.has_point(tile) and (footprint.has(tile) or soft.has(tile)):
				clear = false
		if clear:
			open.append(lane)
	return open

## How far across `segment` her centre passes `_PAST_A_SEAL` tiles either side of `along` with
## none of `bodies`' solid pieces holding it off, in px from the street's near edge, sampled every
## 2px; -1 where no such line exists.
func _her_line_past(map: CityMap, segment: StreetNetwork.Segment, along: int,
		ground: WalkGround, bodies: Array[EventPlan]) -> float:
	var solids: Array[WalkGround.Solid] = []
	for body in bodies:
		solids.append_array(ground.solids_of(body))
	var world := map.tile_rect_to_world(segment.tile_rect())
	var width: float = world.size.y if segment.horizontal else world.size.x
	var axis := map.grid().axis(not segment.horizontal)
	var first := axis.middle_of(along - _PAST_A_SEAL)
	var last := axis.middle_of(along + _PAST_A_SEAL)
	var across := Tuning.PLAYER_BODY_RADIUS
	while across <= width - Tuning.PLAYER_BODY_RADIUS:
		var clear := true
		var on := first
		while on <= last and clear:
			var at := Vector2(on, world.position.y + across) if segment.horizontal \
					else Vector2(world.position.x + across, on)
			for solid in solids:
				clear = clear and not solid.stops_her_at(at)
			on += 2.0
		if clear:
			return across
		across += 2.0
	return -1.0

## **A pedestrian street is offered more than one picture on every day**, so that off the path what
## varies is the picture and no single barrier is the city's signature (`docs/DECISIONS.md`, "Eight
## seal pictures"), on the streets where only a seal solid all across may stand
## (`SealPlanner._closes_a_precinct()`). Asked of the offer `plan_day()` draws a street's picture
## from, on a precinct (a street with no trees: `StreetTrees` plants ordinary streets only), on
## every day of the run; and a picture made for pedestrian streets
## (`Candidate.pedestrian_streets_only`) is offered on no other street.
func _test_a_pedestrian_street_has_more_than_one_picture_on_every_day(t: TestRunner) -> void:
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		var offered: Array[String] = []
		for candidate in SealPlanner.candidates():
			if SealPlanner.offers(Shipped.rows(), candidate, day, false, true):
				offered.append(candidate.id)
		t.check(offered.size() >= 2,
				"day %d: a pedestrian street is offered more than one picture (%s)"
				% [day, ", ".join(offered)])
		for has_trees: bool in [false, true]:
			for candidate in SealPlanner.candidates():
				if candidate.pedestrian_streets_only:
					t.check(not SealPlanner.offers(Shipped.rows(), candidate, day, has_trees, false),
							"day %d: %s, made for pedestrian streets, seals no other street"
							% [day, candidate.id])

# ------------------------------------------------------------------- the wall ---

## **A region wall stands over no traffic light and in no tree's pit, and keeps to its mouth where nothing is there**
## (`SealPlanner.place_hard_on()`), on a drawn city's street that runs across from the main road, with its lights laid:
## the light on the sidewalk against that junction moves the whole wall in from it, the fewest tiles that clear it, the
## far end's wall stands on the mouth tile, a door at every tile past the light is kept open at the light's cost, and an
## alley opening onto the street holds it short of the alley, where the light it then stands over is the one taken down
## (`SealPlanner.lights_in_a_wall()`). A tree where the wall would stand moves it further in, asked with a tree and no
## light: a drawn map is laid with trees or with lights, never both.
func _test_a_region_wall_stands_over_no_light_and_in_no_pit(t: TestRunner) -> void:
	var map := StreetMap.full(_CRASH_MAIN_ROAD)
	map.lay_fixtures([Fixture.Kind.TRAFFIC_LIGHT] as Array[Fixture.Kind])
	var segment := map.street_network().by_key(Vector3i(_CRASH_MAIN_ROAD, 2, 0))
	var rect := segment.tile_rect()
	var lit := _wall_tiles_in(t, map, segment, true)
	t.check(lit > 0 and map.fixtures().of_kind(Fixture.Kind.TRAFFIC_LIGHT).any(func(light: Fixture) -> bool:
			return rect.has_point(light.tile())),
			"a wall at the main road's end stands in from the light on its first tile (%d tiles in)" % lit)
	var rule := FixtureGroundRule.new(map)
	var wall := SealPlanner.place_hard_on(Shipped.rows(), map, segment, "roadblock", true)
	var back := Vector2(Lattices.game().sizes().tile().x, 0.0)
	t.check(wall.any(func(body: EventPlan) -> bool:
			return rule.stands_over_a_foot(body.row(), body.placed_at() - back, body.faces())),
			"and one tile nearer the junction it would not")
	t.check(SealPlanner.lights_in_a_wall(map, segment, wall).is_empty(), "so no light is taken down")
	t.check(_wall_tiles_in(t, map, segment, false) == rect.size.x - 1,
			"a wall at the end with nothing there stands on its mouth")
	var doors := FrontPlaces.new()
	for tiles_in in range(lit, SealPlanner.WALL_MOST_TILES_IN + 1):
		doors.add(Vector2(map.tile_to_world(rect.position + Vector2i(tiles_in, 0)).x,
				map.tile_rect_to_world(rect).position.y))
	var before_the_doors := SealPlanner.place_hard_on(Shipped.rows(), map, segment, "roadblock", true, doors)
	t.check(before_the_doors.all(func(body: EventPlan) -> bool: return _doors_before(doors,
			map.tile_rect_to_world(rect), body.body_ground().box()).is_empty())
			and not SealPlanner.lights_in_a_wall(map, segment, before_the_doors).is_empty(),
			"with a door at every tile past the light, the wall keeps them open and the light is taken down")

	var curb := rect.position.y + segment.section().curb_lanes()[0]
	var tree: Array[Vector2i] = [Vector2i(rect.position.x + 1, curb)]
	var past_the_tree := _wall_tiles_in(t, DrawnStreetMap.drawn(_CRASH_MAIN_ROAD, tree), segment, true)
	t.check(past_the_tree > 0, "a tree where it would stand moves it in (%d tiles)" % past_the_tree)

	var opening := Vector2i(rect.position.x + lit, rect.position.y - 1)
	map.fill_rect(Rect2i(opening, Vector2i.ONE), GameEnums.TileType.ALLEY)
	var held := SealPlanner.place_hard_on(Shipped.rows(), map, segment, "roadblock", true)
	t.check(held.all(func(body: EventPlan) -> bool: return map.world_to_tile(body.placed_at()).x == rect.position.x),
			"an alley %d tiles from the junction holds the wall on its mouth" % lit)
	var down := SealPlanner.lights_in_a_wall(map, segment, held)
	t.check(down.size() == 1 and rect.has_point(map.world_to_tile(down[0])),
			"and the one light it then stands over is taken down (%s)" % [down])

## **A region wall moves at most `SealPlanner.WALL_MOST_TILES_IN` tiles in, and keeps a house's door open before it
## keeps off a tree's pit** (`SealPlanner.place_hard_on()`), on a drawn city's street that runs across from the main road.
## With a tree on every tile it may move to it stays on its mouth, though a clear tile lies farther in. A door at the
## mouth moves it in; and with a tree on every tile past the mouth it goes into a pit rather than stand before the door.
func _test_a_region_wall_keeps_to_its_reach_and_the_doors_open(t: TestRunner) -> void:
	var bare := DrawnStreetMap.drawn(_CRASH_MAIN_ROAD)
	var segment := bare.street_network().by_key(Vector3i(_CRASH_MAIN_ROAD, 2, 0))
	var rect := segment.tile_rect()
	var curb := rect.position.y + segment.section().curb_lanes()[0]
	var rows := Shipped.rows()

	var trees: Array[Vector2i] = []
	for along in SealPlanner.WALL_MOST_TILES_IN + 1:
		trees.append(Vector2i(rect.position.x + along, curb))
	var lined := DrawnStreetMap.drawn(_CRASH_MAIN_ROAD, trees)
	var rule := FixtureGroundRule.new(lined)
	var held := SealPlanner.place_hard_on(rows, lined, segment, "roadblock", true)
	t.check(held.all(func(body: EventPlan) -> bool: return lined.world_to_tile(body.placed_at()).x == rect.position.x),
			"with a tree on every tile it may move to, the wall stays on its mouth")
	var farther := Vector2(Lattices.game().sizes().tile().x * (SealPlanner.WALL_MOST_TILES_IN + 3), 0.0)
	t.check(held.all(func(body: EventPlan) -> bool:
			return not rule.stands_over_a_foot(body.row(), body.placed_at() + farther, body.faces())),
			"though a clear tile lies farther in")

	var front := bare.tile_rect_to_world(rect).position.y
	var doors := FrontPlaces.new()
	doors.add(Vector2(bare.tile_to_world(rect.position).x, front))
	var past_the_door := SealPlanner.place_hard_on(rows, bare, segment, "roadblock", true, doors)
	t.check(past_the_door.all(func(body: EventPlan) -> bool: return _doors_before(doors, bare.tile_rect_to_world(rect),
			body.body_ground().box()).is_empty()), "a door at the mouth is left open")
	t.check(bare.world_to_tile(past_the_door[StreetSpread.ROAD].placed_at()).x > rect.position.x,
			"by a wall standing in from it")

	var past_the_mouth: Array[Vector2i] = trees.slice(1)
	var pitted := DrawnStreetMap.drawn(_CRASH_MAIN_ROAD, past_the_mouth)
	var pits := FixtureGroundRule.new(pitted)
	var in_a_pit := SealPlanner.place_hard_on(rows, pitted, segment, "roadblock", true, doors)
	t.check(in_a_pit.all(func(body: EventPlan) -> bool: return _doors_before(doors, pitted.tile_rect_to_world(rect),
			body.body_ground().box()).is_empty()), "with trees past the mouth the door is still left open")
	t.check(in_a_pit.any(func(body: EventPlan) -> bool:
			return pits.stands_in_a_pit(body.row(), body.placed_at(), body.faces())), "by a wall standing in a pit")

## How many tiles in from its street's `a` end the wall at `at_a` stands, checked to be one straight row over no
## fixture's foot and in no tree's pit.
func _wall_tiles_in(t: TestRunner, map: CityMap, segment: StreetNetwork.Segment, at_a: bool) -> int:
	var rule := FixtureGroundRule.new(map)
	var wall := SealPlanner.place_hard_on(Shipped.rows(), map, segment, "roadblock", at_a)
	var along := map.world_to_tile(wall[StreetSpread.ROAD].placed_at()).x
	for body in wall:
		t.check(map.world_to_tile(body.placed_at()).x == along, "the wall is one row across its street")
		t.check(not rule.stands_over_a_foot(body.row(), body.placed_at(), body.faces()),
				"and its body at %s stands over nothing" % body.placed_at())
	return along - segment.tile_rect().position.x
