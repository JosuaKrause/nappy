class_name RouteSidewalkRule
extends StreetRule
## **The sidewalk a route walks keeps a line she can take at no cost, with room for her body,
## junction to junction** (`_leaves_the_routes_sidewalk_open()`): the far side of a
## street answers a van, and nothing answers a van on the side the route is drawn down. What
## stands round the street, seals included, is asked with it.

var _map: CityMap
var _corridor: Corridor
## What this rule has read of the announced list: the plans of it that count against a walked
## sidewalk and reach it (`_standing_near()`), by the sidewalk's place in
## `Corridor.walked_sidewalks()`.
var _near_by_sidewalk := {}
## What this rule has read of each plan (`_is_near()`), by plan: which walked sidewalks it counts
## against and reaches, so a plan is read once a sidewalk however many lists it stands in.
var _readings := {}
const _MOST_READINGS := 4096
## Which walked sidewalks a box can meet (`RectBuckets`), and the list of them it was made over.
var _sidewalk_buckets: RectBuckets
var _bucketed: Array

## **What this rule has read of one plan**: for each walked sidewalk asked, whether the plan counts
## against it and reaches it, as of the plan's version (`EventPlan.line_version()`).
class _Reading extends RefCounted:
	var version := 0
	var near := {}
	## Whether every sidewalk the plan counts against and reaches is in `near` (`read_ahead()`), so
	## one not in it is one it does not.
	var is_whole := false

	func _init(of_version: int) -> void:
		version = of_version

func _init(map: CityMap, corridor: Corridor) -> void:
	_map = map
	_corridor = corridor

## Overrides StreetRule._read_afresh.
func _read_afresh() -> void:
	_near_by_sidewalk = {}

## Overrides StreetRule.prepare.
func prepare() -> void:
	if _corridor:
		_buckets_of(_corridor.walked_sidewalks(_map))

## Overrides StreetRule.read_ahead.
##
## Every plan's reading is made whole: which walked sidewalks it counts against and reaches, found
## by asking only the sidewalks its reach box can meet (`EventPlan.reach_box()`), so the first
## candidate judged among the plans finds each plan read at every sidewalk it asks.
func read_ahead(plans: Array[EventPlan]) -> void:
	if not _corridor:
		return
	var entries := _corridor.walked_sidewalks(_map)
	var buckets := _buckets_of(entries)
	for plan in plans:
		var reading := _reading_of(plan)
		if reading.is_whole:
			continue
		if not plan.paces_a_beat() and plan.counts_against_the_line():
			var reach := lane_reach_of(plan.row())
			for index in buckets.near(plan.reach_box(reach)):
				var entry: Array = entries[index]
				_is_near(plan, index, entry[2])
		reading.is_whole = true

## The buckets of the walked sidewalks `entries` (`Corridor.walked_sidewalks()`), made once for
## the list the corridor keeps.
func _buckets_of(entries: Array) -> RectBuckets:
	if not is_same(entries, _bucketed):
		var worlds: Array[Rect2] = []
		for entry: Array in entries:
			worlds.append(entry[2])
		_sidewalk_buckets = RectBuckets.new(worlds)
		_bucketed = entries
	return _sidewalk_buckets

## Overrides StreetRule.allows.
func allows(candidate: EventPlan, _tile: Vector2i,
		_placed: Array[EventPlan], around: Array[EventPlan]) -> bool:
	return _leaves_the_routes_sidewalk_open(candidate, around)

