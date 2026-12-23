extends RefCounted
## The eight-sector heading selector (`EightDirection`) as the crowd car's own caller.
##
## `tests/test_walker_views.gd` already pins the selector's own boundary/hold behaviour and the
## walker's wiring; this suite pins the equivalent wiring for a car: which view and mirror each
## sector draws, that body and trim can never disagree, that a stopped car keeps its last view,
## that a fresh placement needs no reset call, and — the part a walker has no equivalent of — that
## the drawn picture's own ground contact agrees with the strike box at every sector, cardinal and
## diagonal alike, since a car's picture is bound to a rotating strike box a walker's point shape
## never has to agree with.

const EXPECTED_MIRRORED: Array[bool] = [false, false, false, true, true, true, false, false]

const ViewRig := preload("res://tests/view_rig.gd")
const RecordingGroundShadow := preload("res://tests/recording_ground_shadow.gd")
const LongShadowPoints := preload("res://tests/long_shadow_points.gd")
const RecordingAtlas := preload("res://tests/recording_atlas.gd")

var _rig: ViewRig

func run(t: TestRunner) -> void:
	_rig = ViewRig.new()
	_test_body_and_trim_can_never_disagree(t)
	_test_cardinal_headings_select_the_expected_view(t)
	_test_a_turn_sweeps_through_the_diagonal_views(t)
	_test_a_stopped_car_keeps_its_view(t)
	_test_a_fresh_heading_clears_the_previous_hold_in_one_step(t)
	_test_every_sector_picture_agrees_with_the_strike_box(t)
	_test_the_registration_is_continuous_across_a_sector_boundary(t)
	await _test_the_halo_redraws_the_same_body(t)
	await _test_the_rim_is_re_traced_under_a_steady_glow(t)
	_test_the_rim_and_the_picture_share_one_footprint(t)
	_test_the_redraw_gate_carries_the_live_anchor(t)
	_test_wheels_share_the_body_canvas(t)
	await _test_a_driving_car_draws_its_wheels_rolling(t)
	_test_a_moving_car_bobs_and_a_stopped_car_sits_still(t)
	_test_the_bob_is_driven_by_ground_covered(t)
	await _test_the_halo_rides_the_bob(t)
	_test_the_redraw_gate_follows_the_bob(t)
	_test_a_car_that_stops_at_the_top_of_its_bob_is_drawn_settled(t)
	_test_the_shadow_never_reaches_above_the_roof(t)
	_test_a_cars_shadow_is_its_own_node_on_the_shadow_layer(t)
	await _test_a_placed_cars_shadow_is_drawn_and_follows_its_turn(t)
	_test_the_shadow_falls_to_the_south_west_from_under_the_car(t)
	_test_about_one_car_in_ten_is_a_taxi(t)
	await _test_a_taxi_draws_its_own_pictures_through_every_view(t)
	_test_a_car_is_a_taxi_or_not_afresh_each_time_it_comes_in(t)
	_rig.release_atlas()

## A car the game placed on a lane running along `heading` (`CrowdAgent.setup()`), at the pace that
## placement rolled.
func _car(t: TestRunner, heading: Vector2 = Vector2.RIGHT) -> CrowdAgent:
	var agent := _rig.place(CrowdAgent.Kind.CAR, heading)
	t.check(agent != null, "a car is placed heading %s" % heading)
	return agent

## The sector `look` draws `agent` in now: the first term of the picture it hands the car's redraw
## gate (`AgentLook.picture()`), read at the car's own `velocity()` as `CrowdAgent` reads it, which is
## the sector `CarLook.draw_body()` draws.
static func _drawn_sector(look: CarLook, agent: CrowdAgent) -> int:
	return look.picture(agent.velocity()).x

## `AgentLook.draw_body()` looks the view up once and indexes both dictionaries with it, but this pins the
## invariant structurally too: nothing can add a body without its trim, or the two could draw two
## different cars' worth of paint and glass. And it pins the tint split: body and trim have to be
## two distinct baked regions, or tinting the body (`AgentLook.draw_body()`'s own `colour` argument) would
## tint the trim drawn over it as well.
func _test_body_and_trim_can_never_disagree(t: TestRunner) -> void:
	var body_views := CarLook.BODY_BY_VIEW.keys()
	var trim_views := CarLook.TRIM_BY_VIEW.keys()
	t.check(body_views.size() == trim_views.size(), "the car family has as many trim views as body views")
	for view: String in body_views:
		t.check(CarLook.TRIM_BY_VIEW.has(view),
				"every body view %s has a matching trim view" % view)
		var body_region := StringName(CarLook.BODY_BY_VIEW[view])
		var trim_region := StringName(CarLook.TRIM_BY_VIEW[view])
		t.check(AtlasTable.baked().has_region(body_region) and AtlasTable.baked().has_region(trim_region),
				"both regions for %s are actually baked" % view)
		t.check(body_region != trim_region,
				"body and trim for %s are two separate regions, so tinting one leaves the other" % view)
	for sector in range(8):
		t.check(body_views.has(CarLook.VIEW_BY_SECTOR[sector]),
				"sector %d names a view the tables actually carry" % sector)

## The four cardinal/side sectors a car reaches without ever being on an arc: a car placed on a lane
## running each way (`CrowdAgent.setup()`), with no turn committed.
func _test_cardinal_headings_select_the_expected_view(t: TestRunner) -> void:
	# [lane heading] per sector, cardinal ones only (0 E, 2 S, 4 W, 6 N) — the diagonals are never a
	# lane axis and are covered by the turn test below instead.
	var cardinal := {0: Vector2.RIGHT, 2: Vector2.DOWN, 4: Vector2.LEFT, 6: Vector2.UP}
	for sector: int in cardinal.keys():
		var agent := _car(t, cardinal[sector])
		if agent == null:
			continue
		var look := ViewRig.car_look(agent)
		# Started from the opposite sector every time, so the assertion below never passes because
		# the previous iteration's hold happened to already agree.
		look.view = (sector + 4) % 8
		var frame := _drawn_sector(look, agent)
		t.check(frame == sector, "heading %d degrees selects sector %d (got %d)"
				% [sector * 45, sector, frame])
		t.check(look.flipped() == EXPECTED_MIRRORED[sector],
				"sector %d mirror flag matches the west-mirror convention" % sector)
		agent.free()

## A quarter-turn arc into an arm of the crossing (`CarTurn.into_an_arm()`, the arc a car plans),
## built on the lanes alone rather than by planning through a `CityMap` a focused view-selection rig
## has no business building, and left where the heading a car on it points at is its entry heading turned
## `degrees` toward the arm, under a quarter turn. East-bound and turning south (`direction` 1, `turning` 1) is
## the south-east quarter.
##
## The arc is a circle on the ground, and ground running up the screen is seen at 0.643 of its length, so a car
## seen at 45 degrees has turned 57.3 of them.
func _arc_turned(degrees: float, direction := 1.0, turning := 1.0) -> CarTurn:
	var lane := CrowdLanes.road_lane(Lattices.across(), direction)
	var turn := CarTurn.into_an_arm(Lattices.game(), false, direction, 0, CrowdLanes.lane_centre(Lattices.across(), 0, lane), 0,
			Lattices.up().road_lanes()[0], turning, Vector2i.ZERO, TheCar.footprint())
	turn.travel_on(turn.length() * atan(tan(deg_to_rad(degrees)) / 0.643) / (PI * 0.5))
	return turn

