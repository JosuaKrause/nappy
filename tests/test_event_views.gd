extends RefCounted
## M108, eight-direction entity graphics: binding live event people, animals, riders and vehicles
## to `EightDirection`. `tests/test_walker_views.gd` already pins the selector itself and the crowd
## walker's own wiring; this suite pins the event side of the same convention —
## `EventPictures.EIGHT_VIEW_BY_SECTOR`, `select_view()`, each family's own `_BY_VIEW` table and
## heading source, and — for the vehicle families at the bottom — `_draw_eight_view()`'s
## `side_faces_west` parameter, the one bit a family's own art rather than its geometry decides.
##
## Nothing here calls a `_draw_*` function directly — `Sprites.draw_standing()` and the raw
## `canvas.draw_*` calls inside them are only valid from an actual draw pass. A check about
## where a picture stands or which way it faces hands the instance a recording drawer
## (`tests/recording_event_drawer.gd`) through `EventSurroundings.drawing_through()`, as its
## manager's spawner hands one in, lets real frames draw it, and reads what the look told the
## drawer to draw; one about a selector asks the selector the look asks (`select_view()`, the
## `_BY_VIEW` tables), and one no picture answers (which view a heading selects, the lift of a
## stride) asks a look the suite makes round a fake event (`FakeEvent.look_for()`), set to what
## the real event answers. The rendered evidence sheets under
## `docs/evidence/m108-event-people-2026-09-11/` and
## `docs/evidence/m108-event-vehicles-2026-09-11/` are what a screenshot answers that a test
## cannot — see the **writing-tests** skill, "test what a screenshot cannot see, screenshot
## what a test cannot judge."
##
## It also holds the rows drawn as several figures behind one, the schoolchildren's pack and the
## policeman behind the robber in the street chase, which of its two pictures the food cart lies in on
## each axis of street, which crew's picture a repair van is drawn in by the tile it stands on, and
## what a live row drawn through the recording drawer stands against what its row obstructs: a barrier's end posts at the edge of its obstruction, and a whole scene's slices
## spanning it.

const STEP := 1.0 / 60.0
const DrawnEvent := preload("res://tests/drawn_event.gd")
const ModelledPictures := preload("res://tests/modelled_pictures.gd")
const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")
const HoldingMan := preload("res://tests/holding_man.gd")
const EastWestStreet := preload("res://tests/east_west_street.gd")
const NorthSouthStreet := preload("res://tests/north_south_street.gd")

## `EightDirection`'s own sector order (0 E .. 7 NE), and the view/mirror `docs/GRAPHICS.md`'s
## mirror convention says each one draws — the views `WalkerFigure` draws too. Every
## family below shares the one table.
const EXPECTED_VIEW: Array[String] = [
	"side", "front_diagonal", "front", "front_diagonal", "side",
	"back_diagonal", "back", "back_diagonal",
]
const EXPECTED_MIRRORED: Array[bool] = [false, false, false, true, true, true, false, false]

## Every family's own five-view table, name to dictionary, so the completeness and distinctness
## checks below run once over the whole set rather than once per family by hand.
const FAMILY_DICTS := {
	"person": EventPictures.PERSON_BY_VIEW,
	"yeller": EventPictures.YELLER_BY_VIEW,
	"busker": EventPictures.BUSKER_BY_VIEW,
	"poster_crew": EventPictures.POSTER_CREW_BY_VIEW,
	"poster_crew_square": EventPictures.POSTER_CREW_SQUARE_BY_VIEW,
	"cafe_sitter": EventPictures.CAFE_SITTER_BY_VIEW,
	"protester": EventPictures.PROTESTER_BY_VIEW,
	"leaf_blower": EventPictures.LEAF_BLOWER_BY_VIEW,
	"robber_waiting": EventPictures.ROBBER_WAITING_BY_VIEW,
	"robber_lunging": EventPictures.ROBBER_LUNGING_BY_VIEW,
	"robber_alert": EventPictures.ROBBER_ALERT_BY_VIEW,
	"robber_alert_b": EventPictures.ROBBER_ALERT_BY_VIEW_B,
	"chatting_mother_walking": EventPictures.CHATTING_MOTHER_WALKING_BY_VIEW,
	"chatting_mother_talking": EventPictures.CHATTING_MOTHER_TALKING_BY_VIEW,
	"cat_crouched": EventPictures.CAT_CROUCHED_BY_VIEW,
	"cat_running": EventPictures.CAT_RUNNING_BY_VIEW,
	"dog": EventPictures.DOG_BY_VIEW,
	"charging_dog": EventPictures.CHARGING_DOG_BY_VIEW,
	"charging_dog_resting": EventPictures.CHARGING_DOG_RESTING_BY_VIEW,
	"charging_dog_alert": EventPictures.CHARGING_DOG_ALERT_BY_VIEW,
	"cyclist": EventPictures.CYCLIST_BY_VIEW,
	"pelican_cyclist": EventPictures.PELICAN_BY_VIEW,
	"pigeon": EventPictures.PIGEON_BY_VIEW,
	"pigeon_down": EventPictures.PIGEON_DOWN_BY_VIEW,
	"delivery_van": EventPictures.DELIVERY_VAN_BY_VIEW,
	"fire_engine": EventPictures.FIRE_ENGINE_BY_VIEW,
	"ice_cream_van": EventPictures.ICE_CREAM_VAN_BY_VIEW,
	"lorry": EventPictures.LORRY_BY_VIEW,
	"unmarked_van": EventPictures.UNMARKED_VAN_BY_VIEW,
	"army_truck": EventPictures.ARMY_TRUCK_BY_VIEW,
	"police_car": EventPictures.POLICE_CAR_BY_VIEW,
	"riot_van": EventPictures.RIOT_VAN_BY_VIEW,
	"mouse": EventPictures.MOUSE_BY_VIEW,
	"guard_standing": EventPictures.GUARD_STANDING_BY_VIEW,
	"guard_lunging": EventPictures.GUARD_LUNGING_BY_VIEW,
	"guard_alert": EventPictures.GUARD_ALERT_BY_VIEW,
	"guard_gripping": EventPictures.GUARD_GRIPPING_BY_VIEW,
	"held_passer_by_body": EventPictures.HELD_PASSER_BY_BODY_BY_VIEW,
	"held_passer_by_trim": EventPictures.HELD_PASSER_BY_TRIM_BY_VIEW,
}

## The animal/rider families whose `"side"` entry is required to be the exact pre-existing
## canonical constant rather than a second preload of the same picture — see
## `docs/GRAPHICS.md`'s instruction to replace a preload "only where the suffixed side ... is the
## same picture," and `docs/evidence/svg-vehicles-2026-09-10/facings.csv`, which marks every one of
## these "existing canonical source."
const ANIMAL_SIDE_REUSE := {
	"cat_crouched": EventPictures.CAT_CROUCHED,
	"cat_running": EventPictures.CAT_RUNNING,
	"dog": EventPictures.DOG,
	"charging_dog": EventPictures.CHARGING_DOG,
	"cyclist": EventPictures.CYCLIST,
	"pigeon": EventPictures.PIGEON,
	"pigeon_down": EventPictures.PIGEON_DOWN,
	"mouse": EventPictures.MOUSE,
}

## The vehicle families' own `"side"` entry, same reuse rule as `ANIMAL_SIDE_REUSE` above —
## `facings.csv` marks every one of these "existing canonical source" too, `riot_van` included.
const VEHICLE_SIDE_REUSE := {
	"delivery_van": EventPictures.DELIVERY_VAN,
	"fire_engine": EventPictures.FIRE_ENGINE,
	"ice_cream_van": EventPictures.ICE_CREAM_VAN,
	"lorry": EventPictures.LORRY,
	"unmarked_van": EventPictures.UNMARKED_VAN,
	"army_truck": EventPictures.ARMY_TRUCK,
	"police_car": EventPictures.POLICE_CAR,
	"riot_van": EventPictures.RIOT_VAN,
}

## Which vehicle families' `"side"` view is authored facing west rather than east — the exact
## `side_faces_west` argument `EventLook.draw_body()` passes to `_draw_eight_view()` for each,
## read back here so the selector test below can assert the mirror the same way the drawing does.
## `ice_cream_van`, `lorry` and `police_car` are the three genuinely east-authored families;
## `riot_van` joins `delivery_van`, `fire_engine`, `unmarked_van` and `army_truck` as west-authored
## — see `RIOT_VAN_BY_VIEW`'s own doc comment.
const VEHICLE_SIDE_FACES_WEST := {
	"delivery_van": true,
	"fire_engine": true,
	"ice_cream_van": false,
	"lorry": false,
	"unmarked_van": true,
	"army_truck": true,
	"police_car": false,
	"riot_van": true,
}

func run(t: TestRunner) -> void:
	_test_select_view_holds_and_mirrors(t)
	_test_select_view_zero_heading_holds(t)
	await _test_cafe_sitters_face_their_own_tables(t)
	_test_roadwork_barrier_has_an_upright_vertical_source(t)
	_test_roadblock_barrier_is_end_on_down_a_column(t)
	await _test_roadblock_guard_stands_clear_of_the_band(t)
	await _test_a_spread_covers_the_ground_its_body_closes(t)
	await _test_a_spread_cap_matches_what_it_obstructs(t)
	await _test_a_whole_scene_spans_its_obstruction(t)
	_test_family_dictionaries_are_complete(t)
	_test_people_views_are_five_distinct_pictures(t)
	_test_vehicle_views_are_five_distinct_pictures(t)
	_test_state_pairs_stay_visually_distinct(t)
	await _test_setup_resets_the_view_to_the_exact_siting(t)
	_test_robber_waiting_faces_her(t)
	_test_robber_waiting_falls_back_to_its_siting_with_no_player(t)
	_test_cat_state_predicate_selects_the_telegraph_posture(t)
	_test_chatting_mother_state_predicate_selects_the_conversation_posture(t)
	await _test_masked_man_is_drawn_lunging_from_the_tick_he_comes(t)
	await _test_the_waiting_dog_rests_stands_alert_and_gallops(t)
	await _test_the_day_3_dog_gallops_through_its_approach(t)
	await _test_the_robber_waits_walks_alert_and_lunges(t)
	await _test_the_roadblock_guard_raises_his_hand_at_his_post(t)
	await _test_the_door_guard_raises_his_hand_at_the_hut_and_charges_at_once(t)
	await _test_the_man_out_of_a_vehicle_raises_his_hand_then_charges(t)
	await _test_the_two_vans_stop_on_the_same_frame_and_are_drawn_alike(t)
	await _test_the_two_vans_men_are_drawn_alike_while_the_hand_is_up(t)
	await _test_a_man_out_of_a_vehicle_is_whole_from_his_first_frame_to_his_last(t)
	await _test_no_guard_who_arrives_charging_takes_the_alert(t)
	await _test_the_schoolchildren_run_as_one_pack_behind_their_leader(t)
	await _test_the_pack_runs_round_a_turn_behind_its_leader(t)
	await _test_the_street_chase_is_a_robber_with_a_policeman_behind_him(t)
	await _test_the_chase_runs_round_a_turn_without_a_jump(t)
	_test_vehicle_views_match_facings_csv_per_sector(t)
	_test_kerb_parked_vans_keep_their_axis_chosen_view(t)
	_test_reversing_lorry_only_ever_faces_the_side_view(t)
	_test_vehicle_views_are_grounded_at_the_canvas_bottom(t)
	await _test_the_food_cart_lies_along_its_kerb(t)
	_test_the_unmarked_vans_body_is_as_long_and_wide_as_its_picture(t)
	await _test_a_repair_van_is_the_crew_its_tile_picks(t)
	_test_burst_water_main_draws_no_body_shadow(t)
	_test_a_scene_shaped_van_casts_its_shadow_under_its_wheels(t)
	_test_every_moving_vehicle_has_wheels_on_its_own_canvas(t)
	_test_a_moving_vehicle_bobs_on_its_wheels_and_a_stopped_one_sits_still(t)
	_test_a_walking_event_keeps_its_stride_bob(t)
	_test_a_vehicle_badge_draws_its_wheels(t)
	_test_a_live_event_is_shown_small_as_its_rows_silhouette(t)
	_test_a_thought_about_the_dog_walker_shows_the_dog_alone(t)
	_test_a_thought_about_the_schoolchildren_shows_children_side_by_side(t)
	_test_a_thought_about_the_cafe_shows_a_table_with_its_sitter_seated_as_the_street_seats_one(t)
	_test_every_other_look_is_thought_of_as_its_badge_shows_it(t)
	_test_a_live_event_is_thought_of_as_its_rows_thought_picture(t)
	await _test_the_unmarked_van_is_drawn_over_its_wheels_in_every_view(t)
	await _test_the_man_who_holds_a_passer_by_is_drawn_gripping_them(t)
	await _test_the_held_passer_by_stands_beside_the_man_in_every_view(t)
	_test_the_held_passer_by_is_walked_to_its_place_and_never_jumps(t)
	_test_the_order_follows_the_drawn_offset_through_a_turn(t)
	_test_the_box_of_a_man_who_takes_a_passer_by_holds_the_passer_by(t)

func _heading_for_sector(sector: int) -> Vector2:
	return Vector2.from_angle(deg_to_rad(sector * 45.0))

# ------------------------------------------------------------------- the selector wiring ---

## `select_view()` is what every `_draw_*` below reads instead of repeating
## `EightDirection.update()` and the table lookup itself — this pins that wiring once, over all
## eight headings, rather than once per family that calls it.
func _test_select_view_holds_and_mirrors(t: TestRunner) -> void:
	var instance := FakeEvent.new()
	var look := instance.look_for(Shipped.rows().by_id("busker"))
	for sector in range(8):
		# Started from the opposite sector every time, so a pass here is never an accident of the
		# previous iteration's hold agreeing with this one.
		look.face(_heading_for_sector((sector + 4) % 8))
		var view := look.select_view(_heading_for_sector(sector))
		t.check(view == EXPECTED_VIEW[sector],
				"heading %d degrees selects the %s view (got %s)"
				% [sector * 45, EXPECTED_VIEW[sector], view])
		t.check(look.is_mirrored() == EXPECTED_MIRRORED[sector],
				"sector %d mirror flag matches the west convention" % sector)
	instance.free()

## The one behaviour worth pinning at the wiring level rather than trusting `EightDirection`'s own
## suite to cover by proxy: `select_view()` passes no idle floor of its own (every heading fed to
## it below is already a unit vector that is never actually zero), so an exactly-zero heading still
## holds through `EightDirection.update()`'s own default threshold — the same "stopped actor keeps
## its last facing" contract the walkers get, reached the same way `Stroller` reaches it.
func _test_select_view_zero_heading_holds(t: TestRunner) -> void:
	var instance := FakeEvent.new()
	var look := instance.look_for(Shipped.rows().by_id("busker"))
	look.face(Vector2.RIGHT)
	var view := look.select_view(Vector2.ZERO)
	t.check(view == "side" and not look.is_mirrored(),
			"an exactly zero heading holds whatever sector was last drawn")
	instance.free()

## Café sitters use their alternating chair offset to face their own table. The fixed -7px
## screen-depth lift `_draw_cafe()` stands a sitter by is not part of this bearing: horizontal
## frontages use the two side facings, and vertical frontages use the two upright front/back
## facings. A café drawn on either axis with a recording drawer handed in says which picture each
## table's sitter was drawn in and whether it was mirrored, and where the sitter and the table
## stand.
func _test_cafe_sitters_face_their_own_tables(t: TestRunner) -> void:
	var expected := {
		false: [[Vector2.RIGHT, "side", false], [Vector2.LEFT, "side", true]],
		true: [[Vector2.DOWN, "front", false], [Vector2.UP, "back", false]],
	}
	var sitters := {}
	for picture: String in EventPictures.CAFE_SITTER_BY_VIEW.values():
		sitters[picture] = true
	for picture: String in EventPictures.CAFE_SITTER_BY_VIEW_B.values():
		sitters[picture] = true
	for spread_vertical: bool in [false, true]:
		var instance: EventInstance = await DrawnEvent.stand(t,
				Shipped.rows().by_id("cafe_tables"), spread_vertical)
		var drawer: RecordingEventDrawer = DrawnEvent.drawer_of(instance)
		var axis := Vector2.DOWN if spread_vertical else Vector2.RIGHT
		# Each table's slice holds its sitter's own layers (`EventScenery`) and, over them, its
		# table on its front; the first two tables are a pair, the second the mirrored chair.
		var sitter_in := {}
		for entry in drawer.draws:
			if entry.kind == &"scenery" and sitters.has(entry.picture) \
					and is_instance_valid(entry.canvas):
				sitter_in[(entry.canvas as Node).get_parent()] = entry
		var tables: Array = []
		for canvas in drawer.canvases():
			for entry in drawer.shown_on(canvas):
				if entry.picture == EventPictures.CAFE_TABLE and sitter_in.has(canvas.get_parent()):
					tables.append([sitter_in[canvas.get_parent()], entry])
		tables.sort_custom(func(a: Array, b: Array) -> bool:
			return RecordingEventDrawer.foot_about(a[1], instance).dot(axis) \
					< RecordingEventDrawer.foot_about(b[1], instance).dot(axis))
		for alternate: bool in [false, true]:
			var what := "%s café chair %s" % ["vertical" if spread_vertical else "horizontal",
					"right" if alternate else "left"]
			var expectation: Array = expected[spread_vertical][int(alternate)]
			var pair: Array = tables[int(alternate)] if tables.size() > int(alternate) else [{}, {}]
			var sitter: Dictionary = pair[0]
			var table: Dictionary = pair[1]
			if sitter.is_empty():
				t.check(false, "%s: a sitter and a table were drawn at it" % what)
				continue
			# The chair is where the sitter stands before the lift up the screen.
			var chair := RecordingEventDrawer.foot_about(sitter, instance) - Vector2(0.0, -7.0)
			var toward := RecordingEventDrawer.foot_about(table, instance) - chair
			t.check((expectation[0] as Vector2).dot(toward) > 0.0,
					"%s points toward its table (the table %s from the chair)" % [what, toward])
			var view: String = expectation[1]
			var sitter_picture: String = sitter.picture
			t.check(sitter_picture == EventPictures.CAFE_SITTER_BY_VIEW[view]
					or sitter_picture == EventPictures.CAFE_SITTER_BY_VIEW_B[view],
					"%s uses the %s view (drew %s)" % [what, view, sitter_picture.get_file()])
			t.check(sitter.mirrored == expectation[2],
					"%s mirrors only its west-facing side view" % what)
		instance.free()

