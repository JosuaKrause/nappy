extends RefCounted
## `DawnTutorial`, a walk's lessons stood on the tutorial route at dawn: day 1 and day 2 planned whole as the
## game plans them (`GameDawn`, the tree grown with the route, the seals standing), on generated
## cities, and each lesson's row read off where it stands against the route's own answers
## (`TutorialRoute`). **It builds real cities, and says why**: the guarantee is the dawn's as a
## whole, the lessons judged by every rule of the day among the seals, then every unit drawn round
## them, which only the real planning reaches. **The telling of the quiet ground is checked on stand-ins**
## (a route, the rules and a context that record what they are asked and told, on a hand street map):
## that it is told is a fact about the phase alone, and what the rule then refuses is
## `tests/test_quiet_ground_rule.gd`'s and `tests/test_street_invalidation.gd`'s.

## The city suites' seeds of the 5150 family and 4431, planned whole; a lesson whose slot has no
## tile the day's rules allow on a seed stands nowhere there (the record grassy-beaver-golden-puffin
## counts how often, `tests/probes/grassy_beaver_lessons.gd`).
static func _seeds() -> Array[int]:
	var found: Array[int] = [4431]
	for i in 12:
		found.append(5150 + i * 13)
	return found

## The seeds the table of the phase's own is stood on.
const _OWN_TABLE_SEEDS: Array[int] = [4431, 5150, 5163]

## How many of the seeds are planned a second time, for the replay.
const REPLAYED := 2

## The route's answers the phase reads, with the quiet ground and the one slot the case sets.
class _Route extends TutorialRoute:
	var slots: Array[TutorialLessons.Slot] = []
	var streets: Array[StreetNetwork.Segment] = []
	var quiet: Array[Rect2i] = []

	func _init() -> void:
		super(null, null, [] as Array[StreetNetwork.Segment], [] as Array[Vector2i],
				Vector2i(-1, -1), Rect2i())

	## Overrides TutorialRoute.lesson_slots.
	func lesson_slots() -> Array[TutorialLessons.Slot]:
		return slots

	## Overrides TutorialRoute.lesson_streets.
	func lesson_streets() -> Array[StreetNetwork.Segment]:
		return streets

	## Overrides TutorialRoute.far_sidewalk.
	func far_sidewalk(street: StreetNetwork.Segment) -> Rect2i:
		var rect := street.tile_rect()
		return Rect2i(rect.position, Vector2i(rect.size.x, Lattices.game().sidewalk()))

	## Overrides TutorialRoute.units_past_the_first_block.
	func units_past_the_first_block() -> Array[Rect2i]:
		return [] as Array[Rect2i]

	## Overrides TutorialRoute.left_open_units.
	func left_open_units() -> Array[Rect2i]:
		return [] as Array[Rect2i]

	## Overrides TutorialRoute.quiet_ground.
	func quiet_ground() -> Array[Rect2i]:
		return quiet

## The day's rules, noting every ask made of them and every telling, in the order they came, and
## answering no lesson a room (so none stands).
class _Rules extends StreetInvalidation:
	var told: Array[Array] = []
	var asks := 0
	var asked_before_the_telling := 0

	func _init() -> void:
		super(null, null, [] as Array[Rect2], PackedVector2Array(), null)

	## Overrides StreetInvalidation.begin_room.
	func begin_room(_candidate: EventPlan, _role: GameEnums.BlockerRole, _tile: Vector2i,
			_placed: Array[EventPlan], _around: Array[EventPlan]) -> RoomAsk:
		asks += 1
		if told.is_empty():
			asked_before_the_telling += 1
		return RoomAsk.answered(-INF, false)

	## Overrides StreetInvalidation.keep_quiet.
	func keep_quiet(ground: Array[Rect2]) -> void:
		told.append(ground.duplicate())

## The dawn's context, handing the recording rules to every judge and the locations of the one
## street the case lays.
class _Told extends DawnContext:
	var recording := _Rules.new()
	var along: DayLocations = null

	## Overrides DawnContext.locations.
	func locations() -> DayLocations:
		return along

	## Overrides DawnContext.rules.
	func rules() -> StreetInvalidation:
		return recording

func run(t: TestRunner) -> void:
	_test_the_quiet_ground_is_told_once_the_lessons_are_judged(t)
	var stood_on := {}
	var seeds := _seeds()
	for i in seeds.size():
		_test_day_one_stands_the_lessons_and_nothing_else_on_the_route(t, seeds[i], i < REPLAYED,
				stood_on)
	for row_id: String in [TutorialLessons.SHUTS_HER_FIRST_SIDEWALK, TutorialLessons.SHUTS_HER_SIDEWALK,
			TutorialLessons.PACES_HER_SIDEWALK]:
		t.check(int(stood_on.get(row_id, 0)) > 0,
				"%s stands on its slot on some seed (%d of %d)"
				% [row_id, int(stood_on.get(row_id, 0)), seeds.size()])
	_test_a_table_of_its_own_is_stood_and_a_refused_slot_is_noted(t)
	_test_day_two_stands_the_lessons_and_nothing_else_on_the_route(t)

## **The phase stands the table the route is handed, not day 1's**: a route laid with a table of its own
## (the first lesson's van on the far sidewalk of street 1, the yeller on the line's sidewalk of street 2 from its
## arrival box, and the fourth lesson's on a street the route does not have) has the van and the yeller stand
## on those bands, the other van not stand and the dawn note that its slot has no tile, and no row of day 1's
## table stand where this one names none.
func _test_a_table_of_its_own_is_stood_and_a_refused_slot_is_noted(t: TestRunner) -> void:
	var slots: Array[TutorialLessons.Slot] = [
		TutorialLessons.Slot.new(TutorialLessons.SHUTS_HER_FIRST_SIDEWALK, 1,
				TutorialLessons.Sidewalk.FAR, TutorialLessons.From.MIDDLE),
		TutorialLessons.Slot.new(TutorialLessons.PACES_HER_SIDEWALK, 2,
				TutorialLessons.Sidewalk.LINE, TutorialLessons.From.ARRIVAL_BOX),
		TutorialLessons.Slot.new(TutorialLessons.SHUTS_HER_SIDEWALK, 9,
				TutorialLessons.Sidewalk.LINE, TutorialLessons.From.MIDDLE),
	]
	var layout := TutorialLessons.Layout.new({}, slots)
	var stood_on := {}
	for seed_value in _OWN_TABLE_SEEDS:
		var notes: Array[String] = []
		var trace := RunTrace.new(func(kind: String, text: String) -> void:
			notes.append("%s: %s" % [kind, text]))
		var planned := _planned_day_one(seed_value, layout, trace)
		var wanted := _wanted(planned[1] as TutorialRoute)
		var stood: Dictionary = planned[0]
		t.check(wanted.size() == 2, "seed %d: two of the table's three slots are on the route" % seed_value)
		for row: Array in wanted:
			var row_id: String = row[0]
			if not stood.has(row_id):
				continue
			stood_on[row_id] = int(stood_on.get(row_id, 0)) + 1
			var at: Vector2i = stood[row_id]
			var band: Rect2i = row[1]
			var anchor: Vector2 = row[2]
			t.check(band.has_point(at) and (Vector2(at) - anchor).length() <= float(row[3]),
					"seed %d: %s stands on its own table's sidewalk, near where its slot starts (%s)"
					% [seed_value, row_id, at])
		for row_id: String in stood:
			t.check(row_id != TutorialLessons.SHUTS_HER_SIDEWALK,
					"seed %d: the van whose slot is on no street of the route does not stand" % seed_value)
		var refused := false
		for note in notes:
			refused = refused or ("%s has no tile of its slot" % TutorialLessons.SHUTS_HER_SIDEWALK in note)
		t.check(refused, "seed %d: the dawn notes the slot with no tile (%s)" % [seed_value, notes])
	for row_id: String in [TutorialLessons.SHUTS_HER_FIRST_SIDEWALK, TutorialLessons.PACES_HER_SIDEWALK]:
		t.check(int(stood_on.get(row_id, 0)) > 0, "%s stands on its own table's slot on some seed (%s)"
				% [row_id, stood_on])

static func _box_centre(junction: Vector2i) -> Vector2:
	return Lattices.game().box_middle(junction)

## Where each lesson's row is to stand on `route`: `[row id, its band, its anchor, how far from the
## anchor it may be]`, read off the route's slots. A slot that starts at the middle of its sidewalk
## is offered from its middle out, so within the middle half; one that starts at a junction box is
## offered from that box, so within the half of the sidewalk by it. The box's centre lies off the
## band's end, and the band's centre off its edge, so each reach adds that much.
static func _wanted(route: TutorialRoute) -> Array[Array]:
	var wanted: Array[Array] = []
	var streets := route.lesson_streets()
	for slot in route.lesson_slots():
		if slot.street() >= streets.size():
			continue
		var street := streets[slot.street()]
		var band := route.line_sidewalk(street) if slot.sidewalk() == TutorialLessons.Sidewalk.LINE \
				else route.far_sidewalk(street)
		if slot.from() == TutorialLessons.From.MIDDLE:
			wanted.append([slot.row_id(), band, Vector2(band.get_center()),
					_length(band) * 0.25 + mini(band.size.x, band.size.y)])
		else:
			wanted.append([slot.row_id(), band, _box_centre(route.arrives_at(street)),
					_length(band) * 0.5 + (Lattices.up().width() + Lattices.across().width()) * 0.5])
	return wanted

