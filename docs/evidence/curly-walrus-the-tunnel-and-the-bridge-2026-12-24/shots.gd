extends RefCounted
## Lays the pictures of the tunnel, the bridge and the city's edge into the running game, in the place of what it draws there today, and takes
## stills and clips. It is copied to `tests/probes/` for a run and is no suite; the README beside it has the command.
## `PICTURES` is the folder of the pictures, `SHOTS` the one the captures go to, `NAMED` what their names begin with, `ARGS` the game's own
## flags for the run, `ONLY` one place, `SIGN` set lays the sign on the portal, `CLIP` how many pictures of a clip are taken there (one every third tick, 50 ms).

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
## Where she stands: the end of the city, from the middle of the road at the map's edge, and the way she looks.
const PLACES := {
	"tunnel": ["north", Vector2(-104, 34), Vector2.UP, 0.0],
	"tunnel_far": ["north", Vector2(-104, 20), Vector2.UP, -121.0],
	"tunnel_road": ["north", Vector2(-104, 52), Vector2.UP, -60.0],
	"mountain": ["north", Vector2(-620, 40), Vector2.UP, -70.0],
	"bridge": ["south", Vector2(-104, -24), Vector2.DOWN, 50.0],
	"bridge_far": ["south", Vector2(-104, -16), Vector2.DOWN, 77.0],
	"sea_wall": ["south", Vector2(-350, -24), Vector2.DOWN, 20.0],
	"fence_east": ["east", Vector2(-46, 40), Vector2.RIGHT, 0.0],
}

var _city: City
var _her: Stroller
var _table: Dictionary
var _pictures := OS.get_environment("PICTURES")

func run(t: TestRunner) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(4242))
	var args: Array[String] = ["--seed", "4242", "--player-view", "--no-title", "--no-focus-pause", "--invincible"]
	for word in OS.get_environment("ARGS").split(" ", false):
		args.append(word)
	var booted: Boot.Booted = await seat.boot(t, "user://curly_walrus_ways_out.json", args)
	_city = Boot.city(booted.main)
	_her = Boot.player(booted.main)
	_table = JSON.parse_string(FileAccess.get_file_as_string(_pictures + "/things.json"))
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	_her.set_physics_process(false)
	_lay_the_edge()
	for place: String in PLACES:
		if OS.get_environment("ONLY") in ["", place]:
			await _take(t, place)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _take(t: TestRunner, place: String) -> void:
	var spot: Array = PLACES[place]
	var from := {"north": _city.tunnel_world_position(), "south": _city.bridge_world_position(),
		"east": Vector2(_city.map().world_size().x, 900)}
	var at: Vector2 = from[spot[0]] + spot[1]
	_her.reset_at(at, spot[2])
	_her.set_physics_process(OS.get_environment("CLIP") != "")
	var camera := _her.camera()
	await _pass(t, 200)
	camera.offset = Vector2(0.0, spot[3])
	_hide_the_old(at)
	await _pass(t, 6)
	var many := int(OS.get_environment("CLIP"))
	for number in maxi(many, 1):
		_hide_the_old(at)
		await RenderingServer.frame_post_draw
		var named := "%s-%s" % [OS.get_environment("NAMED"), place]
		t.get_viewport().get_texture().get_image().save_png("%s/%s%s.png" % [OS.get_environment("SHOTS"), named, "-%03d" % number if many else ""])
		await _pass(t, 3)
	print("SHOT ", place, " at ", at, " she ", _her.global_position)

## Whatever still has an old drawing is taken off near her, with her thoughts, which would lie over what is shown.
func _hide_the_old(at: Vector2) -> void:
	for bubble: Node in _her.get_tree().root.find_children("*", "ThoughtBubble", true, false):
		(bubble as CanvasItem).visible = false
	var events := RunCity.events(_city)
	for plan: EventPlan in events.plans():
		if plan.is_placed() and plan.placed_at().distance_to(at) < 1100.0:
			plan.spend()
	for one: EventInstance in events.instances().duplicate():
		if one.global_position.distance_to(at) < 1100.0:
			events.retire(one)
	for splash: Node in _city.find_children("*", "SeaWallSplash", true, false):
		DrawLayer.draw_on(splash as CanvasItem, DrawLayer.Layer.DOORS)
	for old: String in ["QuayRail", "QuayLantern"]:
		for one: Node in _city.find_children("*", old, true, false):
			(one as CanvasItem).visible = false

func _lay_the_edge() -> void:
	for old: Node in _city.find_children("*", "CityEdge", true, false):
		(old as CanvasItem).visible = false
	var north := _city.tunnel_world_position()
	var south := _city.bridge_world_position()
	var world := _city.map().world_size()
	for k in range(-4, 5):
		if k != 0:
			_lay("mountain", north + Vector2(640.0 * k, 0.0), DrawLayer.Layer.BUILDINGS)
	_lay("tunnel_inside", north, DrawLayer.Layer.BUILDINGS)
	_lay("tunnel_front", north, -1)
	var dusk := OS.get_environment("ARGS").contains("daylight")
	var power := not OS.get_environment("ARGS").contains("escape")  # on the last night every light is out
	_lay("tunnel_dark" if power else "tunnel_dark_off", north, DrawLayer.Layer.OVERHEAD)
	_lay("tunnel_lamps" if power else "tunnel_lamps_off", north, DrawLayer.Layer.OVERHEAD, power)
	_lay("tunnel_over", north, DrawLayer.Layer.OVERHEAD)
	if OS.get_environment("SIGN") != "":
		_lay("tunnel_sign", north, DrawLayer.Layer.OVERHEAD)
	if dusk:
		_lay("tunnel_glow", north, DrawLayer.Layer.OVERHEAD, true)
	for k in 5:
		_lay("bridge_deck", south + Vector2(0.0, 256.0 * k), DrawLayer.Layer.GROUND_MARKS)
	_lay("bridge_shadow", south, DrawLayer.Layer.GROUND_LIGHT, false, Palette.SHADOW)
	_lay("bridge_landing", south, -1)
	_lay("bridge_over", south, DrawLayer.Layer.OVERHEAD)
	var x := 0.0
	while x < world.x:
		_lay("sea_wall", Vector2(x, world.y), DrawLayer.Layer.BUILDINGS)
		x += 320.0
	x = 0.0
	while x < world.x:
		if absf(x + 32.0 - south.x) > 150.0:
			_lay("quay_rail", Vector2(x, world.y + 4.5), -1)
		x += 64.0
	if dusk:
		_lay("bridge_glow", south, -1, true)
	for prop: Node in _city.find_children("*", "QuayLantern", true, false):
		if true:
			_lay("quay_lantern_lit" if dusk else "quay_lantern", Vector2((prop as Node2D).global_position.x, world.y + 5.0), -1)
	for k in 40:
		_lay("fence", Vector2(-16.0, 64.0 * (k + 1)), -1)
		_lay("fence", Vector2(world.x + 16.0, 64.0 * (k + 1)), -1, false, Color.WHITE, true)

## Lays one picture with its ground point at `at`, in the layer it belongs to, or among whoever walks where that is -1.
func _lay(named: String, at: Vector2, layer: int, unshaded := false, color := Color.WHITE, turned := false) -> void:
	var path := "%s/%s.png" % [_pictures, named]
	if not FileAccess.file_exists(path):
		return
	var sprite := Sprite2D.new()
	sprite.centered = false
	sprite.texture = ImageTexture.create_from_image(Image.load_from_file(path))
	var foot: Array = _table[named]["foot"]
	sprite.offset = -Vector2(foot[0], foot[1])
	if turned:
		sprite.offset.x = foot[0] - sprite.texture.get_size().x
		sprite.flip_h = true
	sprite.position = at
	sprite.modulate = color
	if unshaded:
		var plain := CanvasItemMaterial.new()
		plain.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		sprite.material = plain
	_her.get_parent().add_child(sprite)
	if layer >= 0:
		DrawLayer.draw_on(sprite, layer)

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame
