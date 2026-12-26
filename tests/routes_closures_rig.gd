extends RefCounted
## **The cases behind `test_routes_closures_a.gd`, `_b.gd` and `_c.gd`; not a suite itself.** Each
## part `prepare()`s the maps it owns and runs the cases it owns, so no suite runs two minutes
## serial; the three together make every check the one suite made.
## Road closures and the day-level route invariant: at least two distinct routes to at least two
## distinct calm areas, "distinct" meaning sharing no street -- stated once here and enforced in
## `ClosurePlanner`. This is the suite that has to be right, because the failure it guards against
## is invisible until it ruins somebody's run: a set of closures that leaves the player one way to
## one park -- or no way at all -- looks exactly like a normal morning until they have walked across
## the city and found the barrier.
##
## `test_routes_lattice.gd` keeps the open lattice's own shape, `test_routes_fallen_trees.gd` the
## fallen-tree rule that rides on top of a plan (a suite of its own, since it re-plans a seed's
## whole fourteen days uncached, which no case here needs), and `test_routes_kerb_tint.gd` the one
## test that needs a real scene tree.

## Enough seeds to catch a layout that only goes wrong in one arrangement.
##
## **Twelve is the count `case_every_planned_day_keeps_the_invariant` needs and it does not
## shrink.** That check is the reason this file exists -- a day that leaves nowhere to walk to is
## unwinnable and invisible until somebody has crossed the city -- and it is a property of a
## *layout* against a *plan*, so a seed is a genuinely new question rather than the same question
## asked again. It is the minutes this suite is worth spending.
##
## Nothing else here is stated over layouts that way, and the loops that are not say so in their
## own docstrings and use fewer. A sweep that wants all twelve takes `_maps`; one that wants a
## handful slices it.
const SEEDS := 12
## How many maps the sweeps that are about a *rule* rather than a *layout* walk. Six is a floor
## with room in it for the proportions those checks assert, and half the wall clock of twelve.
const RULE_SEEDS := 6
const BASE_SEED := 5150

var _maps: Array[CityMap] = []

## The maps `first` to `first + count - 1` of the sweep, each generated from the seed it has in the
## whole sweep (`BASE_SEED + index * 13`), so a part sees the cities the one suite saw.
func prepare(first: int, count: int, archways: int = Lattices.game().sizes().archways()) -> void:
	for i in range(first, first + count):
		_maps.append(CityGenerator.generate(BASE_SEED + i * 13,
				Lattices.housed(Lattices.game(), Lattices.game().sizes().house_rows(), archways)))


## The whole point. Every seed, every day, after the planner has taken what it wants.
func case_every_planned_day_keeps_the_invariant(t: TestRunner) -> void:
	for map in _maps:
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			var closures := _plan(map, day)
			var home := ClosurePlanner.home_street(map)
			var reachable := 0
			var closed := map.blocked_segments(_closed_set(closures))
			for area in ClosurePlanner.calm_areas(map):
				if map.street_network().route_count(home, area.access, closed, 1) >= 1:
					reachable += 1
			t.check(reachable >= ClosurePlanner.MIN_CALM_AREAS_REACHABLE,
					"seed %d day %d: %d calm areas can still be walked to, need %d"
					% [map.city_seed(), day, reachable, ClosurePlanner.MIN_CALM_AREAS_REACHABLE])

## docs/CITY.md's oldest exemption: the home is a notch in a block with one exit, so sealing
## the street outside it seals the player in however well connected the rest of the city is.
func case_the_home_street_is_never_closed(t: TestRunner) -> void:
	for map in _maps:
		var home := ClosurePlanner.home_street(map)
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			for closure in _plan(map, day):
				t.check(closure.street_key() != home.key(),
						"seed %d day %d does not shut the street outside the front door"
						% [map.city_seed(), day])

## A run is learnable or it is nothing: the same seed and day must shut the same streets.
##
## **Four maps, three days, and the two calls have to be uncached** — determinism is a property of
## `ClosurePlanner.plan_day` repeating itself, so this is the one caller that must pay for two real
## plans of everything it asks about. That doubling is what sizes it: a planner that consumed its
## RNG differently on a second call would differ on the first map and the first day, and what more
## maps buy is the chance that some *layout* makes it non-deterministic where another does not —
## which is not a thing a seeded RNG can do. Four rather than one so a single unlucky city cannot
## be the whole evidence.
func case_closures_are_deterministic(t: TestRunner) -> void:
	for map: CityMap in _maps.slice(0, 4):
		for day: int in [1, 7, 14]:
			var first := _plan_uncached(map, day)
			var second := _plan_uncached(map, day)
			t.check(first.size() == second.size(),
					"seed %d day %d shuts the same number of streets twice"
					% [map.city_seed(), day])
			for i in mini(first.size(), second.size()):
				t.check(first[i].street_key() == second[i].street_key()
						and first[i].kind() == second[i].kind(),
						"seed %d day %d shuts the same streets in the same way"
						% [map.city_seed(), day])