## The length of `band`, a sidewalk, along its street, in tiles.
static func _length(band: Rect2i) -> float:
	return float(maxi(band.size.x, band.size.y))

## **Day 2 planned whole, after she settled in the first park, stands each row of its route's table that
## stands at all on its slot, and nothing else on the route's units past the first block or on the two
## streets the route leaves open**, a second planning stands them on the same tiles, and each row of the
## table stands on some seed. The table is read off the route, never restated here.
func _test_day_two_stands_the_lessons_and_nothing_else_on_the_route(t: TestRunner) -> void:
	var stood_on := {}
	var wanted_rows := {}
	var seeds := _seeds()
	for i in seeds.size():
		var planned := _planned_day(seeds[i], 2)
		var wanted := _wanted(planned[1] as TutorialRoute)
		var stood: Dictionary = planned[0]
		t.check(wanted.size() == (planned[1] as TutorialRoute).lesson_slots().size() and wanted.size() > 0,
				"seed %d: day 2's route lays every row of its table on a street" % seeds[i])
		t.check((planned[2] as Array).is_empty(),
				"seed %d: nothing stands on either street day 2's route leaves open (%s)"
				% [seeds[i], planned[2]])
		var lessons := {}
		for row: Array in wanted:
			var row_id: String = row[0]
			lessons[row_id] = true
			wanted_rows[row_id] = true
			if not stood.has(row_id):
				continue
			stood_on[row_id] = int(stood_on.get(row_id, 0)) + 1
			var at: Vector2i = stood[row_id]
			t.check((row[1] as Rect2i).has_point(at) and (Vector2(at) - (row[2] as Vector2)).length()
					<= float(row[3]), "seed %d: day 2's %s stands on its slot's sidewalk, near where it starts (%s)"
					% [seeds[i], row_id, at])
		for row_id: String in stood:
			t.check(lessons.has(row_id), "seed %d: nothing but day 2's table stands on the route's units (%s)"
					% [seeds[i], row_id])
		if i < REPLAYED:
			t.check(stood == _planned_day(seeds[i], 2)[0],
					"seed %d: a retried day 2 stands the same rows" % seeds[i])
	for row_id: String in wanted_rows:
		t.check(int(stood_on.get(row_id, 0)) > 0,
				"%s stands on its day-2 slot on some seed (%d of %d)"
				% [row_id, int(stood_on.get(row_id, 0)), seeds.size()])

## **Day 1 planned whole stands each lesson's row that stands at all on its slot, and nothing else on
## the route's units past the first block**, and, `replayed`, a second planning of the same day
## stands them on the same tiles. Counts each row that stood into `stood_on`.
func _test_day_one_stands_the_lessons_and_nothing_else_on_the_route(t: TestRunner,
		seed_value: int, replayed: bool, stood_on: Dictionary) -> void:
	var first := _planned_day_one(seed_value)
	var wanted := _wanted(first[1] as TutorialRoute)
	var stood: Dictionary = first[0]
	t.check(wanted.size() == 3, "seed %d: the route lays all three rows' lessons" % seed_value)
	t.check((first[2] as Array).is_empty(),
			"seed %d: nothing at all stands on the street along the park or its far box (%s)"
			% [seed_value, first[2]])
	var lessons := {}
	for row: Array in wanted:
		var row_id: String = row[0]
		var band: Rect2i = row[1]
		var anchor: Vector2 = row[2]
		var reach: float = row[3]
		lessons[row_id] = true
		if not stood.has(row_id):
			continue
		stood_on[row_id] = int(stood_on.get(row_id, 0)) + 1
		var at: Vector2i = stood[row_id]
		t.check(band.has_point(at),
				"seed %d: %s stands on its sidewalk (%s)" % [seed_value, row_id, at])
		t.check((Vector2(at) - anchor).length() <= reach,
				"seed %d: %s stands within %.0f tiles of where its slot starts (%s)"
				% [seed_value, row_id, reach, at])
	for row_id: String in stood:
		t.check(lessons.has(row_id),
				"seed %d: nothing but the lessons stands on the route's units (%s)"
				% [seed_value, row_id])
	if replayed:
		t.check(stood == _planned_day_one(seed_value)[0],
				"seed %d: a retried day 1 stands the same lessons" % seed_value)

## Day 1 of `seed_value` planned as the game plans it (`_planned_day()`).
static func _planned_day_one(seed_value: int, layout: TutorialLessons.Layout = null,
		trace: RunTrace = null) -> Array:
	return _planned_day(seed_value, 1, layout, trace)

