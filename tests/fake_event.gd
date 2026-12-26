class_name FakeEvent
extends EventInstance
## A stand-in for a live event, handed to what asks a live event questions (the looks, made
## round it by `look_for()`) in place of the real one, so the check sets up no row, no body, no
## behaviours and no street. It answers what a look asks of its event, and what the suite set is
## all it answers: each answer is a field here, the quiet answer (false, zero, empty, facing
## east, nothing to point at) until a check sets it, to what the real event answers in the same
## situation (read off the real event once, the way a mock is made: a dog walker set up on open
## ground answers a pace of 32 and a route of two points, a waiting robber answers that it
## waits). The warning board (the mark over her head) asks a few more of it. A question neither
## asks is not here.
##
## **Never put in a tree**, and no step of it is real: its stride and its phase are what the
## suite writes, and a tick of it only runs the counters (its age, its clock, the ground
## covered). A node: the suite frees it, and with it what it was handed to answer with.

## Which way it faces, what `facing_now()` answers.
var heading := Vector2.RIGHT
## Whether its spread runs down the screen (`runs_vertically()`).
var vertical := false
## Whether it is telegraphing (`is_telegraphing()`), and whether it holds still through it
## (`is_telegraphing_still()`).
var telegraphing := false
var telegraphing_still := false
## Whether it ends the day (`ends_the_day()`), how far its row is heard (`heard_within()`), how
## fast it travels (`travel_velocity()`) and whether its guard is gone for good
## (`has_lost_its_guard()`): what the warning board asks of an event beside its core and its
## telegraph.
var lethal := false
var heard := 0.0
var travelling_at := Vector2.ZERO
var guard_lost := false
## Whether it waits for her (`is_waiting()`), is standing for its notice
## (`is_standing_for_its_notice()`) and is on its way out (`is_on_its_way_out()`), gone
## (`is_gone()`) or only its barrier (`is_only_its_barrier()`).
var waiting := false
var standing_for_its_notice := false
var on_its_way_out := false
var gone := false
var only_its_barrier := false
## Where she is from it, what `sight_line_to_her()` answers: nothing, the zero vector, when none
## is set.
var line_to_her := Vector2.ZERO
## How long it has existed, in seconds (`age()`), its clock (`clock()`), and how far along its
## route it has walked (`path_travelled()`).
var lived := 0.0
var ticked := 0.0
var travelled := 0.0
## What the last tick covered of it (`covered_in_the_last_tick()`).
var last_covered := 0.0
## The stride (`gait_phase()`, `gait_is_moving()`) and its own offset into an idle animation
## (`idle_offset()`).
var stride := 0.0
var striding := false
var idle_start := 0.0
## How long its place rests once it is over (`rests_afterwards_for()`).
var rest_after := INF
## Where its body stands, `body_position()`; the origin until set.
var body_at := Vector2.ZERO
## The route it walks (`walks()`) and how fast it comes along one (`approach_speed()`).
var route := PackedVector2Array()
var approaching_at := 0.0
## Whether it moves along a route of its own (`moves()`) and whether it drives (`drives()`).
var travels := false
var is_a_car := false
## Whether it is a car on a call (`is_on_a_call()`).
var on_a_call := false
## What its row says of its field: its peak (`peak()`), how long one beat of its pulse lasts
## (`pulses_every()`), how long its telegraph lasts (`telegraphs_for()`), how far its core
## reaches (`core_within()`) and the rate it emits now (`current_intensity()`).
var field_peak := 0.0
var pulse_length := 0.0
var telegraph_length := 0.0
var core := 0.0
var emitting := 0.0
## Whether she is inside its core (`core_reaches()`): what the suite sets, and each point the
## question was asked about, in order. How far a core reaches is `core_within()`; the answer is not
## worked out from it here.
var core_reached := false
var core_asked: Array[Vector2] = []
## What its field is at the top of its beat: `loudest_at()` answers `loudest_rate` for a point within
## `loudest_reach` of its body and zero beyond, or, with `loudest_falls_off`, the rate times `1 - (d / reach)^2`
## at a distance `d` from its body, as a row's field does; whether it is solid now
## (`is_solid()`) and the id of its row (`row_id()`).
## Whether it is a checkpoint's hut she may walk through (`inspects_her()`) and its boom
## (`is_a_boom()`).
var inspecting := false
var boom := false
var loudest_rate := 0.0
var loudest_reach := 0.0
var loudest_falls_off := false
var solid := false
var row_name := ""
## The thought its row declares about a thing seen (`thought()`): a thing to avoid with every answer
## declared, unless a test says otherwise, and the pictures its badge (`silhouette()`) and a thought about it
## (`thought_picture()`, `thought_drawn`) show.
var thought_spec := ThoughtSpec.to_avoid().crossed_for()
var badge_names: Array[StringName] = []
var thought_drawn := ThoughtPicture.new()
## How far its body stops her (`solid_reach()`), zero for a row with no body.
var solid_extent := 0.0
## The box its body keeps her off (`solid_box()`), no area for one `solid_reach()` says whole.
var solid_ground := Rect2()
## The outline its row's ground is (`ground_shape()`), null for a row with no picture, and the
## box its drawing fills (`drawn_box()`) with the one its row occupies (`footprint()`).
var shape: GroundShape = null
## The ground a car that drives covers at every heading (`vehicle_ground()`), null for every other row.
var car_ground: VehicleFootprint = null
var box := Rect2()
var footprint_box := Rect2()
## The axis its solid body lies along (`solid_axis()`), the axis its spread runs along
## (`spread_axis()`) and the point an offset along that spread is (`spread_at()`, the origin for an
## offset not set).
var solid_direction := Vector2.RIGHT
var spread_direction := Vector2.RIGHT
var spread_points: Dictionary[float, Vector2] = {}
## Which of its look's pictures it is drawn in (`picture_variant()`): the first until set.
var variant := 0
## Whether its guard has his hand raised (`is_its_guard_warning()`), is inside
## (`is_its_guard_inside()`), whether a conversation holds it (`is_chatting()`), it has stopped
## her (`has_stopped_her()`), it pursues (`pursues()`), its boom is up (`is_raised()`), it is a
## silenced mast (`is_silenced()`) and the pelican (`is_drawn_as_a_pelican()`).
var guard_warning := false
var guard_inside := false
## Where that guard stands (`its_guards_feet()`), whether the booth's door is open for one (`is_its_door_open()`)
## and whether the city has power (`has_power()`).
var guards_feet := Vector2.ZERO
var door_open := false
var power := false
var chatting := false
var stopped_her := false
var pursuing := false
var raised := false
var silenced := false
var pelican := false
## Whether it is within its lunge of her (`is_at_her()`).
var at_her := false
## Whether it holds a passer-by (`is_holding_someone()`), the coat they wear (`held_coat()`) and where the
## walker stood from its feet when it took hold (`where_the_held_stood()`).
var holding := false
var held_in := Color.WHITE
var held_stood := Vector2.ZERO
## Where a protest points its placards (`where_its_placards_point()`); nothing to point at until
## set.
var placards_point := Vector2.INF
## Its birds (`birds()`), the world map (`world_map()`), the rim around its picture (`rim()`)
## and what its field is as a source (`source()`, its caret set on it): what the suite hands in
## is what it answers.
var flock: Array[EventFlock.Bird] = []
var map: WorldMap = null
## The front of the building it stands before (`facade_behind()`), none until set.
var facade: BuildingFacade = null
var rim_halo: EntityHalo = null
var excitement: FakeExcitement = FakeExcitement.new(self)
## What the look asked to have put beside it (`add_beside_it()`, `add_slices_beside_it()`): the
## nodes in order, freed with the fake, since no world takes them.
var added: Array[Node] = []

## The row it is a live event of (`row()`), set by `look_for()`.
var of_row: EventDef = null

## A fake that answers what `instance` answers now, each question read off it once: the two steps of
## making a mock for a check that must see the real event's own situation (an arrival the game
## creates somewhere, a trap in its place) and asks what a look made round it shows, with no live
## event kept for the look to read. **What the copy leaves out**: a spread's points
## (`spread_at()`, asked by offset: a row with a spread answers the origin), the barrier post and
## the stance `look_for()` never hands a look, and the view sector a look carries from frame to
## frame (so a posted guard's heading is not the game's). **A question the looks start asking
## must be copied here**, or a suite that measures an arrival under-measures it:
## `tests/test_fake_event.gd` fails while an answer the fake gives is neither copied nor named as
## left out.
static func answering_as(instance: EventInstance) -> FakeEvent:
	var fake := FakeEvent.new()
	fake.position = instance.global_position
	fake.of_row = instance.row()
	fake.heading = instance.facing_now()
	fake.vertical = instance.runs_vertically()
	fake.telegraphing = instance.is_telegraphing()
	fake.telegraphing_still = instance.is_telegraphing_still()
	fake.waiting = instance.is_waiting()
	fake.standing_for_its_notice = instance.is_standing_for_its_notice()
	fake.on_its_way_out = instance.is_on_its_way_out()
	fake.gone = instance.is_gone()
	fake.only_its_barrier = instance.is_only_its_barrier()
	fake.line_to_her = instance.sight_line_to_her()
	fake.lived = instance.age()
	fake.ticked = instance.clock()
	fake.travelled = instance.path_travelled()
	fake.last_covered = instance.covered_in_the_last_tick()
	fake.stride = instance.gait_phase()
	fake.striding = instance.gait_is_moving()
	fake.idle_start = instance.idle_offset()
	fake.rest_after = instance.rests_afterwards_for()
	fake.body_at = instance.body_position()
	fake.route = instance.walks()
	fake.approaching_at = instance.approach_speed()
	fake.travels = instance.moves()
	fake.is_a_car = instance.drives()
	fake.on_a_call = instance.is_on_a_call()
	fake.field_peak = instance.peak()
	fake.pulse_length = instance.pulses_every()
	fake.telegraph_length = instance.telegraphs_for()
	fake.core = instance.core_within()
	fake.lethal = instance.ends_the_day()
	fake.heard = instance.heard_within()
	fake.travelling_at = instance.travel_velocity()
	fake.guard_lost = instance.has_lost_its_guard()
	fake.solid_extent = instance.solid_reach()
	fake.solid_ground = instance.solid_box()
	fake.emitting = instance.current_intensity()
	fake.shape = instance.ground_shape()
	fake.car_ground = instance.vehicle_ground()
	fake.box = instance.drawn_box()
	fake.footprint_box = instance.footprint()
	fake.solid_direction = instance.solid_axis()
	fake.spread_direction = instance.spread_axis()
	fake.variant = instance.picture_variant()
	fake.guard_warning = instance.is_its_guard_warning()
	fake.guard_inside = instance.is_its_guard_inside()
	fake.guards_feet = instance.its_guards_feet()
	fake.door_open = instance.is_its_door_open()
	fake.power = instance.has_power()
	fake.chatting = instance.is_chatting()
	fake.stopped_her = instance.has_stopped_her()
	fake.pursuing = instance.pursues()
	fake.raised = instance.is_raised()
	fake.silenced = instance.is_silenced()
	fake.pelican = instance.is_drawn_as_a_pelican()
	fake.at_her = instance.is_at_her()
	fake.holding = instance.is_holding_someone()
	fake.held_in = instance.held_coat()
	fake.held_stood = instance.where_the_held_stood()
	fake.placards_point = instance.where_its_placards_point()
	fake.flock = instance.birds()
	fake.map = instance.world_map()
	fake.facade = instance.facade_behind()
	fake.rim_halo = instance.rim()
	fake.inspecting = instance.inspects_her()
	fake.boom = instance.is_a_boom()
	fake.solid = instance.is_solid()
	fake.row_name = instance.row_id()
	fake.thought_spec = instance.thought()
	fake.badge_names = instance.silhouette()
	fake.thought_drawn = instance.thought_picture()
	fake.excitement.caret = instance.source().caret_strength()
	return fake

## One tick of it: the clock and the age run on by `delta` and `moved` pixels of ground are
## covered. The stride is not turned by it: a check that walks the fake sets `stride` and
## `striding` to what a real event answers after that ground.
func tick(delta: float, moved: float) -> void:
	lived += delta
	ticked += delta
	travelled += moved
	last_covered = moved

## A look of `row` made round this fake the way `EventInstance.setup()` makes the real event's
## (`EventLooks.for_row()`), drawing through `drawer`, which a test that reads pictures hands
## in, and asking `drawn_view` which part of the world is on the screen, which a test of the look's
## gate over what is off screen hands in (one that shows everything otherwise). It is facing the
## way this fake faces now.
func look_for(row: EventDef, drawer: EventDrawer = null, drawn_view: DrawnView = null) -> EventLook:
	var made := EventLooks.for_row(self, row.look(), row.body(),
			drawer if drawer != null else EventDrawer.new(null), false,
			drawn_view if drawn_view != null else DrawnView.new(), null, null)
	made.face(heading)
	of_row = row
	return made

## Frees what the look asked to have put beside it, with the fake.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for node in added:
			if is_instance_valid(node) and node.get_parent() == null:
				node.free()
		added.clear()

## Overrides EventInstance.row.
func row() -> EventDef:
	return of_row