## A turn whose tangent is exactly `sector`'s own 45-degree-multiple centre: part way round a quarter
## turn from an east-west lane, the heading is the diagonal between the lane's and the arm's.
func _turn_facing(sector: int) -> CarTurn:
	# SE=1: east-bound into the south arm; SW=3: west-bound into the south arm; NW=5: west-bound into
	# the north arm; NE=7: east-bound into the north arm.
	var direction := 1.0 if sector in [1, 7] else -1.0
	var turning := 1.0 if sector in [1, 3] else -1.0
	return _arc_turned(45.0, direction, turning)

## **Mid-turn the sector runs through the diagonal** — the property a walker has nothing
## equivalent to, since a walker's lane is always cardinal and only its cross-lane steering ever
## goes diagonal. A car's own `LaneMover.heading()` reads its committed turn's `heading_at()` once the run-up is spent
## (`LaneMover.take_the_turn()`), so
## a car partway round an arc is exactly this state.
func _test_a_turn_sweeps_through_the_diagonal_views(t: TestRunner) -> void:
	var agent := _car(t)
	if agent == null:
		return
	var look := ViewRig.car_look(agent)
	for sector: int in [1, 3, 5, 7]:
		agent.take_the_turn(_turn_facing(sector), 0.0)
		look.view = (sector + 4) % 8
		var heading := agent.heading()
		t.check(is_equal_approx(rad_to_deg(heading.angle()) + 360.0 if heading.angle() < 0.0 \
				else rad_to_deg(heading.angle()), float(sector) * 45.0),
				"the synthetic turn's own tangent lands on sector %d's centre angle" % sector)
		var frame := _drawn_sector(look, agent)
		t.check(frame == sector, "mid-turn heading selects diagonal sector %d (got %d)"
				% [sector, frame])
		t.check(CarLook.VIEW_BY_SECTOR[frame] in ["front_diagonal", "back_diagonal"],
				"sector %d draws one of the two diagonal views" % sector)
	agent.free()

## A car braked to a full stop (a light, a gate, a give-way) has a speed of zero, so `LaneMover.velocity()`
## is the zero vector and `EightDirection.update()`'s own idle threshold holds whatever was drawn
## before rather than reading a facing out of a heading that no longer means one. The car is stopped
## the way a crash stops one (`CrowdAgent.crashed_into()`), the public way to bring a car's speed to
## zero.
func _test_a_stopped_car_keeps_its_view(t: TestRunner) -> void:
	var agent := _car(t)
	if agent == null:
		return
	var look := ViewRig.car_look(agent)
	look.view = 6  # start from the opposite sector so the frame below cannot pass by luck
	var moving_frame := _drawn_sector(look, agent)
	t.check(moving_frame == 0, "driving east settles on the east view first")

	agent.crashed_into()
	t.check(agent.velocity() == Vector2.ZERO, "a stopped car's own velocity is exactly zero")
	var stopped_frame := _drawn_sector(look, agent)
	t.check(stopped_frame == moving_frame,
			"a stopped car keeps the view it was last drawn with (%d, still %d)"
			% [moving_frame, stopped_frame])
	agent.free()

## `setup()` and `_recycle()` both call `LaneMover._choose_lane()`, which drops any turn and leaves the car
## exactly on a lane axis with a rolled speed — a sector centre 45 degrees clear of its neighbours,
## twice the hold's own reach — so no reset call into `CarLook.view` is needed for the same reason
## `WalkerLook.picture()`'s own doc gives for the walker: the ordinary update on the very next
## frame already replaces whatever was drawn before. The car is placed again for real
## (`CrowdAgent.setup()`).
func _test_a_fresh_heading_clears_the_previous_hold_in_one_step(t: TestRunner) -> void:
	var agent := _car(t)
	if agent == null:
		return
	var look := ViewRig.car_look(agent)
	look.view = 0
	t.check(_drawn_sector(look, agent) == 0, "settled on east before the placement")

	# A fresh placement: a new axis and direction, no turn running. Placed again until it points north.
	var placed_north := false
	for seed_value in range(1, ViewRig.ROLLS):
		look.view = 0
		agent.setup(CrowdAgent.Kind.CAR, _rig.map, _rig.field, seed_value,
				0.5 * float(seed_value % 2))
		if agent.heading().is_equal_approx(Vector2.UP):
			placed_north = true
			break
	t.check(placed_north, "a car is placed again heading north")
	t.check(_drawn_sector(look, agent) == 6,
			"the new north heading already wins over the stale east view (got %d)" % _drawn_sector(look, agent))
	agent.free()

## The pin the M110 footprint test made for the old two-view end/side family, generalised to all
## five authored views through every one of `EightDirection`'s eight sectors: the strike box
## (the front half of its ground, `VehicleFootprint`, centred on the node and rotated onto
## the heading) and the drawn picture's own footprint agree at every sector, not only the two the
## old family drew. Sampled the way `Sprites.draw_standing` itself builds the rect, rather than by
## rasterising a frame.
##
## **One rule for all five views**, stated over the heading: the drawn content's bottom edge is the
## car's nearest ground contact and lands on the strike box's own southernmost point. The side view
## is in it on the same terms as the rest — an east-facing car's box reaches
## its own half width south of the node and its picture's wheels belong there, not on the node. Each is asked at the
## heading it is rendered at: every 45 degrees on the ground, which the camera shows flatter.
func _test_every_sector_picture_agrees_with_the_strike_box(t: TestRunner) -> void:
	for sector in range(8):
		var view: String = CarLook.VIEW_BY_SECTOR[sector]
		var heading := (Vector2.from_angle(deg_to_rad(sector * 45.0)) * Vector2(1.0, Tuning.PICTURES_UP_THE_SCREEN)).normalized()
		var anchor := CarLook.body_anchor(view, heading)
		var extent := Vector2(AtlasTable.baked().native_size(
				StringName(CarLook.BODY_BY_VIEW[view])))
		var drawn := Rect2(anchor - Vector2(extent.x * 0.5, extent.y), extent)
		# The node always falls inside the drawn footprint rather than sitting at its own edge —
		# `Sprites.draw_standing` builds a rect that runs from `anchor.y - extent.y` to `anchor.y`.
		t.check(drawn.position.y < 0.0 and drawn.end.y > 0.0,
				"sector %d's node falls inside its own drawn footprint (%.1f, %.1f)"
				% [sector, drawn.position.y, drawn.end.y])
		# The lowest row it draws, over the empty canvas that view leaves below it, is the foot of its nearest tire: as
		# far below the middle as the render has it for this heading, and inside the ground the car stands on.
		var margin: float = CarLook.CANVAS_BOTTOM_MARGIN[view]
		var foot := drawn.end.y - margin
		var rendered := LongShadowPoints.middle("car", GroundShadow.WAYS[sector])
		t.check(absf(foot - rendered) < 0.01,
				"sector %d's %s stands on the render's own ground line (%.2f, not %.2f)" % [sector, view, foot, rendered])
		t.check(foot <= TheCar.footprint().southern_reach(heading),
				"and sector %d's tire is on the ground the car covers (%.2f)" % [sector, foot])
		if view == "side":
			# The along-track axis is screen-horizontal for a side view, centred by
			# `Sprites.draw_standing`'s own width handling — pinned so a correction added to the
			# anchor's x, which none of the five views needs, is a red test rather than a slid car.
			t.check(is_equal_approx(anchor.x, 0.0),
					"sector %d's side view keeps its along-track centre on the node" % sector)