## Day `day` (1 or 2) of `seed_value` planned as the game plans it, every unit drawn, the route laid with
## `layout` where one is given (the walk's own otherwise), the first park settled in on day 2, and the
## dawn's notes handed to `trace`: `[row id -> the tile it stands on, for each plan on the route's units
## past the first block; the route; the ids of the plans on the streets the route leaves open and their
## far boxes]`.
static func _planned_day(seed_value: int, day: int, layout: TutorialLessons.Layout = null,
		trace: RunTrace = null) -> Array:
	var map := CityGenerator.generate(seed_value, Lattices.game())
	var walk := DaySpec.for_day(day).tutorial_walk()
	var route := TutorialWalks.on(map).route_for(walk)
	if day > 1:
		var settled: Array[Vector2i] = [TutorialWalks.on(map).route_for(DaySpec.TutorialWalk.FIRST).park_block()]
		map.set_spent_calm(settled)
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	map.repaint(state)
	if layout != null:
		route = TutorialRoute.on(map, map.tutorial_ground().walks()[day - 1], layout)
	var spec := DaySpec.for_day(day)
	map.clear_day_holds()
	for segment in map.street_network().around_blocks(
			Rect2i(map.home_block_coordinate(), Vector2i.ONE)):
		map.hold_segment(segment.key(), HeldStreets.Why.HOME)
	var tree := RouteTree.for_day(map, day, route)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var seals := SealPlanner.plan_day(Shipped.rows(), map, spec, tree, rng, {},
			map.held_streets(), route)
	var game_dawn := GameDawn.of(spec, rng, map).on(tree).standing(seals).tutorial(route)
	if trace != null:
		game_dawn = game_dawn.traced(trace)
	var dawn := game_dawn.planned()
	var units := {}
	for unit in route.units_past_the_first_block():
		units[unit] = true
	var beside_the_park := {}
	for unit in route.left_open_units():
		beside_the_park[unit] = true
	var stood := {}
	var on_the_park_street: Array[String] = []
	for plan in dawn.events().placements():
		if not plan.is_placed():
			continue
		var tile := map.world_to_tile(plan.placed_at())
		var location := dawn.locations().holding(tile, map.tile_at(tile))
		if location and units.has(location.part_of()):
			stood[plan.row_id()] = tile
		if location and beside_the_park.has(location.part_of()):
			on_the_park_street.append(plan.row_id())
	return [stood, route, on_the_park_street]

## **The phase tells the rules the route's quiet ground, once, after its lessons are judged**: told the
## route's tile rects in the world (`CityMap.tile_rect_to_world()`), in order, with one slot offered
## to the rules before the telling; told nothing where the route answers no quiet ground.
func _test_the_quiet_ground_is_told_once_the_lessons_are_judged(t: TestRunner) -> void:
	var map := StreetMap.full()
	var first := Vector2i(2, 2)
	var street := StreetNetwork.Segment.new(Lattices.game(), first, true)
	var quiet: Array[Rect2i] = [street.tile_rect(), Lattices.game().box_rect(first),
			Lattices.game().box_rect(first + Vector2i.RIGHT)]
	for answers_quiet_ground: bool in [true, false]:
		var route := _Route.new()
		route.streets = [street]
		route.slots = [TutorialLessons.Slot.new(TutorialLessons.SHUTS_HER_FIRST_SIDEWALK, 0,
				TutorialLessons.Sidewalk.FAR, TutorialLessons.From.MIDDLE)]
		if answers_quiet_ground:
			route.quiet = quiet
		var context := _Told.new(Shipped.rows(), DaySpec.for_day(1), 4711, map, RouteSource.new(),
				CalmAreas.of(map, [] as Array[Vector2i]), GamePlanBuilder.over(map),
				EventScheduler.row_ground)
		var laid: Array[StreetNetwork.Segment] = [street]
		context.along = DayLocations.along(map, laid)
		context.use_the_run([], [], 0)
		context.use_the_tutorial_route(route)
		DawnTutorial.new().run(context)
		var label := "with quiet ground" if answers_quiet_ground else "with none"
		if not answers_quiet_ground:
			t.check(context.recording.told.is_empty(), "%s, the rules are told nothing" % label)
			continue
		var wanted: Array[Rect2] = []
		for rect in quiet:
			wanted.append(map.tile_rect_to_world(rect))
		t.check(context.recording.told.size() == 1, "%s, the rules are told once (%d)"
				% [label, context.recording.told.size()])
		var told_once: Array[Array] = [wanted]
		t.check(context.recording.told == told_once,
				"told the route's rects in the world, in order (got %s)" % [context.recording.told])
		t.check(context.recording.asks > 0,
				"the guard that the lesson was offered to the rules at all (%d asks)"
				% context.recording.asks)
		t.check(context.recording.asked_before_the_telling == context.recording.asks,
				"and every ask came before the telling (%d of %d)"
				% [context.recording.asked_before_the_telling, context.recording.asks])
