extends Node2D
## **What the lit windows' shine costs a frame** (`--window-shine`, `WindowShine`), printed: eight houses fill a 1280x720
## window at the last of the light, and the same view is drawn with no shine and with it, in turn, `ROUNDS` times each.
## For each it prints the lit windows in view, the draw calls, the viewport's render time on the CPU and on the GPU and the
## frame's time, each a mean over `FRAMES` frames; and what working the shine out took, once and on a redraw. It opens a
## window, so it is run by itself and never as a suite:
##
##     godot --path . --disable-vsync res://tests/probes/round_walrus_window_shine_cost.tscn

const ROUNDS := 3
const FRAMES := 600
const SETTLE := 60
const WIDE := 320.0

var _atlas := AtlasLibrary.new()
var _houses: Array[Building] = []

func _ready() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	for group: StringName in [&"buildings", CityKit.ATLAS_GROUP]:
		_atlas.acquire(group)
	var light := CanvasModulate.new()
	light.color = Palette.LIGHT_DUSK
	add_child(light)
	var sums: Dictionary[bool, PackedFloat64Array] = {}
	for shining: bool in [false, true]:
		var none := PackedFloat64Array()
		none.resize(4)
		sums[shining] = none
	for turn in ROUNDS:
		for shining: bool in [false, true]:
			var lit := await _stand(shining)
			var found := await _measure()
			for i in found.size():
				sums[shining][i] += found[i] / ROUNDS
			print("round %d shine %s: %d lit windows in view, %.0f draw calls, render cpu %.3f ms, gpu %.3f ms, frame %.3f ms"
					% [turn + 1, "on " if shining else "off", lit, found[0], found[1], found[2], found[3]])
	for shining: bool in [false, true]:
		print("mean shine %s: %.0f draw calls, render cpu %.3f ms, gpu %.3f ms, frame %.3f ms"
				% ["on " if shining else "off", sums[shining][0], sums[shining][1], sums[shining][2], sums[shining][3]])
	get_tree().quit()

## Stands the eight houses anew and answers how many lit windows lie in the view.
func _stand(shining: bool) -> int:
	for house in _houses:
		house.free()
	_houses.clear()
	var glass: WindowGlass = WindowGlass.reading(_atlas, 1.0) if shining else null
	var grid := FrontGrid.new()
	var lit := 0
	for row in 2:
		for i in 4:
			var house := Building.new(grid)
			house.equip(_atlas, RoofDrawer.new(_atlas), FrontDrawer.new(_atlas))
			if glass != null:
				house.let_its_windows_shine(glass)
			house.position = Vector2(WIDE * (i + 0.5), 360.0 * (row + 1) - 8.0)
			var floors := 3
			house.stand_on(Rect2i(i * 10, row * 11, 10, 11), Vector2(WIDE, 352.0), 3 + i + row * 4,
					GameEnums.BlockPurpose.RESIDENTIAL, floors * grid.floor_height())
			house.show_daylight(0.0)
			add_child(house)
			house.residence().set_resident(true)
			_houses.append(house)
			for laid in house.front().laid():
				if CityKit.is_a_lit_window(laid.part().picture()):
					lit += 1
	if glass != null:
		for again in 2:
			var from := Time.get_ticks_usec()
			for house in _houses:
				glass.of_front(house.front().laid())
			print("working out the panes of the %d houses, %s: %.1f ms" % [_houses.size(),
					"first time" if again == 0 else "kept", (Time.get_ticks_usec() - from) / 1000.0])
	for frame in SETTLE:
		await get_tree().process_frame
	return lit

## Draw calls, render time on the CPU and on the GPU and the frame's time, means over `FRAMES` frames.
func _measure() -> PackedFloat64Array:
	var viewport := get_viewport().get_viewport_rid()
	var sums := PackedFloat64Array()
	sums.resize(4)
	var from := Time.get_ticks_usec()
	for frame in FRAMES:
		await RenderingServer.frame_post_draw
		sums[0] += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		sums[1] += RenderingServer.viewport_get_measured_render_time_cpu(viewport)
		sums[2] += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
	for i in 3:
		sums[i] /= FRAMES
	sums[3] = (Time.get_ticks_usec() - from) / 1000.0 / FRAMES
	return sums
