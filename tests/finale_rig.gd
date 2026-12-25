extends RefCounted
## **The cases behind `test_finale_a.gd`, `_b.gd` and `_c.gd`; not a suite itself.** Each part runs
## the cases it owns, so no suite runs two minutes serial; the parts together make every check the
## one suite made.
## The escape: the two chains through the city, the walls off them, the clock, and what a lost
## section costs.
##
## **What is asserted here is the shape of the walk rather than any number in it.** The chains are
## grown from the city's own lattice, so nothing about their length or their exact route is stable
## across a seed — what has to be true on every seed is that there are two of them, that they do
## not overlap, that each passes three distinct pieces of calm ground on its way to its own edge,
## and that everything off them is shut.
##
## **Its cities come from the cache of generated cities** (`tests/city_map_cache.gd`): each
## seed's city is generated once in the test process and every case is handed a copy of its own,
## the same city `CityGenerator.generate()` builds for the seed.

const MapCache := preload("res://tests/city_map_cache.gd")
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const HUD_SCENE := preload("res://scenes/ui/hud.tscn")
const Main := preload("res://src/main.gd")
const Hud := preload("res://src/ui/hud.gd")
const RoadblockRig := preload("res://tests/escape_roadblock_rig.gd")
const Reach := preload("res://tests/seal_reach_rig.gd")
const GivenPlanner := preload("res://tests/given_planner.gd")
const Boot := preload("res://tests/booted_main.gd")
const UI := preload("res://tests/ui_screens.gd")
## Where the resumed-escape test writes the save it boots from — never the player's own.
const _SCRATCH_SAVE := "user://test_finale_scratch.json"
## The seed the player played the escape on and could not win (inbox #771 in minty-lemur), from the building, and
## the tile on the tunnel chain's street where the second band's guard caught her.
const PLAYERS_SEED := 4216201080
const WHERE_THE_PLAYER_WAS_CAUGHT := Vector2i(74, 24)

## Four cities rather than one. A chain is a search over a generated lattice and the thing most
## likely to go wrong about it — a park the walk cannot reach, an exit behind a wall — is a
## property of one city's own geometry, so a single seed proves nothing about the next.
const SEEDS := [4242, 1, 77, 9001]

## Every case of the escape, in the order the one suite ran them.
const CASES: Array[String] = [
	"_test_the_two_chains_part_at_the_door_and_never_meet_again",
	"_test_each_chain_passes_three_distinct_calm_areas",
	"_test_each_chain_reaches_its_own_edge",
	"_test_every_street_off_the_chains_is_sealed",
	"_test_both_exits_are_reachable_through_the_open_cells_alone",
	"_test_both_exits_are_reachable_past_every_body_the_escape_stands",
	"_test_both_exits_are_reachable_past_every_standing_lethal_reach",
	"_test_a_street_of_roadblocks_leaves_a_walk_past_every_reach",
	"_test_no_street_of_the_walk_stands_two_roadblocks",
	"_test_a_roadblock_band_costs_nothing",
	"_test_the_far_guard_leaves_with_his_partner",
	"_test_neither_guard_walks_off_over_a_building",
	"_test_a_lured_off_roadblock_raises_no_mark_over_her",
	"_test_luring_its_guard_off_is_the_way_past_a_roadblock",
	"_test_no_two_roadblocks_notice_her_from_the_same_ground",
	"_test_an_escape_guard_warns_on_the_screen_and_on_top",
	"_test_the_players_seed_is_winnable_past_its_roadblocks",
	"_test_the_escape_stands_its_rows_on_the_days_own_ground",
	"_test_an_alley_mouth_wall_fits_the_mouth",
	"_test_nothing_the_escape_stands_reaches_over_a_building",
	"_test_a_restart_plans_the_same_escape",
	"_test_the_escape_bag_keeps_the_players_order",
	"_test_a_street_stands_one_event_and_a_refused_marble_stays",
	"_test_the_game_draws_the_escape_from_tunings_bag",
	"_test_the_service_exit_is_beside_the_home_block",
	"_test_nothing_the_finale_places_stands_where_she_comes_out",
	"_test_no_lethal_field_covers_the_ground_she_comes_out_on",
	"_test_the_finale_city_grows_no_corridor",
	"_test_main_tints_the_escape_streets_on_its_first_plan_and_on_a_restart",
	"_test_a_burst_leaves_a_crater_as_wide_as_its_own_picture",
	"_test_the_clock_reads_hundredths_only_in_the_finale",
	"_test_each_section_opens_on_its_brief_and_a_loss_on_its_outcome",
	"_test_the_escape_counts_its_time_and_closes_its_charges",
	"_test_the_two_sections_are_the_two_days_after_the_last",
	"_test_only_a_won_last_day_with_every_task_done_hands_over",
	"_test_every_part_word_reaches_its_own_walkable_position",
	"_test_the_escape_owes_no_return_leg",
	"_test_a_days_spec_owes_its_return_leg",
	"_test_nothing_the_escape_places_stands_in_a_street_tree",
	"_test_the_escape_pauses_the_same_way_a_day_does",
	"_test_pause_does_not_open_over_a_section_brief_or_the_epilogue",
	"_test_a_resumed_escape_opens_on_the_title_before_its_first_brief",
	"_test_a_route_rig_carries_the_building_on_into_the_city",
	"_test_a_route_rig_boots_the_city_section_and_walks",
	"_test_a_route_rig_presses_only_the_first_brief_of_a_section",
	"_test_a_handover_does_not_open_on_the_title",
	"_test_the_held_restart_from_the_escape_clears_the_section",
	"_test_a_posted_guard_follows_her_round_the_corner",
	"_test_the_game_walks_her_in_and_the_ending_waits_for_it",
	"_test_the_escape_leaves_its_trucks_to_the_director",
	"_test_an_escape_draws_at_least_two_full_bags",
	"_test_a_walk_past_every_roadblock_is_left_where_a_court_has_two_archways",
	"_test_no_calm_place_of_the_walk_is_shut_by_a_seal_on_the_last_days_ground",
	"_test_a_chain_walks_the_ground_of_no_park_it_is_not_going_to",
	"_test_no_chain_goes_through_an_alley",
	"_test_the_armys_roadblocks_and_guardsmen_stand_whichever_way_the_escape_begins",
]

## The cases at `indices` of `CASES`, in the order given. A case may be a coroutine.
func run_cases(t: TestRunner, indices: Array[int]) -> void:
	for index in indices:
		await call(CASES[index], t)

# --------------------------------------------------------------- the chains ---

## Paints `map` as day 1 of a fresh run would find its blocks (`CityState.begin_day()`), the ground
## the escape is planned on.
static func _paint_day_one(map: CityMap) -> void:
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), 1)
	map.repaint(state)

## Paints `map` as the last day finds its blocks, the ground she walks the escape on.
static func _paint_the_last_day(map: CityMap) -> void:
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), Tuning.RUN_LENGTH_DAYS)
	map.repaint(state)

static func _plan_for(seed_value: int) -> Dictionary:
	var map := MapCache.of(seed_value)
	_paint_day_one(map)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var walk := FinalePlanner.route(map)
	return {"map": map, "plan": walk,
			"placements": DayPlanner.plan_the_escape_city(Shipped.rows(), map, walk,
			rng, _city_spec(),
				GamePlanBuilder.over(map))}

## *"No overlapping routes"*: the choice is made once, at the door, and is the game's verb. The
## cell she leaves from is the one exception, since both walks have to start somewhere.
func _test_the_two_chains_part_at_the_door_and_never_meet_again(t: TestRunner) -> void:
	for seed_value: int in SEEDS:
		var built := _plan_for(seed_value)
		var plan: FinalePlanner.Plan = built["plan"]
		t.check(plan.chains.size() == 2, "seed %d plans two chains" % seed_value)
		var exit_map: CityMap = built["map"]
		var door := exit_map.route_cells().cell_of(
				exit_map.world_to_tile(FinalePlanner.service_exit_world_position(exit_map)))
		var shared: Array[Vector2i] = []
		for cell: Vector2i in plan.chains[0].cells:
			if cell != door and plan.chains[1].cells.has(cell):
				shared.append(cell)
		t.check(shared.is_empty(),
				"seed %d: the two chains share no cell after the door (shared %d)"
				% [seed_value, shared.size()])
		# A guard that the comparison was not vacuous: two empty chains share nothing either.
		t.check(plan.chains[0].cells.size() > 20 and plan.chains[1].cells.size() > 20,
				"seed %d: both chains are real walks (%d and %d cells)"
				% [seed_value, plan.chains[0].cells.size(), plan.chains[1].cells.size()])

## **Neither chain goes through an alley**, as no route of a day does (inbox #2668 in fluffy-panda, the
## player: "let's take the alleys out of the route planning"), and both still arrive.
func _test_no_chain_goes_through_an_alley(t: TestRunner) -> void:
	for seed_value: int in SEEDS:
		var map := MapCache.of(seed_value)
		_paint_day_one(map)
		var walk := FinalePlanner.route(map)
		for chain in walk.chains:
			t.check(chain.complete, "seed %d: the %s chain arrives" % [seed_value, CityExit.name_of(chain.exit_kind)])
		var asked := 0
		for rect in map.alley_lots():
			for tile in map.rect_tiles(rect):
				if map.tile_at(tile) != GameEnums.TileType.ALLEY:
					continue
				asked += 1
				t.check(not walk.open_cells.has(map.route_cells().cell_of(tile)),
						"seed %d: no chain holds the alley tile %s" % [seed_value, tile])
		t.check(asked > 0, "seed %d: there were alley tiles to ask (%d)" % [seed_value, asked])

## *"A single path through the city that crosses three parks (the player can use them to calm down
## or get the baby back to sleep if it wakes up)."* Distinct is the load-bearing word: three stops
## on one park is one place to rest, not three.
func _test_each_chain_passes_three_distinct_calm_areas(t: TestRunner) -> void:
	for seed_value: int in SEEDS:
		var built := _plan_for(seed_value)
		var map: CityMap = built["map"]
		var plan: FinalePlanner.Plan = built["plan"]
		for chain: FinalePlanner.Chain in plan.chains:
			t.check(chain.stops.size() == FinalePlanner.FINALE_PARKS_PER_CHAIN,
					"seed %d: a chain has %d stops" % [seed_value, chain.stops.size()])
			var centres := {}
			for stop: FinalePlanner.CalmArea in chain.stops:
				centres[stop.centre] = true
				t.check(Tile.is_calm(map.tile_at(stop.centre)),
						"seed %d: a stop stands on calm ground" % seed_value)
			t.check(centres.size() == chain.stops.size(),
					"seed %d: every stop on a chain is a different place" % seed_value)
			# And the chain actually reaches each of them, rather than naming them and walking past.
			for stop: FinalePlanner.CalmArea in chain.stops:
				var reached := false
				for tile: Vector2i in stop.tiles:
					if chain.cells.has(map.route_cells().cell_of(tile)):
						reached = true
						break
				t.check(reached, "seed %d: the walk enters the calm it stops at" % seed_value)

## A city whose bridge chain, with every leg a plain shortest walk, crosses its first stop again on the way
## out of its second on the last day's ground.
const STOP_CROSSED_SEED := 4243

## The cities, on the last day's ground, that show each of the three things the escape's rule does, named for
## the leg that the plain shortest walk would run along if the rule were not kept. Each is proved to still
## show it (`_the_plain_walk_crosses`), so a change to the generator that takes the situation away fails here
## and does not leave the case passing on a city that no longer asks anything.
## - a leg to the exit crossing a stop the chain has already left: `4243`;
## - a leg crossing a park of the other chain (`339462`) or one that is a stop of neither (`6`);
## - a leg crossing a stop of its own chain it has not reached yet (`899`).
const _SITUATIONS := {
	STOP_CROSSED_SEED: "left",
	339462: "other",
	6: "neither",
	899: "ahead",
}

## *"A route shouldn't go through it in the first place"* (inbox #2390 in jolly-otter), the escape's
## walk included: a chain walks the ground of **no calm area but its own stops, each met once, in the
## order it stops at them**. The walk's calm areas, every one of the day (`ClosurePlanner.calm_areas()`),
## are read off its nodes and must be the stops, in order: a leg across a stop it has left, across one it
## has not reached yet, across the other chain's park or across a park that is a stop of neither shows as
## a stop met twice, met out of order, or as an area that is none of its stops. **Asked on the last day's
## ground**, the one she walks it on: some of the parks are taken by then, so the stops and the legs are
## others than day 1's.
func _test_a_chain_walks_the_ground_of_no_park_it_is_not_going_to(t: TestRunner) -> void:
	for seed_value: int in SEEDS + _SITUATIONS.keys():
		var shown := what_the_plain_walks_cross(t, seed_value, MapCache.of(seed_value))
		if _SITUATIONS.has(seed_value):
			t.check(shown.has(_SITUATIONS[seed_value]),
					"seed %d: the plain shortest walk still crosses a park (%s) that the chain keeps off" % [seed_value, _SITUATIONS[seed_value]])

## Checks both chains of `map`, the city of `seed_value`, on the last day's ground, and answers the names of what
## their plain shortest legs would cross (`_the_plain_walk_crosses()`). `tests/probes/escape_plain_walks.gd` scans
## cities with it for one that shows a given name.
func what_the_plain_walks_cross(t: TestRunner, seed_value: int, map: CityMap) -> Dictionary:
	_paint_the_last_day(map)
	var grid := ReachabilityGrid.build(map)
	var area_of := {}
	var areas := ClosurePlanner.calm_areas(map)
	for at in areas.size():
		for tile in map.rect_tiles(areas[at].rect):
			var node := grid.node_at(tile)
			if node >= 0 and Tile.is_calm(map.tile_at(tile)):
				area_of[node] = at
	var plan := FinalePlanner.route(map)
	var stops_of: Array[Array] = []
	for chain: FinalePlanner.Chain in plan.chains:
		var stop_areas: Array[int] = []
		for stop: FinalePlanner.CalmArea in chain.stops:
			stop_areas.append(area_of[stop.nodes[0]])
		stops_of.append(stop_areas)
	var shown := {}
	for index in plan.chains.size():
		var chain: FinalePlanner.Chain = plan.chains[index]
		var met: Array[int] = []
		for node in chain.nodes:
			var at: int = area_of.get(node, -1)
			if at >= 0 and (met.is_empty() or met[met.size() - 1] != at):
				met.append(at)
		t.check(met == stops_of[index],
				"seed %d: a chain walks the calm areas of its stops once each, in order, and no other (%s, its stops %s)"
				% [seed_value, met, stops_of[index]])
		var taken: Dictionary = {}
		if index == 1:
			taken = plan.chains[0].cells.duplicate()
			taken.erase(grid.cell_of(chain.nodes[0]))
		for kind: String in _the_plain_walk_crosses(grid, chain, taken, area_of, stops_of[index], stops_of[1 - index]):
			shown[kind] = true
	return shown

## What the plain shortest legs of `chain` (each from where the last leg ended to the nearest node of its
## next stop, the exit last, with `taken` the other chain's cells as wall and no calm area as wall) cross
## beyond the area they leave and the area they go to, as a set of names: `"left"` a stop the chain has
## left already, `"ahead"` a stop it has not reached yet, `"other"` a stop of the other chain, `"neither"`
## an area that is a stop of no chain. The legs are read off the chain's own nodes, which end each leg at
## the first node of its target.
func _the_plain_walk_crosses(grid: ReachabilityGrid, chain: FinalePlanner.Chain, taken: Dictionary,
		area_of: Dictionary, own: Array[int], other: Array[int]) -> Dictionary:
	var kinds := {}
	var at := 0
	for leg in own.size() + 1:
		var wanted := {}
		if leg < chain.stops.size():
			for node in chain.stops[leg].nodes:
				wanted[node] = true
		else:
			wanted[chain.nodes[chain.nodes.size() - 1]] = true
		var to := at
		while to < chain.nodes.size() and not wanted.has(chain.nodes[to]):
			to += 1
		if to >= chain.nodes.size():
			break
		var allowed: Array[int] = []
		if leg > 0:
			allowed.append(own[leg - 1])
		if leg < own.size():
			allowed.append(own[leg])
		for node in _the_plain_shortest_walk(grid, chain.nodes[at], wanted, taken):
			var area: int = area_of.get(node, -1)
			if area < 0 or allowed.has(area):
				continue
			var held := own.find(area)
			if held >= 0:
				kinds["left" if held < leg else "ahead"] = true
			elif other.has(area):
				kinds["other"] = true
			else:
				kinds["neither"] = true
		at = to
	return kinds

## The nodes of the shortest walk from `from` to the nearest of `wanted`, over every node but those in
## `taken` cells, breadth first in the order the grid lists neighbours.
func _the_plain_shortest_walk(grid: ReachabilityGrid, from: int, wanted: Dictionary,
		taken: Dictionary) -> Array[int]:
	var previous := {from: -1}
	var queue: Array[int] = [from]
	var head := 0
	var found := from if wanted.has(from) else ReachabilityGrid.NONE
	while head < queue.size() and found == ReachabilityGrid.NONE:
		var node: int = queue[head]
		head += 1
		for edge: Array in grid.neighbours(node):
			var next: int = edge[0]
			if previous.has(next) or taken.has(grid.cell_of(next)):
				continue
			previous[next] = node
			if wanted.has(next):
				found = next
				break
			queue.append(next)
	var path: Array[int] = []
	var at := found
	while at != ReachabilityGrid.NONE:
		path.append(at)
		at = previous[at]
	return path

## The tunnel is at the north end of the spine and the bridge at its south end — the two exits
## `CityEdge` draws and already lets her walk into. A chain that ended anywhere else would be a
## walk with no way out at the end of it.
func _test_each_chain_reaches_its_own_edge(t: TestRunner) -> void:
	for seed_value: int in SEEDS:
		var built := _plan_for(seed_value)
		var map: CityMap = built["map"]
		var plan: FinalePlanner.Plan = built["plan"]
		for chain: FinalePlanner.Chain in plan.chains:
			t.check(chain.complete, "seed %d: a chain is walkable end to end" % seed_value)
			var exit := FinalePlanner.exit_tile(map, chain.exit_kind)
			var name := "tunnel" if chain.exit_kind == CityExit.Kind.TUNNEL else "bridge"
			t.check(chain.cells.has(map.route_cells().cell_of(exit)),
					"seed %d: the %s chain reaches its own edge" % [seed_value, name])
			t.check(Tile.is_road(map.tile_at(exit)),
					"seed %d: the %s ends on the spine's own carriageway" % [seed_value, name])
			# And it is the *last* of it: she is out under the portal, not a street short of it.
			var from_the_edge: int = exit.y if chain.exit_kind == CityExit.Kind.TUNNEL \
					else map.size_in_tiles().y - 1 - exit.y
			t.check(from_the_edge <= CityEdge.TUNNEL_DEPTH_TILES,
					"seed %d: and within the portal's own depth of the map edge (%d rows)"
					% [seed_value, from_the_edge])
		t.check(plan.chains[0].exit_kind != plan.chains[1].exit_kind,
				"seed %d: the two chains leave by different ways" % seed_value)
	_check_the_threshold_covers_the_last_row_and_not_the_tile_before(t)

## The threshold (half the last row's depth either side of its centre, `DaySpec.exit_row_px()`) holds her
## centre pressed against the map's edge (her body's radius short of it) on both ways out, and
## stops short of the row before it, the border junction's crossing she is still on. The depth the day's
## start hands the walk is the frontage tile of a street running across, and both last rows are that
## deep. Read off the map's own exit rows, once: the figure does not depend on the seed.
func _check_the_threshold_covers_the_last_row_and_not_the_tile_before(t: TestRunner) -> void:
	var map := MapCache.of(SEEDS[0])
	var edge_south := map.world_size().y
	var row_px := map.lattice().across().frontage_tile_px()
	for exit_kind: int in [CityExit.Kind.TUNNEL, CityExit.Kind.BRIDGE]:
		var tunnel := exit_kind == CityExit.Kind.TUNNEL
		var tile := FinalePlanner.exit_tile(map, exit_kind)
		var row := map.tile_to_world(tile).y
		var pressed := Tuning.PLAYER_BODY_RADIUS if tunnel else edge_south - Tuning.PLAYER_BODY_RADIUS
		var name := "tunnel" if tunnel else "bridge"
		t.check(map.grid().size_of(tile).y == row_px, "the %s's last row is %.0f px deep" % [name, row_px])
		t.check(absf(pressed - row) <= row_px * 0.5,
				"her centre pressed to the edge is inside the %s's threshold" % name)
		var before := map.tile_to_world(tile + (Vector2i.DOWN if tunnel else Vector2i.UP)).y
		t.check(absf(before - row) > row_px * 0.5,
				"the row before it, a whole tile back, is outside the %s's threshold" % name)

# ----------------------------------------------------------------- the walls ---

## *"Off the one open route everything is sealed."* Stated over the streets the chains actually
## walk rather than the ones they touch, which is the same question `SealPlanner.runs_through()`
## decides for both the sealing and the events.
func _test_every_street_off_the_chains_is_sealed(t: TestRunner) -> void:
	for seed_value: int in SEEDS:
		var built := _plan_for(seed_value)
		var map: CityMap = built["map"]
		var plan: FinalePlanner.Plan = built["plan"]
		var placements: Array[EventPlan] = built["placements"]
		var sealed_at := {}
		for placement: EventPlan in placements:
			if placement.row().obstructs_within() > 0.0:
				sealed_at[map.world_to_tile(placement.placed_at())] = true
		# The one exempt street is the one she is standing in, not the one the front door opens
		# onto: on the last night she comes out of the service exit and never uses that door.
		var hers := map.street_network().segment_containing(
				map.world_to_tile(FinalePlanner.service_exit_world_position(map)))
		var open_and_unsealed := 0
		var closed := 0
		for segment in map.street_network().segments():
			if not map.has_street(segment.key()):
				continue
			if SealPlanner.runs_through(segment, map.route_cells(), plan.open_cells):
				continue
			if hers and segment.key() == hers.key():
				continue
			var found := false
			for tile in map.rect_tiles(segment.tile_rect()):
				if sealed_at.has(tile):
					found = true
					break
			if found:
				closed += 1
			else:
				open_and_unsealed += 1
		t.check(open_and_unsealed == 0,
				"seed %d: every street off the chains carries a seal (%d did not)"
				% [seed_value, open_and_unsealed])
		t.check(closed > 40, "seed %d: and the city is mostly shut (%d streets)"
				% [seed_value, closed])

## The other half of the same sentence, and the one that decides whether the sequence is playable
## at all: from the service exit, through nothing but the chains' own cells, both ways out can be
## reached. A flood over the plan rather than over the tiles, because the plan is what the sealing
## was stated against.
func _test_both_exits_are_reachable_through_the_open_cells_alone(t: TestRunner) -> void:
	for seed_value: int in SEEDS:
		var built := _plan_for(seed_value)
		var map: CityMap = built["map"]
		var plan: FinalePlanner.Plan = built["plan"]
		var grid := ReachabilityGrid.build(map)
		var start := grid.node_at(map.world_to_tile(FinalePlanner.service_exit_world_position(map)))
		t.check(start >= 0, "seed %d: the service exit is walkable ground" % seed_value)
		var reached := {start: true}
		var queue: Array[int] = [start]
		var head := 0
		while head < queue.size():
			var node: int = queue[head]
			head += 1
			for edge: Array in grid.neighbours(node):
				var next: int = edge[0]
				if reached.has(next) or not plan.open_cells.has(grid.cell_of(next)):
					continue
				reached[next] = true
				queue.append(next)
		for kind: CityExit.Kind in [CityExit.Kind.TUNNEL, CityExit.Kind.BRIDGE]:
			var exit := grid.node_at(FinalePlanner.exit_tile(map, kind))
			t.check(exit >= 0 and reached.has(exit),
					"seed %d: the %s is reached from the door through open cells only"
					% [seed_value, "tunnel" if kind == CityExit.Kind.TUNNEL else "bridge"])

## *"Roadblocks currently are impossible to get past. One sidewalk must be open if they're
## en-route. The escape's street should not have fully blocking events like in the normal game"*
## (inbox #747). The test above floods the plan's cells and ignores what stands in them; this one
## floods the ground itself, with every body the escape puts down built as a real
## `EventInstance` — its own recentring onto the pavement band, its own spread axis across the
## street and its own parts — and a burst's crater built where the burst stands, since the hole
## stays for the rest of the walk. A van that hunts stays parked and solid and a roadblock's band
## stands after its guard has gone, so the bodies standing is what the whole walk looks like.
##
## On an 8px grid of points her centre may stand on: walkable ground under her and a body's
## reach away from every solid piece. Both exits have to be reached from the service exit on
## every seed. Seed 23 is a city whose bridge chain leaves a north-south street through a
## through-alley's mouth in the middle of a block, where a van at the mouth and a roadblock's band
## just south of it can shut the mouth while the street's far sidewalk stays open — the cut a
## sidewalk-by-sidewalk reading cannot see.
const BODY_FLOOD_SEEDS := [4242, 1, 77, 9001, 5, 1234, 31337, 808, 23]
const BODY_FLOOD_STEP := 8.0

func _test_both_exits_are_reachable_past_every_body_the_escape_stands(t: TestRunner) -> void:
	var bodies := 0
	for seed_value: int in BODY_FLOOD_SEEDS:
		var built := _plan_for(seed_value)
		var map: CityMap = built["map"]
		var plan: FinalePlanner.Plan = built["plan"]
		var placements: Array[EventPlan] = built["placements"]
		var blocked := {}
		bodies += _block_every_body(t, map, placements, blocked)
		var reached := _flood_past_the_bodies(map, blocked,
				FinalePlanner.service_exit_world_position(map))
		for kind: CityExit.Kind in [CityExit.Kind.TUNNEL, CityExit.Kind.BRIDGE]:
			var exit := map.tile_to_world(FinalePlanner.exit_tile(map, kind))
			var at := Vector2i(roundi(exit.x / BODY_FLOOD_STEP), roundi(exit.y / BODY_FLOOD_STEP))
			var found := false
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					if reached.has(at + Vector2i(dx, dy)):
						found = true
			t.check(found, "seed %d: the %s is reached from the door past every body standing"
					% [seed_value, "tunnel" if kind == CityExit.Kind.TUNNEL else "bridge"])
	t.check(bodies > 0, "there were escape bodies to stand in the way (%d)" % bodies)

## **And past every lethal reach that stands**: from the door both exits are reached with her
## centre kept outside the reach of every row that stands and ends the day — the van's 54px round
## where it is parked — as well as off every body. A sidewalk kept open past a van's body
## but not past its reach is a walk that ends the section, so the walk rule keeps the ground a
## catch shuts where its row holds its place as ground (`WalkGround.held_by()`,
## `EventDef.catch_shuts_within()`); a pursuer's post counts as well, and the roadblock guard's
## catch lies inside the band.
func _test_both_exits_are_reachable_past_every_standing_lethal_reach(t: TestRunner) -> void:
	var reaches := 0
	for seed_value: int in BODY_FLOOD_SEEDS:
		var built := _plan_for(seed_value)
		var map: CityMap = built["map"]
		var plan: FinalePlanner.Plan = built["plan"]
		var placements: Array[EventPlan] = built["placements"]
		var blocked := {}
		_block_every_body(t, map, placements, blocked)
		reaches += _block_every_standing_reach(t, map, placements, blocked)
		var reached := _flood_past_the_bodies(map, blocked,
				FinalePlanner.service_exit_world_position(map))
		for kind: CityExit.Kind in [CityExit.Kind.TUNNEL, CityExit.Kind.BRIDGE]:
			var exit := map.tile_to_world(FinalePlanner.exit_tile(map, kind))
			var at := Vector2i(roundi(exit.x / BODY_FLOOD_STEP), roundi(exit.y / BODY_FLOOD_STEP))
			var found := false
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					if reached.has(at + Vector2i(dx, dy)):
						found = true
			t.check(found, "seed %d: the %s is reached from the door past every standing lethal reach"
					% [seed_value, "tunnel" if kind == CityExit.Kind.TUNNEL else "bridge"])
	t.check(reaches > 0, "there were standing lethal reaches to keep out of (%d)" % reaches)
	# The rule's own reading of one roadblock, on open sidewalk: it holds her off its guard's catch as
	# well as its band.
	var map: CityMap = _plan_for(SEEDS[0])["map"]
	var ground := WalkGround.new(map)
	var tile := Vector2i.ZERO
	for candidate in map.tiles_of_type(GameEnums.TileType.SIDEWALK):
		if not map.is_on_home_block(candidate):
			tile = candidate
			break
	var band := EventPlan.new(Shipped.rows().escape_roadblock(),
			map.tile_to_world(tile))
	var band_held := ground.held_by(band)
	var pieces := ground.solids_of(band)
	t.check(band_held.size() == pieces.size() + 1,
			"a roadblock holds one piece more than its band: its guard's catch")
	var catch_disc: WalkGround.Solid = band_held[band_held.size() - 1]
	var disc_edge := catch_disc.shape.reach() + Tuning.PLAYER_BODY_RADIUS
	var inside_the_band := 0
	for step in 24:
		var around := Vector2.RIGHT.rotated(TAU * float(step) / 24.0)
		var on_the_ring := catch_disc.centre + around * (disc_edge - 1.0)
		var held_by_a_piece := false
		for piece in pieces:
			held_by_a_piece = held_by_a_piece or piece.stops_her_at(on_the_ring)
		inside_the_band += 1 if held_by_a_piece else 0
	t.check(inside_the_band == 24,
			"and every point of a ring just inside that catch is stopped by the band's own pieces "
			+ "(%d of 24)" % inside_the_band)

## **Where the reach is what decides it, the walk still gets through.** A bag of roadblocks alone, one on
## every street that takes one (`_escape_rows_from()` with a bag of `{"roadblock": 1}`, one marble a
## street), packs the walk with bands and their guards; a placement that kept a sidewalk open past each
## band's body but not past its guard's catch could cut the walk to one exit. So with the rule
## (`WalkGround.held_by()`), both exits are reached from the door past every body and every reach, and
## this is what fails if the walk is not kept open (`WalkOpenRule` answering yes leaves a tunnel or a
## bridge unreached on these seeds). It was a street of standing vans before the vans were sent; the
## roadblocks are the escape's standing lethal reaches now.
const ROADBLOCK_STREET_SEEDS := [1, 7, 8, 39]

func _test_a_street_of_roadblocks_leaves_a_walk_past_every_reach(t: TestRunner) -> void:
	_roadblocks_leave_a_walk_past_every_reach(t, "D", {"roadblock": 1}, "a roadblock a street")
	# The bag drawn twice a street (`C`) stands roadblocks and explosions on a street: the two marbles of
	# a unit leave trial layouts standing in the walk's ground, which only ever gains bodies.
	_roadblocks_leave_a_walk_past_every_reach(t, "C", {"roadblock": 1, "finale_explosion": 1},
			"a roadblock and an explosion a street")

## **A court with two archways is walked in by one and out by the other**, so the walk turns off a street
## into an archway at a tile that need not be the street's midpoint, where a seal stands. Each lattice
## has the seeds whose seal stood over an archway's mouth and cut the walk off the bridge before the walk
## spared the archways (`FinalePlanner.Plan.end_tiles()`), the number of archways handed in as two: the
## game's lattice, and the fixture of blocks of ten (streets of seven and six, the least rows four). The
## seeds differ because a city is a seed's and a lattice's together, and the game's list holds one of
## seeds 73 and 74, which lay one city there (the generator takes 74 where 73 is refused). A case that
## fails with the walk not sparing them, on each lattice.
const TWO_ARCHWAY_GAME_SEEDS := [39, 48, 74, 87]
const TWO_ARCHWAY_FIXTURE_SEEDS := [1, 7, 55]

func _test_a_walk_past_every_roadblock_is_left_where_a_court_has_two_archways(t: TestRunner) -> void:
	var game := func(seed_value: int) -> CityMap:
		return CityGenerator.generate(seed_value, Lattices.housed(Lattices.game(), Lattices.game().sizes().house_rows(), 2))
	var fixture := func(seed_value: int) -> CityMap:
		return CityGenerator.generate(seed_value, Lattices.housed(Lattices.seven_up_six_across(10, 2), 4, 2))
	var game_seeds: Array[int] = []
	game_seeds.assign(TWO_ARCHWAY_GAME_SEEDS)
	var fixture_seeds: Array[int] = []
	fixture_seeds.assign(TWO_ARCHWAY_FIXTURE_SEEDS)
	_roadblocks_leave_a_walk_past_every_reach(t, "D", {"roadblock": 1},
			"two archways, game lattice, a roadblock a street", game_seeds, game)
	_roadblocks_leave_a_walk_past_every_reach(t, "D", {"roadblock": 1},
			"two archways, fixture, a roadblock a street", fixture_seeds, fixture)

func _roadblocks_leave_a_walk_past_every_reach(t: TestRunner, bag_name: String, counts: Dictionary,
		label: String, seeds: Array[int] = [], make := Callable()) -> void:
	if seeds.is_empty():
		seeds.assign(ROADBLOCK_STREET_SEEDS)
	var roadblocks := 0
	for seed_value: int in seeds:
		var map: CityMap = make.call(seed_value) if make.is_valid() else MapCache.of(seed_value)
		_paint_day_one(map)
		var bare := _bare_plan(map, seed_value)
		var placed := _escape_rows_from(map, bare, counts, bag_name)
		for row: EventPlan in placed:
			if row.row_id() == "roadblock":
				roadblocks += 1
		var whole: Array[EventPlan] = []
		whole.assign((bare["seals"] as Array[EventPlan]).duplicate())
		whole.append_array(placed)
		var blocked := {}
		_block_every_body(t, map, whole, blocked)
		_block_every_standing_reach(t, map, whole, blocked)
		var reached := _flood_past_the_bodies(map, blocked,
				FinalePlanner.service_exit_world_position(map))
		for kind: CityExit.Kind in [CityExit.Kind.TUNNEL, CityExit.Kind.BRIDGE]:
			var exit := map.tile_to_world(FinalePlanner.exit_tile(map, kind))
			var at := Vector2i(roundi(exit.x / BODY_FLOOD_STEP), roundi(exit.y / BODY_FLOOD_STEP))
			var found := false
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					if reached.has(at + Vector2i(dx, dy)):
						found = true
			t.check(found, "seed %d, %s: the %s is reached past every roadblock's reach"
					% [seed_value, label, "tunnel" if kind == CityExit.Kind.TUNNEL else "bridge"])
	t.check(roadblocks > 40 or make.is_valid(), "there were streets of roadblocks to walk past (%d)" % roadblocks)

## Marks every grid point within the catch of a row the plan stands that is not mobile and ends the
## day, a pursuer waiting at its post included, measured from where its `EventInstance` stands, and
## answers how many reaches it marked.
static func _block_every_standing_reach(t: TestRunner, map: CityMap,
		placements: Array[EventPlan], blocked: Dictionary) -> int:
	var stage := RoadblockRig.Stage.new(t, map)
	var count := 0
	for placement: EventPlan in placements:
		var def := placement.row()
		if placement.catch_shuts_within() <= 0.0:
			continue
		var instance := stage.stand(placement)
		count += 1
		var centre := instance.global_position
		var reach := def.lethal_reach()
		for gy in range(floori((centre.y - reach) / BODY_FLOOD_STEP),
				ceili((centre.y + reach) / BODY_FLOOD_STEP) + 1):
			for gx in range(floori((centre.x - reach) / BODY_FLOOD_STEP),
					ceili((centre.x + reach) / BODY_FLOOD_STEP) + 1):
				if (Vector2(gx, gy) * BODY_FLOOD_STEP).distance_to(centre) <= reach:
					blocked[Vector2i(gx, gy)] = true
	stage.close()
	return count

## Marks every grid point a solid piece of the plan's bodies keeps her centre off, and answers how
## many bodies it built. Mobile rows have no body (a truck is traffic), and a row that leaves a
## solid successor is built as that successor where it stands (`EventSpawner.successor_of()`).
static func _block_every_body(t: TestRunner, map: CityMap, placements: Array[EventPlan],
		blocked: Dictionary) -> int:
	var stage := RoadblockRig.Stage.new(t, map)
	var count := 0
	for placement: EventPlan in placements:
		var standing := stage.stand(placement)
		for instance: EventInstance in [standing, stage.successor_of(standing)]:
			if instance == null or instance.row().moves() or instance.row().obstructs_within() <= 0.0:
				continue
			count += 1
			for piece in instance.standing_pieces():
				var shape := piece.ground_shape()
				var centre := piece.center()
				var axis := piece.axis()
				var rounding := shape.rounding_radius() if not shape.is_rect() else 0.0
				var reach := shape.reach() + Tuning.PLAYER_BODY_RADIUS
				for gy in range(floori((centre.y - reach) / BODY_FLOOD_STEP),
						ceili((centre.y + reach) / BODY_FLOOD_STEP) + 1):
					for gx in range(floori((centre.x - reach) / BODY_FLOOD_STEP),
							ceili((centre.x + reach) / BODY_FLOOD_STEP) + 1):
						var local := (Vector2(gx, gy) * BODY_FLOOD_STEP - centre) \
								.rotated(-axis.angle())
						if shape.distance_to_spine(local) < rounding + Tuning.PLAYER_BODY_RADIUS:
							blocked[Vector2i(gx, gy)] = true
	stage.close()
	return count

static func _flood_past_the_bodies(map: CityMap, blocked: Dictionary, from: Vector2) -> Dictionary:
	var start := Vector2i(roundi(from.x / BODY_FLOOD_STEP), roundi(from.y / BODY_FLOOD_STEP))
	var reached := {start: true}
	var queue: Array[Vector2i] = [start]
	var head := 0
	var clear := {}
	while head < queue.size():
		var at: Vector2i = queue[head]
		head += 1
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = at + step
			if reached.has(next) or blocked.has(next) or not _she_fits(map, next, clear):
				continue
			reached[next] = true
			queue.append(next)
	return reached

## Her centre may stand on this grid point: the tile under it and the four her body reaches are
## walkable and not closed.
static func _she_fits(map: CityMap, point: Vector2i, cache: Dictionary) -> bool:
	if cache.has(point):
		return cache[point]
	var at := Vector2(point) * BODY_FLOOD_STEP
	var reach := Tuning.PLAYER_BODY_RADIUS - 1.0
	var fits := true
	for offset: Vector2 in [Vector2.ZERO, Vector2(reach, 0), Vector2(-reach, 0),
			Vector2(0, reach), Vector2(0, -reach)]:
		var tile := map.world_to_tile(at + offset)
		if not map.in_bounds(tile) or not map.is_walkable(tile) or map.is_closed(tile):
			fits = false
			break
	cache[point] = fits
	return fits

# ------------------------------------------------------------- the roadblocks ---

## **One roadblock a street**, so a crossing is one band and one guard on her side of it to lure.
## *(Inbox #771 in minty-lemur: "Right now there are for guards and the player adds excitement by just being
## close. Luring away one guard (the challenge) is not enough to make the obstacle survivable")*
## Two bands on a street stand a couple of tiles apart on the same sidewalk, and the second one's
## guard is still posted when she walks past after luring the first one's off. Asked of the game's
## plans, and of plans whose every street draws a roadblock marble: one draw a street holds it by
## construction, and the notice spacing holds it across streets.
func _test_no_street_of_the_walk_stands_two_roadblocks(t: TestRunner) -> void:
	var streets := 0
	for seed_value: int in SEEDS:
		var built := _plan_for(seed_value)
		var map: CityMap = built["map"]
		var plan: FinalePlanner.Plan = built["plan"]
		var placements: Array[EventPlan] = built["placements"]
		for placed: Array[EventPlan] in [placements,
				_roadblocks_everywhere(map, seed_value)]:
			for street: Array in RoadblockRig.roadblock_streets(map, plan, placed):
				streets += 1
				var segment: StreetNetwork.Segment = street[0]
				var stood: Array = street[1]
				t.check(stood.size() == 1, "seed %d: street %s stands one roadblock, not %d"
						% [seed_value, segment.key(), stood.size()])
	t.check(streets > 0, "there were streets with a roadblock to ask about (%d)" % streets)

## **A roadblock's band costs nothing, ever, on a day and in the escape alike; the guard is the
## danger.** *(Inbox #788 in minty-lemur: "No cost at all, ever", of the escape's band; "band costing nothing
## should also apply to a normal day"; "the challenge is the guard not the concrete".)* Walked on
## both the escape's copy and a day's hunting row: the band charges nothing beside it while its
## guards are posted, while the guard on her side warns, while he charges, while he walks away,
## once he is gone, and when it is streamed back in as only the barrier; it stays solid throughout,
## and he still catches her if she walks on into his charge (`_test_luring_its_guard_off_is_the_way_past_a_roadblock`).
func _test_a_roadblock_band_costs_nothing(t: TestRunner) -> void:
	var escape := Shipped.rows().escape_roadblock()
	var day := Shipped.rows().heated(Shipped.rows().by_id("roadblock"),
			Tuning.RESISTANCE_GOAL)
	t.check(escape == day, "the escape's roadblock is a day's at full resistance progress, one row")
	t.check(escape.pursues() and escape.leaves_its_body() and escape.ends_the_day(),
			"the escape's roadblock is still the hunting row: its guard chases and catches")
	t.check(Shipped.rows().by_id("roadblock").peak() == 0.0 and day.peak() == 0.0
			and escape.peak() == 0.0, "the roadblock row, cold and hunting, has no field strength")
	var step := 1.0 / 60.0
	for def: EventDef in [escape, day]:
		var name := "the escape's" if def == escape else "a day's"
		var post := Vector2(400.0, 0.0)
		var beside := post + Vector2(0.0, 70.0)
		# The band a plan stands on open ground, streamed in as a day's is.
		var stage := RoadblockRig.Stage.new(t, WorldMap.open_ground())
		var plan := EventPlan.new(def, post)
		var guard := stage.stand(plan)
		var told := stage.manager.world.where_she_is()
		var strongest := guard.source().contribution_at(beside)
		# In inside his radius: he warns.
		told.tell(post + Vector2(0.0, def.notice_within() - 10.0))
		guard.step(step)
		var warned := guard.is_standing_for_its_notice()
		strongest = maxf(strongest, maxf(guard.source().contribution_at(beside),
				guard.source().contribution_at(told.at())))
		# She stays inside his radius until his warning has run: he charges. She runs; he gives up
		# and walks away.
		var waited := 0
		while guard.is_telegraphing() and waited < int((guard.row().pursuit().warns_for() + 1.0) / step):
			guard.step(step)
			waited += 1
		var charged := false
		var frames := 0
		while not guard.has_given_up() and frames < int(10.0 / step):
			told.tell(guard.global_position + Vector2(0.0, 300.0), Vector2.INF, null, true)
			guard.step(step)
			charged = charged or guard.is_chasing()
			if guard.is_chasing():
				strongest = maxf(strongest, maxf(guard.source().contribution_at(beside),
						guard.source().contribution_at(guard.global_position + Vector2(0.0, 40.0))))
			frames += 1
		var her := told.at()
		told.tell(her)
		var leaving := guard.is_on_its_way_out() and guard.has_lost_its_guard()
		strongest = maxf(strongest, guard.source().contribution_at(beside))
		frames = 0
		while guard.is_on_its_way_out() and frames < int(30.0 / step):
			told.tell(her)
			guard.step(step)
			strongest = maxf(strongest, guard.source().contribution_at(beside))
			frames += 1
		var gone := guard.has_lost_its_guard() and not guard.is_on_its_way_out() and guard.is_solid()
		strongest = maxf(strongest, guard.source().contribution_at(beside))
		t.check(warned and charged and leaving and gone,
				"%s guard warns, charges, is shaken off and leaves the band standing solid" % name)
		t.check(strongest == 0.0,
				"%s band costs nothing posted, warning, charging, left or gone (%.1f/s at most)"
				% [name, strongest])
		# Streamed out and back in, the plan carries the spent guard and it comes back as only the barrier.
		var streamed := stage.stream_out_and_in(plan)
		t.check(streamed.has_lost_its_guard() and streamed.is_solid()
				and streamed.source().contribution_at(beside) == 0.0,
				"%s band streamed back in after its guard was spent is solid and silent" % name)
		stage.close()

## **The far guard leaves too, so the band stands unmanned, on every day.** *(Inbox #771 in minty-lemur, asked
## whether the guard at the far post should leave as well once his partner has been lured off: "He
## leaves too"; inbox #788 in minty-lemur, asked whether on a day as well: "Days too".)* The frame the guard on her
## side starts to walk away, the one at the far post sets off from it the same way: away from her,
## at his partner's pace, gone once he is past `Tuning.OUT_OF_SIGHT` from her, his own node freed
## with him (the way he walks is over walkable ground, which
## `_test_neither_guard_walks_off_over_a_building` walks on a real map); who stands posted, where he
## sets off from and how he paces are `tests/test_event_barrier_post.gd`'s, and one streamed back in
## after its guard was spent comes back with no far guard walking. Walked on the hunting roadblock,
## which is a day's and the escape's alike.
func _test_the_far_guard_leaves_with_his_partner(t: TestRunner) -> void:
	var def := Shipped.rows().heated(Shipped.rows().by_id("roadblock"),
			Tuning.RESISTANCE_GOAL)
	var step := 1.0 / 60.0
	var post := Vector2(400.0, 0.0)
	var atlas := AtlasLibrary.new()
	atlas.acquire(EventPictures.ATLAS_GROUP)
	# The band a plan stands on open ground, streamed in as a day's is, drawn on real frames.
	var stage := RoadblockRig.Stage.new(t, WorldMap.open_ground(), atlas)
	var plan := EventPlan.new(def, post)
	var guard := stage.stand(plan)
	var told := stage.manager.world.where_she_is()
	guard.set_process(true)
	await RoadblockRig.settle(t)
	told.tell(post + Vector2(0.0, def.notice_within() - 10.0))
	guard.step(step)
	var waited := 0
	while guard.is_telegraphing() and waited < int((guard.row().pursuit().warns_for() + 1.0) / step):
		guard.step(step)
		waited += 1
	var frames := 0
	while not guard.is_on_its_way_out() and frames < int(10.0 / step):
		told.tell(guard.global_position + Vector2(0.0, 300.0), Vector2.INF, null, true)
		guard.step(step)
		frames += 1
	var her := told.at()
	told.tell(her)
	t.check(guard.is_on_its_way_out(), "the guard on her side was shaken off and walks away")
	# His node is the look's, made on the drawn frame after the step that sent him.
	await RoadblockRig.settle(t)
	var far_node := guard.get_parent().get_node_or_null("FarGuard")
	t.check(far_node != null and far_node.is_inside_tree(),
			"and the far guard walks on his own node beside the band's")
	# She has come back to stand beside the band, so he has a walk to make before he is out of
	# her sight; where he stands and how he paces is `tests/test_event_barrier_post.gd`'s.
	her = guard.body_position() + Vector2(0.0, 120.0)
	var walked := 0
	while guard.get_parent().get_node_or_null("FarGuard") != null and walked < int(30.0 / step):
		told.tell(her)
		guard.step(step)
		await t.get_tree().process_frame
		walked += 1
	t.check(guard.get_parent().get_node_or_null("FarGuard") == null,
			"his node goes with him (%d frames)" % walked)
	var streamed := stage.stream_out_and_in(plan)
	await RoadblockRig.settle(t)
	t.check(streamed.is_only_its_barrier()
			and streamed.get_parent().get_node_or_null("FarGuard") == null,
			"a band streamed back in after its guard was spent is only the barrier, nobody walking")
	stage.close()
	atlas.release(EventPictures.ATLAS_GROUP)

## **Neither guard walks off over a building.** The guard on her side, shaken off, and on the
## escape's band his partner at the far post walk away over walkable ground
## (`EventDeparture.way_out_from()`, the way `leave_along()` plans on from its end), not in
## a straight line away from her, which from anywhere not level with the band along its street
## crossed the roofs beside it in her view. Walked on the escape's real plan for seed 4242: at every
## band, from 16 bearings, she walks in until his charge, runs straight back until he gives up and
## stands; every frame either guard walks, he stands on a walkable tile. The band at tile (73,50)
## with her standing at (70,50), west of it on the open sidewalk, is the case PR #781's review found
## the far guard on the roof at (76,48) in: it is stood there even where the plan no longer puts a
## band on that tile, lured from the south down its street, and walked off with her at (70,50).
func _test_neither_guard_walks_off_over_a_building(t: TestRunner) -> void:
	var step := RoadblockRig.STEP
	var built := RoadblockRig.plan_for(4242)
	var map: CityMap = built["map"]
	var placements: Array[EventPlan] = built["placements"]
	var walks := 0
	var far_walks := 0
	var bands := _escape_roadblocks(placements)
	for band_plan in bands:
		var group: Array[EventPlan] = [band_plan]
		for bearing in 16:
			var made := RoadblockRig.build(t, map, group)
			var stage: RoadblockRig.Stage = made[0]
			var told := stage.manager.world.where_she_is()
			var guard: EventInstance = made[1][0]
			var band := guard.body_position()
			var toward := Vector2.from_angle(TAU * float(bearing) / 16.0)
			var her := band + toward * (guard.row().notice_within() + 80.0)
			var where := "band %s from %d°" % [map.world_to_tile(band_plan.placed_at()),
					bearing * 360 / 16]
			var caught := false
			# In until his hand goes up, then standing until he charges.
			var frames_in := 0
			while her.distance_to(band) > 40.0 and not guard.is_chasing() \
					and frames_in < int(20.0 / step):
				if guard.is_waiting():
					her -= toward * Tuning.WALK_SPEED * step
				frames_in += 1
				var tile := map.world_to_tile(her)
				if map.in_bounds(tile) and map.is_walkable(tile):
					caught = RoadblockRig.tick(told, made[1], her, false)
				if caught:
					break
			var frames := 0
			while not caught and guard.is_chasing() and frames < int(10.0 / step):
				her += toward * Tuning.RUN_SPEED * step
				caught = RoadblockRig.tick(told, made[1], her, true)
				frames += 1
			if caught or not guard.is_on_its_way_out():
				stage.close()
				continue
			walks += 1
			if _watch_them_walk_off(t, map, told, made[1], her, where):
				far_walks += 1
			stage.close()
	t.check(walks > 0 and far_walks > 0,
			"there were guards walking off to watch (%d, %d with the far guard)" % [walks, far_walks])
	# The reviewed case: she stands at (70,50), west of the band on the open sidewalk, when the guard
	# on her side gives up, so both guards' ways are planned from there. The escape's plan for
	# this seed may stand no band on that tile (the case is one it once did), so the band is the
	# escape's row handed to the streaming at the tile when the plan has none there.
	var reviewed := Vector2i(73, 50)
	var reviewed_plan: EventPlan = null
	for band_plan in bands:
		if map.world_to_tile(band_plan.placed_at()) == reviewed:
			reviewed_plan = band_plan
	if reviewed_plan == null:
		reviewed_plan = EventPlan.new(Shipped.rows().escape_roadblock(),
				map.tile_to_world(reviewed))
	var group: Array[EventPlan] = [reviewed_plan]
	var made := RoadblockRig.build(t, map, group)
	var stage: RoadblockRig.Stage = made[0]
	var told := stage.manager.world.where_she_is()
	var guard: EventInstance = made[1][0]
	var her := map.tile_to_world(Vector2i(70, 50))
	var frames := 0
	while guard.is_waiting() and frames < int(20.0 / step):
		RoadblockRig.tick(told, made[1], her, false)
		frames += 1
	t.check(not guard.is_waiting(), "the band at (73,50) notices her standing at (70,50)")
	guard.give_up_the_chase()
	t.check(guard.is_on_its_way_out(), "and its guard gives up and walks away")
	t.check(_watch_them_walk_off(t, map, told, made[1], her,
			"the band at (73,50), with her at (70,50)"),
			"and the band at (73,50), with her at (70,50), sent its far guard off")
	stage.close()

## Steps `instances` (one band, its guard on her side already walking away) with her standing at
## `her` until he is gone, and checks every frame he walks that he stands on a walkable tile of
## `map`; then does the same for the guard at the far post, whose walk is the barrier post's own
## (`RoadblockParts`, built on the band as the event builds it and sent off from `her`'s side the
## way his partner's leaving sends him). Answers whether the far guard walked.
func _watch_them_walk_off(t: TestRunner, map: CityMap, told: WhereSheIs,
		instances: Array[EventInstance], her: Vector2,
		where: String) -> bool:
	var guard := instances[0]
	var frames := 0
	while guard.is_on_its_way_out() and frames < int(30.0 / RoadblockRig.STEP):
		RoadblockRig.tick(told, instances, her, false)
		frames += 1
		var tile := map.world_to_tile(guard.global_position)
		if guard.is_on_its_way_out() and not map.is_walkable(tile):
			t.check(false, "%s: a guard walking off stands on %s, not walkable ground"
					% [where, tile])
			return false
	var far_where := WhereSheIs.nowhere()
	far_where.tell(her)
	var parts := RoadblockParts.on(t, guard.row(), guard.body_position(), map, far_where)
	parts.lose_the_guard()
	var far_walked := parts.post.where_the_far_guard_walks() != Vector2.INF
	frames = 0
	while parts.post.where_the_far_guard_walks() != Vector2.INF \
			and frames < int(30.0 / RoadblockRig.STEP):
		parts.tick(RoadblockRig.STEP)
		frames += 1
		var tile := map.world_to_tile(parts.post.where_the_far_guard_walks())
		if parts.post.where_the_far_guard_walks() != Vector2.INF and not map.is_walkable(tile):
			t.check(false, "%s: a guard walking off stands on %s, not walkable ground"
					% [where, tile])
			parts.release()
			return far_walked
	parts.release()
	return far_walked

## **And nothing over her head says otherwise.** A posted band's guard has not noticed her yet, so
## inside its outer radius it raises the `SOON` mark (`WarningBoard.warn_about_the_ground_she_is_on()`),
## as every lethal row waiting for her does. A band whose guard has left for good waits for
## nobody: he never notices her or charges again, so it raises nothing, or the walk past a band
## that costs nothing would be made under a warning of a catch that cannot come.
func _test_a_lured_off_roadblock_raises_no_mark_over_her(t: TestRunner) -> void:
	# A manager handed open ground drawn in a node of its own and a run (`EventSurroundings.on()`,
	# then `EventManager.setup()`, as the building is set up), with the band a plan the escape
	# would have planned (`EventStreaming.add()`), streamed in by the streaming the day runs.
	var holder := WorldContext.new()
	t.add_child(holder)
	var open_ground := WorldMap.open_ground()
	var run := RunState.new()
	var manager := EventManager.new(Shipped.rows(), EventSurroundings.new()
			.on(open_ground).drawn_in(holder))
	manager.setup(run)
	t.add_child(manager)
	var band_plan := EventPlan.new(Shipped.rows().escape_roadblock(),
			Vector2(1000.0, 1000.0))
	manager.start_recipe([band_plan] as Array[EventPlan], DaySpec.for_day(1), 1,
			band_plan.placed_at())
	# The walk's own tick is off, so the only board at work is the rig's own, asked synchronously
	# (a tick would step the band's guard first).
	manager.set_physics_process(false)
	var board := WarningBoard.new(manager.world)
	var band := manager.event_of(band_plan)
	var at: Vector2 = band.global_position + Vector2(0.0, band.heard_within() - 20.0)
	var first := _stand_her_at(t, manager, at)
	board.warn_about_the_ground_she_is_on()
	t.check(first.alert_level() == Stroller.Alert.SOON,
			"a posted band's guard waiting for her raises the mark inside its outer radius")
	# Its guard noticing her, charging and shaken off, then the plan streamed out and in: the band
	# comes back as only the barrier (`EventBarrierPost`), no guard to notice her again.
	var step := RoadblockRig.STEP
	var told := manager.world.where_she_is()
	told.tell(band.global_position + Vector2(0.0, band.row().notice_within() - 10.0))
	band.step(step)
	var waited := 0
	while band.is_telegraphing() and waited < int((band.row().pursuit().warns_for() + 1.0) / step):
		band.step(step)
		waited += 1
	var frames := 0
	while not band.has_given_up() and frames < int(60.0 / step):
		told.tell(band.global_position + Vector2(0.0, 300.0), Vector2.INF, null, true)
		band.step(step)
		frames += 1
	t.check(band.has_given_up(), "the band's guard charges and is shaken off")
	# Through the manager's own streaming: out beyond the radius and the hysteresis, and out of sight
	# of the band, then back in as she comes near.
	var beyond := Tuning.EVENT_STREAM_RADIUS + Tuning.EVENT_STREAM_HYSTERESIS + Tuning.OUT_OF_SIGHT
	manager.stream_around(band_plan.placed_at() + Vector2(beyond + 100.0, 0.0))
	t.check(manager.event_of(band_plan) == null, "the band is streamed out as she walks away")
	manager.stream_around(band_plan.placed_at())
	band = manager.event_of(band_plan)
	# A stroller of her own for the spent band, so no mark of the posted one's is still up on her
	# (a raised mark stays its hold, `WarningBoard.WARNING_HOLD`, a fresh one has none).
	var second := _stand_her_at(t, manager, at)
	board.warn_about_the_ground_she_is_on()
	t.check(second.alert_level() == Stroller.Alert.NONE,
			"a band whose guard has left for good raises nothing over her head")
	for her: Stroller in [first, second]:
		her.remove_from_group("player")
		her.free()
	manager.use_player(null)
	manager.free()
	holder.free()

## A stroller at `at` that `manager` watches (`EventManager.use_player()`), its own physics off.
func _stand_her_at(t: TestRunner, manager: EventManager, at: Vector2) -> Stroller:
	var her := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	her.add_child(camera)
	t.add_child(her)
	her.set_physics_process(false)
	her.add_to_group("player")
	her.global_position = at
	manager.use_player(her)
	return her

## **The target, walked on the plan's own streets.** On every roadblock street of the walk, in
## both directions, along the middle of its open sidewalk: walking straight past the band with its
## guards posted is caught, and after luring the guard on her side off — in until he charges,
## back at a run until he gives up, waiting until he has gone — walking on past it meets no guard
## and costs the meter nothing, even awake, with the baby an earlier bang has just woken. The rig is
## `tests/escape_roadblock_rig.gd`; `tests/probes/escape_roadblock_cost.gd` prints the same walks
## over more seeds.
func _test_luring_its_guard_off_is_the_way_past_a_roadblock(t: TestRunner) -> void:
	var crossings := 0
	for seed_value: int in [4242, 77]:
		var built := RoadblockRig.plan_for(seed_value)
		var map: CityMap = built["map"]
		var plan: FinalePlanner.Plan = built["plan"]
		var placements: Array[EventPlan] = built["placements"]
		for street: Array in RoadblockRig.roadblock_streets(map, plan, placements):
			var segment: StreetNetwork.Segment = street[0]
			var group: Array[EventPlan] = []
			group.assign(street[1])
			var line := RoadblockRig.her_line(t, map, segment, group)
			t.check(not line.is_empty(), "seed %d: street %s keeps a sidewalk open past its band"
					% [seed_value, segment.key()])
			if line.is_empty():
				continue
			for forward: bool in [true, false]:
				crossings += 1
				var from: Vector2 = line[0] if forward else line[1]
				var to: Vector2 = line[1] if forward else line[0]
				var where := "seed %d street %s %s" % [seed_value, segment.key(),
						"forward" if forward else "back"]
				var posted := RoadblockRig.walk(t, map, group, from, to,
						RoadblockRig.Meter.new(Tuning.EXCITEMENT_WAKE_THRESHOLD, false))
				_check_a_posted_walk_is_caught(t, where, posted)
				var lured := RoadblockRig.lure(t, map, group, from, to,
						RoadblockRig.Meter.new(Tuning.EXCITEMENT_WAKE_THRESHOLD, false))
				var after: Dictionary = lured["after"]
				t.check(not lured["lure"]["caught"] and lured["lure"]["charged"] == 1,
						"%s: the guard on her side charges and is run off" % where)
				if after.is_empty():
					continue
				t.check(not after["caught"] and after["charged"] == 0,
						"%s: walking on past the band after the lure meets no guard" % where)
				t.check(after["strongest"] == 0.0 and after["cost"] == 0.0,
						"%s: and the band charges her nothing on the way (%.1f/s at most, %.1f points)"
						% [where, after["strongest"], after["cost"]])
	t.check(crossings > 0, "there were roadblock crossings to walk (%d)" % crossings)

## **Every walk straight past a posted guard is caught**, on every crossing: the walk is the control
## that shows the lure walk beside it is not walking past nothing, and the player's rule is that
## luring the guard off is the way past (inbox #771 in minty-lemur). The warning runs its clock
## while she walks on, so the charge starts with her about level with the band, and it closes the
## gap at 51px/s more than her walk: on every street the rig walks her along the sidewalk to where
## the ground ends, and a charge that has begun is followed on (`RoadblockRig.TAIL`) until it has
## caught her, **round the corner where her street ends sooner**, since he follows her round
## buildings (`ChaseWay`) and turning the next corner is no way past him (inbox #1534 in
## velvet-alpaca).
static func _check_a_posted_walk_is_caught(t: TestRunner, where: String, posted: Dictionary) -> void:
	t.check(posted["caught"] and posted["charged"] > 0,
			"%s: walking straight past a posted guard is caught (%d charged)" % [where, posted["charged"]])

## **He follows her round the corner.** *(Inbox #1534 in velvet-alpaca, asked whether a walker who
## goes straight past a posted guard and turns the next corner before he reaches her may get away:
## "sure, your pick", the pick being that he follows her round it.)* Walking straight past his post
## where his street ends sooner than his charge reaches her, and turning the corner round the
## building she walked beside, is caught as a straight walk is. One interaction on a hand-drawn map
## (`_a_street_that_ends_at_a_corner()`): she walks up the sidewalk beside the building, past the
## band, and once he charges turns the first corner into the cross street, hugging the building's
## face, and on round it (`RoadblockRig.walk()`). A chase straight at her slides along the face she
## is round, keeping only the sliver of its step that runs along it, and loses her; his way round
## (`PursuitSpec.walks_round_buildings()`, `ChaseWay`) brings him round the corner after her. With the
## band 48, 80 and 112px short of the cross street. A straight walker on a planned street is caught
## some 290 to 410px past the band (`tests/probes/escape_roadblock_cost.gd` prints it), but on this
## hand-drawn street her lane runs along its far edge and his way to it runs round his own band's
## end, so he reaches her later, after she has turned the corner; the walk below checks both on
## each band (she turned it, and he caught her).
func _test_a_posted_guard_follows_her_round_the_corner(t: TestRunner) -> void:
	var map := _a_street_that_ends_at_a_corner()
	var def := Shipped.rows().escape_roadblock()
	var lane := map.tile_to_world(Vector2i(_CORNER_STREET.end.x - 1, 0)).x
	var corner := float(_CORNER_STREET.position.y * Tuning.TILE_SIZE)
	for post_row: int in [_CORNER_STREET.position.y + 1, _CORNER_STREET.position.y + 2,
			_CORNER_STREET.position.y + 3]:
		var post := map.tile_to_world(Vector2i(_CORNER_STREET.position.x + 1, post_row))
		var group: Array[EventPlan] = [EventPlan.new(def, post)]
		# She starts out of his notice, twice its radius short of the band.
		var from := Vector2(lane, post.y + 2.0 * def.notice_within())
		var to := Vector2(lane, corner - _CROSS_STREET_TILES * Tuning.TILE_SIZE)
		var walked := RoadblockRig.walk(t, map, group, from, to, RoadblockRig.Meter.new(0.0, true))
		t.check(walked["charged"] == 1 and int(walked["turned"]) > 0,
				"the band %.0fpx short of the cross street: he charges and she turns the corner (%d turns)"
				% [post.y - corner, walked["turned"]])
		t.check(walked["caught"], "the band %.0fpx short of the cross street: he follows her round the corner and catches her (at %s)"
				% [post.y - corner, map.world_to_tile(walked["at"])])

## Her street in `_a_street_that_ends_at_a_corner()`, in tiles: six wide, running north to the cross
## street.
const _CORNER_STREET := Rect2i(10, 8, 6, 40)
## How wide the building between her street and the next is, in tiles, and the cross street across
## the top of both.
const _CORNER_BUILDING_TILES := 2
const _CROSS_STREET_TILES := 6

## **A street that ends at a corner**: `_CORNER_STREET`, open sidewalk between buildings, meets a
## cross street `_CROSS_STREET_TILES` deep across its north end, which runs east past a building
## `_CORNER_BUILDING_TILES` wide and turns back south down the next street, as wide as hers. Every
## other tile is building, so the only way on from the end of her street is round the corner. The
## generator makes no street exactly like this (parallel streets stand a block apart, and a street has
## a carriageway); the shape a player meets is a building two tiles wide between her street and an
## alley, the narrowest the generator leaves beside one, where a straight chase is held behind it.
static func _a_street_that_ends_at_a_corner() -> CityMap:
	var size := Vector2i(_CORNER_STREET.end.x + _CORNER_BUILDING_TILES + _CORNER_STREET.size.x + 4,
			_CORNER_STREET.end.y)
	var map := CityMap.new(Lattices.game(), size)
	map.fill_rect(Rect2i(Vector2i.ZERO, size), GameEnums.TileType.BUILDING)
	map.fill_rect(_CORNER_STREET, GameEnums.TileType.SIDEWALK)
	var next := Rect2i(_CORNER_STREET.end.x + _CORNER_BUILDING_TILES, _CORNER_STREET.position.y,
			_CORNER_STREET.size.x, _CORNER_STREET.size.y)
	map.fill_rect(next, GameEnums.TileType.SIDEWALK)
	map.fill_rect(Rect2i(_CORNER_STREET.position.x, _CORNER_STREET.position.y - _CROSS_STREET_TILES,
			next.end.x - _CORNER_STREET.position.x, _CROSS_STREET_TILES), GameEnums.TileType.SIDEWALK)
	return map

## **One guard at a time, wherever the two bands stand.** No two of the escape's roadblocks stand
## where one's guard notices her while she deals with the other: their notices, each
## `EventDef.notice_within()` round its band, never overlap
## (`OneNoticeRule._keeps_its_notice_to_itself()`). *(Inbox #771 in minty-lemur, 2026-10-18:
## "two roadblocks are right next to each other and the second guard is invisible (hidden) until
## it already charges".)* One a street keeps two off one street; this keeps two apart across a
## junction or a corner as well.
func _test_no_two_roadblocks_notice_her_from_the_same_ground(t: TestRunner) -> void:
	var pairs := 0
	for seed_value: int in SEEDS:
		var built := _plan_for(seed_value)
		var map: CityMap = built["map"]
		var plan: FinalePlanner.Plan = built["plan"]
		var placements: Array[EventPlan] = built["placements"]
		# The game's plan, and the most bands the escape can stand: a roadblock drawn for every slot.
		for bands: Array[EventPlan] in [_escape_roadblocks(placements),
				_roadblocks_everywhere(map, seed_value)]:
			var stands := _stand_points(t, map, bands)
			for i in bands.size():
				for j in range(i + 1, bands.size()):
					pairs += 1
					var gap := stands[i].distance_to(stands[j])
					var apart := bands[i].row().notice_within() + bands[j].row().notice_within()
					t.check(gap >= apart, "seed %d: the roadblocks at %s and %s stand %.0fpx apart, at least the %.0fpx their two notices take"
							% [seed_value, map.world_to_tile(bands[i].placed_at()),
							map.world_to_tile(bands[j].placed_at()), gap, apart])
	t.check(pairs > 0, "there were pairs of roadblocks to measure (%d)" % pairs)

## Whether `item` draws on `layer`: the absolute depth a node asked onto the layer
## (`DrawLayer.draw_on()`, which the event calls on its own node on the drawn frame) draws at.
func _is_drawn_on(item: CanvasItem, layer: int) -> bool:
	var reference := Node2D.new()
	DrawLayer.draw_on(reference, layer)
	var drawn := not item.z_as_relative and item.z_index == reference.z_index
	reference.free()
	return drawn

## Where each of `bands` stands once it is built: its body's place (`EventInstance.body_position()`),
## which is where its guard waits and notices her from. Built the way the game builds them
## (streamed in on the map) and read off the instance, then freed.
func _stand_points(t: TestRunner, map: CityMap, bands: Array[EventPlan]) -> Array[Vector2]:
	var stage := RoadblockRig.Stage.new(t, map)
	var points: Array[Vector2] = []
	for band in bands:
		points.append(stage.stand(band).body_position())
	stage.close()
	return points

## **An escape guard warns on the screen and in front of everything round him.** *(Inbox #771 in minty-lemur,
## 2026-10-18: "the second guard is invisible (hidden) until it already charges"; inbox #788 in minty-lemur: the
## warning is visible on screen.)* Walked: she comes at each of the game's roadblocks on two seeds'
## cities, and at every roadblock the escape can stand there, in a straight line from all round it, with the camera's view led by her walk as `Stroller` leads it
## (`RoadblockRig.view_round()`), and on the frame his hand goes up the whole of his raised-hand
## picture at his post (`EventFootprints.warning_guard_rect()`) is inside that view, he is drawn above
## the street's other figures (`DrawLayer.Layer.WARNING`); on every approach that ends in his
## charge, his hand went up first; once he charges, he sorts
## with the street again. The approaches on which the radius alone would have warned her with him
## off the view are counted, so the view's part in the notice is shown to be doing something.
func _test_an_escape_guard_warns_on_the_screen_and_on_top(t: TestRunner) -> void:
	var step := RoadblockRig.STEP
	var warned := 0
	var outside := 0
	var charges := 0
	var off_by_the_radius := 0
	var atlas := AtlasLibrary.new()
	atlas.acquire(EventPictures.ATLAS_GROUP)
	for seed_value: int in [4242, 77]:
		var built := RoadblockRig.plan_for(seed_value)
		var map: CityMap = built["map"]
		var plan: FinalePlanner.Plan = built["plan"]
		var placements: Array[EventPlan] = built["placements"]
		# The game's own bands, and every band the escape can stand, a roadblock drawn for every
		# street's slot: the bag draws few, and only the second set is sure to hold a band on a
		# street running either way, and the approaches the radius alone would have warned from off
		# the view, which only a north-south street has.
		var bands := _escape_roadblocks(placements)
		bands.append_array(_roadblocks_everywhere(map, seed_value))
		for band_plan in bands:
			var group: Array[EventPlan] = [band_plan]
			for bearing in 16:
				var made := RoadblockRig.build(t, map, group, atlas)
				var stage: RoadblockRig.Stage = made[0]
				var told := stage.manager.world.where_she_is()
				var guard: EventInstance = made[1][0]
				# Drawn on the real frames this loop waits for, which take the draw layer.
				guard.set_process(true)
				var band := guard.body_position()
				var toward := Vector2.from_angle(TAU * float(bearing) / 16.0)
				var her := band + toward * (guard.row().notice_within() + 80.0)
				var radius_alone_seen := false
				var charged := false
				var warned_here := false
				var open_walk := true
				var where := "seed %d band %s from %d°" % [seed_value,
						map.world_to_tile(band_plan.placed_at()), bearing * 360 / 16]
				var frames_in := 0
				while her.distance_to(band) > 40.0 and not charged and frames_in < int(20.0 / step):
					frames_in += 1
					# In until his hand goes up, then standing until he charges.
					if guard.is_waiting():
						her -= toward * Tuning.WALK_SPEED * step
					var tile := map.world_to_tile(her)
					var inside := her.distance_to(band) <= guard.row().notice_within()
					if not map.in_bounds(tile) or not map.is_walkable(tile):
						open_walk = open_walk and not inside
						continue
					open_walk = open_walk and not (inside and not map.clear_line(band, her))
					var view := RoadblockRig.view_round(her, -toward)
					var was_waiting := guard.is_waiting()
					if was_waiting and not radius_alone_seen and inside \
							and map.clear_line(band, her):
						radius_alone_seen = true
						if not view.encloses(EventFootprints.warning_guard_rect(
								guard.runs_vertically(), band, her)):
							off_by_the_radius += 1
					RoadblockRig.tick(told, made[1], her, false, -toward)
					# The layer is taken on the drawn frame, from what the tick left: a real frame
					# where the draw layer is read, which is when his hand goes up and when he charges.
					if (was_waiting and guard.is_standing_for_its_notice()) or guard.is_chasing():
						await RoadblockRig.settle(t)
					if was_waiting and guard.is_standing_for_its_notice():
						warned += 1
						warned_here = true
						t.check(view.encloses(EventFootprints.warning_guard_rect(
								guard.runs_vertically(), band, her)),
								"%s: his raised hand goes up in her view" % where)
						t.check(_is_drawn_on(guard, DrawLayer.Layer.WARNING),
								"%s: and he is drawn above the street round him" % where)
						if open_walk:
							outside += 1
					if guard.is_chasing():
						charged = true
						charges += 1
						t.check(warned_here,
								"%s: his hand went up before he charged" % where)
						t.check(_is_drawn_on(guard, DrawLayer.Layer.ENTITIES),
								"%s: once he charges he sorts with the street again" % where)
				stage.close()
	t.check(warned > 0 and outside > 0,
			"there were warnings to watch (%d, %d on open ground)" % [warned, outside])
	t.check(charges > 0, "and charges to ask about (%d)" % charges)
	t.check(off_by_the_radius > 0,
			"and approaches the radius alone would have warned from off the view (%d)"
			% off_by_the_radius)
	atlas.release(EventPictures.ATLAS_GROUP)

## The escape's roadblocks a plan of `seed_value` on `map` stands when every street draws a
## roadblock marble: every band the placement rules let the escape stand there.
static func _roadblocks_everywhere(map: CityMap, seed_value: int) -> Array[EventPlan]:
	return _escape_rows_from(map, _bare_plan(map, seed_value), {"roadblock": 1})

## The plan's own roadblocks, the escape's copy of the row.
static func _escape_roadblocks(
		placements: Array[EventPlan]) -> Array[EventPlan]:
	var found: Array[EventPlan] = []
	for placement in placements:
		if placement.row() == Shipped.rows().escape_roadblock():
			found.append(placement)
	return found

## **The seed the player could not win, booted the way the player booted it.** *(Inbox #771 in minty-lemur,
## 2026-10-18: "the seed you gave me for testing the escape is still unwinnable. two roadblocks are
## right next to each other and the second guard is invisible (hidden) until it already charges")*
## Seed 4216201080 from the building, walked out of the service door through the real `main.tscn`
## (as `tests/test_escape_invisible_wall.gd` does), and the city section's own plan read off the
## city it built: the street the player was caught on stands one band at most; no two bands
## notice her from the same ground; from the door both exits are reached past every body standing
## for the walk; and on every roadblock street, both ways, from the asleep baby every attempt at
## the city starts with, walking straight past a posted guard is caught while luring him off and
## walking on is not, and costs nothing.
func _test_the_players_seed_is_winnable_past_its_roadblocks(t: TestRunner) -> void:
	var run := RunState.new()
	run.start_run(PLAYERS_SEED)
	run.header().set_day(1)
	run.facts().set_escape_section(DaySpec.Section.BUILDING)
	var home := Boot.home_playing(t, run)
	var booted: Boot.Booted = await Boot.boot(t, _SCRATCH_SAVE, Boot.config([]),
			func(node: Node) -> void: (node as Main).use_sitting_home(home))
	var main := booted.main
	await Boot.press_continue(t, main)
	Boot.interior(main).exit_requested.emit()
	await Boot.press_continue(t, main)
	var city := Boot.city(main)
	t.check(city != null and Boot.day(main).spec().section_kind() == DaySpec.Section.CITY,
			"seed %d: the service door puts her in the city" % PLAYERS_SEED)
	if city != null:
		var map: CityMap = city.map()
		var plan := FinalePlanner.route(map)
		var placements := DayPlanner.plan_the_escape_city(Shipped.rows(), map, plan,
				run.calendar().day_rng(run.header().day(), "finale"), _city_spec(),
				GamePlanBuilder.over(map))
		var bands := _escape_roadblocks(placements)
		var hers := map.street_network().segment_containing(WHERE_THE_PLAYER_WAS_CAUGHT)
		var on_her_street := 0
		for band_plan in bands:
			var street := map.street_network().segment_containing(map.world_to_tile(band_plan.placed_at()))
			if hers and street and street.key() == hers.key():
				on_her_street += 1
		t.check(hers != null and on_her_street <= 1,
				"seed %d: the street she was caught on stands one band at most (%d)"
				% [PLAYERS_SEED, on_her_street])
		var stands := _stand_points(t, map, bands)
		for i in bands.size():
			for j in range(i + 1, bands.size()):
				t.check(stands[i].distance_to(stands[j])
						>= bands[i].row().notice_within() + bands[j].row().notice_within(),
						"seed %d: the bands at %s and %s notice her from no common ground"
						% [PLAYERS_SEED, map.world_to_tile(bands[i].placed_at()),
						map.world_to_tile(bands[j].placed_at())])
		var blocked := {}
		_block_every_body(t, map, placements, blocked)
		var reached := _flood_past_the_bodies(map, blocked,
				FinalePlanner.service_exit_world_position(map))
		for kind: CityExit.Kind in [CityExit.Kind.TUNNEL, CityExit.Kind.BRIDGE]:
			var exit := map.tile_to_world(FinalePlanner.exit_tile(map, kind))
			var at := Vector2i(roundi(exit.x / BODY_FLOOD_STEP), roundi(exit.y / BODY_FLOOD_STEP))
			var found := false
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					found = found or reached.has(at + Vector2i(dx, dy))
			t.check(found, "seed %d: the %s is reached from the door past every body standing"
					% [PLAYERS_SEED, "tunnel" if kind == CityExit.Kind.TUNNEL else "bridge"])
		var crossings := 0
		for street: Array in RoadblockRig.roadblock_streets(map, plan, placements):
			var segment: StreetNetwork.Segment = street[0]
			var group: Array[EventPlan] = []
			group.assign(street[1])
			var line := RoadblockRig.her_line(t, map, segment, group)
			t.check(not line.is_empty(), "seed %d: street %s keeps a sidewalk open past its band"
					% [PLAYERS_SEED, segment.key()])
			if line.is_empty():
				continue
			for forward: bool in [true, false]:
				crossings += 1
				var from: Vector2 = line[0] if forward else line[1]
				var to: Vector2 = line[1] if forward else line[0]
				var where := "seed %d street %s %s" % [PLAYERS_SEED, segment.key(),
						"forward" if forward else "back"]
				var posted := RoadblockRig.walk(t, map, group, from, to,
						RoadblockRig.Meter.new(0.0, true))
				_check_a_posted_walk_is_caught(t, where, posted)
				var lured := RoadblockRig.lure(t, map, group, from, to,
						RoadblockRig.Meter.new(0.0, true))
				var after: Dictionary = lured["after"]
				t.check(not lured["lure"]["caught"] and not after.is_empty() \
						and not after["caught"] and after["charged"] == 0 and after["cost"] == 0.0,
						"%s: luring its guard off and walking on past is not caught and costs nothing"
						% where)
		t.check(crossings > 0, "seed %d: there were roadblock crossings to walk (%d)"
				% [PLAYERS_SEED, crossings])
	t.get_tree().paused = false
	booted.free_all()
	home.free()

# ------------------------------------------------------- the day's own rules ---

## **The escape's own rows stand on the day's own ground for them** (`EventScheduler.street_ground()`
## asks `RowGround.tiles_for()`): every truck, van, roadblock and burst on a tile a day would offer that
## row — none on the home block, none in a street tree, none on the wrong side of a sidewalk, no
## spread on a corner — all but the front door's street, a door the escape never sets off from.
## *(Inbox #785 in minty-lemur, 2026-10-18: "does the escape use the same placement rules as the regular game? it
## doesn't seem like it does. it should, though.")*
func _test_the_escape_stands_its_rows_on_the_days_own_ground(t: TestRunner) -> void:
	var asked := 0
	for seed_value: int in SEEDS:
		var built := _plan_for(seed_value)
		var map: CityMap = built["map"]
		var plan: FinalePlanner.Plan = built["plan"]
		var placements: Array[EventPlan] = built["placements"]
		var offered := {}
		for placement in placements:
			# An army truck or a van is the director's to send ahead of her, left with no place of its own;
			# any other row left unplaced fails the check below.
			if not ESCAPE_ROWS.has(placement.row_id()) \
					or (placement.is_sent_ahead() and not placement.is_placed()):
				continue
			asked += 1
			var key := placement.row().get_instance_id()
			if not offered.has(key):
				var tiles := {}
				for tile in EventScheduler.row_ground(map, null, false).tiles_for(placement.row()):
					tiles[tile] = true
				offered[key] = tiles
			var at := map.world_to_tile(placement.placed_at())
			var tiles_offered: Dictionary = offered[key]
			t.check(tiles_offered.has(at), "seed %d: the %s at %s stands on ground a day offers it"
					% [seed_value, placement.row_id(), at])
	t.check(asked > 0, "there were escape rows to ask about (%d)" % asked)

## **The escape's trucks and vans are the director's, not the dawn's**: each marble of the bag that draws the
## army truck or the van is a plan left with no place (the director sends it ahead of her as she walks),
## so none stands on a street at dawn, and there are as many left for the director as the bag drew.
## The barrier trucks that seal the streets off her walk are another row and stay placed.
func _test_the_escape_leaves_its_trucks_to_the_director(t: TestRunner) -> void:
	var owed := 0
	var vans := 0
	for seed_value: int in SEEDS:
		var placements: Array[EventPlan] = _plan_for(seed_value)["placements"]
		for placement in placements:
			if placement.row_id() == "military_convoy" or placement.row_id() == "abduction":
				owed += 1
				t.check(not placement.is_placed(),
						"seed %d: a truck or a van of the bag is not placed at dawn" % seed_value)
				vans += 1 if placement.row_id() == "abduction" else 0
	t.check(owed > 0 and vans > 0, "the bag drew trucks and vans for the director to send (%d, %d vans)"
			% [owed, vans])

## **A plan draws a couple of full bags over the whole escape** *(inbox #2030 in leafy-yak: "it's the
## bag count. I would expect her to draw a couple of full bags during the entire escape")*: the
## whole walk draws from one bag, and the rows the plan holds (the trucks and vans owed to the director and
## the roadblocks and explosions placed) are marbles taken from it, so at least two bags' worth of
## them were drawn, on average over the seeds (a small city draws a little less than two bags). The
## empty marbles a street draws are no row of the plan and are left out of the count, so the bound is
## a floor.
func _test_an_escape_draws_at_least_two_full_bags(t: TestRunner) -> void:
	var bag_size := 0
	for count: int in _city_spec().walk_bag().values():
		bag_size += count
	var drawn := 0
	for seed_value: int in SEEDS:
		var placements: Array[EventPlan] = _plan_for(seed_value)["placements"]
		for placement in placements:
			if ESCAPE_ROWS.has(placement.row_id()):
				drawn += 1
	t.check(drawn >= 2 * bag_size * SEEDS.size(),
			"the plans of %d seeds hold %d rows drawn from a bag of %d, at least two bags' worth each"
			% [SEEDS.size(), drawn, bag_size])

## The escape stands no mast: the game hands its dawn no mast site (`DayPlanner.plan_the_escape_city()`).
const _NO_MASTS: Array[MastSites.Site] = []

## The escape's own rows, the four the city section's bag draws (`DaySpec.walk_bag_rows()`).
const ESCAPE_ROWS := ["military_convoy", "abduction", "roadblock", "finale_explosion"]

## **An alley's mouth wall fits the mouth**, on a day and in the escape: a day's stall is as wide as the alley, and the
## escape takes the widest row whose body is no wider (`SealPlanner.plan_day()` picks it). The escape's own list is seals sized for a whole street, and the widest of them
## stood across a 64px alley and two tiles into the buildings either side, over their roofs.
## *(Inbox #785 in minty-lemur, 2026-10-18: "I saw wood on the roof for example")* Asked of every alley-mouth wall
## the escape's plans stand, by its body: nothing of it reaches a building tile.
func _test_an_alley_mouth_wall_fits_the_mouth(t: TestRunner) -> void:
	# Every day's own seal plan, on a city each, asked for the walls it stands on an alley's mouth.
	var day_walls := 0
	var map_of_days := MapCache.of(SEEDS[0])
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		var state := CityState.new()
		state.begin_day(map_of_days.plans_by_block(), day)
		map_of_days.repaint(state)
		var tree := RouteTree.for_day(map_of_days, day, null)
		for roll in 4:
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("mouths:%d:%d" % [day, roll])
			for seal in SealPlanner.plan_day(Shipped.rows(), map_of_days,
					DaySpec.for_day(day), tree, rng):
				if map_of_days.tile_at(map_of_days.world_to_tile(seal.placed_at())) \
						!= GameEnums.TileType.ALLEY:
					continue
				day_walls += 1
				var alley := map_of_days.alley_at(map_of_days.world_to_tile(seal.placed_at()))
				var between := map_of_days.tile_rect_to_world(alley)
				var body := seal.shut_ground().box()
				t.check(absf(body.size.x - between.size.x) < 0.5 and absf(body.position.x - between.position.x) < 0.5
						if alley.size.x < alley.size.y else
						absf(body.size.y - between.size.y) < 0.5 and absf(body.position.y - between.position.y) < 0.5,
						"day %d's alley-mouth row %s fills the mouth from house to house and no further" % [day, seal.row_id()])
	t.check(day_walls > 0, "there were days' alley-mouth walls to ask about (%d)" % day_walls)
	var walls := 0
	for seed_value: int in SEEDS:
		var built := _plan_for(seed_value)
		var map: CityMap = built["map"]
		var plan: FinalePlanner.Plan = built["plan"]
		var placements: Array[EventPlan] = built["placements"]
		var ground := WalkGround.new(map)
		for placement in placements:
			var tile := map.world_to_tile(placement.placed_at())
			if map.tile_at(tile) != GameEnums.TileType.ALLEY:
				continue
			walls += 1
			var over := false
			for solid in ground.solids_of(placement):
				var reach := solid.shape.reach()
				for step in range(-ceili(reach), ceili(reach) + 1, 4):
					for across: Vector2 in [solid.axis, Vector2(-solid.axis.y, solid.axis.x)]:
						var at := solid.centre + across * float(step)
						if solid.stops_her_at(at) and at.distance_to(solid.centre) \
								<= solid.shape.reach() - 1.0 \
								and map.tile_at(map.world_to_tile(at)) == GameEnums.TileType.BUILDING:
							over = true
			t.check(not over, "seed %d: the %s in the alley mouth at %s keeps its body off the buildings"
					% [seed_value, placement.row_id(), tile])
	t.check(walls > 0, "there were alley-mouth walls to ask about (%d)" % walls)

## **Nothing the escape stands reaches over a building**, seals and events alike, with its body or
## with the ground its picture is drawn over (`tests/seal_reach_rig.gd`'s measure). *(Inbox #785 in minty-lemur,
## 2026-10-18: "I saw wood on the roof for example")* The barricade's carts across a street off the
## chains are the pieces that reached over the buildings either side.
func _test_nothing_the_escape_stands_reaches_over_a_building(t: TestRunner) -> void:
	var barricades := 0
	for seed_value: int in SEEDS:
		var built := _plan_for(seed_value)
		var map: CityMap = built["map"]
		var plan: FinalePlanner.Plan = built["plan"]
		var placements: Array[EventPlan] = built["placements"]
		var ground := WalkGround.new(map)
		for placement in placements:
			if placement.row_id() == "barricade":
				barricades += 1
			var body := Reach.body_overhang(map, ground, placement)
			var drawn := Reach.drawing_overhang(map, placement)
			t.check(body <= 0.5 and drawn <= 0.5,
					"seed %d: the %s at %s keeps off the buildings (body %.1fpx, drawing %.1fpx over)"
					% [seed_value, placement.row_id(), map.world_to_tile(placement.placed_at()), body,
					drawn])
	t.check(barricades > 0, "there were barricade pieces among them (%d)" % barricades)

## **A restart plans the same escape.** A loss in the city replans it on the same city (the day
## director's start, `DayDirector.start()`, on the section's own stream), and the restart's plan is
## the first one, placement for placement.
func _test_a_restart_plans_the_same_escape(t: TestRunner) -> void:
	var map := MapCache.of(SEEDS[0])
	_paint_day_one(map)
	var plans: Array[Array] = []
	for attempt in 2:
		var rng := RandomNumberGenerator.new()
		rng.seed = SEEDS[0]
		plans.append(DayPlanner.plan_the_escape_city(Shipped.rows(), map,
				FinalePlanner.route(map), rng, _city_spec(), GamePlanBuilder.over(map)))
	var first: Array[EventPlan] = []
	first.assign(plans[0])
	var second: Array[EventPlan] = []
	second.assign(plans[1])
	var same := first.size() == second.size()
	for i in mini(first.size(), second.size()):
		var a := first[i]
		var b := second[i]
		same = same and a.row_id() == b.row_id() and a.placed_at().is_equal_approx(b.placed_at())
	t.check(same and first.size() > 0,
			"a restart plans the same %d placements as the first plan" % first.size())

## **The escape's bag holds its four rows in the player's order of how many.** *(Inbox #785 in
## minty-lemur: "a marble bag is absolutely needed with empty events (nothing happening) as well";
## "frequency order is trucks > explosions > vans > barriers > empty".)* The empty marbles are counted
## to set the share of streets that stand nothing (`DaySpec.ESCAPE_BAGS`), so they stand outside the
## order of the four rows.
func _test_the_escape_bag_keeps_the_players_order(t: TestRunner) -> void:
	for bag_name: String in DaySpec.ESCAPE_BAGS:
		var bag: Dictionary = DaySpec.ESCAPE_BAGS[bag_name]
		t.check(int(bag["military_convoy"]) > int(bag["finale_explosion"])
				and int(bag["finale_explosion"]) > int(bag["abduction"])
				and int(bag["abduction"]) > int(bag["roadblock"]),
				"bag %s holds more trucks than explosions, than vans, than roadblocks" % bag_name)
	var played: Dictionary = DaySpec.ESCAPE_BAGS[DaySpec.DEFAULT_ESCAPE_BAG]
	t.check(int(played["roadblock"]) > int(played[DaySpec.EMPTY_MARBLE])
			and int(played[DaySpec.EMPTY_MARBLE]) >= 1,
			"the bag the game plays holds fewer empty marbles than roadblocks, and at least one")

## How many more streets a bag that mixes roadblocks into explosions may leave with nothing than a
## bag of explosions alone: a street whose roadblock marble is refused draws on among the marbles
## left, so the mixed bag leaves a street empty only where its explosion is refused as well.
const STREETS_A_MIXED_BAG_MAY_STILL_EMPTY := 3

## **A street stands at most one of the escape's rows, and a marble its rules refuse stays in the bag**
## (inbox #1185 in gentle-owl: "one per street. fill empty in if any segment or location in the street has an
## event"). Placing changes nothing by being noted; no street stands more
## than one row; a bag of empty marbles stands nothing; and a bag of three roadblock marbles to one
## explosion, where no two bands may stand where both guards can notice her, leaves no more streets
## with nothing than a bag of explosions alone (but a few): a roadblock a street refuses stays in
## the bag and the street draws the explosion.
func _test_a_street_stands_one_event_and_a_refused_marble_stays(t: TestRunner) -> void:
	var mixed_empty := 0
	var explosions_empty := 0
	var mixed_rows := 0
	var explosion_rows := 0
	for seed_value: int in SEEDS:
		var map := MapCache.of(seed_value)
		_paint_day_one(map)
		var bare := _bare_plan(map, seed_value)
		var streets: Array[StreetNetwork.Segment] = bare["streets"]
		var lines: Array[String] = []
		var placed := _escape_rows_traced(map, bare, _city_spec().walk_bag(), RecordingTrace.new(lines))
		var untraced := _escape_rows_from(map, bare, _city_spec().walk_bag())
		t.check(_same_rows(placed, untraced), "seed %d: the note changes nothing placed" % seed_value)
		var most := 0
		for segment in streets:
			var rect := map.tile_rect_to_world(segment.tile_rect()).grow(1.0)
			var here := 0
			for placement in placed:
				if rect.has_point(placement.placed_at()):
					here += 1
			most = maxi(most, here)
		t.check(most <= 1, "seed %d: no street stands more than one of the escape's rows (%d)"
				% [seed_value, most])
		t.check(_escape_rows_from(map, bare, {DaySpec.EMPTY_MARBLE: 1}).is_empty(),
				"seed %d: a bag of empty marbles stands nothing" % seed_value)
		var mixed := _escape_rows_from(map, bare, {"roadblock": 3, "finale_explosion": 1})
		var explosions := _escape_rows_from(map, bare, {"finale_explosion": 1})
		mixed_empty += _streets_with_nothing(map, streets, mixed)
		explosions_empty += _streets_with_nothing(map, streets, explosions)
		mixed_rows += mixed.size()
		explosion_rows += explosions.size()
	t.check(mixed_rows > 0 and explosion_rows > 0,
			"a row stood under each bag (%d and %d)" % [mixed_rows, explosion_rows])
	t.check(mixed_empty <= explosions_empty + STREETS_A_MIXED_BAG_MAY_STILL_EMPTY,
			"a roadblock a street refuses stays in the bag and the street draws the explosion: the "
			+ "mixed bag leaves %d streets with nothing, explosions alone %d" % [mixed_empty, explosions_empty])

## How many of `streets` stand none of `placed`.
static func _streets_with_nothing(map: CityMap, streets: Array[StreetNetwork.Segment],
		placed: Array[EventPlan]) -> int:
	var empty := 0
	for segment in streets:
		var rect := map.tile_rect_to_world(segment.tile_rect()).grow(1.0)
		var here := false
		for placement in placed:
			here = here or rect.has_point(placement.placed_at())
		if not here:
			empty += 1
	return empty

## **The game's plan is `Tuning`'s bag, drawn on the walk bag's own stream**: the city section's
## spec holds `Tuning`'s counts, and what the escape's plan stands is what the dawn's draw
## (`EventScheduler.build_day()`, handed those counts by a spec of the test's own)
## stands, placement for placement — the plan `tests/probes/escape_winnable.gd`
## measures other mixes against.
func _test_the_game_draws_the_escape_from_tunings_bag(t: TestRunner) -> void:
	for seed_value: int in SEEDS:
		var built := _plan_for(seed_value)
		var map: CityMap = built["map"]
		var plan: FinalePlanner.Plan = built["plan"]
		var placements: Array[EventPlan] = built["placements"]
		var bare := _bare_plan(map, seed_value)
		var placed := _escape_rows_from(map, bare, _city_spec().walk_bag())
		var played: Array[EventPlan] = []
		for placement in placements:
			if ESCAPE_ROWS.has(placement.row_id()):
				played.append(placement)
		var same := played.size() == placed.size()
		for i in mini(played.size(), placed.size()):
			same = same and played[i].row_id() == placed[i].row_id() \
					and played[i].placed_at().is_equal_approx(placed[i].placed_at())
		t.check(same and played.size() > 0, "seed %d: the game's plan is Tuning's bag (%d and %d)"
				% [seed_value, played.size(), placed.size()])

## The plan `_plan_for()` builds with no events of the escape's own yet: its walk and streets, its
## seals and the rng where `DayPlanner.plan_the_escape_city()` hands it to
## `EventScheduler.build_day()`.
static func _bare_plan(map: CityMap, seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var plan := FinalePlanner.route(map)
	var seals := DayPlanner.plan_the_escape_city(Shipped.rows(), map, plan, rng,
			_city_spec(), GamePlanBuilder.over(map), false)
	return {"plan": plan, "streets": plan.open_streets, "seals": seals, "rng": rng,
			"state": rng.state}

## The escape's rows the dawn's draw (`EventScheduler.build_day()`, one marble a street from a bag of
## `counts`) stands on the bare plan, the rng put back where `DayPlanner.plan_the_escape_city()`
## would hand it over each time.
static func _escape_rows_from(map: CityMap, bare: Dictionary,
		counts: Dictionary, bag_name := DaySpec.DEFAULT_ESCAPE_BAG) -> Array[EventPlan]:
	var rng: RandomNumberGenerator = bare["rng"]
	rng.state = bare["state"]
	var seals: Array[EventPlan] = bare["seals"]
	var spec := DaySpec.for_section(DaySpec.Section.CITY, RunConfig.FINALE_LENGTH_SECONDS, "",
			bag_name)
	spec.bag = counts
	return GameDawn.of(spec, rng, map).masts(_NO_MASTS).on(bare["plan"]).standing(seals).plan().placements()

## Whether two plans stand the same rows in the same places.
static func _same_rows(a: Array[EventPlan], b: Array[EventPlan]) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if a[i].row_id() != b[i].row_id() or a[i].placed_at() != b[i].placed_at():
			return false
	return true

## `_escape_rows_from()` with a trace handed to `build_day()`.
static func _escape_rows_traced(map: CityMap, bare: Dictionary, counts: Dictionary,
		trace: RunTrace) -> Array[EventPlan]:
	var rng: RandomNumberGenerator = bare["rng"]
	rng.state = bare["state"]
	var seals: Array[EventPlan] = bare["seals"]
	var spec := _city_spec()
	spec.bag = counts
	return GameDawn.of(spec, rng, map).masts(_NO_MASTS).on(bare["plan"]).standing(seals).traced(trace) \
			.plan().placements()

## *"Emerging from the service exit on the side of the main building."* Beside the home block, on
## walkable ground, and never on the spine's own frontage.
func _test_the_service_exit_is_beside_the_home_block(t: TestRunner) -> void:
	for seed_value: int in SEEDS:
		var map := MapCache.of(seed_value)
		_paint_day_one(map)
		var tile := map.world_to_tile(FinalePlanner.service_exit_world_position(map))
		t.check(map.is_walkable(tile), "seed %d: the service exit is walkable" % seed_value)
		var lot := Lattices.game().blocks_rect(map.lot_blocks(map.home_block_coordinate()))
		var beside := tile.x == lot.position.x - 1 or tile.x == lot.end.x
		t.check(beside, "seed %d: it is on one of the home lot's two side streets" % seed_value)
		var spine := map.main_road_corridor() * Lattices.up().period()
		var on_the_spine := tile.x >= spine and tile.x < spine + Lattices.up().width()
		t.check(not on_the_spine, "seed %d: and not on the main road's own frontage" % seed_value)

## Seeds for the one question that is about a single tile rather than about the shape of a walk.
## *"The spawn in the city from the basement can end up inside an obstacle"* was found on a city
## nobody had planned for, so four cities is not enough of an answer: the ground she is put down on
## is one tile out of a lattice, and whether anything lands on it is a coin the generator tosses
## once per seed.
const SPAWN_SEEDS := [4242, 1, 77, 9001, 5, 1234, 31337, 808, 6, 27]

## *"The spawning shouldn't be a check. The pathing should start from the position. Then obstacles
## can never happen."*
##
## **This is the confirmation, not the mechanism.** What makes it true is that everything the
## section plans is planned from the tile she is put down on — the chains enter the grid at her own
## cell, `SealPlanner.plan_day()` spares the street she is standing in rather than the one the
## front door opens onto, and `EventScheduler.build_day()` is never offered ground its own body
## would reach her on. This walks seeds and asks the outcome instead.
##
## **A 14px body at the spawn overlaps no static body**, and in this scene that is exactly the two
## sources checked below, because nothing else in a finale city has one: the props and the street
## trees are plain `Node2D`s with no collision at all, a `Building` stands on block ground and
## `service_exit_world_position()` answers with walkable ground, the boundary walls are outside the map, and
## the crowd is cleared before the plan is made. An event's obstruction body and a seal's are what
## is left — both arrive as `EventPlan`, and a burst's crater arrives as one of those
## spawning its successor where it stood, which is asked about too.
##
## Asked of the plan rather than of the physics server, by choice: the plan is what the finale
## decides, and the question is where it put things.
func _test_nothing_the_finale_places_stands_where_she_comes_out(t: TestRunner) -> void:
	var checked := 0
	var on_her := 0
	for seed_value: int in SPAWN_SEEDS:
		var map := MapCache.of(seed_value)
		_paint_day_one(map)
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var placements := DayPlanner.plan_the_escape_city(Shipped.rows(), map,
				FinalePlanner.route(map), rng, _city_spec(), GamePlanBuilder.over(map))
		var spawn := FinalePlanner.service_exit_world_position(map)
		t.check(map.is_walkable(map.world_to_tile(spawn)),
				"seed %d: she is put down on walkable ground" % seed_value)
		for placement: EventPlan in placements:
			checked += 1
			for def: EventDef in [placement.row(),
					Shipped.rows().by_id(placement.row().leaves_behind())]:
				if def == null or def.obstructs_within() <= 0.0:
					continue
				if placement.placed_at().distance_to(spawn) \
						<= def.obstructs_within() + Tuning.PLAYER_BODY_RADIUS:
					on_her += 1
					t.check(false,
							"seed %d: the escape's '%s' stands %.0fpx from the spawn, inside the "
							% [seed_value, def.id(), placement.placed_at().distance_to(spawn)]
							+ "%.0fpx its body and her own take up"
							% (def.obstructs_within() + Tuning.PLAYER_BODY_RADIUS))
	t.check(checked > 0, "there were escape placements to ask about (%d)" % checked)
	t.check(on_her == 0, "and none of them is standing on her (%d of %d)" % [on_her, checked])

## *"I still spawn with flashing !!! in the city."* The same rule as the test above, read one field
## wider: the ground she is put down on is free of every **lethal reach**, not only of every body.
##
## **The mark means one thing and one condition raises it.**
## `WarningBoard.warn_about_the_ground_she_is_on()` puts `Stroller.Alert.SOON` over her head for
## any lethal row that is still telegraphing, or still waiting to notice her, whose **outer**
## radius covers her — because that radius is exactly what the telegraph fairness contract promises
## her time to walk out of. On the first frame of section two every placement the finale made is in
## one of those two states, so that one inequality is the whole of the mark, and it is asked here
## as `distance > outer radius` for every lethal row on the plan. `NOW` needs a live instance and
## cannot fire on the frame the section begins; `distance > inner radius` falls out of the same
## check, since a row's outer radius is never under its inner one.
##
## **This is the confirmation, not the mechanism**, exactly as for the bodies above:
## `EventScheduler.clearance_around_her()` is never offered ground within a lethal row's own outer
## radius of her, so nothing is placed there to be cleared up afterwards.
##
## Seeds rather than one city, and the guard counts the lethal rows it actually found: an escape
## plan that happened to place none at all would otherwise pass this without checking anything.
func _test_no_lethal_field_covers_the_ground_she_comes_out_on(t: TestRunner) -> void:
	var lethal := 0
	var over_her := 0
	for seed_value: int in SPAWN_SEEDS:
		var map := MapCache.of(seed_value)
		_paint_day_one(map)
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var placements := DayPlanner.plan_the_escape_city(Shipped.rows(), map,
				FinalePlanner.route(map), rng, _city_spec(), GamePlanBuilder.over(map))
		var spawn := FinalePlanner.service_exit_world_position(map)
		for placement: EventPlan in placements:
			if not placement.row().ends_the_day():
				continue
			lethal += 1
			var gap := placement.placed_at().distance_to(spawn)
			if gap <= placement.row().heard_within():
				over_her += 1
				t.check(false,
						"seed %d: the escape's '%s' stands %.0fpx from the spawn, inside the %.0fpx "
						% [seed_value, placement.row_id(), gap, placement.row().heard_within()]
						+ "field that raises the mark over her head")
	t.check(lethal > 0, "the escape places lethal rows to ask about (%d)" % lethal)
	t.check(over_her == 0,
			"and none of their fields reaches the ground she comes out on (%d of %d)"
			% [over_her, lethal])

# ------------------------------------------------------------------ the city ---

## Dressing the city for the escape (`City.start_day()` under the city section's spec) grows no
## corridor and closes no street: its walk is handed in once it is planned. Nobody on its streets is
## the day director's start's (`DaySpec.crowd_density`), held where the real city section is booted
## (`_test_main_tints_the_escape_streets_on_its_first_plan_and_on_a_restart`).
func _test_the_finale_city_grows_no_corridor(t: TestRunner) -> void:
	var run := RunCity.started_run(SEEDS[0])
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run, MapCache.of(SEEDS[0]))
	run.attempt_spend().block_arcs().begin_day(city.map().plans_by_block(), 1)
	var spec := _section(DaySpec.Section.CITY)
	city.start_day(run.attempt_spend().block_arcs(), 1, run.calendar().day_rng(1, "closures"), spec)
	t.check(city.streets().route_tree() == null and city.streets().closures().is_empty(),
			"the escape grows no corridor and closes no street")
	# `.free()`, not `queue_free()`, so the city is gone before the next check rather than at a
	# frame that passes after this suite.
	city.free()

## *"Yes, of course the yellow tint. We spent the whole game establishing that why would it be
## different in the last section?"* (inbox #747). Both kerb lines of every street the chains run
## through carry the route twin of their kerb source, and no other street's kerb does — the paint
## asked through `City.scenery_ground_source()`, the one answer every ground chunk is painted from.
##
## **Driven through the booted `main`, because the wiring is what the player saw missing.** The
## escape boots on its city section (`_boot_the_escape()`), whose first plan the day director's start
## makes once `main` has built the city, and the tint is read off the booted city as it stands; the
## booted city is also where nobody being on the escape's streets is held. A day's route tinted before
## the escape starts must not show, so the city is handed a day's own tree as its tint
## (`City.tint_the_route()`, which a day's own closures do) after the first plan, then wiped, so a
## restart is checked painting it rather than inheriting it. The restart is the one a lost section's outcome screen continues into:
## the loss through the signal a real capture fires, the continue pressed through the viewport.
func _test_main_tints_the_escape_streets_on_its_first_plan_and_on_a_restart(t: TestRunner) -> void:
	var escape := await _boot_the_escape(t, DaySpec.Section.CITY)
	var main := escape.main
	var city := Boot.city(main)
	# *"No regular cars or regular people on the street"*: a crowd the start had started would be a
	# day's, hundreds strong.
	t.check(RunCity.crowd(city).agent_count() == 0, "the escape's city, started as its spec says, has nobody in it")
	var day := escape.run.header().day()
	var corridor := Corridor.of(RouteTree.for_day(city.map(), day, null))
	var plan := FinalePlanner.route(city.map())
	var on_the_walk := {}
	for segment in plan.open_streets:
		on_the_walk[segment.key()] = true
	var first := _escape_tint(city, day, on_the_walk, corridor)
	t.check(first.x > 0 and first.y > 0,
			"there were kerbs on and off the escape's streets to ask about (%d and %d)"
			% [first.x, first.y])
	t.check(first.w > 0, "and kerbs the day would tint that the escape does not walk (%d)" % first.w)
	t.check(first.z == 0,
			"the first plan tints every kerb of the escape's streets and no other (%d wrong)"
			% first.z)

	city.tint_the_route(RouteTree.for_day(city.map(), day, null))
	var on_the_day := 0
	for tile in _kerb_tiles(city, day):
		if corridor.depth(tile) == 0 and city.scenery_ground_source(tile) \
				== GroundTiles.route_twin_of(GroundTiles.source_for(city.map(), tile, day)):
			on_the_day += 1
	t.check(on_the_day > 0, "a day's route tints its own kerbs (%d)" % on_the_day)

	city.tint_the_route(null)
	t.check(_escape_tint(city, day, on_the_walk, corridor).z == first.x,
			"wiping the tint leaves every kerb of the walk plain")
	await Boot.press_continue(t, main)
	EventBus.hard_fail_triggered.emit("abduction")
	await Boot.wait_out_the_loss_beat(t, main)
	await Boot.press_continue(t, main)
	t.check(Boot.summary(main).is_showing(), "the loss's continue is the section again, behind its brief")
	t.check(_escape_tint(city, day, on_the_walk, corridor).z == 0,
			"and a restart tints them again, and no other")
	_free_the_escape(t, escape)

## Every tile of `city` whose plain ground source is a kerb a route can tint.
static func _kerb_tiles(city: City, day: int) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for y in city.map().size_in_tiles().y:
		for x in city.map().size_in_tiles().x:
			var tile := Vector2i(x, y)
			if GroundTiles.source_for(city.map(), tile, day) in GroundTiles.ROUTE_KERB_SOURCES:
				found.append(tile)
	return found

## How the kerbs are painted against the escape's streets: `x` tinted on the walk, `y` plain off
## it, `z` painted the other way from what the walk says, and `w` of the plain ones the day's own
## corridor had tinted.
static func _escape_tint(city: City, day: int, on_the_walk: Dictionary,
		corridor: Corridor) -> Vector4i:
	var counted := Vector4i.ZERO
	for tile in _kerb_tiles(city, day):
		var source := GroundTiles.source_for(city.map(), tile, day)
		var segment := city.map().street_network().segment_containing(tile)
		var wanted := segment != null and on_the_walk.has(segment.key())
		if city.scenery_ground_source(tile) != (GroundTiles.route_twin_of(source) if wanted \
				else source):
			counted.z += 1
		elif wanted:
			counted.x += 1
		else:
			counted.y += 1
			if corridor.depth(tile) == 0:
				counted.w += 1
	return counted

## *"Explosions happen off screen (but loud enough to cause excitement) leaving craters on the
## street."* Both halves: the row names its successor, and what the successor obstructs is exactly
## half of the picture it draws — *anything that stands still is solid at the width it is drawn*.
func _test_a_burst_leaves_a_crater_as_wide_as_its_own_picture(t: TestRunner) -> void:
	var burst := Shipped.rows().by_id("finale_explosion")
	var crater: EventDef = Shipped.rows() \
			.by_id(burst.leaves_behind()) if burst != null else null
	t.check(burst != null and crater != null, "the burst names a crater row the catalogue holds")
	# The width comes from the baked region table rather than from a loaded texture — the crater's
	# picture is a region of the `events` page now, and `AtlasTable.baked().native_size()` answers the
	# source picture's own size with nothing acquired.
	var picture := EventPictures.icon_for(crater.picture())
	var drawn_width := EventPictures.native_size(picture).x
	t.check(is_equal_approx(crater.obstructs_within(), drawn_width * 0.5),
			"the crater obstructs %.0fpx against a %.0fpx picture"
			% [crater.obstructs_within(), drawn_width])

	# And the wiring: a burst's plan is not in the world with nobody near, since a place sets it off
	# (`SetOffWatch`); one that arrives where its warning pointed, as a set-off one does, leaves its
	# crater standing where it went off on the manager's next physics frame, while it still bangs, and
	# no second one when it is over (`aftermath.leaves_behind()`).
	var run := RunCity.started_run(SEEDS[0])
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run, MapCache.of(SEEDS[0]))
	RunCity.events(city).stream_within(INF)
	var road := city.map().tiles_of_type(GameEnums.TileType.ROAD)[0]
	var at := city.map().tile_to_world(road)
	var plans: Array[EventPlan] = [EventPlan.new(burst, at)]
	GivenPlanner.hand_in(RunCity.events(city), plans)
	var none: Array[String] = []
	RunCity.events(city).start_day(DaySpec.for_section(DaySpec.Section.CITY, RunConfig.FINALE_LENGTH_SECONDS),
			RandomNumberGenerator.new(), none)
	t.check(RunCity.events(city).instances().is_empty(),
			"the burst's plan is not streamed in: a place sets it off")
	var live := RunCity.events(city).spawn_warned(burst, PackedVector2Array([at]))
	# `EventStreaming.retire_finished()` runs inside the manager's own physics frame, which the city
	# in the tree is let have.
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	t.check(not live.is_gone(), "the burst is still going off")
	t.check(_craters_of(city, crater) == 1, "and its crater already stands where it went off")
	var steps := 0
	while not live.is_gone() and steps < 400:
		live.step(0.05)
		steps += 1
	t.check(live.is_gone(), "the burst is over after %.1fs" % (steps * 0.05))
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	t.check(_craters_of(city, crater) == 1, "exactly one crater is left where the burst was")
	city.free()

## How many of `crater`'s row stand in `city`, each checked solid.
func _craters_of(city: City, crater: EventDef) -> int:
	var craters := 0
	for instance in RunCity.events(city).instances():
		if is_instance_valid(instance) and instance.row_id() == crater.id():
			craters += 1
			if not instance.is_solid():
				return -1
	return craters

# ------------------------------------------------------------------ the clock ---

## *"The timer also shows milliseconds. This makes the timer appear faster than just the seconds
## alone which adds additional tension."* Tried as hundredths (inbox #746 in woolly-penguin). The only thing that
## changes, so both shapes are checked off the same signal and the same time.
func _test_the_clock_reads_hundredths_only_in_the_finale(t: TestRunner) -> void:
	var run := RunState.new()
	var hud: Hud = HUD_SCENE.instantiate()
	hud.use_run(run)
	t.add_child(hud)
	hud.set_process(false)
	var clock: Label = hud.get_node("Root/Clock")
	EventBus.day_time_changed.emit(65.5, 180.0)
	t.check(clock.text == "1:05", "a day's clock reads to the second (got '%s')" % clock.text)
	hud.use_the_day(_section(DaySpec.Section.BUILDING))
	EventBus.day_time_changed.emit(65.5, 180.0)
	t.check(clock.text == "1:05.50",
			"the escape's clock reads to the hundredth (got '%s')" % clock.text)
	# Freed rather than queued for the same reason the cities are: nothing here yields a frame, and
	# a HUD left listening to `EventBus.day_time_changed` answers the next suite's emit as well.
	hud.free()

# ------------------------------------------------------------- the sections ---

## *"Losing the finale restarts the section, at no Nerve cost"* — *"sounds good at that point you
## earned it."* — *"180s per section"*, and *"each the apartment and escape city are treated as
## their own 'days' with brief and restart checkpoint"*: a section opens on its brief, a loss comes
## up on the day's own outcome screen with its reason *(minty-lemur #785: "losing an escape should
## still state the reason like the rest of the game. nothing should be different")*, and its
## continue is the same section again on a whole clock, behind its brief *(PLAYTEST-94 10:
## "restarting should still have the day brief for both the apartment escape and the city escape
## even if the nerves don't go down")*, whichever section it is and whatever the last attempt
## spent.
##
## **Driven through the real `main.tscn`**, booted on each section the way a run's own escape is
## (the building as a won day 14 hands over, the city as a game closed in it opens again), with
## every brief and outcome screen continued through the viewport and the loss through the signal a
## real capture fires, so what is checked is the path the game takes: the day's own clock and
## finish path, not a call this test invented. A screen is told apart by what it says: the brief by
## the section's own words as its title, the outcome screen by the reason as its title.
func _test_each_section_opens_on_its_brief_and_a_loss_on_its_outcome(t: TestRunner) -> void:
	for section: int in [DaySpec.Section.BUILDING, DaySpec.Section.CITY]:
		var escape := await _boot_the_escape(t, section)
		var main := escape.main
		var summary := Boot.summary(main)
		var words := _section(section).title()
		var nerves := escape.run.header().nerves()
		var length: float = Boot.day(main).spec().seconds_on_the_clock()
		var title: Label = summary.get_node("Root/Center/Lines/Title")
		var body: Label = summary.get_node("Root/Center/Lines/Body")
		t.check(Boot.day(main).spec().section_kind() == section and summary.is_showing(),
				"section %d: it opens on its brief" % section)
		t.check(title.text == words,
				"section %d: titled with the section's own words ('%s')" % [section, title.text])
		if section == DaySpec.Section.CITY:
			# The player's own words for the second screen (*"something along 'Escape the
			# building' and ... 'Escape the city'"*), as a literal: the building's brief is
			# asserted so in the handover and booted-escape cases below.
			t.check(title.text == "Escape the city", "and the city's brief reads 'Escape the city'")
		t.check(body.text.contains("Nerves left: %s" % Texts.nerve_stars(nerves)),
				"section %d: and carrying the nerve line, as stars ('%s')" % [section, body.text])
		t.check(t.get_tree().paused and is_equal_approx(Boot.day(main).seconds_left(), length),
				"section %d: with a full clock standing still behind it" % section)

		await Boot.press_continue(t, main)
		t.check(not summary.is_showing() and not t.get_tree().paused,
				"section %d: continuing takes the screen away and the walk begins" % section)
		t.check(Boot.hud(main).visible, "section %d: with the HUD back" % section)
		# *(2026-09-20, the player: "the escape shouldn't behave any different than the rest of the
		# game" — read here as the hint showing every time the section's clock starts, a fast click
		# through the brief included, not only on a first entry.)*
		var teach: HelpText = Boot.hud(main).get_node("Root/Teach")
		t.check(teach.get_parsed_text() == words,
				"section %d: and the section's own words said once she is walking it" % section)

		Boot.day(main).tick(30.0)
		EventBus.hard_fail_triggered.emit("abduction")
		t.check(not summary.is_showing(),
				"section %d: a lost section holds the beat before its outcome screen, as a day does"
				% section)
		var section_beat: Array[Node] = main.find_children("LossReason", "", true, false)
		t.check(section_beat.size() == 1,
				"section %d: and puts its reason up" % section)
		await Boot.wait_out_the_loss_beat(t, main)
		t.check(summary.is_showing() and title.text != words,
				"section %d: being taken comes up on the day's outcome screen" % section)
		t.check(title.text.replace("\n", " ").contains(Texts.HARD_FAIL_TEXT["abduction"]),
				"section %d: which states the reason, as a lost day's does ('%s')"
				% [section, title.text])
		t.check(body.text.contains(words) and body.text.contains(Texts.nerve_stars(nerves)),
				"section %d: under the section's own words, the nerves unchanged ('%s')"
				% [section, body.text])
		t.check(escape.run.header().nerves() == nerves,
				"section %d: since a normal run's lost section spends none" % section)

		teach.text = ""
		await Boot.press_continue(t, main)
		t.check(Boot.day(main).spec().section_kind() == section and summary.is_showing()
				and title.text == words,
				"section %d: its continue is the same section again, behind its brief" % section)
		t.check(title.text == words and body.text.contains(Texts.nerve_stars(nerves)),
				"section %d: titled with its words and the nerves unchanged ('%s', '%s')"
				% [section, title.text, body.text])
		t.check(t.get_tree().paused and is_equal_approx(Boot.day(main).seconds_left(), length),
				"section %d: with a full clock standing still behind it" % section)
		await Boot.press_continue(t, main)
		t.check(not summary.is_showing() and not t.get_tree().paused
				and Boot.day(main).is_running(),
				"section %d: the brief's continue is the walk" % section)
		t.check(teach.get_parsed_text() == words,
				"section %d: and its words said again on the retry, not only the first entry"
				% section)

		if section == DaySpec.Section.BUILDING:
			# **Each section is a day, so each gets a day's clock** — what the building spent is
			# not the city's to make up. Twenty seconds are taken off the building's clock first,
			# so a city that carried it across would be visibly short here.
			Boot.day(main).tick(20.0)
			Boot.interior(main).exit_requested.emit()
			t.check(Boot.day(main).spec().section_kind() == DaySpec.Section.CITY and summary.is_showing(),
					"the service exit begins the second section, on its own brief")
			t.check(is_equal_approx(Boot.day(main).seconds_left(), length),
					"on a full clock of its own, whatever the walk down the stairs cost")
		_free_the_escape(t, escape)

