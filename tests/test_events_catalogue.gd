extends RefCounted
## The catalogue's own fairness contract: the physical and visual shape every row keeps regardless
## of where the scheduler places it -- the geometry a `spread` body draws at, that it fits the
## ground it stands on (a `SIDEWALK` band or a carriageway tile), that a crash is two cars solid
## inside the street it closes, and that no two rows share a picture or a silhouette a badge could
## draw.
##
## This is the catalogue's own static contract, checked on the rows as they are: no node, no live event, no
## generated city and no planned day is built. The one map built is a bare `CityMap` with a street
## drawn on it (the roadblock's width). A case that needs a live event is
## `tests/test_event_phase.gd`'s or `tests/test_event_views.gd`'s, how a body stands and lies on its
## street is `tests/test_body_stance.gd`'s, and what a planned day places is
## `tests/test_events_placement.gd`'s.
##
## *(M37, playtest 07 finding 2: "not sure what that person was supposed to be".)* The vocabulary's
## first row is that **the entity itself carries most of it**, and the catalogue had been quietly
## failing it since M5: five category looks -- `PERSON`, `VEHICLE`, `OBJECT`, `ANIMAL`, `FIRE` --
## were drawing sixteen of the twenty-eight visible rows between them.

func run(t: TestRunner) -> void:
	_test_a_protest_stays_something_she_can_be_routed_through(t)
	_test_a_slow_row_down_her_sidewalk_is_not_heard_at_the_far_column(t)
	_test_a_reach_is_held_to_the_street_of_the_players_that_binds(t)
	_test_one_barrier_costs_less_than_the_hold_it_stands_at(t)
	_test_catalogue_is_fair(t)
	_test_every_row_is_fair_on_both_kinds_of_street(t)
	_test_every_charger_is_built_from_the_runs_charger_timing(t)
	_test_every_timing_the_flag_accepts_keeps_every_row_fair(t)
	_test_a_second_ask_at_the_same_timing_keeps_the_runs_catalogue(t)
	_test_a_one_shot_is_sited_on_her_way(t)
	_test_the_cat_lives_long_enough_to_cross_the_widest_street(t)
	_test_a_row_is_weighed_only_on_ground_it_stands_on(t)
	_test_every_copy_of_a_row_keeps_its_ground_weights(t)
	_test_a_warning_first_is_owed_a_flat_minimum(t)
	_test_the_loose_dog_the_cat_and_the_schoolchildren_do_not_telegraph(t)
	_test_the_street_chase_is_day_3s_and_harms_nobody(t)
	_test_the_food_cart_is_a_pinch_she_can_squeeze_past(t)
	_test_the_repair_van_is_a_wall_by_fit_and_not_by_cost(t)
	_test_a_row_says_whether_its_coming_is_announced_and_how_fast(t)
	_test_as_warned_first_keeps_the_pieces_too(t)
	_test_a_row_sent_ahead_of_her_is_sent_as_its_own_copy(t)
	_test_spread_classification_follows_every_look_and_copy(t)
	_test_a_spread_body_fits_the_ground_it_stands_on(t)
	_test_a_centred_fence_reaches_past_both_edges_of_its_sidewalk(t)
	_test_a_roadblock_covers_its_own_sidewalk_and_the_road(t)
	_test_a_closing_roadblock_covers_all_of_its_street(t)
	_test_a_body_that_spans_its_street_is_as_long_as_the_street_it_stands_on_is_wide(t)
	_test_nothing_that_spans_a_street_reaches_past_its_frontages(t)
	_test_stationary_vehicles_have_a_side_and_an_end_picture(t)
	_test_a_wide_scene_faces_its_street(t)
	_test_a_crash_is_two_cars_solid_inside_the_street_it_closes(t)
	_test_every_other_row_is_one_body(t)
	_test_no_two_rows_draw_the_same_picture(t)
	_test_every_look_carries_its_own_silhouette(t)
	_test_the_silhouette_is_the_badges_body_and_wheels(t)
	_test_every_row_declares_its_thought(t)
	_test_the_rows_a_lesson_is_taught_on_declare_what_it_needs(t)
	_test_a_harmless_row_has_a_solid_body(t)
	_test_a_row_with_a_warning_of_its_own_declares_no_thought(t)
	_test_the_neighbor_and_the_chatting_mother_declare_no_thought(t)
	_test_the_explosions_crater_leaves_the_other_lane(t)
	_test_a_row_drawn_on_a_building_stands_nothing_on_the_sidewalk(t)
	_test_the_man_a_vehicle_lets_out_is_chosen_from_its_live_hunt(t)
	_test_only_the_unmarked_vans_men_keep_a_least_gap(t)
	_test_the_unmarked_vans_man_takes_a_passer_by_until_its_rung(t)
	_test_a_catch_by_the_vans_man_is_the_vans(t)
	_test_the_widest_street_is_the_one_widest_in_px(t)
	_test_every_row_is_fair_on_every_street_a_run_may_have(t)

## **The cat dashes the whole way across the widest street before it expires**, on the game's
## lattice and on one whose streets are seven tiles wide up the screen and six across it: its time is
## the widest street either side of her at its own speed, and 0.2s to spare.
func _test_the_cat_lives_long_enough_to_cross_the_widest_street(t: TestRunner) -> void:
	for lattice: StreetLattice in [Lattices.game(), Lattices.seven_up_six_across(8, 2)]:
		var cat := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice).by_id("cat_dash")
		var crossing := 2.0 * lattice.widest_street_px() / cat.speed()
		t.close_to(cat.lasts_for(), crossing + 0.2,
				"the cat lasts its crossing of the widest street (%d tiles) and 0.2s more"
				% lattice.widest_street(), 0.001)

## **Every charger is built from the run's charger timing** (`EventCatalogue.new()`, what the
## run's catalogue is made from at boot, `--chargers` among it; minty-dolphin #834): made at
## another, the catalogue builds every row from it and validates every fairness contract on the
## way, and each charger that waits for her warns for its warning, notices her within its factor
## of the radius it is written with, and keeps as much field past its notice as it had, so she
## still feels it before it notices her. A hunting van's notice for the men it lets out, and the
## investigating patrol car's for its man, are drawn at the same factor and never past
## their own field. Made at the shipped timing, a catalogue builds the rows as the shipped one
## does.
func _test_every_charger_is_built_from_the_runs_charger_timing(t: TestRunner) -> void:
	var shipped := _chargers_of(Shipped.rows())
	var timing := ChargerTiming.of(1.25, 1.2)
	var played := _chargers_of(EventCatalogue.new(timing, Lattices.game()))
	for id: String in shipped:
		var before: Array = shipped[id]
		var after: Array = played[id]
		var waits: bool = before[0]
		var written: float = before[1]
		var notice_before: float = before[2]
		var field_before: float = before[3]
		var warns_after: float = after[4]
		var notice_after: float = after[2]
		var field_after: float = after[3]
		var expected_notice := minf(timing.notice(written), field_after)
		t.check(is_equal_approx(notice_after, expected_notice),
				"%s notices her within %.1fpx, %.1f times its written %.1fpx, never past its field"
				% [id, expected_notice, timing.notice(1.0), written] + " (%.1fpx)" % notice_after)
		if waits:
			t.check(is_equal_approx(warns_after, timing.warning()),
					"%s warns for the timing's %.2fs (%.2fs)" % [id, timing.warning(), warns_after])
			t.check(is_equal_approx(field_after - notice_after, field_before - notice_before),
					"%s keeps %.1fpx of field past its notice (%.1fpx)" % [id,
					field_before - notice_before, field_after - notice_after])
	var again := _chargers_of(EventCatalogue.new(EventCatalogue.shipped_charger_timing(), Lattices.game()))
	for id: String in shipped:
		t.check(again[id] == shipped[id],
				"%s is built as shipped by a catalogue made at the shipped timing" % id)

## **The run's catalogue is built once**: a second ask at a timing other than the shipped one (a
## recipe's boot configures `main` twice) is handed the catalogue the first built, and a new
## timing gets a catalogue of its own.
func _test_a_second_ask_at_the_same_timing_keeps_the_runs_catalogue(t: TestRunner) -> void:
	var first := EventCatalogue.of_run(null, ChargerTiming.of(1.5, 1.2), Lattices.game())
	var again := EventCatalogue.of_run(first, ChargerTiming.of(1.5, 1.2), Lattices.game())
	t.check(again == first, "the same non-shipped timing keeps the catalogue it was built as")
	var other := EventCatalogue.of_run(first, ChargerTiming.of(1.25, 1.2), Lattices.game())
	t.check(other != first and is_equal_approx(other.charger_timing().warning(), 1.25),
			"a changed timing builds a catalogue of its own")

## **Every timing the flag accepts keeps every row fair**: `--chargers` (`DevFlags`) refuses a
## warning under `Tuning.OFFSCREEN_WARNING_MIN` and a radius factor outside
## `ChargerTiming.LEAST_REACH` to `MOST_REACH`, which promises that every row, each of its heated
## copies, the day-4 dog and the escape's roadblock pass `EventDef.validate()` anywhere inside. The
## corners are walked, at the least warning and at 2s.
func _test_every_timing_the_flag_accepts_keeps_every_row_fair(t: TestRunner) -> void:
	for warning: float in [Tuning.OFFSCREEN_WARNING_MIN, 2.0]:
		for reach: float in [ChargerTiming.LEAST_REACH, ChargerTiming.MOST_REACH]:
			var catalogue := EventCatalogue.new(ChargerTiming.of(warning, reach), Lattices.game())
			var rows: Array[EventDef] = []
			for def in CatalogueRows.of(catalogue):
				for level: int in EventCatalogue.heat_levels():
					var row := catalogue.heated(def, level)
					if not rows.has(row):
						rows.append(row)
			rows.append(catalogue.by_id("charging_dog").for_day(Tuning.RUN_TAUGHT_DAY + 1))
			rows.append(catalogue.escape_roadblock())
			var unfair: Array[String] = []
			for row in rows:
				if not row.validate():
					unfair.append(row.id())
			t.check(rows.size() > 2 and unfair.is_empty(),
					"at a %.2fs warning and x%.2f every one of %d rows is fair (unfair: %s)"
					% [warning, reach, rows.size(), ", ".join(unfair)])

## Each charger's `[waits for her, written notice, notice_within, heard_within, warns_for]` as the
## catalogue `rows` builds it: the three that wait for her, a hunting van that lets its men out
## once it notices her, and an investigating patrol car that lets its man out.
static func _chargers_of(rows: EventCatalogue) -> Dictionary:
	var dog := rows.by_id("charging_dog").for_day(Tuning.RUN_TAUGHT_DAY + 1)
	var robber := rows.by_id("alley_robbery")
	var guard := rows.escape_roadblock()
	var hot := Tuning.RESISTANCE_GOAL
	var raid := rows.heated(rows.by_id("abduction"), hot)
	var patrol := rows.heated(rows.by_id("police_patrol"), hot)
	var found := {}
	for row: EventDef in [dog, robber, guard, raid, patrol]:
		# A charger's notice is never cut short, so its written radius is its notice at the factor
		# played; a vehicle's may stop at its field, and is written as its rung's trigger.
		var radius := row.notice_within() / rows.charger_timing().notice(1.0)
		if row == raid:
			radius = EventDef.HEAT_HUNTS_WITHIN
		elif row == patrol:
			radius = EventDef.HEAT_INVESTIGATE_WITHIN
		var warns := row.pursuit().warns_for() if row.pursues() else 0.0
		found[row.id()] = [row.pursues(), radius, row.notice_within(), row.heard_within(), warns]
	return found

## The rows whose picture is drawn on the building they stand against rather than on the sidewalk
## they are sited on: the fire on its facade (`BuildingFire`), and the burnt building
## it leaves (`CityFronts.mark_the_burnt_frontage()`).
const _DRAWN_ON_A_BUILDING: Array[String] = ["burning_building", "burnt_shell"]

const _SPREAD_LOOKS: Array[EventDef.Look] = [
	EventDef.Look.ROADWORKS, EventDef.Look.STALL, EventDef.Look.ROADBLOCK,
	EventDef.Look.CLOSING_ROADBLOCK,
	EventDef.Look.BARRICADE, EventDef.Look.BURNT_SHELL, EventDef.Look.CAFE,
	EventDef.Look.PROTEST, EventDef.Look.FIREFIGHT,
	EventDef.Look.FALLEN_TREE, EventDef.Look.CAR_ACCIDENT, EventDef.Look.BURST_MAIN,
	EventDef.Look.SCAFFOLDING, EventDef.Look.COLLAPSED_FRONTAGE, EventDef.Look.WORKS_FENCE,
]

## **Whether a row is a spread is its own data** (`BodySpec.as_a_spread()`), set on exactly the rows
## whose picture is a spread and kept by every copy. `_SPREAD_LOOKS` is the catalogue geometry
## contract's independent expected set; PROTEST and FIREFIGHT are removed here because they stand
## along their street without being drawn as a spread (`BodySpec.along_its_street()`). The
## geometry, phase and finish checks only guard against a future unrelated writer.
func _test_spread_classification_follows_every_look_and_copy(t: TestRunner) -> void:
	var def := EventDraft.new("", Lattices.game()).build()
	t.check(not def.lies_as_a_spread(), "a default invisible definition has no spread")
	var roadworks := EventDraft.new("", Lattices.game())
	roadworks.look(LookSpec.of(EventDef.Look.ROADWORKS))
	def = roadworks.build()
	t.check(not def.lies_as_a_spread(), "drawing a spread's picture does not make a row a spread by itself")

	for source in CatalogueRows.every():
		var expected := _SPREAD_LOOKS.has(source.picture()) \
				and source.picture() != EventDef.Look.PROTEST and source.picture() != EventDef.Look.FIREFIGHT
		t.check(source.lies_as_a_spread() == expected,
				"catalogue row '%s' says it is a spread exactly when its picture is one" % source.id())

	var cafe := Shipped.rows().by_id("cafe_tables")
	var reshaped := cafe.redraft()
	reshaped.body(cafe.body().reshaped(GroundShape.band(22.0)))
	reshaped.field(cafe.field().holding_to(15.0).reaching(90.0))
	def = reshaped.build()
	t.check(def.lies_as_a_spread(),
			"changing body and field geometry leaves a café's spread answer true")

	_test_a_copy_of_a_row_lies_as_the_row_does(t)
	_test_a_solid_body_with_no_shape_is_refused(t)

## **A copy of a row lies as the row does, for every copy the game makes**: a copy shares the row's
## body value (`BodySpec`), so what it is on the ground is the row's own. A row is not a
## `Resource`, so `duplicate(true)` is not written on one and a deep copy that loses the body (a body
## holds a `GroundShape`, a `RefCounted`, which a resource's deep copy cannot store) cannot be
## made of it; the last check, the source scan, holds that no game code deep-copies a resource.
func _test_a_copy_of_a_row_lies_as_the_row_does(t: TestRunner) -> void:
	var construction := Shipped.rows().by_id("construction")
	t.check(construction.lies_as_a_spread(), "construction is a spread, so the copies below have an answer to keep")

	var drafts: Array[EventDef] = []
	for source in CatalogueRows.every():
		drafts.append(source.redraft().build())
		drafts.append(source.as_sent_ahead())
		drafts.append(source.for_day(1))
		drafts.append(source.for_day(Tuning.RESISTANCE_GOAL))
		drafts.append(Shipped.rows().heated(source, Tuning.RESISTANCE_GOAL))
		drafts.append(SealPlanner.sealed_variant(source, true))
		drafts.append(SealPlanner.sealed_variant(source, false))
	var kept := 0
	for copy in drafts:
		if copy.body() == Shipped.rows().by_id(copy.id()).body():
			kept += 1
		else:
			t.check(false, "a copy of '%s' shares its row's body" % copy.id())
	t.check(kept == drafts.size() and kept > 0,
			"every copy the game makes (redrafted, sent ahead (warned first where it is), for a day, heated, sealed) shares its row's body (%d)" % kept)

	var deep_copies: Array[String] = []
	for folder: String in ["res://src/events", "res://src/routes", "res://src/resistance", "res://src/day"]:
		_find_deep_copies(folder, deep_copies)
	t.check(deep_copies.is_empty(),
			"no game code deep-copies a resource (a row's body would be lost): %s" % [deep_copies])

## **A body that says it is solid with no shape is named by the body**: the old "obstructs but its
## shape does not reach as far" check is unwritable now (a solid body's reach is its shape's), and
## this is the one fault of that kind a body can still be written with, because `BodySpec.solid()`
## takes a shape a caller may hand as null. `EventDef.validate()` refuses it on this answer, but
## it reports a fault with an engine error, which fails the run, so the suite asks the body.
func _test_a_solid_body_with_no_shape_is_refused(t: TestRunner) -> void:
	var draft := Shipped.rows().by_id("cafe_tables").redraft()
	draft.look(LookSpec.none())
	var bare := draft.build()
	t.check(bare.validate(), "the row the faulty one is made from is valid")
	t.check(not bare.body().is_solid_with_no_shape(), "and its body does not say it is solid with no shape")
	draft.body(BodySpec.solid(null).walked_round().parked())
	var faulty := draft.build()
	t.check(faulty.body().is_solid_with_no_shape(), "a body built solid with no shape says so, which validate() refuses")

## Appends the files under `folder` that call `duplicate(true)` or `duplicate_deep(`.
func _find_deep_copies(folder: String, into: Array[String]) -> void:
	for file_name in DirAccess.get_files_at(folder):
		if not file_name.ends_with(".gd"):
			continue
		var text := FileAccess.get_file_as_string("%s/%s" % [folder, file_name])
		if text.contains("duplicate(true)") or text.contains("duplicate_deep("):
			into.append("%s/%s" % [folder, file_name])
	for sub in DirAccess.get_directories_at(folder):
		_find_deep_copies("%s/%s" % [folder, sub], into)

## A `SIDEWALK` tile is one lane of a two-lane pavement, the whole sidewalk wide in total (the narrower
## of the two directions' here), and it is one piece of walkable ground rather than two lanes a body has to fit inside
## one of. `BodyStance` moves a stationary, unpinned
## (`pavement_side == ANY`) body from the lane tile `EventScheduler` chose to the middle of that
## whole band, so this is half of the *band*, not half of a *lane*.
static func _sidewalk_spread_clearance() -> float:
	return Lattices.game().narrowest_sidewalk_px() * 0.5

## A `ROAD` or `CROSSING` tile sits much further from a building line: a sidewalk and the way to its
## lane's line, worst case, because it is one of the carriageway tiles in the middle of the
## corridor rather than at either edge of it. `CityMap.pavement_inward()` answers zero for either,
## by design, so such a body stands on its lane's line (`StreetLane.line()`), the nearer of the two directions' here.
static func _carriageway_spread_clearance() -> float:
	var nearest := INF
	for street: StreetSection in [Lattices.up(), Lattices.across()]:
		nearest = minf(nearest, street.lane(street.road_start()).line())
	return nearest


