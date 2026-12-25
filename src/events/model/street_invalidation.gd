class_name StreetInvalidation
extends RefCounted
## **The day's placement rules a walk asks of a candidate** (`StreetRule`, one class per rule): the
## invalidation the design's draw leaves a refused row out by (inbox #1185 in gentle-owl, `docs/EVENTS.md`, "The
## three views and the placement order"), and the judge every other placement asks too, so the rules
## are stated once. A walk composes them from its spec: every walk's route rules (her line followed
## from a route's junction box onto the sidewalks she walks, a way across the street kept at each
## junction box she crosses (`WayAcrossRule`), her walked sidewalk, a beat's opening,
## and a route's ground off the streets kept free of bodies and of cost), the calm she has not used
## and the doors' clear ground, and on a day's walk the main road's carriageway kept free of any body
## that closes ground (`MainRoadOpenRule`), and so is the road of a street kept open for the fire's engine
## (`KeptRoadRule`); no standing body over the foot of one of the city's fixtures
## (`FixtureGroundRule`); no row whose leaves would lie on the road or round a tree (`GroundAheadRule`); nothing in a park against a bench or behind a tree (`ParkGroundRule`); no row put down on ground a seal or the region wall's bodies
## take (`SharedGroundRule`); on a day's walk, one sidewalk of every street of her routes kept
## open past the bodies drawn on it (`OneSidewalkOpenRule`), and of day 1's walk where the day leaves
## it open; the escape's on top, one notice at a
## time (`DaySpec.notices_one_at_a_time()`) and its walk kept open (`DaySpec.keeps_her_walk_open()`), its
## own stricter rule in place of the one sidewalk. A tutorial day's dawn tells them one more once its
## lessons stand: the ground no row drawn after them may be loud on (`keep_quiet()`, `QuietGroundRule`).
##
## `room()` answers what a placement weighs a candidate by: `-INF` where a rule refuses it, else the
## room round it among what the walk has placed (`room_around()`, `INF` where it
## clears every spacing). **It is `begin_room()`'s ask finished**: the ask stops after a rule, so a
## caller that can stop between two questions (a draw worked out ahead of its turn) is never held
## for more than one rule's answer, or one step of a rule that answers in steps (`RouteLineRule`'s,
## a piece). Model: no node.

var _map: CityMap
var _corridor: Corridor
var _rules: Array[StreetRule] = []
## The free ground round the junction boxes a route crosses, which the two route-line rules ask
## (`RouteLineGround`): told the list announced once, here.
var _ground: RouteLineGround
var _line_rule: RouteLineRule
var _way_rule: WayAcrossRule
var _ground_ahead: GroundAheadRule
## The box round each plan the room is weighed among (`room_around()`).
var _boxes: PlanBoxes
## How many times each rule has refused a candidate, by the rule's class name (`refusals()`).
var _refusals := {}

## The rules for a walk on `map` routed by `corridor` (null for a walk with no route tree, which
## asks none of the route rules): `leave_alone` the calm ground she
## has not used, `doors` where the region doors' bodies stand, `one_notice` the plan builder where
## the spec keeps one waiting guard's notice at a time (it says where each band stands), else null,
## and `walk` the walk's ground where the spec keeps the walk open, else null. The walk is asked last, since it is the expensive question;
## it belongs to the escape alone (`DaySpec.keeps_her_walk_open()`), which walks no tutorial route, so
## the quiet ground (`keep_quiet()`) and the walk's rule never meet.
## `boxes` is the day's one reading of the plans' boxes where a caller keeps one for the same plans
## (`WalkSiting.plan_boxes()`, which the director reads too), else this makes its own. `line_ground` is the
## free ground round the route boxes where a caller keeps one for the same map and corridor (the dawn's two
## judges share one, `DawnContext`), else this derives its own.
## `keeps_the_main_road_open` is the walk's own answer, `not
## DaySpec.seals_off_the_main_road()`: true for every ordinary day's walk, false for the escape's,
## which seals the main road itself. `fires` is the day's streets kept open for the fire's engine, null for a walk that
## keeps none.
func _init(map: CityMap, corridor: Corridor, leave_alone: Array[Rect2],
		doors: PackedVector2Array, one_notice: PlanBuilder, walk: WalkGround = null,
		keeps_the_main_road_open: bool = true, boxes: PlanBoxes = null,
		line_ground: RouteLineGround = null, fires: FireStreets = null) -> void:
	_boxes = boxes if boxes else PlanBoxes.new()
	_map = map
	_corridor = corridor
	_rules.append(UnusedCalmRule.new(leave_alone))
	_rules.append(DoorClearanceRule.new(doors))
	if keeps_the_main_road_open:
		_rules.append(MainRoadOpenRule.new(map))
	if fires and not fires.is_empty():
		_rules.append(KeptRoadRule.new(map, fires))
	_rules.append(FixtureGroundRule.new(map))
	_ground_ahead = GroundAheadRule.new(map)
	_rules.append(_ground_ahead)
	_rules.append(ParkGroundRule.new(map))
	_rules.append(SharedGroundRule.new())
	_ground = line_ground if line_ground else RouteLineGround.new(map, corridor)
	_line_rule = RouteLineRule.new(_ground)
	_way_rule = WayAcrossRule.new(_ground)
	_rules.append(_line_rule)
	_rules.append(_way_rule)
	_rules.append(RouteSidewalkRule.new(map, corridor))
	_rules.append(PacingOpeningRule.new(map, corridor))
	_rules.append(RouteGroundRule.new(map, corridor))
	if corridor and not walk:
		_rules.append(OneSidewalkOpenRule.new(map, corridor))
	if one_notice:
		_rules.append(OneNoticeRule.new(one_notice))
	if walk:
		_rules.append(WalkOpenRule.new(walk))

## **Turns `candidate`, just built and not judged yet, right about where what lies ahead of it would lie on somebody or on no
## ground of its own and has room the other way** (`GroundAheadRule`), so that the man with the leaf blower stands where he
## was put with his leaves on his other side. Leaves every other row, and one with room neither way, as it was built.
func turn_to_its_ground(candidate: EventPlan, around: Array[EventPlan]) -> void:
	if not candidate.row().look().has_ground_ahead() or _ground_ahead.has_room_ahead(candidate, around):
		return
	var way := candidate.faces()
	candidate.face(-way)
	if not _ground_ahead.has_room_ahead(candidate, around):
		candidate.face(way)

## **From here on no row may be loud on `ground`** (world rects, `QuietGroundRule`). Said by the
## dawn phase that has stood what the ground is kept for, so those rows were judged without it.
## Said at most once a day, between two asks and never during one. The rules only gain a refusal
## by it: what was refused before it stays refused, so a refusal remembered by the ground alone
## (`RuledLocationGround`) stays exact.
func keep_quiet(ground: Array[Rect2]) -> void:
	assert(not _keeps_quiet, "the quiet ground is told once a day")
	_keeps_quiet = true
	_rules.append(QuietGroundRule.new(ground))

## Whether `keep_quiet()` has been said.
var _keeps_quiet := false

## **Has every rule do now what its first ask would do later** (`StreetRule.prepare()`), at a moment
## the caller picks. Said as often as the caller likes: a rule keeps what it worked out.
func prepare() -> void:
	_ground.prepare()
	for rule in _rules:
		rule.prepare()

## **Has every rule read the plans of `plans` now** (`StreetRule.read_ahead()`), at a moment the
## caller picks: the readings a rule keeps by plan are made before the ask that would make them. Said
## as often as the caller likes, a plan read being read again only where it has changed.
func read_ahead(plans: Array[EventPlan]) -> void:
	_boxes.read_ahead(plans)
	_ground.read_ahead(plans)
	for rule in _rules:
		rule.read_ahead(plans)