## A roadworks panel stays upright when an east-west street lays the spread down local Y. The
## directional source carries the red event-barrier palette in that projection; the closure's
## amber panel is a different object and is not substituted here.
func _test_roadwork_barrier_has_an_upright_vertical_source(t: TestRunner) -> void:
	var horizontal := EventPictures.BARRIER_SEGMENT
	var vertical := EventPictures.BARRIER_SEGMENT_VERTICAL
	t.check(EventPictures.roadwork_segment_texture(false) == horizontal,
			"north-south roadworks uses the broad panel source")
	t.check(EventPictures.roadwork_segment_texture(true) == vertical,
			"east-west roadworks uses the upright panel source")
	# The sizes come from the baked region table (`AtlasTable.baked().native_size()`, which answers with
	# nothing acquired and no texture loaded), since the panels are region names now rather than
	# textures. A region's size is the source picture's own size, so this is the same projection
	# question it always was.
	var across := EventPictures.native_size(horizontal)
	var upright := EventPictures.native_size(vertical)
	t.check(across.x >= across.y - 1.0,
			"the across panel is the broad projection")
	t.check(upright.y > upright.x,
			"the vertical panel is the upright projection")

## A roadblock stacked down a north-south column draws its own end-on picture rather than the
## broadside one repeated per segment *(2026-09-25: "the barrier is still the sideway view for
## each segment in vertical")*. It is picked by the spread's axis the way the roadworks barrier's
## is, and it is the roadblock's own picture, not the roadworks one's.
func _test_roadblock_barrier_is_end_on_down_a_column(t: TestRunner) -> void:
	var broadside := EventPictures.ROADBLOCK_SEGMENT
	var end_on := EventPictures.ROADBLOCK_SEGMENT_VERTICAL
	t.check(EventPictures.roadblock_segment_texture(false) == broadside,
			"a roadblock across a north-south street draws the broadside segment")
	t.check(EventPictures.roadblock_segment_texture(true) == end_on,
			"a roadblock stacked down an east-west street draws the end-on segment")
	t.check(end_on != EventPictures.roadwork_segment_texture(true),
			"and it is the roadblock's own end-on picture, not the roadworks barrier's")
	var upright := EventPictures.native_size(end_on)
	t.check(upright.y > upright.x,
			"the end-on segment is the upright projection (%s)" % upright)

