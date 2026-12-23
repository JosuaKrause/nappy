extends RefCounted
## `EventPlan`, one placed event: what it says about itself to whoever reads the day,
## checked here once on rows built by hand, with no city generated and no day planned. A region
## door's bodies are made the way `RegionPlanner` makes them, the row its sealed variant and the
## body stood as a door (`EventPlan.stand_as_a_door()`); the region wall's own body is the
## `roadblock` the wall stands, which is not a door.

func run(t: TestRunner) -> void:
	_test_a_door_body_is_never_against_the_line(t)
	_test_a_door_body_never_blocks_the_way(t)
	_test_the_wall_s_body_says_so(t)
	_test_what_stands_clear_of_it(t)
	_test_the_ground_it_shuts(t)
	_test_which_plans_are_fixed_parts(t)
	_test_a_walker_is_held_at_the_hut_and_never_at_the_boom(t)
	_test_what_its_field_reaches(t)
	_test_what_it_says_of_its_live_event_is_its_handles_answer(t)
	_test_where_its_body_stands(t)
	_test_a_plan_moved_to_another_street_is_the_row_for_that_street(t)
	_test_a_plan_stands_where_a_candidate_was_judged(t)
	_test_a_plan_turns_to_face(t)
	_test_the_box_round_what_it_measures_from(t)
	_test_the_box_a_reach_touches_is_inside(t)
	_test_the_reach_box_starts_where_the_body_stands(t)
	_test_where_it_is_loud(t)

## A body of the row `id` as the region planner stands it, at `at`.
func _sealed(id: String, at := Vector2(320, 320)) -> EventPlan:
	return EventPlan.new(SealPlanner.sealed_variant(Shipped.rows().by_id(id), true),
			at)

## A region door's body: `id` stood as a door.
func _door(id: String) -> EventPlan:
	var body := _sealed(id)
	body.stand_as_a_door()
	return body

func _test_a_door_body_is_never_against_the_line(t: TestRunner) -> void:
	for id: String in ["checkpoint_hut", "checkpoint_gate", "checkpoint_post"]:
		var door := _door(id)
		t.check(door.is_door(), "a %s the region planner stands at a door is a door" % id)
		t.check(not door.counts_against_the_line(),
				"and the zero-cost line never has to get past it: a door costs by design (%s)" % id)
	var wall := _sealed("roadblock")
	t.check(not wall.is_door(), "the region wall's own body is not a door")
	t.check(wall.counts_against_the_line(), "and it still counts against the line")
	var unplaced := EventPlan.new(Shipped.rows().by_id("roadblock"), Vector2.INF)
	t.check(not unplaced.counts_against_the_line(),
			"a row not yet placed stands nowhere, so it counts against nothing")

func _test_a_door_body_never_blocks_the_way(t: TestRunner) -> void:
	for id: String in ["checkpoint_hut", "checkpoint_gate", "checkpoint_post"]:
		t.check(not _door(id).obstructs(),
				"a %s stood at a door is a crossing she walks through, not a block" % id)
	t.check(_sealed("roadblock").obstructs(), "while the region wall's own body blocks the way")
	t.check(not EventPlan.new(Shipped.rows().by_id("roadblock"),
			Vector2.INF).obstructs(), "and a row not yet placed blocks nothing")

func _test_the_wall_s_body_says_so(t: TestRunner) -> void:
	var wall := _sealed("roadblock")
	t.check(not wall.is_in_the_wall(), "a body is not the wall's until it is stood in it")
	wall.stand_in_the_wall()
	t.check(wall.is_in_the_wall() and not wall.is_door(), "and then it is, and still not a door")
	var still := EventPlan.new(Shipped.rows().by_id("roadblock"), Vector2(320, 320))
	t.check(still.stands_still() and not still.is_in_the_world(),
			"a roadblock placed at a point stands still and is not in the world yet")
	var moving := EventPlan.new(Shipped.rows().by_id("roadblock"), Vector2(320, 320),
			PackedVector2Array([Vector2(320, 320), Vector2(640, 320)]))
	t.check(not moving.stands_still(), "while a plan with a route moves")

func _test_what_stands_clear_of_it(t: TestRunner) -> void:
	var her := 14.0
	var bare := EventDraft.new("", Lattices.game()).build()
	var nothing := EventPlan.new(bare, Vector2(320, 320))
	t.check(nothing.clearance(her) == 0.0, "an event with no body and no hard fail asks no clearance")
	var silent := bare.redraft()
	silent.body(BodySpec.solid(GroundShape.point(40.0)))
	silent.field(bare.field().at_peak(0.0))
	var body_def := silent.build()
	var body := EventPlan.new(body_def, Vector2(320, 320))
	t.check(is_equal_approx(body.clearance(her), 54.0),
			"a silent body asks its own radius and her whole shape (%.0fpx)" % body.clearance(her))
	var loud := bare.redraft()
	loud.body(BodySpec.solid(GroundShape.point(40.0)))
	loud.field(bare.field().at_peak(10.0).reaching(200.0))
	var field_def := loud.build()
	var field := EventPlan.new(field_def, Vector2(320, 320))
	t.check(field.clearance(her) >= field_def.field_reach() and field.clearance(her) > 54.0,
			"a body with a field asks its field (%.0fpx)" % field.clearance(her))
	t.check(body.where_it_stands_now() == Vector2(320, 320),
			"and it stands where it was placed while it is not in the world")
	var cored := bare.redraft()
	cored.lethal(LethalSpec.at_its_core())
	cored.field(FieldSpec.of(10.0, 40.0, 46.0))
	var cored_def := cored.build()
	var catch_only := EventPlan.new(cored_def, Vector2(320, 320))
	t.check(cored_def.field_reach() - cored_def.lethal_reach() < her
			and is_equal_approx(catch_only.clearance(her), cored_def.field_reach()),
			"a catch is measured to her centre: with a field reaching less than her shape past it, "
			+ "the field is what a point has to clear (%.0fpx)" % catch_only.clearance(her))
	t.check(not nothing.keeps_ground_clear_of_it() and body.keeps_ground_clear_of_it()
			and catch_only.keeps_ground_clear_of_it(),
			"an event keeps ground clear of it by a body in the way or by ending the day")
	var kept := 0
	var free := 0
	var seen: Dictionary[String, bool] = {}
	for day in range(1, 15):
		for row in Shipped.rows().available_on(day):
			if seen.has(row.id()):
				continue
			seen[row.id()] = true
			var plan := EventPlan.new(row, Vector2(320, 320))
			t.check(plan.keeps_ground_clear_of_it() == (plan.clearance(her) > 0.0),
					"%s keeps ground clear exactly where it asks a clearance" % row.id())
			kept += int(plan.keeps_ground_clear_of_it())
			free += int(not plan.keeps_ground_clear_of_it())
	t.check(kept > 0 and free > 0, "rows of both kinds were asked (%d keep, %d do not)" % [kept, free])

## **The ground a deadly event shuts where it holds its place** (`EventDef.catch_shuts_within()`,
## asked through `blocking_radius()` and `obstructs()`): the wider of its body and its catch for a
## row that ends the day and stays where it is placed, its catch even for a pursuer waiting at its
## post, nothing for a row that moves.
func _test_the_ground_it_shuts(t: TestRunner) -> void:
	var at := Vector2(320, 320)
	var driving := EventPlan.new(Shipped.rows().by_id("abduction"), at)
	t.check(not driving.obstructs(), "a van that drives and never kills shuts no ground")
	var hunting_def := Shipped.rows().heated(Shipped.rows()
			.by_id("roadblock"),
			EventDef.HEAT_HUNTS_LEVEL)
	var hunting := EventPlan.new(hunting_def, at)
	t.check(not is_equal_approx(hunting.blocking_radius(), hunting_def.core_within())
			and is_equal_approx(hunting.blocking_radius(),
			maxf(hunting_def.obstructs_within(), hunting_def.lethal_reach())),
			"a hunting roadblock shuts the wider of its band and its guard's catch, not its field's "
			+ "core (%.0fpx of %.0fpx)" % [hunting.blocking_radius(), hunting_def.core_within()])
	var robbery_def := Shipped.rows().by_id("alley_robbery")
	var robbery := EventPlan.new(robbery_def, at)
	t.check(robbery_def.pursues() and is_equal_approx(
			robbery.blocking_radius(), robbery_def.lethal_reach()),
			"a pursuer waiting at its post shuts the ground its catch covers (%.0fpx)"
			% robbery.blocking_radius())
	var cyclist := EventPlan.new(Shipped.rows().by_id("cyclist"), at)
	t.check(cyclist.row().ends_the_day() and cyclist.row().moves()
			and cyclist.blocking_radius() == 0.0 and not cyclist.obstructs(),
			"a row that ends the day and moves shuts nothing")


## **Which plans are the city's fixed parts rather than the day's events** (`is_a_fixed_part()`,
## inbox #1185 in gentle-owl): the region wall's body, a door's, a seal, a loudspeaker mast and an ambient row,
## whose sections day 13's swap never takes; the day's cafe tables, a barricade it rolled rather than
## sealed with, and the burnt shell a fire left, which the player called a regular event, are not.
func _test_which_plans_are_fixed_parts(t: TestRunner) -> void:
	var tables := EventPlan.new(Shipped.rows().by_id("cafe_tables"), Vector2(320,
			320))
	t.check(not tables.is_a_fixed_part(), "the day's cafe tables are the day's own")
	t.check(not _sealed("barricade").is_a_fixed_part(),
			"and so is a barricade the seal planner did not stand")
	var shell := EventPlan.new(Shipped.rows().by_id("burnt_shell"), Vector2(320, 320))
	shell.make_permanent()
	t.check(not shell.is_a_fixed_part(), "and so is the burnt shell a fire left: a regular event")
	var seal := _sealed("barricade")
	seal.stand_as_a_seal()
	t.check(seal.is_a_fixed_part(), "a seal the day stood is a fixed part")
	var wall := _sealed("roadblock")
	wall.stand_in_the_wall()
	t.check(wall.is_a_fixed_part(), "and so is the region wall's body")
	t.check(_door("checkpoint_hut").is_a_fixed_part(), "and a door's")
	var mast := EventPlan.new(Shipped.rows().mast(), Vector2(320, 320))
	mast.stand_as_a_mast("a mast's site")
	t.check(mast.is_a_fixed_part(), "and a loudspeaker mast")
	var playground := EventPlan.new(Shipped.rows().by_id("playground"), Vector2(320,
			320))
	t.check(playground.is_a_fixed_part(), "and an ambient row")

## **A walker the crowd holds at a door is held at the gatehouse on its own sidewalk, like her, and
## never on the road** (PLAYTEST-58; `docs/MECHANICS.md`, "The crowd is held at the same
## gatehouses"): `Crowd` builds a walker's door hold at each door body that `detains_her()`, so of a
## door's bodies the hut on each sidewalk and the alley door's post hold a walker, and the boom over
## the road holds nobody, since what stops at it is the cars.
func _test_a_walker_is_held_at_the_hut_and_never_at_the_boom(t: TestRunner) -> void:
	t.check(_door("checkpoint_hut").detains_her() and _door("checkpoint_post").detains_her(),
			"a door's hut and an alley door's post hold a walker")
	t.check(not _door("checkpoint_gate").detains_her(), "the boom over the road holds nobody")

## **Whether its field reaches a point** (`field_reaches()`) is its live event's answer while it is
## in the world, whatever shape that field has, and false while it is not.
func _test_what_its_field_reaches(t: TestRunner) -> void:
	var plan := EventPlan.new(Shipped.rows().by_id("alley_robbery"), Vector2(320,
			320))
	var point := Vector2(500, 40)
	t.check(not plan.field_reaches(point), "a plan out of the world reaches nothing")
	var standing := FakeStanding.new()
	plan.enter_the_world(standing)
	standing.field_answer = true
	t.check(plan.field_reaches(point), "in the world it reaches where its live event says its field does")
	t.check(standing.asked == point, "and it asks its live event about the point it was given")
	standing.field_answer = false
	t.check(not plan.field_reaches(point), "and not where its live event says it does not")
	plan.leave_the_world(EventSave.new())
	standing.field_answer = true
	t.check(not plan.field_reaches(point), "and once it has left the world it reaches nothing again")

## **A plan is in the world while the handle it was told says there is a live event there**
## (`enter_the_world()`), and says where it stands, which way it faces and whether it is over as that
## event does, until it is told it left (`leave_the_world()`), when it answers as it did before it
## entered: where its siting put it, facing as its siting decided, over for nobody. That it has been
## in the world is true from the first entering for good, and what it was in the middle of is kept.
func _test_what_it_says_of_its_live_event_is_its_handles_answer(t: TestRunner) -> void:
	var at := Vector2(320, 320)
	var plan := EventPlan.new(Shipped.rows().by_id("alley_robbery"), at)
	plan.face(Vector2.UP)
	t.check(not plan.is_in_the_world() and not plan.has_been_in_the_world(),
			"a new plan is not in the world and has not been")
	var standing := FakeStanding.new()
	plan.enter_the_world(standing)
	t.check(plan.is_in_the_world() and plan.has_been_in_the_world(),
			"told its event entered, it is in the world and has been")
	t.check(plan.where_it_stands_now() == standing.place and plan.faces_now() == standing.heading,
			"it stands where its live event stands and faces as it faces")
	t.check(not plan.its_event_is_gone(), "its live event is not over")
	standing.over = true
	t.check(plan.its_event_is_gone(), "and is over when its live event is")
	standing.there = false
	t.check(not plan.is_in_the_world() and plan.where_it_stands_now() == plan.body_at()
			and plan.faces_now() == Vector2.UP and not plan.its_event_is_gone(),
			"a live event that is no longer there leaves it answering from its siting")
	standing.there = true
	var save := EventSave.aged(4.0)
	plan.leave_the_world(save)
	t.check(not plan.is_in_the_world() and plan.has_been_in_the_world() and plan.saved() == save,
			"told it left, it is out of the world, has been in it, and keeps what its event was in")
	t.check(plan.where_it_stands_now() == plan.body_at() and plan.faces_now() == Vector2.UP,
			"and it answers from its siting again")

## A live event's handle, answering as a test sets it: what a plan asks of the event it stands for.
class FakeStanding extends WhereItStands:
	var there := true
	var place := Vector2(11.0, 12.0)
	var heading := Vector2.LEFT
	var over := false
	var field_answer := false
	var asked := Vector2.INF

	## Overrides WhereItStands.is_there.
	func is_there() -> bool:
		return there

	## Overrides WhereItStands.at.
	func at() -> Vector2:
		return place

	## Overrides WhereItStands.facing.
	func facing() -> Vector2:
		return heading

	## Overrides WhereItStands.is_gone.
	func is_gone() -> bool:
		return over

	## Overrides WhereItStands.field_reaches.
	func field_reaches(point: Vector2) -> bool:
		asked = point
		return field_answer

## Where a body that stands at its kerb stands from `kerb`, a point on the low curb of a street running up the
## screen: half of what its road is wider than its sidewalk toward the road, so its band runs from the frontage to the
## far curb.
static func _in_from(kerb: Vector2) -> Vector2:
	return kerb + Vector2.RIGHT * 0.5 * (Lattices.up().road_px() - Lattices.up().sidewalk_px())

## **Where a plan's body stands** (`EventPlan.body_at()`): a roadblock placed in a carriageway lane
## stands at the kerb beside it (`StreetLattice.curb_beside()`, `_in_from()`), and its geometry reads it there; a
## sidewalk row and the region wall's pinned roadblock stand where they were placed. The lane is the
## inner one of a north-south street, three blocks of tiles past a corridor along it.
func _test_where_its_body_stands(t: TestRunner) -> void:
	var lane_tile := Vector2(Lattices.up().road_start() + 0.5, Lattices.across().width() + 3.5)
	var lane := Lattices.px_at(lane_tile)
	var kerb := _in_from(Lattices.game().curb_beside(lane))
	t.check(kerb != lane, "the lane point has a kerb beside it")
	var roadblock := EventPlan.new(Shipped.rows().by_id("roadblock"), lane)
	t.check(roadblock.body_at() == kerb and roadblock.placed_at() == lane,
			"a roadblock placed in the lane stands on the kerb beside it, placed where it was put")
	t.check(roadblock.where_it_stands_now() == kerb and is_equal_approx(roadblock.distance_from(kerb), 0.0),
			"and its geometry reads it at the kerb")
	t.check(EventPlan.new(Shipped.rows().by_id("market_stall"),
			lane).body_at() == lane, "a sidewalk row stands where it was placed")
	t.check(_sealed("roadblock", lane).body_at() == lane,
			"and so does the region wall's pinned roadblock")
	# A body is asked again after the plan's place changes: where the plan is judged to stand
	# (`stand_where()`) and where it last came (`came_at()`).
	var other_lane := Lattices.px_at(lane_tile + Vector2.DOWN)
	var other_kerb := _in_from(Lattices.game().curb_beside(other_lane))
	t.check(other_kerb != kerb, "the lane point beside it has a kerb of its own")
	var moved := EventPlan.new(Shipped.rows().by_id("roadblock"), lane)
	t.check(moved.body_at() == kerb, "a roadblock stands on its kerb before it is moved")
	moved.stand_where(EventPlan.new(Shipped.rows().by_id("roadblock"), other_lane))
	t.check(moved.body_at() == other_kerb, "a plan stood where another was judged stands on that one's kerb")
	moved.came_at(lane)
	t.check(moved.body_at() == kerb, "and a plan that came where she stands stands on that one's kerb")

## **A plan's row is the row for the street it stands on, wherever it is moved to**
## (`EventPlan.stand_where()`, `came_at()`): on a lattice whose streets are seven tiles wide up the screen
## and six across it, a roadblock and a door's boom moved from a street running across to one running up
## and back reach what each street gives them (half the street less a sidewalk's, half the road), and a
## plan moved back to the widest street holds the catalogue's own row and one moved to the narrower
## street the one copy the row makes for it, however often it moves, so that a move does not build a row
## from a row.
func _test_a_plan_moved_to_another_street_is_the_row_for_that_street(t: TestRunner) -> void:
	var lattice := Lattices.seven_up_six_across(8, 2)
	var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice)
	var up := _road_tile_of(lattice, true)
	var across := _road_tile_of(lattice, false)
	for id: String in ["roadblock", "checkpoint_gate"]:
		var catalogue_row := rows.by_id(id)
		var plan := EventPlan.new(catalogue_row, across)
		var narrow := plan.row()
		t.check(narrow != catalogue_row and narrow.obstructs_within() < catalogue_row.obstructs_within(),
				"%s: placed on the street of six it holds a row shorter than the catalogue's (%.0f of %.0f)"
				% [id, narrow.obstructs_within(), catalogue_row.obstructs_within()])
		plan.stand_where(EventPlan.new(catalogue_row, up))
		t.check(plan.row() == catalogue_row,
				"%s: moved by stand_where() to the widest street it holds the catalogue's own row" % id)
		plan.came_at(across)
		t.check(plan.row() == narrow,
				"%s: moved back by came_at() to the street of six it holds the same copy as before" % id)
		plan.stand_where(EventPlan.new(catalogue_row, up))
		plan.came_at(up)
		t.check(plan.row() == catalogue_row and is_equal_approx(plan.obstructs_within(),
				catalogue_row.obstructs_within()),
				"%s: and the catalogue's own row again on the widest street, reaching %.0f"
				% [id, plan.obstructs_within()])

