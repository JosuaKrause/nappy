class_name ClosurePlanner
extends RefCounted
## Chooses which streets are closed today, and refuses to close so many that the day stops
## being a choice.
##
## The network is pruned per day so that the route is a real decision — avoidable, but clearly
## *not that way*. **A pruned network is not a corridor**, and that is the part to keep hold of: a
## single forced path is not a decision, and it would make a fixed city pointless because there
## would be nothing worth learning. So the day-level invariant is a floor, not a ceiling:
##
##     at least two distinct calm areas can still be walked to.
##
## It is checked before a closure is accepted rather than repaired afterwards — so the set that
## comes out of here always satisfies it, and there is no order-dependent unwinding to reason
## about.
##
## **Not "two distinct routes to two distinct calm areas".** Edge-disjointness stands in for
## winnability rather than being it — see `MIN_CALM_AREAS_REACHABLE` — and a wall is placed
## off the day's tree anyway, so what keeps the calm reachable is where a closure goes rather than
## how many ways round it there are.
##
## **A closure is a `wall`, in the sense `docs/CITY.md` gives that word**, and the practical
## difference is which streets it may land on: it is placed **off** the day's corridor,
## preferentially on a turning off it, so that a road block is guidance rather than a hindrance.
## See `_shuffled_candidates`, which is where that lives, and note what it does to the invariant
## above — a wall off the tree cannot cut the tree, so the check below is the second opinion on
## winnability rather than the thing that keeps it.
##
## Everything here is deterministic from the day's RNG. A run is learnable or it is nothing.

## How much likelier a closure is to land in a gap between two adjacent strands than on the rest of
## the rim it is already biased toward.
##
## The other half of *"wall or event"*, and it is the **impassable** half: an event in a gap makes
## switching strands expensive and a closure makes it impossible, which is why having both is
## variety rather than two names for the same thing. A day closes a handful of streets at most
## (`ClosurePlanner.closures_wanted()`: the act's `Tuning.CLOSURES_PER_ACT` drawn from a bag, thinned
## on a day the region wall stands), so this can be strong without closing many gaps — the
## quota is the limit.
const CLOSURE_GAP_BIAS := 4.0
## How much likelier a closure is to land on a turning off the day's corridor than on a street
## somewhere else entirely. **A closure never lands on the corridor at all** — that is a rule in
## `ClosurePlanner._shuffled_candidates` rather than a weight, because a wall across the route is
## not a worse wall, it is the opposite of one.
##
## **The same number pointing the other way is a different design**, and it is the easy mistake:
## aiming closures **at** the streets the player would have used treats a closure as an obstacle,
## and an obstacle nobody meets is scenery. A wall's job is to prune the ways that lead nowhere she
## should go. What survives from the obstacle reading is the reason for the rim: a wall nobody can
## see from the route prunes nothing, so the far corner of the map is what this weight exists to
## avoid.
const CLOSURE_WALL_BIAS := 5.0
## The day-level invariant, and the whole reason the planner is allowed to close anything:
## **at least this many calm areas are still reachable.** Two areas, because a choice of
## destination is what makes a choice of route mean anything — and because one of them may be the
## one she used yesterday, which the day has deliberately spoiled.
##
## **It does not demand two *distinct routes* to each of them.** Edge-disjointness is a **stand-in**
## for winnability, by Menger: two routes means no single street is a cut. That protection comes
## instead from where a wall is *placed* — off the day's tree, so it cannot cut the tree — and the
## second route is a niceness the day offers when the map allows one, measured by `RouteTree` (241
## areas of 241 that the map allowed one to) and gating nothing. Sealing off a section of the map is
## allowed, and it is the point.
##
## What is deliberately **not** weakened is the count. Dropping to one reachable area lets a day
## arrive where the only calm left is the one it spoiled this morning, which is the unwinnable day
## this constant exists to prevent.
const MIN_CALM_AREAS_REACHABLE := 2