## **Tells every rule the list the asks that follow are made among** (`around` of `room()`), which the
## caller keeps as it is, the places of the plans it holds included, until it announces another
## (`StreetRule.reads_among()`): a run of candidates judged among one list, the tiles of one
## location's offer, has each rule read the plans once instead of once a candidate.
func reads_among(around: Array[EventPlan]) -> void:
	_ground.reads_among(around)
	for rule in _rules:
		rule.reads_among(around)

## **Whether `around` is the list the rules were told last** (`reads_among()`): an ask that stops
## between two candidates and goes on after another ask announced its own list tells the rules its
## list again where this answers no. A rule handed a list it was not told reads it where it stands,
## so the answer to an ask is the same either way and only its cost differs.
func is_reading_among(around: Array[EventPlan]) -> bool:
	if not _ground.is_reading_among(around):
		return false
	for rule in _rules:
		if not rule.is_announced(around):
			return false
	return true

## **Whether `candidate` keeps both of her lines' questions among `around`**: her line survives each
## route junction box it reaches (`RouteLineRule`) and a way across the street stays at each
## (`WayAcrossRule`), asked of a plan that is no draw's candidate (a park spoiler, a scar,
## `DawnContext.keeps_the_routes()`). Nothing else is asked.
func keeps_her_lines(candidate: EventPlan, around: Array[EventPlan]) -> bool:
	var none: Array[EventPlan] = []
	var tile := _map.world_to_tile(candidate.placed_at())
	return _line_rule.allows(candidate, tile, none, around) \
			and _way_rule.allows(candidate, tile, none, around)

## **The candidate's room, or `-INF` where a rule refuses it**, having given it its role: `role`,
## or a wall's where a pacing beat walls its sidewalk. What makes a man walking a beat passable is
## where the beat runs, not what he emits: one whose beat reaches no junction and no side route
## cannot be left once she is on his sidewalk, so he is a wall and takes a wall's one rule with him,
## never on ground a route runs along (`_a_pacing_beat_walls_a_sidewalk()`). `placed`
## is what the walk has placed, `around` that with what stands for the day besides.
func room(candidate: EventPlan, role: GameEnums.BlockerRole, tile: Vector2i,
		placed: Array[EventPlan], around: Array[EventPlan]) -> float:
	var ask := begin_room(candidate, role, tile, placed, around)
	ask.finish()
	return ask.room()

## **The candidate's room as an ask to take the steps of** (`RoomAsk`), the candidate given its role
## as `room()` gives it (a pacing beat that walls a route's sidewalk a wall's, and answered refused
## at once where a route runs along it): one rule's answer a step, the first refusal ending it.
## `placed` and `around` are kept as they are until the ask is done.
func begin_room(candidate: EventPlan, role: GameEnums.BlockerRole, tile: Vector2i,
		placed: Array[EventPlan], around: Array[EventPlan]) -> RoomAsk:
	candidate.give_role(role)
	if _a_pacing_beat_walls_a_sidewalk(candidate, _map):
		candidate.give_role(GameEnums.BlockerRole.WALL)
		if _corridor and _corridor.carries_a_route(tile):
			return RoomAsk.answered(-INF, true)
	return RoomAsk.new(_rules, candidate, tile, placed, around, _weigh_the_room, _count_a_refusal)

## The room round `candidate` among `placed`, as `room_around()` weighs it, over the boxes this keeps.
func _weigh_the_room(candidate: EventPlan, placed: Array[EventPlan]) -> float:
	return room_around(candidate, placed, _boxes)

## A rule refused a candidate: counted by its class name (`refusals()`).
func _count_a_refusal(rule: StreetRule) -> void:
	var script: Script = rule.get_script()
	var name := String(script.get_global_name())
	_refusals[name] = int(_refusals.get(name, 0)) + 1