## **Nothing takes the sidewalk a route is walked along.** *"All obstacles should be routable around
## by eg crossing to the other side of the street, which in turn means the other side of the street
## must be open enough so we can walk on it unimpeded"* (PLAYTEST-69), and *"on the side of the
## street where the path was chosen only obstacles that can be bypassed should be possible"*
## (PLAYTEST-77).
##
## **It reads the route's own sidewalk rather than the street.** A street is walkable frontage to
## frontage, so *some* pavement staying open is what a walk needs in general — but the route is
## drawn along one of the two, the kerb tint marks that one, and a row that closes it has taken the
## line the day was pointing at even though the street as a whole is still walkable. So the walk
## this asks for is from one junction to the other **along the band the tree runs down**, over that
## band's own tiles and no others.
##
## **Cumulatively with everything already down**, the way the line rule reads and for the same
## reason: the street the probe names most often is closed by a pair rather than by one row, and a
## rule that only asked *does this row alone take the band* would accept both of them. Checked
## before the row is accepted and never repaired after — each row in turn is asked whether the day
## it is joining still has a line along every walked sidewalk.
##
## **Only a street has sidewalks.** Where a route's cells stand on a square or a courtyard's archway
## there is no band to walk along and no two ends to walk between, so the rule says nothing about
## that ground rather than inventing an answer for it — a row there is answered by the route's
## ground rule (`RouteGroundRule`) and by the line rule where the ground opens off a route's box or
## walked sidewalk (`RouteLineRule`). A **precinct** is paved frontage to frontage with no
## carriageway, so a band of it is walkable like any other and the arithmetic is unchanged.
##
## **It subsumes the whole-street question it replaces**: the two bands of a street are not
## four-connected to each other (the carriageway between them is out), so *some pavement is open*
## was already *one band is open* — and this asks it of the band that matters, of every row rather
## than of one, which is strictly the stronger claim.
##
## **A pacing row is not one of the rows it asks about**, and that is the line between this rule and
## the two that govern a beat. This one is about a **width**: ground a standing body takes and
## leaves taken. A beat takes its ground in **time** — *"yeller is something you can time. it stays
## on the route"* — so what governs it is whether the loop leaves an opening
## (`PacingOpeningRule._leaves_a_pacing_beats_opening`) and whether it reaches a crossing she can leave by
## (`StreetInvalidation._a_pacing_beat_walls_a_sidewalk`, as each placement judges the candidate). Counting his lens here as a width
## would refuse a man on the route's own sidewalk for the one reason the player has ruled out, and
## counting it against *another* row's placement would refuse a café a band a walk can already pass
## by waiting.
##
## **Two readings, either enough to refuse the candidate.** `closes_the_run` is the cost one, over
## `lane_reach_of()` rather than `EventDef.line_reach()` alone —
## `EventDef.shuts_its_sidewalk()`'s own role clause is asked of a row's own numbers before
## a tile is chosen, but `RowGround._times_for_role()` still offers a `WALL` a cell of the *same* lane that does not
## itself `carries_a_route` (a route need not use every cell of the block it is walked along), so a
## body legally rolled onto that cell can still physically close the lane the width rule is
## checking. `closes_a_walked_sidewalk_band` is the physical reading asked here for exactly that
## gap, over the same `standing` list.
func _leaves_the_routes_sidewalk_open(candidate: EventPlan, already: Array[EventPlan]) -> bool:
	if not _corridor or candidate.paces_a_beat() or not candidate.counts_against_the_line():
		return true
	var reach := lane_reach_of(candidate.row())
	var entries := _corridor.walked_sidewalks(_map)
	for index in entries.size():
		var entry: Array = entries[index]
		var world: Rect2 = entry[2]
		if not candidate.reach_touches(world, reach):
			continue
		var standing: Array[EventPlan] = [candidate]
		for plan in _standing_near(already, index, world):
			if plan != candidate:
				standing.append(plan)
		var segment: StreetNetwork.Segment = entry[0]
		if closes_the_run(_map, entry[1], segment.horizontal, standing):
			return false
		if closes_a_walked_sidewalk_band(_map, entry[1], segment.horizontal,
				bodies_of(_map, standing)):
			return false
	return true

## **The plans of `already` that count against the walked sidewalk at `index` of
## `Corridor.walked_sidewalks()` and reach it** (`world`, its rect), a pacing row left out: what the
## width question is asked among besides the candidate. Read once a list where the list is the one
## announced and still the size it was (`reads_among()`): a run of candidates is judged among one
## list of hundreds of plans, and reading them all again for each is most of what the rule costs.
## Any other list is read where it stands.
func _standing_near(already: Array[EventPlan], index: int, world: Rect2) -> Array[EventPlan]:
	if not is_announced(already):
		return _read_near(already, index, world)
	var kept: Array[EventPlan] = []
	if _near_by_sidewalk.has(index):
		kept = _near_by_sidewalk[index]
	else:
		kept = _read_near(already, index, world)
		_near_by_sidewalk[index] = kept
	return kept

## The plans of `already` that do not pace, count against the line and reach `world` (the sidewalk at
## `index`) by their own cumulative lane reach.
func _read_near(already: Array[EventPlan], index: int, world: Rect2) -> Array[EventPlan]:
	var near: Array[EventPlan] = []
	for plan in already:
		if _is_near(plan, index, world):
			near.append(plan)
	return near

## Whether `plan` does not pace, counts against the line and reaches `world`, the sidewalk at
## `index`, read once a plan and sidewalk. The plans a draw tries and drops pass through here too,
## so the readings are kept only while they stay few.
func _is_near(plan: EventPlan, index: int, world: Rect2) -> bool:
	var reading: _Reading = _reading_of(plan)
	if not reading.near.has(index):
		if reading.is_whole:
			return false
		reading.near[index] = not plan.paces_a_beat() and plan.counts_against_the_line() \
				and plan.reach_touches(world, lane_reach_of(plan.row()))
	var near: bool = reading.near[index]
	return near

## What this rule has read of `plan` as of its version: the one kept, or a new one where the plan
## has changed since.
func _reading_of(plan: EventPlan) -> _Reading:
	var reading: _Reading = _readings.get(plan)
	if reading == null or reading.version != plan.line_version():
		if _readings.size() >= _MOST_READINGS:
			_readings.clear()
		reading = _Reading.new(plan.line_version())
		_readings[plan] = reading
	return reading

## The reach this rule and the pacing one (`PacingOpeningRule`) gather the rows near a street by: the greater of
## `EventDef.line_reach()`'s cost-based reach and the physical standoff a solid body needs
## (`obstructs_within() + PLAYER_BODY_RADIUS`). A silent, cheap body — `delivery_van`'s own numbers —
## can close a lane by presence alone while charging nothing to walk past, so the filter that
## decides which rows are even worth asking `closes_a_walked_sidewalk_band` about has to see the
## wider of the two rather than only the one `EventDef.line_reach()` already answers. A parked vehicle's body is no disc
## and is not in it: the plan counts its rectangle beside it (`EventPlan.reach_touches()`).
static func lane_reach_of(def: EventDef) -> float:
	if def.obstructs_within() <= 0.0:
		return def.line_reach()
	return maxf(def.line_reach(), 0.0 if def.body().stands_on_its_ground() else def.obstructs_within() + Tuning.PLAYER_BODY_RADIUS)

## The ground the bodies of `rows` keep her off, what
## `closes_a_walked_sidewalk_band` asks for, each where its body stands on its street
## (`BodyStance.of_plan()`: a van parked across its sidewalk, a stall on the middle of one, a
## roadblock's band on the kerb beside its lane), and a body that spans the road as its own shape
## (`EventScheduler.ground_of()`) — a row with no body contributes nothing to a physical reading, however
## loud it is.
static func bodies_of(map: CityMap, rows: Array[EventPlan]) -> Array[ShutGround]:
	var found: Array[ShutGround] = []
	for plan in rows:
		if plan.obstructs_within() > 0.0:
			found.append(EventScheduler.ground_of(map, plan, BodyStance.of_plan(map, plan).center(),
					plan.obstructs_within()))
	return found

## Whether a body of `bodies` (`bodies_of()`) keeps her off `at`, the middle of a tile: her own body beside it counted,
## so a tile this answers is one she cannot pass the body on. The one reading of a body both questions below ask.
static func _a_body_takes(at: Vector2, bodies: Array[ShutGround]) -> bool:
	for body in bodies:
		if body.is_within(at, Tuning.PLAYER_BODY_RADIUS):
			return true
	return false

## The same question over an arbitrary run of a street's ground, which is what lets the width rule
## ask it of one sidewalk band and the pacing rule of the whole street. `horizontal` is the
## direction the walk has to get from one end of `rect` to the other along. `bodies` (`bodies_of()`) are what
## she cannot walk through, for a caller whose walk has to get past the cost of `rows` and the bodies at once:
## the pacing rule, where a van shuts the opening a beat leaves. This rule asks the bodies apart
## (`closes_a_walked_sidewalk_band()`).
static func closes_the_run(map: CityMap, rect: Rect2i, horizontal: bool,
		rows: Array[EventPlan], bodies: Array[ShutGround] = []) -> bool:
	var free := {}
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var tile := Vector2i(x, y)
			if not map.is_open(tile) or is_a_carriageway_tile(map, tile, horizontal):
				continue
			var at := map.tile_to_world(tile)
			var taken := _a_body_takes(at, bodies)
			for plan in rows:
				if taken or plan.denies(at, plan.line_reach()):
					taken = true
					break
			if not taken:
				free[tile] = true

	var last := (rect.end.x - 1) if horizontal else (rect.end.y - 1)
	var queue: Array[Vector2i] = []
	var seen := {}
	for tile: Vector2i in free:
		var at_the_start := tile.x == rect.position.x if horizontal \
				else tile.y == rect.position.y
		if at_the_start:
			seen[tile] = true
			queue.append(tile)
	var head := 0
	while head < queue.size():
		var at: Vector2i = queue[head]
		head += 1
		if (at.x if horizontal else at.y) == last:
			return false
		for step in StreetRule.NEIGHBOUR_STEPS:
			var next: Vector2i = at + step
			if free.has(next) and not seen.has(next):
				seen[next] = true
				queue.append(next)
	return true