## Somewhere today can be won: its own ground, and the streets it is entered from.
##
## **`rect` is what "reachable" is asked about now** — the tile rect of the area's own calm
## ground, the lot for open calm and the court alone for a courtyard — because the grid answers a
## question about tiles rather than about streets. `access` survives for the one thing still asked
## of the graph rather than the grid: `CityGenerator._the_calm_survives` and `validate()` test a
## *hard* blocker before its wall is built, when the street is absent from the lattice but its
## tiles are not yet a wall — a fact the grid, built from tiles, cannot see and the segment graph
## can.
class CalmArea extends RefCounted:
	var block: Vector2i
	var rect: Rect2i
	var access: Array[StreetNetwork.Segment] = []
	## How many archways the area's own ground is cut with: none for open ground, a courtyard's
	## `BlockLayout.passage_rects()` for a court.
	var archways := 0

	## Whether one of the streets the area is entered from may be closed: a court with more than one
	## way in, onto more than one street, keeps the other (`ClosurePlanner._leaves_every_court_a_way_in()`).
	## A park, which is walked through, and a court with one way in keep every street.
	func has_a_street_to_spare() -> bool:
		return archways > 1 and access.size() > 1

	## Whether every street the area is entered from is among `closed`, the keys of today's closures.
	func has_every_street_closed(closed: Dictionary) -> bool:
		for segment in access:
			if not closed.has(segment.key()):
				return false
		return true

## A line of the day's closure planning for the run log, written when the caller handed a trace
## in: the city hands its own, and a test that plans by hand may hand none.
static func _note(trace: RunTrace, kind: String, text: String) -> void:
	if trace:
		trace.note(kind, text)

## Plans the closures of the day `spec` describes. `map` must already be repainted for the day,
## because which blocks are calm is the thing the invariant is stated over and a requisitioned park
## is not one.
##
## `tree` is the day's corridor, and every closure is placed **off** it. The caller hands the one it
## is going to plan the rest of the day against, required so that nothing grows a second tree: the
## day's is grown once at dawn (`City._close_streets()`), with the day's tutorial route where the day
## walks one, which a tree grown here could not know.
##
## `region_plan` is likewise the caller's own, or grown fresh the same way — `RegionPlanner.
## plan_day` is a pure function of the run's rows, the map, the day and the tree. Its walls and
## doors are refused as closure candidates: a closure on a region boundary would be two things
## standing in the same spot, one placed by this pass and one by the region's own wall or door.
##
## **`CityMap.fenced_park_block()`'s fence comes back with the streets** (one `ParkClosure` per fenced run
## of its edge), after them and outside the day's quota: it is what `City` stands barriers at, the
## same way it stands them at a closed street's two mouths. Every other used area in `CityMap.
## shut_calm()` gets no fence at all — it is off the route tree but not off the ground, so nothing
## here draws anything for it. The fenced ground itself was decided at the repaint and is already
## closed on the map, so every candidate below is judged with it closed.
##
static func plan_day(rows: EventCatalogue, map: CityMap, spec: DaySpec,
		rng: RandomNumberGenerator, tree: RouteTree, region_plan: RegionPlan = null,
		trace: RunTrace = null) -> Array[RoadClosure]:
	var chosen := _close_streets(rows, map, spec, rng, tree, region_plan, trace)
	var fenced := map.fenced_park_block()
	if fenced.x >= 0:
		for fence in ParkClosure.fence(map, fenced):
			chosen.append(fence)
	return chosen

