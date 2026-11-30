extends RefCounted
## `MarbleDraw`, one unit's draw: a marble drawn before it has a place, then laid out in the unit
## with the unit's other rows (inbox #1466 in silky-lemur). A row lands on the location that takes it, not the
## first of the unit; no location has first pick; a larger row drawn later is laid out first and
## the smaller ones move; a row the layout cannot hold beside the drawn ones is refused as it comes
## up, so across from a row the rest refuse a real bag's draw is mostly empty (the player's
## restaurant example), and one whose share does not fit the room left is refused without the
## ground being asked;
## one of a row in a unit; a row's weight the largest the locations it may stand on weigh it,
## on a street built as the game builds one; a row handed to her walk recorded with no position and
## the next row judged without it; a row that travels a sidewalk taking one location of it, as any
## other sidewalk row; every open location ends recorded as drawn, one not open left alone; and the
## plans handed in are left as handed; and where the walk stands one event a unit, the unit draws one
## marble and stops.
##
## Run with stand-ins for what it is handed: the day's locations (`_Locations`, which records each
## draw), the ground (`_Ground`, whose refusals, refusals among a named row and weights a check
## sets, and which records each ask) and the bag (`_Bag`, which answers a scripted run of marbles
## and records what each `accepts` said and what each marble weighed; the restaurant example draws
## from a real `ViewBag`, plain state, since what it holds is how a bag's empty marbles and its
## refusals add up); the units and their
## locations are state, built by hand, and the rows come from the catalogue. `UnitRoom` is real:
## `MarbleDraw` makes its own from the unit as part of the draw (`UnitRoom.of()`), with nothing to
## hand a stand-in to, and it is pure arithmetic on the unit's open locations, checked in its own
## suite (`tests/test_unit_room.gd`).

func run(t: TestRunner) -> void:
	_test_a_row_lands_on_the_location_that_offers_it(t)
	_test_no_location_has_first_pick(t)
	_test_a_larger_row_drawn_later_is_laid_out_first(t)
	_test_a_row_the_layout_cannot_hold_is_refused_as_it_comes_up(t)
	_test_across_from_a_drawn_row_the_draw_is_mostly_empty(t)
	_test_a_share_the_room_does_not_fit_is_refused_unasked(t)
	_test_one_of_a_row_in_a_unit(t)
	_test_a_rows_weight_is_the_largest_of_its_locations(t)
	_test_a_row_handed_to_her_walk_is_recorded_unplaced(t)
	_test_a_row_handed_to_the_director_is_recorded_unplaced(t)
	_test_a_row_that_travels_a_sidewalk_takes_one_location(t)
	_test_every_open_location_ends_drawn(t)
	_test_a_location_that_held_a_beat_while_its_unit_filled_in_reads_drawn_once_given_back(t)
	_test_the_plans_handed_in_are_left_as_handed(t)
	_test_one_marble_a_unit_stands_a_row_alone(t)
	_test_one_marble_a_unit_an_empty_marble_leaves_it_empty(t)
	_test_one_marble_a_unit_a_refused_row_gives_way_to_the_next(t)
	_test_two_marbles_a_unit_stand_two_rows(t)
	_test_a_draw_made_a_piece_at_a_time_draws_what_a_draw_draws(t)
	_test_every_row_is_prepared_ahead_of_any_ask(t)
	_test_a_tick_does_a_count_of_pieces_and_never_a_time(t)
	_test_the_bags_steps_a_test_takes_are_the_ones_a_draw_makes(t)

const ON := PlacementView.View.ON_THE_ROUTE

class _Locations extends DayLocations:
	## Location -> the plan recorded there, null for the empty event.
	var recorded := {}

	## Overrides DayLocations.record.
	func record(location: Location, plan: EventPlan) -> void:
		recorded[location] = plan
		location.record(plan)

