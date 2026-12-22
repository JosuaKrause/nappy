extends RefCounted
## Evidence probe for tiny-tapir: the real game booted on a day, her standing at the end of a precinct, the day's crowd
## started round it and, `SETTLE` seconds later, two walkers put down on each lane of the precinct, one after the other
## and no two lanes level, going out of it; the events hidden, and a picture of the precinct's end every `GAP` seconds, `frame-<n>.png` in the folder
## `STILLS_OUT` names, with a `STILL` line saying how many walkers stand on a road tile in it. The same probe on two
## checkouts shows the same ground, and the same walkers put down, at the same seconds.
##
## Not a suite: it draws rather than asserts, and wants a window, so it runs by name under a display:
##
##     STILLS_OUT=/tmp/out godot --path . --resolution 1280x720 res://tests/tests.tscn -- probes/tiny_tapir_a_precincts_end_stills.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const _SCRATCH_SAVE := "user://tiny_tapir_a_precincts_end_stills.json"
const SEED := 7132
const DAY := 2
const CROP := Vector2i(900, 700)
const GAP := 1.5
const FRAMES := 10
const SETTLE := 2.0
## How many tiles before the junction the first walker of each lane is put down, and how many behind him the second. On a
## middle lane it is three or more: nobody is put down there nearer the end on the way out.
const FIRST: Array[int] = [1, 4, 3, 5, 7, 2, 6]
const BEHIND := 5
const TICKS_PER_SECOND := 60

func run(t: TestRunner) -> void:
	var out := OS.get_environment("STILLS_OUT")
	DirAccess.make_dir_recursive_absolute(out)
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var booted: Boot.Booted = await seat.boot(t, _SCRATCH_SAVE, ["--seed", str(SEED), "--day", str(DAY), "--invincible"])
	var main := booted.main
	for layer: Node in main.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	var city := Boot.city(main)
	var map := city.map()
	var at := _an_end(map)
	# She stands on the far sidewalk of that junction, out of the way of whoever comes out of the precinct on the other side.
	Boot.player(main).reset_at(at, Vector2.DOWN)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	RunCity.crowd(city).start_day(DAY, rng, at)
	RunCity.crowd(city).set_gates(city.streets().region_plan().gate_states())
	print("STILL precincts %s, their end at %s" % [map.precinct_stretches(), at])
	var taken := 0
	var put := false
	for tick in roundi((SETTLE + GAP * FRAMES) * TICKS_PER_SECOND):
		await t.get_tree().physics_frame
		if float(tick) / TICKS_PER_SECOND < SETTLE + GAP * taken or taken >= FRAMES:
			continue
		if not put:
			put = true
			_put_walkers(RunCity.crowd(city), map)
		for event in RunCity.events(city).instances():
			event.visible = false
		await DrawnFrame.wait(t.get_tree())
		var transform := t.get_viewport().get_canvas_transform()
		var frame := Rect2i(Vector2i(transform * _middle) - CROP / 2, CROP).intersection(Rect2i(Vector2i.ZERO, t.get_viewport().get_visible_rect().size))
		t.get_viewport().get_texture().get_image().get_region(frame).save_png("%s/frame-%d.png" % [out, taken])
		var on_the_road := 0
		for walker: Node in main.find_children("*", "CrowdAgent", true, false):
			var agent := walker as CrowdAgent
			on_the_road += int(not agent.is_car() and frame.has_point(Vector2i(transform * agent.position))
					and _is_on_the_road(map, agent.position))
		print("STILL frame-%d at %.1fs: %d walkers on the road; the ones put down go %s" % [taken,
				float(tick) / TICKS_PER_SECOND, on_the_road, ", ".join(_put.map(_said))])
		taken += 1
	booted.free_all()
	seat.end()
	t.check(taken == FRAMES, "every still was taken (%d)" % taken)