static func _close_streets(rows: EventCatalogue, map: CityMap, spec: DaySpec,
		rng: RandomNumberGenerator, tree: RouteTree, region_plan: RegionPlan,
		trace: RunTrace = null) -> Array[RoadClosure]:
	var chosen: Array[RoadClosure] = []
	var day := spec.day_number()
	# Whatever this day does or does not close, it owns the answer to which pits are empty — so a
	# day that closes nothing says so, rather than leaving yesterday's fallen tree missing from the
	# row. See `CityMap.set_closure_tree_pits`.
	map.set_closure_tree_pits([] as Array[Vector2i])
	var wanted := closures_wanted(spec, map)
	if wanted <= 0:
		return chosen

	var home := home_street(map)
	var areas := calm_areas(map)
	# Nothing to protect, or nowhere to protect it from: close nothing rather than guess.
	if not home or areas.size() < MIN_CALM_AREAS_REACHABLE:
		return chosen

	var kinds := ClosureDraw.kinds_for(day, map.city_seed())
	var reached := RoadClosure.kinds_on(day)
	var corridor := tree
	var regions := region_plan if region_plan else RegionPlanner.plan_day(rows, map, spec,
			corridor)
	# Built once and asked many times: the grid is the day's tiles, which do not move while
	# candidates are tried — only the barrier tiles a candidate would add do.
	var grid := ReachabilityGrid.build(map)
	# Which segment has a standing street tree, asked once rather than once per candidate — see
	# `StreetTrees` for why the same set also decides what `City` draws.
	var tree_segments := StreetTrees.segment_keys_with_trees(map)
	# The pits today's fallen trees take, collected as they are chosen and handed to the map whole
	# below.
	var emptied: Array[Vector2i] = []
	var today_closed := {}
	var places := places_to_reach_today(map, day, regions)
	for segment in _shuffled_candidates(map, home, areas, corridor, regions, rng):
		if chosen.size() >= wanted:
			break
		today_closed[segment.key()] = true
		if not _leaves_every_court_a_way_in(areas, today_closed):
			# The second street of a court with two archways: a pick the rule makes, not a near miss.
			today_closed.erase(segment.key())
			continue
		if _invariant_holds(map, grid, areas, today_closed, places):
			var kind := name_kind(kinds, reached, rng, tree_segments.has(segment.key()),
					_crane_offered(map, day, segment, reached)) as RoadClosure.Kind
			chosen.append(RoadClosure.new(kind, segment))
			if kind == RoadClosure.Kind.FALLEN_TREE:
				# The tree that fell is the one that is missing. Which pit is this planner's, and
				# the answer is the one nearest the middle of the street it closed — a gap at the
				# far end of the street from the wreck would read as two different trees.
				var centre := map.tile_rect_to_world(segment.tile_rect()).get_center()
				var pit := StreetTrees.pit_nearest(map, segment.key(), centre)
				if pit:
					emptied.append(pit.tile)
		else:
			# **A wall off the tree should never fail this**, so a failure is not a near miss to be
			# skipped quietly — it means the corridor and the wall disagree about where she is
			# going, which is the one bug this milestone can have that nothing else would show.
			# `tests/routes_closures_rig.gd` asserts it never happens over a sample of days
			# (`case_a_wall_off_the_corridor_never_fails_the_invariant`); the note is what would
			# say so in a real run.
			today_closed.erase(segment.key())
			_note(trace, "plan", "day %d: closing %s off the corridor would have cut the calm"
					% [day, RunTrace.tile(segment.a)])
	map.set_closure_tree_pits(emptied)
	return chosen

## Whether every court that has a street to spare (`CalmArea.has_a_street_to_spare()`) is still entered
## from one of its streets under `closed`, the keys of the day's closures: **a court with two archways
## may lose one street and never both**, so it stays somewhere she can walk into and out of. Checked
## before a closure is accepted, with the calm count, and never repaired afterwards.
static func _leaves_every_court_a_way_in(areas: Array[CalmArea], closed: Dictionary) -> bool:
	for area in areas:
		if area.has_a_street_to_spare() and area.has_every_street_closed(closed):
			return false
	return true

## How many streets the day `spec` describes closes in `map`'s city: its marble of its act's bag
## (`ClosureDraw.count_on()`). On a day the region wall stands (`DaySpec.region_wall_stands()`) the half
## (`ClosureDraw.GATEHOUSE_DAY_CLOSURE_SHARE`, rounded to the nearest street) is taken **before** the
## draw, so the bag holds the day's planned counts, and a gatehouse day never closes as many as a day of
## its act before the wall. *(azure-puffin, point 4: "when the guard houses are set up the
## city gets much harder to navigate let's loosen the density of the hard blocking events in that
## case"; "fewer of all three".)* A closure is one of the three hard blockers off the tree, with the
## seals and the wall-role catalogue rows, and the region wall dividing the city is what made the
## three together too much.
##
## **Fewer closures can only add ground she can reach** — every closure is off the tree and is only
## ever a barrier — so the invariant below is no harder to keep with a smaller quota, and the day's
## candidate order is unchanged: the same streets are tried first, and the quota stops sooner.
static func closures_wanted(spec: DaySpec, map: CityMap) -> int:
	return ClosureDraw.count_on(spec.day_number(), map.city_seed())

## The street the front door opens onto. Never closable — the home is a notch in a block with
## one exit, so sealing it seals the player in. docs/CITY.md states that exemption; this is where
## it is enforced.
static func home_street(map: CityMap) -> StreetNetwork.Segment:
	return map.street_network().segment_containing(
			map.world_to_tile(map.doorstep_world_position()))

## Today's calm ground, as areas with their own ground and ways in.
static func calm_areas(map: CityMap) -> Array[CalmArea]:
	var found: Array[CalmArea] = []
	for block in map.calm_blocks_now():
		var area := CalmArea.new()
		area.block = block
		area.rect = calm_area_rect(map, block)
		area.access = _access_segments(map, area.rect)
		var layout := map.layout_of(block)
		area.archways = layout.passage_rects().size() if layout else 0
		if not area.access.is_empty():
			found.append(area)
	return found

## The tile rect of a calm block's own calm ground — the open rect for open calm, falling back to
## the whole lot. The spoilage probe `tests/probes/m97_spoilage.gd` asks the same question of a
## calm block when it measures spoiling, and this is the one place it is answered.
static func calm_area_rect(map: CityMap, block: Vector2i) -> Rect2i:
	var layout := map.layout_of(block)
	if layout and layout.has_open_ground():
		return layout.open_ground()
	return map.lattice().block_rect(block)

## The streets a calm area can be entered from, found by walking out from its own tiles rather
## than by reasoning about the lot's geometry.
##
## **This is what replaced the lot-geometry version, and the bug it had is why.** The old
## `_access_streets` read the archway's side off the *lot rect*, which agrees with the *block* rect
## for a one-block courtyard and disagrees on three sides out of four for a four-block apartment
## complex — so the street it named was sometimes one of the complex's own absorbed streets, not in
## the lattice at all, which read as *this calm area cannot be reached from the home*. Walking the
## actual tiles has no geometry to get wrong: an open block's every bordering street is one step
## away and found immediately; a courtyard's archway is a corridor of non-street tiles the walk
## simply continues through until it reaches a real one, whatever shape the lot is.
static func _access_segments(map: CityMap, rect: Rect2i) -> Array[StreetNetwork.Segment]:
	var found := {}
	var visited := {}
	for tile in map.rect_tiles(rect):
		visited[tile] = true
	var queue: Array[Vector2i] = []
	for tile in map.rect_tiles(rect):
		_queue_walkable_neighbours(map, tile, visited, queue)
	var head := 0
	while head < queue.size():
		var tile: Vector2i = queue[head]
		head += 1
		var segment := map.street_network().segment_containing(tile)
		# A **real** street is where this direction's search stops: what lies beyond it is not
		# "entered from" this area, it is somewhere the street itself leads on to. `segment_
		# containing` answers from tile geometry alone, so it still names a segment where a
		# four-block apartment complex's own absorbed street used to run, even though nothing
		# there is a street any more — an archway that happens to cross that footprint on its way
		# out must keep walking through it rather than stopping, or the "street" it names is one
		# `map.has_street` already says is not in the lattice at all.
		if segment and map.has_street(segment.key()):
			found[segment.key()] = segment
			continue
		_queue_walkable_neighbours(map, tile, visited, queue)
	var result: Array[StreetNetwork.Segment] = []
	for key: Vector3i in found:
		result.append(found[key])
	return result

const _NEIGHBOUR_OFFSETS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]

static func _queue_walkable_neighbours(map: CityMap, tile: Vector2i, visited: Dictionary,
		queue: Array[Vector2i]) -> void:
	for offset in _NEIGHBOUR_OFFSETS:
		var neighbour := tile + offset
		if visited.has(neighbour) or not map.is_walkable(neighbour):
			continue
		visited[neighbour] = true
		queue.append(neighbour)

# ------------------------------------------------------------ spent calm ---

## Which of the calm areas she has used this act (`spent`, most recent first) are taken off today's
## route tree: the tree neither grows a branch to one nor runs a route through it, though the
## ground stays calm and walkable — she is stopped by what `DawnSpoilers`
## places there, not by the ground itself. *(PLAYTEST-140, statement 8:
## "a used park is shut by the events placed in it, as before... and no route of the day goes
## through it".)* Called by `CityMap.repaint()`, before anything grows the day's tree, so the tree,
## the region plan and the street closures are all planned around what this excludes.
##
## **Checked before it is accepted, one area at a time, the way a street closure is** — never
## exclude everything and then reinclude until the day is legal. An area is refused for the day, and
## stays fully on the tree's table, when excluding it would:
##
## - **leave fewer than `MIN_CALM_AREAS_REACHABLE` calm areas open** — the count every
##   closure is held to, and what leaves the day a calm area to keep clean;
## - **cut anything off** — any tile the doorstep reaches with nothing excluded that it no longer
##   reaches with this area and every area already accepted, both simulated as if their ground were
##   impassable. That is stronger than the calm count, and it is the one question that covers every
##   guarantee at once: the other calm areas, day 9's door and the power station's door, and every
##   street a route could need, since a park that is the only way between two parts of the city is a
##   park a route still has to be allowed through.
##
## `protected` is never excluded: day 12's park, whose swing is the day's task. An area that is not
## calm today (requisitioned since, or never calm) is not in `map.calm_blocks_now()` and is passed over.
##
## **`fenced` is the fence carried into today, or `Vector2i(-1, -1)` when none is** (`CityMap.
## fenced_park_block()`, still in `map.calm_blocks_now()` here because the repaint closes its ground
## only after this returns). It is known before anything is judged: its area is already off the
## tree, so it is not in the count of open areas nor reached by the doorstep, and its ground is
## already impassable in the field every candidate is compared with. It is never a candidate, and
## never in what this returns.
## A refused area is still one she has used, so `DawnSpoilers` spoils it
## — which every accepted area not chosen as `CityMap.fenced_park_block()` also gets, since exclusion from
## the tree is the only thing accepting an area here actually does.
static func calm_to_shut(map: CityMap, spent: Array[Vector2i],
		protected: Array[Vector2i] = [], trace: RunTrace = null,
		fenced: Vector2i = Vector2i(-1, -1)) -> Array[Vector2i]:
	var shut: Array[Vector2i] = []
	var candidates: Array[Vector2i] = []
	for block in spent:
		if block in map.calm_blocks_now() and not block in protected and not block == fenced \
				and not block in candidates:
			candidates.append(block)
	if candidates.is_empty():
		return shut
	var home := _home_tile(map)
	# Every area already off the tree, the carried fence and then each one accepted below.
	var off: Array[Vector2i] = []
	var blocked := {}
	if fenced in map.calm_blocks_now():
		off.append(fenced)
		for tile in map.rect_tiles(calm_area_rect(map, fenced)):
			if map.is_walkable(tile):
				blocked[tile] = true
	var before := map.walk_field(home, blocked)
	for block in candidates:
		if map.calm_blocks_now().size() - off.size() - 1 < MIN_CALM_AREAS_REACHABLE:
			_note(trace, "plan", "the calm area she used at %s stays open: shutting it would "
					% RunTrace.tile(block) + "leave fewer than %d open"
					% MIN_CALM_AREAS_REACHABLE)
			continue
		var trial := blocked.duplicate()
		for tile in map.rect_tiles(calm_area_rect(map, block)):
			if map.is_walkable(tile):
				trial[tile] = true
		var after := map.walk_field(home, trial)
		var cut := _tiles_cut_off(map, before, after, trial)
		if cut > 0:
			_note(trace, "plan", "the calm area she used at %s stays open: shutting it would cut "
					% RunTrace.tile(block) + "%d tiles off from the doorstep" % cut)
			continue
		if _open_calm_reached(map, after, off, block) < MIN_CALM_AREAS_REACHABLE:
			_note(trace, "plan", "the calm area she used at %s stays open: shutting it would "
					% RunTrace.tile(block) + "leave fewer than %d reachable"
					% MIN_CALM_AREAS_REACHABLE)
			continue
		shut.append(block)
		off.append(block)
		blocked = trial
		_note(trace, "plan", "the calm area she used at %s is shut today"
				% RunTrace.tile(block))
	return shut

## How many tiles `before` reached that `after` does not, leaving out the shut ground itself
## (`shut`). Both are `CityMap.walk_field()` sweeps from the doorstep, flat and indexed alike.
static func _tiles_cut_off(map: CityMap, before: PackedInt32Array, after: PackedInt32Array,
		shut: Dictionary) -> int:
	var cut := 0
	var width := map.size_in_tiles().x
	for index in before.size():
		if before[index] < 0 or after[index] >= 0:
			continue
		if shut.has(Vector2i(index % width, index / width)):
			continue
		cut += 1
	return cut

## How many calm areas neither shut already (`shut`) nor about to be (`besides`) still have a calm
## tile `field` reaches.
static func _open_calm_reached(map: CityMap, field: PackedInt32Array, shut: Array[Vector2i],
		besides: Vector2i) -> int:
	var reached := 0
	for block in map.calm_blocks_now():
		if block == besides or block in shut:
			continue
		for tile in map.rect_tiles(calm_area_rect(map, block)):
			if Tile.is_calm(map.tile_at(tile)) and map.reaches(field, tile):
				reached += 1
				break
	return reached

# ---------------------------------------------------------------- invariant ---

