extends RefCounted
## **What she meets when she walks into each person an event draws**, one row after the other on open
## ground. Not a suite, it prints rather than asserts:
##
##     tools/test.sh probes/plush_badger_everybody_has_a_body.gd > out.txt
##     grep '^PERSON ' out.txt
##
## She walks east at the figure's middle for `SECONDS` from `FROM` px west of it, on real physics ticks;
## one who walks comes at her down the same line. `PERSON row moves ends_day bumps nearest got_to`: the
## contacts told on the bus, the nearest her middle came to his place, and how far past the place he was
## put she came. A row that ends the day is stood beside only by its catch, so it is listed and not walked
## into. It reads nothing that `main` has not, so the same file run there prints the table before.

const PEOPLE: Array[String] = ["neighbor", "homeless_yeller", "dog_walker", "schoolchildren",
		"street_chase", "chatting_mother", "busker", "leaf_blower", "poster_crew", "poster_crew_square",
		"cafe_tables", "market_stall", "food_cart", "construction", "repair_van", "protest",
		"checkpoint_post", "cyclist", "firefight", "alley_robbery", "door_guard", "masked_pursuer"]
const STROLLER_SCENE := preload("res://scenes/player/stroller.tscn")
const FROM := 110.0
const SECONDS := 4.0
const AT := Vector2(3000.0, 3000.0)

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	for id in PEOPLE:
		await _walk_into(t, id)
	t.check(true, "printed")

func _walk_into(t: TestRunner, id: String) -> void:
	var def := Shipped.rows().by_id(id)
	if def.ends_the_day():
		print("PERSON %s %s true - - -" % [id, def.moves()])
		return
	var run := RunState.new()
	run.start_run(2)
	var holder := WorldContext.new()
	t.add_child(holder)
	var manager := EventManager.new(Shipped.rows(), EventSurroundings.new()
			.on(WorldMap.open_ground()).drawn_in(holder))
	manager.setup(run)
	manager.use_bus(EventBus)
	t.add_child(manager)
	var way := PackedVector2Array([AT, AT + Vector2(-2000.0, 0.0)]) if def.moves() else PackedVector2Array()
	var figure := manager.spawn_extra(def, AT, way)
	var her: Stroller = STROLLER_SCENE.instantiate()
	t.add_child(her)
	her.global_position = AT - Vector2(FROM, 0.0)
	manager.use_player(her)
	var bumps := [0]
	var bumped := func(_at: Vector2) -> void: bumps[0] += 1
	EventBus.crowd_bumped.connect(bumped)
	var nearest := [INF]
	Input.action_press("move_right")
	await PhysicsTicks.pass_ticks(t, PhysicsTicks.ticks_for(SECONDS + def.detains_for()), func(_tick: Variant) -> void:
		if is_instance_valid(figure):
			nearest[0] = minf(nearest[0], figure.global_position.distance_to(her.global_position)))
	Input.action_release("move_right")
	EventBus.crowd_bumped.disconnect(bumped)
	print("PERSON %s %s false %d %.1f %.0f" % [id, def.moves(), bumps[0], nearest[0],
			her.global_position.x - AT.x])
	manager.free()
	holder.free()
	her.free()