## **The escape is counted like a day** *(minty-lemur #785: "telemetry should work the same also in
## escape both apartment and city")*: the run's played time (`RunHeader.play_ticks()`, which the
## ending screen shows) runs while a section is walked, and a charge still running when she gets
## out of the city is closed for the page's counter as cut short, before the section's own end is
## counted — through the day's own finish path, as a day's are. The played time is read across one
## real physics frame; the charge is a masked pursuer put on the city's street as a streamed-in row
## comes back (`EventInstance.restore()`, which the streaming calls: a row brought back after it had
## noticed her is still chasing), and she is put at the tunnel, where the day's own clock finds her
## on its next tick (`DayController.tick()`, which `main`'s physics tick calls). The charge is
## spawned by the city's manager (`EventManager.spawn_extra()`), which gives it the atlas the city's
## events draw from, so a real frame can draw it.
func _test_the_escape_counts_its_time_and_closes_its_charges(t: TestRunner) -> void:
	var escape := await _boot_the_escape(t, DaySpec.Section.CITY)
	var main := escape.main
	await Boot.press_continue(t, main)
	await t.get_tree().physics_frame
	var played := escape.run.header().play_ticks()
	await t.get_tree().physics_frame
	t.check(escape.run.header().play_ticks() == played + 1,
			"walking the city section counts toward the run's played time (%d, then %d ticks)"
			% [played, escape.run.header().play_ticks()])

	var heard: Array[String] = []
	var on_cut_short := func(id: String) -> void:
		heard.append("cut short " + id)
	var on_ended := func(day: int, result: GameEnums.DayResult, _cause: String, _e: float) -> void:
		heard.append("day %d %s" % [day, GameEnums.DayResult.keys()[result]])
	EventBus.pursuit_cut_short.connect(on_cut_short)
	EventBus.day_ended.connect(on_ended)
	var her := Boot.player(main)
	var city := Boot.city(main)
	var guard := RunCity.events(city).spawn_extra(Shipped.rows()
			.by_id("masked_pursuer"), her.global_position,
			PackedVector2Array([her.global_position, her.global_position + Vector2(0.0, -400.0)]))
	guard.set_process(false)
	guard.restore(EventSave.new(0.01, 0.0, 0.0))
	her.global_position = Boot.day(main).spec().exit_points()[CityExit.Kind.TUNNEL]
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	t.check(heard == ["cut short masked_pursuer", "day %d WON" % DaySpec.CITY_DAY],
			"getting out closes the charge still running, then ends the city's day (%s)" % [heard])
	EventBus.pursuit_cut_short.disconnect(on_cut_short)
	EventBus.day_ended.disconnect(on_ended)
	_free_the_escape(t, escape)

## One of the escape's sections, a whole clock long, titled the way the run titles it.
static func _section(section: int) -> DaySpec:
	return DaySpec.for_section(section, RunConfig.FINALE_LENGTH_SECONDS,
			Texts.ESCAPE_BUILDING if section == DaySpec.Section.BUILDING else Texts.ESCAPE_CITY)

## A booted escape: the real `main.tscn`, the run of the test's own it plays (on seed `SEEDS[0]`
## and its last day, handed over to `section`), and the home its sitting is parked in. Freed
## together by `_free_the_escape()`.
class Escape:
	var booted: RefCounted
	var main: Node2D
	var run: RunState
	var home: Node

## Boots the real `main.tscn` on `section` of a normal run's own escape — the way a won day 14's
## handover and a game closed in a section both reach the boot — through `tests/booted_main.gd`, a
## debug configuration with `flags` and no save, handed a home with a sitting that holds a fresh run
## of the test's own, set on the last day (or `day`, the first being the one `--start-escape` finds) with `section` its
## escape section. `before` is handed the
## unbooted `main` for anything else the test hands it (`use_quit()`, `use_reload()`). Returned
## with its first screen up.
func _boot_the_escape(t: TestRunner, section: int, flags: PackedStringArray = PackedStringArray(),
		before := Callable(), day := Tuning.RUN_LENGTH_DAYS) -> Escape:
	var escape := Escape.new()
	escape.run = RunState.new()
	escape.run.start_run(SEEDS[0])
	escape.run.header().set_day(day)
	escape.run.facts().set_escape_section(section)
	escape.home = Boot.home_playing(t, escape.run)
	var home := escape.home
	var booted: Boot.Booted = await Boot.boot(t, _SCRATCH_SAVE, Boot.config(Array(flags)),
			func(node: Node) -> void:
				(node as Main).use_sitting_home(home)
				if before.is_valid():
					before.call(node))
	escape.booted = booted
	escape.main = booted.main
	return escape

func _free_the_escape(t: TestRunner, escape: Escape) -> void:
	t.get_tree().paused = false
	(escape.booted as Boot.Booted).free_all()
	# A `--route` boot is a rig, whose `RigLock` erases every action's `InputMap` bindings; freeing
	# the scene must give them back, or every later suite in this process hears no key as an action.
	t.check(not InputMap.action_get_events(&"move_right").is_empty(),
			"freeing the escape leaves the keys bound to their actions")
	escape.home.free()

## **The escape is the army's however it begins**: a won day 14 hands over a run on its last day, and `--start-escape` or
## the page's address one on its first. What stands follows from the section she walks, so both have the army's roadblocks
## with guardsmen at them, as its vans let guardsmen out.
func _test_the_armys_roadblocks_and_guardsmen_stand_whichever_way_the_escape_begins(t: TestRunner) -> void:
	for day: int in [Tuning.RUN_LENGTH_DAYS, 1]:
		var flags := PackedStringArray() if day > 1 else PackedStringArray(["--start-escape", "city"])
		var escape := await _boot_the_escape(t, DaySpec.Section.CITY, flags, Callable(), day)
		var world := RunCity.events(Boot.city(escape.main)).world
		t.check(world.run().header().day() == day, "the escape is walked by a run on day %d" % day)
		t.check(world.surroundings().whose_roadblocks() == BarrierKit.Force.ARMY
				and world.surroundings().guards_walk_the_city(),
				"its roadblocks are the army's and its men guardsmen, on a run of day %d" % day)
		_free_the_escape(t, escape)

## `main` hands each section its `DaySpec`, read off the day's clock of a booted escape, and each
## section is counted as a day of its own after the last.
func _test_the_two_sections_are_the_two_days_after_the_last(t: TestRunner) -> void:
	var numbers: Array[int] = []
	for section: int in [DaySpec.Section.BUILDING, DaySpec.Section.CITY]:
		var escape := await _boot_the_escape(t, section)
		numbers.append(Boot.day(escape.main).spec().day_number())
		_free_the_escape(t, escape)
	t.check(numbers[0] == Tuning.RUN_LENGTH_DAYS + 1 and numbers[1] == numbers[0] + 1,
			"and they are the two days after the last (%d and %d)" % [numbers[0], numbers[1]])

## *"The escape the building starts when the player has completed all tasks by the end of day
## 14."* Every other way day 14 can end keeps the ending it already had, which is what the three
## negative rows are for: a won last day with the legwork but not the sabotage is the neutral
## ending and must not reach the escape, and neither must a won earlier day that happens to have
## finished every task early.
func _test_only_a_won_last_day_with_every_task_done_hands_over(t: TestRunner) -> void:
	var last := Tuning.RUN_LENGTH_DAYS
	t.check(_hands_over(t, GameEnums.DayResult.WON, last, Tuning.RESISTANCE_GOAL, true),
			"a won day 14 with every task complete hands over to the escape")
	t.check(not _hands_over(t, GameEnums.DayResult.LOST_CRYING, last, Tuning.RESISTANCE_GOAL, true),
			"a lost day 14 does not, however much was done")
	t.check(not _hands_over(t, GameEnums.DayResult.WON, last, Tuning.RESISTANCE_GOAL, false),
			"nor a won day 14 with the errands run and the last night skipped")
	t.check(not _hands_over(t, GameEnums.DayResult.WON, last, Tuning.RESISTANCE_GOAL - 1, true),
			"nor one short of the goal")
	t.check(not _hands_over(t, GameEnums.DayResult.WON, last - 1, Tuning.RESISTANCE_GOAL, true),
			"and nor does a won day before the last one")

## Whether ending a day of `day` with the given result, goal progress and sabotage hands over to the
## escape: the `DayEnd` a director of a run of its own, over a bare clock, returns (a run of its own,
## so nothing of the autoload's is touched; the clock is freed).
func _hands_over(t: TestRunner, result: GameEnums.DayResult, day: int, progress: int, sabotaged: bool) -> bool:
	var run := RunState.new()
	var director := DayDirector.new(run.calendar(), run.facts(), run.attempt_spend())
	run.start_run(9182)
	run.header().set_day(day)
	run.resistance().set_progress(progress)
	GivenRun.sabotage(run, sabotaged)
	var clock := DayController.new()
	clock.set_process(false)
	t.add_child(clock)
	clock.start(300.0)
	director.use_the_world(null, null, clock)
	var handed := director.finish_day(result).continues_into_the_escape()
	clock.free()
	return handed

## Every part word `--start-escape` recognises has to actually move her, onto ground she can
## stand on: the real `main` booted on each word, her position read off the building it builds.
func _test_every_part_word_reaches_its_own_walkable_position(t: TestRunner) -> void:
	for word: String in ["stairwell:left", "stairwell:right", "lobby", "basement", "floor:2", "floor:1"]:
		var escape := await _boot_the_escape(t, DaySpec.Section.BUILDING,
				PackedStringArray(["--start-escape", word]))
		var scene := Boot.interior(escape.main)
		var her := Boot.player(escape.main)
		var at := her.global_position
		t.check(at != scene.start_world_position(), "'%s' teleports away from her own door" % word)
		t.check(scene.map().is_walkable(scene.map().world_to_tile(at)),
				"'%s' lands on a walkable tile" % word)
		# **And one she stays on.** A part word puts her down with nothing armed, and
		# `process_player()` fires a transition on the frame she is standing on a door or the
		# service exit — so a waypoint that is a threshold shows her the part on the other side of
		# it rather than the part she asked for, silently, with the flag looking like it worked.
		t.check(scene.map().transition_at(scene.map().world_to_tile(at)).is_empty(),
				"'%s' lands somewhere that is not a door" % word)
		_free_the_escape(t, escape)

## **The escape is outbound from its first frame, so it owes no return leg.** `EventDirector.owe_
## the_return()` hands acts III and IV extra `police_patrol` rows when `EventBus.return_phase_
## started` fires and tightens the director's pacing for the rest of the day — and that signal is
## emitted by `Baby.force_sleep()`, which the escape calls at the top of every section and every
## retry, since *"the player holding the sleeping baby (sleep bar is full)"* is where it starts.
## Without the guard in `EventManager._owe_the_return()` the climax would be handed the walk home's
## pressure at the moment it began, on a walk that never turns round.
##
## The first half is the guard against a vacuous second: a bare director on the same day and the
## same heat does owe rows, so "the escape owes none" is about the escape rather than about the
## day being one that owes nothing.
func _test_the_escape_owes_no_return_leg(t: TestRunner) -> void:
	var map := MapCache.of(SEEDS[0])
	var an_act_iv_day := 13
	t.check(Tuning.act_for_day(an_act_iv_day) >= 3
			and EventDirector.RETURN_PATROLS_PER_ACT[Tuning.act_for_day(an_act_iv_day) - 1] > 0,
			"day %d is a day that owes its return something" % an_act_iv_day)
	var bare := EventDirector.new(Shipped.rows(), map)
	bare.owe_the_return(an_act_iv_day, 0)
	t.check(bare.owed() > 0, "a day's own director owes %d rows to the return" % bare.owed())

	var run := RunCity.started_run(SEEDS[0])
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run, MapCache.of(SEEDS[0]))
	run.header().set_day(an_act_iv_day)
	GivenPlanner.hand_in(RunCity.events(city), [] as Array[EventPlan])
	var none: Array[String] = []
	RunCity.events(city).start_day(DaySpec.for_section(DaySpec.Section.CITY, RunConfig.FINALE_LENGTH_SECONDS),
			RandomNumberGenerator.new(), none)
	EventBus.return_phase_started.emit()
	t.check(RunCity.events(city).owed_ahead() == 0,
			"and the escape owes nothing to a return it does not have (got %d)"
					% RunCity.events(city).owed_ahead())
	city.free()

## **A day's spec owes its return leg**: on an act IV day, the spec the game builds for a day
## (`DaySpec.for_day()`) hands `EventManager.start_day()` a walk that owes the return its rows when
## `return_phase_started` fires. That a spec that owes none is owed none is
## `_test_the_escape_owes_no_return_leg`'s, on the escape's own spec.
func _test_a_days_spec_owes_its_return_leg(t: TestRunner) -> void:
	var an_act_iv_day := 13
	var run := RunCity.started_run(SEEDS[0])
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run, MapCache.of(SEEDS[0]))
	run.header().set_day(an_act_iv_day)
	var spec := DaySpec.for_day(an_act_iv_day, Tuning.DAY_LENGTH_SECONDS)
	var consumed: Array[String] = []
	RigStreets.begin(city.streets(), city.map(), spec)
	RunCity.events(city).start_day(spec, run.calendar().day_rng(an_act_iv_day), consumed)
	var before := RunCity.events(city).owed_ahead()
	EventBus.return_phase_started.emit()
	var owed := RunCity.events(city).owed_ahead() - before
	t.check(owed > 0, "a day's spec owes its return rows (%d)" % owed)
	city.free()

## **A tree and an event never share ground** (`docs/CITY.md`, "Street trees"), and the escape's
## own plan is a second placement path that does not go through `RowGround.tiles_for()`
## or `SealPlanner.plan_day` — so the rule is asserted on this side too, over the whole plan: the
## trucks, vans, masked men and bursts on the open streets, and every seal body off them.
##
## **The one licensed exception is a seal that could not step off a tree without stepping onto the
## chain.** `SealPlanner.plan_day` refuses that move, because a picture overlapping a picture is
## better than a city with no way out of it; the count is reported so an exception that stopped
## being rare would be visible rather than silent.
func _test_nothing_the_escape_places_stands_in_a_street_tree(t: TestRunner) -> void:
	var checked := 0
	var in_a_tree := 0
	for seed_value: int in SEEDS:
		var built := _plan_for(seed_value)
		var map: CityMap = built["map"]
		var plan: FinalePlanner.Plan = built["plan"]
		var trees := map.fixtures().refused_tiles()
		# The two halves of the escape's placements are asked separately, because only one of them has a
		# licensed exception: they are re-planned here from the same inputs rather than told apart
		# by row id, since `barricade` and `impact_crater` are each both a seal picture and an
		# event's own row.
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		for placement in GameDawn.of(_city_spec(), rng, map).masts(_NO_MASTS).on(plan).plan().placements():
			var tile := map.world_to_tile(placement.placed_at())
			t.check(not trees.has(tile),
					"seed %d: the escape's '%s' stands in a street tree at %s"
							% [seed_value, placement.row_id(), tile])
			checked += 1
		rng.seed = seed_value
		for seal in SealPlanner.plan_day(Shipped.rows(), map, _city_spec(), plan,
				rng):
			if trees.has(map.world_to_tile(seal.placed_at())):
				in_a_tree += 1
			checked += 1
	t.check(checked > 0, "there were escape placements to ask about (%d)" % checked)
	t.check(in_a_tree * 20 < checked,
			"and seals held against a tree by the chain stay rare (%d of %d bodies)"
					% [in_a_tree, checked])

# ---------------------------------------------------------- pause, built the same way ---

func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	return event

func _action(name: StringName) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = name
	event.pressed = true
	return event

## `Esc`, the pause button's own action and a window losing focus all reach the pause screen during
## a section exactly as they do during a day: the same continue, the same held restart, the same
## quit, and the same stashed heading through `TouchControls`. **Booted for real** on the building
## and walked out of its brief, with the quit and the reload handed to counters (`main.use_quit()`,
## `main.use_reload()`), since the real ones would take the runner's own scene away: the pause
## screen's own quit and restart signals are heard reaching them, the window's focus loss is the
## `ReturnWindow`'s own notification, `Esc` is pushed through the viewport as a key arrives, and her
## heading is held by the on-screen controls (a click east of her, what a tap locks in).
## `--no-focus-pause` is a second boot under that flag.
##
## **`Esc` over a pause already open is the pause screen's to answer**: it reaches the screen before
## `main` and closes it (`PauseScreen._unhandled_input()`), so what is checked is that it closes
## and no second pause opens over it; `main`'s own refusal to open over an open pause is not
## reachable by a real key while the screen answers first.
func _test_the_escape_pauses_the_same_way_a_day_does(t: TestRunner) -> void:
	var calls := {"quits": 0, "reloads": 0}
	var hand := func(node: Node) -> void:
		var main := node as Main
		main.use_quit(func() -> void: calls["quits"] += 1)
		main.use_reload(func() -> void: calls["reloads"] += 1)
	var escape := await _boot_the_escape(t, DaySpec.Section.BUILDING, PackedStringArray(), hand)
	var main := escape.main
	var pause := Boot.pause(main)
	await Boot.press_continue(t, main)
	t.check(Boot.day(main).is_running(), "the section's clock is running")
	t.check(not pause.is_open(), "and nothing is paused yet")
	t.check(Boot.day(main).can_process() and Boot.interior(main).can_process(),
			"the section's clock and the building process while the tree is running")

	# The quit is pressed where the game fires it: with the pause open, as a `Q` through the viewport.
	t.get_viewport().push_input(_action("pause"))
	t.check(pause.is_open(), "Esc opens the pause")
	t.get_viewport().push_input(_key(KEY_Q))
	t.check(calls["quits"] == 1, "Q on the open pause reaches the same quit a day's pause reaches")
	UI.dismiss(pause)
	t.get_tree().paused = false

	# Her heading, held by the on-screen controls: let go while the pause is up, and given back by
	# the pause screen's close only if it stashed it in these same controls. The controls are let a
	# frame of the walk first, so they have seen the tree running since the brief.
	await UI.frames(t)
	var controls := Boot.touch_controls(main)
	var east: Vector2 = controls.get_viewport().get_canvas_transform() \
			* (Boot.player(main).global_position + Vector2(200.0, 0.0))
	UI.push(controls, UI.mouse_at(east, true))
	UI.push(controls, UI.mouse_at(east, false))
	var held := Input.is_action_pressed(&"move_right")
	var window := main.get_node("ReturnWindow") as ReturnWindow
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	t.check(pause.is_open(), "losing the window's focus opens the same pause a day's does")
	t.check(t.get_tree().paused, "and pauses the tree behind it")
	# *"Pause etc should exist the same way it does in the main game"* (PLAYTEST-114): the clock
	# and the building get their pausable mode from `main._pauses_with_the_game()` as the boot builds
	# them, and `Node.can_process()` is the question the engine asks before it delivers a callback.
	t.check(not Boot.day(main).can_process() and not Boot.interior(main).can_process(),
			"the section's clock and everything in the building stop while the pause screen is open")
	await UI.frames(t)
	var let_go := not Input.is_action_pressed(&"move_right")
	t.get_viewport().push_input(_action("pause"))
	t.check(not pause.is_open(), "Esc over the open pause closes it, and no second pause opens")
	t.check(held and let_go and Input.is_action_pressed(&"move_right"),
			"the pause screen can stash and restore her heading through the same touch controls")
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down", &"run"]:
		Input.action_release(action)
	t.get_tree().paused = false

	t.get_viewport().push_input(_action("pause"))
	t.get_viewport().push_input(_key(KEY_R))
	t.check(calls["reloads"] == 1, "and R on the open pause reaches the same restart a day's does")
	UI.dismiss(pause)
	t.get_tree().paused = false
	_free_the_escape(t, escape)

	var unpaused := await _boot_the_escape(t, DaySpec.Section.BUILDING,
			PackedStringArray(["--no-focus-pause"]))
	await Boot.press_continue(t, unpaused.main)
	(unpaused.main.get_node("ReturnWindow") as ReturnWindow).notification(
			Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	t.check(not Boot.pause(unpaused.main).is_open(),
			"--no-focus-pause suppresses that during the escape too")
	_free_the_escape(t, unpaused)

## Esc opens no pause over a section's brief or the epilogue, each of which stands between her and
## a walk not yet begun or done, nor over a lost section's outcome screen, which is a lost day's
## screen (tall-goose #2484); focus loss opens over none of them. **Booted for real** on the
## city section and walked through each screen the way the game reaches it — the brief, the
## outcome screen of a loss, the retry's brief, the epilogue — with every `Esc` pushed through
## the viewport and every continue pressed there.
func _test_pause_does_not_open_over_a_section_brief_or_the_epilogue(t: TestRunner) -> void:
	var escape := await _boot_the_escape(t, DaySpec.Section.CITY)
	var main := escape.main
	var summary := Boot.summary(main)
	var pause := Boot.pause(main)
	var window := main.get_node("ReturnWindow") as ReturnWindow
	var title: Label = summary.get_node("Root/Center/Lines/Title")
	var words := _section(DaySpec.Section.CITY).title()

	t.check(summary.is_showing() and title.text == words, "the section's brief is up")
	t.get_viewport().push_input(_action("pause"))
	t.check(not pause.is_open(), "Esc does not open the pause over a section's brief")
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	t.check(not pause.is_open(), "and neither does losing focus")

	await Boot.press_continue(t, main)
	EventBus.hard_fail_triggered.emit("abduction")
	await Boot.wait_out_the_loss_beat(t, main)
	t.check(summary.is_showing() and title.text != words, "a lost section's outcome screen is up")
	t.check(main.get_node_or_null(^"LossDrain") != null, "over a world that stays grey")
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	t.check(not pause.is_open(), "losing focus does not open the pause over it")
	t.get_viewport().push_input(_action("pause"))
	t.check(t.get_viewport().is_input_handled() and not pause.is_open(),
			"Esc is taken over it and opens no pause, as over a lost day's outcome screen")
	if pause.is_open():
		UI.dismiss(pause)
	t.check(t.get_tree().paused and summary.is_showing(),
			"and the outcome screen stays up with the tree paused")

	await Boot.press_continue(t, main)
	t.check(summary.is_showing() and title.text == words, "the retry's brief is up")
	t.check(main.get_node_or_null(^"LossDrain") == null, "in colour again")
	t.get_viewport().push_input(_action("pause"))
	t.check(not pause.is_open(), "Esc does not open the pause over it")

	await Boot.press_continue(t, main)
	Boot.player(main).global_position = Boot.day(main).spec().exit_points()[CityExit.Kind.TUNNEL]
	for _frame in 3:
		await t.get_tree().physics_frame
	t.get_viewport().push_input(_action("pause"))
	t.check(not pause.is_open() and not summary.is_showing(),
			"Esc opens nothing while she is walked into the tunnel")
	await _until_the_epilogue(t, main)
	t.check(summary.is_showing() and title.text == Texts.FINALE_TITLE,
			"out of the city, the epilogue is up")
	t.get_viewport().push_input(_action("pause"))
	t.check(not pause.is_open(), "Esc does not open the pause over the epilogue")
	window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	t.check(not pause.is_open(), "and neither does losing focus")
	_free_the_escape(t, escape)

## Physics frames until the epilogue is up, at most a bridge's walk and then some.
func _until_the_epilogue(t: TestRunner, main: Node) -> void:
	for _frame in 1500:
		if Boot.summary(main).is_showing():
			return
		await t.get_tree().physics_frame

## **The threshold is the game's own, and the ending waits for the walk-in.** Booted for real on the
## city section, for each way out: the point `Main` builds is the spine's own centre line (the
## tunnel's and the bridge's own column) on the centre of `FinalePlanner.exit_tile()`'s row; a tile
## short of it she is still in the city; on it the section is won and her control ends (she is led,
## the world is frozen, no summary yet); the epilogue comes only once she is inside the tunnel's
## opening, or across the whole deck `CityEdge` draws; and nothing of her own input steers her on
## the way.
func _test_the_game_walks_her_in_and_the_ending_waits_for_it(t: TestRunner) -> void:
	for exit_kind: int in [CityExit.Kind.TUNNEL, CityExit.Kind.BRIDGE]:
		var tunnel := exit_kind == CityExit.Kind.TUNNEL
		var name := "tunnel" if tunnel else "bridge"
		var escape := await _boot_the_escape(t, DaySpec.Section.CITY)
		var main := escape.main
		await Boot.press_continue(t, main)
		var city := Boot.city(main)
		var her := Boot.player(main)
		var summary := Boot.summary(main)
		var baby := Boot.baby(main)
		baby.seed_meters(100.0, 10.0)
		var spine_x := city.tunnel_world_position().x if tunnel else city.bridge_world_position().x
		var row_y := city.map().tile_to_world(FinalePlanner.exit_tile(city.map(), exit_kind)).y
		var threshold := Vector2(spine_x, row_y)
		var point: Vector2 = Boot.day(main).spec().exit_points()[exit_kind]
		t.check(point.is_equal_approx(threshold),
				"the %s's threshold is the spine's centre line on its last row (%s, %s)"
				% [name, point, threshold])

		her.global_position = threshold + Vector2(0.0, float(Tuning.TILE_SIZE)) \
				* (1.0 if tunnel else -1.0)
		for _frame in 3:
			await t.get_tree().physics_frame
		t.check(Boot.day(main).is_running() and her.steering_direction() == Vector2.ZERO,
				"a tile short of the %s's last row she is still in the city" % name)

		her.global_position = threshold
		for _frame in 3:
			await t.get_tree().physics_frame
		t.check(not Boot.day(main).is_running() and her.steering_direction() != Vector2.ZERO
				and not summary.is_showing()
				and t.get_tree().paused,
				"on the %s's last row the section is won, her control ends and no summary is up yet"
				% name)
		var excitement := baby.excitement_level()
		var sleepiness := baby.sleepiness_level()
		var state := baby.condition()
		await _until_the_epilogue(t, main)
		var inside := her.global_position.y <= -CityEdge.TUNNEL_DEPTH_TILES * float(Tuning.TILE_SIZE) \
				if tunnel else her.global_position.y >= city.map().world_size().y \
						+ CityEdge.BRIDGE_DECK_PX
		t.check(summary.is_showing() and inside,
				"the epilogue comes once she is %s (%s)"
				% ["inside the tunnel's opening" if tunnel else "across the whole deck",
				her.global_position])
		t.check(baby.excitement_level() == excitement and baby.sleepiness_level() == sleepiness
				and baby.condition() == state,
				("the baby's meters and state stand still for the walk, as they were at the %s's "
				+ "last row (excitement %.1f then, %.1f at the epilogue)")
				% [name, excitement, baby.excitement_level()])
		_free_the_escape(t, escape)

# ------------------------------------------------------ a resumed escape, and a handover ---

## *(2026-09-20, the player, on a save closed inside a section: "if I load into the game and I'm at
## escape I see the title screen, then the brief".)* A genuinely resumed escape — a page with nothing
## of the escape on its run, opening a save closed inside a section — opens on the title, with the
## section's clock standing still behind it, and the title's start raises the section's brief, the
## resume gate a resumed day has too. **Booted for real from a save on disk** (a scratch file, a
## windowed release run), handed a fresh run of the test's own that the save is read into, so what
## is checked is the boot's own decision — whether the section came from the file — not a screen
## this test opened by hand; the title's start is a press on its Tap button through the viewport.
func _test_a_resumed_escape_opens_on_the_title_before_its_first_brief(t: TestRunner) -> void:
	var config := RunConfig.parse(PackedStringArray(["--no-telemetry"]), "", false, false, {}, false)
	var save := GameSave.new(_SCRATCH_SAVE)
	save.configure(config)
	var closed := RunState.new()
	closed.start_run(SEEDS[0])
	closed.header().set_day(Tuning.RUN_LENGTH_DAYS)
	closed.facts().set_escape_section(DaySpec.Section.BUILDING)
	t.check(save.write(closed, false) == GameSave.Result.CONFIRMED,
			"a save closed inside the building is on disk")
	save.free()
	# A fresh page: nothing of the escape on the run it plays, only in the file.
	var run := RunState.new()
	var home := Boot.home_playing(t, run)
	var booted: Boot.Booted = await Boot.boot(t, _SCRATCH_SAVE, config,
			func(node: Node) -> void: (node as Main).use_sitting_home(home))
	var main := booted.main
	var day := Boot.day(main)
	var length: float = day.spec().seconds_on_the_clock()

	t.check(day.spec().section_kind() == DaySpec.Section.BUILDING,
			"the boot read the section off the save")
	t.check(Boot.title(main).is_open() and not Boot.summary(main).is_showing(),
			"a genuinely resumed escape opens on the title first, the section's brief not yet up")
	t.check(Boot.mode_name_drawn(Boot.title(main)) != "", "and names the mode, which the save already fixed")
	t.check(Boot.title(main).is_open() and t.get_tree().paused, "and the boot is behind its title")
	t.check(t.get_tree().paused and not day.can_process()
			and is_equal_approx(day.seconds_left(), length),
			"with the section's whole clock standing still behind the title (%.2f of %.2f)"
			% [day.seconds_left(), length])

	await Boot.press_title(t, main, "Tap")
	t.check(not Boot.title(main).is_open(), "pressing start closes the title")
	var title_label: Label = Boot.summary(main).get_node("Root/Center/Lines/Title")
	t.check(Boot.summary(main).is_showing() and title_label.text == "Escape the building",
			"and raises the section's own brief, in front of the section already built")
	t.check(not Boot.title(main).is_open(), "the title is behind her")
	t.check(t.get_tree().paused and is_equal_approx(day.seconds_left(), length),
			"the clock still standing still behind the brief")

	(home.get_node(NodePath(Sitting.NODE_NAME)) as Sitting).atlas().close_loading_window()
	t.get_tree().paused = false
	booted.free_all()
	t.check(not InputMap.action_get_events(&"move_right").is_empty(),
			"freeing the escape leaves the keys bound to their actions")
	home.free()

## `--route` booted into the building: the building's own walker presses the building's brief
## (`BuildingWalker`, the rig a route builds with the building), there is no city rig yet, and once
## the building is won the city is built, its brief raised, and the route rig presses that brief's
## continue the way a key does — through the run flow's own continue, with no special case in `main`.
## The building is won by its service door's `exit_requested`, and the rig is found by the name
## `main` gives it. The building's brief is left to the walker rather than continued here: a second
## continue for it, still in flight when the city's brief comes up, would press the city's brief in
## the rig's place.
func _test_a_route_rig_carries_the_building_on_into_the_city(t: TestRunner) -> void:
	var escape := await _boot_the_escape(t, DaySpec.Section.BUILDING,
			PackedStringArray(["--route", "tunnel"]))
	var main := escape.main
	var summary := Boot.summary(main)
	await _let_frames_pass(t, 4)
	t.check(main.get_node_or_null("RouteRig") == null and not summary.is_showing()
			and Boot.day(main).spec().section_kind() == DaySpec.Section.BUILDING,
			"a route booted into the building has no city to walk yet, and its walker pressed the"
			+ " building's brief")
	Boot.interior(main).exit_requested.emit()
	t.check(main.get_node_or_null("RouteRig") != null, "winning the building builds the rig with the city")
	await _let_frames_pass(t, 4)
	t.check(Boot.day(main).spec().section_kind() == DaySpec.Section.CITY and Boot.day(main).is_running()
			and not summary.is_showing(),
			"the rig pressed the city brief's continue: the city is walked")
	t.check(not t.get_tree().paused, "and the tree runs")
	_free_the_escape(t, escape)

## held before the branch in `main` was removed, and guards that the removal changed nothing.
func _test_a_route_rig_boots_the_city_section_and_walks(t: TestRunner) -> void:
	var escape := await _boot_the_escape(t, DaySpec.Section.CITY,
			PackedStringArray(["--route", "tunnel"]))
	var main := escape.main
	await _let_frames_pass(t, 4)
	t.check(main.get_node_or_null("RouteRig") != null and Boot.day(main).is_running()
			and not Boot.summary(main).is_showing(),
			"a route booted into the city walks it with no one pressing the brief")
	_free_the_escape(t, escape)

## The rig presses a section's first brief only: a retry brief, raised after a loss, stays up, so a
## lost city section stops there instead of retrying forever. Fails without the `_pressed` guard.
func _test_a_route_rig_presses_only_the_first_brief_of_a_section(t: TestRunner) -> void:
	var rig := RouteRig.new()
	t.add_child(rig)
	var presses := [0]
	rig.use_continue(func(_raised_in: int) -> void: presses[0] += 1)
	var city := _section(DaySpec.Section.CITY)
	rig.press_the_brief(city)
	await _let_frames_pass(t, 2)
	rig.press_the_brief(city)
	await _let_frames_pass(t, 2)
	t.check(presses[0] == 1, "the city's first brief is pressed and its retry brief is not (%d)" % presses[0])
	rig.press_the_brief(_section(DaySpec.Section.BUILDING))
	await _let_frames_pass(t, 2)
	t.check(presses[0] == 2, "another section's first brief is pressed")
	rig.press_the_brief(DaySpec.new())
	await _let_frames_pass(t, 2)
	t.check(presses[0] == 2, "a day's brief is left alone")
	rig.free()

func _let_frames_pass(t: TestRunner, frames: int) -> void:
	for i in frames:
		await t.get_tree().process_frame

## The handover reload from a won day 14 reaches the boot with the run's escape section already
## set — it was set on the run the sitting carries across the reload — so the boot does not count
## it as read off a save, and it opens straight on the building's own brief, with no title in front
## of it and the section's clock standing still behind the brief. Booted for real, on a run of the
## test's own that holds the section as the handover leaves it.
func _test_a_handover_does_not_open_on_the_title(t: TestRunner) -> void:
	var escape := await _boot_the_escape(t, DaySpec.Section.BUILDING)
	var main := escape.main
	var title: Label = Boot.summary(main).get_node("Root/Center/Lines/Title")
	t.check(not Boot.title(main).is_open(), "a handover does not raise the title")
	t.check(Boot.summary(main).is_showing() and title.text == "Escape the building",
			"it opens straight on the section's own brief")
	t.check(t.get_tree().paused and not Boot.day(main).can_process()
			and is_equal_approx(Boot.day(main).seconds_left(),
					Boot.day(main).spec().seconds_on_the_clock()),
			"with the section's whole clock standing still behind it")
	_free_the_escape(t, escape)

## *"the held restart from the escape ends in a fresh run with escape_section cleared"* — booted
## for real on the city section, with the reload handed to a counter (`main.use_reload()`), since a
## real one would throw away the runner's own scene. Both of the escape's own screens reach the
## restart, the same as a day's two: the pause screen's restart signal and the section brief's own
## restart button's (`DaySummary.restart_requested`); and each hands the sitting a fresh run, with
## no escape section, so the next boot starts it rather than opening the escape again. Its
## `_save.clear()` is exercised, at a scratch path, by `tests/test_save_wiring.gd`.
func _test_the_held_restart_from_the_escape_clears_the_section(t: TestRunner) -> void:
	var reloads := [0]
	var escape := await _boot_the_escape(t, DaySpec.Section.CITY, PackedStringArray(),
			func(node: Node) -> void: (node as Main).use_reload(func() -> void: reloads[0] += 1))
	var main := escape.main
	await Boot.press_continue(t, main)
	t.get_viewport().push_input(_action("pause"))
	t.get_viewport().push_input(_key(KEY_R))
	UI.dismiss(Boot.pause(main))
	t.get_tree().paused = false
	t.check(reloads[0] == 1, "the escape's own pause screen reaches the held restart, same as a day's")
	var sitting := escape.home.get_node(NodePath(Sitting.NODE_NAME)) as Sitting
	var after_the_pause := sitting.take_the_run()
	Boot.summary(main).restart_requested.emit()
	t.check(reloads[0] == 2,
			"and so does the section brief's own restart button — the same DaySummary a day uses")
	var after_the_restart := sitting.take_the_run()
	t.check(after_the_restart != escape.run and after_the_restart != after_the_pause
			and after_the_restart.facts().escape_section() == DaySpec.Section.NONE,
			"each restart hands the sitting a fresh run, with no escape section — the run the "
			+ "next boot starts")
	_free_the_escape(t, escape)

## The escape city's section spec, the one the run flow walks the city under.
static func _city_spec() -> DaySpec:
	return DaySpec.for_section(DaySpec.Section.CITY, RunConfig.FINALE_LENGTH_SECONDS)

## **A court the chains stop in is not shut by a seal, with one archway as with two**, on the ground
## the game plans the escape on: the blocks as day 14 leaves them, which the cases above do not paint
## (`_paint_day_one()`), and the seals drawn from the run's own `finale` stream of that day
## (`RunCalendar.day_rng()`). A seal stands over the mouth of a court whose chain goes in and out by
## the one archway, where nothing keeps it off, and she cannot get in, so the calm stop is no place to
## rest. These nine seeds of the game's lattice are the ones among the first 140 where that
## happened, found by asking every stop of every chain whether it is reached past the seals' bodies.
## They are the cities of a measurement, listed here as the cities that fail without the rule that
## keeps a seal off the mouths (`FinalePlanner._archways_walked_through()`), since the case is about what
## the generator lays beside a street and no hand-drawn map holds a chain's search over a whole lattice.
const SHUT_COURT_SEEDS := [26, 27, 35, 39, 74, 78, 80, 128, 135]

func _test_no_calm_place_of_the_walk_is_shut_by_a_seal_on_the_last_days_ground(t: TestRunner) -> void:
	var courts := 0
	for seed_value: int in SHUT_COURT_SEEDS:
		var map := MapCache.of(seed_value)
		_paint_the_last_day(map)
		var run := RunState.new()
		run.start_run(seed_value)
		var walk := FinalePlanner.route(map)
		var seals := DayPlanner.plan_the_escape_city(Shipped.rows(), map, walk,
				run.calendar().day_rng(Tuning.RUN_LENGTH_DAYS, "finale"), _city_spec(),
				GamePlanBuilder.over(map), false)
		var blocked := {}
		_block_every_body(t, map, seals, blocked)
		var reached := _flood_past_the_bodies(map, blocked,
				FinalePlanner.service_exit_world_position(map))
		for chain in walk.chains:
			for stop in chain.stops:
				var found := false
				for tile in stop.tiles:
					var world := map.tile_to_world(tile)
					var at := Vector2i(roundi(world.x / BODY_FLOOD_STEP), roundi(world.y / BODY_FLOOD_STEP))
					found = found or reached.has(at)
				if map.tile_at(stop.tiles[0]) == GameEnums.TileType.COURTYARD:
					courts += 1
				t.check(found, "seed %d: the calm place at %s is reached from the door past the seals"
						% [seed_value, stop.centre])
	t.check(courts > 0, "there were courts among the calm places to reach (%d)" % courts)
