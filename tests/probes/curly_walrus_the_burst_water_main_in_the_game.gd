extends RefCounted
## Evidence probe for the burst water main (`StreetLoop`): the real game booted on a day, and on a street of each of the four
## kinds the seal the day itself put there, with her beside it. `DAYLIGHT` is the share of the day's light and `LIGHT` what the names of the pictures say of it.
## Prints what its pages take in memory.
##
## Not a suite: it draws rather than asserts. `SHOTS` is the folder the captures go to, `ONLY` one place, `CLIP` how many
## pictures of 50 ms to take, `<place><light>-<number>.png`.
## With `PRESSED=1` she walks at the thing by her own keys until it stops her, `<place>-pressed<light>-<number>.png`, and how far from
## its middle that is gets printed.
## `ROW=works_fence` asks for the fence round street works in the main's place, which stands on the paved streets alone.
## `ON_SEED` is the city (4242), `ON_DAY` the day (1), and `NTH` takes a later main of that kind than the first. The street trees, the people, the cars and
## every other event are taken off the streets, so that nothing stands beside it that is still drawn the old way; `FULL=1` leaves
## them, and counts the draw calls again with the people and the cars hidden, with the trees hidden and with both.
##
##     SHOTS=<folder> LIGHT=-dusk DAYLIGHT=0.05 godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/curly_walrus_the_burst_water_main_in_the_game.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const DAY := 1
const TICKS_A_PICTURE := 3
const PAGES: Array[StringName] = [
	&"burst_water_main_across", &"burst_water_main_up", &"burst_water_main_paved_across",
	&"burst_water_main_paved_up", &"burst_water_main_still",
]
## Where she stands: how far from the end of the thing's ground along the street, and from the middle of the street, in px.
const STAND := {
	"across-upper": Vector2(51.0, -76.0), "across-lower": Vector2(51.0, 76.0),
	"up": Vector2(40.0, 100.0), "up-from-above": Vector2(40.0, -100.0),
	"paved-across-upper": Vector2(51.0, -76.0), "paved-across-lower": Vector2(51.0, 76.0),
	"paved-up": Vector2(40.0, 60.0), "paved-up-from-above": Vector2(40.0, -60.0),
}

var _row := "burst_water_main"
var _city: City
var _her: Stroller
var _shots: String

func run(t: TestRunner) -> void:
	_shots = OS.get_environment("SHOTS")
	if OS.has_environment("ROW"):
		_row = OS.get_environment("ROW")
	var day := int(OS.get_environment("ON_DAY")) if OS.has_environment("ON_DAY") else DAY
	var city_seed := int(OS.get_environment("ON_SEED")) if OS.has_environment("ON_SEED") else 4242
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(city_seed))
	var booted: Boot.Booted = await seat.boot(t, "user://curly_walrus_the_burst_water_main.json",
			["--seed", str(city_seed), "--day", str(day), "--player-view", "--no-focus-pause", "--invincible"]
					+ (["--daylight", OS.get_environment("DAYLIGHT")] if OS.get_environment("DAYLIGHT") != "" else []))
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	_city = Boot.city(booted.main)
	_her = Boot.player(booted.main)
	for page in PAGES:
		var picture: Texture2D = load("res://assets/atlases/baked/%s.png" % page)
		var image := picture.get_image()
		print("PAGE %s %s format %d, %d bytes" % [page, picture.get_size(), image.get_format(), image.get_data().size()])
	print("PAGES on the card: %d bytes of textures in all" % int(RenderingServer.get_rendering_info(
			RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)))
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	_her.set_physics_process(false)
	_list_them()
	for place: String in STAND:
		if OS.get_environment("ONLY") in ["", place]:
			await _take(t, place)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

## Every main of the day, in the order `NTH` counts them in: its street, whether it is paved, what stands on both sides
## of it (a house or not), and where the trees' pits of its street are.
func _list_them() -> void:
	var map := _city.map()
	for plan in RunCity.events(_city).plans():
		if plan.row().id() != _row:
			continue
		var tile := map.world_to_tile(plan.body_at())
		var street := map.street_network().segment_containing(tile)
		var tiles := street.tile_rect()
		var beside: Array[String] = []
		for far: bool in [false, true]:
			var kinds := {}
			for n in (tiles.size.x if street.horizontal else tiles.size.y):
				var at := tiles.position + (Vector2i(n, tiles.size.y if far else -1) if street.horizontal
						else Vector2i(tiles.size.x if far else -1, n))
				kinds[GameEnums.TileType.keys()[map.tile_at(at)]] = true
			beside.append(",".join(kinds.keys()))
		var pits: Array[Vector2i] = []
		for pit in map.fixtures().nearest_first(Fixture.Kind.STREET_TREE, street.key(), plan.body_at()):
			pits.append(pit.tile() - tiles.position)
		print("MAIN %s at %s, up %s, paved %s, beside %s, pits %s, street %s" % [street.key(), plan.body_at(), not street.horizontal,
				map.street_kind_at(not street.horizontal, tile) == GameEnums.StreetKind.PEDESTRIAN, beside, pits,
				map.tile_rect_to_world(tiles)])

func _take(t: TestRunner, place: String) -> void:
	var paved := place.begins_with("paved")
	var vertical := place.trim_prefix("paved-").begins_with("up")
	var seal := _seal(vertical, paved)
	if seal == null:
		print("SHOT no seal on such a street: ", place)
		return
	var middle := seal.body_at()
	var side := 1.0 if place.ends_with("up") or not vertical else -1.0
	var stand: Vector2 = STAND[place]
	stand.x += StreetLoop.of(StringName(_row)).half_extents(vertical, 0.0).x
	_her.reset_at(middle + (Vector2(stand.y, side * stand.x) if vertical else Vector2(side * stand.x, stand.y)),
			Vector2(0.0, -side) if vertical else Vector2(-side, 0.0))
	await _pass(t, 90)
	if OS.get_environment("FULL") == "":
		RunCity.crowd(_city).clear()
		for other: EventInstance in RunCity.events(_city).instances().duplicate():
			if other.body_position().distance_to(middle) > 1.0:
				RunCity.events(_city).retire(other)
		for tree in _city.props():
			tree.visible = false
		await _pass(t, 10)
	if OS.get_environment("PRESSED") != "":
		await _walk_into_it(t, Vector2(0.0, -side) if vertical else Vector2(-side, 0.0))
		print("PRESSED %s: she is stopped %s from its middle" % [place, _her.global_position - middle])
		place += "-pressed"
	var stance := BodyStance.of_plan(_city.map(), seal)
	print("SHOT %s at %s, solid on %s, paved %s" % [place, middle, stance.parked_ground(), paved])
	await _count_the_draw_calls(t, middle)
	if OS.get_environment("FULL") != "":
		var crowd: Array[CanvasItem] = []
		crowd.assign(RunCity.crowd(_city).agents())
		var trees: Array[CanvasItem] = []
		trees.assign(_city.props())
		await _count_the_draw_calls(t, middle, "no people, no cars", crowd)
		await _count_the_draw_calls(t, middle, "no trees", trees)
		await _count_the_draw_calls(t, middle, "neither", crowd + trees)
	var light := OS.get_environment("LIGHT")
	for n in maxi(1, int(OS.get_environment("CLIP"))):
		await _save(t, "%s%s-%04d" % [place, light, n])
		await _pass(t, TICKS_A_PICTURE)

## Prints how many draw calls a picture takes with the thing in view and with it hidden, its shadow included, the game standing
## still between the two and `hidden` out of both.
func _count_the_draw_calls(t: TestRunner, middle: Vector2, what := "all", hidden: Array[CanvasItem] = []) -> void:
	var was_paused := t.get_tree().paused
	t.get_tree().paused = true
	var showed := hidden.filter(func(one: CanvasItem) -> bool: return one.visible)
	for one: CanvasItem in showed:
		one.visible = false
	var its: Array[CanvasItem] = []
	for event: EventInstance in RunCity.events(_city).instances():
		if event.body_position().distance_to(middle) <= 1.0:
			its.append(event)
			for node in event.get_parent().get_children():
				if (node is StreetLoopLook.Laid or node is SpreadLook.Slice) and (node as Node2D).global_position.distance_to(middle) < 200.0:
					its.append(node as CanvasItem)
	var calls: Array[int] = []
	for shown: bool in [true, false]:
		for one in its:
			one.modulate.a = 1.0 if shown else 0.0
			one.visible = shown
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		calls.append(int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
	for one in its:
		one.modulate.a = 1.0
		one.visible = true
	for one: CanvasItem in showed:
		one.visible = true
	t.get_tree().paused = was_paused
	await _pass(t, 2)
	print("CALLS (%s) %d with it, %d without it, %d nodes" % [what, calls[0], calls[1], its.size()])

## Walks her `way` by her own keys for a second and a half, which is longer than the way to what stops her.
func _walk_into_it(t: TestRunner, way: Vector2) -> void:
	var key := "move_left" if way.x < 0.0 else ("move_right" if way.x > 0.0 else ("move_up" if way.y < 0.0 else "move_down"))
	_her.set_physics_process(true)
	Input.action_press(key)
	await _pass(t, 90)
	Input.action_release(key)
	await _pass(t, 20)
	_her.set_physics_process(false)

## The day's own burst main on such a street, the first of them far from the rim.
func _seal(vertical: bool, paved: bool) -> EventPlan:
	var skipped := int(OS.get_environment("NTH"))
	for plan in RunCity.events(_city).plans():
		if plan.row().id() != _row:
			continue
		var tile := _city.map().world_to_tile(plan.body_at())
		var offsets := _city.map().corridor_offsets(tile)
		if (offsets.x >= 0) != vertical:
			continue
		if (_city.map().street_kind_at(vertical, tile) == GameEnums.StreetKind.PEDESTRIAN) == paved:
			if skipped == 0:
				return plan
			skipped -= 1
	return null

func _save(t: TestRunner, named: String) -> void:
	for bubble: Node in t.get_tree().root.find_children("*", "ThoughtBubble", true, false):
		(bubble as CanvasItem).visible = false
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, named])

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame
