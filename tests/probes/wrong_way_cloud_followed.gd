extends RefCounted
## **The wrong-way cloud while she follows its arrow back onto the route**: the real `HintWatch` over the real
## `BackToRouteWatcher` and `WayToRoute` on a generated day 1 (`SEED`, 1 by default), her stepped off the route by
## one tile until the cloud goes up and then back onto the route, the cloud and her words (`HintWords`, from what
## the bus reports) composed at the camera's play zoom as the sheet of every cloud composes them
## (`olive_yak_thought_sheet.gd`). Printed as `FOLLOWED` lines and saved as `followed.png` in `OUT` (a folder
## that exists). Not a suite: it runs by name, one Godot at a time:
##
##     OUT=<folder> tools/test.sh probes/wrong_way_cloud_followed.gd
##
## **cues**: "an arrow she is following being true and staying to the end": the cloud on the route keeps the arrow
## it went up with and her words (`HintWords`, by the case the cloud went up with).
const Sheet := preload("res://tests/probes/olive_yak_thought_sheet.gd")
const Wrong := preload("res://tests/probes/wrong_way_bubble.gd")
const _BUS := preload("res://src/autoload/event_bus.gd")
const ZOOM := 2

class _Walker extends Stroller:
	var heading := Vector2.DOWN
	## Overrides Stroller.facing_direction.
	func facing_direction() -> Vector2:
		return heading
	## Overrides Stroller.steering_direction.
	func steering_direction() -> Vector2:
		return heading
	## Overrides Stroller.alert_level.
	func alert_level() -> Stroller.Alert:
		return Stroller.Alert.NONE

var _told_hint := &""
var _told_direction := Vector2i.ZERO
var _told_about := &""
var _up := false
var _up_after_stepping_off := false

func run(t: TestRunner) -> void:
	var wrong: Wrong = Wrong.new()
	var seed_value := OS.get_environment("SEED").to_int() if OS.get_environment("SEED") != "" else 1
	var day := wrong._dawn(seed_value)
	var map: CityMap = day.map
	var route: TutorialRoute = day.route
	var lane: Array[Vector2i] = wrong._lane(map, route)
	var way := WayToRoute.new(map)
	way.begin_walk(route)
	var tile := Vector2i.ZERO
	var out := Vector2i.ZERO
	var step := Vector2i.ZERO
	for i in range(4, lane.size()):
		for s: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var o := lane[i] + s
			if route.runs_over(o) or not map.is_walkable(o) or route.is_beside_its_park(o) or map.is_closed(o) \
					or way.steps_from(o) < 0:
				continue
			if tile == Vector2i.ZERO:
				tile = lane[i]
				out = o
				step = s
	t.check(tile != Vector2i.ZERO, "a way off the route was found")
	var atlas := AtlasLibrary.new()
	var recorder: Sheet._Recorder = Sheet._Recorder.new()
	var bubble := ThoughtBubble.new()
	bubble.use_atlas(atlas)
	bubble.draw_through(recorder)
	var bus := _BUS.new()
	bus.thought_put_up.connect(func(hint: StringName, direction: Vector2i, about: StringName, _t: int, _c: StringName) -> void:
		_told_about = about
		_told_hint = hint
		_told_direction = direction
		_up = true)
	bus.thought_taken_down.connect(func() -> void: _up = false)
	var watch := HintWatch.new()
	watch.name = "HintWatch"
	watch.use_bus(bus)
	var watchers: Array[HintWatcher] = [BackToRouteWatcher.new(map, WayToRoute.new(map), ShutStreets.new(map))]
	watch.setup(HintLedger.new(), watchers, HintPictures.new(atlas), HintSigns.new(), bubble)
	t.add_child(watch)
	var her := _Walker.new()
	her.name = "Her"
	watch.use_player(her)
	her.remove_child(bubble)
	t.add_child(bubble)
	watch.begin_walk(route)
	var words := HintWords.new()
	var sheet := Image.create(2 * 330 + 32, 46 * ZOOM + 120, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("c9c3b3"))
	var probe: RefCounted = Sheet.new()
	her.heading = Vector2(step)
	her.global_position = map.tile_to_world(tile)
	await _frames(t, 8)
	her.global_position = map.tile_to_world(out)
	var waited := 0
	while not _up and waited < 200:
		await _frames(t, 1)
		waited += 1
	_up_after_stepping_off = _up
	print("FOLLOWED up after %d frames: %s %s" % [waited, _told_hint, _told_direction])
	await _frames(t, 6)
	await _capture(t, probe, sheet, recorder, bubble, words, Vector2i(16, 0), "off the route, the cloud goes up")
	her.heading = -Vector2(step)
	her.global_position = map.tile_to_world(tile)
	await _frames(t, 20)
	print("FOLLOWED back on the route: up=%s %s %s" % [_up, _told_hint, _told_direction])
	await _capture(t, probe, sheet, recorder, bubble, words, Vector2i(16 + 330, 0), "stepped back onto the route")
	t.check(_up_after_stepping_off, "the cloud went up off the route")
	t.check(_up and _told_direction != Vector2i.ZERO, "back on the route the cloud stands with the arrow it went up with")
	sheet.save_png(OS.get_environment("OUT") + "/followed.png")
	watch.free()
	her.free()
	bus.free()

func _frames(t: TestRunner, count: int) -> void:
	for i in count:
		await t.get_tree().physics_frame

func _capture(t: TestRunner, probe: RefCounted, sheet: Image, recorder: Sheet._Recorder, bubble: ThoughtBubble,
		words: HintWords, at: Vector2i, title: String) -> void:
	probe.call("_write", sheet, title, at, Color("4a4654"), 12, 320)
	if not _up:
		probe.call("_write", sheet, "(no cloud)", at + Vector2i(0, 20), Color.RED, 14, 320)
		return
	recorder.laid.clear()
	bubble.queue_redraw()
	await t.get_tree().process_frame
	var origin := Vector2(float(at.x) + 8.0 + 33.0 * ZOOM, float(at.y + 18) + 96.0 * ZOOM)
	for call: Dictionary in recorder.laid:
		probe.call("_composite", sheet, call, origin)
	var line := words.line_for(_told_hint, _told_direction, _told_about)
	probe.call("_write", sheet, "\"%s\"" % line, at + Vector2i(0, 18 + 46 * ZOOM + 4), Color("1c1a22"), 14, 316)
	print("FOLLOWED %s: words \"%s\", arrow %s" % [title, line, _told_direction])
