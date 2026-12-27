extends RefCounted
## The old game's own dawn, judges, builder and grounds, each doing what its class does and handing on what it was asked and
## what it answered. `phases.gd` stands them where a dawn has the game's own.


## The day's rules (`StreetInvalidation`), the game's own list of them inside.
class Rules extends StreetInvalidation:
	var on_room := Callable()
	var on_quiet := Callable()

	static func over(made: StreetInvalidation) -> Rules:
		var rules := Rules.new(made._map, null, [] as Array[Rect2], PackedVector2Array(), null, null, true, made._boxes, made._ground)
		rules._corridor = made._corridor
		rules._rules = made._rules
		rules._line_rule = made._line_rule
		rules._way_rule = made._way_rule
		return rules

	## Overrides StreetInvalidation.room.
	func room(candidate: EventPlan, role: GameEnums.BlockerRole, tile: Vector2i, placed: Array[EventPlan],
			around: Array[EventPlan]) -> float:
		var left := super(candidate, role, tile, placed, around)
		on_room.call(candidate, tile, around.size(), left)
		return left

	## Overrides StreetInvalidation.keep_quiet.
	func keep_quiet(ground: Array[Rect2]) -> void:
		super(ground)
		on_quiet.call(ground)


## The builder of a day's plans, which says where a row found no room for its way.
class Builder extends PlanBuilder:
	var on_unbuilt := Callable()

	static func over(made: PlanBuilder, told: Callable) -> Builder:
		var builder := Builder.new(made._map, made._walks_as, made._room_among, made._boxes)
		builder._passes_todays_bodies = made._passes_todays_bodies
		builder.on_unbuilt = told
		return builder

	## Overrides PlanBuilder.without_todays_bodies.
	func without_todays_bodies() -> PlanBuilder:
		return Builder.over(super(), on_unbuilt)

	## Overrides PlanBuilder.build.
	func build(def: EventDef, tile: Vector2i, rng: RandomNumberGenerator, within := Rect2i()) -> EventPlan:
		var made := super(def, tile, rng, within)
		if made == null:
			on_unbuilt.call(tile)
		return made


## The ground each row may stand on.
class Ground extends RowGround:
	var on_offers := Callable()

	## Overrides RowGround.offers_for.
	func offers_for(def: EventDef, side: int = -1) -> Dictionary:
		var offers := super(def, side)
		if side < 0:
			on_offers.call(def, -1, offers)
		return offers

	## Overrides RowGround.offers_for_role.
	func offers_for_role(def: EventDef, role: GameEnums.BlockerRole) -> Dictionary:
		var offers := super(def, role)
		on_offers.call(def, role, offers)
		return offers


## The judge of a place.
class Places extends RuledLocationGround:
	var on_offer := Callable()

	## Overrides LocationGround.offer.
	func offer(def: EventDef, location: Location, among: Array[EventPlan]) -> EventPlan:
		var plan := super(def, location, among)
		on_offer.call(def, location, [] as Array[Vector2i], among.size(), plan)
		return plan

	## Overrides RuledLocationGround.offer_on.
	func offer_on(def: EventDef, location: Location, tiles: Array[Vector2i], among: Array[EventPlan]) -> EventPlan:
		var plan := super(def, location, tiles, among)
		on_offer.call(def, location, tiles, among.size(), plan)
		return plan


## The rule of a park's own ground.
class ParkGround extends ParkGroundRule:
	var on_lists := Callable()

	## Overrides ParkGroundRule.best_first.
	func best_first(row: EventDef, tiles: Array[Vector2i]) -> Array[Array]:
		var lists := super(row, tiles)
		on_lists.call(row, tiles, lists)
		return lists


## The ground a roadblock stands on.
class Roadblocks extends RuledRoadblockGround:
	var on_covers := Callable()

	## Overrides RuledRoadblockGround.covers.
	func covers(plan: EventPlan) -> Array[Vector2i]:
		var found := super(plan)
		on_covers.call(plan, _events.placements().size(), found)
		return found


## The dawn of a day.
class Dawn extends DawnContext:
	var on_rules := Callable()
	var on_stands := Callable()
	var on_note := Callable()

	## Overrides DawnContext.rules.
	func rules() -> StreetInvalidation:
		if _rules == null:
			_rules = Rules.over(super())
			on_rules.call(self, _rules)
		return _rules

	## Overrides DawnContext.keeps_the_routes.
	func keeps_the_routes(plan: EventPlan) -> bool:
		var none: Array[EventPlan] = []
		var is_off := _route_ground_rule().allows(plan, _map.world_to_tile(plan.placed_at()), none, none)
		var keeps := super(plan)
		on_stands.call(plan, is_off, keeps)
		return keeps

	## Overrides DawnContext.note.
	func note(kind: String, text: String) -> void:
		super(kind, text)
		on_note.call(kind, text)
