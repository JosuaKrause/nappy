extends RefCounted
## The one row whose whole mechanic is time under compulsion rather than a field: entering
## `detain_distance()` locks the player's own movement input, and what she is charged while it holds
## depends on the baby's state rather than on anything the def can see. An `EventManager` is built
## by hand and handed a bare map and a run of its own (`EventSurroundings.on()`, then `setup()`, as
## the escape's building is set up) -- nothing here needs a real `City` -- and put in the tree with
## her: its own physics ticks hand every instance where she is and start the hold
## (`CheckpointController.check_detentions()`), and hers run the lock down, on real frames of one
## tick each (`PhysicsTicks`).

const STEP := 1.0 / 60.0
## The seed of the run each test hands its manager.
const RUN_SEED := 2
## The long waits go at this many times real time (`PhysicsTicks`): each tick is that much longer.
const WAIT_SCALE := 3.0
## The bus script, so a recording bus of the suite's own is the class a manager takes.
const _BUS := preload("res://src/autoload/event_bus.gd")

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	await _test_a_conversation_locks_her_and_releases(t)
	await _test_a_conversation_prices_by_the_babys_state(t)
	await _test_a_conversation_only_starts_inside_detain_radius(t)
	await _test_a_conversation_happens_once_per_instance(t)
	await _test_a_mother_streamed_out_after_her_chat_does_not_come_back(t)


## A manager over a bare map and a run of its own, set up as the escape's building is
## (`EventSurroundings.on()`, then `EventManager.setup()`), and in the tree: its own physics tick
## hands every instance where she is and starts the hold. Added to the tree before the stroller,
## so on every tick it runs first. `_free_manager()` frees it.
func _chat_manager(t: TestRunner) -> EventManager:
	var run := RunState.new()
	run.start_run(RUN_SEED)
	# Open ground, so no wall keeps a field from her (`ExcitementSource.contribution_at()`).
	var map := WorldMap.open_ground()
	# The world the events are drawn in, as the city and the building hand theirs: the layer a
	# spawned event is added to (`WorldContext.add_entity()`).
	var holder := WorldContext.new()
	t.add_child(holder)
	var manager := EventManager.new(Shipped.rows(), EventSurroundings.new()
			.on(map).drawn_in(holder))
	manager.setup(run)
	t.add_child(manager)
	return manager

func _free_manager(manager: EventManager) -> void:
	var holder := manager.world.drawn_in()
	manager.free()
	holder.free()

## Frees a rig whatever state its checks left it in: the manager first, so that no tick is left to
## act on a mother who is still mid-conversation (or a hold a failed check never let start), then
## the mother and her. A check that failed then reports as a FAIL, rather than the engine aborting
## inside a `free()` before any line prints.
func _free_the_cast(manager: EventManager, mother: EventInstance, stroller: Stroller) -> void:
	_free_manager(manager)
	if is_instance_valid(mother):
		mother.free()
	if is_instance_valid(stroller):
		stroller.free()

## A bare `Stroller`, in the tree so `_ready()` has run, its `@onready` camera lookup resolves and
## her own physics runs (the lock is run down on her tick).
func _chat_stroller(t: TestRunner) -> Stroller:
	var stroller := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	stroller.add_child(camera)
	t.add_child(stroller)
	return stroller