## **How many times each rule has refused a candidate**, by the rule's class name, counted since
## the rules were made: the first rule to refuse a candidate counts it, and a candidate asked again
## counts again (a row the ground alone refuses everywhere is not asked again,
## `RuledLocationGround.offer()`). A measurement of what each rule costs a day's draw, which no
## placement carries.
func refusals() -> Dictionary:
	return _refusals

## **Whether *this* pacing placement is a wall**: its field leaves no line along a sidewalk, and its
## beat reaches nowhere she can leave that sidewalk.
##
## The arithmetic of the first half is the plain clause above — a beat runs *along* a sidewalk and
## moves the row nowhere across it, so the width of the line past a yeller is the same at every
## phase of his loop and waiting does not widen a sidewalk. What the second half adds is the way out
## that is not a wider sidewalk: **somewhere his beat passes that she can leave by**, of which there
## are two kinds and the player named both. *"If they stay on the segment for the whole time with no
## side route then there is no way to avoid them."*
##
## - **A crossing.** A beat that reaches a junction box is one she can step off at the zebra there
##   while he is at the other end of it. **A junction box is where every crosswalk in the city is**,
##   so *his beat crosses a crosswalk* and *his beat reaches a junction* are one question —
##   `StreetLayout._street_tile` paints `CROSSING` only where both corridor offsets are inside a
##   street and exactly one of them is a carriageway offset, which is a junction box by definition.
##   It is also the crossing this whole milestone counts on: a mid-block crossing exists in play and
##   is not planned around.
## - **A side route**, which is the other half and asks nothing of the carriageway: ground off the
##   street opening off the sidewalk on its **own** side — an alley mouth, a park or square edge, a
##   courtyard or a precinct opening. She leaves by it without crossing anything.
##
## A beat with neither leaves her the choice of walking through him or turning round, and that
## placement is the wall.
static func _a_pacing_beat_walls_a_sidewalk(plan: EventPlan, map: CityMap) -> bool:
	if not plan.paces_a_beat() or not EventScheduler.leaves_no_line_along_a_sidewalk(plan.row()):
		return false
	return not _a_beat_reaches_a_way_out(plan, map)

## Whether a beat's own run passes a junction box or a side route. Two waypoints and a straight run
## between them (`PlanBuilder._along_street_path()`), so the tiles are a step along one axis; a row
## with no beat laid at all answers no, which is the conservative side of a rule that only ever refuses ground.
static func _a_beat_reaches_a_way_out(plan: EventPlan, map: CityMap) -> bool:
	if plan.walks().size() < 2:
		return false
	var from := map.world_to_tile(plan.walks()[0])
	var to := map.world_to_tile(plan.walks()[plan.walks().size() - 1])
	var step := Vector2i(signi(to.x - from.x), signi(to.y - from.y))
	# **Bounded by the run's own length rather than by reaching its end**: a run along one axis
	# reaches `to` in exactly this many steps, and one that did not lie along an axis would step
	# past `to` without ever landing on it.
	var at := from
	for _step in maxi(absi(to.x - from.x), absi(to.y - from.y)) + 1:
		if map.lattice().junction_at(at) != Vector2i(-1, -1) or _a_side_route_opens_off(map, at):
			return true
		at += step
	return false

## Whether ground off the street opens off this sidewalk tile, on the sidewalk's own side.
##
## **It is a question about tiles and costs a handful of them**, which is the whole reason it is
## stated this way: a flood fill per candidate would answer *does this lead anywhere* exactly and
## would run inside the placement loop, hundreds of times a day. The tile reading that is honest
## without it is **depth**: step across the sidewalk band to its frontage edge — `pavement_inward`
## is which way that is, and it answers zero inside a junction box, which the caller has already
## covered — and ask whether the first two tiles past the band are walkable ground that is not
## street. Two rather than one, because one tile of walkable ground against a frontage is a doorway
## notch rather than a way out, and everything that really leads somewhere — an alley, a park, a
## square, a courtyard — is a lot's worth of ground deep.
static func _a_side_route_opens_off(map: CityMap, tile: Vector2i) -> bool:
	var inward := map.pavement_inward(tile)
	if inward == Vector2i.ZERO:
		return false
	var at := tile
	for _across in map.lattice().sidewalk():
		at += inward
		if map.tile_at(at) != GameEnums.TileType.SIDEWALK:
			break
	return RouteGroundRule.is_ground_off_the_street(map, at) \
			and RouteGroundRule.is_ground_off_the_street(map, at + inward)

## How much room a candidate has. `INF` means it satisfies every rule and can be taken at once;
## `-INF` means it is illegal at any price; anything between is how far it got towards
## `EventScheduler.EVENT_SPACING_SAME`, which is the only rule that bends.
##
## "Room" is measured against the whole of an event rather than the tile it starts on: a
## drawn man shouting paces a block's length of his street, and a start point with room around it can
## still walk the length of somebody else's field.
##
## **Two of the rules are absolute and one is a preference**, and the split is what each one is
## protecting:
##
## - `EventScheduler.EVENT_SPACING_ANY` — nothing is ever drawn inside anything else. Two tiles, thousands of
##   candidates, so refusing costs a re-roll and nothing else. Asked here among the placed rows; what
##   stands besides them, the seals and the region wall's bodies, is `SharedGroundRule`'s to ask of.
##   A parked vehicle is longer than that either way, so beside one the ground of the two bodies is asked as well
##   (`EventPlan.shares_ground_with()`).
## - **Nothing else happens inside a lethal event's field.** `Tuning.validate_event()` states the
##   telegraph contract *per event* and the player experiences the sum, so at one event per block
##   "walk out of this radius" can quietly mean "walk into the next one". For a row that only costs
##   points that is what the density is *for*; for one that ends the day it is a death arriving out
##   of a field she was already reading. A lethal event that cannot find room is not placed.
## - `EventScheduler.EVENT_SPACING_SAME` — a second dog walker a few pixels from the first reads as a
##   duplicated sprite rather than a second incident. This one bends, because on a full map the
##   honest answer is the roomiest spot left rather than no event.
##
## **Where `boxes` is handed, only the plans a box round the candidate could reach are asked its
## gap** (`PlanBoxes.near()`): a gap enters the answer only below the largest distance any line of
## it reads, `EVENT_SPACING_ANY`, `EVENT_SPACING_SAME`, the candidate's own field reach and the
## plan's, so a plan whose box is that far from the candidate's cannot refuse it nor lower its
## room, and is not asked: **the answer is the one asking every plan gives** (the answer without
## `boxes`). A candidate with no place has no box and is asked of every plan.
static func room_around(candidate: EventPlan, already: Array[EventPlan],
		boxes: PlanBoxes = null) -> float:
	var among := already
	if boxes and candidate.is_placed():
		var asked := maxf(EventScheduler.EVENT_SPACING_ANY, EventScheduler.EVENT_SPACING_SAME)
		if candidate.keeps_its_field_clear():
			asked = maxf(asked, candidate.field_reach())
		among = boxes.near(candidate.bounds(), asked, already)
	var room_same := INF
	for plan in among:
		if not plan.is_placed():
			continue
		var gap := candidate.gap_to(plan)
		if gap < EventScheduler.EVENT_SPACING_ANY or candidate.shares_ground_with(plan):
			return -INF
		if plan.keeps_its_field_clear() and gap < plan.field_reach():
			return -INF
		if plan.is_the_same_row_as(candidate):
			room_same = minf(room_same, gap)
		if candidate.keeps_its_field_clear() and gap < candidate.field_reach():
			return -INF
	return INF if room_same >= EventScheduler.EVENT_SPACING_SAME else room_same
