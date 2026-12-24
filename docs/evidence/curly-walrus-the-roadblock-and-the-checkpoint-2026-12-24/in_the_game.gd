extends RefCounted
## Captures the roadblocks and the checkpoints a day of the running game stands on its streets, with nothing laid in: she is put beside
## each and the picture is taken. The crowd and the drawn street trees are taken off. Copied to `tests/probes/` for a run, and
## no suite; the README beside it has the command. `SHOTS` is the folder the captures go to, `DAY` and `SEED` say which day, `ONLY`
## one kind (`Row/up`), `EACH` how many of a kind, `BOOM=1` takes the boom of each checkpoint going up and down too.

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const TICKS_A_PICTURE := 3
const KINDS: Array[String] = ["roadblock", "closing_roadblock", "checkpoint_gate"]

var _her: Stroller
var _events: EventManager
var _shots := OS.get_environment("SHOTS")

func run(t: TestRunner) -> void:
	var its_seed := int(OS.get_environment("SEED"))
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(its_seed))
	var booted: Boot.Booted = await seat.boot(t, "user://curly_walrus_kit.json",
			["--seed", str(its_seed), "--day", OS.get_environment("DAY"), "--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	var city := Boot.city(booted.main)
	_her = Boot.player(booted.main)
	_events = RunCity.events(city)
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	_her.set_physics_process(false)
	var taken := {}
	for plan: EventPlan in _events.plans():
		var stance := BodyStance.of_plan(city.map(), plan)
		var id := plan.row_id()
		if id not in KINDS:
			continue
		var up := EventPictures.gate_runs_north_south(plan.faces()) if id == "checkpoint_gate" else not stance.lies_vertically()
		var kind := "%s-%s-%s" % [id, plan.row().body().spans(), "up" if up else "across"]
		if OS.get_environment("ONLY") not in ["", kind] or int(taken.get(kind, 0)) >= maxi(1, int(OS.get_environment("EACH"))):
			continue
		taken[kind] = int(taken.get(kind, 0)) + 1
		await _take(t, city, "%s-%d" % [kind, taken[kind]], stance.center(), up, plan.gate())
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _take(t: TestRunner, city: City, named: String, at: Vector2, up: bool, gate: GateState) -> void:
	var beside := Vector2(0.0, 95.0) if up else Vector2(-95.0, 0.0)
	if OS.get_environment("BOOM") != "":
		beside *= 0.7
	_her.reset_at(at + beside, Vector2.UP if up else Vector2.RIGHT)
	await _pass(t, 90)
	RunCity.crowd(city).clear()
	RunCity.crowd(city).set_gates([] as Array[GateState])  # the crowd lowers every boom no car waits at
	for tree in city.props():
		tree.visible = false
	print("SHOT %s at %s" % [named, at])
	await _save(t, named)
	if OS.get_environment("BOOM") == "" or gate == null:
		return
	for n in 32:
		gate.set_boom_up(n >= 4 and n < 18)
		await _pass(t, TICKS_A_PICTURE)
		await _save(t, "%s-boom-%02d" % [named, n])

func _save(t: TestRunner, named: String) -> void:
	for bubble: Node in t.get_tree().root.find_children("*", "ThoughtBubble", true, false):
		(bubble as CanvasItem).visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, named])

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame
