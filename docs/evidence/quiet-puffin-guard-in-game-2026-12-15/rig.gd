extends Node2D
## Evidence rig for quiet-puffin, the modelled guard in the game: what no scene shows at once, each stood on open
## ground and drawn through the real drawer from the real atlas.
##
## - `posted-across.png`, `posted-end-on.png`: a hunting roadblock with a guard on each of its sides, and a person
##   (the street musician) just behind each guard's feet and one just in front of them.
## - `grip-0.png` and `grip-1.png`: the man a van lets out from day 9 with a passer-by in his grip, in the eight
##   ways he can walk, east first and then clockwise as it is seen, on two frames of his stride.
##
## Not a suite: it needs a window, since a headless run makes no pixels. Copied with `rig.tscn` to `tests/probes/` as
## `quiet_puffin_guard_rig.gd` and `.tscn`, it is run by
##
##     "$GODOT" --path . --resolution 1280x720 --disable-vsync res://tests/probes/quiet_puffin_guard_rig.tscn -- --no-save
##
## It prints where it saved and quits on its own.

const EastWestStreet := preload("res://tests/east_west_street.gd")
const AT := Vector2(400.0, 300.0)
const OUT := "user://guard-rig"
const STEP := 1.0 / 60.0
## The game's own two window pixels to one of its pixels, doubled.
const ZOOM := 4.0
## How far each man has walked, in px, two cycles of his walk, and how much further on the second picture.
const A_WALK := 108.0
const A_QUARTER_OF_A_CYCLE := 13.5

var _atlas := AtlasLibrary.new()
var _camera := Camera2D.new()

func _ready() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	_go.call_deferred()

func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	_atlas.acquire(&"events")
	var ground := ColorRect.new()
	ground.color = Color("#9f8d78")
	ground.position = AT - Vector2(600.0, 400.0)
	ground.size = Vector2(1200.0, 800.0)
	add_child(ground)
	_camera.position = AT
	_camera.zoom = Vector2(ZOOM, ZOOM)
	add_child(_camera)
	_camera.make_current()
	for vertical: bool in [false, true]:
		await _posted(vertical)
	await _grips()
	print("saved to ", ProjectSettings.globalize_path(OUT))
	get_tree().quit()

## What stands on `ground`, hearing `where` she is.
func _surroundings(where: WhereSheIs, ground := WorldMap.open_ground()) -> EventSurroundings:
	return EventSurroundings.new().reading(Shipped.rows()).on(ground).drawn_from(_atlas).hearing(where)

## The street: a layer whose figures sort at their feet.
func _street() -> Node2D:
	var world := Node2D.new()
	world.y_sort_enabled = true
	DrawLayer.draw_on(world, DrawLayer.Layer.ENTITIES)
	add_child(world)
	return world

func _stand(world: Node2D, row: EventDef, at: Vector2, ground := WorldMap.open_ground()) -> void:
	var event := EventInstance.new()
	event.setup(row, at, PackedVector2Array(), Vector2.RIGHT, _surroundings(WhereSheIs.nowhere(), ground))
	world.add_child(event)

func _posted(vertical: bool) -> void:
	var world := _street()
	var row := Shipped.rows().heated(Shipped.rows().by_id("roadblock"), EventDef.HEAT_HUNTS_LEVEL)
	_stand(world, row, AT, EastWestStreet.new() if vertical else WorldMap.open_ground())
	for side: int in [-1, 1]:
		var feet := AT + EventFootprints.guard_post_offset(vertical, side)
		_stand(world, Shipped.rows().by_id("busker"), feet + Vector2(-9.0, -12.0))
		_stand(world, Shipped.rows().by_id("busker"), feet + Vector2(9.0, 12.0))
	await _wait(0.5)
	await _save("posted-end-on" if vertical else "posted-across")
	world.free()

## Eight men who have each taken a walker, turned to the eight ways and walked on by hand until the one they hold
## is in its place beside them (`HeldPasserByLook.follow()`).
func _grips() -> void:
	var world := _street()
	var men: Array[EventInstance] = []
	for way in 8:
		var at := AT + Vector2(-102.0 + 68.0 * float(way % 4), -22.0 + 70.0 * float(way / 4))
		men.append(_holding(world, at, Vector2.RIGHT.rotated(TAU * float(way) / 8.0)))
	await _wait(0.2)
	for frame in 2:
		for man in men:
			var covers := A_WALK if frame == 0 else A_QUARTER_OF_A_CYCLE
			man.set(&"_path_travelled", man.path_travelled() + covers)
			man.position += man.facing_now() * covers
			man.reset_physics_interpolation()
			man.queue_redraw()
		await _wait(0.2)
		await _save("grip-%d" % frame)
	world.free()

func _holding(world: Node2D, at: Vector2, heading: Vector2) -> EventInstance:
	var rows := Shipped.rows()
	var row := rows.man_out_of(rows.by_id("abduction"), DaySpec.for_day(Tuning.REGION_WALL_FIRST_DAY))
	var reach := row.pursuit().take().grabs_within() * 0.5
	var surroundings := _surroundings(WhereSheIs.nowhere())
	surroundings.passers_by().use(
			func(_to: Vector2, _within: float, _inside: Rect2) -> Vector2: return at + heading * reach,
			func(_at: Vector2, _within: float) -> Vector2: return at + heading * reach,
			func(there: Vector2, _within: float) -> PasserBy: return PasserBy.standing_at(there, Color("6b7a8c")))
	var man := EventInstance.new()
	man.setup(row, at, PackedVector2Array(), heading, surroundings)
	while not man.is_holding_someone():
		man.step(STEP)
	world.add_child(man)
	man.set_process(false)
	man.set_physics_process(false)
	man.position = at - heading * A_WALK
	man.set(&"_heading", heading)
	return man

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout
	await get_tree().process_frame

func _save(called: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OUT, called])
