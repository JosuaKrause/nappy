extends RefCounted
## The old game's own judge, builder and dawn, each doing what its class does and saying what it was asked and what it
## answered. `dawns.gd` stands them where the day planner has the game's own.


## The day's rules (`StreetInvalidation`), the game's own list of them inside.
class Judge extends StreetInvalidation:
	var number := 0
	var on_asked := Callable()
	var on_lines := Callable()
	var on_quiet := Callable()
	var refused_by := ""
	## The microseconds all questions of all judges took, for a line on the screen: no two runs have the same.
	static var took := 0

	## Takes over everything `made` holds: the rules are those the game put together.
	static func over(made: StreetInvalidation) -> Judge:
		var judge := Judge.new(made._map, null, [] as Array[Rect2], PackedVector2Array(), null, null, true, made._boxes, made._ground)
		judge._corridor = made._corridor
		judge._rules = made._rules
		judge._line_rule = made._line_rule
		judge._way_rule = made._way_rule
		return judge

	## Overrides StreetInvalidation.begin_room. The ask is finished at once: it answers the same whenever it is taken on.
	func begin_room(candidate: EventPlan, role: GameEnums.BlockerRole, tile: Vector2i, placed: Array[EventPlan],
			around: Array[EventPlan]) -> RoomAsk:
		refused_by = ""
		var from := Time.get_ticks_usec()
		var ask := super(candidate, role, tile, placed, around)
		ask.finish()
		took += Time.get_ticks_usec() - from
		on_asked.call(self, candidate, role, tile, placed, around, ask)
		return ask

	## Overrides StreetInvalidation._count_a_refusal.
	func _count_a_refusal(rule: StreetRule) -> void:
		var script: Script = rule.get_script()
		refused_by = String(script.get_global_name())

	## Overrides StreetInvalidation.keeps_her_lines.
	func keeps_her_lines(candidate: EventPlan, around: Array[EventPlan]) -> bool:
		var kept := super(candidate, around)
		on_lines.call(self, candidate, around, kept)
		return kept

	## Overrides StreetInvalidation.keep_quiet.
	func keep_quiet(ground: Array[Rect2]) -> void:
		super(ground)
		on_quiet.call(self, ground)


## The builder of a day's plans.
class Builder extends PlanBuilder:
	var on_built := Callable()

	static func over(made: PlanBuilder, told: Callable) -> Builder:
		var builder := Builder.new(made._map, made._walks_as, made._room_among, made._boxes)
		builder._passes_todays_bodies = made._passes_todays_bodies
		builder.on_built = told
		return builder

	## Overrides PlanBuilder.without_todays_bodies.
	func without_todays_bodies() -> PlanBuilder:
		return Builder.over(super(), on_built)

	## Overrides PlanBuilder.build.
	func build(def: EventDef, tile: Vector2i, rng: RandomNumberGenerator, within := Rect2i()) -> EventPlan:
		var first: int = rng.state if rng != null else 0
		var made := super(def, tile, rng, within)
		on_built.call(def, tile, within, _passes_todays_bodies, rng, first, made)
		return made


## The dawn of a day, its two judges listened to.
class Dawn extends DawnContext:
	var on_made := Callable()

	## Overrides DawnContext.rules.
	func rules() -> StreetInvalidation:
		if _rules == null:
			_rules = Judge.over(super())
			on_made.call(_rules, self, true)
		return _rules

	## Overrides DawnContext._her_lines.
	func _her_lines() -> StreetInvalidation:
		if _line_judge == null:
			_line_judge = Judge.over(super())
			on_made.call(_line_judge, self, false)
		return _line_judge
