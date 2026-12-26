extends RefCounted
## **What shuts a sidewalk shuts it, and what leaves her a lane leaves one**, for every body the day stands on one:
## on a street running up the screen and on one running across it, on both sidewalks, on the game's streets and on the
## widths the player chose (`Lattices.the_players_streets()`).
##
## **Why it combines modules**: the rows say what they are placed for (`EventScheduler.role_for()`), the seals say what
## they stand (`SealPlanner`), the stance says where a body stands (`BodyStance`), the physics engine says whether she
## gets past it and the dawn says whether the sidewalk is walked (`RouteSidewalkRule`). Each is right by itself while
## two of them disagree, which is how a van she could squeeze by was read as a wall. Which rows are asked is the rules'
## answer and never a list here.
##
## Her real body is walked at them: the rig of `scenes/player/stroller.tscn` swept against the live event's collision
## body, between two walls on the lines a sidewalk ends at, the houses and the curb.

const STROLLER := preload("res://scenes/player/stroller.tscn")
## She fits through a strip this wide.
const HER_WIDTH := 28.0
## How far before a body she sets off, past what any of them reaches along its street, and how far past it she has to
## come.
const RUN_UP := 150.0
## Her step, and how far apart the lines are that she is walked along.
const STEP := 4.0
const LINES_APART := 4.0

## The rows as each lattice builds them.
var _rows_on := {}

func run(t: TestRunner) -> void:
	_test_every_row_loads_on_the_players_streets(t)
	_test_every_row_that_is_a_wall_by_its_body_shuts_its_sidewalk(t)
	_test_every_soft_seal_shuts_both_sidewalks(t)
	_test_a_soft_seal_stands_nothing_where_it_has_no_picture(t)
	_test_a_stall_in_an_alleys_mouth_shuts_the_alley(t)
	_test_every_hard_seal_shuts_its_street_by_all_its_bodies_together(t)
	_test_the_days_flood_goes_through_no_row_of_wrecks(t)
	_test_a_regions_wall_and_its_door_shut_both_sidewalks(t)
	_test_a_row_that_says_it_leaves_a_lane_leaves_one(t)
	_test_the_crash_leaves_each_sidewalk_a_lane(t)
	_test_a_person_who_leaves_a_strip_shuts_his_sidewalk_by_his_noise(t)
	_test_the_dawn_reads_a_silent_body_where_it_stands(t)
	_test_the_cones_beside_the_repair_van_are_on_the_road(t)
	_test_the_truck_backed_into_a_house_reaches_the_curb(t)
	_test_a_row_outside_its_bounds_is_refused(t)

func _lattices() -> Array[StreetLattice]:
	return [Lattices.game(), Lattices.the_players_streets()]

func _rows(lattice: StreetLattice) -> EventCatalogue:
	if not _rows_on.has(lattice):
		_rows_on[lattice] = EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice)
	var rows: EventCatalogue = _rows_on[lattice]
	return rows

## Every row a day stands still on a sidewalk as a body she cannot walk through.
func _standing_rows(rows: EventCatalogue) -> Array[EventDef]:
	var found: Array[EventDef] = []
	for row in CatalogueRows.of(rows):
		if row.has_a_body() and not row.moves() and row.stands_on(GameEnums.TileType.SIDEWALK):
			found.append(row)
	return found

func _name(segment: StreetNetwork.Segment, high: bool) -> String:
	return "the %s sidewalk of a street running %s, %.0fpx wide" % [
			("south" if high else "north") if segment.horizontal else ("east" if high else "west"),
			"across" if segment.horizontal else "up", segment.section().sidewalk_px()]

## `row` put by itself in the middle of `segment`'s block, on the tile against the curb of one of its sidewalks or, for
## a row that wants the building's side, on the tile against the houses.
func _placed(map: CityMap, segment: StreetNetwork.Segment, row: EventDef, high: bool) -> EventPlan:
	var street := segment.section()
	var across := street.curb_lanes()[1 if high else 0]
	if row.sidewalk_lane() == EventDef.Pavement.AGAINST_THE_BUILDING:
		across = street.width() - 1 if high else 0
	var rect := segment.tile_rect()
	var tile := rect.position + (Vector2i(rect.size.x / 2, across) if segment.horizontal
			else Vector2i(across, rect.size.y / 2))
	var plan := EventPlan.new(row, map.tile_to_world(tile))
	PlanBuilder.park_along(map, plan)
	return plan

## `row` put once on one sidewalk of `segment`'s block, and once as every vehicle it may be, on the tile nearest the
## middle of the block that makes it that one.
func _one_of_each(map: CityMap, segment: StreetNetwork.Segment, row: EventDef, high: bool) -> Array[EventPlan]:
	var middle := _placed(map, segment, row, high)
	var found: Array[EventPlan] = [middle]
	var seen: Array = [middle.row().body().vehicles()]
	var along := Vector2i.RIGHT if segment.horizontal else Vector2i.DOWN
	var tile := map.world_to_tile(middle.placed_at())
	for off: int in [1, -1, 2, -2, 3, -3]:
		var plan := EventPlan.new(row, map.tile_to_world(tile + along * off))
		PlanBuilder.park_along(map, plan)
		if not plan.row().body().vehicles() in seen:
			seen.append(plan.row().body().vehicles())
			found.append(plan)
	return found

## The low and the high edge of one sidewalk, in px from its street's low edge.
func _edges(segment: StreetNetwork.Segment, high: bool) -> Vector2:
	var street := segment.section()
	var low := street.px_of(street.road_end()) if high else 0.0
	return Vector2(low, low + street.sidewalk_px())

## **The widest strip between `from` and `to` across the street that no solid piece of `plans` covers**, in px.
func _widest_strip(map: CityMap, segment: StreetNetwork.Segment, plans: Array[EventPlan], from: float,
		to: float) -> float:
	var reaches := SpanningStreets.pieces_of(map, segment, plans)
	reaches.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x - a.y < b.x - b.y)
	var covered_to := from
	var widest := 0.0
	for reach in reaches:
		widest = maxf(widest, minf(reach.x - reach.y, to) - covered_to)
		covered_to = maxf(covered_to, reach.x + reach.y)
	return maxf(widest, to - covered_to)

## **The line across the street she gets past `plans` along**, in px from its low edge, walked at them along every line
## her body fits on between `from` and `to`, sliding along what stops her; or `-1.0` where none gets her past. The two
## edges are walls to her.
func _line_past(t: TestRunner, map: CityMap, segment: StreetNetwork.Segment, plans: Array[EventPlan], from: float,
		to: float) -> float:
	return _line_past_on(t, map, map.tile_rect_to_world(segment.tile_rect()).position, segment.horizontal, plans, from, to)

## `_line_past()` along any strip that runs across the screen (`horizontal`) or up it, `corner` its upper left end.
func _line_past_on(t: TestRunner, map: CityMap, corner: Vector2, horizontal: bool, plans: Array[EventPlan], from: float,
		to: float) -> float:
	var holder := Node2D.new()
	t.add_child(holder)
	for plan in plans:
		var instance := EventInstance.new()
		instance.setup(plan.row(), plan.placed_at(), PackedVector2Array(), plan.faces(),
				EventSurroundings.new().reading(_rows(map.lattice())).on(map))
		holder.add_child(instance)
	var along := Vector2.RIGHT if horizontal else Vector2.DOWN
	var across := Vector2.DOWN if horizontal else Vector2.RIGHT
	var middle := corner + along * (BodyStance.of_plan(map, plans[0]).center() - corner).dot(along)
	for edge: Array in [[from, -1.0], [to, 1.0]]:
		var at: float = edge[0]
		var outward: float = edge[1]
		_wall(holder, middle + across * (at + outward * 10.0), along * (RUN_UP + 60.0) + across * 10.0)
	var her: Stroller = STROLLER.instantiate()
	holder.add_child(her)
	her.set_physics_process(false)
	var pram := her.get_node("PramCollisionShape2D") as CollisionShape2D
	pram.position = along * Tuning.PLAYER_BODY_RADIUS
	var past := -1.0
	var line := from + Tuning.PLAYER_BODY_RADIUS
	while line <= to - Tuning.PLAYER_BODY_RADIUS and past < 0.0:
		her.global_position = middle + across * line - along * RUN_UP
		for _step in int(2.5 * RUN_UP / STEP):
			var hit := her.move_and_collide(along * STEP)
			if hit != null:
				her.move_and_collide(hit.get_remainder().slide(hit.get_normal()))
		if (her.global_position - middle).dot(along) > RUN_UP - 2.0 * Tuning.PLAYER_BODY_RADIUS:
			past = line
		line += LINES_APART
	holder.free()
	return past

