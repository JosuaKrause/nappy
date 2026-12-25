extends RefCounted
## Takes the stills of her marks and a caret at the tunnel's mouth, and of the wet sea wall, in the running game. It is copied to
## `tests/probes/` for a run and is no suite; the README beside it has the command. `SHOTS` is the folder the captures go to. Her
## thought and her exclamation mark are put up by the probe through the methods the game puts them up with, and the man at the
## mouth is a firefight stood there by hand. The exclamation mark flashes, so several frames are taken of it.

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")

var _city: City
var _her: Stroller
var _atlas := AtlasLibrary.new()

func run(t: TestRunner) -> void:
	for group in ThoughtBubble.GROUPS:
		_atlas.acquire(group)
	_atlas.acquire(&"events")
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(4242))
	var args: Array[String] = ["--seed", "4242", "--day", "3", "--player-view", "--no-title", "--no-focus-pause",
			"--invincible"]
	var booted: Boot.Booted = await seat.boot(t, "user://curly_walrus_marks.json", args)
	_city = Boot.city(booted.main)
	_her = Boot.player(booted.main)
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	await _at_the_mouth(t)
	await _the_wet_wall(t)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _seat_her(t: TestRunner, at: Vector2, way: Vector2, lead: float) -> void:
	_her.set_physics_process(false)
	_her.reset_at(at, way)
	await _pass(t, 200)
	_clear_the_street(at)
	_her.camera().offset = Vector2(0.0, lead)
	await _pass(t, 4)

func _bubble() -> ThoughtBubble:
	return _her.get_tree().root.find_children("*", "ThoughtBubble", true, false)[0] as ThoughtBubble

func _think() -> void:
	_bubble().visible = true
	_bubble().put_up(HintPictures.new(_atlas).of(HintKind.Kind.CHALK_MARK, ThoughtPicture.new()), HintSign.new())

## One tick with her warned, or with a thought, drawn.
func _tick(t: TestRunner, warned: bool, thinking: bool) -> void:
	if warned:
		_her.warn(Stroller.Alert.NOW, 5.0, &"probe")
	if thinking:
		_think()
	await t.get_tree().physics_frame
	if thinking:
		_think()
	await RenderingServer.frame_post_draw

## She stands at the wall west of the mouth, as near the edge as she gets: first with a thought, then warned, with a firefight
## beside her there.
func _at_the_mouth(t: TestRunner) -> void:
	var mouth := _city.tunnel_world_position()
	await _seat_her(t, mouth + Vector2(-104.0, 14.5), Vector2.UP, 0.0)
	_her.set_physics_process(true)
	for watch: Node in t.get_tree().root.find_children("*", "HintWatch", true, false):
		watch.process_mode = Node.PROCESS_MODE_DISABLED
	for tick in 20:
		await _tick(t, false, true)
	_save(t, "thought")
	_bubble().take_down()
	var where := WhereSheIs.nowhere()
	var soldiers := EventInstance.new()
	soldiers.setup(Shipped.rows().by_id("firefight"), mouth + Vector2(-128.0, 15.0), PackedVector2Array(), Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).on(_city.map()).drawn_from(_atlas).drawn_in(_city).hearing(where))
	_city.add_entity(soldiers)
	for tick in 90:
		where.tell(_her.global_position)
		soldiers.step(1.0 / 60.0)
		await _tick(t, true, false)
	for frame in 12:
		where.tell(_her.global_position)
		soldiers.step(1.0 / 60.0)
		await _tick(t, true, false)
		_save(t, "mark-and-caret-%02d" % frame)
	soldiers.free()

## The sea wall every half second for eight seconds, so the dark the water leaves on it is seen.
func _the_wet_wall(t: TestRunner) -> void:
	var shore := _city.bridge_world_position()
	await _seat_her(t, shore + Vector2(-350.0, -24.0), Vector2.DOWN, 20.0)
	for number in 16:
		_clear_the_street(shore)
		await RenderingServer.frame_post_draw
		_save(t, "wet-%02d" % number)
		await _pass(t, 30)

func _save(t: TestRunner, named: String) -> void:
	t.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("SHOTS"), named])

func _clear_the_street(at: Vector2) -> void:
	for bubble: Node in _her.get_tree().root.find_children("*", "ThoughtBubble", true, false):
		(bubble as CanvasItem).visible = false
	var events := RunCity.events(_city)
	for plan: EventPlan in events.plans():
		if plan.is_placed() and plan.placed_at().distance_to(at) < 1300.0:
			plan.spend()
	for one: EventInstance in events.instances().duplicate():
		if one.global_position.distance_to(at) < 1300.0:
			events.retire(one)

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame
