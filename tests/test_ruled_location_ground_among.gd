extends RefCounted
## What `RuledLocationGround.offer_on()` tells the day's rules about the list it judges among: the
## offers of one ask (a beat her walk lays is offered the free locations on her way one after
## another, among the same plans) announce the list once, since the rules keep what they read of
## the announced list, and a list that is not the one announced before (a plan of it moved, was made
## again, joined or left, or another ask announced its own in between) is announced again, since
## what the rules kept of the old one would be read stale.
##
## Run with stand-ins for what it is handed: the fit (`_Fit`, which builds a plan on the tile it is
## handed) and the day's rules (`_Rules`, which answer every tile roomy and count the lists they
## were told); the location is real (`Location`, state) and so are the plans (`EventPlan`, state).

func run(t: TestRunner) -> void:
	_test_the_offers_of_one_ask_announce_the_list_once(t)
	_test_a_plan_that_moved_between_two_offers_is_read_again(t)
	_test_a_list_that_changed_or_was_replaced_is_announced_again(t)

const NONE: Array[EventPlan] = []

class _Fit extends LocationFit:
	func _init() -> void:
		super(1, null, null, null)

	## Overrides LocationFit.build.
	func build(def: EventDef, tile: Vector2i, _rng: RandomNumberGenerator,
			_within := Rect2i()) -> EventPlan:
		return EventPlan.new(def, Vector2(tile) * Tuning.TILE_SIZE)

class _Rules extends StreetInvalidation:
	## How many lists the rules were told.
	var announcements := 0

	func _init() -> void:
		super(null, null, [] as Array[Rect2], PackedVector2Array(), null)

	## Overrides StreetInvalidation.begin_room.
	func begin_room(_candidate: EventPlan, _role: GameEnums.BlockerRole, _tile: Vector2i,
			_placed: Array[EventPlan], _around: Array[EventPlan]) -> RoomAsk:
		return RoomAsk.answered(INF, false)

	## Overrides StreetInvalidation.reads_among.
	func reads_among(around: Array[EventPlan]) -> void:
		announcements += 1
		super(around)

static func _location() -> Location:
	var segment := StreetNetwork.Segment.new(Vector2i(1, 1), true)
	var tiles := Rect2i(segment.tile_rect().position, Vector2i(3, 2))
	return Location.new(segment, 0, tiles, Vector2(tiles.position) * Tuning.TILE_SIZE,
			PlacementView.View.ON_THE_ROUTE, true, Location.Kind.SIDEWALK)

static func _judge(rules: _Rules) -> RuledLocationGround:
	var standing: Array[EventPlan] = []
	return RuledLocationGround.new(1, 7, null, standing, null, _Fit.new(), rules, null)

## A list of two plans standing apart, as the walk's plans are.
static func _plans() -> Array[EventPlan]:
	var stall := Shipped.rows().by_id("market_stall")
	var list: Array[EventPlan] = [EventPlan.new(stall, Vector2(3000, 3000)),
			EventPlan.new(stall, Vector2(3400, 3000))]
	return list

## Asks the judge for one offer on `tiles` among `among`, as the siting does for each location.
static func _offer_on(judge: RuledLocationGround, among: Array[EventPlan]) -> void:
	var cafe := Shipped.rows().by_id("cafe_tables")
	var tiles: Array[Vector2i] = [Vector2i(20, 14)]
	judge.offer_on(cafe, _location(), tiles, among)

## **The offers of one ask announce the list once**: each location of the ask is judged among the
## list the ask was made among, which the siting builds once and which no offer changes.
func _test_the_offers_of_one_ask_announce_the_list_once(t: TestRunner) -> void:
	var rules := _Rules.new()
	var judge := _judge(rules)
	var among := _plans()
	for offered in 3:
		_offer_on(judge, among)
	t.check(rules.announcements == 1,
			"three locations offered among one list announce it once (%d)" % rules.announcements)
	_offer_on(judge, among.duplicate())
	t.check(rules.announcements == 1,
			"and another array of the same plans at the same versions is the same list (%d)"
			% rules.announcements)

## **A plan that moved between two offers is read again**: the plan's version changes where it is
## stood somewhere else, and what the rules kept of the list from before it moved is not read.
func _test_a_plan_that_moved_between_two_offers_is_read_again(t: TestRunner) -> void:
	var rules := _Rules.new()
	var judge := _judge(rules)
	var among := _plans()
	_offer_on(judge, among)
	among[1].stand_where(EventPlan.new(Shipped.rows().by_id("market_stall"), Vector2(3800, 3000)))
	_offer_on(judge, among)
	t.check(rules.announcements == 2,
			"a plan stood elsewhere between two offers has the list announced again (%d)"
			% rules.announcements)
	_offer_on(judge, among)
	t.check(rules.announcements == 2,
			"and the list as it stands now is announced once (%d)" % rules.announcements)

## **A list that changed or was replaced is announced again**: one that gained or lost a plan is
## another list, and so is the same one after the rules were told another in between.
func _test_a_list_that_changed_or_was_replaced_is_announced_again(t: TestRunner) -> void:
	var rules := _Rules.new()
	var judge := _judge(rules)
	var among := _plans()
	_offer_on(judge, among)
	var fewer := among.duplicate()
	fewer.pop_back()
	_offer_on(judge, fewer)
	t.check(rules.announcements == 2,
			"a list that lost a plan is announced again (%d)" % rules.announcements)
	var reordered := among.duplicate()
	reordered.reverse()
	_offer_on(judge, reordered)
	t.check(rules.announcements == 3,
			"and so is the same plans in another order, which a rule reads in order (%d)"
			% rules.announcements)
	rules.reads_among(NONE)
	_offer_on(judge, reordered)
	t.check(rules.announcements == 5,
			"and the list again after the rules were told another in between (%d)"
			% rules.announcements)