## A wall `half` px either way round `at`.
func _wall(holder: Node2D, at: Vector2, half: Vector2) -> void:
	var body := StaticBody2D.new()
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = half * 2.0
	collision.shape = shape
	body.add_child(collision)
	body.position = at
	holder.add_child(body)

## A corridor whose routes run along one sidewalk of one street and nowhere else.
class _OneSidewalk extends Corridor:
	var _walked: Array = []

	func _init(map: CityMap, segment: StreetNetwork.Segment, high: bool) -> void:
		var band := map.lattice().sidewalk_bands(segment.tile_rect(), segment.horizontal)[1 if high else 0]
		_walked = [[segment, band, map.tile_rect_to_world(band)]]

	## Overrides Corridor.walked_sidewalks.
	func walked_sidewalks(_map: CityMap) -> Array:
		return _walked

## Whether the dawn reads one sidewalk of `segment` as shut by the bodies of `plans`: with her route along it, the rule
## that keeps her routes' sidewalks open refuses one of them among the others.
func _the_dawn_reads_it_shut(map: CityMap, segment: StreetNetwork.Segment, plans: Array[EventPlan], high: bool) -> bool:
	var rule := RouteSidewalkRule.new(map, _OneSidewalk.new(map, segment, high))
	for plan in plans:
		if not rule.allows(plan, map.world_to_tile(plan.placed_at()), plans, plans):
			return true
	return false

## Checks one sidewalk against the bodies of `plans`: `shut` by the strip they leave, by her walk and by the dawn, or
## open by all three.
func _check(t: TestRunner, map: CityMap, segment: StreetNetwork.Segment, plans: Array[EventPlan], high: bool,
		shut: bool, what: String) -> void:
	var edges := _edges(segment, high)
	var name := "%s on %s" % [what, _name(segment, high)]
	var strip := _widest_strip(map, segment, plans, edges.x, edges.y)
	t.check((strip < HER_WIDTH) == shut,
			"%s leaves a strip of %.1fpx, where she fits through %.0f" % [name, strip, HER_WIDTH])
	var line := _line_past(t, map, segment, plans, edges.x, edges.y)
	t.check((line < 0.0) == shut, "%s: she %s" % [name, "gets past nowhere" if line < 0.0
			else "gets past %.0fpx from the sidewalk's low edge" % (line - edges.x)])
	t.check(_the_dawn_reads_it_shut(map, segment, plans, high) == shut,
			"%s: the dawn reads it %s" % [name, "open" if shut else "shut"])

## `EventCatalogue` checks every row as it is built (`EventDef.validate()`), and a row refused on a street the game is
## given is an error in the log and no failure of its own.
func _test_every_row_loads_on_the_players_streets(t: TestRunner) -> void:
	for lattice in _lattices():
		var refused: Array[String] = []
		for row in CatalogueRows.of(_rows(lattice)):
			if SidewalkStance.refusal_of(row) != "":
				refused.append("%s %s" % [row.id(), SidewalkStance.refusal_of(row)])
		t.check(refused.is_empty(), "every row may stand on a sidewalk of %.0f and %.0fpx as it does (%s)"
				% [lattice.up().sidewalk_px(), lattice.across().sidewalk_px(), "; ".join(refused)])

## **Every row the scheduler keeps off her routes' sidewalks that is an object or a vehicle** is a wall by what stands
## there: no strip beside it, no line past it, shut in the dawn's reading.
func _test_every_row_that_is_a_wall_by_its_body_shuts_its_sidewalk(t: TestRunner) -> void:
	for lattice in _lattices():
		var map := SpanningStreets.map_of(lattice)
		var asked := 0
		for row in _standing_rows(_rows(lattice)):
			if row.body().is_somebody() \
					or EventScheduler.role_for(row, row.own_first_day()) != GameEnums.BlockerRole.WALL:
				continue
			asked += 1
			var stood: Dictionary[StringName, bool] = {}
			for horizontal: bool in [false, true]:
				var segment := SpanningStreets.street_of(lattice, horizontal)
				# What backs into a wall is put against the east and west walls alone.
				if horizontal and row.sidewalk_lane() == EventDef.Pavement.AGAINST_THE_BUILDING:
					continue
				for high: bool in [false, true]:
					for plan in _one_of_each(map, segment, row, high):
						var name := row.id()
						for vehicle in plan.row().body().vehicles():
							name += " as a " + vehicle
							stood[vehicle] = true
						_check(t, map, segment, [plan], high, true, name)
			t.check(stood.size() == row.body().vehicles().size(), "%s was asked as each vehicle it may be (%s of %s)"
					% [row.id(), stood.keys(), row.body().vehicles()])
		t.check(asked >= 5, "the catalogue has walls of objects and vehicles to ask (%d)" % asked)

## **A market stall in an alley's mouth shuts the alley**: at both ends of an alley running up the screen and of one running
## across it, in a real city, she gets past it along no line between the two houses.
func _test_a_stall_in_an_alleys_mouth_shuts_the_alley(t: TestRunner) -> void:
	var map := CityGenerator.generate(4242, Lattices.game())
	var stall := SealPlanner.sealed_variant(_rows(map.lattice()).by_id("market_stall"), false)
	var asked := {}
	for rect in map.alley_lots():
		var vertical := rect.size.x < rect.size.y
		if asked.has(vertical):
			continue
		asked[vertical] = true
		var alley := map.tile_rect_to_world(rect)
		var width := alley.size.x if vertical else alley.size.y
		for at_start: bool in [true, false]:
			var wall := SealPlanner.alley_mouth_wall(map, rect, vertical, at_start, stall, [] as Array[EventPlan])
			var name := "the %s end of an alley running %s, %.0fpx wide" % ["first" if at_start else "last",
					"up" if vertical else "across", width]
			var box := wall.shut_ground().box()
			t.check(is_equal_approx(box.size.x if vertical else box.size.y, width), "a stall is as wide as %s" % name)
			t.check(_line_past_on(t, map, alley.position, not vertical, [wall], 0.0, width) < 0.0,
					"she gets past a stall nowhere at %s" % name)
	t.check(asked.size() == 2, "the city has alleys of both kinds (%s)" % [asked.keys()])

## **Both bodies of every soft seal**, as the day's pass stands them.
func _test_every_soft_seal_shuts_both_sidewalks(t: TestRunner) -> void:
	for lattice in _lattices():
		var map := SpanningStreets.map_of(lattice)
		var asked := 0
		for candidate in SealPlanner.candidates():
			if candidate.strength != SealPlanner.Strength.SOFT:
				continue
			asked += 1
			for horizontal: bool in [false, true]:
				var segment := SpanningStreets.street_of(lattice, horizontal)
				var bodies := _seal(map, segment, candidate)
				t.check(bodies.size() == 2, "%s stands a body on each sidewalk (%d)" % [candidate.id, bodies.size()])
				for high: bool in [false, true]:
					_check(t, map, segment, [bodies[1 if high else 0]], high, true, candidate.id)
		t.check(asked > 0, "there were soft seals to ask (%d)" % asked)

## Of what fills a sidewalk (`SidewalkFilling`), a seal puts nothing on a sidewalk it has no picture for: the scaffold is
## never on the lower sidewalk of a street running across, where no front shows for it to stand against (inbox #2752 in
## calm-gecko).
func _test_a_soft_seal_stands_nothing_where_it_has_no_picture(t: TestRunner) -> void:
	for lattice in _lattices():
		var map := SpanningStreets.map_of(lattice)
		for candidate in SealPlanner.candidates():
			if candidate.strength != SealPlanner.Strength.SOFT:
				continue
			for horizontal: bool in [false, true]:
				for plan in _seal(map, SpanningStreets.street_of(lattice, horizontal), candidate):
					var fills := plan.row().body().fills_as()
					if fills != &"":
						t.check(SidewalkFilling.of(fills).stands_at(BodyStance.of_plan(map, plan).sidewalk_place()),
								"%s stands on a sidewalk it has a picture for" % plan.row().id())

func _seal(map: CityMap, segment: StreetNetwork.Segment, candidate: SealPlanner.Candidate) -> Array[EventPlan]:
	return SealPlanner.seal_street(_rows(map.lattice()), map, segment, candidate, RouteSource.new(), {},
			[] as Array[Vector2i], false).bodies()

## The day's hard seals and the escape's craters, which the day's list does not hold, but for the one solid in pieces,
## whose gaps its picture shows.
func _hard_seals(rows: EventCatalogue, in_pieces: bool) -> Array[SealPlanner.Candidate]:
	var craters := SealPlanner.Candidate.new()
	craters.id = "the escape's craters"
	craters.strength = SealPlanner.Strength.HARD
	craters.def_ids = ["impact_crater"]
	var found: Array[SealPlanner.Candidate] = []
	var all := SealPlanner.candidates()
	all.append(craters)
	for candidate in all:
		if candidate.strength == SealPlanner.Strength.HARD \
				and rows.by_id(candidate.def_ids[0]).body().declared_pieces().is_empty() != in_pieces:
			found.append(candidate)
	return found

## **A hard seal is measured by all its bodies together**, from the houses to the houses: one of a row of wrecks leaves
## room on either side of it, and the row of them none.
func _test_every_hard_seal_shuts_its_street_by_all_its_bodies_together(t: TestRunner) -> void:
	for lattice in _lattices():
		var map := SpanningStreets.map_of(lattice)
		var seals := _hard_seals(_rows(lattice), false)
		t.check(seals.size() >= 5, "there were hard seals to ask (%d)" % seals.size())
		for candidate in seals:
			for horizontal: bool in [false, true]:
				var segment := SpanningStreets.street_of(lattice, horizontal)
				var bodies := _seal(map, segment, candidate)
				var width := segment.section().width_px()
				var name := "%s on a street of %.0fpx running %s (%d bodies)" % [candidate.id, width,
						"across" if horizontal else "up", bodies.size()]
				var strip := _widest_strip(map, segment, bodies, 0.0, width)
				t.check(strip < HER_WIDTH, "%s leaves a strip of %.1fpx" % [name, strip])
				var line := _line_past(t, map, segment, bodies, 0.0, width)
				t.check(line < 0.0, "%s: she gets past %.0fpx from its low edge" % [name, line])
				for high: bool in [false, true]:
					t.check(_the_dawn_reads_it_shut(map, segment, bodies, high),
							"%s: the dawn reads %s open" % [name, _name(segment, high)])
				var open := _open_to_the_flood(map, segment, bodies)
				t.check(open.is_empty(), "%s: the day's flood goes through it at %s" % [name, open])

## The tiles of the line across `segment` that `bodies` stand on which the day's flood finds open.
func _open_to_the_flood(map: CityMap, segment: StreetNetwork.Segment, bodies: Array[EventPlan]) -> Array[Vector2i]:
	var blocked := EventScheduler.blocked_by(map, bodies)
	var line_of_it := map.world_to_tile(bodies[0].placed_at())
	var open: Array[Vector2i] = []
	for tile in map.rect_tiles(segment.tile_rect()):
		if (tile.x == line_of_it.x if segment.horizontal else tile.y == line_of_it.y) and not blocked.has(tile):
			open.append(tile)
	return open