## The day-level guarantee, in one place: enough calm areas can still be walked to.
##
## **It asks the grid rather than the junction graph now**, because the graph cannot see a park or
## an alley at all — it only knows a street is an edge, never that the ground beside it is calm
## ground somebody can step onto from a direction no barrier stands across. `grid` is the day's
## tiles, built once per `plan_day` call; `today_closed` is the segments a candidate would add on
## top of it, which is where the barrier tiles asked of the grid actually come from — see
## `_barrier_tiles`.
##
## **It asked for two distinct routes to each of them until 2026-08-31**, and the player's own
## clarification is why it does not: *"the two routes guarantee is not a hard rule."* See
## `MIN_CALM_AREAS_REACHABLE` for what that leaves standing and what it deliberately does
## not weaken.
##
## **It also asks for each of the day's own destinations** (`places`, from
## `places_to_reach_today()`, empty on most days): the resistance's door, swing or the power
## station's front door on theirs. Each is a set of tiles, and one tile of each
## has to stay reached — a closure that would cut every one of them off is refused the same way one
## that would cut the calm off is, before it is accepted. The day's tree reaches every one of them
## (`RouteTree.for_day`) and every closure is placed off the tree, so like the calm half this is the
## second opinion rather than the thing that keeps it.
##
## **With today's fenced park closed as well** (`CityMap.fenced_park_block()`, in `map.closed_tile_set()` from
## the repaint on): a street closure that leaves two areas reachable only through the one park that
## is actually fenced has left them unreachable. A merely-shut area (`CityMap.shut_calm()`) is not
## in `closed_tile_set()` — its ground stays open, so a street closure may still rely on a route
## through it.
static func _invariant_holds(map: CityMap, grid: ReachabilityGrid, areas: Array[CalmArea],
		today_closed: Dictionary, places: Array[Array] = []) -> bool:
	var blocked := _barrier_tiles(map, today_closed)
	blocked.merge(map.closed_tile_set())
	var reached := grid.flood([_home_tile(map)], blocked)
	for place: Array in places:
		var place_reached := false
		for tile: Vector2i in place:
			if grid.reaches(tile, blocked, reached):
				place_reached = true
				break
		if not place_reached:
			return false
	var reachable := 0
	for area in areas:
		if _area_is_reached(map, grid, reached, blocked, area):
			reachable += 1
			if reachable >= MIN_CALM_AREAS_REACHABLE:
				return true
	return false

## What `_invariant_holds` must still reach besides the calm: one set of tiles per destination the
## day sends her to, of which one tile has to stay reached — the candidate tiles of the day's
## narrow resistance target (`ResistanceSteps.narrow_target_on`) on days 9, 12 and the last night,
## whose target is the pavement in front of the power station's front door. The same pool
## `ResistanceDirector` draws the contact from (`NarrowTargetPool.tiles`). Empty on
## every other day, and a pool with no tiles in it is left out rather than failing every closure:
## a day with nothing to send her to asks nothing of the closures about it.
static func places_to_reach_today(map: CityMap, day: int,
		region_plan: RegionPlan) -> Array[Array]:
	var places: Array[Array] = []
	var target := NarrowTargetPool.tiles(ResistanceSteps.narrow_target_on(day), map,
			region_plan)
	if not target.is_empty():
		places.append(target)
	return places

static func _home_tile(map: CityMap) -> Vector2i:
	return map.world_to_tile(map.doorstep_world_position())

## Whether some tile of `area`'s own calm ground is reached, under a `reached` set `grid.flood()`
## produced for this same `blocked` dictionary.
static func _area_is_reached(map: CityMap, grid: ReachabilityGrid, reached: Dictionary,
		blocked: Dictionary, area: CalmArea) -> bool:
	for tile in map.rect_tiles(area.rect):
		if Tile.is_calm(map.tile_at(tile)) and grid.reaches(tile, blocked, reached):
			return true
	return false

## Every tile a barrier would stand on for the segments in `closed` — the two mouths of each, which
## is where `RoadClosure` actually places one. **Never the whole street**: the ground between the
## two mouths is not blocked by a barrier standing at either end of it, which is the fact
## `RoadClosure.tiles()` gets right and `_invariant_holds` needs too, or a candidate would be
## judged against a street that is not the one the closure actually builds.
static func _barrier_tiles(map: CityMap, closed: Dictionary) -> Dictionary:
	var tiles := {}
	for key: Vector3i in closed:
		if not map.has_street(key):
			continue   # ground a calm zone painted over, not a street with a barrier on it
		var segment := map.street_network().by_key(key)
		if not segment:
			continue
		for at_a: bool in [true, false]:
			for tile in map.rect_tiles(segment.mouth_rect(at_a)):
				tiles[tile] = true
	return tiles

# ---------------------------------------------------------------- placement ---

## Every street the day may shut, in the order it will try them.
##
## **A closure is guidance rather than a hindrance, and this is where that is decided.** Biasing one
## *onto* the streets the player would have used treats it as an obstacle, on the argument that an
## obstacle nobody meets is scenery. It is a **wall** instead: it prunes the ways that lead nowhere
## she should go, so that the ways that remain are obvious. Placing one across her route is the
## defect, not the point.
##
## So the tree is not weighted against, it is **excluded**. A wall that cuts the corridor is not a
## worse wall, it is the opposite of one, and the guarantee that it cannot happen is what lets the
## rest of the day be planned against a tree that is still walkable when the barriers go up.
##
## What is left splits in two, and the preference between them is `CLOSURE_WALL_BIAS`:
##
## - **The rim** — a turning off a street the routes run down. This is what a closure is *for*: it
##   is read from the junction, where the wrong way is still a choice, which is the same reason
##   `RoadClosure` seals both mouths rather than putting one sign half way down.
## - **Everywhere else** — legal, and it is the far corner of the map that the old bias existed to
##   avoid. Kept in the pool rather than refused, because a day that cannot find its quota of
##   rim streets should still shut something.
##
## **And one part of the rim is worth more than the rest of it.** A **gap** is the single street two
## adjacent strands of today's corridor are joined by — see `RouteTree.gaps()` — and shutting some
## of them is what stops two parallel routes from being one wide one. A closure is the *impassable*
## half of that, where a wall event is the costly half. `CLOSURE_GAP_BIAS` is the preference, and
## the day's quota is what keeps it a *sometimes*: a handful of streets shut a day cannot close
## fifteen gaps however hard it aims at them.
##
## The invariant below is unmoved and still does the deciding. A gap is off the tree like every
## other candidate, so nothing here can cut the corridor; what the check catches is the same thing
## it always did.
##
## **A calm area's own access streets are refused outright, never merely weighted down.** This is
## the payoff the grid exists for, and it is one rule for two asymmetric reasons:
##
## - **A park is walked through**, so a barrier on any of its access streets — every street round
##   its lot, since `_access_segments` finds all of them — closes nothing. It is read as broken by
##   anybody standing at it looking at the open ground beside it.
## - **A courtyard with one archway is a pocket with one door**, so a barrier beside it is a real
##   closure — but not on the one street its archway opens onto, which is a courtyard's *own* access
##   street and nothing else. A barrier there does not lengthen the walk to the courtyard, it ends it.
##
## Refusing every area's access streets happens to cover both without asking which kind of calm
## area it is: an open block's access is every side of it, so refusing all of it is refusing
## "beside the park"; a courtyard's access is the one street its archway is on, so refusing it is
## refusing exactly that street and nothing beside it.
##
## **A courtyard with two archways onto two streets may lose one of them and never both**
## (`CalmArea.has_a_street_to_spare()`): the court is then a way through the block with one way left
## in it, which is a closure that lengthens the walk through it and does not end it. The streets of such
## a court are candidates like any other, and `_leaves_every_court_a_way_in()` refuses the second one
## before it is accepted. *(A pick of the builder's, open to the player's overturn: the plainer
## alternative is every court's streets refused outright, which keeps both streets of a court open
## every day.)*
##
## **Stated over the cells the barrier touches, not over the map.** M45 measured the global version
## — *does this closure lengthen the best route to any calm area* — and it does not work: 350
## closures across ten seeds changed the best route to the nearest calm area exactly once, because a
## Manhattan lattice with several calm areas almost always has another way round. The local version
## asked here needs no route search at all: it is a fact about which street an archway sits on.
##
## **The main road is refused outright** (inbox #1186 in gentle-owl: the main road's traffic always
## runs from the tunnel to the bridge, unhindered). A closure takes the whole segment out of the
## network, so one on the spine would stop its cars as a roadblock does. The day's closure count
## does not depend on the spine: the candidate pool lacks its segments and the quota is filled from
## the rest. The escape, which seals the main road (`DaySpec.seals_off_the_main_road()`, for
## `SealPlanner`), closes no streets and never runs this planner.
##
## **A region's boundary is refused outright too, wall and door alike.** A closure on a wall segment
## is two things in one place; a closure on a door would close a crossing the region plan is
## supposed to keep open (or hold shut, on its own terms) regardless of what `ClosurePlanner` rolls.
static func _shuffled_candidates(map: CityMap, home: StreetNetwork.Segment, areas: Array[CalmArea],
		tree: RouteTree, region_plan: RegionPlan,
		rng: RandomNumberGenerator) -> Array[StreetNetwork.Segment]:
	var rim := {}
	for key in tree.rim():
		rim[key] = true
	var gaps := {}
	for key in tree.gaps():
		gaps[key] = true
	var access := {}
	for area in areas:
		if area.has_a_street_to_spare():
			continue
		for segment in area.access:
			access[segment.key()] = true
	var boundary := {}
	for segment in region_plan.wall_segments():
		boundary[segment.key()] = true
	for segment in region_plan.door_segments():
		boundary[segment.key()] = true
	var pool: Array[StreetNetwork.Segment] = []
	var weights: Array[float] = []
	for segment in map.street_network().segments():
		var key := segment.key()
		if key == home.key() or not map.has_street(key) or tree.is_on_the_tree(key) \
				or access.has(key) or boundary.has(key) or map.is_main_road_segment(segment):
			continue
		pool.append(segment)
		var weight := CLOSURE_WALL_BIAS if rim.has(key) else 1.0
		weights.append(weight * CLOSURE_GAP_BIAS if gaps.has(key) else weight)

	var order: Array[StreetNetwork.Segment] = []
	while not pool.is_empty():
		var index := _pick_weighted(weights, rng)
		order.append(pool[index])
		pool.remove_at(index)
		weights.remove_at(index)
	return order

static func _pick_weighted(weights: Array[float], rng: RandomNumberGenerator) -> int:
	var total := 0.0
	for weight in weights:
		total += weight
	var roll := rng.randf() * total
	for index in weights.size():
		roll -= weights[index]
		if roll <= 0.0:
			return index
	return weights.size() - 1

## What closed this street. **A fallen tree is not in the bag**: it is offered only where a tree stood
## — *(2026-09-11, the player: "fallen trees should only be possible on streets with trees and one
## spot should be empty (the fallen tree's spot)")* — and on such a street it comes at its old odds,
## its weight in `RoadClosure.KINDS` times `_FALLEN_TREE_STREET_BIAS` against the weights of the
## other kinds the day has reached (`reached`): the gate is what the player asked for and the weight is
## what keeps the kind visible, tree-lined streets being a small fraction of the city. Any other
## street, and a tree-lined one the fallen tree did not take, is closed by a marble taken out of the
## day's hand (`ClosureDraw.kinds_for()`, the day's marbles of its act's bag, so a kind does not come
## again before the act's marbles of it have run out): act I closes a street by accident and act IV by
## bringing the building down. A fallen tree takes no marble, so a hand never runs short of the
## streets the day closes.
##
## **Then a crane may take the street** (`crane_offered`, `_crane_offered()`), when the marble is
## drawn, the street was not taken by a fallen tree and the marble is one a crane may replace
## (`RoadClosure.a_crane_may_take()`: a kind of act I's, never the cordons and collapses of the later
## acts' escalation): the marble stays drawn, and the planner's `rng` is read the same number of
## times in the same order as on a street no crane can take. So every closure keeps its street
## whatever the cranes do, and every closure no crane takes keeps its kind. The kinds a street offers (`RoadClosure.offered_by_street()`) are left out of the weights
## the fallen tree's odds are taken against, the crane among them, so those odds are the fallen
## tree's against the bag's kinds.
static func name_kind(hand: Array[int], reached: Array[int], rng: RandomNumberGenerator,
		street_has_trees: bool, crane_offered: bool) -> int:
	if street_has_trees:
		var fallen := float(RoadClosure.KINDS[RoadClosure.Kind.FALLEN_TREE]["weight"]) \
				* _FALLEN_TREE_STREET_BIAS
		var others := 0.0
		for kind in reached:
			if not RoadClosure.offered_by_street(kind):
				others += float(RoadClosure.KINDS[kind]["weight"])
		if rng.randf() * (fallen + others) < fallen:
			return RoadClosure.Kind.FALLEN_TREE
	var at := rng.randi_range(0, hand.size() - 1)
	var picked := hand[at]
	hand.remove_at(at)
	return RoadClosure.Kind.CRANE if crane_offered and RoadClosure.a_crane_may_take(picked) else picked

## **Whether a crane is offered the accepted `street` on `day`**: the day has reached the crane's
## first day (`reached`, `RoadClosure.kinds_on()`), the street can take one
## (`RoadClosure.takes_a_crane()`), and a roll under `RoadClosure.CRANE_OFFER` comes up on a stream
## of its own, seeded by the city's seed, the day and the street's key. Its own stream, never the
## planner's, is what keeps every other closure's street and kind where they are.
static func _crane_offered(map: CityMap, day: int, street: StreetNetwork.Segment,
		reached: Array[int]) -> bool:
	if not reached.has(RoadClosure.Kind.CRANE) or not RoadClosure.takes_a_crane(map, street):
		return false
	var roll := RandomNumberGenerator.new()
	roll.seed = hash("closure-crane:%d:%d:%s" % [map.city_seed(), day, street.key()])
	return roll.randf() < RoadClosure.CRANE_OFFER

## What a fallen tree's weight is multiplied by on a street `StreetTrees` planted.
const _FALLEN_TREE_STREET_BIAS := 6.0