func _test_a_conversation_locks_her_and_releases(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("chatting_mother")
	var at := Vector2(2000.0, 2000.0)
	var path := PackedVector2Array([at, at + Vector2(256.0, 0.0)])
	var manager := _chat_manager(t)
	var mother := manager.spawn_extra(def, at, path)
	mother.set_process(false)
	var stroller := _chat_stroller(t)
	manager.use_player(stroller)

	stroller.global_position = at
	stroller.velocity = Vector2(Tuning.WALK_SPEED, 0.0)
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(stroller.is_detained(), "entering detain_distance() locks her input")
	t.check(mother.is_chatting(), "and starts the instance's one conversation")

	# Read off `velocity` rather than `global_position`: this rig has no collision shape for
	# `move_and_slide()` to test motion against, and the mechanism under test is entirely in
	# `_physics_process` deciding what `input_dir` is, which `velocity` shows directly.
	Input.action_press("move_right")
	await PhysicsTicks.pass_ticks(t, 10)
	t.close_to(stroller.velocity.length(), 0.0,
			"holding a direction through the lock runs velocity out through friction, not held "
			+ "at speed", 1.0)

	# Up to 0.2s short of the lock's end, the 11 ticks above counted.
	var spent := 11.0 / Engine.physics_ticks_per_second
	await PhysicsTicks.pass_ticks(t, PhysicsTicks.ticks_for(def.detains_for() - spent - 0.2, WAIT_SCALE),
			Callable(), WAIT_SCALE)
	t.check(stroller.is_detained(), "still locked a few frames before detains_for() is up")
	t.close_to(stroller.velocity.length(), 0.0, "and stays at rest for the whole lock", 1.0)

	await PhysicsTicks.pass_ticks(t, 4, Callable(), WAIT_SCALE)
	Input.action_release("move_right")
	t.check(not stroller.is_detained(), "and releases once detains_for() has run")
	t.check(stroller.velocity.length() > 10.0,
			"and the same held key moves her again the instant it does")
	_free_the_cast(manager, mother, stroller)

func _test_a_conversation_prices_by_the_babys_state(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("chatting_mother")
	var at := Vector2(3000.0, 3000.0)
	var path := PackedVector2Array([at, at + Vector2(256.0, 0.0)])

	for awake: bool in [true, false]:
		# A bare world handed the hand-built manager: the same answer `City` gives for real
		# (`WorldContext.excitement_sources_at()`), with no generated city to pull in.
		var world := WorldContext.new()
		t.add_child(world)
		var manager := _chat_manager(t)
		var stroller := Stroller.new()
		var camera := Camera2D.new()
		camera.name = "Camera2D"
		camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
		stroller.add_child(camera)
		var baby := Baby.new()
		# Named explicitly: `Stroller`'s own `@onready var _baby := get_node_or_null("Baby")`
		# needs the child present under that exact name before `Stroller._ready()` runs, and a
		# bare `Baby.new()` cannot be relied on to default to it.
		baby.name = "Baby"
		stroller.add_child(baby)
		baby.set_world(world)
		baby.use_bus(EventBus)
		t.add_child(stroller)

		var mother := manager.spawn_extra(def, at, path)
		mother.set_process(false)
		var sets: Array[ExcitementSources] = [manager.excitement_sources()]
		world.use_excitement_sources(sets)
		manager.use_player(stroller)
		# Beside her and not on her: she stops her from there, and a walk into her once she has talked is
		# a bump of its own (`EventBump`).
		stroller.global_position = at + Vector2(0.0, 2.0 * Tuning.BUMP_CLEAR_RADIUS)

		if not awake:
			baby.force_sleep()
		var starting_excitement := baby.excitement_level()

		await PhysicsTicks.pass_ticks(t, 1)
		t.check(stroller.is_detained(), "a capture starts whether she is awake or asleep")

		await PhysicsTicks.pass_ticks(t, PhysicsTicks.ticks_for(def.detains_for(), WAIT_SCALE) + 2,
				Callable(), WAIT_SCALE)

		if awake:
			t.close_to(baby.excitement_level(), starting_excitement + Tuning.CHAT_EXCITEMENT,
					"an awake conversation adds %.0f points" % Tuning.CHAT_EXCITEMENT, 2.0)
			# Playtest 38, finding 4: "there is also no real fade from yellow to red (eg when
			# standing next to the other baby lady". Holding this first is what tells the ramp's own
			# shape (the colour the halo tells a rim) apart from an attribution bug: the chat's flat
			# rate does reach `contribution_at()` inside her field and land on the mother's own
			# `landed()`, past `Tuning.EXPECTED_IMPACT_POINTS`'s own midpoint, so a dull colour on
			# screen would have been the ramp and not the meter.
			t.close_to(mother.source().landed(), Tuning.CHAT_EXCITEMENT,
					"and the mother's own landed() carries the same points, which is what " +
					"the halo's colour reads", 2.0)
		else:
			t.close_to(baby.excitement_level(), starting_excitement,
					"asleep, the same conversation is a pure time loss: the meter does not move",
					0.5)
			t.close_to(baby.sleepiness_level(), 100.0, "and sleepiness stays pinned at 100 asleep", 0.01)

		stroller.free()
		world.free()
		_free_manager(manager)

## `chatting_mother`'s capture reaches *past* `Tuning.TILE_SIZE` (32px), the spacing between the
## two lanes of a pavement the row used to be tucked under — see
## `EventCatalogue._chatting_mother`, "the far-lane rule is overturned". So the far lane catches
## her, and this checks both halves of that geometry: the far lane triggers, and a point just
## outside `EventDef.detain_distance()` but still inside inner radius does not — the ambient
## field reaches her there and only the conversation must not. She paces, so she carries no body
## and her reach is measured from her own centre.
func _test_a_conversation_only_starts_inside_detain_radius(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("chatting_mother")
	var at := Vector2(4000.0, 4000.0)
	var path := PackedVector2Array([at, at + Vector2(256.0, 0.0)])

	var far_manager := _chat_manager(t)
	var far_lane := far_manager.spawn_extra(def, at, path)
	far_lane.set_process(false)
	var far_stroller := _chat_stroller(t)
	far_manager.use_player(far_stroller)
	far_stroller.global_position = at + Vector2(0.0, Tuning.TILE_SIZE)
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(far_stroller.is_detained(),
			"the far lane of a two-tile pavement now starts a conversation too")
	far_stroller.free()
	_free_manager(far_manager)

	var manager := _chat_manager(t)
	var mother := manager.spawn_extra(def, at, path)
	mother.set_process(false)
	var stroller := _chat_stroller(t)
	manager.use_player(stroller)

	# Just outside the capture and well inside inner radius: the ambient field still reaches her
	# and only the conversation must not.
	t.check(def.detain_distance() < def.core_within(),
			"there is ground outside her capture and inside her field to stand on (%.1f < %.1f)"
			% [def.detain_distance(), def.core_within()])
	stroller.global_position = at + Vector2(0.0, def.detain_distance() + 0.5)
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(not stroller.is_detained(),
			"just outside the capture, no conversation starts")
	t.check(not mother.is_chatting() and not mother.has_chatted(),
			"and the instance is untouched by it")
	_free_the_cast(manager, mother, stroller)

## **A conversation happens once an instance**, and the page hears the one hold once, by its row,
## on the bus the manager was handed (`player_detained`, which `VisitCounter` counts as `chat`).
func _test_a_conversation_happens_once_per_instance(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("chatting_mother")
	var at := Vector2(5000.0, 5000.0)
	var path := PackedVector2Array([at, at + Vector2(256.0, 0.0)])
	var manager := _chat_manager(t)
	var bus: _BUS = _BUS.new()
	var detained: Array[String] = []
	bus.player_detained.connect(func(id: String) -> void: detained.append(id))
	manager.use_bus(bus)
	var mother := manager.spawn_extra(def, at, path)
	mother.set_process(false)
	var stroller := _chat_stroller(t)
	manager.use_player(stroller)
	stroller.global_position = at

	await PhysicsTicks.pass_ticks(t, 1)
	t.check(mother.is_chatting(), "the first approach starts the conversation")

	# Her own ticks run the lock down; the conversation ends on the manager's, with her still
	# standing inside its reach.
	await PhysicsTicks.pass_ticks(t, PhysicsTicks.ticks_for(def.detains_for() + 0.1, WAIT_SCALE),
			Callable(), WAIT_SCALE)
	t.check(mother.has_chatted() and not mother.is_chatting() and mother.is_on_its_way_out(),
			"it ends, and she is spent as a detainer — see 'departs like dog_walker'")
	t.check(not stroller.is_detained(), "and the lock from the first approach has run down")

	stroller.global_position = mother.global_position
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(not stroller.is_detained(), "a second approach to the same instance never re-triggers (the once-only rule: it is "
			+ "spent and leaving, which stops it as much as the has_chatted() gate does)")
	var once: Array[String] = ["chatting_mother"]
	t.check(detained == once,
			"and the one hold is told on the manager's bus once, by its row (%s)" % [detained])
	_free_the_cast(manager, mother, stroller)
	bus.free()

## **No second conversation across streaming**: a conversation ends with her leaving
## (`EventInstance._be_done()`), and a plan streamed out while its instance is leaving is spent
## (`EventStreaming.stream_out()`), so walking away past the stream radius and back brings no second
## mother to stop her. Driven through the manager's own streaming on a plan the way a scene's
## recipe hands the day its plans (`EventManager.start_recipe()`), with her ticks streaming around
## her as a day's do.
func _test_a_mother_streamed_out_after_her_chat_does_not_come_back(t: TestRunner) -> void:
	var def := Shipped.rows().by_id("chatting_mother")
	var at := Vector2(5000.0, 5000.0)
	var path := PackedVector2Array([at, at + Vector2(256.0, 0.0)])
	var manager := _chat_manager(t)
	var stroller := _chat_stroller(t)
	manager.use_player(stroller)
	stroller.global_position = at
	var plan := EventPlan.new(def, at, path)
	manager.start_recipe([plan] as Array[EventPlan], DaySpec.for_day(1), 1, at)
	await PhysicsTicks.pass_ticks(t, 1)
	var mother := manager.event_of(plan)
	t.check(mother != null, "she is streamed in where the day planned her")
	if not mother:
		stroller.free()
		_free_manager(manager)
		return
	t.check(mother.is_chatting(), "the first approach starts the conversation")
	await PhysicsTicks.pass_ticks(t, PhysicsTicks.ticks_for(def.detains_for() + 0.1, WAIT_SCALE),
			Callable(), WAIT_SCALE)
	t.check(mother.is_on_its_way_out(), "it ends with her leaving")
	var far := at + Vector2(Tuning.EVENT_STREAM_RADIUS + Tuning.EVENT_STREAM_HYSTERESIS
			+ Tuning.OUT_OF_SIGHT + 100.0, 0.0)
	stroller.global_position = far
	await PhysicsTicks.pass_ticks(t, 1)
	t.check(not plan.is_in_the_world() and plan.is_spent(),
			"walking off past the stream radius takes her away for good (live %s, spent %s)"
			% [plan.is_in_the_world(), plan.is_spent()])
	stroller.global_position = at
	await PhysicsTicks.pass_ticks(t, 2)
	t.check(not plan.is_in_the_world() and not stroller.is_detained(),
			"and walking back past her place brings no second conversation")
	stroller.free()
	_free_manager(manager)