## **The day's flood goes through no row of wrecks, on tiles that fall between two of their circles**: a road of three
## tiles of 32 px between sidewalks of 72, where the middle of the second road tile lies on a wreck and in no circle of
## the row's `obstructs_within()`. The game's own streets have no such tile, so they cannot hold it.
func _test_the_days_flood_goes_through_no_row_of_wrecks(t: TestRunner) -> void:
	var lattice := Lattices.of(10, 2, 3, 3, 72, 96, 72, 96)
	var map := SpanningStreets.map_of(lattice)
	var segment := SpanningStreets.street_of(lattice, true)
	var bodies := _seal(map, segment, SealPlanner.candidate_named("burnt_out_car_seal"))
	var between := 0
	for tile in map.rect_tiles(segment.tile_rect()):
		var at := map.tile_to_world(tile)
		if tile.x == map.world_to_tile(bodies[0].placed_at()).x and bodies.all(func(body: EventPlan) -> bool:
				return body.body_at().distance_to(at) > body.blocking_radius()):
			between += 1
	t.check(between > 0, "a tile's middle falls between the wrecks' circles (%d)" % between)
	var open := _open_to_the_flood(map, segment, bodies)
	t.check(open.is_empty(), "the day's flood goes through the row at %s" % [open])

## **The three bodies of a region's wall and the two huts of its door**, one on the middle of each sidewalk.
func _test_a_regions_wall_and_its_door_shut_both_sidewalks(t: TestRunner) -> void:
	for lattice in _lattices():
		var map := SpanningStreets.map_of(lattice)
		var hut := SealPlanner.sealed_variant(_rows(lattice).by_id("checkpoint_hut"), true)
		for horizontal: bool in [false, true]:
			var segment := SpanningStreets.street_of(lattice, horizontal)
			var wall := SealPlanner.place_hard_on(_rows(lattice), map, segment, "roadblock", true)
			t.check(wall.size() == 3, "a region's wall is three bodies (%d)" % wall.size())
			for high: bool in [false, true]:
				var body := wall[2 if high else 0]
				_check(t, map, segment, [body], high, true, "a region's wall")
				_check(t, map, segment, [EventPlan.new(hut, body.placed_at())], high, true, "a door's hut")

## **The other way round**: a row that says it leaves her a lane on purpose (`EventDef.leaves_a_lane()`) leaves one she
## walks through and the dawn reads as open.
func _test_a_row_that_says_it_leaves_a_lane_leaves_one(t: TestRunner) -> void:
	for lattice in _lattices():
		var map := SpanningStreets.map_of(lattice)
		var asked := 0
		for row in _standing_rows(_rows(lattice)):
			if not row.leaves_a_lane():
				continue
			asked += 1
			t.check(EventScheduler.role_for(row, row.own_first_day()) == GameEnums.BlockerRole.FRICTION,
					"%s leaves her a lane and is friction" % row.id())
			for horizontal: bool in [false, true]:
				var segment := SpanningStreets.street_of(lattice, horizontal)
				for high: bool in [false, true]:
					_check(t, map, segment, [_placed(map, segment, row, high)], high, false, row.id())
		t.check(asked == 2, "the food cart and the poster crew leave her a lane (%d)" % asked)

## **The crash leaves each sidewalk a lane**: its two cars stand on the road, and the gaps its picture shows are open.
func _test_the_crash_leaves_each_sidewalk_a_lane(t: TestRunner) -> void:
	for lattice in _lattices():
		var map := SpanningStreets.map_of(lattice)
		var seals := _hard_seals(_rows(lattice), true)
		t.check(seals.size() == 1, "one hard seal is solid in pieces (%d)" % seals.size())
		for candidate in seals:
			for horizontal: bool in [false, true]:
				var segment := SpanningStreets.street_of(lattice, horizontal)
				for high: bool in [false, true]:
					var edges := _edges(segment, high)
					var bodies := _seal(map, segment, candidate)
					var strip := _widest_strip(map, segment, bodies, edges.x, edges.y)
					t.check(strip >= HER_WIDTH and _line_past(t, map, segment, bodies, edges.x, edges.y) >= 0.0,
							"the crash leaves her %.1fpx of %s" % [strip, _name(segment, high)])

## **A person who leaves her a strip is a wall by his noise or leaves a lane on purpose**: the man with the leaf blower
## is 22px wide in the middle of his sidewalk, and what keeps her off it is what he charges for.
func _test_a_person_who_leaves_a_strip_shuts_his_sidewalk_by_his_noise(t: TestRunner) -> void:
	for lattice in _lattices():
		var asked := 0
		for row in _standing_rows(_rows(lattice)):
			if not row.body().is_somebody() or row.leaves_a_lane():
				continue
			asked += 1
			t.check(row.reaches_the_far_lane()
					and EventScheduler.role_for(row, row.own_first_day()) == GameEnums.BlockerRole.WALL,
					"%s is a wall by what it charges for (%.0fpx of line)" % [row.id(), row.line_reach()])
		t.check(asked > 0, "there was a person standing on a sidewalk to ask (%d)" % asked)

## **The dawn reads a body where it stands and not on the tile it was put on**: a silent box 48px across in the middle of
## a sidewalk of 80px leaves 16px on each side. From the middle of its tile it would reach 38px with her beside it, under
## the 40 to the next tile's middle, and nothing it charges for speaks for it.
func _test_the_dawn_reads_a_silent_body_where_it_stands(t: TestRunner) -> void:
	var map := SpanningStreets.map_of(Lattices.the_players_streets())
	var segment := SpanningStreets.street_of(map.lattice(), false)
	var box := _drafted(24.0, EventDef.Pavement.ANY, false, BodySpec.Lie.AS_IT_FACES)
	for high: bool in [false, true]:
		_check(t, map, segment, [_placed(map, segment, box, high)], high, true, "a silent box")

## **The repair van's cones are solid to her on the road along its street side**, from the curb out, and the lane they
## stand at the edge of stays the cars' (inbox #2572 in frosty-elk).
func _test_the_cones_beside_the_repair_van_are_on_the_road(t: TestRunner) -> void:
	for lattice in _lattices():
		var map := SpanningStreets.map_of(lattice)
		for horizontal: bool in [false, true]:
			var segment := SpanningStreets.street_of(lattice, horizontal)
			for high: bool in [false, true]:
				var name := "the cones beside %s" % _name(segment, high)
				var pieces := BodyStance.of_plan(map, _placed(map, segment, _rows(lattice).by_id("repair_van"), high)).pieces()
				t.check(pieces.size() == 2, "%s are a body of their own (%d)" % [name, pieces.size()])
				if pieces.size() != 2:
					continue
				var cones := pieces[1]
				var deep := (Vector2.DOWN if horizontal else Vector2.RIGHT) * cones.ground_shape().rect_half_extents().y
				var onto_the_road := deep if not high else -deep
				t.check(map.is_carriageway(map.world_to_tile(cones.center() + onto_the_road))
						and not map.is_carriageway(map.world_to_tile(cones.center() - onto_the_road * 1.2)),
						"%s begin at the curb and stand on the road" % name)
				var lanes := ShutLanes.new(lattice)
				cones.shut_lanes(lanes)
				t.check(cones.tiles().is_empty() and lanes.up().is_empty() and lanes.across().is_empty(),
						"%s leave their lane to the cars" % name)

## **The truck backed into a house is solid from the houses to the curb**, its nose no further, and she is inside the
## radius that ends the day before she touches its side.
func _test_the_truck_backed_into_a_house_reaches_the_curb(t: TestRunner) -> void:
	for lattice in _lattices():
		var map := SpanningStreets.map_of(lattice)
		var segment := SpanningStreets.street_of(lattice, false)
		for high: bool in [false, true]:
			var row := _rows(lattice).by_id("reversing_lorry")
			var stance := BodyStance.of_plan(map, _placed(map, segment, row, high))
			var piece := stance.pieces()[0]
			var half := piece.ground_shape().rect_half_extents()
			var edges := _edges(segment, high) \
					+ Vector2.ONE * map.tile_rect_to_world(segment.tile_rect()).position.x
			t.check(is_equal_approx(piece.center().x - half.x, edges.x) and is_equal_approx(piece.center().x + half.x, edges.y),
					"the truck on %s is solid from house to curb (%.1f to %.1f, %s)"
					% [_name(segment, high), piece.center().x - half.x, piece.center().x + half.x, edges])
			t.check(half.y + Tuning.PLAYER_BODY_RADIUS < row.lethal_reach(), "and it ends the day before she touches its side")

## **A row that stands outside its bounds is refused on load** (`SidewalkStance.refusal_of()`, which `EventDef.validate()`
## asks): each a row the catalogue could be given by a change of one number or one word, with what is refused worked out by hand
## on the game's sidewalks, 80px on a street running up and 72px on one running across, in two tiles each, and beside it the
## row a little wider or narrower that is not.
func _test_a_row_outside_its_bounds_is_refused(t: TestRunner) -> void:
	var parked := EventDef.Pavement.PARKED
	var at_the_kerb := EventDef.Pavement.AT_THE_KERB
	var building := EventDef.Pavement.AGAINST_THE_BUILDING
	var any := EventDef.Pavement.ANY
	# What it is, half of how wide, the lane it wants, whether it says it leaves her one, whether it is refused.
	for case: Array in [
		# On a street running up, (80 - 2 * 3) / 2 = 37 on each side, and (80 - 2 * 13) / 2 is 27 on each.
		["a pole parked on its sidewalk", 3.0, parked, false, true],
		["a narrow cart parked on its sidewalk", 13.0, parked, false, false],
		# From the middle of the curb's tile, 54px into a sidewalk of 72: 54 - 19 = 35, and 54 - 27 = 27.
		["a cart at the curb that does not say it leaves a lane", 19.0, at_the_kerb, false, true],
		["the same cart saying so", 19.0, at_the_kerb, true, false],
		["a van at the curb that says it leaves one", 27.0, at_the_kerb, true, true],
		# Backed no further than leaves 27 at its nose: 80 - 27 - 2 * 13 = 27 behind it on a street running up.
		["a crate against the houses", 13.0, building, false, false],
		# From the middle of the tile along the houses, 18px into a sidewalk of 72: 72 - 18 - 13 = 41, and 72 - 18 - 28 = 26.
		["the same crate that says it leaves a lane, and leaves 41", 13.0, building, true, false],
		["a crate against the houses that says so and leaves 26", 28.0, building, true, true],
		["a box in the middle", 3.0, any, false, true],
		["a stall in the middle", 24.0, any, false, false],
	]:
		var row := _drafted(case[1], case[2], case[3], BodySpec.Lie.AS_IT_FACES)
		var refusal := SidewalkStance.refusal_of(row)
		t.check((refusal != "") == bool(case[4]), "%s is %s (%s)"
				% [case[0], "refused" if refusal != "" else "let stand", refusal])
	var unparked := _drafted(22.0, any, false, BodySpec.Lie.PARKED_ALONG)
	t.check(SidewalkStance.refusal_of(unparked) != "",
			"a vehicle parked along its street that does not stand as one is refused")
	var widened := _drafted(22.0, parked, false, BodySpec.Lie.PARKED_ALONG)
	t.check(SidewalkStance.refusal_of(widened) == "",
			"and one that does is let stand (%s)" % SidewalkStance.refusal_of(widened))

## A silent body `half` px round that stands on a sidewalk in the lane `lane`.
func _drafted(half: float, lane: EventDef.Pavement, leaves_a_lane: bool, lies: BodySpec.Lie) -> EventDef:
	var draft := EventDraft.new("drafted", Lattices.game())
	var body := BodySpec.solid(GroundShape.point(half)).walked_round().parked()
	draft.body(body.parked_along_its_street() if lies == BodySpec.Lie.PARKED_ALONG else body)
	draft.ground([GameEnums.TileType.SIDEWALK] as Array[int])
	draft.in_the_lane(lane)
	if leaves_a_lane:
		draft.leaves_a_lane()
	return draft.build()
