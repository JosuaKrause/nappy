extends RefCounted
## Asks the old game's event rows and the pictures they are drawn with every question a part asks of them, and writes the
## answers down for `game/crates/rows/tests/event_rows`, which gives the same in Rust. `ask.gd` runs it, `ask.sh` starts that.
##
## A file is a list of tables. A table begins with a line `# its name` and the names of its columns; each line after it is
## a question and its answers, one a column, with tabs between them. An answer `=` is the one the column of that row gives
## in the first table. A whole number is written out, any other is the 16 digits of its 64 bits.

const QUESTIONS := {
	"row": [
		"id", "ambient_source", "ground_shape", "has_a_body", "takes_its_ground", "solid_reach",
		"is_solid_in_parts", "shuts_a_street_by_its_noise", "moves", "speed", "drawn_as_often",
		"is_weighed_on_ground_it_cannot_stand_on", "most_in_a_day", "lasts_for", "is_sent_ahead",
		"is_set_off_by_a_place", "sets_off_within", "is_warned_in_its_lane", "keeps_to_the_carriageway",
		"departure_speed", "investigates", "presses_by_its_men", "keeps_its_mens_least_gap",
		"its_man_warns_by_his_raised_hand_alone", "names_its_mens_catch", "counts_its_men_as", "lets_out",
		"is_bumped_into", "obstructs_within", "is_a_one_shot_off_her_way", "is_handed_to_her_walk",
		"is_sited_from_her_walk", "stands_at_a_front", "is_a_set_piece_on_her_way", "is_a_mast", "is_scenery",
		"is_a_one_shot", "ground_kinds", "sidewalk_lane", "leaves_a_lane", "shuts_its_sidewalk",
		"stands_off_its_tile_by", "takes_no_corner", "stands_in_ranks", "is_parked_along_its_street",
		"burns_its_front", "calls_in", "own_first_day", "notice_within", "chase_speed", "leaves_its_body",
		"walks_round_buildings", "answers_to_heat", "detain_distance", "is_drawn_to_sack_piles",
		"spans_the_street", "takes_of_a_street", "lethal_reach", "catch_shuts_within", "standoff_reach",
		"gets_out_no_nearer_than", "lunge_is_inside_the_catch", "runs_at_a_passer_by_outside_the_band",
		"takes_a_passer_by_by", "comes_for_her_one_in", "charges_counted_as", "loss_named_as", "validate",
		"minimum_telegraph", "ahead_of_player_lead", "nearest_crouch", "warning_time", "warned_for",
		"holds_still", "waits_for_her", "warns_quietly", "warns_before_it_exists", "nearest_it_is_created",
		"comes_down_her_line", "comes_toward_her", "is_placed_on_the_map", "field_reach", "walk_through_cost",
		"stands_on_its_band_middle", "stands_by_its_lane", "stands_at_its_kerb", "stands_mid_street",
		"stands_off_the_route", "stands_only_in_alleys", "has_a_field", "pulses_every", "peak", "core_rate",
		"core_reach", "datum", "passes_walls", "silent_beyond", "has_a_line_to_avoid", "reaches_the_far_lane",
		"is_heard_at_the_far_column", "line_reach", "loud_within", "comes_all_at_once", "approach_speed",
		"heard_within", "core_within", "ends_the_day", "is_ambient", "drives", "vehicle_ground",
		"drives_at_its_real_size", "turns_on", "pursues", "is_after_a_passer_by", "parks_where_it_arrives",
		"was_sent_at_her", "paces_a_beat", "leaves_behind", "left_behind", "scar_id", "picture",
		"out_of_sight_beyond", "is_a_flock", "detains_her", "detains_for", "detains_again", "is_a_boom",
		"stands_as_a_fixed_body", "counts_as_one_barrier", "telegraphs_for", "telegraphs_its_coming",
		"warns_by_the_raised_hand_alone", "comes_again_every",
	],
	"body": [
		"spans_a_street", "spans", "spans_the_road", "has_a_body", "ground_shape", "stands_on_its_ground",
		"fills_as", "keeps_to_its_house", "loops_as", "vehicles", "row_on_the_road", "obstructs_within",
		"solid_reach", "nearest_side", "is_one_of_a_row", "is_somebody", "is_solid_with_no_shape", "pieces",
		"declared_pieces", "people_beside", "solid_from", "is_a_boom", "is_walked_round", "keeps_off_tree_pits",
		"is_bumped_into", "says_what_it_stands_as", "parks", "says_whether_it_parks", "lies", "drawn_width",
	],
	"field": [
		"has_a_field", "peak", "core_within", "heard_within", "core_rate", "core_reach", "pulses_every",
		"passes_walls", "counts_as_one_barrier", "is_priced_from_its_centre", "silent_beyond",
	],
	"lethal": [
		"ends_the_day",
	],
	"route": [
		"moves", "speed", "kind", "paces_a_beat", "parks_where_it_arrives",
	],
	"flock": [
		"keeps_to_the_ground", "is_a_flock", "count", "spread",
	],
	"look": [
		"picture", "is_drawn_in_the_world", "warning_picture", "casts_a_shadow", "trails_behind",
		"may_be_drawn_as_a_pelican", "flashes_as_it_goes_off", "faces_along_its_street", "guard_sides",
	],
	"hold": [
		"detains_her", "detains_for", "past_its_edge", "detains_again",
	],
	"thought": [
		"is_declared", "raises", "called_as", "may_be_crossed_for",
	],
	"warning": [
		"telegraphs_for", "holds_still", "begins_when_she_sees_it", "over_within", "telegraphs_its_coming",
		"is_warned_first", "warns_by_the_raised_hand_alone", "badge_notice",
	],
	"pursuit": [
		"speed", "start", "warns_for", "stands_for_its_notice", "walk_speed", "lunge_reach", "least_gap",
		"is_after_a_passer_by", "stop_excitement", "leaves_its_body_standing", "is_drawn_over_the_street",
		"walks_round_buildings",
	],
	"notice": [
		"within", "is_quiet",
	],
}

## The constants of `EventPictures` that other parts read.
const NAMES: Array[String] = [
	"CAT_CROUCHED", "CAT_RUNNING", "MOUSE", "MOUSE_B", "PROTESTER", "PROTESTER_POINT_N", "PROTESTER_POINT_NE",
	"PROTESTER_POINT_E", "PROTESTER_POINT_SE", "PROTESTER_POINT_S", "PROTESTER_POINT_SW", "PROTESTER_POINT_W",
	"PROTESTER_POINT_NW", "GUNMAN", "UNMARKED_VAN", "UNMARKED_VAN_FRONT", "UNMARKED_VAN_BACK",
	"UNMARKED_VAN_FRONT_DIAGONAL", "UNMARKED_VAN_BACK_DIAGONAL", "ARMY_TRUCK", "ARMY_TRUCK_FRONT",
	"ARMY_TRUCK_BACK", "ARMY_TRUCK_FRONT_DIAGONAL", "ARMY_TRUCK_BACK_DIAGONAL", "FLAME", "GUARD_SHADOW_RADIUS",
	"BARRICADE_PILE", "CYCLIST", "PIGEON", "PIGEON_DOWN", "FOOD_CART", "FOOD_CART_END", "COLLAPSED_FRONTAGE",
	"EIGHT_VIEW_BY_SECTOR", "NEIGHBOR_BY_VIEW", "NEIGHBOR_BY_VIEW_B", "BUSKER_BY_VIEW", "BUSKER_BY_VIEW_B",
	"POSTER_CREW_BY_VIEW", "POSTER_CREW_BY_VIEW_B", "POSTER_CREW_SQUARE_BY_VIEW", "PROTESTER_BY_VIEW",
	"PROTESTER_BY_VIEW_B", "CHATTING_MOTHER_WALKING_BY_VIEW", "CHATTING_MOTHER_WALKING_BY_VIEW_B",
	"CHATTING_MOTHER_TALKING_BY_VIEW", "MOUSE_BY_VIEW", "MOUSE_BY_VIEW_B", "CAT_CROUCHED_BY_VIEW",
	"CAT_RUNNING_BY_VIEW", "CAT_RUNNING_BY_VIEW_B", "CYCLIST_BY_VIEW", "CYCLIST_BY_VIEW_B", "PELICAN_BY_VIEW",
	"PELICAN_BY_VIEW_B", "PIGEON_BY_VIEW", "PIGEON_DOWN_BY_VIEW", "SQUIRREL_SITTING", "SQUIRREL_SITTING_BY_VIEW",
	"SQUIRREL_RUNNING_BY_VIEW", "SQUIRREL_RUNNING_BY_VIEW_B", "SCHOOLCHILD_A", "SCHOOLCHILD_A_BY_VIEW",
	"SCHOOLCHILD_A_BY_VIEW_B", "SCHOOLCHILD_B_BY_VIEW", "SCHOOLCHILD_B_BY_VIEW_B", "UNMARKED_VAN_BY_VIEW",
	"ARMY_TRUCK_BY_VIEW", "UNMARKED_VAN_WHEELS_BY_VIEW", "ARMY_TRUCK_WHEELS_BY_VIEW", "WHEELS_BY_LOOK",
	"WHEELS_BEHIND_THE_BODY", "HELD_PASSER_BY_BODY_BY_VIEW", "HELD_PASSER_BY_BODY_BY_VIEW_B",
	"HELD_PASSER_BY_TRIM_BY_VIEW", "HELD_PASSER_BY_TRIM_BY_VIEW_B", "HELD_SHADOW_RADIUS", "MAST", "MAST_LAMP",
	"SOUND_PULSE", "MAST_LAMP_AT", "MAST_PULSE_AT", "IMPACT_CRATER", "CRATER_ANCHOR", "LANE_CRATER",
	"LANE_CRATER_ANCHOR", "BOB_PER_PX", "BOB_HEIGHT", "BUSKER_STRUM_PERIOD", "POSTER_CREW_PASTE_PERIOD",
	"MARK_HEIGHT", "MARK_WIDTH", "MARK_FLASHES_PER_SECOND", "ATLAS_GROUP", "VEHICLE_PAGES", "POINTING_POSES",
]

## Questions of a row that take something, by what they are asked with.
const DAYS := 14
const AWAY: Array[float] = [0.0, 10.0, 31.5, 47.0, 64.0, 90.25, 128.0, 200.0, 333.3, 500.0]
const AGES: Array[float] = [0.0, 0.4, 1.0, 1.7, 2.5, 6.0, 13.0, 40.0]
const PLACES: Array[Vector2] = [Vector2(20.0, 0.0), Vector2(-48.0, 33.0), Vector2(7.5, 120.0), Vector2(-150.0, -90.0)]
const RATES: Array[float] = [0.5, 3.0, 9.0, 24.0]
const CELLS: Array[Vector2i] = [Vector2i(3, 7), Vector2i(41, 12), Vector2i(90, 77), Vector2i(8, 101)]

var _folder := ""
var _file: FileAccess
var _lattice: StreetLattice
var _rows: EventCatalogue
var _of_the_rows := {}


func ask(folder: String) -> void:
	_folder = folder
	_lattice = StreetLattice.new(CitySizes.of_the_game())
	_rows = EventCatalogue.new(EventCatalogue.shipped_charger_timing(), _lattice)
	_file = FileAccess.open(_folder.path_join("event_rows.tsv"), FileAccess.WRITE)
	_ask_the_rows()
	_file.close()
	_file = FileAccess.open(_folder.path_join("event_pictures.tsv"), FileAccess.WRITE)
	_ask_the_pictures()
	_file.close()
	_write_the_figures(_folder.path_join("figure_boxes.json"))


# -------------------------------------------------------------------- the rows

func _ask_the_rows() -> void:
	var made := {}
	for row in _rows.all():
		made[row.id()] = row
	for row: EventDef in [_rows.escape_van(), _rows.building_fire(), _rows.explosion_outside(), _rows.building_rat(),
			_rows.task_guard(), _rows.task_guard_sent(), _rows.escape_roadblock(), _rows.mark_guard(),
			_rows.door_guard(), _rows.neighbor_heading_home(), _rows.mast()]:
		made["made:%s" % row.id()] = row
	for row in _rows.all():
		if row.left_behind() != null:
			made["left:%s" % row.id()] = row.left_behind()
		var lesson := _rows.lesson_of(row)
		if lesson != row:
			made["lesson:%s" % row.id()] = lesson
	for day: int in [8, 10]:
		var spec := DaySpec.for_day(day)
		made["on foot on %d" % day] = _rows.on_foot_on(spec)
		for vehicle in _rows.all():
			for level: int in [0, EventCatalogue.heat_levels()]:
				var sent := _rows.heated(vehicle, level)
				if sent.investigates() or sent.takes_a_passer_by_by() != null:
					made["out of %s at %d on %d" % [vehicle.id(), level, day]] = _rows.man_out_of(sent, spec)
	_table("the rows", made, true)
	var timing := EventCatalogue.shipped_charger_timing()
	for level in range(1, EventCatalogue.heat_levels() + 1):
		_table("at heat %d" % level, _changed(made, func(row: EventDef) -> EventDef: return row.at_heat(level, timing)))
	for day in range(1, DAYS + 1):
		_table("for day %d" % day, _changed(made, func(row: EventDef) -> EventDef: return row.for_day(day)))
	_table("as sent ahead", _changed(made, func(row: EventDef) -> EventDef:
			return row.as_sent_ahead() if row.is_sent_ahead() else row))
	_table("as warned first", _changed(made, func(row: EventDef) -> EventDef:
			return row.as_warned_first() if row.warns_before_it_exists() else row))
	_table("coming quietly", _changed(made, func(row: EventDef) -> EventDef:
			return row.as_coming_quietly(1.5, 90.0, &"quiet") if row.pursues() else row))
	var up := Vector2(_lattice.up().middle_px(1), _lattice.across().px_of(_lattice.across().block_middle(1)))
	var across := Vector2(_lattice.up().px_of(_lattice.up().block_middle(1)), _lattice.across().middle_px(1))
	_table("on a street up", _changed(made, func(row: EventDef) -> EventDef: return row.on_the_street_at(up)))
	_table("on a street across", _changed(made, func(row: EventDef) -> EventDef: return row.on_the_street_at(across)))
	for place in 3:
		_table("in a row %d" % place, _changed(made, func(row: EventDef) -> EventDef:
				return row.in_a_row_from(up, place)))
	_table("without its aftermath", _changed(made, func(row: EventDef) -> EventDef:
			return EventCatalogue.without_its_aftermath(row)))
	_ask_the_catalogue()


## The rows `as_what` makes another row of.
func _changed(made: Dictionary, as_what: Callable) -> Dictionary:
	var other := {}
	for name: String in made:
		var row: EventDef = as_what.call(made[name])
		if row != made[name]:
			other[name] = row
	return other


func _table(named: String, rows: Dictionary, is_first := false) -> void:
	if rows.is_empty():
		return
	var questions := {}
	for name: String in rows:
		var row: EventDef = rows[name]
		var answers := {}
		_ask(row, answers)
		if is_first:
			_of_the_rows[name] = answers
		for question: String in answers:
			var said: String = answers[question]
			if not is_first and (_of_the_rows[name] as Dictionary)[question] == said:
				said = "="
			(questions.get_or_add(question, []) as Array).append(said)
	_file.store_line("# %s\t%s" % [named, "\t".join(PackedStringArray(rows.keys()))])
	for question: String in questions:
		_file.store_line("%s\t%s" % [question, "\t".join(PackedStringArray(questions[question] as Array))])


func _ask(row: EventDef, answers: Dictionary) -> void:
	var parts := {"row": row, "body": row.body(), "field": row.field(), "lethal": row.lethal(), "route": row.route(),
			"flock": row.flock(), "look": row.look(), "hold": row.hold(), "thought": row.thought(),
			"warning": row.warning(), "pursuit": row.pursuit(), "notice": row.notice()}
	for part: String in parts:
		var asked: Object = parts[part]
		for question: String in QUESTIONS[part]:
			answers["%s.%s" % [part, question]] = "none" if asked == null else _say(asked.call(question))
	var take: TakeSpec = row.pursuit().take() if row.pursuit() != null else null
	answers["pursuit.take"] = _say(take)
	answers["row.validate"] = _say(row.validate())
	answers["row.is_of_kind"] = _all(range(4), func(kind: int) -> bool: return row.is_of_kind(kind))
	answers["row.noun_for"] = _all([1, 2], func(count: int) -> StringName: return row.noun_for(count))
	answers["row.weight_on"] = _all(range(4), func(kind: int) -> float: return row.weight_on(kind))
	var days := range(1, DAYS + 1)
	answers["row.spawn_mode_on"] = _all(days, func(day: int) -> int: return row.spawn_mode_on(day))
	answers["row.is_past_its_switch_on"] = _all(days, func(day: int) -> bool: return row.is_past_its_switch_on(day))
	answers["row.available_on"] = _all(days, func(day: int) -> bool: return row.available_on(day))
	answers["row.is_drawn_by_units"] = _all(days, func(day: int) -> bool: return row.is_drawn_by_units(day, ""))
	answers["row.is_drawn_by_units.besides"] = _all(days, func(day: int) -> bool:
			return row.is_drawn_by_units(day, row.id()))
	answers["row.stands_on"] = _all(range(13), func(tile: int) -> bool: return row.stands_on(tile))
	answers["row.starts_by"] = _all(range(3), func(start: int) -> bool: return row.starts_by(start))
	answers["row.crouch_for_a_run"] = _all(AWAY, row.crouch_for_a_run)
	answers["row.age_at_a_point_of_its_beat"] = _all([0.0, 0.2, 0.5, 0.75, 1.0], row.age_at_a_point_of_its_beat)
	answers["row.emission_at"] = _all(PLACES, row.emission_at)
	answers["row.emission_at_distance"] = _all(AWAY, func(px: float) -> float:
			return row.emission_at_distance(px, row.peak()))
	answers["row.peak_through"] = _all(AGES, func(age: float) -> float: return row.peak_through(age, age - 1.0, 0.0))
	answers["row.peak_through.beat"] = _all(AGES, func(age: float) -> float: return row.peak_through(age, -1.0, 0.3))
	answers["row.bird_emission_at"] = _all(AWAY, func(px: float) -> float: return row.bird_emission_at(px, 0.25, 90.0))
	answers["row.reach_above"] = _all(RATES, row.reach_above)
	answers["row.announces_its_coming"] = _all([60.0, Tuning.WALK_SPEED, 400.0], row.announces_its_coming)
	answers["row.ground_shape_along"] = _all(PLACES, func(way: Vector2) -> GroundShape:
			return row.ground_shape_along(way.normalized()))
	answers["row.answers_a_call"] = _all([false, true], row.answers_a_call)
	var body := row.body()
	answers["body.reach_from_a_corner"] = _all([false, true], body.reach_from_a_corner)
	answers["body.half_along_its_street"] = _all([false, true], body.half_along_its_street)
	answers["body.half_across_its_street"] = _all([false, true], body.half_across_its_street)
	answers["body.shape_on"] = _all([false, true], body.shape_on)
	if body.is_one_of_a_row():
		answers["body.half_of_a_place_in_a_row"] = _all([false, true], body.half_of_a_place_in_a_row)
	else:
		answers["body.half_of_a_place_in_a_row"] = "none"
	answers["lethal.reach_from"] = _all([0.0, 17.5], row.lethal().reach_from)
	answers["look.variant_at"] = _all(CELLS, row.look().variant_at)
	answers["field.into_a_beat"] = _all(AGES, row.field().into_a_beat)
	answers["scheduler.clearance_around_her"] = _say(EventScheduler.clearance_around_her(row))
	answers["scheduler.role_for"] = _all(range(DAYS + 1), func(day: int) -> int: return EventScheduler.role_for(row, day))
	answers["scheduler.leaves_no_line_along_a_sidewalk"] = _say(EventScheduler.leaves_no_line_along_a_sidewalk(row))
	answers["stance.every_one_of"] = _all(SidewalkStance.every_one_of(row), func(at: SidewalkStance) -> Array:
			return [at.middle_px(), at.free_low(), at.free_high(), at.widest_free(), at.shuts_the_sidewalk(),
					at.lanes_she_cannot_pass(), at.hidden_behind(), at.moved_px()])
	answers["stance.refusal_of"] = _say(SidewalkStance.refusal_of(row))
	answers["boxes.box_of"] = _say(EventFootprints.box_of(row))
	answers["boxes.drawn_box_of"] = _all([false, true], func(up: bool) -> Rect2: return EventFootprints.drawn_box_of(row, up))
	answers["boxes.footprint_of"] = _say(EventFootprints.footprint_of(row))
	answers["boxes.arriving_footprint_of"] = _say(EventFootprints.arriving_footprint_of(row))
	answers["boxes.wherever_he_stands"] = _say(EventFootprints.wherever_he_stands(row, Rect2(-9.0, -40.0, 18.0, 44.0)))
	answers["boxes.warning_picture_size"] = _say(EventFootprints.warning_picture_size(row.look()))


func _ask_the_catalogue() -> void:
	_file.store_line("# the catalogue\tanswer")
	for heat in EventCatalogue.heat_levels() + 1:
		for day in range(1, DAYS + 1):
			_line("available_on(%d, %d)" % [day, heat], _rows.available_on(day, heat))
			for kind in 4:
				_line("of_kind(%d, %d, %d)" % [kind, day, heat], _rows.of_kind(kind, day, heat))
	for id: String in ["cat", "silenced_mast", "nobody", "", "abduction", "building_fire"]:
		_line("by_id(%s)" % id, _rows.by_id(id))
	var timing := _rows.charger_timing()
	_line("notice", [timing.notice(2.0), timing.notice(3.7)])
	_line("field_reach", [timing.field_reach(200.0, 2.0), timing.field_reach(120.0, 3.7)])
	_line("same_as", timing.same_as(EventCatalogue.shipped_charger_timing()))


# -------------------------------------------------------------------- the pictures

func _ask_the_pictures() -> void:
	var script: GDScript = load("res://src/events/simulation/views/event_pictures.gd")
	_file.store_line("# the names\tanswer")
	var named := script.get_script_constant_map()
	for name in NAMES:
		_line(name, named[name])
	_file.store_line("# the looks\tanswer")
	for look: EventDef.Look in EventDef.Look.values():
		var name: String = EventDef.Look.keys()[look]
		for force: BarrierKit.Force in BarrierKit.Force.values():
			_line("silhouette_of(%s, %d)" % [name, force], EventPictures.silhouette_of(look, force))
		_line("rolls_on_its_wheels(%s)" % name, EventPictures.rolls_on_its_wheels(look))
		_line("wide_scene_texture(%s)" % name, [EventPictures.wide_scene_texture(look, false),
				EventPictures.wide_scene_texture(look, true)])
		_line("family_sources(%s)" % name, EventPictures.family_sources(look))
		_line("canvas_margins(%s)" % name, EventPictures.canvas_margins(look))
		_line("is_anchored_over_its_body(%s)" % name, EventPictures.is_anchored_over_its_body(look))
		_line("trails_along_its_heading(%s)" % name, EventPictures.trails_along_its_heading(look))
		_line("lies_where_it_ran(%s)" % name, EventPictures.lies_where_it_ran(look))
		_line("followers(%s)" % name, FigureLook.followers(look, 41.5))
	_file.store_line("# the pictures\tanswer")
	_line("largest_mark_rect", EventPictures.largest_mark_rect())
	for view: String in ["front", "back", "side", "front_diagonal", "back_diagonal"]:
		_line("held_feet(%s)" % view, [EventPictures.held_feet(view, false), EventPictures.held_feet(view, true)])
	for degree in range(0, 360, 5):
		_line("protester_texture(%d)" % degree, EventPictures.protester_texture(Vector2(100.0, 50.0),
				Vector2(100.0, 50.0) + 80.0 * Vector2.from_angle(deg_to_rad(degree))))
	_line("protester_texture(nowhere)", EventPictures.protester_texture(Vector2.ZERO, Vector2.INF))
	_line("protester_texture(there)", EventPictures.protester_texture(Vector2.ONE, Vector2.ONE))
	for way: Vector2 in PLACES:
		_line("gate_runs_north_south%s" % _say(way), EventPictures.gate_runs_north_south(way))
	_line("dog_walker_look_box", DogWalkerLook.box())
	_line("leaf_blower_look_box", LeafBlowerLook.box())
	_line("loose_dog_look_box", LooseDogLook.box(33.5))
	_line("rat_box", RatLook.BOX)
	_line("steam_box", SteamLook.BOX)
	for up: bool in [false, true]:
		for side: int in [-1, 1]:
			_line("guard_post_offset(%s, %d)" % [up, side], EventFootprints.guard_post_offset(up, side))
			_line("guard_post_heading(%s, %d)" % [up, side], EventFootprints.guard_post_heading(up, side))
		for way: Vector2 in PLACES:
			_line("guard_side_toward(%s, %s)" % [up, _say(way)], EventFootprints.guard_side_toward(up, way))
			_line("warning_guard_rect(%s, %s)" % [up, _say(way)],
					EventFootprints.warning_guard_rect(up, Vector2(500.25, 300.0), Vector2(500.0, 300.5) + way))
	_line("raised_hand_rect", EventFootprints.raised_hand_rect(Vector2(3.0, 4.5)))
	for doorway: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.ZERO]:
		_line("hut_place%s" % _say(doorway), EventFootprints.hut_place(doorway))
		_line("hut_guard_beside%s" % _say(doorway), EventFootprints.hut_guard_beside(doorway))
	_ask_the_rest()
	_ask_what_other_parts_read()


func _ask_the_rest() -> void:
	_file.store_line("# the rest\tanswer")
	for day in range(1, DAYS + 1):
		_line("moments_on(%d)" % day, PlacementDensity.moments_on(day))
		for view in 3:
			_line("events_per_hundred(%d, %d)" % [view, day], range(4).map(func(ground: int) -> float:
					return PlacementDensity.events_per_hundred(view, ground, day)))
	for ground in 4:
		_line("holds(%d)" % ground, range(13).map(func(tile: int) -> bool: return PlacementGround.holds(ground, tile)))
	for kind in 3:
		_line("case(%d)" % kind, SeenCase.id_of(kind))
	for step in 101:
		_line("distant_flash_wait(%d)" % step, InteriorScene.distant_flash_wait(step / 100.0))
	for sector in 16:
		_line("stroller_region(%d)" % sector, PushingFigure.stroller_region(sector))
	_line("named_for_the_log", [EventInstance.named_for_the_log("cyclist", false),
			EventInstance.named_for_the_log("cyclist", true)])
	_line("own_light", BuildingRooms.own_light(Color(0.35, 0.8, 0.6)))
	_line("added_mast_id", [DawnMasts.added_mast_id(Vector2(812.5, 96.25)), DawnMasts.added_mast_id(Vector2(-0.5, 1.49))])
	for kind in 5:
		for tear in range(-1, PosterArt.TEARS):
			for taken: bool in [false, true]:
				_line("part_for(%d, %d, %s)" % [kind, tear, taken], PosterArt.part_for(kind, tear, taken).picture())
	var people := {"across": SidewalkPeople.at_the_tables_across(), "left": SidewalkPeople.at_the_tables_on_the_left(),
			"right": SidewalkPeople.at_the_tables_on_the_right()}
	for way: String in ["north", "east", "south", "west", "nowhere"]:
		people["stall %s" % way] = SidewalkPeople.behind_the_stall(way)
	for where: String in people:
		var there: Array[PlacePerson] = people[where]
		for i in there.size():
			var one := there[i]
			_line("people(%s, %d)" % [where, i], [one.middle(), one.has_shadows(), one.round_seconds(), one.pictures()])
			_line("shown(%s, %d)" % [where, i], range(0, 90).map(func(step: int) -> int: return one.step_at(step * 0.1 + 0.05)))


## The numbers and names that only other parts read, each by the name the old game has it under.
func _ask_what_other_parts_read() -> void:
	_file.store_line("# the numbers\tanswer")
	_line("EventScheduler.WALL_WORTH_OF_COST", EventScheduler.WALL_WORTH_OF_COST)
	_line("EventScheduler.EVENT_SPACING_ANY", EventScheduler.EVENT_SPACING_ANY)
	_line("EventScheduler.EVENT_SPACING_SAME", EventScheduler.EVENT_SPACING_SAME)
	_line("DawnMasts.SILENCED_MAST", DawnMasts.SILENCED_MAST)
	_line("DawnDraw.ROUTES_STAY_ON_THE_RUN", DawnDraw.ROUTES_STAY_ON_THE_RUN)
	_line("EventDirector.ON_HER_WAY_AFTER", EventDirector.ON_HER_WAY_AFTER)
	_line("EventDirector.ON_HER_WAY_LOOK", EventDirector.ON_HER_WAY_LOOK)
	_line("CityEdge.TUNNEL_DEPTH_TILES", CityEdge.TUNNEL_DEPTH_TILES)
	_line("CityEdge.DARK_FROM_PX", CityEdge.DARK_FROM_PX)
	_line("CityEdge.BRIDGE_DECK_PX", CityEdge.BRIDGE_DECK_PX)
	_line("CityEdge.ROOF_PX", CityEdge.ROOF_PX)
	_line("GroundPaving.MOUNTAIN_HIGH_PX", GroundPaving.MOUNTAIN_HIGH_PX)
	_line("ParkPersonClock.BLINK", ParkPersonClock.BLINK)
	_line("ParkPersonClock.BETWEEN_BLINKS", ParkPersonClock.BETWEEN_BLINKS)
	_line("ParkPersonClock.HELD_TURN", ParkPersonClock.HELD_TURN)
	_line("ParkPersonClock.BETWEEN_TURNS", ParkPersonClock.BETWEEN_TURNS)
	_line("ParkPersonClock.BREATH", ParkPersonClock.BREATH)
	_line("ParkPersonClock.BREATH_IN_SHARE", ParkPersonClock.BREATH_IN_SHARE)
	_line("ParkPersonClock.ON_ONE_LEG", ParkPersonClock.ON_ONE_LEG)
	_line("ParkPersonClock.ON_BOTH_LEGS", ParkPersonClock.ON_BOTH_LEGS)
	_line("EventInstance.PELICAN_NAME", EventInstance.PELICAN_NAME)
	_line("ThoughtBubble.FOOT_HEIGHT", ThoughtBubble.FOOT_HEIGHT)
	_line("ThoughtBubble.CLOUD", ThoughtBubble.CLOUD)
	_line("HelpText.CONTROLS_GROUP", HelpText.CONTROLS_GROUP)
	_line("BuildingRooms.GROUP", BuildingRooms.GROUP)
	_line("FixtureSprite.GROUP", FixtureSprite.GROUP)
	_line("ParkFigure.CROWD_ATLAS", ParkFigure.CROWD_ATLAS)
	_line("CarriedPoles.ATLAS_GROUP", CarriedPoles.ATLAS_GROUP)
	_line("CarriedPoles.EMPTY", CarriedPoles.EMPTY)
	_line("CarriedPoles.HOLDING", CarriedPoles.HOLDING)
	_line("ClosureMarker.FENCE_ACROSS", ClosureMarker.FENCE_ACROSS)
	_line("ParkFenceMarker.MOUNTED_SIGN", ParkFenceMarker.MOUNTED_SIGN)
	_line("Prop.MONUMENT_FOOTING_RADIUS", Prop.MONUMENT_FOOTING_RADIUS)
	_line("City.SEALED_DOOR_SCAR", City.SEALED_DOOR_SCAR)
	_line("PosterWalls.PRESS_TO_TEAR", PosterWalls.PRESS_TO_TEAR)
	_line("PosterWalls.PRESS_REACH", PosterWalls.PRESS_REACH)
	_line("ContactPoint.MARK", ContactPoint.MARK)
	_line("TelemetryMap.CORRIDOR_MARK", TelemetryMap.CORRIDOR_MARK)
	_line("BackToRouteWatcher.SHUT_WAY", BackToRouteWatcher.SHUT_WAY)
	_line("WalkThroughHutWatcher.HUT", WalkThroughHutWatcher.HUT)
	_line("WayConfirmation.STEP", WayConfirmation.STEP)
	_line("GraffitiPlaces.MOST_SHIFT", GraffitiPlaces.MOST_SHIFT)
	_line("PosterArt.UNDER_OFFSET", PosterArt.UNDER_OFFSET)
	_line("PosterArt.OVER_OFFSET", PosterArt.OVER_OFFSET)
	_line("PosterState.INTACT", PosterState.INTACT)
	_line("EntityHalo.HALO_MARGIN", EntityHalo.HALO_MARGIN)
	_line("EventSceneryParts.LAYERS", EventSceneryParts.LAYERS)
	_line("EventCatalogue.BURNT_SHELL_ID", EventCatalogue.BURNT_SHELL_ID)
	_line("EventCatalogue.CAR_ACCIDENT_GAPS_ARE_LETHAL", EventCatalogue.CAR_ACCIDENT_GAPS_ARE_LETHAL)
	_line("EventCatalogue.CAR_ACCIDENT_INTENSITY", EventCatalogue.CAR_ACCIDENT_INTENSITY)
	_line("EventCatalogue.CAR_ACCIDENT_LETHAL_INNER_RADIUS", EventCatalogue.CAR_ACCIDENT_LETHAL_INNER_RADIUS)
	_line("EventCatalogue.CHARGER_WARNING", EventCatalogue.CHARGER_WARNING)
	_line("EventCatalogue.CHARGER_REACH", EventCatalogue.CHARGER_REACH)
	_line("EventCatalogue.CHECKPOINT_DETAIN_REACH", EventCatalogue.CHECKPOINT_DETAIN_REACH)
	_line("EventCatalogue.CHECKPOINT_DETAIN_SECONDS", EventCatalogue.CHECKPOINT_DETAIN_SECONDS)
	_line("EventCatalogue.FINALE_EXPLOSION_INTERVAL", EventCatalogue.FINALE_EXPLOSION_INTERVAL)
	_line("EventCatalogue.FINALE_EXPLOSION_HEARD_WITHIN", EventCatalogue.FINALE_EXPLOSION_HEARD_WITHIN)
	_line("EventCatalogue.FINALE_EXPLOSION_SECONDS", EventCatalogue.FINALE_EXPLOSION_SECONDS)
	_line("EventCatalogue.FINALE_EXPLOSION_SET_OFF_WITHIN", EventCatalogue.FINALE_EXPLOSION_SET_OFF_WITHIN)
	_line("EventCatalogue.FINALE_EXPLOSION_FELT_WITHIN", EventCatalogue.FINALE_EXPLOSION_FELT_WITHIN)
	_line("EventCatalogue.FINALE_STEAM_BLOWS_FOR", EventCatalogue.FINALE_STEAM_BLOWS_FOR)
	_line("EventCatalogue.OFFICER_STOP_EXCITEMENT", EventCatalogue.OFFICER_STOP_EXCITEMENT)
	_line("EventCatalogue.PERSON_BODY", EventCatalogue.PERSON_BODY)
	_line("EventCatalogue.STEAM_VENT_BODY", EventCatalogue.STEAM_VENT_BODY)
	_line("EventCatalogue.MASKED_MAN_REACH", EventCatalogue.MASKED_MAN_REACH)
	_line("EventCatalogue.MASKED_PURSUER_CATCH", EventCatalogue.MASKED_PURSUER_CATCH)
	_line("EventCatalogue.MASKED_PURSUER_BADGE_ALONE", EventCatalogue.MASKED_PURSUER_BADGE_ALONE)
	_line("EventCatalogue.MASKED_PURSUER_STARTS_WITHIN", EventCatalogue.MASKED_PURSUER_STARTS_WITHIN)
	_line("EventCatalogue.MAST_BODY", EventCatalogue.MAST_BODY)
	_line("EventCatalogue.LOOSE_LEAD_REACH", EventCatalogue.LOOSE_LEAD_REACH)
	_line("EventCatalogue.SCHOOLCHILDREN_TRAIL", EventCatalogue.SCHOOLCHILDREN_TRAIL)
	_line("EventCatalogue.CHASE_TRAIL", EventCatalogue.CHASE_TRAIL)
	_line("EventCatalogue.TASK_GUARD_CHASES_FOR_GROUND", EventCatalogue.TASK_GUARD_CHASES_FOR_GROUND)
	_line("EventCatalogue.NEIGHBOR_WALK_SPEED", EventCatalogue.NEIGHBOR_WALK_SPEED)
	_line("EventCatalogue.SQUIRRELS_NOTICE_SECONDS", EventCatalogue.SQUIRRELS_NOTICE_SECONDS)
	_line("EventCatalogue.MOUSE_HOLDS_FOR_GROUND", EventCatalogue.MOUSE_HOLDS_FOR_GROUND)
	_line("EventCatalogue.NEIGHBOR_RUN_SPEED", EventCatalogue.NEIGHBOR_RUN_SPEED)
	_line("EventCatalogue.VAN_BODY_RADIUS", EventCatalogue.VAN_BODY_RADIUS)
	_line("EventCatalogue.VAN_BODY_HALF_LENGTH", EventCatalogue.VAN_BODY_HALF_LENGTH)
	_line("EventCatalogue.VAN_PEAK", EventCatalogue.VAN_PEAK)
	_line("EventCatalogue.VAN_TELEGRAPH", EventCatalogue.VAN_TELEGRAPH)
	_line("EventCatalogue.CHECKPOINT_BOOM_RADIUS", EventCatalogue.CHECKPOINT_BOOM_RADIUS)
	_line("EventDef.HEAT_HUNTS_LEVEL", EventDef.HEAT_HUNTS_LEVEL)
	_line("EventDef.HEAT_HUNTS_WITHIN", EventDef.HEAT_HUNTS_WITHIN)
	_line("EventDef.HEAT_INVESTIGATES_LEVEL", EventDef.HEAT_INVESTIGATES_LEVEL)
	_line("EventDef.HEAT_INVESTIGATE_WITHIN", EventDef.HEAT_INVESTIGATE_WITHIN)
	_line("EventDef.HEAT_PRESSES_INTENSITY", EventDef.HEAT_PRESSES_INTENSITY)
	_line("EventDef.HEAT_PRESSES_POPULATION", EventDef.HEAT_PRESSES_POPULATION)
	_line("SidewalkStance.HER_WIDTH", SidewalkStance.HER_WIDTH)
	_line("SidewalkStance.BEHIND_PX", SidewalkStance.BEHIND_PX)
	_line("SidewalkStance.CLEAR_OF_THE_CURB_PX", SidewalkStance.CLEAR_OF_THE_CURB_PX)
	_line("SidewalkStance.CLEAR_OF_THE_ROOF_PX", SidewalkStance.CLEAR_OF_THE_ROOF_PX)
	_line("EventFootprints.GUARD_POST_BESIDE", EventFootprints.GUARD_POST_BESIDE)
	_line("EventFootprints.GUARD_POST_BEHIND", EventFootprints.GUARD_POST_BEHIND)
	_line("EventFootprints.GUARD_POST_BEFORE", EventFootprints.GUARD_POST_BEFORE)
	_line("PlacementDensity.EVENTS_PER_HUNDRED", PlacementDensity.EVENTS_PER_HUNDRED)
	_line("PlacementDensity.MOMENTS_PER_ACT", PlacementDensity.MOMENTS_PER_ACT)
	_line("InteriorScene.FINALE_DISTANT_FLASH_MAX_SECONDS", InteriorScene.FINALE_DISTANT_FLASH_MAX_SECONDS)
	_line("InteriorScene.FINALE_DISTANT_FLASH_MIN_SECONDS", InteriorScene.FINALE_DISTANT_FLASH_MIN_SECONDS)
	_line("InteriorScene.FINALE_DISTANT_FLASH_SHAPE_B", InteriorScene.FINALE_DISTANT_FLASH_SHAPE_B)


## The boxes of the figures rendered from a model, by the look they are drawn as: what `picture_sizes.py` puts beside the
## sheets' own sizes.
func _write_the_figures(path: String) -> void:
	var figures := {}
	for look: EventDef.Look in EventDef.Look.values():
		var boxes := []
		for figure in EventPictures.modelled(look):
			var numbers := []
			for box: Rect2 in [figure.box(), figure.shadow_box()]:
				numbers.append_array([box.position.x, box.position.y, box.size.x, box.size.y])
			boxes.append(numbers)
		if not boxes.is_empty():
			figures[EventDef.Look.keys()[look]] = boxes
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(figures, "", false, true) + "\n")
	file.close()


# -------------------------------------------------------------------- how an answer is written

func _line(question: String, answer: Variant) -> void:
	_file.store_line("%s\t%s" % [question, _say(answer)])


func _all(asked: Array, question: Callable) -> String:
	var said := PackedStringArray()
	for one: Variant in asked:
		said.append(_say(question.call(one)))
	return "[%s]" % ", ".join(said)


func _say(answer: Variant) -> String:
	match typeof(answer):
		TYPE_NIL:
			return "none"
		TYPE_BOOL:
			return "yes" if answer else "no"
		TYPE_INT:
			return str(answer)
		TYPE_FLOAT:
			return _number(answer as float)
		TYPE_STRING, TYPE_STRING_NAME:
			return "'%s'" % answer
		TYPE_VECTOR2:
			var place: Vector2 = answer
			return "(%s, %s)" % [_number(place.x), _number(place.y)]
		TYPE_VECTOR2I:
			var cell: Vector2i = answer
			return "(%d, %d)" % [cell.x, cell.y]
		TYPE_RECT2:
			var box: Rect2 = answer
			return "(%s, %s)" % [_say(box.position), _say(box.size)]
		TYPE_COLOR:
			var color: Color = answer
			return _say([color.r, color.g, color.b, color.a])
		TYPE_DICTIONARY:
			var pairs := PackedStringArray()
			for key: Variant in answer as Dictionary:
				pairs.append("(%s, %s)" % [_say(key), _say((answer as Dictionary)[key])])
			return "[%s]" % ", ".join(pairs)
		TYPE_ARRAY:
			return _all(answer as Array, func(one: Variant) -> Variant: return one)
	if answer is EventDef:
		return (answer as EventDef).id()
	if answer is GroundShape:
		var shape: GroundShape = answer
		return _say([shape.is_rect(), shape.is_segment(), shape.spine_half_length(), shape.rounding_radius(),
				shape.rect_half_extents(), shape.reach()])
	if answer is BodyPiece:
		var piece: BodyPiece = answer
		return _say([piece.lies_as_its_street(), piece.reach(), piece.middle_on(false), piece.middle_on(true),
				piece.shape_on(false), piece.shape_on(true)])
	if answer is VehicleFootprint:
		var ground: VehicleFootprint = answer
		return _say([ground.on_the_ground(), ground.high(), ground.high_as_seen(), ground.rounding(), ground.reach()])
	if answer is TakeSpec:
		var take: TakeSpec = answer
		return _say([take.stops_within(), take.grabs_within(), take.runs_at(), take.contact(), take.gives_up_after()])
	push_error("No way to write a %s" % type_string(typeof(answer)))
	return "?"


## A whole number as it is, any other as the 16 digits of its 64 bits, which are the same in both languages.
func _number(value: float) -> String:
	if is_nan(value):
		return "nan"
	if is_inf(value):
		return "inf" if value > 0.0 else "-inf"
	if value == floorf(value) and absf(value) < 1e15:
		return "-0" if value == 0.0 and 1.0 / value < 0.0 else str(int(value))
	var bits := PackedByteArray()
	bits.resize(8)
	bits.encode_double(0, value)
	return "x%08x%08x" % [bits.decode_u32(4), bits.decode_u32(0)]