## **The registration does not jump at a sector boundary, because it is read off the live heading
## rather than off the view the heading was quantised to.** A car on an arc crosses a boundary every
## 45 degrees; with a per-view anchor the picture moved by the whole difference between two views'
## ground lines in the frame the texture swapped, which is the player's "while turning the car might
## get weirdly offset". Sampled either side of all eight boundaries, one hundredth of a degree apart:
## whatever the texture does, the ground line may not move further than the strike box's own south
## point moved over the same hundredth of a degree.
func _test_the_registration_is_continuous_across_a_sector_boundary(t: TestRunner) -> void:
	var step := 0.01
	for boundary in range(8):
		var angle := 22.5 + 45.0 * float(boundary)
		var ground := []
		for side: float in [-step, step]:
			var heading := Vector2.from_angle(deg_to_rad(angle + side))
			var sector := EightDirection.nearest(heading)
			var view: String = CarLook.VIEW_BY_SECTOR[sector]
			var anchor := CarLook.body_anchor(view, heading)
			ground.append(anchor.y - float(CarLook.CANVAS_BOTTOM_MARGIN[view]))
		var moved: float = absf(ground[1] - ground[0])
		t.check(moved < 0.5,
				("crossing the %.1f degree boundary moves the drawn ground line by %.3fpx, which is "
				+ "the boundary's own share of the box's rotation rather than a jump")
				% [angle, moved])

## **An atlas that notes what a halo traces.** It hands out the same regions as any library, and
## for each one asked for while `halo` is tracing a copy it notes the region and where that copy
## stands: `EntityHalo._on_draw()` tells `Sprites` each copy's ring offset
## (`Sprites.base_transform_of()` reads it back) before it re-runs the owner's body drawing, and puts
## it back to identity when its pass ends, so a region the car's own `_draw()` asks for is not noted.
## Each of the halo's draw passes is one entry of `passes`, closed by the halo's own `draw` signal,
## which a headless run emits like any other. Handed to a car the way the crowd hands its agents
## their library (`CrowdAgent.atlas`).
class TracingAtlas extends AtlasLibrary:
	var halo: EntityHalo
	## `[region, the copy's offset]` for every region asked for in the pass under way.
	var traced: Array = []
	## The finished passes, each a `traced` list.
	var passes: Array = []

	func watch(rim: EntityHalo) -> void:
		halo = rim
		halo.draw.connect(_on_halo_drawn)

	## Overrides AtlasLibrary.region.
	func region(name: StringName) -> AtlasTexture:
		if halo != null and is_instance_valid(halo):
			var base := Sprites.base_transform_of(halo)
			if base != Transform2D.IDENTITY:
				traced.append([name, base.origin])
		return super.region(name)

	func _on_halo_drawn() -> void:
		passes.append(traced)
		traced = []

## A car handed a `TracingAtlas`, in the tree with its rim lit, so its halo eases in and draws on
## real frames. Answers the atlas, whose `halo` is the car's own rim; the caller frees the car, then
## calls `_put_away()`.
func _lit_and_traced(t: TestRunner, agent: CrowdAgent) -> TracingAtlas:
	var atlas := TracingAtlas.new()
	atlas.acquire(Crowd.ATLAS_GROUP)
	agent.use_atlas(atlas)
	t.add_child(agent)
	agent.mood().rim().set_strength(EntityHalo.MAX_ALPHA, Palette.HALO_STRONG)
	atlas.watch(agent.mood().rim().entity_halo())
	return atlas

## The copies the halo traced in a whole draw pass begun after this call: the second pass from now,
## since the first may have begun before the call. Empty if no such pass came within a few seconds.
static func _next_whole_pass(t: TestRunner, atlas: TracingAtlas) -> Array:
	var from := atlas.passes.size()
	var started := Time.get_ticks_msec()
	var frames := 0
	while atlas.passes.size() < from + 2 and frames < 600 and Time.get_ticks_msec() - started < 10_000:
		await t.get_tree().process_frame
		frames += 1
	return atlas.passes[from + 1] if atlas.passes.size() >= from + 2 else []

## A car's shadow is a child of its own on the shadow layer, so the bob's lift and the halo's
## tracing of its body never reach it, and `--skip crowd` takes it away with the car's drawing.
func _test_a_cars_shadow_is_its_own_node_on_the_shadow_layer(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	var agent := CrowdAgent.new(CrowdAgent.Kind.CAR)
	agent.use_atlas(atlas)
	t.add_child(agent)
	var shadows: Array[GroundShadow] = []
	for child in agent.get_children():
		if child is GroundShadow:
			shadows.append(child)
	t.check(shadows.size() == 1, "a car has one shadow node (%d)" % shadows.size())
	var reference := Node2D.new()
	DrawLayer.draw_on(reference, DrawLayer.Layer.SHADOWS)
	t.check(shadows[0].z_index == reference.z_index and shadows[0].visible,
			"drawn on the shadow layer")
	reference.free()
	agent.skip_drawing(true)
	t.check(not shadows[0].visible, "and hidden when the crowd's drawing is skipped")
	agent.skip_drawing(false)
	t.check(shadows[0].visible, "and back when it is not")
	agent.free()

## **A placed car casts its shadow, and the shadow follows the car's continuous heading.** The car
## is placed the way the game places it (`CrowdAgent.setup()`, so it has a shape) and put in the
## tree, where its shadow node is drawn; driving straight on draws it no more, and each step of a
## turn, which moves the heading inside one view, draws it again.
func _test_a_placed_cars_shadow_is_drawn_and_follows_its_turn(t: TestRunner) -> void:
	var agent := _car(t)
	if agent == null:
		return
	t.add_child(agent)
	var drawn := _shadow_draws(agent)
	await t.get_tree().process_frame
	t.check(drawn[0] >= 1, "a placed car's shadow is drawn (%d)" % drawn[0])
	agent.end_the_frame(0.0)
	await t.get_tree().process_frame
	var straight := drawn[0]
	agent.end_the_frame(0.0)
	await t.get_tree().process_frame
	t.check(drawn[0] == straight, "driving straight on draws the shadow no more")
	var previous := drawn[0]
	for degrees: float in [10.0, 20.0, 30.0]:
		agent.take_the_turn(_turn_at(degrees), 0.0)
		agent.end_the_frame(0.0)
		await t.get_tree().process_frame
		t.check(drawn[0] > previous, "the shadow is drawn again at %.0f degrees into a turn" % degrees)
		previous = drawn[0]
	agent.free()

## Every sector casts a rendered shadow of its own, never a mirrored one: each lies west of the car's
## middle and south of it, and begins under the wheels: the point the render says the car stands on lies
## in the middle of the line its wheels stand on and is dark, the shadow reaches on south of that line,
## and no further east than the car itself.
func _test_the_shadow_falls_to_the_south_west_from_under_the_car(t: TestRunner) -> void:
	var shadow := RecordingGroundShadow.new(AtlasLibrary.new())
	var ways := {}
	for sector in range(8):
		var agent := _car(t, Vector2.from_angle(deg_to_rad(sector * 45.0)).round()) \
				if sector % 2 == 0 else _car(t)
		if agent == null:
			continue
		if sector % 2 == 1:
			agent.take_the_turn(_turn_facing(sector), 0.0)
		ViewRig.car_look(agent).cast_on(shadow)
		ways[shadow.picture()] = true
		var middle := shadow.picture_middle()
		t.check(middle.x < 0.0 and middle.y > 0.0, "sector %d's shadow falls west and south (%s)"
				% [sector, middle])
		# The side view's canvas ends on the line the car stands on, so its anchor is that line.
		var line := CarLook.body_anchor("side", agent.heading()).y
		var box := shadow.picture_box()
		t.check(Vector2(0.0, line) - box.position == LongShadowPoints.ground_point("car")
				and box.size == LongShadowPoints.canvas("car"),
				"sector %d's shadow is laid down by the point the render wrote, %s (%s)"
				% [sector, LongShadowPoints.ground_point("car"), Vector2(0.0, line) - box.position])
		var nearest := INF
		var furthest := Vector2(-INF, -INF)
		for at in shadow.dark_ground():
			nearest = minf(nearest, at.distance_to(Vector2(0.0, line)))
			furthest = furthest.max(at)
		var view: String = CarLook.VIEW_BY_SECTOR[sector]
		var half := AtlasTable.baked().native_size(
				AgentLook.region_of(CarLook.BODY_BY_VIEW[view])).x * 0.5
		t.check(nearest < 1.0 and furthest.y > line,
				"it begins under the wheels and falls on south of them (%.1f, %.1f over %.1f)"
				% [nearest, furthest.y, line])
		t.check(furthest.x < half, "and no further east than the car (%.1f of %.1f)" % [furthest.x, half])
		agent.free()
	t.check(ways.size() == 8, "every sector has a shadow of its own (%d)" % ways.size())
	shadow.free()

## A counter of the times `agent`'s shadow node has been drawn.
func _shadow_draws(agent: CrowdAgent) -> Array[int]:
	var drawn: Array[int] = [0]
	for child in agent.get_children():
		var shadow := child as GroundShadow
		if shadow != null:
			shadow.draw.connect(func() -> void: drawn[0] += 1)
	return drawn

static func _put_away(atlas: TracingAtlas) -> void:
	atlas.halo = null
	atlas.release(Crowd.ATLAS_GROUP)

## **The halo re-draws this car's own body, so a per-sector picture change is a per-sector halo
## change with nothing else to wire up.** `CrowdAgent._build_rim()` builds the rim with the look's
## `draw_body`, and the rim re-runs it once per ring offset (`EntityHalo._on_draw()`). Read in one of
## the halo's own draw passes: every region it asks for is the body, trim or wheels of the view this
## car draws, and each of the three is traced at every offset of the ring.
func _test_the_halo_redraws_the_same_body(t: TestRunner) -> void:
	var agent := _car(t)
	if agent == null:
		return
	var look := ViewRig.car_look(agent)
	var atlas := _lit_and_traced(t, agent)
	var copies: Array = await _next_whole_pass(t, atlas)
	var view: String = CarLook.VIEW_BY_SECTOR[_drawn_sector(look, agent)]
	var body := {
		CarLook.region_of(CarLook.BODY_BY_VIEW[view]): 0,
		CarLook.region_of(CarLook.TRIM_BY_VIEW[view]): 0,
		CarLook.region_of(CarLook.WHEELS_BY_VIEW[view]): 0,
	}
	var other := 0
	for copy: Array in copies:
		if body.has(copy[0]):
			body[copy[0]] += 1
		else:
			other += 1
	var every_offset := true
	for region: StringName in body:
		every_offset = every_offset and body[region] == EntityHalo.HALO_OFFSETS
	t.check(not copies.is_empty() and other == 0 and every_offset,
			("the halo redraws exactly this car's own %s body, trim and wheels at each of the %d "
			+ "offsets (%s, and %d other regions), so a per-sector picture change is a per-sector "
			+ "halo change with nothing else to wire up")
			% [view, EntityHalo.HALO_OFFSETS, body, other])
	# Freed with the halo still attached, as `_test_the_rim_is_re_traced_under_a_steady_glow()` is.
	agent.free()
	_put_away(atlas)

## Whether `halo` draws the alpha its glow was told, `EntityHalo.MAX_ALPHA` here: the shader's
## own `halo_colour`, which stays transparent until the rim has eased at all.
func _glow_has_arrived(halo: EntityHalo) -> bool:
	var drawn: Variant = halo.get_instance_shader_parameter("halo_colour")
	return drawn is Color and is_equal_approx((drawn as Color).a, EntityHalo.MAX_ALPHA)

## **A steady glow is not a steady body, and the rim has to follow the body.** The rim is traced by
## re-running the owner's own `AgentLook.draw_body()` (pinned by the test above), and `_draw()` is retained —
## so a rim that is only re-traced while a channel is easing keeps whatever silhouette the owner had
## when the glow settled. That is the player's "a turning car will have the original halo while
## turning". A headless draw leaves no picture to read, so what is asserted here is the state the
## drawing reads — the same division `tests/test_checkpoints.gd` draws for the checkpoint hut's own
## suppression.
func _test_the_rim_is_re_traced_under_a_steady_glow(t: TestRunner) -> void:
	var agent := _car(t)
	if agent == null:
		return
	var look := ViewRig.car_look(agent)
	# In the tree, so the halo's own `_process()` runs on real frames and the glow eases in.
	t.add_child(agent)
	agent.mood().rim().set_strength(EntityHalo.MAX_ALPHA, Palette.HALO_STRONG)
	var halo: EntityHalo = agent.mood().rim().entity_halo()
	var started := Time.get_ticks_msec()
	while not _glow_has_arrived(halo) and Time.get_ticks_msec() - started < 10_000:
		await t.get_tree().process_frame
	t.check(_glow_has_arrived(halo),
			"the glow has finished easing — the exact state a rim used to stop re-tracing in")
	var redrawn := [0]
	halo.draw.connect(func() -> void: redrawn[0] += 1)
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	t.check(redrawn[0] > 0,
			"and it is still drawn afresh (%d draws over two frames), which is what makes `_process()` ask "
			% redrawn[0] + "for another trace anyway")

	# And the silhouette genuinely changes underneath it: the same car, one sector on.
	look.view = 4
	var standing := _silhouette(agent, look)
	agent.take_the_turn(_turn_facing(1), 0.0)
	var turning := _silhouette(agent, look)
	t.check(standing != turning,
			("a car that has turned onto an arc draws a different picture at a different anchor "
			+ "(%s against %s), so a rim traced before the turn is the wrong rim")
			% [standing, turning])
	# Freed with the halo still attached: driving the fade-out to zero here would queue the child's own `free()` into a race
	# with `agent.free()`. `tests/test_halo.gd` holds the far end of the fade on a standalone rim.
	agent.free()

## Everything about the rim `EntityHalo` would trace for this car right now — the texture pair it
## looks up, whether it is mirrored, and where it is anchored. `AgentLook.draw_body()` reads exactly these
## three and nothing else, so two different answers here are two different silhouettes.
func _silhouette(agent: CrowdAgent, look: CarLook) -> Array:
	var view: String = CarLook.VIEW_BY_SECTOR[_drawn_sector(look, agent)]
	return [view, look.flipped(), CarLook.body_anchor(view, agent.heading())]

## The picture `AgentLook.draw_body()` would actually put on the canvas for one view and heading: the body's
## rect merged with the trim's and the wheels', each built the way `Sprites.draw_standing()` builds
## it — the baked region's own native size, which is the authored SVG's size in every bake,
## bottom-centred on `CarLook.body_anchor()`'s answer. At rest, which is where these cars stand: the
## three layers share one anchor until the body rides a bob.
func _drawn_picture(view: String, heading: Vector2) -> Rect2:
	var anchor := CarLook.body_anchor(view, heading)
	var drawn := Rect2()
	var merged := false
	for path: String in [CarLook.BODY_BY_VIEW[view], CarLook.TRIM_BY_VIEW[view],
			CarLook.WHEELS_BY_VIEW[view]]:
		var extent := Vector2(AtlasTable.baked().native_size(StringName(path)))
		var layer := Rect2(anchor - Vector2(extent.x * 0.5, extent.y), extent)
		drawn = drawn.merge(layer) if merged else layer
		merged = true
	return drawn

## And what the rim traced around it covers: the same picture re-drawn at every one of
## `EntityHalo.trace_offsets()`'s own ring positions, which is what `_on_draw()` does per offset.
## A car standing still has no bob (`CarLook.bob()` is zero at zero speed), so the ring
## is the plain circle.
func _traced_rim(look: CarLook, view: String, heading: Vector2) -> Rect2:
	var picture := _drawn_picture(view, heading)
	var rim := Rect2()
	var merged := false
	for offset in EntityHalo.trace_offsets(look.bob()):
		var copy := Rect2(picture.position + offset, picture.size)
		rim = rim.merge(copy) if merged else copy
		merged = true
	return rim

## **The rim is the picture and nothing else, so the two can only ever be concentric.** The defect
## this is the pin for was reported as a car sitting south of its own halo, and the first thing that
## had to be ruled out was a rim with a registration of its own — so this asserts the relationship
## rather than either position: whatever `CarLook.body_anchor()` answers and whichever native size the
## baked region reports, the traced rim is the drawn picture grown by `EntityHalo.HALO_MARGIN` on
## every side, at every sector.
##
## **One presentation mode**, unlike before this milestone: the bake fixes SVG or PNG once for the
## whole tree, so there is no longer a second mode to agree with at runtime — `--svg` now bakes a
## different `crowd.png`, which `tests/test_atlas_library.gd`'s parity check compares pixel for
## pixel against today's picture in whichever mode the tree was baked in.
##
## Mirroring is deliberately not a variable here: `Sprites.mirrored_transform()` reflects about the
## anchor, which a rect centred on that anchor's own x is symmetric under, so the *bounds* are the
## same either way. `tests/test_halo.gd` holds the mirrored ring itself.
func _test_the_rim_and_the_picture_share_one_footprint(t: TestRunner) -> void:
	var agent := _car(t)
	if agent == null:
		return
	var look := ViewRig.car_look(agent)
	var margin := EntityHalo.HALO_MARGIN
	for sector in range(8):
		var view: String = CarLook.VIEW_BY_SECTOR[sector]
		var heading := Vector2.from_angle(deg_to_rad(sector * 45.0))
		var picture := _drawn_picture(view, heading)
		var rim := _traced_rim(look, view, heading)
		t.check(rim.get_center().is_equal_approx(picture.get_center()),
				("sector %d's rim is centred on its own picture (%s against %s)"
				% [sector, rim.get_center(), picture.get_center()]))
		t.check(rim.size.is_equal_approx(picture.size + Vector2.ONE * margin * 2.0),
				("sector %d's rim stands %.0fpx out from the picture on every side (%s against %s)"
				% [sector, margin, rim.size, picture.size]))
	agent.free()

## An arc whose tangent is `degrees` clockwise from east (up to the 90 a quarter turn has), for
## sweeping a heading through a sector rather than landing on its centre.
func _turn_at(degrees: float) -> CarTurn:
	return _arc_turned(degrees)

## **A redraw gate is a promise about everything the drawing reads.** `_draw()` is retained and
## moving a `Node2D` does not invalidate its draw list, so `CrowdAgent.end_the_frame()` is
## what decides when a car's picture is rebuilt — and a car's picture is not only its sector and its
## mirror: `CarLook.body_anchor()` registers it off the **live** heading and the car's shadow
## ovals follow the same one. Keyed on the quantised half alone, a car that has come
## round an arc keeps the anchor it had at the last sector boundary, up to 22.5 degrees back, and
## keeps it for the rest of its run in that lane because nothing quantised ever changes again — its
## picture sits south of its own strike box while `EntityHalo`, which re-traces every frame, draws
## the rim where the car belongs. That is the player's "a car ... offset by a few pixel south and
## the halo is at the regular position".
##
## So the property is stated over the drawing rather than over the key: **wherever the anchor moves
## by as much as half a pixel, the gate must have asked for a redraw.** A headless draw leaves no
## picture to read, so what is read back is whether the gate asked (`CrowdAgent.end_the_frame()`
## answers it) — the same division `_test_the_rim_is_re_traced_under_a_steady_glow()` above already
## makes. The gate is run with a delta of zero: it is the key being checked here, not the clocks the
## same call runs down.
func _test_the_redraw_gate_carries_the_live_anchor(t: TestRunner) -> void:
	var agent := _car(t)
	if agent == null:
		return
	# The key is what a look over the same agent answers for it; the agent's own look is asked in the
	# same order, once per tick, so the two hold the same sector.
	var look := ViewRig.car_look(agent)
	var previous_anchor := INF
	var previous_picture := Vector3i(-1, -1, -1)
	var moves := 0
	var moves_inside_one_view := 0
	for sample in range(10):
		var degrees := float(sample) * 5.0
		agent.take_the_turn(_turn_at(degrees), 0.0)
		var view: String = CarLook.VIEW_BY_SECTOR[_drawn_sector(look, agent)]
		var anchor := CarLook.body_anchor(view, agent.heading()).y
		var picture := look.picture(agent.velocity())
		var asked := agent.end_the_frame(0.0)
		if previous_anchor != INF and absf(anchor - previous_anchor) >= 0.5:
			moves += 1
			if picture == previous_picture:
				moves_inside_one_view += 1
			t.check(asked,
					("the ground line moved %.2fpx at %.1f degrees, so the gate has to have asked "
					+ "for a redraw") % [absf(anchor - previous_anchor), degrees])
		previous_anchor = anchor
		previous_picture = picture
	t.check(moves > 0, "there were headings whose drawn ground line actually moved (%d)" % moves)
	# The guard that stops this passing on the strength of the sector boundaries alone, which the
	# quantised half of the key already catches: what is being held is the arc *between* them.
	t.check(moves_inside_one_view > 0,
			("and %d of them moved it without changing the sector, the mirror or the gait — the "
			+ "case a key made only of those three cannot see") % moves_inside_one_view)
	agent.free()

	# And the landing itself, which is the shape that shipped: a car finishing a turn into an
	# east-west lane draws the same view, unmirrored, at both headings — so the sector, the mirror
	# and the gait are identical and only the anchor has moved. A second car, placed heading east, so
	# giving up its turn is landing in its own lane; its first gate settles it on the side view, which
	# is where a car really is at twenty degrees: the sector flipped at the boundary a couple of
	# degrees back and the rest of the arc changes nothing about it.
	var lander := _car(t)
	if lander == null:
		return
	var lander_look := ViewRig.car_look(lander)
	lander_look.picture(lander.velocity())
	lander.end_the_frame(0.0)
	lander.take_the_turn(_turn_at(20.0), 0.0)
	var turning_view: String = CarLook.VIEW_BY_SECTOR[_drawn_sector(lander_look, lander)]
	var turning := CarLook.body_anchor(turning_view, lander.heading()).y
	var mid_turn := lander_look.picture(lander.velocity())
	lander.end_the_frame(0.0)
	lander.drop_the_turn()
	var landed_view: String = CarLook.VIEW_BY_SECTOR[_drawn_sector(lander_look, lander)]
	var landed := CarLook.body_anchor(landed_view, lander.heading()).y
	var landed_picture := lander_look.picture(lander.velocity())
	var asked_after_landing := lander.end_the_frame(0.0)
	t.check(landed_view == turning_view and landed_picture == mid_turn,
			"the car draws the same %s view either side of the landing, so nothing quantised changed"
			% landed_view)
	t.check(absf(landed - turning) > 1.0,
			"but its ground line moved %.2fpx between the two" % absf(landed - turning))
	t.check(asked_after_landing,
			"so the gate asked for the redraw that puts the picture back under its own rim")
	lander.free()

# ------------------------------------------------------------------ the bob ---

## **The wheels are the third layer of the same picture**, so they can only register where the body
## does: every view has one, baked as a region of its own, on exactly the body's canvas — the one
## size `Sprites.draw_standing()` bottom-centres all three layers by. A wheels picture of another
## size would stand its tyres somewhere under the car other than where they were drawn. Every picture
## the wheels roll through is held to it, in every sector.
func _test_wheels_share_the_body_canvas(t: TestRunner) -> void:
	t.check(CarLook.WHEELS_BY_VIEW.keys().size() == CarLook.BODY_BY_VIEW.keys().size(),
			"every body view has a wheels view and nothing else does")
	for sector in range(8):
		var view: String = CarLook.VIEW_BY_SECTOR[sector]
		t.check(CarLook.WHEELS_BY_VIEW.has(view), "the %s view has wheels" % view)
		var body := StringName(CarLook.BODY_BY_VIEW[view])
		var trim := StringName(CarLook.TRIM_BY_VIEW[view])
		for step in RollingWheels.PICTURES:
			var wheels := StringName(RollingWheels.picture(CarLook.WHEELS_BY_VIEW[view], sector,
					float(step) * RollingWheels.STEP))
			t.check(AtlasTable.baked().has_region(wheels), "%s is baked" % wheels)
			t.check(wheels != body and wheels != trim,
					"%s is a region of its own, so the tint never reaches it" % wheels)
			t.check(AtlasTable.baked().native_size(wheels) == AtlasTable.baked().native_size(body),
					"%s shares the body's canvas (%s against %s)" % [wheels,
					AtlasTable.baked().native_size(wheels), AtlasTable.baked().native_size(body)])

## The wheels' pictures a car in the tree asks its atlas for over the next drawn frame.
static func _wheels_drawn(t: TestRunner, atlas: RecordingAtlas) -> Array[StringName]:
	atlas.pictures_asked()
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	var wheels: Array[StringName] = []
	for name in atlas.pictures_asked():
		if "_wheels" in name:
			wheels.append(name)
	return wheels

## **The car's own drawing puts the next picture of its wheels up with every step of road**, in order
## and back to the first, on past the road after which the car starts counting over
## (`RollingWheels.CYCLE`), and draws nothing while it covers none: driven the way the crowd's tick
## drives it (`CrowdAgent.advance_the_picture()`, then `CrowdAgent.end_the_frame()`), and read off the
## pictures its `_draw()` asks the atlas for.
func _test_a_driving_car_draws_its_wheels_rolling(t: TestRunner) -> void:
	var agent := _cruising_car(t, Tuning.CAR_SPEED.x)
	if agent == null:
		return
	var atlas := RecordingAtlas.new()
	atlas.acquire(Crowd.ATLAS_GROUP)
	agent.use_atlas(atlas)
	t.add_child(agent)
	agent.end_the_frame(0.0)
	var one_step := RollingWheels.STEP / Tuning.CAR_SPEED.x
	# Half a step in, so that no check stands on the line between two steps.
	agent.advance_the_picture(agent.velocity() * one_step * 0.5)
	agent.end_the_frame(0.0)
	var shown: Array[StringName] = await _wheels_drawn(t, atlas)
	t.check(shown == ([&"illustrated/crowd-car/car_side_wheels"] as Array[StringName]),
			"a car that has just set off shows its wheels as they start (%s)" % [shown])
	var in_order: Array[StringName] = [&"illustrated/crowd-car/car_side_wheels", &"illustrated/crowd-car/car_side_wheels_1",
			&"illustrated/crowd-car/car_side_wheels_2"]
	for step in range(1, roundi(RollingWheels.CYCLE / RollingWheels.STEP) + 2):
		agent.advance_the_picture(agent.velocity() * one_step)
		agent.end_the_frame(0.0)
		shown = await _wheels_drawn(t, atlas)
		var wheels := in_order[step % in_order.size()]
		t.check(shown == ([wheels] as Array[StringName]),
				"%d steps on it shows %s (%s)" % [step, wheels, shown])
	agent.crashed_into()
	agent.end_the_frame(0.0)
	await _wheels_drawn(t, atlas)
	agent.mood().advance(60.0)
	agent.end_the_frame(0.0)
	await _wheels_drawn(t, atlas)
	agent.advance_the_picture(agent.velocity() * one_step * 3.0)
	agent.end_the_frame(0.0)
	shown = await _wheels_drawn(t, atlas)
	t.check(shown.is_empty(), "and one that stands draws nothing more (%s)" % [shown])
	agent.free()
	atlas.release(Crowd.ATLAS_GROUP)

## A car in a lane, driven one tick at a time at a cruising speed. Its lane is east-west, which
## `LaneMover.heading()` answers exactly, so nothing but the bob can change about its picture. Pinned
## on the lane the game placed an eastbound car on, at `speed` (`CrowdAgent.setup_at()`).
func _cruising_car(t: TestRunner, speed: float) -> CrowdAgent:
	var agent := _rig.place_at_speed(CrowdAgent.Kind.CAR, Vector2.RIGHT, speed)
	t.check(agent != null, "a car is pinned on an eastbound lane at %.0fpx/s" % speed)
	return agent

## **A moving car's body rises and falls about a pixel, and a stopped one sits still.** Driven for
## more than one wavelength of ground, its bob spans the whole of `WheelBob.HEIGHT` and never leaves
## it; brought to a stop at the top of a rise, it is back on its wheels at once, and ticks that
## cover no ground move nothing. Each tick advances the look with an injected `delta`: this checks
## the arithmetic of the bob over ground covered, which the crowd's tick hands the look
## (`CarLook.advance()`).
func _test_a_moving_car_bobs_and_a_stopped_car_sits_still(t: TestRunner) -> void:
	var agent := _cruising_car(t, Tuning.CAR_SPEED.x)
	if agent == null:
		return
	var look := ViewRig.car_look(agent)
	var step := 1.0 / 60.0
	var lowest := 0.0
	var highest := -INF
	var ticks := int(ceil(1.5 * WheelBob.WAVELENGTH / (Tuning.CAR_SPEED.x * step)))
	var top_tick := 0
	for i in ticks:
		look.advance(agent.velocity() * step)
		var bob := look.bob()
		t.check(bob <= 0.0 and bob >= -WheelBob.HEIGHT - 0.001,
				"tick %d's bob %.3f stays between the wheels and one height above them" % [i, bob])
		if bob < lowest:
			lowest = bob
			top_tick = i
		highest = maxf(highest, bob)
	t.check(lowest < -0.9 * WheelBob.HEIGHT,
			"a cruising car's body reaches the top of its rise (%.3f)" % lowest)
	t.check(highest > -0.1 * WheelBob.HEIGHT,
			"and comes back down onto its wheels (%.3f)" % highest)
	# Stopped at the top of the rise: the phase stays where it was, the body does not. A look over the
	# same car driven the same ticks to the top, then handed a tick of the zero `velocity()` a stopped
	# car hands it, still rides the same lift while the car is moving; once the car stops it sits on
	# its wheels.
	var topped := ViewRig.car_look(agent)
	for i in top_tick + 1:
		topped.advance(agent.velocity() * step)
	var top := topped.bob()
	topped.advance(Vector2.ZERO)
	t.check(is_equal_approx(top, lowest) and is_equal_approx(topped.bob(), top),
			"a tick that covers no ground does not move its phase (%.4f, then %.4f)"
			% [top, topped.bob()])
	agent.crashed_into()
	t.check(topped.bob() == 0.0, "and a stopped car sits on its wheels (%.3f)" % topped.bob())
	agent.free()

## **The bob is a function of ground covered, not of time**: a slow car and a fast one that have
## covered the same distance are at the same point of it, and the fast one gets there sooner.
func _test_the_bob_is_driven_by_ground_covered(t: TestRunner) -> void:
	var slow := _cruising_car(t, Tuning.CAR_SPEED.x)
	var fast := _cruising_car(t, Tuning.CAR_SPEED.y)
	if slow == null or fast == null:
		return
	var slow_look := ViewRig.car_look(slow)
	var fast_look := ViewRig.car_look(fast)
	var distance := WheelBob.WAVELENGTH * 0.4
	slow_look.advance(slow.velocity() * distance / Tuning.CAR_SPEED.x)
	fast_look.advance(fast.velocity() * distance / Tuning.CAR_SPEED.y)
	t.check(is_equal_approx(slow_look.bob(), fast_look.bob()),
			"two cars that covered %.0fpx ride the same lift (%.3f and %.3f)"
			% [distance, slow_look.bob(), fast_look.bob()])
	t.check(not is_zero_approx(slow_look.bob()), "and it was a lift worth comparing")
	slow.free()
	fast.free()

## **The halo rides the bob**: the rim is built with the car's own `CarLook.bob`
## (`CrowdAgent._build_rim()`), and the ring `EntityHalo` traces is lifted by exactly what the body
## is lifted by, so a rising car's rim rises with it rather than sliding off it. Read in the halo's
## own draw passes: the car's picture is advanced by `CrowdAgent.advance_the_picture()`, the call
## the crowd's tick makes, and a look beside it by the same tick, and every copy the halo traces
## stands at an offset of `EntityHalo.trace_offsets()` lifted by that look's bob, up a rise and again
## after the car drives on.
func _test_the_halo_rides_the_bob(t: TestRunner) -> void:
	var agent := _cruising_car(t, Tuning.CAR_SPEED.x)
	if agent == null:
		return
	var look := ViewRig.car_look(agent)
	var up_the_rise := WheelBob.WAVELENGTH * 0.5 / Tuning.CAR_SPEED.x
	agent.advance_the_picture(agent.velocity() * up_the_rise)
	look.advance(agent.velocity() * up_the_rise)
	var bob := look.bob()
	t.check(bob < -0.5 * WheelBob.HEIGHT, "the car is well up its rise (%.3f)" % bob)
	var atlas := _lit_and_traced(t, agent)
	_check_the_copies_ride(t, await _next_whole_pass(t, atlas), bob, "up its rise")
	# The car drives on and the lift it rides moves with it, and the ring with the lift.
	var on := WheelBob.WAVELENGTH * 0.25 / Tuning.CAR_SPEED.x
	agent.advance_the_picture(agent.velocity() * on)
	look.advance(agent.velocity() * on)
	t.check(look.bob() != bob, "the bob follows the car as it drives on")
	_check_the_copies_ride(t, await _next_whole_pass(t, atlas), look.bob(), "once it has driven on")
	agent.free()
	_put_away(atlas)

## That every copy in `copies` stands at an offset of the ring lifted by `bob`, and every offset of
## the ring has a copy.
func _check_the_copies_ride(t: TestRunner, copies: Array, bob: float, when: String) -> void:
	var ring := EntityHalo.trace_offsets(bob)
	var offsets := {}
	var off_the_ring := 0
	for copy: Array in copies:
		var on_the_ring := false
		for i in ring.size():
			if (copy[1] as Vector2).is_equal_approx(ring[i]):
				offsets[i] = true
				on_the_ring = true
		if not on_the_ring:
			off_the_ring += 1
	t.check(not copies.is_empty() and off_the_ring == 0 and offsets.size() == ring.size(),
			("%s, the halo traces the body at every offset of the ring lifted by the car's own "
			+ "%.3fpx (%d of %d offsets, %d copies off it)")
			% [when, bob, offsets.size(), ring.size(), off_the_ring])

## **A redraw gate is a promise about everything the drawing reads**, and a moving car's drawing
## reads its bob. Driven down a lane, where nothing else about its picture changes, the key's third
## term moves with every step of the wheels, and the body nowhere else; stopped, it never moves.
## The key is what `AgentLook.picture()` answers and the gate stores, so each tick checks both that
## the bob moved only with the key a look over the car answers and that the car's own gate asks
## for a redraw exactly when that key moved. The car's own picture is advanced by
## `CrowdAgent.advance_the_picture()`, the call the crowd's tick makes, and the look beside it by the
## same velocity and the same tick.
func _test_the_redraw_gate_follows_the_bob(t: TestRunner) -> void:
	var agent := _cruising_car(t, Tuning.CAR_SPEED.x)
	if agent == null:
		return
	var look := ViewRig.car_look(agent)
	var step := 1.0 / 60.0
	agent.end_the_frame(0.0)
	var previous := look.picture(agent.velocity())
	var risen := look.bob()
	var keys := {}
	var ticks := int(ceil(WheelBob.WAVELENGTH / (Tuning.CAR_SPEED.x * step)))
	for i in ticks:
		agent.advance_the_picture(agent.velocity() * step)
		look.advance(agent.velocity() * step)
		var key := look.picture(agent.velocity())
		var asked := agent.end_the_frame(0.0)
		t.check(look.bob() == risen or key != previous,
				"tick %d's bob moved only with the key" % i)
		risen = look.bob()
		t.check(asked == (key != previous),
				"tick %d's gate asks for a redraw exactly when the key moved" % i)
		previous = key
		keys[key] = true
	var steps := roundi(WheelBob.WAVELENGTH / RollingWheels.STEP)
	t.check(absi(keys.size() - steps) <= 1,
			"a car driving one wavelength asks for a redraw once a step of its wheels (%d keys)"
			% keys.size())
	agent.crashed_into()
	agent.end_the_frame(0.0)
	var parked := look.picture(agent.velocity())
	var asked_while_parked := false
	for i in 30:
		agent.advance_the_picture(agent.velocity() * step)
		look.advance(agent.velocity() * step)
		asked_while_parked = agent.end_the_frame(0.0) or asked_while_parked
	t.check(look.picture(agent.velocity()) == parked and look.bob() == 0.0 and not asked_while_parked,
			"a stopped car's key stays where it is, its body on its wheels")
	agent.free()

## **A car that stops is drawn once more, its body back on its wheels**: stopped where the body stands
## highest, it has covered no more road and turned nowhere, so only the bob asks the gate for that
## drawing. Without it the body would hang over the wheels for as long as the car stands.
func _test_a_car_that_stops_at_the_top_of_its_bob_is_drawn_settled(t: TestRunner) -> void:
	var agent := _cruising_car(t, Tuning.CAR_SPEED.x)
	if agent == null:
		return
	# Half a step past the top, so that the check does not stand on the line between two steps.
	var to_the_top := (WheelBob.WAVELENGTH + RollingWheels.STEP) * 0.5 / Tuning.CAR_SPEED.x
	agent.advance_the_picture(agent.velocity() * to_the_top)
	agent.end_the_frame(0.0)
	t.check(not agent.end_the_frame(0.0), "a car at the top of its bob is drawn as it stands there")
	agent.crashed_into()
	t.check(agent.end_the_frame(0.0), "stopped there, it asks for the drawing that settles it")
	t.check(not agent.end_the_frame(0.0), "and for no other")
	agent.free()

## **The ovals under a car lie where its wheels meet the ground, never above its roof** (minty-hedgehog 1).
## At every sector, cardinal and diagonal, every point of them
## (`CarLook.shadow_outlines()`, what `--polygon-shadows` draws) lies below the top of the
## picture it is drawn under, stood where `CarLook.body_anchor()` stands it; the capsule the shadow
## used to be reached past the roof of the end-on views.
func _test_the_shadow_never_reaches_above_the_roof(t: TestRunner) -> void:
	for sector in range(8):
		var agent := _car(t, Vector2.from_angle(deg_to_rad(sector * 45.0)).round()) \
				if sector % 2 == 0 else _car(t)
		if agent == null:
			continue
		if sector % 2 == 1:
			agent.take_the_turn(_turn_facing(sector), 0.0)
		var look := ViewRig.car_look(agent)
		var view: String = CarLook.VIEW_BY_SECTOR[_drawn_sector(look, agent)]
		var picture := AtlasTable.baked().native_size(
				AgentLook.region_of(CarLook.BODY_BY_VIEW[view]))
		var roof := CarLook.body_anchor(view, agent.heading()).y - float(picture.y)
		var highest := INF
		for outline in look.shadow_outlines(Vector2.ZERO):
			for point in outline:
				highest = minf(highest, point.y)
		t.check(highest > roof, "sector %d's shadow stays below its %s picture's roof (%.1f > %.1f)"
				% [sector, view, highest, roof])
		agent.free()


## A car the game placed that came out a taxi (its paint is the taxi's yellow), or one that did not, the first the
## placements by seed offer, or null when none of `ViewRig.ROLLS` did.
func _placed_car(t: TestRunner, a_taxi: bool) -> CrowdAgent:
	for seed_value in range(1, ViewRig.ROLLS):
		var agent := _rig.rolled(CrowdAgent.Kind.CAR, seed_value)
		if (agent.clothing_colour() == Palette.TAXI_PAINT) == a_taxi:
			return agent
		agent.free()
	t.check(false, "a placed car that %s a taxi is found" % ("is" if a_taxi else "is not"))
	return null

## **One car in `CarLook.TAXI_ONE_IN` is dressed as a taxi**, in the yellow, over cars the game places by seed: the
## share is the constant's, within the spread of that many draws, and the cars that are not taxis keep one of the six
## paints.
func _test_about_one_car_in_ten_is_a_taxi(t: TestRunner) -> void:
	var taxis := 0
	var others_in_their_paints := true
	var placed := 0
	for seed_value in range(1, ViewRig.ROLLS):
		var agent := _rig.rolled(CrowdAgent.Kind.CAR, seed_value)
		placed += 1
		if agent.clothing_colour() == Palette.TAXI_PAINT:
			taxis += 1
		elif not agent.clothing_colour() in Palette.CAR_PAINT:
			others_in_their_paints = false
		agent.free()
	var expected := float(placed) / float(CarLook.TAXI_ONE_IN)
	# Four standard deviations of that many draws at that share.
	var spread := 4.0 * sqrt(expected * (1.0 - 1.0 / float(CarLook.TAXI_ONE_IN)))
	t.check(absf(float(taxis) - expected) <= spread,
			"%d of %d cars are taxis, near one in %d" % [taxis, placed, CarLook.TAXI_ONE_IN])
	t.check(others_in_their_paints, "every car that is not a taxi wears one of the six paints")

## **A taxi draws the taxi's body and trim in every view a car is drawn in, on the crowd's own wheels**, as a car
## placed that way and turned through the diagonals does; a car that is not a taxi draws the crowd car's, and neither
## draws the other's.
func _test_a_taxi_draws_its_own_pictures_through_every_view(t: TestRunner) -> void:
	for a_taxi: bool in [true, false]:
		var agent := _placed_car(t, a_taxi)
		if agent == null:
			continue
		var atlas := RecordingAtlas.new()
		atlas.acquire(Crowd.ATLAS_GROUP)
		agent.use_atlas(atlas)
		t.add_child(agent)
		var seen: Array[StringName] = await _all_drawn(t, atlas, agent)
		for sector: int in [1, 3, 5, 7]:
			agent.take_the_turn(_turn_facing(sector), 0.0)
			seen.append_array(await _all_drawn(t, atlas, agent))
		var taxi_pictures := 0
		var ordinary_pictures := 0
		for name in seen:
			if name.begins_with("illustrated/crowd-taxi/"):
				taxi_pictures += 1
			elif name.begins_with("illustrated/crowd-car/car_") and not "_wheels" in name:
				ordinary_pictures += 1
		var who := "a taxi" if a_taxi else "a car that is not"
		if a_taxi:
			t.check(taxi_pictures > 0 and ordinary_pictures == 0,
					"%s draws only the taxi's pictures (%d, beside %d of the crowd car's)" % [who, taxi_pictures, ordinary_pictures])
			t.check(agent.clothing_colour() == Palette.TAXI_PAINT, "%s tints its body in the taxi yellow" % who)
		else:
			t.check(taxi_pictures == 0 and ordinary_pictures > 0,
					"%s draws only the crowd car's pictures (%d taxi, %d crowd car's)" % [who, taxi_pictures, ordinary_pictures])
			t.check(agent.clothing_colour() in Palette.CAR_PAINT, "%s tints its body in one of the six paints" % who)
		var wheels_are_the_crowd_cars := true
		for name in seen:
			if "_wheels" in name and not name.begins_with("illustrated/crowd-car/car_"):
				wheels_are_the_crowd_cars = false
		t.check(wheels_are_the_crowd_cars, "%s rolls on the crowd car's wheels" % who)
		var diagonal := "illustrated/crowd-taxi/taxi_front_diagonal_body" in seen \
				or "illustrated/crowd-taxi/taxi_back_diagonal_body" in seen
		t.check(diagonal == a_taxi, "%s keeps its look through its turns (diagonals: %s)" % [who, diagonal])
		agent.free()
		atlas.release(Crowd.ATLAS_GROUP)

## Every picture a car in the tree asks its atlas for over the next two drawn frames, once its picture is asked to be
## redrawn.
static func _all_drawn(t: TestRunner, atlas: RecordingAtlas, agent: CrowdAgent) -> Array[StringName]:
	atlas.pictures_asked()
	agent.end_the_frame(0.0)
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	return atlas.pictures_asked()

## **A car the traffic brings in again is a taxi or not afresh** (`LaneMover.re_enter()` is the game's recycle): over
## many comings in a car is both, and whenever it is not a taxi it wears the paint it rolled when it was placed, which a
## taxi's yellow only lay over.
func _test_a_car_is_a_taxi_or_not_afresh_each_time_it_comes_in(t: TestRunner) -> void:
	var agent := _placed_car(t, false)
	if agent == null:
		return
	var rolled := agent.clothing_colour()
	var taxis := 0
	var plain := 0
	var paint_kept := true
	for _coming_in in range(200):
		agent.re_enter()
		if agent.clothing_colour() == Palette.TAXI_PAINT:
			taxis += 1
		else:
			plain += 1
			paint_kept = paint_kept and agent.clothing_colour() == rolled
	t.check(taxis > 0 and plain > 0, "a car is a taxi on some comings in and not on others (%d, %d)" % [taxis, plain])
	t.check(paint_kept, "a car that is not a taxi wears the paint it rolled, whatever it was before")
	agent.free()