## The count is the act's, unless the invariant would not let the planner have that many —
## which is a floor it may fall short of, never a ceiling it may exceed.
##
## **And while the region wall stands it is fewer than the act's** — azure-puffin, point 4: "fewer
## of all three". Which days those are is the day's spec's answer (`DaySpec.region_wall_stands()`),
## the one the planner is handed. Asked against `Tuning.closures_for_day()`, the act's own quota,
## rather than against `ClosurePlanner.closures_wanted()`, which would read the rule back to itself:
## on a day with the wall whose act quota is more than one street, the day shuts fewer than that
## quota.
func case_closure_counts_follow_the_act(t: TestRunner) -> void:
	var thinned_days := 0
	for map in _maps:
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			var spec := DaySpec.for_day(day)
			var closures := _plan(map, day)
			var wanted := ClosurePlanner.closures_wanted(spec, map)
			t.check(closures.size() <= wanted,
					"seed %d day %d shuts at most the act's %d streets"
					% [map.city_seed(), day, wanted])
			if spec.region_wall_stands() and Tuning.closures_for_day(day) > 1:
				thinned_days += 1
				t.check(closures.size() < Tuning.closures_for_day(day),
						("seed %d day %d, with the region wall, shuts fewer than the act's %d " +
						"streets (%d)")
						% [map.city_seed(), day, Tuning.closures_for_day(day), closures.size()])
			for closure in closures:
				t.check(day >= int(RoadClosure.KINDS[closure.kind()]["first_day"]),
						"seed %d day %d: %s cannot happen yet"
						% [map.city_seed(), day, RoadClosure.display_name(closure.kind())])
	t.check(thinned_days > 0,
			"the sweep had days with the region wall and an act quota above one (%d)"
			% thinned_days)

## **Each act shuts exactly its quota's streets, thinned on the days the wall stands, in every city**:
## the bag moves a street from one day to another and neither makes nor loses one. The thinning is
## written out here as the rule the days ask the quota through (a half of it, rounded, from the day the
## wall stands) rather than read back from the planner.
func case_an_act_shuts_its_quota_in_every_city(t: TestRunner) -> void:
	for map in _maps:
		for act in range(1, Tuning.ACT_START_DAYS.size() + 1):
			var span := Tuning.act_days(act)
			var shut := 0
			var owed := 0
			for day in range(span.x, span.y + 1):
				for closure in _plan(map, day):
					if closure.kind() != RoadClosure.Kind.PARK:
						shut += 1
				var quota := Tuning.closures_for_day(day)
				owed += roundi(quota * ClosureDraw.GATEHOUSE_DAY_CLOSURE_SHARE) if DaySpec.for_day(day).region_wall_stands() else quota
			t.check(shut == owed, "seed %d act %d shuts %d streets, its quota's share is %d"
					% [map.city_seed(), act, shut, owed])

## **The planner closes by the kinds the bag drew the day**: a closure's kind is one of the day's hand
## (`ClosureDraw.kinds_for()`) as often as the hand holds it, the kinds a street offers apart: a fallen
## tree is no marble and comes on a tree-lined street at its own odds, and a crane takes a street
## whose marble was drawn, so a crane and the bag's kinds together are no more than the hand holds. A
## planner that rolled its own kinds would put cordons and accidents where the hand holds none.
func case_the_planner_closes_by_the_days_hand_of_kinds(t: TestRunner) -> void:
	var checked := 0
	for map in _maps:
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			var hand := ClosureDraw.kinds_for(day, map.city_seed())
			var used := {}
			var drew := 0
			for closure in _plan(map, day):
				var kind := closure.kind()
				if kind == RoadClosure.Kind.PARK or kind == RoadClosure.Kind.FALLEN_TREE:
					continue
				drew += 1
				if kind != RoadClosure.Kind.CRANE:
					used[kind] = int(used.get(kind, 0)) + 1
			checked += 1
			t.check(drew <= hand.size(), "seed %d day %d draws %d marbles from a hand of %d"
					% [map.city_seed(), day, drew, hand.size()])
			for kind: int in used:
				t.check(int(used[kind]) <= hand.count(kind),
						"seed %d day %d closes %d streets as %s with %d in its hand"
						% [map.city_seed(), day, int(used[kind]), RoadClosure.display_name(kind),
						hand.count(kind)])
	t.check(checked > 0, "the sweep had days to check against their hands (%d)" % checked)

## **A crane names a street's kind without reading the planner's stream** (`ClosurePlanner.name_kind()`,
## the step the planner names each accepted street's kind with). From the same state of the planner's
## `rng` and the same hand, naming a street with a crane offered and naming it without one leave the
## `rng` in the same state and the hand holding the same marbles, and name the same kind, but for a
## crane in place of a kind of act I's (`RoadClosure.a_crane_may_take()`): a cordon or a collapse stays
## itself. That is what keeps every closure's street, and every closure no crane takes its kind,
## whatever the cranes do; a crane that read the planner's stream would move every street picked after
## it. Real hands (`ClosureDraw.kinds_for()`) over every day, on streets with trees and without.
func case_a_crane_names_a_kind_without_reading_the_planners_stream(t: TestRunner) -> void:
	var cranes := 0
	var kept := 0
	for index in RULE_SEEDS:
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			var reached := RoadClosure.kinds_on(day)
			for street_has_trees: bool in [false, true]:
				var plain := RandomNumberGenerator.new()
				plain.seed = hash("name kind:%d:%d:%s" % [index, day, street_has_trees])
				var offered := RandomNumberGenerator.new()
				offered.seed = plain.seed
				var plain_hand := ClosureDraw.kinds_for(day, BASE_SEED + index * 13)
				var offered_hand: Array[int] = plain_hand.duplicate()
				var streets := 0
				while not plain_hand.is_empty() and streets < 64:
					streets += 1
					var label := "seed %d day %d street %d (trees %s)" % [index, day, streets,
							street_has_trees]
					var named := ClosurePlanner.name_kind(plain_hand, reached, plain, street_has_trees,
							false)
					var with_crane := ClosurePlanner.name_kind(offered_hand, reached, offered,
							street_has_trees, true)
					t.check(offered.state == plain.state and offered_hand == plain_hand,
							"%s: a crane offered leaves the planner's stream and hand as they are without"
							% label)
					var expected := RoadClosure.Kind.CRANE if RoadClosure.a_crane_may_take(named) \
							else named
					t.check(with_crane == expected, "%s: offered a crane, %s is named %s (expected %s)"
							% [label, RoadClosure.display_name(named), RoadClosure.display_name(with_crane),
							RoadClosure.display_name(expected)])
					if with_crane == RoadClosure.Kind.CRANE:
						cranes += 1
					elif named == RoadClosure.Kind.CORDON or named == RoadClosure.Kind.RUBBLE:
						kept += 1
	t.check(cranes > 0 and kept > 0,
			"the sweep named cranes (%d) and kept cordons and collapses offered a crane (%d)"
			% [cranes, kept])

## **A crane stands only where there is room for it, and its arm stands over nothing she can walk on.** Of every crane the planner
## stands over the sweep: its street runs east to west between houses with no way in or out of it but its two ends, all of its
## tiles are closed ground, no tree and no fixture stands in the crane, and every tile under its whole picture and under the
## tank's is the closed street's own or ground nobody can stand on. The arm ends inside the block north of the street. Asked of
## the real plans rather than of a rule written again here.
func case_a_crane_stands_only_where_it_fits(t: TestRunner) -> void:
	var cranes := 0
	var pictures := AtlasTable.baked()
	for map in _maps:
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			var closures := _plan(map, day)
			for closure in closures:
				if closure.kind() != RoadClosure.Kind.CRANE:
					continue
				cranes += 1
				var label := "seed %d day %d crane %s" % [map.city_seed(), day, closure.street_words()]
				var middle := closure.cause_centre(map)
				var crane := StreetFilling.crane()
				t.check(not closure.barrier_runs_across() and not closure.is_a_precinct(map),
						"%s stands on an east-west street with a road" % label)
				t.check(not map.fixtures().stand_on(crane.ground_at(middle), map.grid()), "%s stands in no tree and no fixture" % label)
				map.close_streets(closures)
				t.check(closure.tiles(map).all(func(tile: Vector2i) -> bool: return map.is_closed(tile)),
						"%s: nobody can come to stand between its barriers" % label)
				var block := map.street_network().by_key(closure.street_key()).tile_rect().position.y - Lattices.across().block()
				for drawn: Rect2 in [Rect2(middle - crane.middle(), pictures.native_size(crane.picture())),
						Rect2(middle - CraneLoad.tank().middle(), pictures.native_size(CraneLoad.tank().picture(0)))]:
					t.check(drawn.position.y >= map.grid().rows().start_of(block),
							"%s ends inside the block north of its street" % label)
					var under := Rect2i(map.world_to_tile(drawn.position), Vector2i.ONE)
					under = under.expand(map.world_to_tile(drawn.end - Vector2.ONE * 0.001) + Vector2i.ONE)
					for tile in map.rect_tiles(under):
						if map.is_walkable(tile) and not closure.covers_tile(tile):
							t.check(false, "%s stands over walkable %s outside its street" % [label, tile])
	t.check(cranes > 0, "the sweep stood cranes to look at (%d)" % cranes)

## Both mouths always come out, and nothing a closure marks closed ever stops being walkable —
## `close_streets` narrows *how much* of a street is unreachable, never whether the ground itself
## is still there.
func case_a_closed_street_is_out_of_the_network(t: TestRunner) -> void:
	var map := _maps[0]
	var closures := _plan(map, 12)
	map.close_streets(closures)
	t.check(not closures.is_empty(), "act IV shuts something")
	for closure in closures:
		for mouth: Rect2i in closure.mouth_rects():
			for tile in map.rect_tiles(mouth):
				t.check(map.is_closed(tile), "the mouth tile %s of a closed street is closed" % tile)
		for tile in closure.tiles(map):
			if map.is_closed(tile):
				t.check(not map.is_open(tile), "and is not open, though it is still walkable")
			t.check(map.is_walkable(tile),
					"a closure never moves a walkable tile — it only shuts it")
	map.close_streets([])

## How much of a closed street's own ground stays genuinely unreachable, on one (map, day) rather
## than the sweep below: a single street can go either way, since which of its cells sit beside an
## alley or a courtyard archway is a fact about that one street, not about closures in general —
## see `case_a_mid_segment_opening_stays_reachable_from_its_own_side` for the bypass itself. Only
## the sweep's aggregate is the thing this milestone promises: most of a closed street's ground
## stays closed, and a bypass is the exception it exists to let through, not the rule.
##
## Measured over every seed and every day this suite already plans (the loop below costs nothing
## `_plan`'s cache has not already paid for): 168 (map, day) pairs, aggregate ratio 0.81 — a floor
## with room under it, not the number itself, because the aggregate moves with which candidates
## `RouteTree.for_day` leaves off the tree and is not the milestone's own promise.
func case_most_of_a_closed_streets_ground_stays_closed(t: TestRunner) -> void:
	var sum_closed := 0
	var sum_total := 0
	for map in _maps:
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			var closures := _plan(map, day)
			map.close_streets(closures)
			for closure in closures:
				for tile in closure.tiles(map):
					sum_total += 1
					if map.is_closed(tile):
						sum_closed += 1
			map.close_streets([])
	t.check(float(sum_closed) / maxf(1.0, float(sum_total)) > 0.75,
			"most of a closed street's own ground is still closed, aggregated (%d of %d tiles)"
			% [sum_closed, sum_total])

## The bypass itself, found on real generated seeds rather than engineered by hand — the full
## `StreetNetwork.Segment` lattice a `RoadClosure` needs only exists at the generated city's own
## scale. Independent of `close_streets` and of home: given a segment whose side opens onto
## walkable ground partway along it (an alley mouth or a courtyard archway), barricading both of
## that segment's mouths still leaves the street tile beside the opening in the same component as
## the opening — the exact fact `CityMap.close_streets` relies on to leave that tile out of
## `closed_tile_set()`.
## Capped per seed rather than exhaustive: a park's every bordering street qualifies as an
## opening, so an uncapped scan floods dozens of times per city for a fact the first handful
## already establish.
const _OPENINGS_PER_SEED := 6

func case_a_mid_segment_opening_stays_reachable_from_its_own_side(t: TestRunner) -> void:
	var openings := 0
	for map in _maps:
		var grid := ReachabilityGrid.build(map)
		var found_this_seed := 0
		for segment in map.street_network().segments():
			if found_this_seed >= _OPENINGS_PER_SEED:
				break
			if not map.has_street(segment.key()):
				continue
			var found := _mid_segment_opening(map, segment)
			if found.is_empty():
				continue
			openings += 1
			found_this_seed += 1
			var opening: Vector2i = found[0]
			var street_side: Vector2i = found[1]
			var barrier := {}
			for at_a: bool in [true, false]:
				for tile in map.rect_tiles(segment.mouth_rect(at_a)):
					barrier[tile] = true
			var reached := grid.flood([opening], barrier)
			t.check(grid.reaches(street_side, barrier, reached),
					"seed %d: %s stays reachable from the opening at %s beside it, though both "
					% [map.city_seed(), street_side, opening]
					+ "mouths of %s are barricaded" % segment.key())
	t.check(openings > 0,
			"some generated street has a mid-segment opening to test (%d found)" % openings)

