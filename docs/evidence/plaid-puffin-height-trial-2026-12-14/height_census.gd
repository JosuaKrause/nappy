extends Node
## Counts where the player's rule (at every pixel, the higher of what overlaps there is drawn in
## front) draws the street otherwise than the game does (whole things, sorted by their feet), while
## she walks through the real game. A scene, not a suite:
##
##   HC_HEIGHTS=<car_heights.py's folder> HC_OUT=<dir> HC_NAME=<name> \
##       godot --headless --fixed-fps 30 --path . res://docs/evidence/<this folder>/height_census.tscn -- \
##       --no-save --no-title --no-telemetry --invincible --seed 4242 --day 4 --route task,calm,home
##
## Every `EVERY` ticks it takes what the view shows (640x360 world px round her camera, as the game's
## zoom shows), and for every two things that overlap counts the pixels at which the two rules pick
## otherwise. A pixel that a third thing covers is counted too, so a count is the most there can be.
## `<name>.json` has, by pair of kinds, the looks it was seen in, the meetings, the pixels, and the worst
## moment; `<name>-<pair>.street.json` is that moment written down for the trial's own street.
## `HC_STREET=<seconds>` writes the whole view down at that time, with the ground photographed under it
## (`<name>.ground.png`, so it needs a display), and quits.

const Recorder := preload("street_recorder.gd")
const EVERY := 10
## Fewer pixels than this at a look is an edge's rounding and is not counted.
const FROM := 6
const VIEW := Vector2(640.0, 360.0)

var _main: Node
var _recorder: Recorder
var _out := OS.get_environment("HC_OUT")
var _name := OS.get_environment("HC_NAME")
var _street_at := OS.get_environment("HC_STREET")
var _ticks := 0
var _looks := 0
var _looks_with_any := 0
var _overlaps := {}
var _pairs := {}
var _meeting := {}
## By a building's rows of wall: the pixels where a bird and the building overlap, those where the bird is in
## front by height, and those where it is in front today.
var _birds_at_walls := {}
var _saving := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(_out)
	_recorder = Recorder.new(OS.get_environment("HC_HEIGHTS"))
	var scene: PackedScene = load("res://scenes/main.tscn")
	_main = scene.instantiate()
	add_child(_main)

func _physics_process(_delta: float) -> void:
	var player: Stroller = _main.get("_player")
	var city: City = _main.get("_city")
	if player == null or city == null or get_tree().paused or _saving:
		return
	_ticks += 1
	_recorder.listen_to(city.layers().node(DrawLayer.Layer.ENTITIES))
	if not _street_at.is_empty():
		if _ticks >= int(float(_street_at) * 30.0):
			_saving = true
			_save_the_street(city, player)
		return
	if _ticks < 60 or _ticks % EVERY != 0:
		return
	_look(city, player)

func _view(player: Stroller) -> Rect2:
	return Rect2(player.camera().get_screen_center_position() - VIEW * 0.5, VIEW)

func _look(city: City, player: Stroller) -> void:
	_looks += 1
	var view := _view(player)
	var things := _recorder.things_in(city, player, view)
	var any := false
	var still := {}
	for i in things.size():
		var below := things[i]
		for j in range(i + 1, things.size()):
			var above := things[j]
			if not below.box.intersects(above.box) or below.is_plain() and above.is_plain():
				continue
			if below.kind == "building" and above.kind == "building":
				continue
			var counts := _count(below, above, view)
			var names := [_called(below), _called(above)]
			_note_birds(below, above, view)
			names.sort()
			var pair := "%s | %s" % names
			if counts.x > 0:
				_overlaps[pair] = int(_overlaps.get(pair, 0)) + 1
			if counts.y < FROM:
				continue
			any = true
			var ids := "%d:%d" % [mini(below.id, above.id), maxi(below.id, above.id)]
			still[ids] = true
			_note(pair, counts, not _meeting.has(ids), below, above, city, things, view)
	_meeting = still
	if any:
		_looks_with_any += 1
	if _looks % 30 == 0:
		_report()

## A thing by its kind, and a building by the rows of its wall, 32 px each, since its roof is as high.
func _called(thing: Recorder.Thing) -> String:
	if thing.kind != "building":
		return thing.kind
	var rows := roundi(thing.cards[0].wall / Building.TILE)
	return "building of %d %s" % [rows, "row" if rows == 1 else "rows"]

func _note_birds(below: Recorder.Thing, above: Recorder.Thing, view: Rect2) -> void:
	var birds := above if above.kind == "event pigeon_flock" else below
	var building := below if birds == above else above
	if birds.kind != "event pigeon_flock" or building.kind != "building":
		return
	var shared := birds.box.intersection(building.box).intersection(view)
	var sums: Array = _birds_at_walls.get_or_add(_called(building), [0, 0, 0])
	for y in range(floori(shared.position.y), ceili(shared.end.y)):
		for x in range(floori(shared.position.x), ceili(shared.end.x)):
			var at := Vector2(x + 0.5, y + 0.5)
			var bird := _top(birds, at)
			var wall := _top(building, at)
			if bird == null or wall == null:
				continue
			sums[0] = int(sums[0]) + 1
			if bird.ground_row(at) > wall.ground_row(at):
				sums[1] = int(sums[1]) + 1
			if birds == above:
				sums[2] = int(sums[2]) + 1

## (the pixels at which both are drawn, those of them where the height rule picks the one below).
func _count(below: Recorder.Thing, above: Recorder.Thing, view: Rect2) -> Vector2i:
	var shared := below.box.intersection(above.box).intersection(view)
	var both := 0
	var other := 0
	for y in range(floori(shared.position.y), ceili(shared.end.y)):
		for x in range(floori(shared.position.x), ceili(shared.end.x)):
			var at := Vector2(x + 0.5, y + 0.5)
			var under := _top(below, at)
			if under == null:
				continue
			var over := _top(above, at)
			if over == null:
				continue
			both += 1
			if under.ground_row(at) > over.ground_row(at) + 0.75:
				other += 1
	return Vector2i(both, other)

func _top(thing: Recorder.Thing, at: Vector2) -> Recorder.Card:
	for i in range(thing.cards.size() - 1, -1, -1):
		var card := thing.cards[i]
		if card.picture == null and card.rect.has_point(at) or card.alpha_at(at) > 0.5:
			return card
	return null

func _note(pair: String, counts: Vector2i, is_new: bool, below: Recorder.Thing, above: Recorder.Thing,
		city: City, things: Array[Recorder.Thing], view: Rect2) -> void:
	var line: Dictionary = _pairs.get_or_add(pair, {"looks": 0, "meetings": 0, "pixels": 0, "most": 0,
		"of": 0, "tick": 0, "under_today": ""})
	line["looks"] = int(line["looks"]) + 1
	line["meetings"] = int(line["meetings"]) + (1 if is_new else 0)
	line["pixels"] = int(line["pixels"]) + counts.y
	if counts.y <= int(line["most"]):
		return
	line["most"] = counts.y
	line["of"] = counts.x
	line["tick"] = _ticks
	line["under_today"] = below.kind
	var middle := below.box.intersection(above.box).get_center()
	line["at"] = [middle.x, middle.y]
	var crop := Rect2((middle - Vector2(60.0, 50.0)).round(), Vector2(120.0, 100.0))
	var file := FileAccess.open(_out.path_join("%s-%s.street.json" % [_name,
			pair.replace(" | ", "--").replace(" ", "_").replace(",", "")]), FileAccess.WRITE)
	file.store_string(_recorder.save(things, city, crop))
	file.close()

func _exit_tree() -> void:
	if _street_at.is_empty():
		_report()

func _report() -> void:
	var file := FileAccess.open(_out.path_join(_name + ".json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"looks": _looks, "seconds": _ticks / 30.0,
		"looks_with_any": _looks_with_any, "overlaps": _overlaps, "pairs": _pairs,
		"birds_at_walls": _birds_at_walls, "unread": _recorder.unread}, "\t", true))
	file.close()
	print("HEIGHT_CENSUS %s: %d looks, %d with any" % [_name, _looks, _looks_with_any])

func _save_the_street(city: City, player: Stroller) -> void:
	get_tree().paused = true
	_recorder.paint_the_fronts(city)
	for _i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var view := _view(player)
	var shown := get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
	print("HEIGHT_STREET view %s, the screen shows %s" % [view, shown])
	view = Rect2(shown.position, shown.size)
	var things := _recorder.things_in(city, player, view)
	var file := FileAccess.open(_out.path_join(_name + ".street.json"), FileAccess.WRITE)
	file.store_string(_recorder.save(things, city, view))
	file.close()
	for child in _main.get_children():
		if child is CanvasLayer:
			(child as CanvasLayer).hide()
	get_viewport().get_texture().get_image().save_png(_out.path_join(_name + ".game.png"))
	for layer: int in [DrawLayer.Layer.SHADOWS, DrawLayer.Layer.ENTITIES, DrawLayer.Layer.WARNING,
			DrawLayer.Layer.HALO]:
		_hide_layer(city, layer)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(_name + ".ground.png"))
	var kinds := {}
	for thing in things:
		kinds[thing.kind] = int(kinds.get(thing.kind, 0)) + 1
	print("HEIGHT_STREET ", kinds)
	get_tree().quit(0)

func _hide_layer(city: City, layer: int) -> void:
	for node: Node in get_tree().root.find_children("*", "CanvasItem", true, false):
		var item := node as CanvasItem
		if not item.z_as_relative and item.z_index == layer - DrawLayer.Layer.GROUND:
			item.visible = false
	if layer == DrawLayer.Layer.ENTITIES:
		(city.layers().node(layer) as CanvasItem).visible = false
