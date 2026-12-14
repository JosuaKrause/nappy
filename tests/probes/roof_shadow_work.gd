extends Node
## Measures the shadows on the roofs (`RoofShadows`) over every roof of a real city, and writes
## `work.txt`: how long they take to work out, how much is drawn, how much of what falls onto the
## street shows there, and how often another roof catches a shadow or a taller building stops one. A scene, not a suite; headless.
##
##   SHADOWS_OUT=<dir> godot --headless --path . res://tests/probes/roof_shadow_work.tscn -- \
##       --no-save --no-title --no-telemetry --invincible --seed 4242 --day 1

const TILE := Building.TILE
const BOOT_FRAMES := 10

var _main: Node
var _frames := 0
var _report: PackedStringArray = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var scene: PackedScene = load("res://scenes/main.tscn")
	_main = scene.instantiate()
	add_child(_main)

func _process(_delta: float) -> void:
	_frames += 1
	var city: City = _main.get("_city")
	if city == null or _frames < BOOT_FRAMES:
		return
	var shadows: RoofShadows = city.get("_roof_shadows")
	_time_the_work(city, shadows)
	_say_what_shows(city, shadows)
	_say_what_a_roof_catches(city, shadows)
	print("\n".join(_report))
	var out := OS.get_environment("SHADOWS_OUT")
	DirAccess.make_dir_recursive_absolute(out)
	var file := FileAccess.open(out.path_join("work.txt"), FileAccess.WRITE)
	file.store_string("\n".join(_report) + "\n")
	file.close()
	get_tree().quit(0)

static func _lot_of(building: Building) -> Rect2:
	var lot := building.lot_rect()
	return Rect2(Vector2(lot.position) * TILE, Vector2(lot.size) * TILE)

static func _spread(samples: Array[float]) -> String:
	samples.sort()
	return "median %.2f, p90 %.2f" % [samples[samples.size() / 2], samples[samples.size() * 9 / 10]]

func _time_the_work(city: City, shadows: RoofShadows) -> void:
	var fresh := RoofSilhouettes.new(AtlasLibrary.new(), Building.CASTS_ITS_OUTLINE)
	var begun := Time.get_ticks_usec()
	fresh.shadow_of(Building.WATER_TANK, 1.0)
	_report.append("tracing every picture, once a city: %.1f ms" % ((Time.get_ticks_usec() - begun) / 1000.0))
	shadows.forget()
	var each: Array[float] = []
	var triangles := 0
	for building in city.buildings():
		var started := Time.get_ticks_usec()
		var shade := shadows.on_roof(building.lot_rect())
		each.append((Time.get_ticks_usec() - started) / 1000.0)
		triangles = maxi(triangles, shade.triangles().size() / 3)
	var all := 0.0
	for ms in each:
		all += ms
	_report.append("roofs %d | ms each, the near ones' included: %s, worst %.2f | all %.0f ms | most triangles on one %d"
			% [each.size(), _spread(each), each[-1], all, triangles])
	each.clear()
	shadows.forget()
	var size := city.map().size_in_tiles()
	for y in range(0, size.y, BuildingShadows.CHUNK_TILES):
		for x in range(0, size.x, BuildingShadows.CHUNK_TILES):
			var started := Time.get_ticks_usec()
			shadows.on_street(Rect2i(x, y, BuildingShadows.CHUNK_TILES, BuildingShadows.CHUNK_TILES))
			each.append((Time.get_ticks_usec() - started) / 1000.0)
	_report.append("street chunks %d | ms each with nothing worked out before: %s, worst %.2f"
			% [each.size(), _spread(each), each[-1]])

## How much of what falls from the roofs shows on the street, and how much lies where a building's own
## shadow or a building is already. Told apart for the power station's chimneys and everything else.
func _say_what_shows(city: City, shadows: RoofShadows) -> void:
	var lots: Array[Rect2] = []
	for building in city.buildings():
		lots.append(_lot_of(building))
	var ground: BuildingShadows = city.get("_building_shadows")
	var found := {}
	for building in city.buildings():
		var fall: RoofShadows.Fall = shadows.call("_fall_of",
				(shadows.get("_roofs") as Dictionary)[building.lot_rect()])
		var kind := "chimneys" if building.is_power_station() else "the other roofs"
		var row: Array = found.get_or_add(kind, [0, 0, 0.0, 0.0, 0, Rect2i()])
		row[0] += 1
		if fall.street.is_empty():
			continue
		row[1] += 1
		row[2] += _px(fall.street)
		var cut: Array[PackedVector2Array] = []
		for lot in lots:
			cut.append(ShadeArea.corners(lot))
		var around := fall.street.bounds()
		for y in range(floori(around.position.y / TILE), ceili(around.end.y / TILE)):
			for x in range(floori(around.position.x / TILE), ceili(around.end.x / TILE)):
				var tile := Vector2i(x, y)
				var key := Vector2i((Vector2(tile) / BuildingShadows.CHUNK_TILES).floor())
				var tiles: BuildingShadows.Tiles = ground.call("_tiles_for_chunk", key)
				if tiles.full.has(tile):
					cut.append(ShadeArea.full_tile(tile))
				if tiles.triangles.has(tile):
					cut.append(ShadeArea.corner_of_tile(tile))
		var seen := _px(fall.street.without(cut))
		row[3] += seen
		if seen > 8.0:
			row[4] += 1
			row[5] = building.lot_rect()
	for kind: String in found:
		var row: Array = found[kind]
		_report.append("%s: %d roofs, %d with a part on the street, %.0f px2 fallen, %.0f px2 seen, on %d (%s)"
				% ([kind] + row))

static func _px(area: ShadeArea) -> float:
	var all := 0.0
	var corners := area.triangles()
	for i in range(0, corners.size(), 3):
		all += ShadeArea.size_of(corners.slice(i, i + 3))
	return all

## How often a shadow falls onto another roof, lower or another piece of the same one, and how often a
## taller building stops a part of one: what a roof's things cast less everything that landed.
func _say_what_a_roof_catches(city: City, shadows: RoofShadows) -> void:
	var silhouettes := RoofSilhouettes.new(AtlasLibrary.new(), Building.CASTS_ITS_OUTLINE)
	var roofs: Dictionary = shadows.get("_roofs")
	var lower: PackedStringArray = []
	var pieces: PackedStringArray = []
	var stopped: PackedStringArray = []
	for building in city.buildings():
		var roof: RoofShadows.Roof = roofs[building.lot_rect()]
		var fall: RoofShadows.Fall = shadows.call("_fall_of", roof)
		var cast := ShadeArea.new()
		for thing in roof.things():
			cast.lay_area(thing.shadow(silhouettes))
		var landed := _px(fall.own) + _px(fall.street)
		for lot: Rect2i in fall.onto:
			var caught := _px(fall.onto[lot] as ShadeArea)
			landed += caught
			var line := "%.0f px2 from %s onto %s" % [caught, building.lot_rect(), lot]
			if roof.is_one_with(roofs[lot] as RoofShadows.Roof):
				pieces.append(line)
			else:
				lower.append(line)
		if _px(cast) - landed > 2.0:
			stopped.append("%.0f px2 from %s" % [_px(cast) - landed, building.lot_rect()])
	_report.append("shadows that fall onto another building's roof: %d %s" % [lower.size(), lower])
	_report.append("shadows that run onto another piece of the same roof: %d %s" % [pieces.size(), pieces])
	_report.append("shadows a taller building stops a part of: %d %s" % [stopped.size(), stopped])