## Two walkers on each lane of the precinct, going out of it (`FIRST`, `BEHIND`).
func _put_walkers(crowd: Crowd, map: CityMap) -> void:
	var vertical := _span.x == 1
	var street := map.lattice().streets(vertical)
	var crossing := map.lattice().cross_streets(vertical)
	for lane in street.width():
		for row: int in [FIRST[lane], FIRST[lane] + BEHIND]:
			var along := crossing.axis().middle_of(crossing.start_of(_span.w + 1) - row if _at_its_last_block
					else crossing.end_of(_span.z) - 1 + row)
			var across := street.start_px(_span.y) + street.axis().middle_of(lane)
			var way := 1.0 if _at_its_last_block else -1.0
			var placed := crowd.add_recipe_actor("%d %d" % [row, lane], CrowdAgent.Kind.WALKER,
					Vector2(across, along) if vertical else Vector2(along, across),
					Vector2(0.0, way) if vertical else Vector2(way, 0.0), 60.0, row * 10 + lane)
			if placed["error"] != "":
				print("STILL no walker on lane %d, %d tiles before the end: %s" % [lane, row, placed["error"]])
			else:
				_put.append(placed["actor"])

## Whether a place is on the road and not on the px of its curb, where a walker who steps aside stops.
static func _is_on_the_road(map: CityMap, at: Vector2) -> bool:
	return map.tile_type_at_world(at - Vector2.ONE) == GameEnums.TileType.ROAD \
			and map.tile_type_at_world(at + Vector2.ONE) == GameEnums.TileType.ROAD

## A walker put down as a `STILL` line says him: his lane, and `on` while he walks on the way he was put down to go.
func _said(walker: CrowdAgent) -> String:
	return "%d%s" % [walker.lane().lane_index(), " on" if walker.travelling_vertically() == (_span.x == 1) else " off"]

## The walkers put down, and the middle of the junction the stills are centred on.
var _put: Array[CrowdAgent] = []
var _middle := Vector2.ZERO

## The precinct the stills are of, and whether it is the end past its last block.
var _span := Vector4i.ZERO
var _at_its_last_block := true

## The far sidewalk of the junction past a precinct's last block, or before its first where the street does not go on:
## the end of the first precinct that has one with a road beyond and no body near it.
func _an_end(map: CityMap) -> Vector2:
	for span in map.precinct_stretches():
		var vertical := span.x == 1
		var street := map.lattice().streets(vertical)
		var crossing := map.lattice().cross_streets(vertical)
		for junction: int in [span.w + 1, span.z]:
			var beyond := crossing.end_of(junction) + 2 if junction > span.z else crossing.start_of(junction) - 3
			var over := street.start_of(span.y) + street.road_start()
			var tile := Vector2i(over, beyond) if vertical else Vector2i(beyond, over)
			var ends := Rect2i(tile, Vector2i.ONE).grow(14)
			var bodies := 0
			for y in range(ends.position.y, ends.end.y):
				for x in range(ends.position.x, ends.end.x):
					bodies += int(street.offset_at(y if not vertical else x) >= 0 and map.is_obstructed(Vector2i(x, y))
							and street.index_at(y if not vertical else x) == span.y)
			print("STILL an end of %s at %s: %d tiles of its street within 14 have a body" % [span, tile, bodies])
			if map.in_bounds(tile) and map.tile_at(tile) == GameEnums.TileType.ROAD and bodies == 0:
				_span = span
				_middle = Vector2(street.middle_px(span.y), crossing.middle_px(junction)) if vertical \
						else Vector2(crossing.middle_px(junction), street.middle_px(span.y))
				_at_its_last_block = junction > span.z
				var along := crossing.end_px(junction) - 24.0 if junction > span.z else crossing.start_px(junction) + 24.0
				var side := street.start_px(span.y) + street.px_of(0) + 24.0
				return Vector2(side, along) if vertical else Vector2(along, side)
	return Vector2.INF