## The middle of the first road tile of the street of `lattice` running up the screen where `vertical`,
## across it where not, a block along from its first junction.
func _road_tile_of(lattice: StreetLattice, vertical: bool) -> Vector2:
	var street := lattice.streets(vertical)
	var road_tile := street.start_of(1) + street.road_start()
	var block_tile := lattice.streets(not vertical).end_of(1) + 2
	var tile := Vector2i(road_tile, block_tile) if vertical else Vector2i(block_tile, road_tile)
	return (Vector2(tile) + Vector2(0.5, 0.5)) * float(Tuning.TILE_SIZE)

func _test_a_plan_stands_where_a_candidate_was_judged(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("poster_crew")
	var judged := EventPlan.new(def, Vector2(640, 96),
			PackedVector2Array([Vector2(640, 96), Vector2(704, 96)]))
	judged.face(Vector2.UP)
	judged.give_role(GameEnums.BlockerRole.WALL)
	var owed := EventPlan.new(def, Vector2.INF)
	t.check(not owed.is_placed(), "the plan her walk lays starts with no place")
	owed.stand_where(judged)
	t.check(owed.is_placed() and owed.placed_at() == Vector2(640, 96),
			"it takes the place the candidate was judged at")
	t.check(owed.walks() == judged.walks() and not owed.stands_still(),
			"and the route, so a beat that paces walks the stretch it was judged on")
	t.check(owed.faces() == Vector2.UP, "and its facing")
	t.check(owed.role() == GameEnums.BlockerRole.WALL, "and the role the judge gave it")
	t.check(judged.placed_at() == Vector2(640, 96) and judged.role() == GameEnums.BlockerRole.WALL,
			"while the candidate is left as it was")

func _test_a_plan_turns_to_face(t: TestRunner) -> void:
	var plan := EventPlan.new(Shipped.rows().by_id("poster_crew"), Vector2(640, 96))
	plan.face(Vector2.UP)
	t.check(plan.faces() == Vector2.UP, "a crew turned to face the wall it pastes faces it")
	plan.face(Vector2.LEFT)
	t.check(plan.faces() == Vector2.LEFT, "and turns again where it is told to")

## `bounds()` is the box round the place a stationary plan stands and round the points of a route,
## which every distance it measures from (`distance_from()`, `gap_to()`) lies in.
func _test_the_box_round_what_it_measures_from(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("military_convoy")
	var still := EventPlan.new(def, Vector2(320, 480))
	t.check(still.bounds() == Rect2(still.body_at(), Vector2.ZERO),
			"a plan standing still is boxed at the place it stands")
	var van := EventPlan.new(Shipped.rows().by_id("moving_van"), Vector2(320, 480))
	t.check(van.bounds() == van.body_ground().box().expand(van.body_at()) and van.bounds().has_area(),
			"one with a body is boxed round the ground it covers: %s" % van.bounds())
	var route := PackedVector2Array([Vector2(100, 400), Vector2(100, 160), Vector2(260, 160)])
	var going := EventPlan.new(def, route[0], route)
	t.check(going.bounds() == Rect2(Vector2(100, 160), Vector2(160, 240)),
			"a plan on a route is boxed round its points: %s" % going.bounds())

## **The box a reach is grown into holds every rect `reach_touches()` answers true for**: swept over
## rects round a plan that walks a route, none it touches lies outside `reach_box()`, and some it
## does not touch lie outside it as well, so the box is not the whole map.
func _test_the_box_a_reach_touches_is_inside(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("military_convoy")
	var route := PackedVector2Array([Vector2(100, 400), Vector2(100, 160), Vector2(260, 160)])
	var going := EventPlan.new(def, route[0], route)
	var reach := 50.0
	var box := going.reach_box(reach)
	var touched := 0
	var outside := 0
	var untouched_outside := 0
	for y in range(0, 60):
		for x in range(0, 45):
			var rect := Rect2(Vector2(x, y) * 10.0, Vector2(20.0, 20.0))
			if going.reach_touches(rect, reach):
				touched += 1
				if not box.intersects(rect, true):
					outside += 1
			elif not box.intersects(rect, true):
				untouched_outside += 1
	t.check(touched > 50, "the sweep has rects the reach touches (%d)" % touched)
	t.check(outside == 0, "none the reach touches lies outside the box (%d do)" % outside)
	t.check(untouched_outside > 50, "and the box leaves out most of what is not touched (%d)" % untouched_outside)

## **The reach box starts where the body stands, not where the plan was placed**: a roadblock put
## in a carriageway lane stands on the kerb beside it, and `reach_touches()` reaches from there, so
## the rects it touches on the far side of the kerb lie outside a box grown from the placed point.
func _test_the_reach_box_starts_where_the_body_stands(t: TestRunner) -> void:
	var lane_tile := Vector2(Lattices.up().road_start() + 0.5, Lattices.across().width() + 3.5)
	var lane := Lattices.px_at(lane_tile)
	var block := EventPlan.new(Shipped.rows().by_id("roadblock"), lane)
	t.check(block.body_at() != block.placed_at(), "the roadblock's body stands off the point it was placed at")
	var reach := 40.0
	var box := block.reach_box(reach)
	var touched := 0
	var outside := 0
	for y in range(-25, 26):
		for x in range(-25, 26):
			var rect := Rect2(lane + Vector2(x, y) * 10.0, Vector2(6.0, 6.0))
			if block.reach_touches(rect, reach):
				touched += 1
				if not box.intersects(rect, true):
					outside += 1
	t.check(touched > 50, "the sweep has rects the roadblock's reach touches (%d)" % touched)
	t.check(outside == 0, "none of them lies outside the box (%d do)" % outside)

## **Where a plan is loud**: over the walking decay at the top of its pulse (`EventDef.loud_within()`)
## anywhere on a rect, measured to the rect itself. A plan diagonal from a corner, further from it than
## its reach but inside the square a reach grows the rect by (what `reach_touches()` reads), is not
## loud; one beside an edge inside its reach is, and one a pixel past it is not; a row that paces is
## loud where the middle of a leg passes the rect though its body and both beat ends stand clear.
func _test_where_it_is_loud(t: TestRunner) -> void:
	var leaf := Shipped.rows().by_id("leaf_blower")
	var reach := leaf.loud_within()
	var ground := Rect2(Vector2(1000, 1000), Vector2(100, 100))
	t.check(reach > 40.0, "the guard that the leaf blower is loud far enough to tell the cases apart (%.0fpx)" % reach)
	var corner := EventPlan.new(leaf, ground.end + Vector2.ONE * reach * 0.8)
	t.check(corner.reach_touches(ground, reach) and not corner.is_loud_on(ground),
			"a leaf blower diagonal from a corner, past its reach from it, is not loud there though the grown square holds it")
	var level := ground.get_center().y
	t.check(EventPlan.new(leaf, Vector2(ground.position.x - reach + 1.0, level)).is_loud_on(ground),
			"beside an edge, a pixel inside its reach, it is loud")
	t.check(not EventPlan.new(leaf, Vector2(ground.position.x - reach - 1.0, level)).is_loud_on(ground),
			"a pixel past its reach it is not")
	var yeller := Shipped.rows().by_id("homeless_yeller")
	var beat := yeller.loud_within()
	t.check(beat > 40.0, "the guard that the man shouting is loud far enough to tell the cases apart (%.0fpx)" % beat)
	var along := ground.end.y + beat - 10.0
	var start := Vector2(ground.get_center().x - beat * 3.0, along)
	var finish := Vector2(ground.get_center().x + beat * 3.0, along)
	var paces := EventPlan.new(yeller, start, PackedVector2Array([start, finish]))
	t.check(not EventPlan.new(yeller, start).is_loud_on(ground),
			"the guard that his body and the beat's ends stand clear of the ground")
	t.check(paces.is_loud_on(ground), "but pacing past it, the middle of a leg inside his reach, he is loud on it")
	var quiet := Shipped.rows().by_id("playground")
	t.check(quiet.loud_within() == 0.0 and not EventPlan.new(quiet, ground.get_center()).is_loud_on(ground),
			"a row quieter than the decay everywhere is never loud, standing on the ground itself")