## Overrides EventInstance.facing_now.
func facing_now() -> Vector2:
	return heading

## Overrides EventInstance.runs_vertically.
func runs_vertically() -> bool:
	return vertical

## Overrides EventInstance.is_telegraphing.
func is_telegraphing() -> bool:
	return telegraphing

## Overrides EventInstance.is_telegraphing_still.
func is_telegraphing_still() -> bool:
	return telegraphing_still

## Overrides EventInstance.is_waiting.
func is_waiting() -> bool:
	return waiting

## Overrides EventInstance.is_standing_for_its_notice.
func is_standing_for_its_notice() -> bool:
	return standing_for_its_notice

## Overrides EventInstance.is_on_its_way_out.
func is_on_its_way_out() -> bool:
	return on_its_way_out

## Overrides EventInstance.is_gone.
func is_gone() -> bool:
	return gone

## Overrides EventInstance.is_only_its_barrier.
func is_only_its_barrier() -> bool:
	return only_its_barrier

## Overrides EventInstance.sight_line_to_her.
func sight_line_to_her() -> Vector2:
	return line_to_her

## Overrides EventInstance.age.
func age() -> float:
	return lived

## Overrides EventInstance.clock.
func clock() -> float:
	return ticked

## Overrides EventInstance.path_travelled.
func path_travelled() -> float:
	return travelled

## Overrides EventInstance.covered_in_the_last_tick.
func covered_in_the_last_tick() -> float:
	return last_covered

## Overrides EventInstance.gait_phase.
func gait_phase() -> float:
	return stride

## Overrides EventInstance.gait_is_moving.
func gait_is_moving() -> bool:
	return striding

## Overrides EventInstance.idle_offset.
func idle_offset() -> float:
	return idle_start

## Overrides EventInstance.rests_afterwards_for.
func rests_afterwards_for() -> float:
	return rest_after

## Overrides EventInstance.body_position.
func body_position() -> Vector2:
	return body_at

## Overrides EventInstance.walks.
func walks() -> PackedVector2Array:
	return route

## Overrides EventInstance.approach_speed.
func approach_speed() -> float:
	return approaching_at

## Overrides EventInstance.moves.
func moves() -> bool:
	return travels

## Overrides EventInstance.drives.
func drives() -> bool:
	return is_a_car

## Overrides EventInstance.is_on_a_call.
func is_on_a_call() -> bool:
	return on_a_call

## Overrides EventInstance.peak.
func peak() -> float:
	return field_peak

## Overrides EventInstance.pulses_every.
func pulses_every() -> float:
	return pulse_length

## Overrides EventInstance.telegraphs_for.
func telegraphs_for() -> float:
	return telegraph_length

## Overrides EventInstance.core_within.
func core_within() -> float:
	return core

## Overrides EventInstance.ends_the_day.
func ends_the_day() -> bool:
	return lethal

## Overrides EventInstance.heard_within.
func heard_within() -> float:
	return heard

## Overrides EventInstance.travel_velocity.
func travel_velocity() -> Vector2:
	return travelling_at

## Overrides EventInstance.has_lost_its_guard.
func has_lost_its_guard() -> bool:
	return guard_lost

## Notes the point asked about and answers `core_reached`.
##
## Overrides EventInstance.core_reaches.
func core_reaches(point: Vector2) -> bool:
	core_asked.append(point)
	return core_reached

## Answers `loudest_rate` within `loudest_reach` of the body and zero beyond, falling off with the distance
## squared over the reach squared when `loudest_falls_off` is set.
##
## Overrides EventInstance.loudest_at.
func loudest_at(point: Vector2) -> float:
	var distance := point.distance_to(body_at)
	if distance > loudest_reach:
		return 0.0
	if not loudest_falls_off:
		return loudest_rate
	return loudest_rate * (1.0 - pow(distance / loudest_reach, 2.0))

## Overrides EventInstance.inspects_her.
func inspects_her() -> bool:
	return inspecting

## Overrides EventInstance.is_a_boom.
func is_a_boom() -> bool:
	return boom

## Overrides EventInstance.is_solid.
func is_solid() -> bool:
	return solid

## Overrides EventInstance.row_id.
func row_id() -> String:
	return row_name

## Overrides EventInstance.thought.
func thought() -> ThoughtSpec:
	return thought_spec

## Overrides EventInstance.silhouette.
func silhouette() -> Array[StringName]:
	return badge_names

## Overrides EventInstance.thought_picture.
func thought_picture() -> ThoughtPicture:
	return thought_drawn

## Overrides EventInstance.solid_box.
func solid_box() -> Rect2:
	return solid_ground if solid_ground.has_area() else Rect2(body_position(), Vector2.ZERO).grow(solid_reach())

## Overrides EventInstance.is_solid_within.
func is_solid_within(at: Vector2, reach: float) -> bool:
	if of_row != null and of_row.body().stands_on_its_ground():
		return at.distance_to(at.clamp(solid_box().position, solid_box().end)) <= reach
	return at.distance_to(body_position()) <= solid_reach() + reach

## Overrides EventInstance.solid_reach.
func solid_reach() -> float:
	return solid_extent

## Overrides EventInstance.current_intensity.
func current_intensity(_pulse_multiplier_override := -1.0) -> float:
	return emitting

## Overrides EventInstance.ground_shape.
func ground_shape() -> GroundShape:
	return shape

## Overrides EventInstance.vehicle_ground.
func vehicle_ground() -> VehicleFootprint:
	return car_ground

## Overrides EventInstance.drawn_box.
func drawn_box() -> Rect2:
	return box

## Overrides EventInstance.footprint.
func footprint() -> Rect2:
	return footprint_box

## Overrides EventInstance.solid_axis.
func solid_axis() -> Vector2:
	return solid_direction

## Overrides EventInstance.spread_axis.
func spread_axis() -> Vector2:
	return spread_direction

## Overrides EventInstance.spread_at.
func spread_at(offset: float) -> Vector2:
	return spread_points.get(offset, Vector2.ZERO)

## Overrides EventInstance.picture_variant.
func picture_variant() -> int:
	return variant

## Overrides EventInstance.is_its_guard_warning.
func is_its_guard_warning() -> bool:
	return guard_warning

## Overrides EventInstance.is_its_guard_inside.
func is_its_guard_inside() -> bool:
	return guard_inside

## Overrides EventInstance.its_guards_feet.
func its_guards_feet() -> Vector2:
	return guards_feet

## Overrides EventInstance.is_its_door_open.
func is_its_door_open() -> bool:
	return door_open

## Overrides EventInstance.has_power.
func has_power() -> bool:
	return power

## Overrides EventInstance.is_chatting.
func is_chatting() -> bool:
	return chatting

## Overrides EventInstance.has_stopped_her.
func has_stopped_her() -> bool:
	return stopped_her

## Overrides EventInstance.pursues.
func pursues() -> bool:
	return pursuing

## Overrides EventInstance.is_raised.
func is_raised() -> bool:
	return raised

## Overrides EventInstance.is_silenced.
func is_silenced() -> bool:
	return silenced

## Overrides EventInstance.is_drawn_as_a_pelican.
func is_drawn_as_a_pelican() -> bool:
	return pelican

## Overrides EventInstance.is_at_her.
func is_at_her() -> bool:
	return at_her

## Overrides EventInstance.is_holding_someone.
func is_holding_someone() -> bool:
	return holding

## Overrides EventInstance.held_coat.
func held_coat() -> Color:
	return held_in

## Overrides EventInstance.where_the_held_stood.
func where_the_held_stood() -> Vector2:
	return held_stood

## Overrides EventInstance.where_its_placards_point.
func where_its_placards_point() -> Vector2:
	return placards_point

## Overrides EventInstance.birds.
func birds() -> Array[EventFlock.Bird]:
	return flock

## Overrides EventInstance.world_map.
func world_map() -> WorldMap:
	return map

## Overrides EventInstance.facade_behind.
func facade_behind() -> BuildingFacade:
	return facade

## Overrides EventInstance.rim.
func rim() -> EntityHalo:
	return rim_halo

## Overrides EventInstance.source.
func source() -> EventExcitement:
	return excitement

## Notes the node and frees it with the fake, as no world takes it.
##
## Overrides EventInstance.add_beside_it.
func add_beside_it(node: Node2D) -> void:
	added.append(node)

## Notes the nodes and frees them with the fake, as no world takes them.
##
## Overrides EventInstance.add_slices_beside_it.
func add_slices_beside_it(slices: Array[Node2D], _feet: PackedVector2Array) -> void:
	for slice in slices:
		added.append(slice)