## Whether a tile between two junctions is carriageway a line may not cross there.
##
## **The tile's own type decides, not its offset across the corridor.** A four-block calm zone is
## painted over the streets between its blocks, so those tiles sit at a road offset and are grass
## somebody walks on — *"an absorbed street is calm ground, not a closure"*. A precinct is paving
## frontage to frontage with no carriageway at all, and its middle tiles are not `ROAD` either, so
## the same test covers it without naming it. Public because the line rule takes a street's ground
## the same way (`RouteLineRule`), and one reading asked twice is stated once.
static func is_a_carriageway_tile(map: CityMap, tile: Vector2i, horizontal: bool) -> bool:
	var street := map.lattice().streets(not horizontal)
	if not street.is_road(street.offset_at(tile.y if horizontal else tile.x)):
		return false
	var type := map.tile_at(tile)
	return type == GameEnums.TileType.ROAD or type == GameEnums.TileType.CROSSING

## **Whether a set of physical bodies, ignoring cost, leave no lane of `SidewalkStance.HER_WIDTH`
## anywhere along a walked-sidewalk band** — the shared question
## `tests/probes/m129_walked_sidewalk_walls.gd` and `tests/test_events_placement.gd`'s
## `_test_no_body_closes_a_walked_sidewalk` both ask, moved here rather than kept as two copies, so
## the probe's printed number and the suite's asserted one can never quietly disagree about what
## *closed* means. `bodies` is `[position.x, position.y, radius]` per body rather than a `EventPlan`,
## because a suite sampling seals and region bodies alongside catalogue rows has no single class to
## hand this that all three already share.
##
## Tile-grained like `closes_the_run`, substituting a body's own physical
## `radius + PLAYER_BODY_RADIUS` for that rule's cost-based `EventDef.line_reach()` — see
## `SidewalkStance` for the same question asked of the gap beside one body.
##
## **The walk only has to connect the band's own genuinely open ends, not its raw tile-rect
## corners.** A street a big building has built over at one end (`CityMap.streets_built_over()`, a
## fixed, whole-run fact rather than anything a day places) has a shorter *real* sidewalk than its
## nominal rect — asking the walk to reach a tile that has been a building since generation would
## read every day of that street as closed by the ground alone, which is not a body and is not a
## defect in one. So the required span is between the outermost tiles that are still actually
## `SIDEWALK`, and a band with none at all — every tile built over or absorbed into a calm zone's
## park — has nothing to close and answers `false`.
static func closes_a_walked_sidewalk_band(map: CityMap, band: Rect2i, horizontal: bool,
		bodies: Array[ShutGround]) -> bool:
	var free := {}
	var first := -1
	var last := -1
	for y in range(band.position.y, band.end.y):
		for x in range(band.position.x, band.end.x):
			var tile := Vector2i(x, y)
			if map.tile_at(tile) != GameEnums.TileType.SIDEWALK:
				continue
			var along := x if horizontal else y
			first = along if first < 0 else mini(first, along)
			last = maxi(last, along)
			if map.is_closed(tile):
				continue
			if not _a_body_takes(map.tile_to_world(tile), bodies):
				free[tile] = true
	if first < 0:
		return false

	var queue: Array[Vector2i] = []
	var seen := {}
	for tile: Vector2i in free:
		var at_the_start := (tile.x if horizontal else tile.y) == first
		if at_the_start:
			seen[tile] = true
			queue.append(tile)
	var head := 0
	while head < queue.size():
		var at: Vector2i = queue[head]
		head += 1
		if (at.x if horizontal else at.y) == last:
			return false
		for step in StreetRule.NEIGHBOUR_STEPS:
			var next: Vector2i = at + step
			if free.has(next) and not seen.has(next):
				seen[next] = true
				queue.append(next)
	return true
