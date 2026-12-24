extends RefCounted
## Takes stills and clips of the two ways out of the city and of its edge in the running game. It is copied to `tests/probes/` for a run
## and is no suite; the README beside it has the command. `SHOTS` is the folder the captures go to, `NAMED` what their names begin with, `ARGS`
## the game's own flags for the run, `ONLY` the places, by name with a comma between, `CLIP` how many pictures of a clip are taken there (one
## every third tick, 50 ms). Near her the day's events are taken off, since some still have an old drawing.

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
## Where she stands: the edge of the city she is at, her place from the middle of the road there (or from the corner or the side), the way she
## looks, how far the camera is led that way at the least, and the way she walks while a clip is taken.
const PLACES := {
	"tunnel": ["north", Vector2(-104, 34), Vector2.UP, 0.0, Vector2.ZERO],
	"tunnel_far": ["north", Vector2(-104, 20), Vector2.UP, -121.0, Vector2.ZERO],
	"mountain": ["north", Vector2(-620, 40), Vector2.UP, -70.0, Vector2.ZERO],
	"along_the_mountain": ["north", Vector2(-900, 40), Vector2.RIGHT, -60.0, Vector2.RIGHT],
	"bridge": ["south", Vector2(-104, -24), Vector2.DOWN, 0.0, Vector2.ZERO],
	"bridge_far": ["south", Vector2(-104, -16), Vector2.DOWN, 77.0, Vector2.ZERO],
	"sea_wall": ["south", Vector2(-350, -24), Vector2.DOWN, 20.0, Vector2.ZERO],
	"along_the_quay": ["south", Vector2(-760, -24), Vector2.RIGHT, 30.0, Vector2.RIGHT],
	"fence_east": ["east", Vector2(-46, 0), Vector2.RIGHT, 0.0, Vector2.ZERO],
	"fence_west": ["west", Vector2(46, 0), Vector2.LEFT, 0.0, Vector2.ZERO],
	"corner_nw": ["nw", Vector2(40, 40), Vector2.LEFT, 0.0, Vector2.ZERO],
	"corner_ne": ["ne", Vector2(-40, 40), Vector2.RIGHT, 0.0, Vector2.ZERO],
	"corner_sw": ["sw", Vector2(40, -30), Vector2.LEFT, 0.0, Vector2.ZERO],
	"corner_se": ["se", Vector2(-40, -30), Vector2.RIGHT, 0.0, Vector2.ZERO],
	"out_by_the_tunnel": ["north", Vector2(0, 60), Vector2.UP, 0.0, Vector2.UP],
	"out_by_the_bridge": ["south", Vector2(0, -60), Vector2.DOWN, 0.0, Vector2.DOWN],
	"last_of_the_tunnel": ["north", Vector2(0, -64), Vector2.UP, -121.0, Vector2.ZERO],
	"last_of_the_bridge": ["south", Vector2(0, 1280), Vector2.DOWN, 77.0, Vector2.ZERO],
}

var _city: City
var _her: Stroller

func run(t: TestRunner) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(4242))
	var args: Array[String] = ["--seed", "4242", "--player-view", "--no-title", "--no-focus-pause", "--invincible"]
	for word in OS.get_environment("ARGS").split(" ", false):
		args.append(word)
	var booted: Boot.Booted = await seat.boot(t, "user://curly_walrus_ways_out.json", args)
	_city = Boot.city(booted.main)
	_her = Boot.player(booted.main)
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	var only := OS.get_environment("ONLY").split(",", false)
	for place: String in PLACES:
		if place in only:
			await _take(t, place)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _take(t: TestRunner, place: String) -> void:
	var spot: Array = PLACES[place]
	var world := _city.map().world_size()
	var from := {"north": _city.tunnel_world_position(), "south": _city.bridge_world_position(), "east": Vector2(world.x, 900), "west": Vector2(0, 900),
		"nw": Vector2.ZERO, "ne": Vector2(world.x, 0), "sw": Vector2(0, world.y), "se": world}
	var at: Vector2 = from[spot[0]] + spot[1]
	var many := int(OS.get_environment("CLIP"))
	var walks: Vector2 = spot[4]
	_her.set_physics_process(false)
	_her.reset_at(at, spot[2])
	await _pass(t, 200)
	_clear_the_street(at)
	_her.camera().offset = Vector2(0.0, spot[3])
	_her.set_physics_process(many > 0)
	if place.begins_with("out_by"):  # the escape waits for her first step behind its brief; from the threshold the game walks her on itself
		t.get_tree().paused = false
	if many > 0 and walks != Vector2.ZERO:
		_her.lead(walks, Tuning.WALK_SPEED)
	await _pass(t, 6)
	for number in maxi(many, 1):
		_clear_the_street(at)
		await RenderingServer.frame_post_draw
		var named := "%s-%s" % [OS.get_environment("NAMED"), place]
		t.get_viewport().get_texture().get_image().save_png("%s/%s%s.png" % [OS.get_environment("SHOTS"), named, "-%03d" % number if many else ""])
		await _pass(t, 3)
	print("SHOT ", place, " at ", at, " she ", _her.global_position)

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