## The guards stand beside their barrier, never over it *(2026-09-25: "also the guards are on top
## of the barrier?")*, one on each side (*"have one guard on each side?"*): on both street axes,
## each one's whole standing picture is outside the whole of the barrier's drawn picture, on his
## own side of it, facing out from it towards where she would come from. A roadblock drawn on
## either axis with a recording drawer handed in gives both: the band's segments and end posts on
## its slices, and the posted guards on its band.
func _test_roadblock_guard_stands_clear_of_the_band(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("roadblock")
	for vertical: bool in [false, true]:
		var axis := "end-on" if vertical else "broadside"
		var instance: EventInstance = await DrawnEvent.stand(t, def, vertical)
		var band := _drawn_band(instance)
		t.check(band.size.x > 0.0 and band.size.y > 0.0,
				"%s, the barrier has a picture to stand clear of (%s)" % [axis, band])
		var guards: Array[Dictionary] = []
		for entry in DrawnEvent.drawer_of(instance).shown():
			if EventPictures.GUARD_STANDING_BY_VIEW.values().has(entry.picture):
				guards.append(entry)
		for side: int in [-1, 1]:
			var on_his_side: Array[Dictionary] = []
			for entry in guards:
				var foot := RecordingEventDrawer.foot_about(entry, instance)
				if signf(foot.x if vertical else foot.y) == signf(side):
					on_his_side.append(entry)
			t.check(on_his_side.size() == 1,
					"%s, side %d: one guard is drawn standing on that side of the band (%d)"
					% [axis, side, on_his_side.size()])
			if on_his_side.size() != 1:
				continue
			var guard := RecordingEventDrawer.rect_about(on_his_side[0], instance)
			t.check(not guard.intersects(band),
					"%s, side %d: the guard's picture %s is clear of the barrier's %s"
					% [axis, side, guard, band])
			# Facing out from it: the view and the mirror a heading pointing away from the band
			# picks for him.
			var feet := RecordingEventDrawer.foot_about(on_his_side[0], instance)
			var heading := EventFootprints.guard_post_heading(vertical, side)
			var sector := EightDirection.nearest(heading)
			var view: String = EventPictures.EIGHT_VIEW_BY_SECTOR[sector]
			var guard_picture: String = on_his_side[0].picture
			t.check(heading.dot(feet) > 0.0
					and guard_picture == EventPictures.GUARD_STANDING_BY_VIEW[view]
					and on_his_side[0].mirrored == EightDirection.is_mirrored(sector),
					"%s, side %d: facing out from it (%s, drawn %s%s)" % [axis, side, heading,
						guard_picture.get_file(), " mirrored" if on_his_side[0].mirrored else ""])
		instance.free()
	# The one who gives chase is the one on her side, across the band; level with its line, south.
	t.check(EventFootprints.guard_side_toward(false, Vector2(30.0, -200.0)) == -1
			and EventFootprints.guard_side_toward(false, Vector2(-30.0, 200.0)) == 1
			and EventFootprints.guard_side_toward(true, Vector2(-200.0, 30.0)) == -1
			and EventFootprints.guard_side_toward(true, Vector2(200.0, -30.0)) == 1,
			"the chaser is the guard on whichever side of the band she is, across it")
	t.check(EventFootprints.guard_side_toward(false, Vector2(170.0, 0.0)) == 1,
			"and level with the band's own line it is the camera-facing south")

## **The barrier's picture covers the ground its body closes, on both axes, and no more.**
## *(2026-09-25: "only the barrier doesn't actually reach the full width/height is that
## intentional?")* Along the run, the repeated segments reach from one end of the body to the
## other — the body's own reach along its spine, `obstructs_within()` — broadside across the picture
## and end-on up it, where a segment standing on its middle would put the whole column half a
## segment up the screen from its own ground. Asked of the roadblock and of the roadworks barrier,
## the two rows that draw a capped band through `_draw_spread()`, each drawn with a recording
## drawer handed in.
func _test_a_spread_covers_the_ground_its_body_closes(t: TestRunner) -> void:
	for id: String in ["roadblock", "construction"]:
		var def := Shipped.rows().by_id(id)
		for vertical: bool in [false, true]:
			var what := "%s %s" % [id, "end-on" if vertical else "broadside"]
			var picture := EventPictures.roadblock_segment_texture(vertical) if id == "roadblock" \
					else EventPictures.roadwork_segment_texture(vertical)
			var instance: EventInstance = await DrawnEvent.stand(t, def, vertical)
			var span := Rect2()
			var first := true
			for entry in DrawnEvent.drawer_of(instance).shown():
				if entry.picture != picture:
					continue
				var rect := RecordingEventDrawer.rect_about(entry, instance)
				span = rect if first else span.merge(rect)
				first = false
			instance.free()
			var from := span.position.y if vertical else span.position.x
			var to := span.end.y if vertical else span.end.x
			t.check(not first and is_equal_approx(from, -def.obstructs_within())
					and is_equal_approx(to, def.obstructs_within()),
					"%s: the segments run %.1f..%.1f along the run, the body's own %.0f..%.0f"
					% [what, from, to, -def.obstructs_within(), def.obstructs_within()])

## The union of every picture a drawn roadblock's band was drawn in, segments and end posts, about
## the event's origin.
static func _drawn_band(instance: EventInstance) -> Rect2:
	var vertical := instance.runs_vertically()
	var band_pictures := [EventPictures.roadblock_segment_texture(vertical),
			EventPictures.ROADBLOCK_END]
	var union := Rect2()
	var first := true
	for entry in DrawnEvent.drawer_of(instance).shown():
		if not band_pictures.has(entry.picture):
			continue
		var rect := RecordingEventDrawer.rect_about(entry, instance)
		union = rect if first else union.merge(rect)
		first = false
	return union

# ------------------------------------------------------------------- the tables ---

func _test_family_dictionaries_are_complete(t: TestRunner) -> void:
	for name: String in FAMILY_DICTS:
		var by_view: Dictionary = FAMILY_DICTS[name]
		for view in EXPECTED_VIEW:
			t.check(by_view.has(view) and by_view[view] != null,
					"%s has a resolving %s view" % [name, view])

## The people families' five views are freshly authored rather than reusing an old flat picture —
## `busker.svg` and `busker_side.svg` differ on disk, unlike the animal and vehicle families above —
## so a copy-paste that preloaded one file under two keys would otherwise pass unnoticed.
func _test_people_views_are_five_distinct_pictures(t: TestRunner) -> void:
	var people := FAMILY_DICTS.keys().filter(func(name: String) -> bool:
		return not ANIMAL_SIDE_REUSE.has(name) and not VEHICLE_SIDE_REUSE.has(name))
	for name: String in people:
		var by_view: Dictionary = FAMILY_DICTS[name]
		var textures := by_view.values()
		for i in textures.size():
			for j in range(i + 1, textures.size()):
				t.check(textures[i] != textures[j],
						"%s's own five views are five different pictures" % name)

## The vehicle families' front, back and two diagonals are freshly authored even though their side
## view reuses an existing canonical source — checked separately from the "people" set above so a
## copy-paste of, say, `DELIVERY_VAN_FRONT` under the `DELIVERY_VAN_BACK` key would not pass
## unnoticed either.
func _test_vehicle_views_are_five_distinct_pictures(t: TestRunner) -> void:
	for name: String in VEHICLE_SIDE_REUSE:
		var by_view: Dictionary = FAMILY_DICTS[name]
		var textures := by_view.values()
		for i in textures.size():
			for j in range(i + 1, textures.size()):
				t.check(textures[i] != textures[j],
						"%s's own five views are five different pictures" % name)

## Two states sharing a view name must never be the same asset, or the state a player is meant to
## read at a glance — crouched against running, waiting against lunging, strolling against talking,
## wings up against wings down — is invisible.
func _test_state_pairs_stay_visually_distinct(t: TestRunner) -> void:
	var pairs := [
		["cat_crouched", "cat_running"], ["robber_waiting", "robber_lunging"],
		["chatting_mother_walking", "chatting_mother_talking"], ["pigeon", "pigeon_down"],
		["guard_standing", "guard_lunging"],
		# Every charger's three stages, each distinct from its neighbours *(velvet-marten, #699:
		# "neutral (with neutral visuals), warning (...needs to be visually distinct), and then the
		# actual charging")*.
		["charging_dog_resting", "charging_dog_alert"], ["charging_dog_alert", "charging_dog"],
		["charging_dog_resting", "charging_dog"],
		["robber_waiting", "robber_alert"], ["robber_alert", "robber_lunging"],
		["robber_waiting", "robber_alert_b"], ["robber_alert_b", "robber_lunging"],
		["guard_standing", "guard_alert"], ["guard_alert", "guard_lunging"],
		# A man walking back with a passer-by in his grip is neither raising his hand to warn nor
		# lunging: his outline is his own.
		["guard_alert", "guard_gripping"], ["guard_lunging", "guard_gripping"],
	]
	for pair: Array in pairs:
		var a: Dictionary = FAMILY_DICTS[pair[0]]
		var b: Dictionary = FAMILY_DICTS[pair[1]]
		for view in EXPECTED_VIEW:
			t.check(a[view] != b[view],
					"%s and %s draw different pictures for the %s view" % [pair[0], pair[1], view])

# ------------------------------------------------------------------- fresh placement ---

## `setup()` resets `_view_sector` to the exact nearest sector for the instance's own siting —
## `EightDirection.nearest()`'s own "no prior-view hold on a fresh placement" rule — rather than
## leaving a stale hold from whatever the field's zero-value default happens to be.
func _test_setup_resets_the_view_to_the_exact_siting(t: TestRunner) -> void:
	var sited: Array[EventInstance] = []
	for sector in range(8):
		sited.append(DrawnEvent.build(t, Shipped.rows().by_id("busker"), false, null,
				null, Vector2.ZERO, _heading_for_sector(sector)))
	await DrawnEvent.frames(t)
	for sector in range(8):
		var instance := sited[sector]
		# He stands as layers of his own on the event (`EventScenery`), built for his view's first
		# frame and mirrored as the view is, so his strum swaps one arm and nothing else.
		var drawn_as := {}
		for entry in DrawnEvent.drawer_of(instance).draws:
			if entry.kind == &"scenery" and is_instance_valid(entry.canvas) \
					and (entry.canvas as Node).get_parent() == instance:
				drawn_as = entry
		var view := EXPECTED_VIEW[sector]
		t.check(not drawn_as.is_empty()
				and [EventPictures.BUSKER_BY_VIEW[view], EventPictures.BUSKER_BY_VIEW_B[view]]
						.has(drawn_as.picture)
				and drawn_as.mirrored == EXPECTED_MIRRORED[sector],
				"a fresh siting at %d degrees starts on sector %d, drawn as the %s view"
						% [sector * 45, sector, view])
		instance.free()

# ------------------------------------------------------------------- targeted facing ---

## "A stationary actor whose action has a target faces that target": the waiting robber has not
## noticed her yet (`is_waiting()` stays true — `EventPursuit` only turns `_heading` toward her once
## she is inside `EventDef.notice_within()`), but a man only watching the street is worth
## nothing next to a man watching *her*, so `robber_waiting_heading()` asks the event for the
## line to her (`sight_line_to_her()`).
func _test_robber_waiting_faces_her(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("alley_robbery")
	var instance := FakeEvent.new()
	instance.waiting = true
	var look := instance.look_for(def)
	for sector in range(8):
		# The line to her runs toward each sector from just outside `EventDef.notice_within()`
		# (180px), the length a real waiting robber answers with her there and nothing built
		# between: the waiting posture's own facing, not the notice turning `_heading` for it.
		instance.line_to_her = _heading_for_sector(sector) * (def.notice_within() + 40.0)
		var heading := look.robber_waiting_heading()
		var view := look.select_view(heading)
		t.check(view == EXPECTED_VIEW[sector],
				"waiting toward sector %d faces the %s view (got %s)"
				% [sector, EXPECTED_VIEW[sector], view])
	instance.free()

func _test_robber_waiting_falls_back_to_its_siting_with_no_player(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("alley_robbery")
	var instance := FakeEvent.new()
	instance.waiting = true
	instance.heading = _heading_for_sector(6)
	var look := instance.look_for(def)
	t.check(look.robber_waiting_heading() == instance.facing_now(),
			"with nothing to face, the waiting posture keeps the site's own authored facing")
	instance.free()

# ------------------------------------------------------------------- state predicates ---

func _test_cat_state_predicate_selects_the_telegraph_posture(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("cat_dash")
	var instance := EventInstance.new()
	instance.setup(def, Vector2.ZERO)
	t.check(instance.is_telegraphing(), "a cat starts in its crouch")
	for i in int(round((def.telegraphs_for() + 0.05) / STEP)):
		instance.step(STEP)
	t.check(not instance.is_telegraphing(), "and is running once the telegraph ends")
	instance.free()

func _test_chatting_mother_state_predicate_selects_the_conversation_posture(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("chatting_mother")
	var instance := EventInstance.new()
	instance.setup(def, Vector2.ZERO)
	t.check(not instance.is_chatting(), "she is only strolling until spoken to")
	instance.start_chat()
	t.check(instance.is_chatting(), "and talking for the length of the conversation")
	instance.free()

## **The masked man on the escape's stairs is drawn lunging from the tick he comes** *(minty-dolphin
## #852: "The stair guard can become a charger that is triggered by a location if necessary")*: a
## place on the stairwell sets him off and his warning is his badge before he exists
## (`SetOffWatch`), so he comes with his telegraph spent, running, and has no wait or notice to be
## drawn standing through. Created as `EventStreaming.set_off()` creates him.
func _test_masked_man_is_drawn_lunging_from_the_tick_he_comes(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("masked_pursuer")
	var instance_where := WhereSheIs.nowhere()
	var instance := EventInstance.new()
	instance.setup(def, Vector2.ZERO, PackedVector2Array([Vector2.ZERO, Vector2(0.0, -600.0)]),
			Vector2.RIGHT, EventSurroundings.new().reading(Shipped.rows()) \
			.hearing(instance_where) \
				.drawing_through(DrawnEvent.recording(instance, RecordingEventDrawer.new())))
	instance.arrive_from_its_warning()
	instance.restore(EventSave.aged(EventSpawner.age_when_warned(def)))
	instance_where.tell(Vector2(0.0, -400.0))
	var lunging := true
	for i in int(round(1.0 / STEP)):
		instance.step(STEP)
		lunging = lunging and not instance.is_waiting() and not instance.is_telegraphing() \
				and await _drawn_from(t, instance, [EventPictures.GUARD_LUNGING_BY_VIEW])
	t.check(lunging, "from the tick he comes he is drawn lunging up his line")
	instance.free()

# ----------------------------------------------------------- every charger's three stages ---
# *(velvet-marten, #699: "entities that charge towards the player when the player gets too close need
# three stages: neutral (with neutral visuals), warning (...), and then the actual charging";
# polite-toad, #722: "a distinct alert and rest post for each charger that gets triggered by the
# player"; inbox #748: "robber can walk towards her but guards should lift their hand in warning",
# "nobody walks -- only the robber".)* Each test walks one charger through its stages and pins the
# pictures it is drawn with after a drawn frame (the charging dog's and the roadblock guard's through
# a recording drawer, and for the men on foot what a recording drawer is asked for), and whether it
# moves while it warns.

## Steps `instance` for `seconds` with her held at `her`.
func _hold(instance: EventInstance, where: WhereSheIs, her: Vector2, seconds: float) -> void:
	where.tell(her)
	for i in int(round(seconds / STEP)):
		instance.step(STEP)

## `def` standing at the origin in the tree, drawn through a recording drawer by the frames the caller
## lets pass (`_stood_pictures()`); the caller frees it.
func _drawn_at_the_origin(t: TestRunner, def: EventDef, where: WhereSheIs) -> EventInstance:
	return DrawnEvent.build(t, def, false, null, null, Vector2.ZERO, Vector2.RIGHT, where)

## The pictures `instance` is drawn with on its own canvas once drawn frames have passed: what its
## look asked its drawer to stand.
func _stood_pictures(t: TestRunner, instance: EventInstance) -> Array[String]:
	await DrawnEvent.frames(t)
	var found: Array[String] = []
	for entry in DrawnEvent.shown(instance):
		if entry.canvas == instance and entry.kind == &"stand":
			found.append(entry.picture)
	return found

## The pictures `instance` is drawn with on its own canvas once drawn frames have passed, for a
## look that paints them at an anchor (the checkpoint hut and its guard).
func _painted_pictures(t: TestRunner, instance: EventInstance) -> Array[String]:
	await DrawnEvent.frames(t)
	var found: Array[String] = []
	for entry in DrawnEvent.shown(instance):
		if entry.canvas == instance and entry.kind == &"paint":
			found.append(entry.picture)
	return found

## Whether `pictures` are some, and only, of the views in `by_view` and `also_by_view` (a picture
## table's own frames, such as the stride frame beside the standing one).
func _is_drawn_from(pictures: Array[String], by_view: Dictionary, also_by_view := {}) -> bool:
	return not pictures.is_empty() and pictures.all(func(picture: String) -> bool:
			return by_view.values().has(picture) or also_by_view.values().has(picture))

func _test_the_waiting_dog_rests_stands_alert_and_gallops(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("charging_dog").for_day(Tuning.RUN_TAUGHT_DAY + 1)
	var instance_where := WhereSheIs.nowhere()
	var instance := _drawn_at_the_origin(t, def, instance_where)
	_hold(instance, instance_where, Vector2(def.notice_within() + 60.0, 0.0), 1.0)
	var pictures := await _stood_pictures(t, instance)
	t.check(instance.is_waiting() and _is_drawn_from(pictures, EventPictures.CHARGING_DOG_RESTING_BY_VIEW),
			"waiting for her, the dog sits, with no stride frame")
	# Inside its radius, where she stands through its warning.
	var standoff := PursuitSpec.standoff(def.chase_speed(), def.standoff_reach())
	var her := Vector2((def.notice_within() + standoff) * 0.5, 0.0)
	_hold(instance, instance_where, her, STEP)
	t.check(instance.is_standing_for_its_notice(), "it notices her and stands for its notice")
	t.check(instance.facing_now().is_equal_approx(her.normalized()), "turned to face her")
	var still := true
	var alert := true
	var warning_steps := int(round(def.pursuit().warns_for() / STEP)) - 3
	for i in warning_steps:
		instance.step(STEP)
		still = still and instance.global_position.is_equal_approx(Vector2.ZERO) \
				and not instance.gait_is_moving()
		# Drawn at the start, the middle and the end of its warning.
		if i == 0 or i * 2 == warning_steps or i == warning_steps - 1:
			alert = alert and _is_drawn_from(await _stood_pictures(t, instance),
					EventPictures.CHARGING_DOG_ALERT_BY_VIEW)
	t.check(alert, "its alert, a still picture, through its warning")
	t.check(still, "and it does not move toward her while it warns")
	# Back out of its radius it sits again, and warns again when she comes back.
	_hold(instance, instance_where, Vector2(def.notice_within() + 10.0, 0.0), STEP)
	pictures = await _stood_pictures(t, instance)
	t.check(instance.is_waiting() and _is_drawn_from(pictures, EventPictures.CHARGING_DOG_RESTING_BY_VIEW),
			"out of its radius again, it sits")
	_hold(instance, instance_where, her, STEP)
	t.check(_is_drawn_from(await _stood_pictures(t, instance), EventPictures.CHARGING_DOG_ALERT_BY_VIEW),
			"and back inside, it warns again")
	_hold(instance, instance_where, her, def.pursuit().warns_for() + 0.2)
	# Galloping it draws both stride frames, one after the other, and only those.
	var first_frame := false
	var second_frame := false
	var gallop := not instance.is_telegraphing()
	for i in 40:
		pictures = await _stood_pictures(t, instance)
		gallop = gallop and _is_drawn_from(pictures, EventPictures.CHARGING_DOG_BY_VIEW,
				EventPictures.CHARGING_DOG_BY_VIEW_B)
		first_frame = first_frame or _is_drawn_from(pictures, EventPictures.CHARGING_DOG_BY_VIEW)
		second_frame = second_frame or _is_drawn_from(pictures, EventPictures.CHARGING_DOG_BY_VIEW_B)
		_hold(instance, instance_where, her, 3.0 * STEP)
	t.check(gallop and first_frame and second_frame,
			"once its warning has run with her still inside it gallops, both frames")
	instance.free()

## **The day-3 dog's telegraph is its approach**, so it is drawn galloping at her for all of it and
## never stands: the same row handed to the director with no trigger to have waited behind.
func _test_the_day_3_dog_gallops_through_its_approach(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("charging_dog")
	t.check(def.notice_within() <= 0.0, "on the teaching day the dog does not wait")
	var instance_where := WhereSheIs.nowhere()
	var instance := _drawn_at_the_origin(t, def, instance_where)
	_hold(instance, instance_where, Vector2(400.0, 0.0), 1.0)
	t.check(instance.is_telegraphing() and not instance.is_standing_for_its_notice(),
			"its approach is its telegraph, and it does not stand for it")
	t.check(_is_drawn_from(await _stood_pictures(t, instance), EventPictures.CHARGING_DOG_BY_VIEW,
			EventPictures.CHARGING_DOG_BY_VIEW_B), "drawn galloping")
	t.check(instance.global_position.x > 100.0, "and coming (%.0fpx in a second)"
			% instance.global_position.x)
	instance.free()

func _test_the_robber_waits_walks_alert_and_lunges(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("alley_robbery")
	var instance_where := WhereSheIs.nowhere()
	var instance := EventInstance.new()
	instance.setup(def, Vector2.ZERO, PackedVector2Array(), Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).hearing(instance_where) \
				.drawing_through(DrawnEvent.recording(instance, RecordingEventDrawer.new())))
	_hold(instance, instance_where, Vector2(def.notice_within() + 40.0, 0.0), 0.5)
	t.check(instance.is_waiting() and await _drawn_from(t, instance, [EventPictures.ROBBER_WAITING_BY_VIEW]),
			"waiting, hood up and hands in his coat")
	var her := Vector2(def.notice_within() - 4.0, 0.0)
	_hold(instance, instance_where, her, STEP)
	t.check(instance.is_telegraphing() and not instance.is_standing_for_its_notice(),
			"he notices her, and he does not stand for it")
	t.check(await _drawn_from(t, instance, [EventPictures.ROBBER_ALERT_BY_VIEW]),
			"drawn in his alert, hands out of his coat, on its first frame before he has moved")
	# **His alert is a walk, two frames on his stride** (`gait_is_stepping()`): walking at her slowly
	# through his notice he shows both, and nothing but his alert, until he lunges.
	var alert_frames := {}
	var other := 0
	while instance.is_telegraphing():
		_hold(instance, instance_where, her, STEP)
		if not instance.is_telegraphing():
			break
		if await _drawn_from(t, instance, [EventPictures.ROBBER_ALERT_BY_VIEW]):
			alert_frames["a"] = true
		elif await _drawn_from(t, instance, [EventPictures.ROBBER_ALERT_BY_VIEW_B]):
			alert_frames["b"] = true
		else:
			other += 1
	t.check(instance.global_position.x > 30.0,
			"walking at her through his notice (%.1fpx)" % instance.global_position.x)
	t.check(alert_frames.size() == 2 and other == 0,
			"his alert walk shows both its frames (%s) and nothing else (%d frames)"
			% [", ".join(alert_frames.keys()), other])
	_hold(instance, instance_where, her, def.telegraphs_for())
	t.check(not instance.is_telegraphing()
			and await _drawn_from(t, instance, [EventPictures.ROBBER_LUNGING_BY_VIEW, EventPictures.ROBBER_LUNGING_BY_VIEW_B]),
			"once his slow walk has brought her inside his stand-off he lunges")
	instance.free()
	# **She steps back out of his radius while he walks: he stops where he is and waits** *(inbox
	# #764 in minty-lemur, the player: the robber walking slowly stops if she gets out of the radius)*, drawn
	# waiting, and warns again when she comes back in.
	var walker_where := WhereSheIs.nowhere()
	var walker := EventInstance.new()
	walker.setup(def, Vector2.ZERO, PackedVector2Array(), Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).hearing(walker_where) \
				.drawing_through(DrawnEvent.recording(walker, RecordingEventDrawer.new())))
	_hold(walker, walker_where, her, 0.5)
	var stopped_at := walker.global_position
	t.check(walker.is_telegraphing() and stopped_at.x > 10.0,
			"he has walked %.1fpx at her" % stopped_at.x)
	var out := stopped_at + Vector2(def.notice_within() + 4.0, 0.0)
	_hold(walker, walker_where, out, 1.0)
	t.check(walker.is_waiting() and await _drawn_from(t, walker, [EventPictures.ROBBER_WAITING_BY_VIEW]),
			"out of his radius he waits again, hood up")
	t.close_to(walker.global_position.distance_to(stopped_at), 0.0,
			"where he had walked to, not back at his post", 0.5)
	_hold(walker, walker_where, stopped_at + Vector2(def.notice_within() - 4.0, 0.0), STEP)
	t.check(walker.is_telegraphing() and await _drawn_from(t, walker, [EventPictures.ROBBER_ALERT_BY_VIEW]),
			"and back inside it he warns again")
	walker.free()
	# The sent robber arrives chasing, with no notice to be alert through.
	var sent_where := WhereSheIs.nowhere()
	var sent := EventInstance.new()
	sent.setup(Shipped.rows().by_id("robber_giving_chase"), Vector2.ZERO,
			PackedVector2Array(), Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).hearing(sent_where) \
				.drawing_through(DrawnEvent.recording(sent, RecordingEventDrawer.new())))
	_hold(sent, sent_where, Vector2(300.0, 0.0), STEP)
	t.check(not await _drawn_from(t, sent, [EventPictures.ROBBER_ALERT_BY_VIEW]),
			"the robber a task sends is drawn coming from his first frame")
	sent.free()

func _test_the_roadblock_guard_raises_his_hand_at_his_post(t: TestRunner) -> void:
	var hot := Shipped.rows().heated(Shipped.rows().by_id("roadblock"),
			EventDef.HEAT_HUNTS_LEVEL)
	var guard_where := WhereSheIs.nowhere()
	var guard := _drawn_at_the_origin(t, hot, guard_where)
	var her := Vector2(0.0, hot.notice_within() - 10.0)
	_hold(guard, guard_where, her, STEP)
	t.check(not guard.global_position.is_equal_approx(guard.body_position())
			and guard.is_standing_for_its_notice(),
			"the guard on her side has noticed her and stands for his notice")
	t.check(_is_drawn_from(await _stood_pictures(t, guard), EventPictures.GUARD_ALERT_BY_VIEW), "hand raised")
	var post := guard.global_position
	_hold(guard, guard_where, her, hot.pursuit().warns_for() - 0.2)
	t.check(guard.global_position.is_equal_approx(post)
			and _is_drawn_from(await _stood_pictures(t, guard), EventPictures.GUARD_ALERT_BY_VIEW),
			"at his post, hand raised, through his warning")
	# Out of his radius he waits at the band's centre again (that both posts are manned and the body
	# is under him is `tests/test_event_barrier_post.gd`'s).
	_hold(guard, guard_where, Vector2(0.0, hot.notice_within() + 10.0), STEP)
	t.check(guard.is_waiting()
			and guard.global_position.is_equal_approx(Vector2.ZERO),
			"out of his radius he waits at the band's centre again")
	_hold(guard, guard_where, her, STEP)
	t.check(guard.is_standing_for_its_notice()
			and _is_drawn_from(await _stood_pictures(t, guard), EventPictures.GUARD_ALERT_BY_VIEW),
			"and back inside it he raises his hand again")
	_hold(guard, guard_where, her, hot.pursuit().warns_for() + 0.2)
	t.check(not guard.is_telegraphing()
			and _is_drawn_from(await _stood_pictures(t, guard), EventPictures.GUARD_LUNGING_BY_VIEW),
			"then, his warning run with her still inside his radius, he lunges")
	guard.free()

func _test_the_door_guard_raises_his_hand_at_the_hut_and_charges_at_once(t: TestRunner) -> void:
	# The warning is the hut's guard's, drawn from her crossing of the door's line
	# (`EventInstance.is_its_guard_warning()`, raised by
	# `CheckpointController.warn_at_the_doors()`); the man set on her once it has run with her still across charges from his first frame
	# (`PursuitSpec.Start.CHARGES_AT_ONCE`).
	var def := Shipped.rows().by_id("door_guard")
	t.check(def.starts_by(PursuitSpec.Start.CHARGES_AT_ONCE) and is_zero_approx(def.telegraphs_for()),
			"the door guard owes no notice of his own")
	var guard_where := WhereSheIs.nowhere()
	var guard := EventInstance.new()
	guard.setup(def, Vector2(32.0, 80.0), PackedVector2Array(), Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).hearing(guard_where) \
				.drawing_through(DrawnEvent.recording(guard, RecordingEventDrawer.new())))
	_hold(guard, guard_where, Vector2(1.0, 0.0), STEP)
	t.check(not guard.is_telegraphing() and not guard.is_standing_for_its_notice()
			and await _drawn_from(t, guard, [EventPictures.GUARD_LUNGING_BY_VIEW]),
			"set on her, he lunges from his first frame")
	guard.free()
	var hut := _drawn_at_the_origin(t, Shipped.rows().by_id("checkpoint_hut"),
			WhereSheIs.nowhere())
	var alert: String = EventPictures.GUARD_ALERT_BY_VIEW["front"]
	var resting := await _painted_pictures(t, hut)
	t.check(resting.has(EventPictures.GUARD_STANDING) and not resting.has(alert),
			"the hut's guard stands with his hands down until a crossing warns her")
	hut.raise_its_guards_hand(true)
	var warning := await _painted_pictures(t, hut)
	t.check(warning.has(alert) and not warning.has(EventPictures.GUARD_STANDING),
			"and draws his raised hand to warn her once it does")
	hut.free()

## **The man a vehicle lets out raises his hand and stands still, then charges.** *(Inbox #764 in minty-lemur, the
## player: van guardsmen about to charge hold up their hands; events that spawn with the sole purpose
## of charging show an indicator that they are about to, with the same heads-up as off-screen
## chargers.)* Every copy `EventCatalogue.man_out_of()` makes — out of a patrol
## car or a hunting van, the policeman through day 8 and the guardsman from day 9 (in play only the
## unmarked van's man on day 8 is the policeman; the patrol car's and the hunting vans' men come from day 9
## and day 10) — stands
## where he got out in his alert (the modelled policeman's raised hand or `guard_alert_*`) for
## `Tuning.WARNING_ALONE_MAX` while she walks away, and then lunges.
func _test_the_man_out_of_a_vehicle_raises_his_hand_then_charges(t: TestRunner) -> void:
	var day_of := {"policeman_giving_chase": Tuning.REGION_WALL_FIRST_DAY - 1,
			"guardsman_giving_chase": Tuning.REGION_WALL_FIRST_DAY}
	for id: String in day_of.keys():
		for stops: bool in [true, false]:
			var vehicle := Shipped.investigating_patrol() if stops else Shipped.hunting_van()
			var def := Shipped.rows().man_out_of(vehicle, DaySpec.for_day(day_of[id]))
			var name := "%s out of %s" % [id, "a patrol car" if stops else "a hunting van"]
			t.check(def.pursuit().stands_for_its_notice() and def.starts_by(PursuitSpec.Start.SETS_OFF_BESIDE_HER)
					and is_equal_approx(def.telegraphs_for(), Tuning.WARNING_ALONE_MAX),
					"%s stands for a %.1fs heads-up" % [name, def.telegraphs_for()])
			var alert_pictures := _policeman_in(ModelledFigure.Pose.ALERT) \
					if def.picture() == EventDef.Look.POLICEMAN_GIVING_CHASE else EventPictures.GUARD_ALERT_BY_VIEW
			var man_where := WhereSheIs.nowhere()
			var man := EventInstance.new()
			man.setup(def, Vector2(32.0, 0.0), PackedVector2Array(), Vector2.RIGHT,
					EventSurroundings.new().reading(Shipped.rows()) \
					.hearing(man_where) \
						.drawing_through(DrawnEvent.recording(man, RecordingEventDrawer.new())))
			var her := Vector2(0.0, 0.0)
			var still := true
			var alert := true
			for i in int(round((def.telegraphs_for() - 0.05) / STEP)):
				her.x -= Tuning.WALK_SPEED * STEP
				_hold(man, man_where, her, STEP)
				still = still and man.global_position.is_equal_approx(Vector2(32.0, 0.0))
				alert = alert and await _drawn_from(t, man, [alert_pictures])
			t.check(alert, "%s holds his hand raised for the whole heads-up" % name)
			t.check(still, "and stands where he got out while she walks away")
			_hold(man, man_where, her, 0.1)
			t.check(not man.is_telegraphing() and not await _drawn_from(t, man, [alert_pictures])
					and await _drawn_from(t, man, _charging(def)), "then he charges")
			man.free()

## **The same-warning test, the vans' half**: a van of each kind (the one whose man comes for her and the one
## whose man takes a passer-by), created in the same lane, with somebody in reach of wherever the crowd is asked,
## driven by the same frames past her, stop on the same frame and issue the same draw calls from creation through
## the second the stopped van stands (the man's raised-hand second, drawn by the test above): a taker that stops a
## frame later or draws a different van is a tell the player could learn (inbox #2016 in downy-owl).
func _test_the_two_vans_stop_on_the_same_frame_and_are_drawn_alike(t: TestRunner) -> void:
	var spec := DaySpec.for_day(Tuning.REGION_WALL_FIRST_DAY)
	var hunting := Shipped.hunting_van()
	var taking := Shipped.rows().by_id("abduction")
	var path := PackedVector2Array([Vector2(-420.0, 0.0), Vector2(600.0, 0.0)])
	var her := Vector2(0.0, 130.0)
	var view := VisibleView.new()
	view.look(Rect2(Vector2(-1000.0, -600.0), Vector2(2000.0, 1200.0)), null)
	var vans: Array[EventInstance] = []
	var wheres: Array[WhereSheIs] = []
	for row: EventDef in [hunting, taking]:
		var van_where := WhereSheIs.nowhere()
		var van := EventInstance.new()
		var surroundings := EventSurroundings.new().reading(Shipped.rows()).hearing(van_where) \
				.drawing_through(DrawnEvent.recording(van, RecordingEventDrawer.new()))
		surroundings.passers_by().use(
				func(to: Vector2, _within: float, _inside: Rect2) -> Vector2: return to,
				func(at: Vector2, _within: float) -> Vector2: return at,
				func(at: Vector2, _within: float) -> PasserBy: return PasserBy.standing_at(at, Color.RED))
		van.setup(row, path[0], path, Vector2.RIGHT, surroundings)
		t.add_child(van)
		van.set_process(false)
		van.lets_out_as(Shipped.rows().man_out_of(row, spec))
		vans.append(van)
		wheres.append(van_where)
	var notice_frames := int(round(Shipped.rows().man_out_of(hunting, spec).telegraphs_for() / STEP))
	var frame_cap := 2400
	var stopped_at: Array[int] = [-1, -1]
	var alike := true
	var frame := 0
	while frame < frame_cap:
		var seen: Array = []
		for k in vans.size():
			wheres[k].tell(her, Vector2.INF, view)
			vans[k].step(STEP)
			if stopped_at[k] < 0 and not vans[k].is_waiting() and vans[k].officers_owed() > 0:
				stopped_at[k] = frame
			vans[k].queue_redraw()
		await t.get_tree().process_frame
		for k in vans.size():
			var calls: Array = []
			for entry in DrawnEvent.drawer_of(vans[k]).shown():
				calls.append([entry["kind"], entry["picture"], entry["hollow"], entry["colour"], entry["size"]])
			seen.append(calls)
		alike = alike and seen[0] == seen[1]
		frame += 1
		if stopped_at[0] >= 0 and stopped_at[1] >= 0 and frame > maxi(stopped_at[0], stopped_at[1]) + notice_frames:
			break
		if (stopped_at[0] >= 0) != (stopped_at[1] >= 0) and frame > maxi(stopped_at[0], stopped_at[1]) + 5:
			break
	t.check(stopped_at[0] >= 0 and stopped_at[1] >= 0,
			"both vans stop for her within %d frames (frames %s)" % [frame_cap, str(stopped_at)])
	t.check(stopped_at[0] == stopped_at[1], "the two vans stop on the same frame (%s)" % str(stopped_at))
	t.check(alike, "and issue the same draw calls, frame for frame, from creation through the second they stand")
	for van in vans:
		van.free()

## **The same-warning test, as far as the raised hand's second**: the two men an unmarked van lets out
## (the one who comes for her and the one who takes a passer-by) are drawn through the same draw
## calls, frame for frame, from the moment they get out until their notice has run, while the passer-by
## the one is after stands where she does (each looks at the one he is after, so where the two stand
## apart the way he looks is what tells them apart: inbox #2329 in pebbly-otter), and neither
## carries the doubled red caret, hollow or filled, while his hand is up, though she stands inside
## his reach: the hand is the warning both give alike (inbox #2016 in downy-owl). From his first charging frame the man who comes for her carries it; the other
## never does.
func _test_the_two_vans_men_are_drawn_alike_while_the_hand_is_up(t: TestRunner) -> void:
	var spec := DaySpec.for_day(Tuning.REGION_WALL_FIRST_DAY)
	var comes_for_her := Shipped.rows().man_out_of(Shipped.hunting_van(), spec)
	var takes_somebody := Shipped.rows().man_out_of(Shipped.rows().by_id("abduction"), spec)
	t.check(comes_for_her.warns_by_the_raised_hand_alone() and takes_somebody.warns_by_the_raised_hand_alone()
			and comes_for_her.ends_the_day() and not takes_somebody.ends_the_day(),
			"one man who ends the day and one who does not, both warning by the raised hand alone")
	var her := Vector2(-20.0, 0.0)
	var men: Array[EventInstance] = []
	var wheres: Array[WhereSheIs] = []
	for def: EventDef in [comes_for_her, takes_somebody]:
		var man_where := WhereSheIs.nowhere()
		var man := EventInstance.new()
		var surroundings := EventSurroundings.new().reading(Shipped.rows()).hearing(man_where) \
				.drawing_through(DrawnEvent.recording(man, RecordingEventDrawer.new()))
		surroundings.passers_by().use(
				func(_to: Vector2, _within: float, _inside: Rect2) -> Vector2: return her,
				func(_at: Vector2, _within: float) -> Vector2: return her,
				func(_at: Vector2, _within: float) -> PasserBy: return null)
		man.setup(def, Vector2.ZERO, PackedVector2Array(), Vector2.RIGHT, surroundings)
		men.append(man)
		wheres.append(man_where)
	var alike := true
	var never_doubled := true
	var frames := 0
	var standing := true
	var frame_cap := int(round(comes_for_her.telegraphs_for() / STEP)) * 3 + 60
	while standing:
		if frames > frame_cap:
			t.check(false, "the two men's notice ends within %d frames (they still stand after %d)" % [frame_cap, frames])
			break
		var seen: Array = []
		for k in men.size():
			_hold(men[k], wheres[k], her, STEP)
			standing = standing and men[k].is_standing_for_its_notice()
		if not standing:
			break
		for k in men.size():
			var drawer := DrawnEvent.drawer_of(men[k])
			if not men[k].is_inside_tree():
				t.add_child(men[k])
			men[k].queue_redraw()
			await t.get_tree().process_frame
			var calls: Array = []
			for entry in drawer.shown():
				calls.append([entry["kind"], entry["picture"], entry["hollow"], entry["colour"], entry["size"]])
			seen.append(calls)
			never_doubled = never_doubled and men[k].source().caret_strength() != 2
		alike = alike and seen[0] == seen[1]
		frames += 1
	var notice_frames := int(round(comes_for_her.telegraphs_for() / STEP))
	t.check(frames >= notice_frames - 1 and alike,
			"through his whole notice, to the frame before he charges, the two men issue the same draw calls (%d of %d frames)" % [frames, notice_frames])
	t.check(never_doubled, "and neither carries the doubled red caret while he stands, though she is inside his reach")
	for k in men.size():
		_hold(men[k], wheres[k], her, 0.2)
	t.check(not men[0].is_telegraphing() and men[0].source().caret_strength() == 2,
			"the man who comes for her carries the doubled caret once he charges")
	t.check(men[1].source().caret_strength() != 2, "the man who takes somebody never does")
	for man in men:
		man.free()

## **A man who gets out of a vehicle is there whole from one frame to the next, and gone the same way**
## (inbox #2329 in pebbly-otter: growing out of a car and shrinking into it looks odd): the policeman and the guardsman
## an unmarked van lets out, who come back with a passer-by. Read off the drawer on every frame drawn
## from the one he is put down on to the one he is in at the door: his picture at its own size, on his own
## feet, and the passer-by's beside it at theirs. Once he is in, nothing is left of either: no picture, no
## caret, no shadow and no rim, though he is still in the tree until his manager's next sweep.
func _test_a_man_out_of_a_vehicle_is_whole_from_his_first_frame_to_his_last(t: TestRunner) -> void:
	for day: int in [Tuning.REGION_WALL_FIRST_DAY - 1, Tuning.REGION_WALL_FIRST_DAY]:
		var row := HoldingMan.row_on(day)
		var his_sizes := _sizes_of_his_pictures(row)
		var van := EventInstance.new()
		van.setup(Shipped.rows().by_id("abduction"), Vector2(-24.0, 0.0), PackedVector2Array(), Vector2.DOWN,
				EventSurroundings.new().reading(Shipped.rows()).hearing(WhereSheIs.nowhere()))
		var walker := Vector2(60.0, 0.0)
		var drawer := RecordingEventDrawer.new(AtlasLibrary.new())
		var man := EventInstance.new()
		var surroundings := EventSurroundings.new().reading(Shipped.rows()).hearing(WhereSheIs.nowhere()) \
				.drawing_through(DrawnEvent.recording(man, drawer))
		surroundings.passers_by().use(
				func(_to: Vector2, _within: float, _inside: Rect2) -> Vector2: return walker,
				func(_at: Vector2, _within: float) -> Vector2: return walker,
				func(at: Vector2, _within: float) -> PasserBy: return PasserBy.standing_at(at, Color.RED))
		man.setup(row, Vector2.ZERO, PackedVector2Array(), Vector2.RIGHT, surroundings)
		van.let_out(man)
		t.add_child(man)
		var not_whole: Array[String] = []
		var frames := 0
		var with_somebody := 0
		while not man.is_gone() and frames < 1200:
			await t.get_tree().process_frame
			var his := 0
			var theirs := 0
			for drawn in drawer.shown_on(man):
				if drawn["kind"] != &"stand":
					continue
				var picture: String = drawn["picture"]
				if his_sizes.has(picture):
					his += 1
					if drawn["size"] != his_sizes[picture]:
						not_whole.append("frame %d: %s at %s" % [frames, picture, drawn["size"]])
				else:
					theirs += 1
					if drawn["size"] != EventPictures.native_size(picture):
						not_whole.append("frame %d: %s at %s" % [frames, picture, drawn["size"]])
			if his != 1 or theirs != (2 if man.is_holding_someone() else 0) or man.scale != Vector2.ONE \
					or man.modulate != Color.WHITE:
				not_whole.append("frame %d: %d of him, %d of them" % [frames, his, theirs])
			frames += 1
			with_somebody += 1 if man.is_holding_someone() else 0
			man.source().rim().set_strength(EntityHalo.MAX_ALPHA, Palette.HALO_STRONG)
			man.step(STEP)
		t.check(man.is_gone() and with_somebody > 0 and not_whole.is_empty(),
				"'%s' is drawn whole on every one of his %d frames, the %d with a passer-by included (%s)"
				% [row.id(), frames, with_somebody, not_whole.slice(0, 3)])
		var before := drawer.draws.size()
		await t.get_tree().process_frame
		var shadow: GroundShadow = drawer.shadow_of(man)
		t.check(drawer.draws.size() == before and drawer.shown_on(man).is_empty(),
				"and nothing of him, the passer-by, his caret or his rim once he is in (%s)"
				% [drawer.draws.slice(before).map(func(drawn: Dictionary) -> String: return drawn["picture"])])
		t.check(shadow != null and shadow.outlines(Vector2.ZERO).is_empty(), "nor his shadow")
		man.free()
		van.free()

## Every picture a man of `row` is drawn from, with its own size.
static func _sizes_of_his_pictures(row: EventDef) -> Dictionary[String, Vector2]:
	var sizes: Dictionary[String, Vector2] = {}
	var pictures: Array = []
	if EventPictures.modelled(row.picture()) != null:
		pictures = ModelledPictures.all(EventPictures.modelled(row.picture())).keys()
	else:
		for family: Dictionary in [EventPictures.GUARD_ALERT_BY_VIEW, EventPictures.GUARD_LUNGING_BY_VIEW,
				EventPictures.GUARD_GRIPPING_BY_VIEW, EventPictures.GUARD_GRIPPING_BY_VIEW_B]:
			pictures.append_array(family.values())
	for picture: String in pictures:
		sizes[picture] = EventPictures.native_size(picture)
	return sizes

## Whether `instance`, drawn in a real frame through the recording drawer it was handed before
## `setup()`, as its manager's spawner hands the real one, stands a picture of one of `families`
## (the `EventPictures` view maps, each view to a picture): the instance is in the tree, asked to
## redraw, and what its look asked the drawer for in that draw is read off the drawer, as
## `tests/drawn_event.gd` does, without reading the choice out of the look.
func _drawn_from(t: TestRunner, instance: EventInstance, families: Array) -> bool:
	var drawer := DrawnEvent.drawer_of(instance)
	if not instance.is_inside_tree():
		t.add_child(instance)
	instance.queue_redraw()
	await t.get_tree().process_frame
	for entry in drawer.shown():
		if entry["kind"] != &"stand":
			continue
		for family: Dictionary in families:
			if entry["picture"] in family.values():
				return true
	return false

## **The schoolchildren run as one pack behind their leader** *(minty-hedgehog 13)*: one instance
## drawn as five children (`FigureLook`), each in the view of the pack's heading, strung out behind
## the leader by no more than what the row trails (`EventCatalogue.SCHOOLCHILDREN_TRAIL`), each inside
## what the look says it puts on the screen (`drawn_rect_now()`, which the placement that keeps it out
## of her view reads), and with no ground covered between two frames, the same pictures laid at the
## same places, so a child's stride and weave follow the ground the pack covers and nothing else.
## Driven along a route on each of the eight headings, stepped by hand, and drawn through a
## recording drawer.
func _test_the_schoolchildren_run_as_one_pack_behind_their_leader(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("schoolchildren")
	var families: Array[Dictionary] = [EventPictures.SCHOOLCHILD_A_BY_VIEW,
			EventPictures.SCHOOLCHILD_A_BY_VIEW_B, EventPictures.SCHOOLCHILD_B_BY_VIEW,
			EventPictures.SCHOOLCHILD_B_BY_VIEW_B]
	var five := true
	var close_behind := true
	var in_its_view := true
	var inside_its_rect := true
	var held := true
	var deepest := 0.0
	for sector in 8:
		var heading := _heading_for_sector(sector)
		var where := WhereSheIs.nowhere()
		var instance := EventInstance.new()
		instance.setup(def, Vector2.ZERO, PackedVector2Array([Vector2.ZERO, heading * 2000.0]),
				heading, EventSurroundings.new().reading(Shipped.rows()).hearing(where) \
				.drawing_through(DrawnEvent.recording(instance, RecordingEventDrawer.new())))
		instance.arrive_from_its_warning()
		instance.restore(EventSave.new(EventSpawner.age_when_warned(def), 0.0))
		t.add_child(instance)
		instance.set_process(false)
		instance.set_physics_process(false)
		where.tell(heading * 3000.0)
		_hold(instance, where, heading * 3000.0, 0.5)
		var first := await _pack_drawn(t, instance, families)
		var again := await _pack_drawn(t, instance, families)
		five = five and first.size() == 5
		var view: String = EXPECTED_VIEW[sector]
		var rect := _drawn_rect_of(instance)
		for child: Dictionary in first:
			var foot: Vector2 = child["foot"]
			deepest = maxf(deepest, -foot.dot(heading))
			close_behind = close_behind \
					and -foot.dot(heading) <= def.look().trails_behind() + 0.01
			in_its_view = in_its_view and families.any(func(family: Dictionary) -> bool:
					return family[view] == child["picture"])
			inside_its_rect = inside_its_rect and rect.encloses(child["rect"])
		held = held and first.size() == again.size()
		for i in mini(first.size(), again.size()):
			held = held and first[i]["picture"] == again[i]["picture"] \
					and (first[i]["foot"] as Vector2).is_equal_approx(again[i]["foot"])
		instance.free()
	t.check(five, "on every heading the pack is five children")
	t.check(close_behind and deepest > 0.0,
			"strung out behind the leader, the last %.0fpx back, never past the %.0fpx the row trails"
			% [deepest, def.look().trails_behind()])
	t.check(in_its_view, "each child drawn in the view of the pack's heading, on every heading")
	t.check(inside_its_rect, "every child inside what the look says it puts on the screen")
	t.check(held, "with no ground covered between two frames, the same pictures at the same places")

## The children `instance` lays on its own canvas in one drawn frame, in the order laid: each
## `{"picture", "foot", "rect"}` the recording drawer recorded of a picture of `families`, `foot` being the
## ground the figure stands on, which a modelled one's pictures reach below and which he keeps to while the
## canvas is lifted by the event's bob.
func _pack_drawn(t: TestRunner, instance: EventInstance, families: Array[Dictionary]) -> Array[Dictionary]:
	instance.queue_redraw()
	await t.get_tree().process_frame
	var laid: Array[Dictionary] = []
	var modelled := ModelledPictures.all(ModelledFigure.policeman())
	var fake := FakeEvent.answering_as(instance)
	var lift := Vector2(0.0, fake.look_for(instance.row()).current_bob())
	fake.free()
	for entry in DrawnEvent.shown(instance):
		if entry["canvas"] != instance or entry["kind"] != &"stand":
			continue
		if families.any(func(family: Dictionary) -> bool: return entry["picture"] in family.values()):
			var foot: Vector2 = entry["foot"]
			var rect: Rect2 = entry["rect"]
			if modelled.has(entry["picture"]):
				foot += lift - ModelledFigure.policeman().foot()
				rect.position += lift
			laid.append({"picture": entry["picture"], "foot": foot, "rect": rect})
	return laid

## What the look of `instance` says it puts on the screen on this frame (`drawn_rect_now()`), in the
## instance's own space: asked of a look made round a fake answering as the instance does.
func _drawn_rect_of(instance: EventInstance) -> Rect2:
	var fake := FakeEvent.answering_as(instance)
	var rect := fake.look_for(instance.row()).drawn_rect_now()
	fake.free()
	return rect

## **The pack takes a corner the way its leader took it, and never swings round it in one frame**
## *(olive-hedgehog #598)*: a pack turns in her view where the director cut its route short at a stall
## or a skip, or where it leaves by a turning. Walked round the three turns `_round_the_turns()`
## gives, each kind of child paired with its own kind.
func _test_the_pack_runs_round_a_turn_behind_its_leader(t: TestRunner) -> void:
	var kinds: Array[Array] = [
		[EventPictures.SCHOOLCHILD_A_BY_VIEW, EventPictures.SCHOOLCHILD_A_BY_VIEW_B],
		[EventPictures.SCHOOLCHILD_B_BY_VIEW, EventPictures.SCHOOLCHILD_B_BY_VIEW_B]]
	await _round_the_turns(t, Shipped.rows().by_id("schoolchildren"), kinds, "child")

## **The street chase takes a corner the way the robber took it, and the policeman never jumps round
## it** *(minty-hedgehog 13; the lesson of cozy-raven's schoolchildren, a follower that jumped on a
## turn)*: the policeman runs down the ground the robber ran, so where the robber turns a corner, turns
## back, or leaves by a turning, the policeman follows him round it a frame's run at a time, never
## further back than the row trails. Walked round the three turns `_round_the_turns()` gives, the
## robber's pictures and the policeman's each paired with their own.
func _test_the_chase_runs_round_a_turn_without_a_jump(t: TestRunner) -> void:
	var kinds: Array[Array] = [
		[EventPictures.ROBBER_FLEEING_BY_VIEW, EventPictures.ROBBER_FLEEING_BY_VIEW_B],
		[_policeman_in(ModelledFigure.Pose.RUNNING)]]
	await _round_the_turns(t, Shipped.rows().by_id("street_chase"), kinds, "figure")

## A real instance of `def`, a row drawn as several figures standing along the ground it covered, is
## walked down a route that turns a quarter, one that turns back on itself, and one that ends and
## leaves by a way on that turns a quarter (`_TurningWayOn`), its departure walking the turn and its
## trail kept while it leaves, drawn on every tick, and each frame's figures are paired with the last
## frame's, each kind (`kinds`, the families each kind is drawn from) with its own kind, so that none
## has moved further than it can. That is three frames' run: its own run, what a weave carries it
## across in that run and what the bend turns its place across by, each under a frame's run. The
## pairing is whichever moves the furthest figure least, so two figures that pass each other on a half
## turn are not counted as a jump. Round every turn no figure is further from the first than the row
## trails, either, which the leaving case fails with the trail not kept while it leaves
## (`EventTrail.step_leaving()` doing nothing): the first walks off from the rest left where its
## departure began. `noun` names one figure in the checks.
func _round_the_turns(t: TestRunner, def: EventDef, kinds: Array[Array], noun: String) -> void:
	var run := def.route().speed() * STEP
	var families: Array[Dictionary] = []
	for kind: Array in kinds:
		for family: Dictionary in kind:
			families.append(family)
	var turns := {
		"a quarter turn": PackedVector2Array([Vector2.ZERO, Vector2(120.0, 0.0), Vector2(120.0, 400.0)]),
		"a half turn": PackedVector2Array([Vector2.ZERO, Vector2(120.0, 0.0), Vector2(-280.0, 0.0)]),
		"a turning it leaves by": PackedVector2Array([Vector2.ZERO, Vector2(120.0, 0.0)]),
	}
	for turn: String in turns:
		var leaves := turn == "a turning it leaves by"
		var where := WhereSheIs.nowhere()
		var instance := EventInstance.new()
		instance.setup(def, Vector2.ZERO, turns[turn], Vector2.RIGHT,
				EventSurroundings.new().reading(Shipped.rows()).hearing(where) \
				.drawing_through(DrawnEvent.recording(instance, RecordingEventDrawer.new())))
		instance.arrive_from_its_warning()
		instance.restore(EventSave.new(EventSpawner.age_when_warned(def), 0.0))
		if leaves:
			instance.go_on_by(_TurningWayOn.new())
		t.add_child(instance)
		instance.set_process(false)
		instance.set_physics_process(false)
		var her := Vector2(60.0, -160.0) if leaves else Vector2(60.0, 160.0)
		var last: Array[Array] = []
		var furthest_move := 0.0
		var furthest_back := 0.0
		var frames := 0
		var without_a_kind := 0
		var leaving_from := Vector2.INF
		for i in int(round(2.6 / STEP)):
			_hold(instance, where, her, STEP)
			if instance.is_gone():
				break
			if instance.is_on_its_way_out() and leaving_from == Vector2.INF:
				leaving_from = instance.position
			var laid := await _pack_drawn(t, instance, families)
			var now: Array[Array] = []
			for k in kinds.size():
				now.append([])
			for figure: Dictionary in laid:
				var foot: Vector2 = figure["foot"]
				furthest_back = maxf(furthest_back, foot.length())
				for k in kinds.size():
					if kinds[k].any(func(family: Dictionary) -> bool:
							return figure["picture"] in family.values()):
						now[k].append(instance.position + foot)
			without_a_kind += 1 if now.any(func(of_kind: Array) -> bool: return of_kind.is_empty()) else 0
			if not last.is_empty():
				for k in kinds.size():
					furthest_move = maxf(furthest_move, _least_furthest_move(last[k], now[k]))
				frames += 1
			last = now
		var turned_off := Vector2.INF if leaving_from == Vector2.INF else instance.position - leaving_from
		instance.free()
		if leaves:
			t.check(turned_off != Vector2.INF and turned_off.y > def.look().trails_behind(),
					"'%s' leaves, and its departure walks the turn, %s from where it began to leave"
					% [def.id(), str(turned_off)])
		t.check(without_a_kind == 0, "'%s' round %s, each kind of %s is drawn on every tick (%d without)"
				% [def.id(), turn, noun, without_a_kind])
		t.check(frames > 100 and furthest_move <= 3.0 * run,
				"'%s' round %s, no %s moves more than three frames' run between two ticks (%.1fpx at most, against %.1fpx, over %d frames)"
				% [def.id(), turn, noun, furthest_move, 3.0 * run, frames])
		t.check(furthest_back <= def.look().trails_behind() + 0.01,
				"and no %s is further from the first than the %.0fpx the row trails (%.1fpx at most)"
				% [noun, def.look().trails_behind(), furthest_back])

## **A way on that gives no live leg** (`next_leg()`), so its row's route ends where it ends, **and a
## leg to leave by that turns**: a tile on the way it is asked about, then four tiles to that way's
## right, so a departure that walks it turns a quarter turn. `tests/test_event_departure.gd`'s
## `FakeWayOn`, without its record of what it was asked.
class _TurningWayOn extends WayOn:
	func _init() -> void:
		super(null, null, null)

	## Overrides WayOn.next_leg.
	func next_leg(_row: EventDef, _at: Vector2, _heading: Vector2,
			_her: Vector2) -> PackedVector2Array:
		return PackedVector2Array()

	## Overrides WayOn.leg_to_leave_by.
	func leg_to_leave_by(_row: EventDef, at: Vector2, heading: Vector2,
			_her: Vector2) -> PackedVector2Array:
		var turn := heading.orthogonal() * -1.0
		return PackedVector2Array([at, at + heading * Tuning.TILE_SIZE,
				at + heading * Tuning.TILE_SIZE + turn * 4.0 * Tuning.TILE_SIZE])

## The furthest any of `after` stands from the one of `before` it is paired with, under the pairing
## that makes that least; INF when the two counts differ.
func _least_furthest_move(before: Array, after: Array) -> float:
	if before.size() != after.size():
		return INF
	if before.is_empty():
		return 0.0
	var best := INF
	for i in after.size():
		var rest := after.duplicate()
		rest.remove_at(i)
		var others := before.duplicate()
		others.remove_at(0)
		var here: float = (before[0] as Vector2).distance_to(after[i] as Vector2)
		best = minf(best, maxf(here, _least_furthest_move(others, rest)))
	return best

## **The street chase is a robber running with a policeman behind him** *(minty-hedgehog 13)*: one
## instance drawn as two figures (`FigureLook`), the robber with the handbag where the instance is and
## the policeman `EventCatalogue.CHASE_TRAIL` back along the ground it ran, each in the view of the
## chase's heading, each inside what the look says it puts on the screen (`drawn_rect_now()`, which
## the placement that keeps it out of her view reads), and with no ground covered between two frames,
## the same pictures at the same places. Driven along a straight route on each of the eight headings,
## stepped by hand, and drawn through a recording drawer.
func _test_the_street_chase_is_a_robber_with_a_policeman_behind_him(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("street_chase")
	var robber: Array[Dictionary] = [EventPictures.ROBBER_FLEEING_BY_VIEW,
			EventPictures.ROBBER_FLEEING_BY_VIEW_B]
	var policeman: Array[Dictionary] = [_policeman_in(ModelledFigure.Pose.RUNNING)]
	var running := ModelledFigure.Pose.RUNNING
	var families: Array[Dictionary] = robber + policeman
	var two := true
	var placed := true
	var in_its_view := true
	var inside_its_rect := true
	var held := true
	for sector in 8:
		var heading := _heading_for_sector(sector)
		var where := WhereSheIs.nowhere()
		var instance := EventInstance.new()
		instance.setup(def, Vector2.ZERO, PackedVector2Array([Vector2.ZERO, heading * 2000.0]),
				heading, EventSurroundings.new().reading(Shipped.rows()).hearing(where) \
				.drawing_through(DrawnEvent.recording(instance, RecordingEventDrawer.new())))
		instance.arrive_from_its_warning()
		instance.restore(EventSave.new(EventSpawner.age_when_warned(def), 0.0))
		t.add_child(instance)
		instance.set_process(false)
		instance.set_physics_process(false)
		where.tell(heading * 3000.0)
		_hold(instance, where, heading * 3000.0, 1.0)
		var first := await _pack_drawn(t, instance, families)
		var again := await _pack_drawn(t, instance, families)
		var view: String = EXPECTED_VIEW[sector]
		var rect := _drawn_rect_of(instance)
		var robbers := first.filter(func(figure: Dictionary) -> bool:
				return robber.any(func(family: Dictionary) -> bool:
						return figure["picture"] in family.values()))
		var policemen := first.filter(func(figure: Dictionary) -> bool:
				return policeman.any(func(family: Dictionary) -> bool:
						return figure["picture"] in family.values()))
		two = two and first.size() == 2 and robbers.size() == 1 and policemen.size() == 1
		if robbers.size() == 1 and policemen.size() == 1:
			placed = placed and (robbers[0]["foot"] as Vector2).length() < 0.01 \
					and (policemen[0]["foot"] as Vector2).distance_to(
							-heading * def.look().trails_behind()) < 0.5
		for figure: Dictionary in first:
			in_its_view = in_its_view and (_policeman_in(running, sector).has(figure["picture"])
					or robber.any(func(family: Dictionary) -> bool:
							return family[view] == figure["picture"]))
			inside_its_rect = inside_its_rect and rect.encloses(figure["rect"])
		held = held and first.size() == again.size()
		for i in mini(first.size(), again.size()):
			held = held and first[i]["picture"] == again[i]["picture"] \
					and (first[i]["foot"] as Vector2).is_equal_approx(again[i]["foot"])
		instance.free()
	t.check(two, "on every heading the chase is two figures, the robber and the policeman")
	t.check(placed, "the robber where the instance is, the policeman %.0fpx back along the ground run"
			% def.look().trails_behind())
	t.check(in_its_view, "each drawn in the view of the chase's heading, on every heading")
	t.check(inside_its_rect, "both inside what the look says it puts on the screen")
	t.check(held, "with no ground covered between two frames, the same pictures at the same places")

## **A man who arrives already charging never shows the warning**: the van's guard a task sends and
## the policeman or guardsman a torn poster sends come at her from their first frame, warned of by
## their screen-edge badge alone.
func _test_no_guard_who_arrives_charging_takes_the_alert(t: TestRunner) -> void:
	for id: String in ["van_guard_giving_chase", "policeman_giving_chase", "guardsman_giving_chase"]:
		var def := Shipped.rows().by_id(id)
		t.check(def.starts_by(PursuitSpec.Start.ARRIVES_CHASING) and not def.pursuit().stands_for_its_notice(),
				"'%s' arrives charging and does not stand for a notice" % id)
		var instance_where := WhereSheIs.nowhere()
		var instance := EventInstance.new()
		instance.setup(def, Vector2.ZERO, PackedVector2Array(), Vector2.RIGHT,
				EventSurroundings.new().reading(Shipped.rows()) \
				.hearing(instance_where) \
					.drawing_through(DrawnEvent.recording(instance, RecordingEventDrawer.new())))
		var alert := false
		for i in int(round(3.0 / STEP)):
			_hold(instance, instance_where, Vector2(0.0, 100.0), STEP)
			alert = alert or await _drawn_from(t, instance,
					[EventPictures.GUARD_ALERT_BY_VIEW,
							_policeman_in(ModelledFigure.Pose.ALERT)])
		t.check(not alert and await _drawn_from(t, instance, _charging(def)),
				"'%s' is drawn charging and never in an alert" % id)
		instance.free()

# --------------------------------------------------------------- M108's vehicle item ---
# `EventLook._draw_eight_view()`'s `side_faces_west` parameter, and the per-family binding in
# `draw_body()` that decides it — see that function's own doc comment and
# `docs/evidence/svg-vehicles-2026-09-10/facings.csv`.

## Which catalogue row exercises each vehicle family's own heading source: `fire_truck`,
## `military_convoy` and `police_patrol` are mobile and reach every sector in real play;
## `delivery_van`, `ice_cream_van`, `reversing_lorry` and `abduction` (while idling) never turn away
## from their own fixed siting, and neither does `night_raid`, hot or cold — but `setup()`'s `face`
## argument sets `_heading` and the starting `_view_sector` the same way regardless, so every sector
## is reachable here for the purpose of pinning the table, whether or not the row would ever be
## seen at it in play.
const VEHICLE_DEF_ID := {
	"delivery_van": "delivery_van",
	"fire_engine": "fire_truck",
	"ice_cream_van": "ice_cream_van",
	"lorry": "reversing_lorry",
	"unmarked_van": "abduction",
	"army_truck": "military_convoy",
	"police_car": "police_patrol",
	"riot_van": "night_raid",
}

## Each vehicle family's own mirror per sector (0 E .. 7 NE), transcribed directly from
## `facings.csv`'s own `mirror_x` column rather than re-derived from `EightDirection.is_mirrored()`
## — so a mistake in `_draw_eight_view()`'s `side_faces_west` inversion cannot cancel a mistake
## here. Every family matches `EXPECTED_MIRRORED` exactly except at sectors 0 (E) and 4 (W), which
## invert for the five whose `"side"` picture is authored facing west (`VEHICLE_SIDE_FACES_WEST`),
## `riot_van` among them.
const VEHICLE_MIRROR_BY_SECTOR := {
	"delivery_van": [true, false, false, true, false, true, false, false],
	"fire_engine": [true, false, false, true, false, true, false, false],
	"unmarked_van": [true, false, false, true, false, true, false, false],
	"army_truck": [true, false, false, true, false, true, false, false],
	"ice_cream_van": [false, false, false, true, true, true, false, false],
	"lorry": [false, false, false, true, true, true, false, false],
	"police_car": [false, false, false, true, true, true, false, false],
	"riot_van": [true, false, false, true, false, true, false, false],
}

## The whole binding, per family and per sector: the view `EIGHT_VIEW_BY_SECTOR` names, and the
## mirror `_draw_eight_view()` would actually draw with once `VEHICLE_SIDE_FACES_WEST[name]` is
## applied — checked against `VEHICLE_MIRROR_BY_SECTOR`'s own literal transcription of
## `facings.csv` rather than against the formula under test.
func _test_vehicle_views_match_facings_csv_per_sector(t: TestRunner) -> void:
	for name: String in VEHICLE_SIDE_REUSE:
		var side_faces_west: bool = VEHICLE_SIDE_FACES_WEST[name]
		var expected_mirror: Array = VEHICLE_MIRROR_BY_SECTOR[name]
		var instance := FakeEvent.new()
		var look := instance.look_for(Shipped.rows().by_id(VEHICLE_DEF_ID[name]))
		for sector in range(8):
			# Started from the opposite sector every time — the same discipline
			# `_test_select_view_holds_and_mirrors` uses — so a pass is never an accident of the
			# previous iteration's hold agreeing with this one.
			look.face(_heading_for_sector((sector + 4) % 8))
			var view := look.select_view(_heading_for_sector(sector))
			var mirror := look.is_mirrored()
			if view == "side" and side_faces_west:
				mirror = not mirror
			t.check(view == EXPECTED_VIEW[sector],
					"%s sector %d selects the %s view (got %s)"
					% [name, sector, EXPECTED_VIEW[sector], view])
			t.check(mirror == expected_mirror[sector],
					"%s sector %d mirrors %s per facings.csv (got %s)"
					% [name, sector, expected_mirror[sector], mirror])
		instance.free()

## `delivery_van` and `ice_cream_van` are always sited facing east — `AT_THE_KERB` never sets
## `EventPlan.faces()` away from its own default — so binding them onto the shared
## eight-view table must still draw exactly the `"side"` view for a fresh siting, the one view
## either row has ever shown.
func _test_kerb_parked_vans_keep_their_axis_chosen_view(t: TestRunner) -> void:
	for name: String in ["delivery_van", "ice_cream_van"]:
		var instance := FakeEvent.new()
		var look := instance.look_for(Shipped.rows().by_id(name))
		t.check(look.select_view(Vector2.ZERO) == "side",
				"%s's own default east facing still lands on the side view" % name)
		instance.free()

## `reversing_lorry` (`AGAINST_THE_BUILDING`) only ever faces due east or west —
## `RowGround._wants_this_side()` refuses any facing that is not purely horizontal — so its
## front, back and diagonal views are never actually reachable in play; binding it onto the shared
## table must not change that.
func _test_reversing_lorry_only_ever_faces_the_side_view(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("reversing_lorry")
	for face: Vector2 in [Vector2.RIGHT, Vector2.LEFT]:
		var instance := FakeEvent.new()
		instance.heading = face
		var look := instance.look_for(def)
		t.check(look.select_view(Vector2.ZERO) == "side",
				"reversing_lorry facing %s still lands on the side view" % face)
		instance.free()

## Every front, back and diagonal view's own ground contact — the vehicle's wheels — sits within a
## few pixels of its own canvas's bottom edge, the same edge `Sprites.draw_standing()` places at the
## event's ground point (`_draw_eight_view()` always draws at local `Vector2.ZERO`, the same point
## the row's body shape's own shadow is centred on, with no per-view offset anywhere in
## between). A picture whose ink stopped well short of the bottom would draw the vehicle floating
## above its own shadow. The tolerance is generous on purpose — the fact worth pinning is "close to
## the edge," not any one picture's own last row of pixels; `docs/evidence/svg-vehicles-2026-09-10/
## README.md` puts every family's own tyre contact within 5px of it.
const FOOTPRINT_TOLERANCE_PX := 8.0

func _test_vehicle_views_are_grounded_at_the_canvas_bottom(t: TestRunner) -> void:
	# The pixels come off the baked page rather than out of the authoring SVG: the sources live
	# under `art/`, which the engine ignores, and the page is what the game actually draws.
	var page := AtlasLibrary.new().page_image(EventPictures.ATLAS_GROUP)
	t.check(page != null, "the baked events page reads back as an image")
	if page == null:
		return
	for name: String in VEHICLE_SIDE_REUSE:
		var by_view: Dictionary = FAMILY_DICTS[name]
		for view: String in ["front", "back", "front_diagonal", "back_diagonal"]:
			var picture: String = by_view[view]
			var image := page.get_region(AtlasTable.baked().region_rect(StringName(picture)))
			var bounds := image.get_used_rect()
			t.check(bounds.size.y > 0, "%s's %s view has some ink to measure" % [name, view])
			var ground := bounds.end.y
			# A vehicle that rolls on wheels of its own touches the ground with those: its body
			# rides a bob above them, so the wheels picture is the ground contact being measured.
			var wheels := StringName(picture + "_wheels")
			if AtlasTable.baked().has_region(wheels):
				var wheel_image := page.get_region(AtlasTable.baked().region_rect(wheels))
				ground = maxi(ground, wheel_image.get_used_rect().end.y)
			var gap := image.get_height() - ground
			t.check(gap <= FOOTPRINT_TOLERANCE_PX,
					"%s's %s view grounds within %dpx of its own canvas bottom (got %dpx)"
					% [name, view, FOOTPRINT_TOLERANCE_PX, gap])

## How far up from the bottom of a picture's ink counts as where it meets the ground, in px.
const GROUND_ROWS_PX := 3.0

## **The food cart lies with its long side along the kerb, and meets the ground inside its body**: on
## an east-west street it is drawn in its side picture, on a north-south one in its end picture,
## read off the street it stands on as a spread's axis is (`EventInstance.runs_vertically()`), each
## stood through a recording drawer on a street of that axis. Each picture's ink in its bottom
## `GROUND_ROWS_PX`, read off the baked page as the vehicles' grounding is, is no wider than twice
## the row's body, the solid half-silhouette it obstructs as; the umbrella above may overhang.
func _test_the_food_cart_lies_along_its_kerb(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("food_cart")
	var page := AtlasLibrary.new().page_image(EventPictures.ATLAS_GROUP)
	t.check(page != null, "the baked events page reads back as an image")
	var streets: Array[Array] = [[EastWestStreet.new(), EventPictures.FOOD_CART, "an east-west"],
			[NorthSouthStreet.new(), EventPictures.FOOD_CART_END, "a north-south"]]
	for street in streets:
		var map: WorldMap = street[0]
		var expected: String = street[1]
		var instance: EventInstance = await DrawnEvent.stand(t, def, false, null, map)
		var stood: Array[String] = []
		for entry in DrawnEvent.shown(instance):
			if entry.canvas == instance and entry.kind == &"stand" and not stood.has(entry.picture):
				stood.append(entry.picture)
		instance.free()
		t.check(stood == [expected], "on %s street the food cart is drawn in %s (%s)"
				% [street[2], expected, str(stood)])
		if page == null:
			continue
		var width := _ground_ink_width(page, expected)
		t.check(width > 0.0 and width <= def.obstructs_within() * 2.0,
				"%s meets the ground across %.1fpx, inside twice its %.0fpx body"
				% [expected, width, def.obstructs_within()])

## How wide `picture`'s ink is across its bottom `GROUND_ROWS_PX`, in the picture's own units, read
## off the baked events `page` as the vehicles' grounding is: where it meets the ground. 0 for a
## picture with no ink there.
func _ground_ink_width(page: Image, picture: String) -> float:
	var image := page.get_region(AtlasTable.baked().region_rect(StringName(picture)))
	var used := image.get_used_rect()
	var scale := float(image.get_width()) / EventPictures.native_size(picture).x
	var left := image.get_width()
	var right := -1
	for y in range(maxi(used.position.y, used.end.y - ceili(GROUND_ROWS_PX * scale)), used.end.y):
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.5:
				left = mini(left, x)
				right = maxi(right, x)
	if right < left:
		return 0.0
	return float(right - left + 1) / scale

## **The unmarked van's body is as long and as wide as its pictures meet the ground**: the capsule it
## collides as (`EventDef.ground_shape()`) is as long as its side picture's ink is across, bumper to
## bumper, and as wide as its front and back pictures' ink, flank to flank (the tyres are pictures
## of their own), within a pixel once the outline's one pixel on either side is taken off, read off
## the baked events page. The raid's van and the escape's van are the same body. A spine and a rounding given
## in the wrong order leave the length and make the width wrong, as the original did (28 across a
## picture 26 across).
func _test_the_unmarked_vans_body_is_as_long_and_wide_as_its_picture(t: TestRunner) -> void:
	var page := AtlasLibrary.new().page_image(EventPictures.ATLAS_GROUP)
	t.check(page != null, "the baked events page reads back as an image")
	if page == null:
		return
	var rows := Shipped.rows()
	var outline := 2.0
	var length := _whole_ink_width(page, EventPictures.UNMARKED_VAN_BY_VIEW["side"]) - outline
	var widths: Array[float] = [
			_whole_ink_width(page, EventPictures.UNMARKED_VAN_BY_VIEW["front"]) - outline,
			_whole_ink_width(page, EventPictures.UNMARKED_VAN_BY_VIEW["back"]) - outline]
	for van: EventDef in [rows.by_id("abduction"), rows.escape_van()]:
		var shape := van.ground_shape()
		var along := (shape.spine_half_length() + shape.rounding_radius()) * 2.0
		var across := shape.rounding_radius() * 2.0
		t.check(absf(along - length) <= 1.0,
				"'%s' is %.0fpx along its heading, its side picture is %.0fpx long"
				% [van.id(), along, length])
		for width in widths:
			t.check(absf(across - width) <= 1.0,
					"'%s' is %.0fpx across, its end picture is %.0fpx wide"
					% [van.id(), across, width])

## How wide `picture`'s whole ink is, in the picture's own units, read off the baked events `page`.
func _whole_ink_width(page: Image, picture: String) -> float:
	var image := page.get_region(AtlasTable.baked().region_rect(StringName(picture)))
	return float(image.get_used_rect().size.x) / (float(image.get_width())
			/ EventPictures.native_size(picture).x)

## How many tiles along a street the repair van is stood on to see its crews.
const REPAIR_VAN_TILES := 12

## **A repair van is drawn as the crew the tile it stands on picks** *(minty-hedgehog 13:
## "sewer/cable/electricity repair van")*: one row, three pictures (`LookSpec.in_variants()`), which
## of them read off where it stands (`EventInstance.picture_variant()`), so the same site is the
## same crew every time. Stood through a recording drawer along `REPAIR_VAN_TILES` tiles of an
## east-west street and of a north-south one, each van is drawn in its crew's side picture on the
## first and its end picture on the second, and all three crews are drawn along each. A van stood
## again at the same place, as a plan streamed out and back in is, and one stood at another pixel
## of the same tile, are drawn as the same crew. A row with one picture answers the first wherever
## it stands. Each crew's pictures meet the ground inside twice the row's body, the disc it
## obstructs as (`_ground_ink_width()`).
func _test_a_repair_van_is_the_crew_its_tile_picks(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("repair_van")
	var streets: Array[Array] = [
			[EastWestStreet.new(), EventPictures.REPAIR_VAN_SIDES, Vector2.RIGHT, "an east-west"],
			[NorthSouthStreet.new(), EventPictures.REPAIR_VAN_ENDS, Vector2.DOWN, "a north-south"]]
	for street in streets:
		var map: WorldMap = street[0]
		var crews: Array[String] = street[1]
		var along: Vector2 = street[2]
		var vans: Array[EventInstance] = []
		for i in REPAIR_VAN_TILES:
			vans.append(DrawnEvent.build(t, def, false, null, map,
					DrawnEvent.AT + along * Tuning.TILE_SIZE * float(i)))
		await DrawnEvent.frames(t)
		var drawn: Array[String] = []
		for van in vans:
			var stood := _stood_on_its_own_canvas(van)
			var crew := van.picture_variant()
			t.check(crew >= 0 and crew < crews.size() and stood == [crews[crew]],
					"on %s street a repair van at %s is drawn as its crew %d (%s)"
					% [street[3], van.position, crew, str(stood)])
			if stood.size() == 1 and not drawn.has(stood[0]):
				drawn.append(stood[0])
			van.free()
		t.check(drawn.size() == crews.size(),
				"along %d tiles of %s street every crew is drawn (%s)"
				% [REPAIR_VAN_TILES, street[3], str(drawn)])
	var map := EastWestStreet.new()
	var first: EventInstance = await DrawnEvent.stand(t, def, false, null, map)
	var once := _stood_on_its_own_canvas(first)
	first.free()
	var again: EventInstance = await DrawnEvent.stand(t, def, false, null, map)
	var nearby: EventInstance = await DrawnEvent.stand(t, def, false, null, map,
			DrawnEvent.AT + Vector2(5.0, 3.0))
	t.check(once.size() == 1 and _stood_on_its_own_canvas(again) == once
			and _stood_on_its_own_canvas(nearby) == once,
			"a repair van stood again where it stood, and at another pixel of its tile, is drawn "
			+ "as the same crew (%s, %s, %s)" % [str(once), str(_stood_on_its_own_canvas(again)),
					str(_stood_on_its_own_canvas(nearby))])
	again.free()
	nearby.free()
	var van_row := Shipped.rows().by_id("delivery_van")
	for i in 4:
		var plain := DrawnEvent.build(t, van_row, false, null, map,
				DrawnEvent.AT + Vector2.RIGHT * Tuning.TILE_SIZE * float(i))
		t.check(plain.picture_variant() == 0,
				"a row with one picture is drawn in it wherever it stands (%d)" % plain.picture_variant())
		plain.free()
	var page := AtlasLibrary.new().page_image(EventPictures.ATLAS_GROUP)
	t.check(page != null, "the baked events page reads back as an image")
	if page == null:
		return
	for picture: String in EventPictures.REPAIR_VAN_SIDES + EventPictures.REPAIR_VAN_ENDS:
		var width := _ground_ink_width(page, picture)
		t.check(width > 0.0 and width <= def.obstructs_within() * 2.0,
				"%s meets the ground across %.1fpx, inside twice its %.0fpx body"
				% [picture, width, def.obstructs_within()])

## The pictures `instance` stood on its own canvas the last time it was drawn, each once.
func _stood_on_its_own_canvas(instance: EventInstance) -> Array[String]:
	var stood: Array[String] = []
	for entry in DrawnEvent.shown(instance):
		if entry.canvas == instance and entry.kind == &"stand" and not stood.has(entry.picture):
			stood.append(entry.picture)
	return stood

## `burst_water_main`'s crater is sunk into the road rather than standing on it, so the player
## asked for no shadow under it — the row's look says whether a shadow goes under its body
## (`LookSpec.casts_a_shadow()`), the question `_draw_body_shadow()` reads, and this pins that
## answer the same way the rest of this file pins one rather than calling a `_draw_*` function
## directly. `fallen_tree` shares the row's single-body geometry (`docs/EVENTS.md`, "Seal
## pictures") and keeps the ordinary shadow, so that answer is the only difference between the two.
func _test_burst_water_main_draws_no_body_shadow(t: TestRunner) -> void:
	t.check(not Shipped.rows().by_id("burst_water_main").look().casts_a_shadow(),
			"burst_water_main opts out of the body shadow every other seal draws")
	t.check(Shipped.rows().by_id("fallen_tree").look().casts_a_shadow(),
			"fallen_tree, burst_water_main's same-geometry sibling, keeps the ordinary body shadow")

## **The riot van and the moving van cast one oval per wheel pair, under a body of their own**
## (minty-hedgehog 1): their ground shape is the scene round them (`EventVehicleLook.SCENE_SHAPED`,
## the night raid's disc holding its officers, the moving van's band under its ramp), wider than the
## van, so their shadow is laid under a body read off the picture they are drawn with. The riot van
## at every sector, and the moving van side on and end on, cast two ovals together no wider than the
## picture drawn for that view, where the night raid's scene is wider than the riot van.
func _test_a_scene_shaped_van_casts_its_shadow_under_its_wheels(t: TestRunner) -> void:
	var raid := Shipped.rows().by_id("night_raid")
	var raid_side := EventPictures.native_size(EventPictures.RIOT_VAN_BY_VIEW["side"]).x
	t.check(_outlines_bounds([raid.ground_shape().shadow_outline(Vector2.ZERO)]).size.x
			> raid_side, "the night raid's scene is wider than the riot van's side picture")
	for sector in range(8):
		var instance := FakeEvent.new()
		instance.heading = Vector2.from_angle(deg_to_rad(sector * 45.0))
		instance.shape = raid.ground_shape()
		var look := instance.look_for(raid)
		var drawn := EventPictures.native_size(
				EventPictures.RIOT_VAN_BY_VIEW[look.select_view(instance.heading)]).x
		var outlines := look.shadow_outlines(Vector2.ZERO)
		var width := _outlines_bounds(outlines).size.x
		t.check(outlines.size() == 2 and width <= drawn,
				"the riot van at sector %d casts two ovals no wider than its %.0fpx picture (%d, %.1fpx)"
				% [sector, drawn, outlines.size(), width])
		instance.free()
	var moving := Shipped.rows().by_id("moving_van")
	for side_on: bool in [true, false]:
		var instance := FakeEvent.new()
		instance.side_on = side_on
		instance.solid_direction = Vector2.RIGHT if side_on else Vector2.DOWN
		instance.shape = moving.ground_shape()
		var look := instance.look_for(moving)
		var picture := EventPictures.stationary_vehicle_texture(EventDef.Look.MOVING_VAN, side_on)
		var drawn := EventPictures.stationary_vehicle_extent(picture, side_on,
				moving.body().drawn_width()).x
		var outlines := look.shadow_outlines(Vector2.ZERO)
		var width := _outlines_bounds(outlines).size.x
		if not side_on:
			_check_the_end_on_van_stands_on_its_tyres(t, outlines, picture)
		t.check(outlines.size() == 2 and width <= drawn,
				"the moving van %s casts two ovals no wider than its %.0fpx picture (%d, %.1fpx)"
				% ["side on" if side_on else "end on", drawn, outlines.size(), width])
		instance.free()

## The moving van end on is stood on its picture's bottom row, the ramp's foot, `picture`'s height
## below its node, and its rear tyres end rows above it: the nearer oval's middle lies on the row
## its tyres' feet stand on, read off the picture's own source (the lowest edge of its dark tyre
## rectangles), and not the ramp's foot below it.
func _check_the_end_on_van_stands_on_its_tyres(t: TestRunner, outlines: Array[PackedVector2Array],
		picture: String) -> void:
	var source := FileAccess.get_file_as_string("res://art/events/moving_van_vertical.svg")
	var tyre_feet: Array[float] = []
	var tyre := RegEx.create_from_string(
			"<rect x=\"[0-9.]+\" y=\"([0-9.]+)\" width=\"[0-9.]+\" height=\"([0-9.]+)\" fill=\"#221f28\"")
	for found in tyre.search_all(source):
		tyre_feet.append(float(found.get_string(1)) + float(found.get_string(2)))
	t.check(tyre_feet.size() == 2, "the end-on moving van's source draws two rear tyres (%d)" % tyre_feet.size())
	if tyre_feet.size() != 2:
		return
	var picture_height := EventPictures.native_size(picture).y
	var tyre_line: float = float(tyre_feet.max()) - picture_height
	var nearer := -INF
	for outline in outlines:
		nearer = maxf(nearer, _outlines_bounds([outline]).get_center().y)
	t.check(absf(nearer - tyre_line) < 1.0,
			"the end-on moving van's nearer oval lies on the line its tyres stand on (%.1f against %.1f; the ramp's foot is at 0)"
			% [nearer, tyre_line])

## The box round every point of `outlines`.
func _outlines_bounds(outlines: Array[PackedVector2Array]) -> Rect2:
	var bounds := Rect2()
	var first := true
	for outline in outlines:
		for point in outline:
			if first:
				bounds = Rect2(point, Vector2.ZERO)
				first = false
			else:
				bounds = bounds.expand(point)
	return bounds

# ------------------------------------------------------------ the wheels ---

## **Every vehicle that moves rolls on a wheels picture of its own**, one per view, baked on the
## `events` page on exactly its body's canvas — the one size `Sprites.draw_standing()` bottom-centres
## both by — and listed with the look's own sources, so the atlas completeness check covers it. The
## ones drawn under their body name wheels that exist.
func _test_every_moving_vehicle_has_wheels_on_its_own_canvas(t: TestRunner) -> void:
	var looks := {
		EventDef.Look.POLICE_CAR: EventPictures.POLICE_CAR_BY_VIEW,
		EventDef.Look.FIRE_ENGINE: EventPictures.FIRE_ENGINE_BY_VIEW,
		EventDef.Look.UNMARKED_VAN: EventPictures.UNMARKED_VAN_BY_VIEW,
		EventDef.Look.RIOT_VAN: EventPictures.RIOT_VAN_BY_VIEW,
		EventDef.Look.ARMY_TRUCK: EventPictures.ARMY_TRUCK_BY_VIEW,
		EventDef.Look.LORRY: EventPictures.LORRY_BY_VIEW,
	}
	t.check(EventPictures.WHEELS_BY_LOOK.size() == looks.size(),
			"the moving vehicles and nothing else roll on wheels of their own (%d looks)"
			% EventPictures.WHEELS_BY_LOOK.size())
	var named := {}
	for look: EventDef.Look in looks.keys():
		t.check(EventPictures.WHEELS_BY_LOOK.has(look), "look %d has wheels" % look)
		var wheels_by_view: Dictionary = EventPictures.WHEELS_BY_LOOK.get(look, {})
		var body_by_view: Dictionary = looks[look]
		var sources := EventPictures.family_sources(look)
		for view: String in body_by_view.keys():
			var wheels := str(wheels_by_view.get(view, ""))
			var body := str(body_by_view[view])
			named[wheels] = true
			t.check(AtlasTable.baked().has_region(StringName(wheels)),
					"%s's wheels (%s) are baked" % [body, wheels])
			t.check(AtlasTable.baked().native_size(StringName(wheels))
					== AtlasTable.baked().native_size(StringName(body)),
					"%s's wheels share its canvas" % body)
			t.check(wheels in sources, "%s is among its look's own sources" % wheels)
	for wheels: String in EventPictures.WHEELS_BEHIND_THE_BODY:
		t.check(named.has(wheels), "%s, drawn under its body, is one of the wheels tables' own"
				% wheels)
	for parked: EventDef.Look in [EventDef.Look.DELIVERY_VAN, EventDef.Look.ICE_CREAM_VAN]:
		t.check(not EventPictures.WHEELS_BY_LOOK.has(parked),
				"a parked van (look %d) keeps its wheels in its one picture" % parked)

## **The unmarked van, a car that drives, is drawn with its wheels in the view its heading selects**: a real
## `abduction` instance driving along each of the eight headings, drawn through a recording drawer, stands its
## body and wheels pictures of that view on its own canvas, the wheels first where the tables put them
## behind the body (`EventPictures.WHEELS_BEHIND_THE_BODY`) and after it otherwise, and no other picture.
func _test_the_unmarked_van_is_drawn_over_its_wheels_in_every_view(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("abduction")
	var wheels_by_view: Dictionary = EventPictures.WHEELS_BY_LOOK[EventDef.Look.UNMARKED_VAN]
	var body_by_view: Dictionary = EventPictures.UNMARKED_VAN_BY_VIEW
	for sector in 8:
		var heading := _heading_for_sector(sector)
		var where := WhereSheIs.nowhere()
		var instance := EventInstance.new()
		instance.setup(def, Vector2.ZERO, PackedVector2Array([Vector2.ZERO, heading * 2000.0]), heading,
				EventSurroundings.new().reading(Shipped.rows()).hearing(where) \
				.drawing_through(DrawnEvent.recording(instance, RecordingEventDrawer.new())))
		instance.arrive_from_its_warning()
		instance.restore(EventSave.new(EventSpawner.age_when_warned(def), 0.0))
		t.add_child(instance)
		instance.set_process(false)
		instance.set_physics_process(false)
		_hold(instance, where, heading * 3000.0, 0.5)
		await DrawnEvent.frames(t)
		var stood: Array[String] = []
		for entry in DrawnEvent.shown(instance):
			if entry["canvas"] == instance and entry["kind"] == &"stand":
				stood.append(str(entry["picture"]))
		var view: String = EXPECTED_VIEW[sector]
		var wheels := str(wheels_by_view[view])
		var body := str(body_by_view[view])
		var expected: Array[String] = [body, wheels]
		if wheels in EventPictures.WHEELS_BEHIND_THE_BODY:
			expected = [wheels, body]
		t.check(stood == expected,
				"heading %d degrees: the van stands its %s body and wheels in the order the tables give (stood %s)"
				% [sector * 45, view, stood])
		var scenery := DrawnEvent.drawer_of(instance).canvases()
		instance.free()
		for canvas in scenery:
			if is_instance_valid(canvas) and canvas != instance and not canvas.is_inside_tree():
				canvas.free()

## **A moving vehicle's body rides about a pixel over its wheels, on a phase of ground covered,
## and a stopped one sits still.** A police patrol's look, round an event that covers ground
## each tick (striding, as a real patrol set up on open ground answers on every tick it drove),
## bobs within `WheelBob.HEIGHT` and reaches it, the lift is `WheelBob.lift()` of exactly the
## ground covered, and the redraw key moves with it; round the same event the tick it covers no
## ground (not striding, as a real one answers a tick it stood), the body is back down on its
## wheels.
func _test_a_moving_vehicle_bobs_on_its_wheels_and_a_stopped_one_sits_still(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("police_patrol")
	var instance := FakeEvent.new()
	instance.travels = true
	instance.approaching_at = def.approach_speed()
	instance.route = PackedVector2Array([Vector2.ZERO, Vector2(2000.0, 0.0)])
	var look := instance.look_for(def)
	var lowest := 0.0
	var keys := {}
	for i in 240:
		instance.tick(STEP, instance.approach_speed() * STEP)
		instance.striding = true
		var bob := look.current_bob()
		t.check(bob <= 0.0 and bob >= -WheelBob.HEIGHT - 0.001,
				"tick %d's bob %.3f stays between the wheels and one height above them" % [i, bob])
		t.check(is_equal_approx(bob, WheelBob.lift(instance.path_travelled())),
				"tick %d's lift is the bob of the ground covered" % i)
		if look.redraw_if_the_picture_changed():
			keys[i] = true
		lowest = minf(lowest, bob)
	t.check(lowest < -0.9 * WheelBob.HEIGHT, "and its body reached the top of a rise (%.3f)" % lowest)
	t.check(lowest > -WheelBob.HEIGHT - 0.001,
			"a rise of about a pixel, not the walkers' own stride bob (%.3f)" % lowest)
	t.check(keys.size() > 2, "the redraw key moved with the body (%d heights)" % keys.size())
	# The tick it covers no ground.
	instance.tick(STEP, 0.0)
	instance.striding = false
	t.check(look.current_bob() == 0.0, "a vehicle that covered no ground sits on its wheels")
	instance.free()

## **Only the vehicles changed.** A dog walker has no wheels, and its bob is still the stride's own
## lift — taller than a vehicle's, since it is a step rather than a sway.
func _test_a_walking_event_keeps_its_stride_bob(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("dog_walker")
	var instance := FakeEvent.new()
	instance.travels = true
	instance.approaching_at = def.approach_speed()
	instance.route = PackedVector2Array([Vector2.ZERO, Vector2(600.0, 0.0)])
	var look := instance.look_for(def)
	var lowest := 0.0
	for i in 120:
		instance.tick(STEP, instance.approach_speed() * STEP)
		lowest = minf(lowest, look.current_bob())
	t.check(not EventPictures.WHEELS_BY_LOOK.has(def.picture()), "a dog walker has no wheels")
	t.check(lowest < -WheelBob.HEIGHT,
			"its stride lifts it further than a vehicle's body rises (%.3f)" % lowest)
	instance.free()

## **The badge is the thing's own picture, wheels included**: the silhouette of a vehicle that rolls
## is its side body, then the side view's wheels the badge draws over it on the same canvas; every
## other look is one picture, as its badge was.
func _test_a_vehicle_badge_draws_its_wheels(t: TestRunner) -> void:
	for look: EventDef.Look in EventPictures.WHEELS_BY_LOOK.keys():
		var names := EventPictures.silhouette_of(look)
		var wheels := StringName(str((EventPictures.WHEELS_BY_LOOK[look] as Dictionary)["side"]))
		t.check(names.size() == 2 and names[0] == StringName(EventPictures.icon_for(look))
				and names[1] == wheels, "look %d's badge draws its side view's wheels (%s)" % [look, names])
		t.check(AtlasTable.baked().native_size(wheels) == AtlasTable.baked().native_size(names[0]),
				"and they fit the badge's own rectangle for %s" % names[0])
	t.check(EventPictures.silhouette_of(EventDef.Look.DELIVERY_VAN).size() == 1,
			"a parked van's badge is its one picture")
	t.check(EventPictures.silhouette_of(EventDef.Look.DOG_WALKER).size() == 1,
			"and so is everything that does not roll")

## **A live event is shown small as its row's silhouette**, the badge's body and, for a vehicle that
## rolls, its wheels (`EventInstance.silhouette()`); an instance with no row is shown as nothing.
func _test_a_live_event_is_shown_small_as_its_rows_silhouette(t: TestRunner) -> void:
	for id: String in ["cat_dash", "reversing_lorry"]:
		var def := Shipped.rows().by_id(id)
		var instance := EventInstance.new()
		instance.setup(def, Vector2.ZERO)
		t.check(not instance.silhouette().is_empty()
				and instance.silhouette() == EventPictures.silhouette_of(def.picture()),
				"'%s' is shown small as its row's silhouette (%s)" % [id, instance.silhouette()])
		instance.free()
	var bare := EventInstance.new()
	t.check(bare.silhouette().is_empty(), "an instance with no row is shown as nothing")
	bare.free()

## **A thought about the dog walker shows the dog and no walker**: the dog makes the noise, and the walker
## who holds its lead makes none (inbox #2066 in velvet-kestrel), so the cloud holds `events/dog`, the side view the street
## draws at the end of his lead, one layer. His badge still draws the walker.
func _test_a_thought_about_the_dog_walker_shows_the_dog_alone(t: TestRunner) -> void:
	var dog: Array[StringName] = [&"events/dog"]
	var names := EventPictures.thought_picture_of(EventDef.Look.DOG_WALKER).names()
	t.check(names == dog, "a thought about the dog walker shows the dog alone (%s)" % [names])
	t.check(EventPictures.DOG == EventPictures.DOG_BY_VIEW["side"],
			"and the dog is the side view the street draws at the end of his lead")
	t.check(not names.has(StringName(EventPictures.PERSON)), "no walker is in it")
	t.check(EventPictures.silhouette_of(EventDef.Look.DOG_WALKER).has(StringName(EventPictures.PERSON)),
			"while the screen-edge badge still draws the walker")

## **A thought about the schoolchildren shows a pack**: more than one child, side by side on one ground line, the
## two children's pictures alternating as they alternate down the pack, so the cloud says a pack of children
## that comes at her and not one child, who is a passer-by (inbox #2066 in velvet-kestrel).
func _test_a_thought_about_the_schoolchildren_shows_children_side_by_side(t: TestRunner) -> void:
	var picture := EventPictures.thought_picture_of(EventDef.Look.SCHOOLCHILDREN)
	var names := picture.names()
	var a := StringName(EventPictures.SCHOOLCHILD_A)
	var b := StringName(str(EventPictures.SCHOOLCHILD_B_BY_VIEW["side"]))
	t.check(names.size() == EventPictures.SCHOOLCHILDREN_IN_A_THOUGHT and names.size() > 1,
			"a thought about the schoolchildren shows a pack (%s)" % [names])
	for i in names.size():
		t.check(names[i] == (a if i % 2 == 0 else b), "child %d is the pack's %s child, as the pack alternates them"
				% [i, "first" if i % 2 == 0 else "second"])
		if i == 0:
			continue
		t.check(picture.rect(i - 1).end.x <= picture.rect(i).position.x
				and is_equal_approx(picture.rect(i - 1).end.y, picture.rect(i).end.y),
				"child %d stands beside the one before, not over it, on the same ground line" % i)

## **A thought about the cafe tables shows a table with its sitter**, seated as the street seats the sitter of a
## frontage's first table: the side view, its feet `CAFE_SEAT_ALONG` of the table's length toward the chair and
## `CAFE_SEAT_LIFT` up the screen from the table's, laid first so the table stands over the sitter. The
## conversation is the noise and the table the obstacle; a bare table under the sound lines teaches that
## furniture makes a noise (inbox #2066 in velvet-kestrel).
func _test_a_thought_about_the_cafe_shows_a_table_with_its_sitter_seated_as_the_street_seats_one(t: TestRunner) -> void:
	var picture := EventPictures.thought_picture_of(EventDef.Look.CAFE)
	var sitter := StringName(str(EventPictures.CAFE_SITTER_BY_VIEW["side"]))
	var table := StringName(EventPictures.CAFE_TABLE)
	var parts: Array[StringName] = [sitter, table]
	t.check(picture.names() == parts, "a thought about the cafe shows its sitter and then its table (%s)" % [picture.names()])
	if picture.names().size() != 2:
		return
	var seat := picture.rect(0)
	var at_the_table := picture.rect(1)
	t.check(seat.size == EventPictures.native_size(String(sitter))
			and at_the_table.size == EventPictures.native_size(String(table)), "each at its own size")
	var from_the_table := Vector2(seat.get_center().x, seat.end.y) - Vector2(at_the_table.get_center().x, at_the_table.end.y)
	t.check(from_the_table.is_equal_approx(Vector2(-at_the_table.size.x * EventPictures.CAFE_SEAT_ALONG,
			-EventPictures.CAFE_SEAT_LIFT)), "the sitter's feet stand where the street seats a sitter from its table's (%s)"
			% [from_the_table])
	t.check(seat.intersects(at_the_table), "so the sitter sits behind the table, not beside it")

## **Every other look is thought of as its badge shows it**: the dog walker, the schoolchildren and the cafe
## tables are the looks whose lesson is laid otherwise, and a row that ships no other override leaves a thought
## about it the picture the street shows small, wheels included, over one canvas.
func _test_every_other_look_is_thought_of_as_its_badge_shows_it(t: TestRunner) -> void:
	var laid_otherwise: Array[EventDef.Look] = [EventDef.Look.NONE, EventDef.Look.DOG_WALKER,
			EventDef.Look.SCHOOLCHILDREN, EventDef.Look.CAFE]
	var looks := {}
	for def in CatalogueRows.every():
		if not laid_otherwise.has(def.picture()):
			looks[def.picture()] = def.id()
	t.check(looks.size() > 20, "there are looks to ask (%d)" % looks.size())
	for look: EventDef.Look in looks.keys():
		var picture := EventPictures.thought_picture_of(look)
		var one_canvas := true
		for i in picture.names().size():
			one_canvas = one_canvas and picture.rect(i) == Rect2(Vector2.ZERO, picture.size())
		t.check(picture.names() == EventPictures.silhouette_of(look) and one_canvas,
				"'%s' is thought of as its badge shows it" % looks[look])

## **A live event is thought of as its row's thought picture** (`EventInstance.thought_picture()`): the dog
## walker's is its dog, a reversing lorry's keeps its wheels, and an instance with no row has none and no thought.
func _test_a_live_event_is_thought_of_as_its_rows_thought_picture(t: TestRunner) -> void:
	var walker := EventInstance.new()
	walker.setup(Shipped.rows().by_id("dog_walker"), Vector2.ZERO)
	var dog: Array[StringName] = [&"events/dog"]
	t.check(walker.thought_picture().names() == dog, "a live dog walker is thought of as the dog")
	t.check(walker.thought_picture().names() != walker.silhouette(), "which is not the picture of his badge")
	walker.free()
	var lorry := EventInstance.new()
	lorry.setup(Shipped.rows().by_id("reversing_lorry"), Vector2.ZERO)
	t.check(lorry.thought_picture().names().size() == 2 and lorry.thought_picture().names() == lorry.silhouette(),
			"a live reversing lorry is thought of with its wheels, as its badge shows it")
	lorry.free()
	var bare := EventInstance.new()
	t.check(bare.thought_picture().is_empty(), "an instance with no row has no thought picture")
	t.check(not bare.has_a_thought(), "and no thought")
	bare.free()

## **A spread's end cap is drawn at exactly the width it obstructs, not past it.**
## `SpreadLook._draw_spread`'s own docstring is the contract; the repeated segments already meet
## it, and the cap is the half that used to break it — centred at `±half`, `barrier_end.svg` (6px
## wide) hung 3px past each end of a `construction` barrier's 64px obstruction. A `construction`
## barrier is drawn broadside and end-on with a recording drawer handed in, and the end posts it
## stands are read off what it was told to draw: where each post's feet are, against the real
## asset size and the real `obstructs_within()`, and in which order each slice draws its post and
## its segment.
func _test_a_spread_cap_matches_what_it_obstructs(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("construction")
	var half := maxf(11.0, def.obstructs_within())
	var cap_size := EventPictures.native_size(EventPictures.BARRIER_END)
	t.check(cap_size.y > cap_size.x * 2.0,
			"the post is an upright picture (%s), so its height and width are different questions"
			% cap_size)
	for vertical: bool in [false, true]:
		var axis := "end-on" if vertical else "broadside"
		var along := Vector2.DOWN if vertical else Vector2.RIGHT
		var instance: EventInstance = await DrawnEvent.stand(t, def, vertical)
		var drawer: RecordingEventDrawer = DrawnEvent.drawer_of(instance)
		var segment := EventPictures.roadwork_segment_texture(vertical)
		# Each slice's draws in its own order, the slices far end first.
		var slices: Array = []
		for canvas in drawer.canvases():
			slices.append(drawer.shown_on(canvas))
		slices.sort_custom(func(a: Array, b: Array) -> bool:
			return _along_of(a, segment, instance, along) < _along_of(b, segment, instance, along))
		var posts: Array[float] = []
		for drawn: Array in slices:
			for entry: Dictionary in drawn:
				if entry.picture == EventPictures.BARRIER_END:
					posts.append(RecordingEventDrawer.foot_about(entry, instance).dot(along))
		posts.sort()
		t.check(posts.size() == 2 and is_equal_approx(posts[0] - cap_size.x * 0.5, -half)
				and is_equal_approx(posts[1] + cap_size.x * 0.5, half),
				"%s, each post's outer edge (%s, %.1f wide) lands on the %.1fpx obstruction, not past it"
				% [axis, posts, cap_size.x, half])
		t.check(posts.size() == 2 and not is_equal_approx(posts[1], half),
				"%s, and it is not simply centred at ±half (%s)" % [axis, posts])
		var first: Array = slices[0]
		var last: Array = slices[slices.size() - 1]
		var before := _posts_drawn(first, segment, true, instance)
		var after := _posts_drawn(last, segment, false, instance)
		if vertical:
			# End-on, the extent along the run is the post's picture height; what it covers of the
			# run is still its width. The near post's feet stand within that width of the barrier's
			# near end — inside the last segment's own slice of ground, which ends at the end of the
			# body — rather than half a post's height in toward the middle.
			var last_segment := _entry_of(last, segment)
			var last_slice_starts := RecordingEventDrawer.rect_about(last_segment, instance) \
					.position.y if not last_segment.is_empty() else INF
			var near := posts[posts.size() - 1] if not posts.is_empty() else 0.0
			t.check(half - near <= cap_size.x and near > last_slice_starts,
					"end-on, the near post stands at the barrier's end (%.1f of %.1f), inside the last"
					% [near, half] + " segment's slice (from %.1f)" % last_slice_starts)
			# A post sorts with its end slice, so draw order within the slice is its only depth.
			# The side drawn behind the board has to be the far end, up the screen, and the near
			# end is the only one drawn over it.
			t.check(before.size() == 1 and before[0].dot(along) < 0.0 and after.size() == 1
					and after[0].dot(along) > 0.0,
					"end-on, the far post is drawn behind the board (%s) and only the near one over it (%s)"
					% [before, after])
		else:
			t.check(before.is_empty() and after.size() == 2,
					"broadside, both posts are drawn over the board (before %s, after %s)"
					% [before, after])
		instance.free()

## Where along the run the slice that drew `drawn` stands: its segment's feet.
static func _along_of(drawn: Array, segment: String, instance: EventInstance,
		along: Vector2) -> float:
	var entry := _entry_of(drawn, segment)
	return RecordingEventDrawer.foot_about(entry, instance).dot(along) if not entry.is_empty() \
			else INF

## The first of `drawn` showing `picture`, or an empty dictionary.
static func _entry_of(drawn: Array, picture: String) -> Dictionary:
	for entry: Dictionary in drawn:
		if entry.picture == picture:
			return entry
	return {}

## The feet, about the event's origin, of the end posts a slice drew before its segment (`behind`)
## or after it.
static func _posts_drawn(drawn: Array, segment: String, behind: bool,
		instance: EventInstance) -> Array[Vector2]:
	var feet: Array[Vector2] = []
	var segment_seen := false
	for entry: Dictionary in drawn:
		if entry.picture == segment:
			segment_seen = true
		elif entry.picture == EventPictures.BARRIER_END and segment_seen != behind:
			feet.append(RecordingEventDrawer.foot_about(entry, instance))
	return feet

## **A whole-scene hard seal spans its obstruction at the ground point.** A `fallen_tree` drawn
## on either axis with a recording drawer handed in: every slice cuts its band out of the one
## whole picture (`EventPictures.wide_scene_texture()`), and that picture spans the row's own
## obstruction along its run.
func _test_a_whole_scene_spans_its_obstruction(t: TestRunner) -> void:
	var tree := Shipped.rows().by_id("fallen_tree")
	var half := maxf(11.0, tree.obstructs_within())
	for is_vertical: bool in [false, true]:
		var texture := EventPictures.wide_scene_texture(EventDef.Look.FALLEN_TREE, is_vertical)
		var instance: EventInstance = await DrawnEvent.stand(t, tree, is_vertical)
		var drawer: RecordingEventDrawer = DrawnEvent.drawer_of(instance)
		var wholes: Array[Rect2] = []
		for entry in drawer.shown():
			if entry.kind == &"band" and entry.picture == texture:
				wholes.append(RecordingEventDrawer.rect_about(entry, instance))
		var spans := wholes.size() > 1
		for drawn in wholes:
			var from := drawn.position.y if is_vertical else drawn.position.x
			var to := drawn.end.y if is_vertical else drawn.end.x
			spans = spans and is_equal_approx(from, -half) and is_equal_approx(to, half)
		t.check(spans, "'%s' %s body spans the obstruction from -%.0f to %.0f in each of its %d slices"
				% [texture.get_file(), "vertical" if is_vertical else "horizontal", half, half,
					wholes.size()])
		instance.free()

# ------------------------------------------------------------------- the held passer-by ---

## **A man who holds a passer-by is drawn gripping them, with them beside him**, for each of the two
## men a van lets out (the policeman through day 8, the guardsman from day 9), in each of two coats: a
## real man who has taken a walker (`tests/holding_man.gd`), drawn over a real frame through a recording
## drawer. Read off the drawer: one gripping picture of his own in place of his lunge, one held
## passer-by's coat layer in the coat they wore and its trim above it untinted, all in the view and the
## stride frame he is in, the passer-by on the frame he took hold standing where the walker stood, and the
## figure nearer the viewer (the one whose feet stand lower on the screen) drawn over the other.
func _test_the_man_who_holds_a_passer_by_is_drawn_gripping_them(t: TestRunner) -> void:
	var men := {
		"policeman": [Tuning.REGION_WALL_FIRST_DAY - 1, _policeman_in(ModelledFigure.Pose.HOLDING),
				{}, _policeman_in(ModelledFigure.Pose.LUNGING)],
		"guardsman": [Tuning.REGION_WALL_FIRST_DAY, EventPictures.GUARD_GRIPPING_BY_VIEW,
				EventPictures.GUARD_GRIPPING_BY_VIEW_B, EventPictures.GUARD_LUNGING_BY_VIEW],
	}
	var coats: Array[Color] = [Color("6b7a8c"), Color("94806a")]
	for who: String in men:
		var entry: Array = men[who]
		var gripping: Dictionary = entry[1]
		var gripping_b: Dictionary = entry[2]
		var lunging: Dictionary = entry[3]
		for coat in coats:
			var drawer := RecordingEventDrawer.new()
			var man := HoldingMan.holding(HoldingMan.row_on(int(entry[0])), coat, drawer)
			var name := "the %s holding a walker in %s" % [who, coat.to_html(false)]
			t.check(man.is_holding_someone() and man.held_coat() == coat,
					"%s holds them, in the coat they wore" % name)
			t.add_child(man)
			man.queue_redraw()
			await t.get_tree().process_frame
			var stood: Array[Dictionary] = []
			for drawn in drawer.shown():
				if drawn["kind"] == &"stand":
					stood.append(drawn)
			var hands: Array[int] = []
			var bodies: Array[int] = []
			var trims: Array[int] = []
			var lunged := false
			for i in stood.size():
				var picture: String = stood[i]["picture"]
				if picture in gripping.values() or picture in gripping_b.values():
					hands.append(i)
				elif picture in EventPictures.HELD_PASSER_BY_BODY_BY_VIEW.values() \
						or picture in EventPictures.HELD_PASSER_BY_BODY_BY_VIEW_B.values():
					bodies.append(i)
				elif picture in EventPictures.HELD_PASSER_BY_TRIM_BY_VIEW.values() \
						or picture in EventPictures.HELD_PASSER_BY_TRIM_BY_VIEW_B.values():
					trims.append(i)
				lunged = lunged or picture in lunging.values()
			t.check(hands.size() == 1 and bodies.size() == 1 and trims.size() == 1 and not lunged,
					"%s is drawn as his gripping picture, the passer-by's coat layer and its trim, and not lunging" % name)
			if hands.size() != 1 or bodies.size() != 1 or trims.size() != 1:
				man.free()
				continue
			var hand: Dictionary = stood[hands[0]]
			var body: Dictionary = stood[bodies[0]]
			var trim: Dictionary = stood[trims[0]]
			var by_picture: Array[Dictionary] = [gripping, gripping_b]
			var view := _view_named(hand["picture"], by_picture)
			var stepping: bool = hand["picture"] in gripping_b.values()
			var mirrored: bool = hand["mirrored"]
			var his_foot := Vector2.ZERO
			if who == "policeman":
				# One picture for each of the eight ways, none of them mirrored.
				var facing := EightDirection.nearest(man.facing_now())
				t.check(_policeman_in(ModelledFigure.Pose.HOLDING, facing).has(hand["picture"])
						and not mirrored, "%s: he is in his own picture for the way he walks" % name)
				view = EXPECTED_VIEW[facing]
				mirrored = EXPECTED_MIRRORED[facing]
				stepping = ModelledFigure.policeman().is_passing(ModelledFigure.Pose.HOLDING,
						man.path_travelled())
				his_foot = ModelledFigure.policeman().foot()
			var body_table: Dictionary = EventPictures.HELD_PASSER_BY_BODY_BY_VIEW_B if stepping \
					else EventPictures.HELD_PASSER_BY_BODY_BY_VIEW
			var trim_table: Dictionary = EventPictures.HELD_PASSER_BY_TRIM_BY_VIEW_B if stepping \
					else EventPictures.HELD_PASSER_BY_TRIM_BY_VIEW
			t.check(body["picture"] == body_table[view] and trim["picture"] == trim_table[view],
					"%s: the passer-by is in his view (%s) and in his stride frame" % [name, view])
			t.check(body["colour"] == coat and trim["colour"] == Color.WHITE,
					"%s: their coat layer is tinted by the coat they wore, and the trim is not" % name)
			t.check(body["mirrored"] == mirrored and trim["mirrored"] == mirrored,
					"%s: they are mirrored for the ways their view is mirrored for" % name)
			var row := HoldingMan.row_on(int(entry[0]))
			var walker_from_him := (HoldingMan.walker_at(row) - man.global_position).round()
			t.check(body["foot"] == walker_from_him and trim["foot"] == body["foot"]
					and hand["foot"] == his_foot,
					"%s: on the frame he takes hold they stand where the walker stood (%s)" % [name, walker_from_him])
			var over: bool = bodies[0] > hands[0]
			t.check(trims[0] == bodies[0] + 1 and over == ((body["foot"] as Vector2).y > 0.0),
					"%s: the one nearer the viewer is drawn over the other (%s, passer-by %s him)"
							% [name, view, "over" if over else "under"])
			man.free()

## The families a man of `row` who comes after her is drawn from while he charges.
static func _charging(row: EventDef) -> Array[Dictionary]:
	if EventPictures.modelled(row.picture()) != null:
		return [_policeman_in(ModelledFigure.Pose.RUNNING), _policeman_in(ModelledFigure.Pose.LUNGING)]
	return [EventPictures.GUARD_LUNGING_BY_VIEW]

## The modelled policeman's pictures in `pose`, facing `sector` alone when one is named.
static func _policeman_in(pose: ModelledFigure.Pose, sector := -1) -> Dictionary:
	return ModelledPictures.of(ModelledFigure.policeman(), pose, sector)

## The view a picture is in, read off whichever of `tables` (each view to picture) holds it.
static func _view_named(picture: String, tables: Array[Dictionary]) -> String:
	for table in tables:
		for view: String in table:
			if table[view] == picture:
				return view
	return ""

## **The held passer-by in every view the man is drawn in**, round a fake event that holds one in a
## coat (`FakeEvent.holding`), through a recording drawer, in a real draw pass: for each view, the sectors
## that draw it east-authored and the west ones that mirror it, in each frame of the stride, once the man has
## walked far enough for them to have come to their place (`HeldPasserByLook.follow()`). The coat layer and
## the trim are the view's two pictures of that frame, drawn where `follow()` says, mirrored with the man; a
## mirrored view turns the x of the place and keeps its y; and the figure nearer the viewer, the one whose
## feet stand lower on the screen, is drawn over the other.
func _test_the_held_passer_by_stands_beside_the_man_in_every_view(t: TestRunner) -> void:
	var coat := Color("94806a")
	var fake := FakeEvent.new()
	fake.holding = true
	fake.held_in = coat
	var drawer := RecordingEventDrawer.new()
	var held := HeldPasserByLook.new(fake, drawer)
	held.follow("side", false)
	var cases: Array[Array] = []
	for view: String in ["front", "back", "side", "front_diagonal", "back_diagonal"]:
		for mirrored: bool in [false, true] if view in ["side", "front_diagonal", "back_diagonal"] else [false]:
			for stepping: bool in [false, true]:
				cases.append([view, mirrored, stepping])
	var feet: Array[Vector2] = []
	for one in cases:
		fake.position += Vector2(200.0, 0.0)
		feet.append(held.follow(one[0], one[1]))
	var canvas := Node2D.new()
	canvas.name = "HeldCanvas"
	canvas.draw.connect(func() -> void:
		for i in cases.size():
			held.draw(canvas, feet[i], cases[i][0], cases[i][1], cases[i][2]))
	t.add_child(canvas)
	await t.get_tree().process_frame
	var stood := drawer.shown_on(canvas)
	t.check(stood.size() == cases.size() * 2,
			"every case draws the coat layer and the trim, and nothing else (%d)" % stood.size())
	for i in mini(cases.size(), int(stood.size() * 0.5)):
		var view: String = cases[i][0]
		var mirrored: bool = cases[i][1]
		var stepping: bool = cases[i][2]
		var body := stood[i * 2]
		var trim := stood[i * 2 + 1]
		var name := "%s%s, %s" % [view, " mirrored" if mirrored else "", "stepping" if stepping else "at rest"]
		var body_table: Dictionary = EventPictures.HELD_PASSER_BY_BODY_BY_VIEW_B if stepping \
				else EventPictures.HELD_PASSER_BY_BODY_BY_VIEW
		var trim_table: Dictionary = EventPictures.HELD_PASSER_BY_TRIM_BY_VIEW_B if stepping \
				else EventPictures.HELD_PASSER_BY_TRIM_BY_VIEW
		t.check(body["picture"] == body_table[view] and trim["picture"] == trim_table[view],
				"%s: the frame's coat layer, then its trim" % name)
		t.check(body["colour"] == coat and trim["colour"] == Color.WHITE
				and body["mirrored"] == mirrored and trim["mirrored"] == mirrored,
				"%s: the coat layer in the coat, the trim as it is, both mirrored with the man" % name)
		t.check(body["foot"] == feet[i] and trim["foot"] == feet[i],
				"%s: both layers stand where the look walked them to (%s)" % [name, feet[i]])
		var place := EventPictures.held_feet(view, false)
		var turned := EventPictures.held_feet(view, true)
		t.check(turned == Vector2(-place.x, place.y) and feet[i] == EventPictures.held_feet(view, mirrored).round(),
				"%s: the place is the view's, its x turned for a mirrored view, and whole pixels (%s)" % [name, feet[i]])
		t.check(held.is_under_the_man(feet[i]) == (feet[i].y <= 0.0),
				"%s: the passer-by is drawn %s him, as their feet stand %s his" % [name,
				"under" if feet[i].y <= 0.0 else "over", "no lower than" if feet[i].y <= 0.0 else "lower than"])
	canvas.free()
	fake.free()

## **The order follows where the passer-by is drawn, not where they are walking to**: after a turn from a
## back view to the side view they still stand lower on the screen than him for the ground the ease takes,
## and are drawn over him all that way; level with him, or above, they are drawn under him.
func _test_the_order_follows_the_drawn_offset_through_a_turn(t: TestRunner) -> void:
	var fake := FakeEvent.new()
	fake.holding = true
	var held := HeldPasserByLook.new(fake, RecordingEventDrawer.new())
	held.follow("back", false)
	fake.position += Vector2(300.0, 0.0)
	var behind := held.follow("back", false)
	t.check(behind.y > 0.0 and not held.is_under_the_man(behind), "in a back view they stand lower and are drawn over him")
	fake.position += Vector2(10.0, 0.0)
	var mid := held.follow("side", false)
	t.check(mid.y > 0.0 and mid.y < behind.y and not held.is_under_the_man(mid),
			"mid-ease after the turn to the side view they still stand lower, so still over him (%s)" % mid)
	fake.position += Vector2(300.0, 0.0)
	var arrived := held.follow("side", false)
	t.check(arrived.y == 0.0 and held.is_under_the_man(arrived), "and level with him they are under him")
	t.check(held.is_under_the_man(arrived) == held.is_under_the_man(held.follow("side", false)),
			"the order holds from frame to frame at rest, so it does not flicker")
	fake.free()

## **The held passer-by is walked to its place and never moved faster than the man**: on the frame they
## are taken they stand where the walker stood (`where_the_held_stood()`), whichever way and however far
## off, and while the man walks back along his trail, turning through each view in turn, no frame moves
## them on the ground more than the man moves plus a pixel and a half (whole-pixel rounding of both axes),
## a man who stands still leaves them where they are, and where he has walked far enough they stand in the
## place of the view he is in. Asked of a look round a fake that holds one: no tree, no row and no frames.
func _test_the_held_passer_by_is_walked_to_its_place_and_never_jumps(t: TestRunner) -> void:
	var walker_stood: Array[Vector2] = [Vector2(22.0, 0.0), Vector2(-22.0, 0.0), Vector2(0.0, 22.0),
			Vector2(0.0, -22.0), Vector2(15.0, 15.0), Vector2(-15.0, 15.0), Vector2.ZERO]
	var turns: Array[Array] = [["side", false], ["front_diagonal", true], ["front", false],
			["front_diagonal", false], ["side", false], ["back_diagonal", false], ["back", false],
			["back_diagonal", true], ["side", true]]
	for stood in walker_stood:
		var fake := FakeEvent.new()
		fake.holding = true
		fake.held_stood = stood
		var held := HeldPasserByLook.new(fake, RecordingEventDrawer.new())
		var first := held.follow("side", false)
		t.check(first == stood.round(), "taken, they stand where the walker stood (%s: %s)" % [stood, first])
		var before_man := fake.position
		var before_them := before_man + first
		var steady := true
		for turn in turns:
			for step in 30:
				# A frame of the walk back: the man covers 1.5px, or none on every fifth.
				fake.position += Vector2(0.0 if step % 5 == 4 else 1.5, 0.0)
				var at := held.follow(turn[0], turn[1])
				var man_moved := fake.position - before_man
				var them_moved := fake.position + at - before_them
				steady = steady and them_moved.length() <= man_moved.length() + 1.5
				steady = steady and (man_moved != Vector2.ZERO or them_moved == Vector2.ZERO)
				before_man = fake.position
				before_them = fake.position + at
		t.check(steady, "no frame of the walk moves them more than the man does and a pixel and a half, nor while he stands (%s)" % stood)
		fake.position += Vector2(300.0, 0.0)
		var last: Array = turns[turns.size() - 1]
		t.check(held.follow(last[0], last[1]) == EventPictures.held_feet(last[0], last[1]).round(),
				"and walked far enough they stand in the place of the view he is in (%s)" % stood)
		fake.free()
	# Letting go forgets the walk, and taking hold of another starts it where that walker stood.
	var fake := FakeEvent.new()
	fake.holding = true
	fake.held_stood = Vector2(10.0, 0.0)
	var held := HeldPasserByLook.new(fake, RecordingEventDrawer.new())
	held.follow("side", false)
	fake.position += Vector2(300.0, 0.0)
	held.follow("side", false)
	fake.holding = false
	t.check(held.follow("side", false) == Vector2.ZERO, "holding nobody they stand nowhere")
	fake.holding = true
	t.check(held.follow("side", false) == Vector2(10.0, 0.0), "and the next one starts where that walker stood")
	fake.free()

## **The box a man who takes a passer-by draws holds the passer-by beside him in every view**
## (`EventFootprints.drawn_box_of()`, which the redraw gate's reach and `drawn_rect_now()` read), where
## the same man a torn poster sends, who holds nobody, draws his own pictures alone.
func _test_the_box_of_a_man_who_takes_a_passer_by_holds_the_passer_by(t: TestRunner) -> void:
	var row := HoldingMan.row_on(1)
	var reach := row.pursuit().take().contact()
	var takes := EventFootprints.drawn_box_of(row, false)
	var held := EventPictures.held_passer_by_box(reach)
	t.check(held.has_area() and takes.encloses(held),
			"the man who takes somebody draws the box the passer-by can stand in, %s in %s" % [held, takes])
	var size := EventPictures.native_size(EventPictures.HELD_PASSER_BY_BODY_BY_VIEW["front"])
	var places: Array[Vector2] = []
	for view: String in EventPictures.HELD_AT_BY_VIEW:
		for mirrored: bool in [false, true]:
			places.append(EventPictures.held_feet(view, mirrored))
	# Where the walker can have stood when he took hold, the whole reach round him.
	for corner: Vector2 in [Vector2(reach, 0.0), Vector2(-reach, 0.0), Vector2(0.0, reach), Vector2(0.0, -reach)]:
		places.append(corner)
	for feet in places:
		t.check(takes.encloses(Rect2(feet.x - size.x * 0.5, feet.y - size.y, size.x, size.y)),
				"the passer-by's whole picture standing at %s is inside it" % feet)
	var alone := EventFootprints.drawn_box_of(Shipped.rows().by_id("policeman_giving_chase"), false)
	t.check(not alone.encloses(held), "and the man who holds nobody draws less than that")
