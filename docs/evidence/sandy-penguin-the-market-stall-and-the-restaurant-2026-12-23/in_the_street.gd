extends RefCounted
## Evidence probe: the real game booted on a day, the crowd taken off, and on the sidewalks of an ordinary street the
## market stall or the restaurant's tables, today's event (`KIND=today`) or the pictures of `places.py` laid in at the
## ground they cover (`KIND=new`), with her and the stroller before it.
##
## Today's event stays on its street once it is put there, so the new pictures and each of today's things have a run of
## their own. Not a suite: it draws rather than asserts, and it is run from `tests/probes/`. `PICTURES` is the folder with the
## pictures, `SHOTS` the one the captures go to: `<thing>-<place>-<kind>.png`. With `CLIP` a number of seconds, the new
## pictures `<name>_whole_<n>.png` are shown in turn, one every 50 ms, and each is captured, cut round the thing.

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const SEED := 4242
const DAY := 1
const THINGS := {"stall": "market_stall", "tables": "cafe_tables"}
## The stall she meets from its front, on the upper and the left sidewalk, and from behind, on the other two.
const STALLS: Dictionary[String, String] = {"upper": "west", "lower": "east", "left": "south", "right": "north"}
const PLACES := "upper,lower,left,right"
const TICKS_A_PICTURE := 3

var _city: City
var _crowd: Crowd
var _her: Stroller

func run(t: TestRunner) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var booted: Boot.Booted = await seat.boot(t, "user://stall_and_tables.json",
			["--seed", str(SEED), "--day", str(DAY), "--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	_city = Boot.city(booted.main)
	_crowd = RunCity.crowd(_city)
	_her = Boot.player(booted.main)
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	_her.set_physics_process(false)
	for thing in _asked("THINGS", ",".join(THINGS.keys())):
		for place in _asked("PLACES", PLACES):
			for kind in _asked("KIND", "today,new"):
				await _picture(t, thing, place, kind)
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _asked(name: String, otherwise: String) -> PackedStringArray:
	var said := OS.get_environment(name)
	return (said if said != "" else otherwise).split(",")

func _picture(t: TestRunner, thing: String, place: String, kind: String) -> void:
	var vertical := place in ["left", "right"]
	var junction := _junction()
	var streets := _city.map().lattice().streets(vertical)
	var crossing := _city.map().lattice().cross_streets(vertical)
	var corridor := junction.x if vertical else junction.y
	var after := junction.y if vertical else junction.x
	var middle := (crossing.start_px(after) + crossing.width_px() + crossing.start_px(after + 1)) * 0.5
	var first := place in ["upper", "left"]
	var low := streets.start_px(corridor) + (0.0 if first else streets.px_of(streets.road_end()))
	var high := streets.start_px(corridor) + (streets.px_of(streets.road_start()) if first else streets.width_px())
	var across := (low + high) * 0.5
	var events := RunCity.events(_city)
	# What the day itself has put on this street would lie under the pictures.
	var every: Array[String] = []
	for row: EventDef in Shipped.rows().all():
		every.append(row.id())
	events.take_away_within(Rect2(_at(vertical, middle, across), Vector2.ZERO).grow(420.0), every)
	if kind == "today":
		events.spawn_extra(Shipped.rows().by_id(THINGS[thing]), _at(vertical, middle, across))
	var name := thing + "_" + (STALLS[place] if thing == "stall" else place)
	var laid: Array[Sprite2D] = []
	if kind == "new":
		var holder := _her.get_parent()
		var folder := OS.get_environment("PICTURES") + "/" + name
		var notes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder + ".json"))
		var deep := float(notes["ground"][1])
		var foot := Vector2(middle, (low + high + deep) * 0.5) if not vertical else Vector2(across, middle + deep * 0.5)
		foot = foot.round()
		laid.append(_lay(holder, folder + "_shadow.png", notes["shadow"]["anchor"], foot, DrawLayer.Layer.SHADOWS))
		laid[0].modulate = Palette.SHADOW
		laid.append(_lay(holder, folder + ".png", notes["anchor"], foot, DrawLayer.Layer.ENTITIES))
		print("LAID %s on %s: sidewalk %s to %s, foot %s" % [name, place, low, high, foot])
	var beside := 88.0 if vertical else -120.0
	if thing == "stall":
		beside = 70.0 if vertical else -98.0
	_her.reset_at(_at(vertical, middle + beside, across), _at(vertical, -signf(beside), 0.0))
	await _pass(t, 210)
	_crowd.clear()
	# Her thoughts would lie over what the pictures show.
	for cloud: CanvasItem in t.get_tree().root.find_children("*", "ThoughtBubble", true, false):
		cloud.visible = false
	await _pass(t, 2)
	var clip := OS.get_environment("CLIP")
	if clip != "" and kind == "new":
		await _clip(t, name, place, laid[1], int(float(clip) * 20.0))
	else:
		await RenderingServer.frame_post_draw
		t.get_viewport().get_texture().get_image().save_png("%s/%s-%s-%s.png" % [OS.get_environment("SHOTS"), thing, place, kind])
	for one in laid:
		one.queue_free()
	await _pass(t, 5)

func _lay(holder: Node, path: String, anchor: Array, foot: Vector2, layer: DrawLayer.Layer) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(Image.load_from_file(path))
	sprite.centered = false
	sprite.offset = -Vector2(anchor[0], anchor[1])
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	holder.add_child(sprite)
	sprite.global_position = foot
	DrawLayer.draw_on(sprite, layer)
	return sprite

func _clip(t: TestRunner, name: String, place: String, sprite: Sprite2D, pictures: int) -> void:
	# One texture that is written over: a new one for every picture is slow on a busy graphics card.
	var shown := sprite.texture as ImageTexture
	var count := 0
	while FileAccess.file_exists("%s/%s_whole_%03d.png" % [OS.get_environment("PICTURES"), name, count]):
		count += 1
	for n in pictures:
		shown.update(Image.load_from_file("%s/%s_whole_%03d.png" % [OS.get_environment("PICTURES"), name, n % count]))
		await _pass(t, TICKS_A_PICTURE)
		await RenderingServer.frame_post_draw
		t.get_viewport().get_texture().get_image().save_png("%s/%s-%s-clip-%03d.png" % [OS.get_environment("SHOTS"), name, place, n])

func _junction() -> Vector2i:
	var count := StreetNetwork.junction_count()
	var skipped := int(OS.get_environment("AT"))
	for x in range(2, count.x - 2):
		for y in range(2, count.y - 2):
			var junction := Vector2i(x, y)
			if x == _city.map().main_road_corridor() or not _is_plain(junction):
				continue
			if skipped == 0:
				return junction
			skipped -= 1
	return Vector2i(-1, -1)

func _is_plain(junction: Vector2i) -> bool:
	for vertical: bool in [true, false]:
		for direction: float in [1.0, -1.0]:
			var from := junction if direction > 0.0 else junction - (Vector2i.DOWN if vertical else Vector2i.RIGHT)
			var key := StreetNetwork.Segment.new(_city.map().lattice(), from, not vertical).key()
			if not _city.map().has_street(key) or _city.map().held_streets().has(key):
				return false
			var tiles := _city.map().street_network().by_key(key).tile_rect()
			for tile: Vector2i in [tiles.position, tiles.end - Vector2i.ONE]:
				if _city.map().street_kind_at(vertical, tile) != GameEnums.StreetKind.ORDINARY:
					return false
	return true

func _at(vertical: bool, along: float, across: float) -> Vector2:
	return Vector2(across, along) if vertical else Vector2(along, across)

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame
