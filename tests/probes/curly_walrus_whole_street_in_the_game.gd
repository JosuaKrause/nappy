extends RefCounted
## Evidence probe for what shuts a whole street, as the running game stands it (`City`, `StreetFilling`): a day booted, one more
## street closed by its road dug up on a street running across and on one running up, and she and the stroller before the barrier
## at either end. Its other events, the crowd and the thoughts are taken off.
##
## Not a suite: it draws rather than asserts. `SHOTS` is the folder the pictures go to, `<place>.png`; `SEED` and `DAY` the city
## and its day (4242 and 1), `AT` how many streets that would do are passed over first, and `LEFT` how many seconds of the day are
## left (all of them).
##
##     SHOTS=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 \
##             res://tests/tests.tscn -- probes/curly_walrus_whole_street_in_the_game.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")

var _city: City
var _her: Stroller

func run(t: TestRunner) -> void:
	var city_seed := int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 4242
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(city_seed))
	var booted: Boot.Booted = await seat.boot(t, "user://curly_walrus_whole_street_in_the_game.json",
			["--seed", str(city_seed), "--day", OS.get_environment("DAY") if OS.has_environment("DAY") else "1",
			"--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	_city = Boot.city(booted.main)
	_her = Boot.player(booted.main)
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	_her.set_physics_process(false)
	for runs_up: bool in [false, true]:
		var closure := RoadClosure.new(RoadClosure.Kind.ROADWORKS, _street(runs_up))
		_city._spawn_closure(closure)
		var mouths := closure.mouth_centres(_city.map())
		for n in 2:
			for side: float in [-1.0, 1.0]:
				var out := Vector2(0.0, 1.0) if runs_up else Vector2(1.0, 0.0)
				var aside := Vector2(1.0, 0.0) if runs_up else Vector2(0.0, 1.0)
				var at := mouths[n] + out * (48.0 if n == 1 else -56.0) + aside * side * (100.0 if runs_up else 76.0)
				_her.reset_at(at, -out if n == 1 else out)
				await _pass(t, 60)
				RunCity.crowd(_city).clear()
				for other: EventInstance in RunCity.events(_city).instances().duplicate():
					RunCity.events(_city).retire(other)
				await _pass(t, 6)
				await _save(t, "closed-%s-%s-%s" % ["up" if runs_up else "across", "far" if n == 0 else "near", "low" if side < 0.0 else "high"])
	booted.free_all()
	seat.end()
	t.check(true, "ran")

func _save(t: TestRunner, named: String) -> void:
	for bubble: Node in t.get_tree().root.find_children("*", "ThoughtBubble", true, false):
		(bubble as CanvasItem).self_modulate.a = 0.0
		(bubble as CanvasItem).visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("SHOTS"), named])

## An ordinary street with houses on both sides that nothing shuts yet.
func _street(runs_up: bool) -> StreetNetwork.Segment:
	var skipped := int(OS.get_environment("AT"))
	var map := _city.map()
	for segment in map.street_network().segments():
		if segment.horizontal == runs_up or not map.has_street(segment.key()) or map.held_streets().has(segment.key()) \
				or segment.a.x < 2 or segment.a.y < 2:
			continue
		var tiles := segment.tile_rect()
		var middle := tiles.position + tiles.size / 2
		var out := Vector2i(tiles.size.x / 2 + 1, 0) if runs_up else Vector2i(0, tiles.size.y / 2 + 1)
		if map.street_kind_at(runs_up, tiles.position) != GameEnums.StreetKind.ORDINARY \
				or map.tile_at(middle + out) != GameEnums.TileType.BUILDING or map.tile_at(middle - out) != GameEnums.TileType.BUILDING:
			continue
		if skipped == 0:
			return segment
		skipped -= 1
	return null

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame
