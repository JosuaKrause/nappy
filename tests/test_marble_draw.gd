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
## and records which each draw took and refused and what each marble weighed; the restaurant example draws
## from a real `ViewBag`, plain state, since what it holds is how a bag's empty marbles and its
## refusals add up); the units and their
## locations are state, built by hand, and the rows come from the catalogue. `UnitRoom` is real:
## `MarbleDraw` makes its own from the unit as part of the draw (`UnitRoom.of()`), with nothing to
## hand a stand-in to, and it is pure arithmetic on the unit's open locations, checked in its own
## suite (`tests/test_unit_room.gd`).
##
## **The draw as a job** (`MarbleDrawJob`, `MarbleDraw.begin()`): one `advance()` puts one question
## to the judge and a job answers nothing and writes nothing until it is recorded; a job stepped
## one question at a time, and two jobs stepped in turn, place what `draw()` places, over a few
## hundred seeded bags against a stand-in ground (`_HashedGround`) that refuses by a hash of the
## row, the location and the rows judged among; and `was_begun_among()` says whether the job would
## read now what it read when it began.

func run(t: TestRunner) -> void:
	_test_a_row_lands_on_the_location_that_offers_it(t)
	_test_no_location_has_first_pick(t)
	_test_a_larger_row_drawn_later_is_laid_out_first(t)
	_test_a_row_the_layout_cannot_hold_is_refused_as_it_comes_up(t)
	_test_across_from_a_drawn_row_the_draw_is_mostly_empty(t)
	_test_a_share_the_room_does_not_fit_is_refused_unasked(t)
	_test_one_of_a_row_in_a_unit(t)
	_test_a_rows_weight_is_the_largest_of_its_locations(t)
	_test_rows_the_ground_weighs_alike_are_weighed_once(t)
	_test_a_ground_with_no_keys_weighs_each_row_alone(t)
	_test_a_row_handed_to_her_walk_is_recorded_unplaced(t)
	_test_a_row_handed_to_the_director_is_recorded_unplaced(t)
	_test_a_truck_handed_to_the_director_is_not_the_streets_marble(t)
	_test_a_row_that_travels_a_sidewalk_takes_one_location(t)
	_test_every_open_location_ends_drawn(t)
	_test_a_location_that_held_a_beat_while_its_unit_filled_in_reads_drawn_once_given_back(t)
	_test_the_plans_handed_in_are_left_as_handed(t)
	_test_one_marble_a_unit_stands_a_row_alone(t)
	_test_one_marble_a_unit_an_empty_marble_leaves_it_empty(t)
	_test_one_marble_a_unit_a_refused_row_gives_way_to_the_next(t)
	_test_two_marbles_a_unit_stand_two_rows(t)
	_test_one_advance_puts_one_question_to_the_ground(t)
	_test_a_job_records_nothing_until_it_is_recorded(t)
	_test_a_job_stepped_a_question_at_a_time_places_what_the_whole_draw_places(t)
	_test_two_jobs_stepped_in_turn_place_what_each_places_alone(t)
	_test_a_job_knows_whether_it_would_read_what_it_read(t)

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
	## Row id -> the key its weight depends on, `LocationGround.weight_key()`; the row itself where not set.
	var keys := {}
	## `[row id, location, the plans judged among]` per ask, in the order asked.
	var asked: Array = []
	## How many steps an offer takes before it is answered: one is an answer already.
	var steps_an_offer := 1
	## How many steps of an offer were taken.
	var stepped := 0

	## Overrides LocationGround.begin_offer.
	func begin_offer(def: EventDef, location: Location, among: Array[EventPlan]) -> LocationOffer:
		asked.append([def.id(), location, among.duplicate()])
		if refused.has([def.id(), location]):
			return LocationOffer.answered(null)
		var by: String = refused_among.get(def.id(), "")
		for plan in among:
			if plan.is_placed() and plan.row_id() == by:
				return LocationOffer.answered(null)
		var plan := EventPlan.new(def, location.centre())
		if steps_an_offer > 1:
			return _SlowOffer.new(steps_an_offer, plan, self)
		return LocationOffer.answered(plan)

	## One step of an offer was taken.
	func stepped_once() -> void:
		stepped += 1

	## Overrides LocationGround.scale.
	func scale(def: EventDef, location: Location) -> float:
		var of_row: Dictionary = weights.get(def.id(), {})
		return float(of_row.get(location, 1.0))

	## Overrides LocationGround.weight_key.
	func weight_key(def: EventDef) -> Variant:
		if keys.is_empty():
			return super(def)
		return keys.get(def.id(), def)

	## The asks for `id`.
	func asks_for(id: String) -> Array:
		var found: Array = []
		for ask: Array in asked:
			if ask[0] == id:
				found.append(ask)
		return found

## An offer that is answered after `steps` steps, the ground counting each.
class _SlowOffer extends LocationOffer:
	var _left := 0
	var _answer: EventPlan
	var _ground: _Ground

	func _init(steps: int, answer: EventPlan, ground: _Ground) -> void:
		_left = steps
		_answer = answer
		_ground = ground

	## Overrides LocationOffer.advance.
	func advance() -> void:
		if _left > 0:
			_left -= 1
			_ground.stepped_once()

	## Overrides LocationOffer.is_done.
	func is_done() -> bool:
		return _left <= 0

	## Overrides LocationOffer.plan.
	func plan() -> EventPlan:
		return _answer

## A ground that refuses a row at a location by a hash of the row, the location and the rows judged
## among, so a refusal depends on everything a draw hands the judge and on nothing else: the same
## draw judged among other plans, or put to the ground in another order, would change what it says.
class _HashedGround extends LocationGround:
	## One offer in this many is refused.
	var refuses_one_in := 3

	## Overrides LocationGround.begin_offer.
	func begin_offer(def: EventDef, location: Location, among: Array[EventPlan]) -> LocationOffer:
		var key := "%s|%s" % [def.id(), location.tiles()]
		for plan in among:
			key += "|%s:%s" % [plan.row_id(), plan.is_placed()]
		if absi(hash(key)) % refuses_one_in == 0:
			return LocationOffer.answered(null)
		return LocationOffer.answered(EventPlan.new(def, location.centre()))

	## Overrides LocationGround.scale.
	func scale(def: EventDef, location: Location) -> float:
		return 1.0 + float(absi(hash("%s|%s" % [def.id(), location.tiles()])) % 3)

class _Bag extends ViewBag:
	## The marbles still to come up, in order.
	var _marbles: Array[String] = []
	## `[marble, what accepts said]` per marble come up.
	var said: Array = []
	## Marble -> the weight `scale` gave it.
	var weighed := {}
	## The marble that is up.
	var _coming := ""

	func _init(marbles: Array[String]) -> void:
		super({ViewBag.EMPTY: 1}, 0)
		_marbles = marbles.duplicate()

	## Overrides ViewBag.come_up.
	func come_up(scale: Callable) -> String:
		if _marbles.is_empty():
			return ViewBag.EMPTY
		var marble: String = _marbles.pop_front()
		if marble == ViewBag.EMPTY:
			said.append([marble, true])
			return marble
		weighed[marble] = float(scale.call(marble))
		_coming = marble
		return marble

	## Overrides ViewBag.take.
	func take() -> void:
		said.append([_coming, true])

	## Overrides ViewBag.refuse.
	func refuse() -> void:
		said.append([_coming, false])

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

## **Rows the ground says weigh every location alike are weighed once** (`LocationGround.weight_key()`):
## the weight of the first of them stands for the rest, however the rows asked after it would have
## weighed, and a row with a key of its own, or the share a section takes against a sidewalk's, is
## weighed on its own: the key is asked with the share.
func _test_rows_the_ground_weighs_alike_are_weighed_once(t: TestRunner) -> void:
	var street := _street()
	var at := street.locations()
	at[2].record(null)
	var ground := _Ground.new()
	ground.weights = {
		"cafe_tables": {at[3]: 3.0, at[4]: 1.0},
		"busker": {at[3]: 5.0, at[4]: 2.0},
		"market_stall": {at[3]: 7.0},
		"roadblock": {at[1]: 4.0, at[2]: 9.0},
	}
	ground.keys = {"cafe_tables": "plain", "busker": "plain", "roadblock": "plain"}
	var bag := _Bag.new(["cafe_tables", "busker", "market_stall", "roadblock"] as Array[String])
	_drawn(street, bag, ground, _Locations.new())
	t.check(is_equal_approx(float(bag.weighed.get("cafe_tables", 0.0)), 3.0)
			and is_equal_approx(float(bag.weighed.get("busker", 0.0)), 3.0),
			"a sidewalk row weighs what the first row of its key weighs, however the ground would have "
			+ "weighed it (%s)" % bag.weighed.get("busker"))
	t.check(is_equal_approx(float(bag.weighed.get("market_stall", 0.0)), 7.0),
			"a row with a key of its own is weighed by the ground (%s)" % bag.weighed.get("market_stall"))
	t.check(is_equal_approx(float(bag.weighed.get("roadblock", 0.0)), 4.0),
			"and a row of the same key that takes a section is weighed on the open sections (%s)"
			% bag.weighed.get("roadblock"))

## **A ground that says nothing of its rows' keys weighs each row on its own**: two rows weighed
## differently at a location are each weighed as the ground weighs them.
func _test_a_ground_with_no_keys_weighs_each_row_alone(t: TestRunner) -> void:
	var street := _street()
	var at := street.locations()
	var ground := _Ground.new()
	ground.weights = {"cafe_tables": {at[3]: 3.0}, "busker": {at[3]: 5.0}}
	var bag := _Bag.new(["cafe_tables", "busker"] as Array[String])
	_drawn(street, bag, ground, _Locations.new())
	t.check(is_equal_approx(float(bag.weighed.get("cafe_tables", 0.0)), 3.0)
			and is_equal_approx(float(bag.weighed.get("busker", 0.0)), 5.0),
			"a ground with no keys weighs each row on its own (%s)" % [bag.weighed])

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
	t.check(handed.size() == 1 and not locations.recorded.values().has(handed[0]),
			"and no location records it, since a truck is laid nowhere in its street")
	var kept := MarbleDraw.new(_Locations.new(), rows, _Ground.new(), 1) \
			.draw(_street(), _Bag.new(["military_convoy"] as Array[String]), [])
	t.check(kept.size() == 1 and kept[0].is_placed(),
			"the same truck on a walk that hands the director none is placed on its street")

## **A truck is not one of a street's marbles** (inbox #1185 in gentle-owl, "one per street"): a street
## that draws one marble draws on past every truck it owes the director, and stands the row after them
## alone, on a location of its own that no truck took; a walk that hands the director nothing counts
## the truck as the street's one marble.
func _test_a_truck_handed_to_the_director_is_not_the_streets_marble(t: TestRunner) -> void:
	var ids: Array[String] = ["military_convoy", "military_convoy", "cafe_tables"]
	var rows := _rows(ids)
	var escape := DaySpec.for_section(DaySpec.Section.CITY, RunConfig.FINALE_LENGTH_SECONDS)
	var placed := MarbleDraw.new(_Locations.new(), rows, _Ground.new(), 1, escape.hands_the_director) \
			.draw(_street(), _Bag.new(ids), [])
	var standing: Array[String] = []
	var owed := 0
	for plan in placed:
		if plan.is_placed():
			standing.append(plan.row_id())
		else:
			owed += 1
	var expected: Array[String] = ["cafe_tables"]
	t.check(owed == 2 and standing == expected,
			"the street owes both its trucks and stands its one row (%d owed, standing %s)"
			% [owed, standing])
	var counted := MarbleDraw.new(_Locations.new(), rows, _Ground.new(), 1) \
			.draw(_street(), _Bag.new(ids), [])
	t.check(counted.size() == 1 and counted[0].row_id() == "military_convoy",
			"a walk that hands the director nothing counts the truck as the street's one marble")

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
# ----------------------------------------------------------------------- the job ---

const HASHED_ROWS: Array[String] = ["cafe_tables", "busker", "roadblock", "chatting_mother",
		"poster_crew", "market_stall", "leaf_blower", "homeless_yeller"]

## A bag of the hashed rows two each and six empty marbles, on `seed_value`.
static func _hashed_bag(seed_value: int) -> ViewBag:
	var fill := {ViewBag.EMPTY: 6}
	for id in HASHED_ROWS:
		fill[id] = 2
	return ViewBag.new(fill, seed_value)

## Where each row of a draw stands: the row's id in the unit's order of locations, `-` for the
## empty event, and `.` for a location nothing was recorded on.
static func _signature(unit: PlacementUnit, locations: _Locations) -> String:
	var parts: Array[String] = []
	for location in unit.locations():
		if not locations.recorded.has(location):
			parts.append(".")
			continue
		var plan: EventPlan = locations.recorded[location]
		parts.append(plan.row_id() if plan else "-")
	return ",".join(parts)

## Nothing is asked of the ground by `begin()`; one `advance()` is one step of the one offer under
## way, an offer of three steps answered by the third, and the job ends with the step that
## answers its last question.
func _test_one_advance_puts_one_question_to_the_ground(t: TestRunner) -> void:
	var ground := _Ground.new()
	ground.steps_an_offer = 3
	var locations := _Locations.new()
	var job := MarbleDraw.new(locations, _rows(HASHED_ROWS), ground).begin(_street(),
			_Bag.new(["cafe_tables"] as Array[String]), [] as Array[EventPlan])
	t.check(ground.asked.is_empty() and not job.is_done(), "a job begun has asked nothing")
	job.advance()
	t.check(ground.asked.size() == 1 and ground.stepped == 1 and not job.is_done(),
			"one advance puts one question to the ground, and takes one step of it (%d, %d)"
			% [ground.asked.size(), ground.stepped])
	job.advance()
	t.check(ground.asked.size() == 1 and ground.stepped == 2 and not job.is_done(),
			"the second step goes to the same offer, not a new one")
	job.advance()
	t.check(ground.asked.size() == 1 and ground.stepped == 3 and job.is_done(),
			"the third answers it, and the draw is over with the empty marbles that follow it")

## A job worked out has recorded nothing and drawn no location, `placed()` is what it will record,
## and `record()` answers that and marks the unit's locations drawn.
func _test_a_job_records_nothing_until_it_is_recorded(t: TestRunner) -> void:
	var street := _street()
	var locations := _Locations.new()
	var job := MarbleDraw.new(locations, _rows(HASHED_ROWS), _Ground.new()).begin(street,
			_Bag.new(["cafe_tables", "busker"] as Array[String]), [] as Array[EventPlan])
	job.finish()
	var all_open := true
	for location in street.locations():
		all_open = all_open and location.is_open()
	t.check(job.is_done() and locations.recorded.is_empty() and all_open,
			"a draw worked out has recorded nothing and drawn no location")
	var ahead := job.placed()
	var recorded := job.record()
	var ids: Array[String] = []
	for plan in recorded:
		ids.append(plan.row_id())
	t.check(ids == (["cafe_tables", "busker"] as Array[String]) and ahead == recorded,
			"placed() is what record() answers, in the order drawn (%s)" % [ids])
	t.check(not locations.recorded.is_empty() and not street.locations()[3].is_open(),
			"and record() writes the day's locations")

## The same bags and the same ground, a draw whole and a job stepped one question at a time: each of
## 300 seeds stands the same rows on the same locations, with the guards that most of the days drew
## something and that the jobs took more than one step.
func _test_a_job_stepped_a_question_at_a_time_places_what_the_whole_draw_places(
		t: TestRunner) -> void:
	var equal := true
	var drew := 0
	var steps := 0
	var first_difference := ""
	for seed_value in 300:
		var whole_street := _street(seed_value)
		var whole_at := _Locations.new()
		MarbleDraw.new(whole_at, _rows(HASHED_ROWS), _HashedGround.new()).draw(whole_street,
				_hashed_bag(seed_value), [] as Array[EventPlan])
		var stepped_street := _street(seed_value)
		var stepped_at := _Locations.new()
		var job := MarbleDraw.new(stepped_at, _rows(HASHED_ROWS), _HashedGround.new()).begin(
				stepped_street, _hashed_bag(seed_value), [] as Array[EventPlan])
		while not job.is_done():
			job.advance()
			steps += 1
		job.record()
		var expected := _signature(whole_street, whole_at)
		var got := _signature(stepped_street, stepped_at)
		if expected != got and first_difference == "":
			first_difference = "seed %d: %s against %s" % [seed_value, expected, got]
		equal = equal and expected == got
		if expected.contains("cafe") or expected.contains("busker") or expected.contains("market"):
			drew += 1
	t.check(equal, "a job stepped a question at a time places what the whole draw places on every "
			+ "seed (%s)" % first_difference)
	t.check(drew > 100 and steps > 600, "and the seeds drew rows (%d of 300) in several steps (%d)"
			% [drew, steps])

## Two units' jobs taking a step each in turn, the one ground between them: each stands what it
## stands drawn alone.
func _test_two_jobs_stepped_in_turn_place_what_each_places_alone(t: TestRunner) -> void:
	var equal := true
	for seed_value in 60:
		var alone: Array[String] = []
		for offset in 2:
			var unit := _street(seed_value * 2 + offset)
			var at := _Locations.new()
			MarbleDraw.new(at, _rows(HASHED_ROWS), _HashedGround.new()).draw(unit,
					_hashed_bag(seed_value * 2 + offset), [] as Array[EventPlan])
			alone.append(_signature(unit, at))
		var units: Array[PlacementUnit] = []
		var records: Array[_Locations] = []
		var jobs: Array[MarbleDrawJob] = []
		var ground := _HashedGround.new()
		for offset in 2:
			units.append(_street(seed_value * 2 + offset))
			records.append(_Locations.new())
			jobs.append(MarbleDraw.new(records[offset], _rows(HASHED_ROWS), ground).begin(
					units[offset], _hashed_bag(seed_value * 2 + offset), [] as Array[EventPlan]))
		while not (jobs[0].is_done() and jobs[1].is_done()):
			for job in jobs:
				job.advance()
		for job in jobs:
			job.record()
		for offset in 2:
			equal = equal and _signature(units[offset], records[offset]) == alone[offset]
	t.check(equal, "two jobs stepped in turn place what each places alone, on 60 pairs of streets")

## A job is begun among the plans it is judged among and the open locations its unit has: a plan
## added or taken away, one stood somewhere else (`EventPlan.stand_where()`), a location taken for
## her walk and given back each say what it would read now.
func _test_a_job_knows_whether_it_would_read_what_it_read(t: TestRunner) -> void:
	var street := _street()
	var locations := _Locations.new()
	var draw := MarbleDraw.new(locations, _rows(HASHED_ROWS), _Ground.new())
	var mother := EventPlan.new(Shipped.rows().by_id("chatting_mother"), Vector2(-640, -640))
	var other := EventPlan.new(Shipped.rows().by_id("busker"), Vector2(-320, -640))
	var among: Array[EventPlan] = [mother]
	var job := draw.begin(street, _Bag.new([] as Array[String]), among)
	t.check(job.was_begun_among(among), "a job reads the plans it was begun among")
	var added: Array[EventPlan] = [mother, other]
	t.check(not job.was_begun_among(added), "not with a plan added")
	t.check(not job.was_begun_among([] as Array[EventPlan]), "nor with a plan gone")
	var moved := EventPlan.new(Shipped.rows().by_id("chatting_mother"), Vector2(-640, -320))
	mother.stand_where(moved)
	t.check(not job.was_begun_among(among), "nor with a plan stood somewhere else")
	var fresh := draw.begin(street, _Bag.new([] as Array[String]), among)
	t.check(fresh.was_begun_among(among), "a job begun after reads it as it stands")
	var beat := EventPlan.new(Shipped.rows().by_id("poster_crew"), Vector2(-640, -640))
	locations.take_for_her_walk(street.locations()[4], beat)
	t.check(not fresh.was_begun_among(among), "nor with a location taken for her walk")
	locations.give_back(street.locations()[4], beat)
	t.check(fresh.was_begun_among(among), "and a location given back is the one it found")