## **A protest has to stay `FRICTION`, and its intensity sits close enough to the line that this
## is the check rather than a formality.** *(2026-09-20: "also protesters have very little
## excitement?"; "should be a bit more".)* A wide field at a moderate rate loses more of its price
## to the walking decay than a narrow fierce one does, so buying back what the decay took pushes
## `walk_through_cost()` toward `EventScheduler.WALL_WORTH_OF_COST` — and a `WALL` is given zero copies on
## any cell a route runs along (`RowGround._times_for_role()`), which would put a protest off every
## route a day plans rather than on one she can be sent to walk through.
##
## Not "the intensity is 19.5", which would be the catalogue read back to itself: what would tell
## you something is that the row changed role, which is asked of the row's own cost and size
## (`EventScheduler.role_for()`), the role a day's placement gives it.
func _test_a_protest_stays_something_she_can_be_routed_through(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("protest")
	var day := def.own_first_day()
	var role := EventScheduler.role_for(def.for_day(day), day)
	t.check(role == GameEnums.BlockerRole.FRICTION,
			"a protest is placed as friction, so the day may put one on a route she walks (%.1f against "
			% def.walk_through_cost() + "the %.1f that makes a wall; placed as role %d)"
			% [EventScheduler.WALL_WORTH_OF_COST, role])

## **A door's price is the detention, not the field, and that has to stay true of the one source a
## door charges as.** *(2026-09-20: "guard posts should emit less excitement by themselves, too";
## "since there can be other obstacles around".)* Every row whose field counts as one barrier (one-barrier flag) collapses
## to the strongest of them at her position (`EventSources.sources_at()`), so a hut, a
## gate and a wall's roadblocks at one corner charge one rate between them. What that rate has to
## stay under is the **toll the hold itself charges**: a detention is spent standing still, where
## `Baby.EXCITEMENT_DECAY_IDLE` is zero and nothing is earned back, so the field bills for every
## second of it on top of `Tuning.CHAT_EXCITEMENT`. Once the field over one hold outweighs the
## toll, the field is what a door costs and the detention is the decoration — which is the
## arrangement the player met coming out of a gate into three roadblocks and a patrol.
##
## The three detainers are already exempt from "nothing is cheaper to walk through than around" for
## exactly this reason, `_PRICED_BY_THEIR_CAPTURE`; this is the same sentence said about the
## strongest thing standing at the same place, which is the one that actually bills her.
func _test_one_barrier_costs_less_than_the_hold_it_stands_at(t: TestRunner) -> void:
	var barriers := 0
	for def in CatalogueRows.every():
		if not def.counts_as_one_barrier():
			continue
		barriers += 1
		var over_a_hold := def.peak() * EventCatalogue.CHECKPOINT_DETAIN_SECONDS
		t.check(over_a_hold < Tuning.CHAT_EXCITEMENT,
				("one '%s' bills %.1f over a %.0fs hold at its core rate, under the %.1f the hold "
				+ "itself charges") % [def.id(), over_a_hold, EventCatalogue.CHECKPOINT_DETAIN_SECONDS,
				Tuning.CHAT_EXCITEMENT])
	t.check(barriers > 0, "there were barrier structures to ask (%d)" % barriers)

## The contract from docs/EVENTS.md: a player who starts walking away the instant an event
## becomes visible clears its outer radius before it reaches full strength. A violation is
## a bug, not a difficulty setting, so the whole catalogue is checked. "Visible" is the badge for a
## row warned of before it exists, so what is held against the floor is `EventDef.warning_time()`
## rather than the telegraph alone.
func _test_catalogue_is_fair(t: TestRunner) -> void:
	var defs := CatalogueRows.every()
	t.check(not defs.is_empty(), "the catalogue is not empty")
	for def in defs:
		t.check(def.id() != "", "every event has an id")
		t.check(def.validate(), "event '%s' gives the player time to walk clear" % def.id())
		if not def.is_ambient() and (def.telegraphs_its_coming() or not def.comes_down_her_line()):
			t.check(def.warning_time() + 0.001 >= def.minimum_telegraph(),
					"event '%s' warns %.2fs before it can reach her >= minimum %.2fs"
					% [def.id(), def.warning_time(), def.minimum_telegraph()])
		t.check(def.heard_within() > def.core_within(),
				"event '%s' has a falloff band to fade across" % def.id())

	# Ambient events are exempt because they never "appear"; assert that is deliberate.
	var playground := Shipped.rows().by_id("playground")
	t.check(playground.is_ambient(),
			"the playground is ambient, so its zero telegraph is intended")

## **Every row warned of before it exists is owed the same flat minimum, whatever its field and its
## speed, and its badge is up alone for at most a second.** *(PLAYTEST-145: "I don't like that the
## warning is tied to the size of the field or the speed" · "all offscreen events should work like
## that"; busy-quail, inbox #569: "1s warning should be enough -- let's apply that to the others as
## well".)* Asked of every such row — the catalogue's own (`cyclist`, the fire engine,
## the resistance's two pursuers) and the copies `EventSpawner.as_warned()` makes of day 13's column
## and of the day-3 dog — and asked as a relation: widening a non-pursuer's field and speeding it up
## leaves its `minimum_telegraph()` where it was, at `Tuning.OFFSCREEN_WARNING_MIN`. Every one's badge
## alone (`EventDef.warned_for()`) is at most `Tuning.WARNING_ALONE_MAX`, and the column's copy cuts
## the planned convoy's in-world telegraph to it rather than carrying it over.
func _test_a_warning_first_is_owed_a_flat_minimum(t: TestRunner) -> void:
	var warned: Array[EventDef] = []
	for def in CatalogueRows.every():
		if def.warns_before_it_exists():
			warned.append(def)
	var convoy := Shipped.rows().by_id("military_convoy")
	var column := EventSpawner.as_warned(convoy)
	warned.append(column)
	warned.append(EventSpawner.as_warned(Shipped.rows().by_id("charging_dog")))
	var ids: Array[String] = []
	for def in warned:
		ids.append(def.id())
		t.check(def.warned_for() <= Tuning.WARNING_ALONE_MAX + 0.001,
				"'%s' is warned of %.2fs before it exists, at most the %.2fs ceiling"
				% [def.id(), def.warned_for(), Tuning.WARNING_ALONE_MAX])
		t.check(def.validate(), "and '%s' gives what it owes" % def.id())
		if def.pursues():
			continue
		var widening := def.redraft()
		widening.field(def.field().reaching(def.heard_within() * 1.5))
		if def.moves():
			widening.route(_route_at_another_speed(def.route(), def.speed() * 1.5))
		var wider := widening.build()
		t.check(is_equal_approx(def.minimum_telegraph(), Tuning.OFFSCREEN_WARNING_MIN)
				and is_equal_approx(wider.minimum_telegraph(), def.minimum_telegraph()),
				("'%s' is warned first and owed %.2fs, and %.2fs with a field half as wide again "
				% [def.id(), def.minimum_telegraph(), wider.minimum_telegraph()])
				+ "and half as fast again: the flat %.2fs either way" % Tuning.OFFSCREEN_WARNING_MIN)
	for id: String in ["cyclist", "fire_truck", "military_convoy", "charging_dog",
			"robber_giving_chase", "van_guard_giving_chase"]:
		t.check(ids.has(id), "'%s' is among the rows warned first (%s)" % [id, ", ".join(ids)])
	t.check(is_equal_approx(column.telegraphs_for(), Tuning.WARNING_ALONE_MAX)
			and convoy.telegraphs_for() > Tuning.WARNING_ALONE_MAX,
			"the column's badge is cut to the ceiling (%.2fs) and the planned convoy keeps its %.2fs"
			% [column.telegraphs_for(), convoy.telegraphs_for()])

## The route `route` walks at `speed` and is otherwise the same: its kind, its length, whether it
## paces and whether it stops where it arrives.
func _route_at_another_speed(route: RouteSpec, speed: float) -> RouteSpec:
	var other := RouteSpec.at(speed, route.kind()).up_to_tiles(route.tiles())
	if route.paces_a_beat():
		other = other.pacing()
	if route.parks_where_it_arrives():
		other = other.parking_where_it_arrives()
	return other

## **The loose dog and the cat do not telegraph their coming.** *(PLAYTEST-145: "telegraphing is for
## things that go fast *and* are dangerous" · "go fast and towards the player" · "loose dog, cat
## don't need telegraphing"; inbox #598: "the telegraphing rule was about heavy penalty not *only*
## lethal" · "fire truck has heavy penalty".)* A thing telegraphs only if it goes fast, comes toward
## her and carries a heavy penalty — it can end the day or hit her hard. None of these three does:
## no screen-edge badge and no warning first; the cat still owes its in-world crouch, while the
## fire engine, which can hit her hard, keeps its badge and its warning first. The schoolchildren
## running down her sidewalk (minty-hedgehog 13) are the loose dog's case by the same numbers: fast
## and toward her, but a pass is under the heavy-hit line, a quarter of the meter, and never ends
## the day, so they are created at once just out of sight down her line, as the dog is. So is the
## robber chased by a policeman (minty-hedgehog 13), a pass of which hits her less again.
func _test_the_loose_dog_the_cat_and_the_schoolchildren_do_not_telegraph(t: TestRunner) -> void:
	for id: String in ["loose_dog", "cat_dash", "schoolchildren", "street_chase"]:
		var def := Shipped.rows().by_id(id)
		t.check(not def.telegraphs_its_coming() and not def.warns_before_it_exists(),
				"'%s' does not telegraph: no warning first, and so no screen-edge badge" % id)
		t.check(def.validate(), "and '%s' gives what the contract still asks of it" % id)
	# The rows that stand until she walks in keep the contract for their in-world telegraph.
	for id: String in ["cat_dash", "alley_mouse", "pigeon_flock", "police_patrol"]:
		var row := Shipped.rows().by_id(id)
		t.check(not row.telegraphs_its_coming() and row.warning_time() + 0.001 >= row.minimum_telegraph(),
				"'%s' does not telegraph its coming, and its in-world telegraph (%.2fs) still clears "
				% [id, row.warning_time()] + "the contract's %.2fs" % row.minimum_telegraph())
	for id: String in ["loose_dog", "schoolchildren", "street_chase"]:
		var row := Shipped.rows().by_id(id)
		t.check(row.comes_down_her_line() and not row.ends_the_day(),
				"'%s' comes down her own sidewalk, created at once just out of sight, and never ends "
				% id + "the day")
	var truck := Shipped.rows().by_id("fire_truck")
	t.check(truck.telegraphs_its_coming() and truck.warns_before_it_exists(),
			"the fire engine, a heavy penalty, keeps its badge and its warning first")

## **The robber chased by a policeman runs on day 3 alone, and harms nobody** *(minty-hedgehog 13:
## act I only, probably late in it, and not lethal)*: available on day 3 and on no other day of the
## run, it never ends the day and chases nobody, her included: the policeman is after the robber,
## and both run past her.
func _test_the_street_chase_is_day_3s_and_harms_nobody(t: TestRunner) -> void:
	var row := Shipped.rows().by_id("street_chase")
	var days: Array[int] = []
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		if row.available_on(day):
			days.append(day)
	t.check(days == [3], "the street chase is available on day 3 alone (%s)" % str(days))
	t.check(not row.ends_the_day() and not row.pursues(),
			"it never ends the day and chases nobody")

## **The food cart is a pinch she can squeeze past, never a wall** *(minty-hedgehog 13: "food
## cart")*: on every day it stands it is placed as friction (`EventScheduler.role_for()`), so the day
## puts it on the sidewalks her routes run along, and a line past it is left on the sidewalk it
## stands on (`EventScheduler.leaves_no_line_along_a_sidewalk()`): its body at the kerb leaves her the
## frontage lane, and what it charges for stops short of that lane. Asked of the row's own answers
## rather than its numbers, so a bigger body or a louder grill that closed the lane fails here.
func _test_the_food_cart_is_a_pinch_she_can_squeeze_past(t: TestRunner) -> void:
	var row := Shipped.rows().by_id("food_cart")
	var days := 0
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		if not row.available_on(day):
			continue
		days += 1
		var role := EventScheduler.role_for(row.for_day(day), day)
		t.check(role == GameEnums.BlockerRole.FRICTION,
				"day %d: the food cart is placed as friction (role %d; %.1f points to walk through it, "
				% [day, role, row.walk_through_cost()]
				+ "where %.1f makes a wall)" % EventScheduler.WALL_WORTH_OF_COST)
	t.check(days > 0, "the food cart stands on some day of the run (%d)" % days)
	t.check(not EventScheduler.leaves_no_line_along_a_sidewalk(row),
			"a line past the food cart is left on its sidewalk (it denies %.1fpx of it, with %.0fpx "
			% [row.line_reach(), row.obstructs_within()] + "of body at the kerb)")

## **The repair van is a wall by fit and by nothing else** *(minty-hedgehog 13: "sewer/cable/electricity
## repair van with orange cones and manhole")*: on every day it stands it is placed as a wall
## (`EventScheduler.role_for()`), since its body parked on its sidewalk leaves no line along the one it
## stands on (`EventScheduler.leaves_no_line_along_a_sidewalk()`); and not by cost, since it does not
## end the day, walking through it costs under `EventScheduler.WALL_WORTH_OF_COST`, and what it
## charges for reaches no far lane (`EventDef.reaches_the_far_lane()`). So the day spreads it along
## streets as it spreads the parked van, rather than pulling it to the junction rims. Asked of the
## row's own answers, so a smaller body that left her a lane, or a noisy site, fails here.
func _test_the_repair_van_is_a_wall_by_fit_and_not_by_cost(t: TestRunner) -> void:
	var row := Shipped.rows().by_id("repair_van")
	var days := 0
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		if not row.available_on(day):
			continue
		days += 1
		var role := EventScheduler.role_for(row.for_day(day), day)
		t.check(role == GameEnums.BlockerRole.WALL,
				"day %d: the repair van is placed as a wall (role %d)" % [day, role])
	t.check(days > 0, "the repair van stands on some day of the run (%d)" % days)
	t.check(EventScheduler.leaves_no_line_along_a_sidewalk(row),
			"its %.0fpx body leaves no line along its sidewalk" % row.obstructs_within())
	t.check(not row.ends_the_day() and not row.reaches_the_far_lane()
			and row.walk_through_cost() < EventScheduler.WALL_WORTH_OF_COST,
			"and it is no wall by cost (%.1f points to walk through it, where %.1f makes a wall)"
			% [row.walk_through_cost(), EventScheduler.WALL_WORTH_OF_COST])

## **What a row says of its coming** (`EventDef.announces_its_coming()`), the screen-edge badge's
## rule, checked here once: a badge for anything lethal, and otherwise only for what comes faster
## than she walks; nothing for a row that does not telegraph. How fast a row comes
## (`approach_speed()`) is its chase speed for a pursuer, and every row it announces has a
## silhouette for the badge to carry.
func _test_a_row_says_whether_its_coming_is_announced_and_how_fast(t: TestRunner) -> void:
	var walk := Tuning.WALK_SPEED
	var robber := Shipped.rows().by_id("alley_robbery")
	t.check(robber.announces_its_coming(walk) and robber.announces_its_coming(walk * 10.0),
			"a lethal row is announced however fast she walks")
	var truck := Shipped.rows().by_id("fire_truck")
	t.check(not truck.ends_the_day() and truck.announces_its_coming(walk),
			"a fire engine, which does not end the day, is announced: it is faster than her walk")
	t.check(not truck.announces_its_coming(truck.approach_speed()),
			"and not to somebody walking as fast as it comes")
	t.check(not Shipped.rows().by_id("loose_dog").announces_its_coming(walk),
			"a row that does not telegraph its coming is not announced")
	t.check(not Shipped.rows().by_id("dog_walker").announces_its_coming(walk),
			"nor a mover she can outwalk")
	t.close_to(robber.approach_speed(), robber.chase_speed(), "a pursuer comes at its chase speed")
	for row in CatalogueRows.every():
		if row.announces_its_coming(walk):
			t.check(not EventPictures.icon_for(row.picture()).is_empty(),
					"'%s' is announced and has a silhouette for its badge" % row.id())
		if row.ends_the_day():
			t.check(row.lethal_reach() > 0.0, "'%s' ends the day within a reach" % row.id())

## **`as_warned_first()` keeps the row's body pieces, as every other copy of a row does** (`at_heat()`,
## `EventDef.for_day()`, `EventCatalogue.neighbor_heading_home()`, `SealPlanner`'s
## variants: each shares the row's body part) — a copy that lost its pieces would quietly go
## back to one body spanning its whole shape. `car_accident` is the row with more than one
## piece, so it stands in for a multi-part row sent through a warning first; its own telegraph
## is too short to clear the flat floor a warned-first row is held to, so the duplicate's
## telegraph is widened first.
func _test_as_warned_first_keeps_the_pieces_too(t: TestRunner) -> void:
	var crash := Shipped.rows().by_id("car_accident")
	t.check(crash.body().declared_pieces().size() >= 2,
			"'car_accident' has at least two solid parts (%d), so the copy below cannot pass vacuously"
			% crash.body().declared_pieces().size())
	var widening := crash.redraft()
	widening.warning(WarningSpec.lasting(5.0))
	var widened := widening.build()
	var warned := widened.as_warned_first()
	t.check(warned.validate(), "the widened telegraph clears the flat warned-first floor")
	t.check(warned.body().declared_pieces().size() == crash.body().declared_pieces().size(),
			("as_warned_first() keeps %d solid part(s), the row's own %d"
			% [warned.body().declared_pieces().size(), crash.body().declared_pieces().size()]))

## **The dog walker, the patrol and the convoy are sent ahead of her** (inbox #1460 in silky-lemur), and drawn by no
## unit on any day. The copy the director sends (`EventDef.as_sent_ahead()`) validates: the dog
## walker comes down her line created at once, with no badge, its field short of where it is
## created; the patrol comes down the road created at once; the convoy is warned of first in its
## lane, held to the flat minimum a warning first owes and its badge alone at most the ceiling. A
## row the director does not send is its own copy.
func _test_a_row_sent_ahead_of_her_is_sent_as_its_own_copy(t: TestRunner) -> void:
	for id: String in ["dog_walker", "police_patrol", "military_convoy"]:
		var def := Shipped.rows().by_id(id)
		var drawn := false
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			drawn = drawn or def.is_drawn_by_units(day, "")
		t.check(def.is_sent_ahead() and not drawn,
				"'%s' is sent ahead of her and drawn by no unit on any day" % id)
		var sent := def.as_sent_ahead()
		t.check(sent != def and sent.validate() and sent.is_sent_ahead(),
				"and the copy the director sends of '%s' is its own and gives what it owes" % id)
	var walker := Shipped.rows().by_id("dog_walker").as_sent_ahead()
	t.check(walker.comes_down_her_line() and not walker.warns_before_it_exists()
			and not walker.announces_its_coming(Tuning.WALK_SPEED)
			and walker.heard_within() < Offscreen.min_boundary(),
			"the dog walker comes down her line created at once, with no badge, outside its own field")
	var patrol := Shipped.rows().by_id("police_patrol").as_sent_ahead()
	t.check(patrol.spawn_mode_on(Tuning.RUN_LENGTH_DAYS) == EventDef.SpawnMode.TOWARD_PLAYER
			and not patrol.comes_down_her_line() and not patrol.warns_before_it_exists(),
			"the patrol comes down the road toward her, created at once")
	var convoy := Shipped.rows().by_id("military_convoy").as_sent_ahead()
	t.check(convoy.is_warned_in_its_lane() and convoy.warns_before_it_exists()
			and is_equal_approx(convoy.minimum_telegraph(), Tuning.OFFSCREEN_WARNING_MIN)
			and convoy.warned_for() <= Tuning.WARNING_ALONE_MAX + 0.001
			and convoy.warning_time() + 0.001 >= convoy.minimum_telegraph(),
			"the convoy is warned of first in its lane, its badge alone %.2fs and "
			% convoy.warned_for() + "owed the flat %.2fs" % Tuning.OFFSCREEN_WARNING_MIN)
	var cafe := Shipped.rows().by_id("cafe_tables")
	t.check(not cafe.is_sent_ahead() and cafe.as_sent_ahead() == cafe and cafe.is_drawn_by_units(1, ""),
			"a row the director does not send is its own copy, and a unit draws it")

## **A body on a pavement has to fit on the pavement — the whole of it, not the lane it happened to
## be planned on.** `_draw_spread` and its cousins draw a body at exactly the width `obstructs_within()`
## says, and `EventInstance.setup()` centres a stationary, unpinned body on the pavement band before
## either the drawing or `EventBody.go_down()`'s collision shape ever reads its position — so the
## width is a promise about where she can walk and the promise is kept against the band a `SIDEWALK`
## placement actually offers, not against whichever of its two lanes the scheduler rolled. `SQUARE`,
## `PARK` and `ALLEY` are wide open and carry no bound here; a tile type with no clearance defined is
## skipped rather than treated as a failure.
##
## **Blind spot, not a hole this test can close:** `barricade` lists no `ground_kinds()` of its
## own — it is a spawn sited wherever `military_convoy` stopped rather than placed by
## `ground_kinds()` — so the loop below never sees it and a future regression on its
## `obstructs_within()` would pass silently. Checked by hand instead: it lands on `ROAD` (its
## spawning row's own placement), and 62px sits inside `_carriageway_spread_clearance()`.
## (`burnt_shell`, the other row with no placement, has no body to fit.)
##
## **The same blind spot covers every seal-only row** (`fallen_tree`, `car_accident`,
## `skip`, `scaffolding`, `burst_water_main`, `works_fence`, `moving_van`, `burnt_out_car`,
## `collapsed_frontage`) — none lists a `ground_kinds()` either, since `SealPlanner` sites them
## directly from the street lattice rather than through `EventScheduler`'s tile pool. Their
## clearance is checked in `tests/test_seals.gd` instead, against the street's own width
## rather than a single tile's, which is the ground they actually stand on.
func _test_a_spread_body_fits_the_ground_it_stands_on(t: TestRunner) -> void:
	var checked := 0
	for def in CatalogueRows.every():
		if not _SPREAD_LOOKS.has(def.picture()) or def.ground_kinds().is_empty():
			continue
		# A body that takes its length from its street is as long as the street says, from the kerb it
		# stands on; `_test_a_roadblock_covers_its_own_sidewalk_and_the_road()` and
		# `_test_a_closing_roadblock_covers_all_of_its_street()` hold what that length leaves open.
		if def.body().spans_a_street():
			continue
		var half := maxf(11.0, def.obstructs_within())
		for tile_type in def.ground_kinds():
			var clearance := INF
			if tile_type == GameEnums.TileType.SIDEWALK:
				clearance = _sidewalk_spread_clearance()
			elif tile_type == GameEnums.TileType.ROAD or tile_type == GameEnums.TileType.CROSSING:
				clearance = _carriageway_spread_clearance()
			if clearance == INF:
				continue
			checked += 1
			t.check(half <= clearance,
					"'%s' draws %.0fpx wide, which fits the %.0fpx that a %d-type tile clears"
					% [def.id(), half * 2.0, clearance * 2.0, tile_type])
	t.check(checked >= 5, "and the rule covers the catalogue's spread rows (%d checks)" % checked)

## **A fence centred on its sidewalk is in the way on both its lanes**, stated as the arithmetic that decides it rather
## than as a distance: with `construction` centred on the band, no point on the pavement is far enough from it to clear
## `obstructs_within() + PLAYER_BODY_RADIUS`. What every other row that shuts a sidewalk leaves of it is
## `tests/test_sidewalk_is_shut.gd`'s, the vans parked across theirs included.
func _test_a_centred_fence_reaches_past_both_edges_of_its_sidewalk(t: TestRunner) -> void:
	var barrier := Shipped.rows().by_id("construction")
	var half_band := Lattices.game().sidewalk() * Tuning.TILE_SIZE * 0.5
	t.check(barrier.obstructs_within() + Tuning.PLAYER_BODY_RADIUS > half_band,
			"a centred 'construction' (%.0fpx + %.0fpx pram) reaches past either edge of the %.0fpx "
			% [barrier.obstructs_within(), Tuning.PLAYER_BODY_RADIUS, half_band * 2.0]
			+ "band, so it seals the whole pavement rather than one lane of it")

## **A roadblock covers its own sidewalk and the road, and leaves the far sidewalk whole** ("okay
## let's use the one sidewalk has to be open and match the roadblocks size to one sidewalk + road",
## inbox #1465 in spry-plover). On a hand-drawn street of each axis, on the game's lattice and on one whose
## streets are seven tiles wide up the screen and six across it, a roadblock put on either
## carriageway lane (the row the plan holds for that street) leaves no strip of 28px between the
## frontage on its own side and the far kerb that she could pass, and leaves the far sidewalk whole,
## read along the band's own line through where its body stands (`BodyStance.center()`) and
## the shape the row collides as. The map is real because the guarantee is the row's width and
## where the map stands it together: neither alone says where the band ends. On a road wider than a
## sidewalk the band, standing on the kerb, leaves a strip of the road short of the far kerb narrower
## than she is.
func _test_a_roadblock_covers_its_own_sidewalk_and_the_road(t: TestRunner) -> void:
	for lattice in SpanningStreets.lattices():
		var map := CityMap.new(lattice)
		var off_the_corridor := lattice.widest_street() + 3
		var sidewalk := float(lattice.sidewalk() * Tuning.TILE_SIZE)
		var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice)
		for across_x: bool in [true, false]:
			# A street whose width lies along x runs up the screen.
			var section := lattice.streets(across_x)
			var street := section.width_px()
			for offset: int in section.width():
				var tile := Vector2i(offset, off_the_corridor) if across_x \
						else Vector2i(off_the_corridor, offset)
				map.set_tile(tile, GameEnums.TileType.ROAD if section.is_road(offset)
						else GameEnums.TileType.SIDEWALK)
			var across := Vector2.RIGHT if across_x else Vector2.DOWN
			for lane: int in [lattice.sidewalk(), section.width() - lattice.sidewalk() - 1]:
				var tile := Vector2i(lane, off_the_corridor) if across_x \
						else Vector2i(off_the_corridor, lane)
				var placed := map.tile_to_world(tile)
				var row := EventPlan.new(rows.by_id("roadblock"), placed).row()
				var shape := row.ground_shape()
				var stance := BodyStance.of(map, row, placed, Vector2.RIGHT)
				var stands := stance.center()
				var axis := stance.pieces()[0].axis()
				var own_low := lane * 2 < section.width()
				var own_edge := 0.0 if own_low else street
				var far_kerb := street - sidewalk if own_low else sidewalk
				var far_edge := street if own_low else 0.0
				var toward_far := 1.0 if own_low else -1.0
				var name := "a roadblock in the lane at %.0fpx across %s street of %d tiles" \
						% [placed.dot(across), "a north-south" if across_x else "an east-west", section.width()]
				t.check(_solid_across(shape, stands, axis, placed, across, own_edge + toward_far * 0.5),
						"%s covers its own sidewalk to the frontage" % name)
				t.check(not _solid_across(shape, stands, axis, placed, across, own_edge - toward_far * 0.5),
						"%s stands nothing past its own frontage, over the buildings" % name)
				var open_run := 0.0
				var widest_open := 0.0
				var at_own := own_edge + toward_far * 0.5
				while (far_kerb - at_own) * toward_far > 0.0:
					open_run = 0.0 if _solid_across(shape, stands, axis, placed, across, at_own) \
							else open_run + 1.0
					widest_open = maxf(widest_open, open_run)
					at_own += toward_far
				t.check(widest_open < Tuning.PLAYER_BODY_RADIUS * 2.0,
						"%s leaves no strip she can pass between its frontage and the far kerb (%.0fpx)"
						% [name, widest_open])
				var open := 0.0
				var at_across := far_kerb + toward_far * 0.5
				while (far_edge - at_across) * toward_far > 0.0:
					if not _solid_across(shape, stands, axis, placed, across, at_across):
						open += 1.0
					at_across += toward_far
				t.check(open >= sidewalk,
						"%s leaves the far sidewalk whole: %.0f of its %.0fpx open" % [name, open, sidewalk])

## **The closing roadblock covers all of its street.** On a hand-drawn street of each axis,
## a closing roadblock put on either carriageway lane stands on the street's middle and is solid
## from the frontage on one side to the frontage on the other, both sidewalks included.
func _test_a_closing_roadblock_covers_all_of_its_street(t: TestRunner) -> void:
	for lattice in SpanningStreets.lattices():
		var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice)
		var catalogue_row := rows.by_id("closing_roadblock")
		t.check(catalogue_row != null and catalogue_row.stands_mid_street()
				and not catalogue_row.stands_at_its_kerb(), "the catalogue carries a roadblock that closes its street")
		if catalogue_row == null:
			return
		var map := CityMap.new(lattice)
		var off_the_corridor := lattice.widest_street() + 3
		for across_x: bool in [true, false]:
			var section := lattice.streets(across_x)
			var street := section.width_px()
			for offset: int in section.width():
				var tile := Vector2i(offset, off_the_corridor) if across_x \
						else Vector2i(off_the_corridor, offset)
				map.set_tile(tile, GameEnums.TileType.ROAD if section.is_road(offset)
						else GameEnums.TileType.SIDEWALK)
			var across := Vector2.RIGHT if across_x else Vector2.DOWN
			for lane: int in [lattice.sidewalk(), section.width() - lattice.sidewalk() - 1]:
				var tile := Vector2i(lane, off_the_corridor) if across_x \
						else Vector2i(off_the_corridor, lane)
				var placed := map.tile_to_world(tile)
				var row := EventPlan.new(catalogue_row, placed).row()
				var shape := row.ground_shape()
				var stance := BodyStance.of(map, row, placed, Vector2.RIGHT)
				var stands := stance.center()
				var axis := stance.pieces()[0].axis()
				var name := "a closing roadblock in the lane at %.0fpx across a street of %d tiles" \
						% [placed.dot(across), section.width()]
				t.check(is_equal_approx(stands.dot(across), street * 0.5),
						"%s stands on the middle of its street (%.0f)" % [name, stands.dot(across)])
				var open := 0
				var at_across := 0.5
				while at_across < street:
					if not _solid_across(shape, stands, axis, placed, across, at_across):
						open += 1
					at_across += 1.0
				t.check(open == 0, "%s leaves %d px of its street open" % [name, open])
				t.check(not _solid_across(shape, stands, axis, placed, across, -0.5)
						and not _solid_across(shape, stands, axis, placed, across, street + 0.5),
						"%s stands nothing past either frontage" % name)

## **What spans a street is as long as the street it stands on is wide**: on a lattice whose streets are
## seven tiles wide up the screen and six across it, a plan of the roadblock, the closing roadblock or the
## door's boom on a road tile of each direction holds the row as long as that street. The roadblock reaches
## half the street less a sidewalk's from its kerb, the closing one half the street from its middle and the
## boom half the road from its own; the row the catalogue holds, before it stands anywhere, is the one for
## the widest street, and a plan placed nowhere (a junction box) keeps it. Where the two directions' streets are
## as wide in px, the plan's row is the catalogue's on both.
func _test_a_body_that_spans_its_street_is_as_long_as_the_street_it_stands_on_is_wide(t: TestRunner) -> void:
	for lattice in SpanningStreets.lattices():
		var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice)
		for id: String in ["roadblock", "closing_roadblock", "checkpoint_gate"]:
			var row := rows.by_id(id)
			var widest := lattice.streets(lattice.up().width_px() >= lattice.across().width_px())
			for vertical: bool in [true, false]:
				var street := lattice.streets(vertical)
				var at := lattice.grid().middle_of(_on_a_road_of(lattice, vertical))
				var plan := EventPlan.new(row, at)
				var expected := _spanning_reach(id, street)
				var name := "%s on a street of %d tiles running %s" % [id, street.width(),
						"up the screen" if vertical else "across it"]
				t.check(is_equal_approx(plan.obstructs_within(), expected),
						"%s reaches %.0fpx either way (%.0f)" % [name, expected, plan.obstructs_within()])
				t.check(is_equal_approx(row.obstructs_within(), plan.obstructs_within())
						== is_equal_approx(expected, _spanning_reach(id, widest)),
						"%s: the row the catalogue holds is the one for the widest street" % name)
				var junction := EventPlan.new(row, lattice.grid().middle_of(lattice.box_rect(Vector2i.ONE).get_center()))
				t.check(is_equal_approx(junction.obstructs_within(), row.obstructs_within()),
						"%s: a plan in a junction box keeps the row as it is" % id)

## **Every row keeps its contract on both kinds of street**, cold and at the rungs its heat turns it into a hunter:
## the row a plan holds there (`EventDef.on_the_street_at()`) is as long as the street makes it, which moves how
## near she comes to it and so what its catch, its core and its telegraph are held against.
func _test_every_row_is_fair_on_both_kinds_of_street(t: TestRunner) -> void:
	var lattice := Lattices.game()
	var refitted := 0
	for def in CatalogueRows.every():
		for level: int in [0, EventDef.HEAT_HUNTS_LEVEL, Tuning.RESISTANCE_GOAL]:
			var row := def.at_heat(level, EventCatalogue.shipped_charger_timing())
			for vertical: bool in [true, false]:
				var standing := row.on_the_street_at(lattice.grid().middle_of(_on_a_road_of(lattice, vertical)))
				refitted += int(standing != row)
				t.check(standing.validate(), "event '%s' at heat %d is fair on a street running %s"
						% [def.id(), level, "up" if vertical else "across"])
	t.check(refitted > 0, "some rows are another length on one of them (%d)" % refitted)

## How far `id`, a row that spans its street, reaches either way on `street`: the roadblock half the street less a
## sidewalk's from its kerb, the closing one half the street from its middle and the boom half the road from its own.
static func _spanning_reach(id: String, street: StreetSection) -> float:
	match id:
		"roadblock":
			return (street.width_px() - street.sidewalk_px()) * 0.5
		"closing_roadblock":
			return street.width_px() * 0.5
	return street.road_px() * 0.5

## **Nothing that spans a street reaches past its frontages**, whatever the street: every row of the
## catalogue that takes its length from its street (`BodySpec.spans_a_street()`), as a plan of it
## stands on a road lane of each street of each lattice (`SpanningStreets`, the widest one a lattice of
## nine tiles up the screen and eight across it) and where its kind stands it (the kerb's, the
## middle's, the street's middle for the rest), covers no more than the street's width from the frontage on one side to
## the one on the other. A reach written for the widest street and left on a narrower one would read
## over the buildings, which is what the loop over every spanning row hears first.
func _test_nothing_that_spans_a_street_reaches_past_its_frontages(t: TestRunner) -> void:
	for lattice in SpanningStreets.lattices():
		var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice)
		var map := CityMap.new(lattice)
		var off_the_corridor := lattice.widest_street() + 3
		var spanning := 0
		for across_x: bool in [true, false]:
			var section := lattice.streets(across_x)
			for lane: int in [section.road_start(), section.road_end() - 1]:
				var tile := Vector2i(lane, off_the_corridor) if across_x \
						else Vector2i(off_the_corridor, lane)
				var placed := map.tile_to_world(tile)
				var across := Vector2.RIGHT if across_x else Vector2.DOWN
				for def in CatalogueRows.of(rows):
					if not def.body().spans_a_street():
						continue
					spanning += 1
					var where := placed
					if not def.stands_at_its_kerb() and not def.stands_mid_street():
						where += across * (section.width_px() * 0.5 - placed.dot(across))
					var plan := EventPlan.new(def, where)
					var stands := BodyStance.of(map, plan.row(), where, Vector2.RIGHT).center()
					var reach := plan.obstructs_within()
					var low := stands.dot(across) - reach
					var high := stands.dot(across) + reach
					t.check(low >= -0.5 and high <= section.width_px() + 0.5,
							"'%s' on a street of %d tiles (lane %d) covers %.0f to %.0f of its %.0fpx"
							% [def.id(), section.width(), lane, low, high, section.width_px()])
		t.check(spanning >= 12, "the rule covered the rows that span a street (%d)" % spanning)

## Whether `shape`, standing at `stands` with its spine along `axis`, is solid at the point on the
## line across the street through `placed` that lies `at_across` along `across`.
func _solid_across(shape: GroundShape, stands: Vector2, axis: Vector2, placed: Vector2,
		across: Vector2, at_across: float) -> bool:
	var point := placed + across * (at_across - placed.dot(across))
	var local := point - stands
	var spine := Vector2(local.dot(axis), local.dot(axis.orthogonal()))
	return shape.distance_to_spine(spine) <= shape.rounding_radius()

## Stationary vehicles have a side picture and an end picture of their own, and a vehicle drawn in
## several pictures of the same thing (the repair van's three crews, every picture its look draws along
## a street, `LookSpec.variant_at()`) has both for each, none shared with another. Side art fits the circular body's diameter, while end
## art keeps the narrower projection instead of stretching into a square. Which of the two a vehicle
## shows on its street is `tests/test_body_stance.gd`'s, and which crew a repair van is drawn as
## is `tests/test_event_views.gd`'s.
func _test_stationary_vehicles_have_a_side_and_an_end_picture(t: TestRunner) -> void:
	for id: String in ["moving_van", "burnt_out_car", "repair_van"]:
		var def := Shipped.rows().by_id(id)
		var drawn: Array[String] = []
		var crews := _pictures_drawn(def.look())
		t.check(crews.size() == (3 if id == "repair_van" else 1),
				"'%s' is drawn in its pictures %s along a street" % [def.id(), crews])
		for variant in crews:
			var side := EventPictures.stationary_vehicle_texture(def.picture(), true, variant)
			var end := EventPictures.stationary_vehicle_texture(def.picture(), false, variant)
			var side_extent := EventPictures.stationary_vehicle_extent(
					side, true, def.obstructs_within() * 2.0)
			var end_extent := EventPictures.stationary_vehicle_extent(
					end, false, def.obstructs_within() * 2.0)
			t.check(side != end, "'%s' (%d) has distinct side and end artwork" % [def.id(), variant])
			t.check(is_equal_approx(side_extent.x, def.obstructs_within() * 2.0),
					"'%s' (%d) side view fits the diameter of its solid body" % [def.id(), variant])
			t.check(end_extent.is_equal_approx(EventPictures.native_size(end))
					and end_extent.x < side_extent.x,
					"'%s' (%d) end view keeps its narrower authored projection" % [def.id(), variant])
			for picture: String in [side, end]:
				t.check(not drawn.has(picture),
						"'%s' (%d) draws %s in no other of its pictures" % [def.id(), variant, picture])
				drawn.append(picture)

## **The pictures a look draws along a block of an east-west and of a north-south street**, as the
## game reads them (`LookSpec.variant_at()`), in order: `[0]` for a look with one picture.
static func _pictures_drawn(look: LookSpec) -> Array[int]:
	var drawn: Array[int] = []
	for i in 12:
		for tile: Vector2i in [Vector2i(60 + i, 70), Vector2i(70, 60 + i)]:
			var picture := look.variant_at(tile)
			if not drawn.has(picture):
				drawn.append(picture)
	drawn.sort()
	return drawn

## **A whole-scene hard seal has to use a distinct authored picture on either axis.**
## `EventPictures.wide_scene_texture` is the pure selector this pins: on an east-west street
## (`vertical` true) it returns the directional asset. That the drawn body spans the obstruction
## at the ground point is `tests/test_event_views.gd`'s, read off what a `fallen_tree` drawn on
## either axis was told to draw.
func _test_a_wide_scene_faces_its_street(t: TestRunner) -> void:
	var horizontal := EventPictures.wide_scene_texture(EventDef.Look.FALLEN_TREE, false)
	var vertical := EventPictures.wide_scene_texture(EventDef.Look.FALLEN_TREE, true)
	t.check(horizontal == EventPictures.FALLEN_TREE,
			"a north-south street draws the horizontally-composed picture")
	t.check(vertical == EventPictures.FALLEN_TREE_VERTICAL,
			"an east-west street draws its directional picture, not the same one relabelled")
	t.check(horizontal != vertical, "and the two are not the same asset")

	# The other three whole-scene rows carry the same guarantee — checked once each rather than
	# re-running the segment arithmetic, since `wide_scene_texture`'s own match is what could
	# regress silently if a future picture forgot its vertical sibling.
	for look: EventDef.Look in [EventDef.Look.CAR_ACCIDENT, EventDef.Look.BURST_MAIN,
			EventDef.Look.WORKS_FENCE]:
		var wide := EventPictures.wide_scene_texture(look, false)
		var tall := EventPictures.wide_scene_texture(look, true)
		t.check(not wide.is_empty() and not tall.is_empty() and wide != tall,
				"look %d has two distinct assets, one per street orientation" % look)

	# `""`, not `null`: a picture is a repository path here, and "no authored contact art" is an
	# empty one. Asked as `is_empty()` rather than against `null`, which a `String` is never equal
	# to — the shape that made the fallen tree's check below fail and the crash's pass vacuously.
	var crash_wide := EventPictures.wide_scene_texture(EventDef.Look.CAR_ACCIDENT, false)
	var crash_tall := EventPictures.wide_scene_texture(EventDef.Look.CAR_ACCIDENT, true)
	t.check(not EventPictures.wide_scene_shadow(crash_wide).is_empty()
			and not EventPictures.wide_scene_shadow(crash_tall).is_empty(),
			"both crash directions carry contact shadows instead of a street-wide slab")
	t.check(EventPictures.wide_scene_shadow(
			EventPictures.wide_scene_texture(EventDef.Look.FALLEN_TREE, false)).is_empty(),
			"a continuous fallen tree keeps the generic wide-scene shadow")

## **A crash is two cars, solid to less than the street it closes.** *(2026-09-12: "a car crash
## right now has a full bounding box even though there are gaps in the sprite. the bounding box
## should only be the crashed cars".)* Where its cars stand on a street, and the lanes that leaves
## her, is `tests/test_body_stance.gd`'s; that a live crash registers a collision shape per car is
## `tests/test_event_phase.gd`'s.
func _test_a_crash_is_two_cars_solid_inside_the_street_it_closes(t: TestRunner) -> void:
	var crash := Shipped.rows().by_id("car_accident")
	t.check(crash.body().declared_pieces().size() == 2, "a crash is two cars, so it puts down two bodies")
	t.check(crash.solid_reach() < crash.obstructs_within(),
			"and it is solid to %.0fpx inside the %.0fpx of street it closes"
			% [crash.solid_reach(), crash.obstructs_within()])

## Every other row is exactly one piece at its own origin, so nothing but the crash changed shape.
func _test_every_other_row_is_one_body(t: TestRunner) -> void:
	for def in CatalogueRows.every():
		if def.body().declared_pieces().size() > 1:
			continue
		var expected := 1 if def.body().ground_shape() != null else 0
		t.check(def.body().pieces().size() == expected,
				"'%s' is one body, or none where it has no shape (%d)" % [def.id(), expected])
		if def.obstructs_within() > 0.0:
			t.check(is_equal_approx(def.solid_reach(), def.obstructs_within()),
					("'%s' is solid exactly as far as it closes ground (%.1f vs %.1f): the two "
					+ "readings of a body only come apart for a row that is several")
					% [def.id(), def.solid_reach(), def.obstructs_within()])

## No two rows draw the same picture, and the rows that draw nothing are named.
##
## The `NONE` exemption is spelled out rather than skipped, because `look` has no useful default
## any more — a row that forgets to choose one is invisible, which is the quietest way for an
## event to stop working.
func _test_no_two_rows_draw_the_same_picture(t: TestRunner) -> void:
	# Two rows are legitimately invisible: something else already draws the ground they stand
	# on, or a mast's own picture carries its curfew announcement too (`EventCatalogue.
	# _curfew_announce()`). The finale's explosion has a picture of its own and draws it only in its
	# screen-edge badge: the whole of the row is that it happens somewhere she cannot see, and what
	# it leaves behind is a different row.
	var invisible := ["playground", "curfew_announce"]
	var explosion := Shipped.rows().by_id("finale_explosion")
	t.check(explosion.picture() == EventDef.Look.EXPLOSION
			and not explosion.look().is_drawn_in_the_world(),
			"'finale_explosion' is drawn only in its badge, nothing of it in the world")
	var owner_of := {}
	for def in CatalogueRows.every():
		if def.picture() == EventDef.Look.NONE:
			t.check(invisible.has(def.id()), "'%s' draws nothing on purpose" % def.id())
			continue
		t.check(not owner_of.has(def.picture()),
				"'%s' has a picture of its own (else shared with '%s')"
				% [def.id(), owner_of.get(def.picture(), "")])
		owner_of[def.picture()] = def.id()
	for id: String in invisible:
		var def := Shipped.rows().by_id(id)
		t.check(def != null and def.picture() == EventDef.Look.NONE,
				"'%s' is still one of the invisible ones" % id)
	t.check(owner_of.size() >= 25,
			"and the catalogue draws %d different things" % owner_of.size())

## **The crater an explosion leaves takes one lane of its street and leaves the other**
## (`EventCatalogue._lane_crater()`; minty-lemur #785, trucks first among what she
## meets): a burst goes off on a road tile, the middle of one lane, and the body it leaves there
## covers the middle of that tile alone (`GroundShape.tiles_under()`, the tiles a car is stopped
## on), so the lane a tile across, and the tiles before and after it along its own lane, stay a
## car's.
func _test_the_explosions_crater_leaves_the_other_lane(t: TestRunner) -> void:
	var crater := Shipped.rows().by_id(Shipped.rows()
			.by_id("finale_explosion").leaves_behind())
	var tiles := crater.ground_shape().tiles_under(TileGrid.even(), Vector2(10.5, 7.5) * Tuning.TILE_SIZE)
	t.check(crater.has_a_body() and tiles.size() == 1 and tiles[0] == Vector2i(10, 7),
			"the crater '%s' covers its own lane's tile and no other: %s" % [crater.id(), tiles])

## **A row that comes down a sidewalk toward her on foot, slower than she walks, is not heard at the far column of
## her line**: its line reach stays under the distance from a sidewalk's curb edge to the column against the
## buildings across the street (`WayAcrossRule`'s place across, inbox #2139 in curly-bison), at every heat. The dog walker, the one such row, is under it. The same row widened to the bound is
## held and one a hair under is not, the same widened row at her walking speed is not held, nor is a car that keeps
## to the carriageway however far it is heard.
func _test_a_slow_row_down_her_sidewalk_is_not_heard_at_the_far_column(t: TestRunner) -> void:
	var rows := Shipped.rows()
	var walker := rows.by_id("dog_walker")
	# From the curb (the road's first tile's start) to the middle of the column against the buildings across the
	# street, on whichever of the two directions' streets has it nearer.
	var far_column := INF
	for street: StreetSection in [Lattices.up(), Lattices.across()]:
		far_column = minf(far_column, street.width_px() - street.frontage_tile_px() * 0.5
				- street.px_of(street.road_start()))
	for level in range(0, EventCatalogue.heat_levels()):
		var heated := rows.heated(walker, level)
		t.check(not heated.is_heard_at_the_far_column(),
				"the dog walker at heat %d reaches %.1fpx, under the far column's %.1fpx"
				% [level, heated.line_reach(), far_column])
	var low := walker.field().heard_within()
	var high := far_column * 4.0
	for _step in 40:
		var middle := (low + high) * 0.5
		if _widened(walker, middle).is_heard_at_the_far_column():
			high = middle
		else:
			low = middle
	t.check(_widened(walker, high).is_heard_at_the_far_column() and not _widened(walker, low).is_heard_at_the_far_column()
			and high - low < 0.01 and _widened(walker, low).line_reach() < far_column
			and _widened(walker, high).line_reach() >= far_column,
			"the walker widened to the bound is held and a hair under it is not (outer %.2fpx)" % high)
	var at_her_pace := _widened(walker, high).redraft()
	at_her_pace.route(_route_at_another_speed(walker.route(), Tuning.WALK_SPEED))
	t.check(not at_her_pace.build().is_heard_at_the_far_column(), "the same row at her walking speed is not held")
	var patrol := rows.by_id("police_patrol")
	var loud_car := patrol.redraft()
	loud_car.field(patrol.field().reaching(far_column * 4.0))
	var car := loud_car.build()
	t.check(car.keeps_to_the_carriageway() and car.line_reach() >= far_column
			and not car.is_heard_at_the_far_column(),
			"a car on the carriageway is not held however far it is heard (%.1fpx)" % car.line_reach())

## **What a row reaches and fills is held to the street that binds**, on the widths the player chose, worked out by hand:
## the far column is 150 px from the curb on a street across (96 of road, 72 of sidewalk less half its tile of 36)
## and 188 on one up, so a row on foot down her sidewalk is held from 150; two lanes of a sidewalk are 36 px apart on
## the one and 40 on the other, so a reach of 36 takes the far lane; a body spread over a sidewalk fits the 72; and
## the leaf blower's loud core covers the 80.
func _test_a_reach_is_held_to_the_street_of_the_players_that_binds(t: TestRunner) -> void:
	var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), Lattices.the_players_streets())
	var walker := rows.by_id("dog_walker")
	for pair: Array in [[149.0, false], [150.5, true], [187.0, true]]:
		var reach: float = pair[0]
		var low := 1.0
		var high := reach * 8.0
		for _step in 40:
			var middle := (low + high) * 0.5
			if _widened(walker, middle).line_reach() < reach:
				low = middle
			else:
				high = middle
		t.check(_widened(walker, high).is_heard_at_the_far_column() == bool(pair[1]),
				"a walker whose line reach is %.1f px %s held" % [reach, "is" if pair[1] else "is not"])
		t.check(_widened(walker, high).reaches_the_far_lane(), "and takes the far lane of her sidewalk")
	t.check(rows.by_id("construction").obstructs_within() == 36.0, "boards across a sidewalk are 36 px either side of its middle")
	t.check(rows.by_id("leaf_blower").field().core_reach() == 80.0, "the leaf blower's core is the wider sidewalk's width")

## **A row written for the widest street is written for the one widest in px, not the one of most tiles**: where one
## direction's streets are six tiles and 264 px wide and the other's seven tiles and 240, a roadblock across the whole
## street reaches 132 px either way, whichever direction is which.
func _test_the_widest_street_is_the_one_widest_in_px(t: TestRunner) -> void:
	for lattice: StreetLattice in [Lattices.of(10, 2, 3, 2, 72, 96, 80, 104), Lattices.of(10, 2, 2, 3, 80, 104, 72, 96)]:
		var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice)
		var reach := rows.by_id("closing_roadblock").obstructs_within()
		t.check(reach == 132.0, "with streets up %.0f px wide in %d tiles and across %.0f in %d, the roadblock reaches 132 px (%.0f)"
				% [lattice.up().width_px(), lattice.up().width(), lattice.across().width_px(), lattice.across().width(), reach])

## **Every row is fair on every street a run may be started on** (`CitySizes`): at the ends of the ranges of a sidewalk
## and a road, and between, no row is refused as it loads. A sidewalk 4 px wider than the range is one a parked van no
## longer shuts, which is what ends the range (`tests/probes/city_sizes_rows.gd`).
func _test_every_row_is_fair_on_every_street_a_run_may_have(t: TestRunner) -> void:
	for setting: String in ["streets-up", "streets-across"]:
		for sidewalk: int in [CitySizes.SIDEWALK_PX.x, 80, CitySizes.SIDEWALK_PX.y]:
			for road: int in [CitySizes.ROAD_PX.x, CitySizes.ROAD_PX.y]:
				var lattice := Lattices.asked_for({setting: "%d,%d" % [sidewalk, road]})
				var refused: Array[String] = []
				for row in CatalogueRows.of(EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice)):
					# As it is written, for the wider of the two streets, and as it stands on each.
					for tile: Vector2i in [Vector2i.ZERO, _on_a_road_of(lattice, true), _on_a_road_of(lattice, false)]:
						var standing := row if tile == Vector2i.ZERO \
								else row.on_the_street_at(lattice.grid().middle_of(tile))
						if not standing.validate():
							refused.append(row.id())
				t.check(refused.is_empty(), "%s of %d and %d: no row is refused (%s)" % [setting, sidewalk, road, refused])

## A tile on the road of a street of `lattice` running up the screen where `vertical` and across it where not, between
## two crossings.
func _on_a_road_of(lattice: StreetLattice, vertical: bool) -> Vector2i:
	var street := lattice.streets(vertical)
	var road_tile := street.start_of(1) + street.road_start()
	var block_tile := lattice.streets(not vertical).end_of(1) + 2
	return Vector2i(road_tile, block_tile) if vertical else Vector2i(block_tile, road_tile)

## `row` with its field reaching `outer` px, built.
func _widened(row: EventDef, outer: float) -> EventDef:
	var draft := row.redraft()
	draft.field(row.field().reaching(outer))
	return draft.build()

## And no two of those pictures are the same texture.
##
## The half a `look` field cannot enforce by itself: two looks whose `_draw_*` reach for the same
## sprite are the old failure with more enum rows in front of it. `EventPictures.icon_for()` is
## the one table of what a look *is*, and it is also what the screen-edge badge draws — so this
## asserts the badge can never again show a delivery van for a fire engine.
func _test_every_look_carries_its_own_silhouette(t: TestRunner) -> void:
	var seen := {}
	for def in CatalogueRows.every():
		if def.picture() == EventDef.Look.NONE:
			continue
		var icon := EventPictures.icon_for(def.picture())
		t.check(not icon.is_empty(), "'%s' has a silhouette a badge could draw" % def.id())
		if icon.is_empty():
			continue
		t.check(not seen.has(icon),
				"'%s' draws %s, which nothing else draws (else '%s')"
				% [def.id(), icon.get_file(), seen.get(icon, "")])
		seen[icon] = def.id()

## **The silhouette is the badge's body and, for a vehicle that rolls, its wheels over it**: what the
## screen-edge badge draws.
func _test_the_silhouette_is_the_badges_body_and_wheels(t: TestRunner) -> void:
	for def in CatalogueRows.every():
		if def.picture() == EventDef.Look.NONE:
			continue
		var names := EventPictures.silhouette_of(def.picture())
		var rolls := EventPictures.rolls_on_its_wheels(def.picture())
		t.check(not names.is_empty() and names[0] == StringName(EventPictures.icon_for(def.picture())),
				"'%s' is shown small as its badge's body" % def.id())
		t.check(names.size() == (2 if rolls else 1),
				"'%s' has its wheels over it exactly where it rolls" % def.id())

## **Every row says which thought a thing seen may raise** (`EventDef.thought()`, `ThoughtSpec`), none included:
## the shipped rows, their heated copies, the escape's rows and every copy of a row (`EventDraft.copy()` carries the
## declaration), and a draft that has not said builds a row that is not declared. The neighbor, the chatting mother and
## every row that stands for a passer-by or a thing with a thought of its own declare none
## (inbox #2066 in velvet-kestrel).
func _test_every_row_declares_its_thought(t: TestRunner) -> void:
	var undeclared: Array[String] = []
	for def in _every_row_and_copy():
		if not def.thought().is_declared():
			undeclared.append(def.id())
	t.check(undeclared.is_empty(), "every row declares its thought (not declared: %s)" % ", ".join(undeclared))
	# A row that raises a thought says what she calls the thing, a name `Texts` has, and a loud one the sound it makes.
	var unnamed: Array[String] = []
	var voiceless: Array[String] = []
	for def in _every_row_and_copy():
		if not def.thought().raises():
			continue
		var called := def.thought().called_as()
		if not Texts.THING_NAMES.has(called):
			unnamed.append(def.id())
		if (def.thought().is_to_avoid() or def.thought().is_harmless_with_room()) != Texts.THING_SOUNDS.has(called):
			voiceless.append(def.id())
	t.check(unnamed.is_empty(), "every row that raises a thought is called something she has a name for (not: %s)"
			% ", ".join(unnamed))
	t.check(voiceless.is_empty(), "and exactly the loud ones have a sound she says (not: %s)" % ", ".join(voiceless))
	# A door she may walk through says which it is, the key its hint's line is chosen by.
	t.check(Shipped.rows().by_id("checkpoint_hut").thought().called_as() == WalkThroughHutWatcher.HUT
			and Shipped.rows().by_id("checkpoint_post").thought().called_as() == WalkThroughHutWatcher.POST,
			"the checkpoint's hut and the alley's post say which door they are")
	var nameless_doors: Array[String] = []
	for def in _every_row_and_copy():
		if def.detains_again() and not [WalkThroughHutWatcher.HUT, WalkThroughHutWatcher.POST].has(def.thought().called_as()):
			nameless_doors.append(def.id())
	t.check(nameless_doors.is_empty(), "every door she may walk through says which it is, as `validate()` requires (not: %s)"
			% ", ".join(nameless_doors))
	t.check(ThoughtSpec.to_avoid().called(&"dog").crossed_for().fine_across().called_as() == &"dog",
			"a refinement of a named thought keeps the name")
	var bare := EventDraft.new("bare_row", Lattices.game()).build()
	t.check(not bare.thought().is_declared() and not bare.thought().raises(),
			"a draft that does not declare builds a row that is not declared and raises none")
	var declared := EventDraft.new("declared_row", Lattices.game())
	declared.thought(ThoughtSpec.harmless_quiet())
	t.check(declared.copy().build().thought().is_harmless_quiet(), "and a copy of a draft keeps its declaration")

## Every row of the shipped catalogue and the copies the game builds of them.
func _every_row_and_copy() -> Array[EventDef]:
	var rows := Shipped.rows()
	var found: Array[EventDef] = []
	for def in CatalogueRows.every():
		found.append(def)
		for level in range(1, EventCatalogue.heat_levels()):
			found.append(rows.heated(def, level))
	found.append_array([rows.escape_roadblock(), rows.escape_van(), rows.task_guard(), rows.task_guard_sent(),
			rows.building_fire(), rows.explosion_outside(), rows.neighbor_heading_home(), rows.mast(),
			rows.mark_guard(), rows.door_guard(), rows.lesson_of(rows.by_id("charging_dog"))])
	return found

## **A row that is none of a thing to avoid raises no noise thought, and the rows a lesson is taught on declare what
## the lesson needs**: the dog walker is crossed for, the market stall is fine from across the street, the man
## shouting is crossed for, the food cart is the pinch, the crash seal is a thing to avoid and nothing more.
func _test_the_rows_a_lesson_is_taught_on_declare_what_it_needs(t: TestRunner) -> void:
	var rows := Shipped.rows()
	t.check(rows.by_id("dog_walker").thought().may_be_crossed_for(), "the dog walker may be crossed for")
	t.check(rows.by_id(TutorialLessons.NOISE_PASSED_WIDE).thought().may_be_called_fine_across(),
			"the market stall may be called fine from across the street")
	t.check(rows.by_id(TutorialLessons.PACES_HER_SIDEWALK).thought().may_be_crossed_for(),
			"the man shouting may be crossed for: his own thought is to cross (inbox #2080 in dappled-otter)")
	t.check(rows.by_id(TutorialLessons.A_PINCH).thought().is_harmless_with_room(), "the food cart is harmless with room")
	t.check(rows.by_id(TutorialLessons.SHUTS_HER_SIDEWALK).thought().is_harmless_quiet(),
			"the delivery van that shuts her sidewalk is harmless and quiet")
	var crash := rows.by_id("car_accident").thought()
	t.check(crash.is_to_avoid() and not crash.may_be_crossed_for() ,
			"the crash seal is a thing to avoid and never crossed for")

## **A row that declares a harmless thought has a solid body**: the thought says she passes it on its own sidewalk and
## leaves it room, which is a claim about a thing in her way, and a figure who walks through no body is none.
func _test_a_harmless_row_has_a_solid_body(t: TestRunner) -> void:
	var harmless := 0
	for def in CatalogueRows.every():
		if not (def.thought().is_harmless_quiet() or def.thought().is_harmless_with_room()):
			continue
		harmless += 1
		t.check(def.obstructs_within() > 0.0, "'%s' declares a harmless thought and has a solid body" % def.id())
	t.check(harmless > 0, "the sweep met rows that declare a harmless thought (%d)" % harmless)

## **A row that pursues her, drives, ends the day, inspects her or is a boom declares none**: each has a warning or a
## thought of its own, and a thought of the thing seen about it would be a second one. `SeenThings` asks no
## such question: the declaration is the whole answer.
##
## **But for the army truck**, which drives and is a thing to avoid: its horn warns whoever stands in the road, and what
## she sees and has to act on is the column's rumble, which reaches her on the sidewalk.
func _test_a_row_with_a_warning_of_its_own_declares_no_thought(t: TestRunner) -> void:
	var checked := 0
	for def in _every_row_and_copy():
		if def.id() == "military_convoy":
			t.check(def.drives() and def.thought().is_to_avoid() and not def.thought().may_be_crossed_for(),
					"the army truck drives and is a thing to avoid, never crossed for")
			continue
		if def.pursues() or def.drives() or def.ends_the_day() or def.detains_again() or def.is_a_boom():
			checked += 1
			t.check(not def.thought().raises(), "'%s' has a warning of its own and raises no thought" % def.id())
	t.check(checked > 20, "the sweep met rows with a warning of their own (%d)" % checked)

## **The neighbor and the chatting mother declare none**: a passer-by is neither to avoid nor to point at. The
## neighbor's day-10 copy is the same figure.
func _test_the_neighbor_and_the_chatting_mother_declare_no_thought(t: TestRunner) -> void:
	for id: String in ["neighbor", "chatting_mother"]:
		t.check(not Shipped.rows().by_id(id).thought().raises(), "'%s' raises no thought" % id)
	t.check(not Shipped.rows().neighbor_heading_home().thought().raises(),
			"and the neighbor's copy walking home is the same figure")

## **A row drawn on a building stands nothing on the sidewalk**: no body and no shadow where the
## row is sited, since its picture is on the building behind it. `docs/EVENTS.md`, "Solid things
## are solid": *"a body that disagrees with the picture is a lie about where she can walk,
## whichever way it lies"*, and an invisible body in front of day 8's burnt building is exactly that
## (olive-koala, statement 4: *"the *building* is what needs to be burnt *not* an object next to the
## building!"*).
func _test_a_row_drawn_on_a_building_stands_nothing_on_the_sidewalk(t: TestRunner) -> void:
	for id in _DRAWN_ON_A_BUILDING:
		var def := Shipped.rows().by_id(id)
		t.check(def != null, "the catalogue carries '%s'" % id)
		if not def:
			continue
		t.check(def.obstructs_within() <= 0.0 and def.solid_reach() <= 0.0,
				"'%s' has no body on the sidewalk (obstructs %.0f)" % [id, def.obstructs_within()])
		t.check(not def.look().casts_a_shadow(), "and casts no shadow there")

## **A one-shot is sited on her way, or it is refused** (`EventDef.is_a_one_shot_off_her_way()`,
## which `EventDef.validate()` refuses a row for): a set piece has to be met wherever she goes, and
## one placed at dawn would be met only if she walked there. Day 3's fire, sited from her walk, keeps
## the rule; the same row with its `on_her_way` taken off breaks it; a recurring row with none keeps
## it, since the rule is about one-shots.
func _test_a_one_shot_is_sited_on_her_way(t: TestRunner) -> void:
	var fire := Shipped.rows().by_id("burning_building")
	t.check(not fire.is_a_one_shot_off_her_way(), "day 3's fire, sited from her walk, keeps the rule")
	var unsiting := fire.redraft()
	unsiting.not_sited_from_her_walk()
	var unsited := unsiting.build()
	t.check(unsited.is_a_one_shot_off_her_way(),
			"the same one-shot not sited from her walk is refused")
	t.check(not Shipped.rows().by_id("delivery_van").is_a_one_shot_off_her_way(),
			"a recurring row not sited from her walk keeps it")

## **A row is weighed only on ground it stands on**
## (`EventDef.is_weighed_on_ground_it_cannot_stand_on()`, which `EventDef.validate()` refuses a row
## for): every catalogue row keeps the rule, and a row standing on the sidewalk alone weighed on an
## alley breaks it.
func _test_a_row_is_weighed_only_on_ground_it_stands_on(t: TestRunner) -> void:
	var stray: Array[String] = []
	for def in CatalogueRows.every():
		if def.is_weighed_on_ground_it_cannot_stand_on():
			stray.append(def.id())
	t.check(stray.is_empty(), "every catalogue row is weighed only where it stands (%s)" % [stray])
	var stray_draft := EventDraft.new("bad", Lattices.game())
	stray_draft.ground([GameEnums.TileType.SIDEWALK] as Array[int])
	stray_draft.weighed_on(PlacementGround.Kind.ALLEY, 0.5)
	var bad := stray_draft.build()
	t.check(bad.is_weighed_on_ground_it_cannot_stand_on(),
			"a sidewalk row weighed on an alley is refused")

## **Every copy of a row keeps its weights on the kinds of ground** (`EventDef.weight_on()`): the
## charging dog's copy from day 4 on (`for_day()`, which hands a placement past its day switch a
## copy) and a heated copy (`at_heat()`) of a pressing row weighed on a street answer the row's own
## weight on every ground, and each row's weight on some ground is one the catalogue set, under one,
## not the one its tiles alone would give.
func _test_every_copy_of_a_row_keeps_its_ground_weights(t: TestRunner) -> void:
	var grounds: Array[PlacementGround.Kind] = [PlacementGround.Kind.STREET,
			PlacementGround.Kind.JUNCTION, PlacementGround.Kind.ALLEY, PlacementGround.Kind.OPEN]
	var dog := Shipped.rows().by_id("charging_dog")
	var pressing_draft := EventDraft.new("pressing", Lattices.game())
	pressing_draft.ground([GameEnums.TileType.SIDEWALK] as Array[int])
	pressing_draft.hunt(HuntSpec.pressing())
	pressing_draft.weighed_on(PlacementGround.Kind.STREET, 0.25)
	var pressing := pressing_draft.build()
	for pair: Array in [[dog, dog.for_day(4)], [pressing, pressing.at_heat(Tuning.RESISTANCE_GOAL,
			Shipped.rows().charger_timing())]]:
		var row: EventDef = pair[0]
		var copy: EventDef = pair[1]
		var set_under_one := false
		var kept := true
		for ground in grounds:
			set_under_one = set_under_one or (row.weight_on(ground) > 0.0
					and row.weight_on(ground) < 1.0)
			kept = kept and copy.weight_on(ground) == row.weight_on(ground)
		t.check(copy != row and set_under_one, "'%s' is copied, and weighed under one on a ground"
				% row.id())
		t.check(kept, "and its copy keeps its weight on every kind of ground")

## **The man a vehicle lets out is chosen from the vehicle's live hunt**, so each vehicle that lets
## men out today gets the man it gets today: out of the patrol car at every level it investigates
## his catch is a stop and never the end of the day, out of the night raid's van and the unmarked
## van at every level they hunt it ends the day, and the day's pursuer on foot is the man either
## way. The same vehicle on the same day is handed the same man, and a copy that lets nobody out
## presses by no man.
func _test_the_man_a_vehicle_lets_out_is_chosen_from_its_live_hunt(t: TestRunner) -> void:
	var rows := Shipped.rows()
	var levels := EventCatalogue.heat_levels()
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		var spec := DaySpec.for_day(day)
		var own := rows.on_foot_on(spec)
		for level in range(EventDef.HEAT_INVESTIGATES_LEVEL, levels):
			var patrol := rows.heated(rows.by_id("police_patrol"), level)
			var stopper := rows.man_out_of(patrol, spec)
			t.check(stopper.id() == own.id()
					and not stopper.ends_the_day() and stopper.pursuit().stop_excitement() > 0.0
					and rows.man_out_of(patrol, spec) == stopper,
					"day %d, heat %d: the patrol car's man is %s, whose catch is a stop"
					% [day, level, own.id()])
		for id: String in ["night_raid", "abduction"]:
			for level in range(EventDef.HEAT_HUNTS_LEVEL, levels):
				var van := rows.heated(rows.by_id(id), level)
				var taker := rows.man_out_of(van, spec)
				t.check(taker.id() == own.id()
						and taker.ends_the_day() and taker.pursuit().stop_excitement() == 0.0
						and rows.man_out_of(van, spec) == taker,
						"day %d, heat %d: %s's man is %s, whose catch ends the day"
						% [day, level, id, own.id()])

## **Only the unmarked van's men get out no nearer her than their least gap**: the man its hunt
## lets out keeps `PursuitSpec.least_gap_beside_her()` of his own lunge, whichever day's pursuer on
## foot he is, and is the raid's man in nothing else; the raid's vans stand where they stand and the
## patrol car's man is a stop, so neither keeps one.
func _test_only_the_unmarked_vans_men_keep_a_least_gap(t: TestRunner) -> void:
	var rows := Shipped.rows()
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		var spec := DaySpec.for_day(day)
		var own := rows.on_foot_on(spec)
		var van := rows.man_out_of(Shipped.hunting_van(), spec)
		var raid := rows.man_out_of(rows.heated(rows.by_id("night_raid"), EventDef.HEAT_HUNTS_LEVEL), spec)
		var patrol := rows.man_out_of(Shipped.investigating_patrol(), spec)
		t.check(is_equal_approx(van.gets_out_no_nearer_than(),
				PursuitSpec.least_gap_beside_her(own.standoff_reach())),
				"day %d: the van's man keeps the least gap of %s's lunge (%.0fpx)"
				% [day, own.id(), van.gets_out_no_nearer_than()])
		t.check(raid.gets_out_no_nearer_than() == 0.0 and patrol.gets_out_no_nearer_than() == 0.0,
				"day %d: the raid's man and the patrol car's keep none" % day)
		t.check(van.id() == raid.id() and van.ends_the_day() == raid.ends_the_day()
				and is_equal_approx(van.pursuit().speed(), raid.pursuit().speed())
				and is_equal_approx(van.telegraphs_for(), raid.telegraphs_for()),
				"day %d: and he is the raid's man in nothing but the gap" % day)
	for level in EventCatalogue.heat_levels():
		var van := rows.heated(rows.by_id("abduction"), level)
		t.check(van.keeps_its_mens_least_gap(),
				"heat %d: the unmarked van keeps its men's gap, whether he takes a passer-by or comes for her" % level)

## **A catch by the man who comes for her is the van's, and the van's two men are counted apart**: the
## hunting van's man and the escape van's name their catch as `abduction` and count as `van_hunter`, the man
## who takes a passer-by counts as `van_taker` and catches nobody, and the raid's men and the patrol car's
## keep their own row's name and count.
func _test_a_catch_by_the_vans_man_is_the_vans(t: TestRunner) -> void:
	var rows := Shipped.rows()
	var spec := DaySpec.for_day(10)
	for van: EventDef in [Shipped.hunting_van(), rows.escape_van()]:
		var man := rows.man_out_of(van, spec)
		t.check(man.loss_named_as() == "abduction" and man.charges_counted_as() == "van_hunter",
				"the man out of '%s' who comes for her is the van's: caught as '%s', counted as '%s'"
				% [van.id(), man.loss_named_as(), man.charges_counted_as()])
	var cold := rows.man_out_of(rows.heated(rows.by_id("abduction"), 0), spec)
	t.check(cold.loss_named_as() == cold.id() and cold.charges_counted_as() == "van_taker",
			"the man who takes a passer-by is counted as the taker and names no catch (%s, %s)"
			% [cold.loss_named_as(), cold.charges_counted_as()])
	var raid := rows.man_out_of(rows.heated(rows.by_id("night_raid"), EventDef.HEAT_HUNTS_LEVEL), spec)
	var patrol := rows.man_out_of(Shipped.investigating_patrol(), spec)
	for other: EventDef in [raid, patrol]:
		t.check(other.loss_named_as() == other.id() and other.charges_counted_as() == "",
				"'%s' out of the raid's van or the patrol car keeps his own row's name and count" % other.id())

## **Below the hunting rung the unmarked van's man takes a passer-by and never ends her day or stops
## her; from it he comes for her, and the escape's van always does.** The same two men look the same
## (`EventDef.man_out_of()` is one man made two ways).
func _test_the_unmarked_vans_man_takes_a_passer_by_until_its_rung(t: TestRunner) -> void:
	var rows := Shipped.rows()
	var spec := DaySpec.for_day(8)
	for level in EventCatalogue.heat_levels():
		var van := rows.heated(rows.by_id("abduction"), level)
		var man := rows.man_out_of(van, spec)
		var hunts := level >= EventDef.HEAT_HUNTS_LEVEL
		t.check(man.is_after_a_passer_by() == not hunts and man.ends_the_day() == hunts,
				"heat %d: the van's man %s" % [level, "comes for her" if hunts else "takes a passer-by"])
	var escape := rows.man_out_of(rows.escape_van(), spec)
	t.check(escape.ends_the_day() and not escape.is_after_a_passer_by(),
			"the escape's van's man comes for her")
	for level in EventCatalogue.heat_levels():
		t.check(rows.heated(rows.escape_van(), level) == rows.escape_van(),
				"heat %d: the escape's van answers to no heat" % level)