## A tile strictly between `segment`'s two mouths whose side opens onto walkable ground one step
## into the block — normally a building frontage, so a walkable tile there is an alley mouth or a
## courtyard archway landing mid-street. Returns `[the opening, the street tile beside it]`, or an
## empty array where the street has no such side.
func _mid_segment_opening(map: CityMap, segment: StreetNetwork.Segment) -> Array:
	var rect := segment.tile_rect()
	if segment.horizontal:
		for x in range(rect.position.x + 1, rect.end.x - 1):
			if map.is_walkable(Vector2i(x, rect.position.y - 1)):
				return [Vector2i(x, rect.position.y - 1), Vector2i(x, rect.position.y)]
			if map.is_walkable(Vector2i(x, rect.end.y)):
				return [Vector2i(x, rect.end.y), Vector2i(x, rect.end.y - 1)]
	else:
		for y in range(rect.position.y + 1, rect.end.y - 1):
			if map.is_walkable(Vector2i(rect.position.x - 1, y)):
				return [Vector2i(rect.position.x - 1, y), Vector2i(rect.position.x, y)]
			if map.is_walkable(Vector2i(rect.end.x, y)):
				return [Vector2i(rect.end.x, y), Vector2i(rect.end.x - 1, y)]
	return []

## The tile-level version of the promise, which is what the player actually experiences:
## with today's streets shut, walking from the doorstep still reaches calm ground.
func case_calm_ground_is_still_walkable_to(t: TestRunner) -> void:
	for map in _maps:
		for day: int in [1, 6, 11, 14]:
			map.close_streets(_plan(map, day))
			var reached := map.walk_field(
					map.world_to_tile(map.doorstep_world_position()), map.closed_tile_set())
			var found := false
			for tile in map.calm_tiles():
				if map.reaches(reached, tile):
					found = true
					break
			t.check(found, "seed %d day %d: calm ground can still be walked to"
					% [map.city_seed(), day])
			map.close_streets([])

## A closure is a **wall**, so it is placed off the day's corridor. *(M50 step 2: "a road block
## becomes guidance and is not a hindrance. It flips its role.")*
##
## **Never on the corridor** is absolute, asked once per closure: a wall across the route is not a
## worse wall, it is the opposite of one, and it is what lets the rest of the day be planned
## against a tree that is still walkable once the barriers are up. How often a closure lands on a
## turning off the corridor (`CLOSURE_WALL_BIAS`) or in a gap (`CLOSURE_GAP_BIAS`) is a proportion
## the tuning sets, not a promise a test could find broken, so it is not asserted.
##
## **`RULE_SEEDS` maps, every day of each**, because the act decides how many streets a day shuts,
## so sampling days would sample the closures unevenly.
func case_closures_land_where_a_wall_belongs(t: TestRunner) -> void:
	var total := 0
	# What an unbiased pick would land, summed over the same days: each closure is as likely to
	# be on a turning off the corridor (or in a gap) as that kind is common among the streets off
	# the corridor. The planner's own preference has to beat it, whatever the preference is set to.
	var on_the_rim := 0
	var in_a_gap := 0
	var rim_unbiased := 0.0
	var gap_unbiased := 0.0
	for map: CityMap in _maps.slice(0, RULE_SEEDS):
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			# Today's city before today's corridor: which blocks are calm is what the tree grows
			# from, and a repaint moves them. Growing one against yesterday's paint is a tree the
			# planner has never seen, which is what the first version of this test did.
			var tree := _todays_tree(map, day)
			var rim := {}
			for key in tree.rim():
				rim[key] = true
			var gap := {}
			for key in tree.gaps():
				gap[key] = true
			var off := 0
			var off_rim := 0
			var off_gap := 0
			for segment in map.street_network().segments():
				var key := segment.key()
				if map.has_street(key) and not tree.is_on_the_tree(key):
					off += 1
					off_rim += 1 if rim.has(key) else 0
					off_gap += 1 if gap.has(key) else 0
			var closures := _plan(map, day)
			if off > 0:
				rim_unbiased += float(closures.size() * off_rim) / off
				gap_unbiased += float(closures.size() * off_gap) / off
			for closure in closures:
				total += 1
				on_the_rim += 1 if rim.has(closure.street_key()) else 0
				in_a_gap += 1 if gap.has(closure.street_key()) else 0
				t.check(not tree.is_on_the_tree(closure.street_key()),
						"seed %d day %d: the closure at %s is off the corridor"
						% [map.city_seed(), day, closure.street_key()])
	t.check(total > 0, "the planner shuts streets at all (%d over %d seeds)" % [total, SEEDS])
	t.check(on_the_rim > rim_unbiased * 1.5,
			"closures land on a turning off the corridor more than chance would (%d against %.0f)"
			% [on_the_rim, rim_unbiased])
	t.check(in_a_gap > gap_unbiased * 1.5,
			"and in a gap more than chance would (%d against %.0f)" % [in_a_gap, gap_unbiased])

## **The payoff rule.** A closure never lands on a calm area's own access street: never beside a
## park, since a barrier there closes nothing the ground itself does not already leave open on
## every other side; never on a courtyard's one archway street, since that is the one street
## closing it seals the courtyard for real rather than merely making the walk longer.
func case_a_closure_never_lands_on_a_calm_areas_own_access(t: TestRunner) -> void:
	var checked := 0
	for map in _maps:
		var access := {}
		for area in ClosurePlanner.calm_areas(map):
			for segment in area.access:
				access[segment.key()] = true
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			for closure in _plan(map, day):
				checked += 1
				t.check(not access.has(closure.street_key()),
						"seed %d day %d: closure at %s is not a calm area's own access street"
						% [map.city_seed(), day, closure.street_key()])
	t.check(checked > 0, "some closures were planned to check (%d)" % checked)

## **A court with two archways keeps both its streets**: a closure never lands on either street of a court
## with two archways, the refusal of every calm area's access streets (`ClosurePlanner`) applied to a court
## that has two, while it is calm: each day's courts are read on that day's ground, since a court the arc has
## taken is calm ground no more. Over cities laid by two archways, some court has two streets to ask, so a
## court that is never reached cannot pass it, and a planner that let the second street be closed fails it.
func case_a_closure_never_lands_on_either_street_of_a_court_with_two_archways(t: TestRunner) -> void:
	var streets := 0
	var closures := 0
	for map in _maps:
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			var planned := _plan(map, day)
			var access := {}
			for area in ClosurePlanner.calm_areas(map):
				var layout := map.layout_of(area.block)
				if layout == null or layout.passage_rects().size() < 2:
					continue
				for segment in area.access:
					access[segment.key()] = true
			streets += access.size()
			for closure in planned:
				closures += 1
				t.check(not access.has(closure.street_key()),
						"seed %d day %d: closure at %s is not a street of a court with two archways"
						% [map.city_seed(), day, closure.street_key()])
	t.check(streets > 0, "some court had two archways to ask (%d streets)" % streets)
	t.check(closures > 0, "some closures were planned to check (%d)" % closures)

## `ClosurePlanner._invariant_holds`, restated here rather than exposed from it: a test that asks
## the code under test what the right answer is has not checked anything. `closed` is the
## candidate street on its own — the streets a calm zone absorbed need no barrier of their own,
## since their ground is already reflected as calm in the grid `map` was built into.
func _enough_calm_is_reachable(map: CityMap, grid: ReachabilityGrid,
		areas: Array[ClosurePlanner.CalmArea], closed: Dictionary) -> bool:
	var blocked := {}
	for key: Vector3i in closed:
		var segment := map.street_network().by_key(key)
		if not segment:
			continue
		for at_a: bool in [true, false]:
			for tile in map.rect_tiles(segment.mouth_rect(at_a)):
				blocked[tile] = true
	var home_tile := map.world_to_tile(map.doorstep_world_position())
	var reached := grid.flood([home_tile], blocked)
	var reachable := 0
	for area in areas:
		var found := false
		for tile in map.rect_tiles(area.rect):
			if Tile.is_calm(map.tile_at(tile)) and grid.reaches(tile, blocked, reached):
				found = true
				break
		if found:
			reachable += 1
			if reachable >= ClosurePlanner.MIN_CALM_AREAS_REACHABLE:
				return true
	return false

## **A closure never cuts the corridor, so the day-level invariant should never have to refuse
## one.** `ClosurePlanner` still checks each candidate and still skips a failure, because two
## independent mechanisms is what M50 kept deliberately rather than trusting the placement alone —
## but a skip means the wall and the tree disagree about where she is going, and that is a bug
## rather than a near miss. This is the assertion the planner's telemetry note stands in for at
## runtime: on two maps and three days, every candidate the planner reaches is legal.
##
## Every off-corridor street is tried rather than only the handful a day happens to reach, which
## is what makes the planner's `else` branch provably dead rather than merely unvisited. Two seeds
## and three days rather than twelve and fourteen: a grid flood is a real BFS over thousands of
## nodes rather than a max flow over a couple of hundred, so trying every street of every day of
## every seed costs minutes rather than seconds. The property is about the construction rather
## than about a layout, so a sample of days still exercises it.
func case_a_wall_off_the_corridor_never_fails_the_invariant(t: TestRunner) -> void:
	for i in 2:
		var map := _maps[i]
		var home := ClosurePlanner.home_street(map)
		var grid := ReachabilityGrid.build(map)
		for day: int in [1, 7, 14]:
			var tree := _todays_tree(map, day)
			var areas := ClosurePlanner.calm_areas(map)
			var closed := {}
			var refused := 0
			for segment in map.street_network().segments():
				var key := segment.key()
				if key == home.key() or not map.has_street(key) or tree.is_on_the_tree(key):
					continue
				closed[key] = true
				if not _enough_calm_is_reachable(map, grid, areas, closed):
					refused += 1
				closed.erase(key)
			t.check(refused == 0,
					"seed %d day %d: %d off-corridor streets would have cut the calm"
					% [map.city_seed(), day, refused])

## The streets a case has the day keep open for the fire's engine.
class _Kept extends FireStreets:
	var keys := {}

	## Overrides FireStreets.keeps_open.
	func keeps_open(key: Vector3i) -> bool:
		return keys.has(key)

## **A street kept open for the fire's engine is not closed, and another is in its place**: the day planned again with every
## street it closed kept open closes as many others.
func case_a_street_kept_open_is_closed_elsewhere(t: TestRunner) -> void:
	var day := 3
	for map in _maps:
		var kept := _Kept.new()
		var closed := _closed_set(_plan_uncached(map, day))
		kept.keys = closed
		var again := _closed_set(_plan_uncached(map, day, kept))
		var shut := 0
		for key: Vector3i in again:
			shut += int(closed.has(key))
		t.check(not closed.is_empty() and shut == 0 and again.size() == closed.size(),
				"seed %d: %d streets closed, none of the %d kept open" % [map.city_seed(), again.size(), closed.size()])

## A day, planned the way the game plans it: the city becomes today's city first, because
## which blocks are calm is what the invariant is stated over.
##
## **Memoized per (seed, day).** `ClosurePlanner.plan_day` now builds a `ReachabilityGrid` and
## floods it rather than asking a couple-hundred-node max flow, and a dozen functions in this file
## each plan every day of every seed independently — recomputing the same plan eight times over
## turned this suite from seconds into minutes without checking anything an eighth time did not
## already check. `case_closures_are_deterministic` is the one caller that has to see two genuinely
## independent calls and goes round this cache on purpose.
var _plan_cache := {}

func _plan(map: CityMap, day: int) -> Array[RoadClosure]:
	_repaint_for(map, day)
	var key := "%d:%d" % [map.city_seed(), day]
	if not _plan_cache.has(key):
		_plan_cache[key] = _plan_uncached(map, day)
	return _plan_cache[key]

func _repaint_for(map: CityMap, day: int) -> void:
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	map.repaint(state)

## `--spawn closure:0` reads the day's own closures rather than the tile grid: a planned day has a
## closure to look at, and the target stands her on a walkable tile outside its barrier, not on the
## doorstep it falls back to when the lookup finds none.
func case_a_spawn_beside_a_closure_lands_on_walkable_ground(t: TestRunner) -> void:
	var day := 6
	var map := _maps[0]
	var closures := _plan(map, day)
	t.check(not closures.is_empty(), "day %d has a closure to look at" % day)
	var streets := DayStreets.new()
	streets.begin_day(_todays_tree(map, day), null, closures)
	var header := RunHeader.new()
	header.set_day(day)
	var told: Array[String] = []
	var at := DevRig.for_spawn_target("closure:0", map, null, streets, null, header,
			RecordingTrace.new(told))
	t.check(map.is_walkable(map.world_to_tile(at)),
			"--spawn closure:0 lands on a walkable tile (%s)" % at)

## The real thing, with no memory of having been asked before — what `case_closures_are_
## deterministic` calls twice to find out whether `ClosurePlanner.plan_day` itself repeats itself,
## rather than whether a cache does.
func _plan_uncached(map: CityMap, day: int, kept: FireStreets = null) -> Array[RoadClosure]:
	_repaint_for(map, day)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("closures:%d:%d" % [map.city_seed(), day])
	return ClosurePlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day), rng,
			RouteTree.for_day(map, day, _tutorial_for(map, day)), null, null, kept)

## Today's city, and then today's corridor grown on it — the order `City.start_day` uses.
## Memoized for the same reason `_plan` is: several functions below ask for the same seed's same
## day.
var _tree_cache := {}
var _tutorial_cache := {}

## The tutorial route of the day whose spec walks one, null on every other day, as `City` hands it
## to the day's tree: the closures are planned off the tree that carries it.
func _tutorial_for(map: CityMap, day: int) -> TutorialRoute:
	var walk := DaySpec.for_day(day).tutorial_walk()
	if walk == DaySpec.TutorialWalk.NONE:
		return null
	if not _tutorial_cache.has(map.city_seed()):
		_tutorial_cache[map.city_seed()] = TutorialWalks.on(map)
	var walks: TutorialWalks = _tutorial_cache[map.city_seed()]
	return walks.route_for(walk)

func _todays_tree(map: CityMap, day: int) -> RouteTree:
	_repaint_for(map, day)
	var key := "%d:%d" % [map.city_seed(), day]
	if not _tree_cache.has(key):
		_tree_cache[key] = RouteTree.for_day(map, day, _tutorial_for(map, day))
	return _tree_cache[key]

func _closed_set(closures: Array[RoadClosure]) -> Dictionary:
	var closed := {}
	for closure in closures:
		closed[closure.street_key()] = true
	return closed

## How many closure streams a map tries on day 2's walk, each a different roll of the planner.
const _STREAMS_TO_TRY := 6

## **Day 2's walk and the streets it leaves open are never closed**: the tree the city grows on day 2
## carries the second walk (`RouteTree.for_day()`, the route handed in), so none of its lesson streets,
## day 1's four and the leg, and neither street it leaves open (the second park's own street and the
## spur) is among the day's closures, on any of the cities, whichever way she spent day 1: settled
## nowhere (the first park clean) and settled in the first park (`CityMap.set_spent_calm()`, then the
## repaint, as `DayDirector` hands it over), the case the route's cost for the far side is for. The
## second walk's park is not the first, so the city hands the route either way
## (the city's dawn, `City.start_day()`). Each map is repainted with nothing spent afterwards.
func case_day_twos_walk_is_never_closed(t: TestRunner) -> void:
	var day := 2
	var spec := DaySpec.for_day(day)
	var asked := 0
	for map in _maps:
		var route := _tutorial_for(map, day)
		var first := _tutorial_for(map, 1)
		if route == null or first == null:
			continue
		var kept := {}
		for segment in route.lesson_streets():
			kept[segment.key()] = true
		for segment in map.street_network().segments():
			if route.leaves_open(segment):
				kept[segment.key()] = true
		var second_park: Array[Vector2i] = [route.park_block()]
		t.check(not first.has_its_park_among(second_park),
				"seed %d: the first park is not the second walk's" % map.city_seed())
		for settled: bool in [false, true]:
			var spent: Array[Vector2i] = []
			if settled:
				spent.append(first.park_block())
			map.set_spent_calm(spent)
			_repaint_for(map, day)
			var tree := RouteTree.for_day(map, day, route)
			var closed := 0
			for stream in _STREAMS_TO_TRY:
				if _closes_any(ClosurePlanner.plan_day(Shipped.rows(), map, spec,
						_stream(map, stream), tree, null, null), kept):
					closed += 1
			asked += 1
			t.check(closed == 0,
					"seed %d, first park %s: no closure stands on day 2's walk or a street it leaves open (%d of %d streams do)"
					% [map.city_seed(), "spent" if settled else "clean", closed, _STREAMS_TO_TRY])
			map.set_spent_calm([] as Array[Vector2i])
			_repaint_for(map, day)
	t.check(asked > 0, "there were cities with a second walk to ask (%d)" % asked)

func _stream(map: CityMap, stream: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("closures:%d:%d" % [map.city_seed(), stream])
	return rng

func _closes_any(closures: Array[RoadClosure], streets: Dictionary) -> bool:
	for closure in closures:
		if streets.has(closure.street_key()):
			return true
	return false