class _Ground extends LocationGround:
	## `[row id, location]` pairs refused.
	var refused: Array = []
	## Row id -> the id of a row which, standing among the plans judged, refuses it everywhere.
	var refused_among := {}
	## Row id -> {location -> its weight}; one where not set.
	var weights := {}
	## `[row id, location, the plans judged among]` per ask, in the order asked.
	var asked: Array = []
	## The ids of the rows the draw had worked out ahead of any ask, in the order prepared.
	var prepared: Array[String] = []

	## Overrides LocationGround.prepare.
	func prepare(def: EventDef) -> void:
		prepared.append(def.id())

	## Overrides LocationGround.offer.
	func offer(def: EventDef, location: Location, among: Array[EventPlan]) -> EventPlan:
		asked.append([def.id(), location, among.duplicate()])
		if refused.has([def.id(), location]):
			return null
		var by: String = refused_among.get(def.id(), "")
		for plan in among:
			if plan.is_placed() and plan.row_id() == by:
				return null
		return EventPlan.new(def, location.centre())

	## Overrides LocationGround.scale.
	func scale(def: EventDef, location: Location) -> float:
		var of_row: Dictionary = weights.get(def.id(), {})
		return float(of_row.get(location, 1.0))

	## The asks for `id`.
	func asks_for(id: String) -> Array:
		var found: Array = []
		for ask: Array in asked:
			if ask[0] == id:
				found.append(ask)
		return found

class _Bag extends ViewBag:
	## The marbles still to come up, in order.
	var _marbles: Array[String] = []
	## `[marble, what accepts said]` per marble come up.
	var said: Array = []
	## Marble -> the weight `scale` gave it.
	var weighed := {}

	func _init(marbles: Array[String]) -> void:
		super({ViewBag.EMPTY: 1}, 0)
		_marbles = marbles.duplicate()

	## Overrides ViewBag.begin_draw.
	func begin_draw() -> void:
		pass

	## Overrides ViewBag.next_to_ask.
	##
	## The next marble of the script, weighed as the real bag weighs one, null when the script has
	## none left.
	func next_to_ask(scale: Callable) -> Variant:
		if _marbles.is_empty():
			return null
		var marble: String = _marbles.pop_front()
		if marble != ViewBag.EMPTY:
			weighed[marble] = float(scale.call(marble))
		return marble

	## Overrides ViewBag.take.
	func take(marble: String) -> void:
		said.append([marble, true])

	## Overrides ViewBag.refuse.
	func refuse(marble: String) -> void:
		said.append([marble, false])

## A street laid out as `StreetLocations` lays one: three sections along it (3, 2 and 3 tiles),
## then each section's two sidewalk locations, the near side's first (so `locations()[3 + 2 * s]`
## is section `s`'s near sidewalk and the one after it its far one), on the day `day_seed`.
static func _street(day_seed := 7) -> PlacementUnit:
	var segment := StreetNetwork.Segment.new(Vector2i(1, 1), true)
	var rect := segment.tile_rect()
	var starts: Array[int] = [0, 3, 5]
	var lengths: Array[int] = [3, 2, 3]
	var locations: Array[Location] = []
	for section in 3:
		var tiles := Rect2i(rect.position + Vector2i(starts[section], 0),
				Vector2i(lengths[section], rect.size.y))
		locations.append(_at(segment, section, tiles, Location.Kind.SECTION))
	for section in 3:
		for band in Corridor.sidewalk_bands(Rect2i(rect.position + Vector2i(starts[section], 0),
				Vector2i(lengths[section], rect.size.y)), true):
			locations.append(_at(segment, section, band, Location.Kind.SIDEWALK))
	return PlacementUnit.new(PlacementGround.Kind.STREET, rect, Rect2(), locations, day_seed)

static func _at(segment: StreetNetwork.Segment, section: int, tiles: Rect2i,
		kind: Location.Kind) -> Location:
	return Location.new(segment, section, tiles, Vector2(tiles.get_center()) * Tuning.TILE_SIZE, ON,
			true, kind)

## An open lot of `cells` cells.
static func _lot(cells: int) -> PlacementUnit:
	var whole := Rect2i(Vector2i(40, 40), Vector2i(4 * cells, 4))
	var locations: Array[Location] = []
	for x in cells:
		var tiles := Rect2i(whole.position + Vector2i(4 * x, 0), Vector2i(4, 4))
		locations.append(Location.new(null, 0, tiles, Vector2(tiles.get_center()) * Tuning.TILE_SIZE,
				ON, true, Location.Kind.OPEN, whole))
	return PlacementUnit.new(PlacementGround.Kind.OPEN, whole, Rect2(), locations, 7)

## The rows the marbles `ids` name.
static func _rows(ids: Array[String]) -> Dictionary:
	var rows := {}
	for id in ids:
		rows[id] = Shipped.rows().by_id(id)
	return rows

## `unit` drawn from `bag` among `among`, its rows the marbles' and the catalogue's.
static func _drawn(unit: PlacementUnit, bag: _Bag, ground: _Ground, locations: _Locations,
		among: Array[EventPlan] = [], marbles_a_unit := 0) -> Array[EventPlan]:
	var ids: Array[String] = ["cafe_tables", "busker", "roadblock", "chatting_mother",
			"poster_crew", "market_stall", "leaf_blower", "homeless_yeller"]
	return MarbleDraw.new(locations, _rows(ids), ground, marbles_a_unit).draw(unit, bag, among)

## Where `id` was recorded, or null.
static func _where(locations: _Locations, id: String) -> Location:
	for location: Location in locations.recorded:
		var plan: EventPlan = locations.recorded[location]
		if plan and plan.row_id() == id:
			return location
	return null

## The ground refusing a cafe at every sidewalk location but section 2's far one: the cafe stands
## there, not on the first location of the unit nor the first of the order it draws in.
func _test_a_row_lands_on_the_location_that_offers_it(t: TestRunner) -> void:
	var every_time := true
	for seed_value in 12:
		var street := _street(seed_value)
		var target := street.locations()[8]
		var ground := _Ground.new()
		for location in street.locations():
			if location != target:
				ground.refused.append(["cafe_tables", location])
		var locations := _Locations.new()
		_drawn(street, _Bag.new(["cafe_tables"] as Array[String]), ground, locations)
		every_time = every_time and _where(locations, "cafe_tables") == target
	t.check(every_time, "a cafe one sidewalk location alone offers stands there, on every seed")

## Over 60 days, a street drawing one cafe that every sidewalk location offers and weighs alike
## puts it on each of its six sidewalk locations, none more than half the time: the order a tie is
## broken in is the unit's own stream's.
func _test_no_location_has_first_pick(t: TestRunner) -> void:
	var counts := {}
	for seed_value in 60:
		var street := _street(1000 + seed_value)
		var locations := _Locations.new()
		_drawn(street, _Bag.new(["cafe_tables"] as Array[String]), _Ground.new(), locations)
		var at := _where(locations, "cafe_tables")
		var index := street.locations().find(at)
		counts[index] = int(counts.get(index, 0)) + 1
	var most := 0
	for index: int in counts:
		most = maxi(most, int(counts[index]))
	t.check(counts.size() == 6 and not counts.has(0) and not counts.has(1) and not counts.has(2)
			and most <= 30, "the first row of 60 days stands on each of the six sidewalk locations, "
			+ "none more than half the time (%s)" % [counts])

## The three rows of the larger-row case drawn from `seed_value`'s street: its unit, its ground, the
## locations that record the draw and the bag, a fresh set each time.
static func _laid_out_case(seed_value: int) -> Array:
	var street := _street(seed_value)
	var ground := _Ground.new()
	ground.weights = {"cafe_tables": {street.locations()[5]: 5.0}}
	ground.refused = [["roadblock", street.locations()[0]], ["roadblock", street.locations()[2]]]
	return [street, ground, _Locations.new(),
			_Bag.new(["cafe_tables", "busker", "roadblock"] as Array[String])]

## **A draw made one piece at a time places what a draw places**, and records nothing before it is
## done: the same rows on the same locations, over several streets, each draw taking many steps
## where the judge is asked of several locations (a piece is one judge's offer here, since the
## stand-in judge has no pieces of its own).
func _test_a_draw_made_a_piece_at_a_time_draws_what_a_draw_draws(t: TestRunner) -> void:
	var same := true
	var steps_taken := 0
	var recorded_early := false
	for seed_value in 8:
		var whole := _laid_out_case(seed_value)
		var whole_locations: _Locations = whole[2]
		var all := _drawn(whole[0], whole[3], whole[1], whole_locations)
		var piecewise := _laid_out_case(seed_value)
		var piecewise_locations: _Locations = piecewise[2]
		var ids: Array[String] = ["cafe_tables", "busker", "roadblock", "chatting_mother",
				"poster_crew", "market_stall", "leaf_blower", "homeless_yeller"]
		var unit: PlacementUnit = piecewise[0]
		var job := MarbleDraw.new(piecewise_locations, _rows(ids), piecewise[1]).begin(unit,
				piecewise[3], [] as Array[EventPlan])
		var steps := 0
		while not job.step(0):
			steps += 1
			recorded_early = recorded_early or not piecewise_locations.recorded.is_empty()
		steps_taken += steps
		var one: Array[String] = []
		var other: Array[String] = []
		for plan in all:
			one.append(plan.row_id())
		for plan in job.placed():
			other.append(plan.row_id())
		same = same and one == other
		for index in unit.locations().size():
			var here: EventPlan = whole_locations.recorded.get(
					(whole[0] as PlacementUnit).locations()[index])
			var there: EventPlan = piecewise_locations.recorded.get(unit.locations()[index])
			same = same and (here == null) == (there == null) \
					and (here == null or here.row_id() == there.row_id())
	t.check(same, "a draw made a piece at a time places the rows a draw places, on the same locations")
	t.check(steps_taken > 8 and not recorded_early,
			"over several steps, recording nothing before it is done (%d steps)" % steps_taken)

## **A tick does a count of candidate tiles** (`DrawJob.step()`): the same draw stepped one tile a call
## and five tiles a call is done in about a fifth of the calls, whatever the machine, and places the
## same rows. At least one tile a call, whatever count is asked.
func _test_a_tick_does_a_count_of_pieces_and_never_a_time(t: TestRunner) -> void:
	var ids: Array[String] = ["cafe_tables", "busker", "roadblock", "chatting_mother",
			"poster_crew", "market_stall", "leaf_blower", "homeless_yeller"]
	var holds := true
	var sizes: Array[int] = []
	for seed_value in 6:
		var calls: Array[int] = []
		var rows: Array[Array] = []
		for pieces: int in [0, 1, 5]:
			var one := _laid_out_case(seed_value)
			var job := MarbleDraw.new(one[2], _rows(ids), one[1]).begin(one[0], one[3],
					[] as Array[EventPlan])
			var made := 1
			while not job.step(pieces):
				made += 1
			calls.append(made)
			var placed: Array[String] = []
			for plan in job.placed():
				placed.append(plan.row_id())
			rows.append(placed)
		holds = holds and calls[0] == calls[1] and calls[2] < calls[1] \
				and calls[2] <= ceili(float(calls[1]) / 5.0) + 1 \
				and rows[0] == rows[1] and rows[1] == rows[2]
		sizes.append(calls[1])
	t.check(holds, "zero tiles is one, and five a call take about a fifth of the calls (%s) for the same rows"
			% [sizes])
	t.check(sizes.max() > 5, "the draws are long enough for the count to matter (%s)" % [sizes])

## **The steps of a bag a test takes whole** (`BagDraws`) are the ones a unit's draw makes: a real
## `ViewBag` drawn from by `MarbleDraw`, one marble a unit, answers the marbles the same bag on
## the same seed answers the helper, so a change to the order `MarbleDraw` asks the bag in fails this
## and not only the helper's own copy of it.
func _test_the_bags_steps_a_test_takes_are_the_ones_a_draw_makes(t: TestRunner) -> void:
	var fill := {"cafe_tables": 2, "market_stall": 1, ViewBag.EMPTY: 3}
	var ids: Array[String] = ["cafe_tables", "market_stall"]
	var same := true
	for seed_value in 6:
		var by_the_draw := ViewBag.new(fill, seed_value)
		var by_the_helper := ViewBag.new(fill, seed_value)
		for _draw in 8:
			var placed := MarbleDraw.new(_Locations.new(), _rows(ids), _Ground.new(), 1) \
					.draw(_lot(1), by_the_draw, [] as Array[EventPlan])
			var drew := placed[0].row_id() if not placed.is_empty() else ViewBag.EMPTY
			var took := BagDraws.draw(by_the_helper, func(_id: String) -> bool: return true,
					func(_id: String) -> float: return 1.0)
			same = same and drew == took
	t.check(same, "a unit's draw and the helper take the same marbles from a bag, seed for seed")

## A cafe weighed five times over on section 1's near sidewalk, then a street musician, then a
## roadblock only section 1 takes: the cafe stood on section 1 while the street held two small
## rows, and the roadblock, laid first once drawn, takes section 1 and moves the cafe off it.
func _test_a_larger_row_drawn_later_is_laid_out_first(t: TestRunner) -> void:
	var street := _street()
	var first_near := street.locations()[5]
	var ground := _Ground.new()
	ground.weights = {"cafe_tables": {first_near: 5.0}}
	ground.refused = [["roadblock", street.locations()[0]], ["roadblock", street.locations()[2]]]
	var bag := _Bag.new(["cafe_tables", "busker", "roadblock"] as Array[String])
	var locations := _Locations.new()
	var placed := _drawn(street, bag, ground, locations)
	var ids: Array[String] = []
	for plan in placed:
		ids.append(plan.row_id())
	t.check(ids == (["cafe_tables", "busker", "roadblock"] as Array[String]),
			"the three rows are placed, answered in the order drawn (%s)" % [ids])
	var first_ask: Array = ground.asks_for("cafe_tables")[0]
	t.check(first_ask[1] == first_near, "the cafe was first offered the location weighing it most")
	t.check(_where(locations, "roadblock") == street.locations()[1],
			"the roadblock drawn last takes the section that offers it")
	var cafe_at := _where(locations, "cafe_tables")
	t.check(cafe_at != null and not cafe_at.shares_a_section_with(street.locations()[1]),
			"and the cafe moved off that section")

## A street musician the ground refuses wherever a cafe stands among the plans judged: drawn after
## the cafe, it is refused as it comes up, and the cafe keeps its place.
func _test_a_row_the_layout_cannot_hold_is_refused_as_it_comes_up(t: TestRunner) -> void:
	var street := _street()
	var ground := _Ground.new()
	ground.refused_among = {"busker": "cafe_tables"}
	var bag := _Bag.new(["cafe_tables", "busker"] as Array[String])
	var locations := _Locations.new()
	var placed := _drawn(street, bag, ground, locations)
	t.check(bag.said == [["cafe_tables", true], ["busker", false]],
			"the musician is refused as it comes up (%s)" % [bag.said])
	t.check(placed.size() == 1 and placed[0].row_id() == "cafe_tables"
			and _where(locations, "cafe_tables") != null, "and the cafe keeps a place")

## **Across from a drawn row the draw is mostly empty** *(inbox #1185 in gentle-owl: "if a
## restaurant is drawn the other side is drawn with only a subset of valid restaurant adjacent
## events (most likely just 'empty' but could have 'yeller' with a low chance for later days)", and
## "the bag itself doesn't change just that the invalid events don't get considered when
## drawing")*: a real bag of a cafe, a market stall and a leaf blower ten marbles each, a man shouting
## two and thirty empty, drawn on 60 streets with a chatting mother standing across (among the plans
## judged), the ground refusing every row but the man shouting beside her, and on the same 60
## streets with nothing across. Across from her the sidewalks end empty more often than with
## nothing there, and hold nothing but the man shouting, who still stands on some of them.
func _test_across_from_a_drawn_row_the_draw_is_mostly_empty(t: TestRunner) -> void:
	var fill := {"cafe_tables": 10, "market_stall": 10, "leaf_blower": 10, "homeless_yeller": 2,
			ViewBag.EMPTY: 30}
	var mother := EventPlan.new(Shipped.rows().by_id("chatting_mother"), Vector2(-640,
			-640))
	var empty := {true: 0, false: 0}
	var sidewalks := 0
	var only_the_yeller := true
	var yellers := 0
	for seed_value in 60:
		for across: bool in [true, false]:
			var street := _street(3000 + seed_value)
			var ground := _Ground.new()
			ground.refused_among = {"cafe_tables": "chatting_mother",
					"market_stall": "chatting_mother", "leaf_blower": "chatting_mother"}
			var locations := _Locations.new()
			var among: Array[EventPlan] = []
			if across:
				among.append(mother)
			MarbleDraw.new(locations, _rows(["cafe_tables", "market_stall", "leaf_blower",
					"homeless_yeller"] as Array[String]), ground).draw(street,
					ViewBag.new(fill, seed_value), among)
			for location in street.locations():
				if location.kind() != Location.Kind.SIDEWALK:
					continue
				var plan: EventPlan = locations.recorded.get(location)
				if across:
					sidewalks += 1
				if plan == null:
					empty[across] = int(empty[across]) + 1
				elif across:
					only_the_yeller = only_the_yeller and plan.row_id() == "homeless_yeller"
					yellers += 1
	t.check(sidewalks > 0 and int(empty[true]) > int(empty[false]),
			"across from her the sidewalks end empty more often (%d of %d) than with nothing there "
			% [empty[true], sidewalks] + "(%d)" % [empty[false]])
	t.check(only_the_yeller and yellers > 0,
			"and hold nothing but the man shouting, who stands on %d of them" % yellers)

## After a small marble a section does not fit (`UnitRoom`): the roadblock that comes up next is
## refused and the ground is never asked about it.
func _test_a_share_the_room_does_not_fit_is_refused_unasked(t: TestRunner) -> void:
	var ground := _Ground.new()
	var bag := _Bag.new(["cafe_tables", "roadblock"] as Array[String])
	_drawn(_street(), bag, ground, _Locations.new())
	t.check(bag.said == [["cafe_tables", true], ["roadblock", false]],
			"a roadblock after a cafe is refused (%s)" % [bag.said])
	t.check(ground.asks_for("roadblock").is_empty(), "without the ground being asked")

func _test_one_of_a_row_in_a_unit(t: TestRunner) -> void:
	var bag := _Bag.new(["cafe_tables", "cafe_tables"] as Array[String])
	var placed := _drawn(_street(), bag, _Ground.new(), _Locations.new())
	t.check(bag.said == [["cafe_tables", true], ["cafe_tables", false]] and placed.size() == 1,
			"a second cafe in a street is refused (%s)" % [bag.said])

## A street built as the game builds one with a sidewalk held: section 2's near sidewalk holds a
## busker, which closes section 2 (`DayLocations.assign_to()`). The cafe weighed 3 and 7 on two
## open sidewalk locations, 1000 on the held one and 100 on a section; the roadblock 4 on section 1
## and 9 on the closed section 2. The cafe weighs 7 and the roadblock 4.
func _test_a_rows_weight_is_the_largest_of_its_locations(t: TestRunner) -> void:
	var street := _street()
	var at := street.locations()
	at[7].take(EventPlan.new(Shipped.rows().by_id("busker"), at[7].centre()))
	at[2].record(null)
	var ground := _Ground.new()
	ground.weights = {
		"cafe_tables": {at[3]: 3.0, at[4]: 7.0, at[7]: 1000.0, at[0]: 100.0},
		"roadblock": {at[1]: 4.0, at[2]: 9.0, at[5]: 50.0},
	}
	var bag := _Bag.new(["cafe_tables", "roadblock"] as Array[String])
	_drawn(street, bag, ground, _Locations.new())
	t.check(is_equal_approx(float(bag.weighed.get("cafe_tables", 0.0)), 7.0),
			"a sidewalk row weighs the most an open sidewalk location weighs it (%s)"
			% bag.weighed.get("cafe_tables"))
	t.check(is_equal_approx(float(bag.weighed.get("roadblock", 0.0)), 4.0),
			"a row across the street the most an open section weighs it (%s)"
			% bag.weighed.get("roadblock"))

## A poster crew, a row her walk sites, then a cafe: the crew is answered and recorded with no
## position, and the cafe is judged among no placed crew.
func _test_a_row_handed_to_her_walk_is_recorded_unplaced(t: TestRunner) -> void:
	var street := _street()
	var ground := _Ground.new()
	var locations := _Locations.new()
	var placed := _drawn(street, _Bag.new(["poster_crew", "cafe_tables"] as Array[String]), ground,
			locations)
	t.check(placed.size() == 2 and placed[0].row_id() == "poster_crew"
			and not placed[0].is_placed(), "a drawn crew is answered with no position")
	t.check(placed.size() == 2 and locations.recorded.values().has(placed[0]),
			"and it is what its location records")
	var asks := ground.asks_for("cafe_tables")
	var without := not asks.is_empty()
	for ask: Array in asks:
		for plan: EventPlan in ask[2]:
			without = without and not (plan.row_id() == "poster_crew" and plan.is_placed())
	t.check(without, "the cafe is judged among no placed crew (%d asks)" % asks.size())

## **A row the walk hands the director** (`DaySpec.hands_the_director()`, the escape's truck) is
## recorded with no position like the crew, and a draw handed no such rule places the same row.
func _test_a_row_handed_to_the_director_is_recorded_unplaced(t: TestRunner) -> void:
	var rows := _rows(["military_convoy"] as Array[String])
	var escape := DaySpec.for_section(DaySpec.Section.CITY, RunConfig.FINALE_LENGTH_SECONDS)
	var locations := _Locations.new()
	var handed := MarbleDraw.new(locations, rows, _Ground.new(), true, escape.hands_the_director) \
			.draw(_street(), _Bag.new(["military_convoy"] as Array[String]), [])
	t.check(handed.size() == 1 and not handed[0].is_placed(),
			"a truck the walk hands the director is answered with no position")
	t.check(handed.size() == 1 and locations.recorded.values().has(handed[0]),
			"and it is what its location records, so its street stands nothing else")
	var kept := MarbleDraw.new(_Locations.new(), rows, _Ground.new(), 1) \
			.draw(_street(), _Bag.new(["military_convoy"] as Array[String]), [])
	t.check(kept.size() == 1 and kept[0].is_placed(),
			"the same truck on a walk that hands the director none is placed on its street")

## A chatting mother, a row that paces its sidewalk, takes one sidewalk location and no more: drawn
## first, it leaves the street five more, so five more rows are placed beside it, each on a
## location of its own.
func _test_a_row_that_travels_a_sidewalk_takes_one_location(t: TestRunner) -> void:
	var locations := _Locations.new()
	var ids: Array[String] = ["chatting_mother", "cafe_tables", "busker", "market_stall",
			"leaf_blower", "homeless_yeller"]
	var placed := _drawn(_street(), _Bag.new(ids), _Ground.new(), locations)
	var stood := {}
	for plan in placed:
		for location: Location in locations.recorded:
			if locations.recorded[location] == plan:
				stood[location] = true
	t.check(placed.size() == 6 and stood.size() == 6,
			"a chatting mother and five rows beside it stand on six locations of their own (%d placed)"
			% placed.size())

## A lot of three cells, one a dawn phase holds: drawing one cafe records both open cells, one with
## the cafe and the other empty, and leaves the held one alone. A street drawing nothing but empty
## marbles ends with every location drawn.
func _test_every_open_location_ends_drawn(t: TestRunner) -> void:
	var lot := _lot(3)
	var held := lot.locations()[0]
	held.take(EventPlan.new(Shipped.rows().by_id("busker"), held.centre()))
	var locations := _Locations.new()
	_drawn(lot, _Bag.new(["cafe_tables"] as Array[String]), _Ground.new(), locations)
	var empties := 0
	for location: Location in locations.recorded:
		if locations.recorded[location] == null:
			empties += 1
	t.check(locations.recorded.size() == 2 and not locations.recorded.has(held) and empties == 1,
			"the two open cells are recorded, one empty, the held one left alone (%d recorded)"
			% locations.recorded.size())
	var street := _street()
	_drawn(street, _Bag.new([] as Array[String]), _Ground.new(), _Locations.new())
	var all_drawn := true
	for location in street.locations():
		all_drawn = all_drawn and location.is_drawn()
	t.check(all_drawn, "a street that draws only empty marbles ends with every location drawn")

## A location holding a beat her walk stood on it is recorded drawn like every other as its unit
## fills in, what stands on it left alone, so once the beat is given back it reads drawn with
## nothing on it and not open in a unit that will not draw again.
func _test_a_location_that_held_a_beat_while_its_unit_filled_in_reads_drawn_once_given_back(
		t: TestRunner) -> void:
	var lot := _lot(3)
	var held := lot.locations()[0]
	var beat := EventPlan.new(Shipped.rows().by_id("busker"), held.centre())
	held.take_for_her_walk(beat)
	_drawn(lot, _Bag.new([] as Array[String]), _Ground.new(), _Locations.new())
	t.check(held.is_drawn() and held.beat() == beat,
			"the draw leaves the location drawn, with the beat still standing on it")
	held.give_back(beat)
	t.check(held.is_drawn() and not held.is_open() and not held.is_taken(),
			"given back, it reads drawn with nothing on it, not open")

## The plans handed in are what every ask is judged among first, and the list is not added to.
func _test_the_plans_handed_in_are_left_as_handed(t: TestRunner) -> void:
	var given := EventPlan.new(Shipped.rows().by_id("roadblock"), Vector2(-500, -500))
	var among: Array[EventPlan] = [given]
	var ground := _Ground.new()
	_drawn(_street(), _Bag.new(["cafe_tables", "busker"] as Array[String]), ground,
			_Locations.new(), among)
	var first := true
	for ask: Array in ground.asked:
		var seen: Array = ask[2]
		first = first and not seen.is_empty() and seen[0] == given
	t.check(first and ground.asked.size() >= 2, "every ask is judged among the plan handed in")
	t.check(among == ([given] as Array[EventPlan]), "and the list handed in is not added to")

## Whether no location of `unit` is open to a draw any more.
static func _none_open(unit: PlacementUnit) -> bool:
	for location in unit.locations():
		if location.is_open():
			return false
	return true

## A bag scripted with two rows the street could both hold: with the setting on one plan is answered,
## the first row's, the bag was drawn once (the second marble is still in the script, never asked
## of the ground) and every location of the unit is closed to a draw.
func _test_one_marble_a_unit_stands_a_row_alone(t: TestRunner) -> void:
	var street := _street()
	var bag := _Bag.new(["cafe_tables", "busker"] as Array[String])
	var ground := _Ground.new()
	var placed := _drawn(street, bag, ground, _Locations.new(), [], 1)
	t.check(placed.size() == 1 and placed[0].row_id() == "cafe_tables",
			"one plan is answered, the first row's (%d placed)" % placed.size())
	t.check(bag.said == [["cafe_tables", true]] and ground.asks_for("busker").is_empty(),
			"the bag was drawn once, and the second row never asked (%s)" % [bag.said])
	t.check(_none_open(street), "and every location of the unit is no longer open")

## The bag scripted empty, then a row: the unit stands nothing, the row is still in the script and
## every location is closed to a draw.
func _test_one_marble_a_unit_an_empty_marble_leaves_it_empty(t: TestRunner) -> void:
	var street := _street()
	var bag := _Bag.new([ViewBag.EMPTY, "cafe_tables"] as Array[String])
	var placed := _drawn(street, bag, _Ground.new(), _Locations.new(), [], 1)
	t.check(placed.is_empty() and bag.said == [[ViewBag.EMPTY, true]],
			"an empty marble stands nothing and the row after it is still in the script (%s)"
			% [bag.said])
	t.check(_none_open(street), "and every location of the unit is no longer open")

## The ground refuses a cafe at every location: the bag offers the next marble inside the same draw,
## so the street stands the street musician alone, and the cafe was asked of the ground.
func _test_one_marble_a_unit_a_refused_row_gives_way_to_the_next(t: TestRunner) -> void:
	var street := _street()
	var ground := _Ground.new()
	for location in street.locations():
		ground.refused.append(["cafe_tables", location])
	var bag := _Bag.new(["cafe_tables", "busker", "chatting_mother"] as Array[String])
	var placed := _drawn(street, bag, ground, _Locations.new(), [], 1)
	t.check(placed.size() == 1 and placed[0].row_id() == "busker",
			"the refused cafe gives way, and the street stands the musician alone (%d placed)"
			% placed.size())
	t.check(not ground.asks_for("cafe_tables").is_empty() and bag.said.size() == 2,
			"the cafe was asked of the ground, and the draw stopped at the musician (%s)" % [bag.said])

## The setting at two (`DaySpec.marbles_a_street()` of the escape's bag `C`): the unit draws two
## marbles and stops, so two rows stand in it and the third marble of the script is never drawn.
func _test_two_marbles_a_unit_stand_two_rows(t: TestRunner) -> void:
	var street := _street()
	var bag := _Bag.new(["cafe_tables", "busker", "chatting_mother"] as Array[String])
	var placed := _drawn(street, bag, _Ground.new(), _Locations.new(), [], 2)
	t.check(placed.size() == 2 and bag.said.size() == 2,
			"two plans are answered from two draws of the bag (%d placed, %s)"
			% [placed.size(), [bag.said]])
	t.check(_none_open(street), "and every location of the unit is no longer open")

## **Preparing a draw** asks the judge to work out every row the bag's marbles name, once each,
## and asks it nothing else.
func _test_every_row_is_prepared_ahead_of_any_ask(t: TestRunner) -> void:
	var ground := _Ground.new()
	var ids: Array[String] = ["cafe_tables", "busker", "roadblock"]
	MarbleDraw.new(_Locations.new(), _rows(ids), ground).prepare()
	t.check(ground.prepared == ids and ground.asked.is_empty(),
			"each row is prepared once, in the order the rows are held, and no offer is asked (%s)"
			% [ground.prepared])
