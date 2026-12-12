extends RefCounted
## Measurement probe for the way-across rule (`WayAcrossRule`, inbox #2139 in gentle-badger): **what the day places
## and what stands where a line through a junction box her routes cross has no way across the street**, on the cities
## and streams of `placement_rows.gd` (`PlacementProbeDay`, each day handed its tutorial route as the game hands it).
## Not a suite: it prints, so it lives under `tests/probes/` and runs only by name:
##
##     WA_DAYS=1:14 WA_SEEDS=40 tools/test.sh probes/way_across_measures.gd
##
## Each day of each city is planned twice, as main plans it (`WA_MODE` main: the way-across rule and the line
## questions of the spoilers and scars are left out by the scratch switch `ZZ_NO_WAY`, which no committed
## code carries unless a branch measuring the rule adds it) and with the rule (rule), and the ground
## (`RouteLineGround`) is asked what is left. Prints `WA day mode key... count`, a count a line, summed over
## the day's cities: lines and the lines with no way across (with everything standing, with nothing standing, by what
## alone decides the line), the rows the rule would refuse among what stands, placed, met on a route, live inside
## `Tuning.EVENT_STREAM_RADIUS` and on screen by row (the balance skill's four measurements), walls by distance from a
## route box, and the used parks' spoilers. Environment: WA_DAYS "1:14", WA_SEEDS 40, WA_FROM 0, WA_MODES "main,rule".

var _counts := {}
var _rows := {}
var _row_names: Array[String] = []

func run(t: TestRunner) -> void:
	var span := _env("WA_DAYS", "1:14").split(":")
	var seeds := int(_env("WA_SEEDS", "40"))
	var from := int(_env("WA_FROM", "0"))
	var modes := _env("WA_MODES", "main,rule").split(",")
	var started := Time.get_ticks_msec()
	for day in range(int(span[0]), int(span[1]) + 1):
		_counts = {}
		for i in range(from, from + seeds):
			var before := {}
			for mode in modes:
				OS.set_environment("ZZ_NO_WAY", "1" if mode == "main" else "0")
				var by_id := _one(t, day, i, mode)
				if mode == "main":
					before = by_id
				elif not before.is_empty():
					for id: String in before:
						var lost := int(before[id]) - int(by_id.get(id, 0))
						_add("%s net-fewer-in-a-city %s" % [mode, id], lost)
					for id: String in by_id:
						if not before.has(id):
							_add("%s net-fewer-in-a-city %s" % [mode, id], -int(by_id[id]))
			print("WP day %d seed %d at %d s" % [day, i, (Time.get_ticks_msec() - started) / 1000])
		OS.unset_environment("ZZ_NO_WAY")
		var keys := _counts.keys()
		keys.sort()
		for key: String in keys:
			print("WA %d %s %s" % [day, key, _counts[key]])
	t.check(true, "a probe asserts nothing")

func _env(name: String, otherwise: String) -> String:
	var value := OS.get_environment(name)
	return value if value != "" else otherwise

func _add(key: String, by: float = 1.0) -> void:
	_counts[key] = float(_counts.get(key, 0.0)) + by

## Plans one day of city `i` under `mode` and counts it; answers the placed rows by id.
func _one(t: TestRunner, day: int, i: int, mode: String) -> Dictionary:
	var the_day := PlacementProbeDay.prepared(day, i, "placement_rows", t, true)
	var map := the_day.map
	var dawn: DawnContext = the_day.call("_planned", false)
	var plans := dawn.events().placements()
	var standing: Array[EventPlan] = []
	standing.assign(the_day.get("_standing"))
	var seals: Array[EventPlan] = []
	seals.assign(the_day.get("_seals"))
	var all: Array[EventPlan] = plans.duplicate()
	all.append_array(standing)
	_add("%s days" % mode)
	_count_the_spoilers(mode, dawn)
	var by_id := _count_the_four_measures(mode, the_day, plans)
	_count_the_walls(mode, the_day, plans)
	_count_the_lines(mode, the_day, all, seals, standing)
	the_day.city.free()
	return by_id

func _count_the_spoilers(mode: String, dawn: DawnContext) -> void:
	var calm := dawn.calm()
	var spoiled := 0
	for block in calm.used():
		if dawn.events().is_spoiled(block):
			spoiled += 1
		_add("%s used-areas" % mode)
		for plan in dawn.events().spoilers_of(block):
			_add("%s spoilers-of-a-used-area %s" % [mode, plan.row_id()])
	_add("%s used-areas-spoiled" % mode, spoiled)

func _count_the_four_measures(mode: String, the_day: PlacementProbeDay, plans: Array[EventPlan]) -> Dictionary:
	var map := the_day.map
	var placed: Array[EventPlan] = []
	var by_id := {}
	var index_of := PackedInt32Array()
	for plan in plans:
		if not plan.is_placed():
			continue
		placed.append(plan)
		var id := plan.row_id()
		by_id[id] = int(by_id.get(id, 0)) + 1
		if not _rows.has(id):
			_rows[id] = _row_names.size()
			_row_names.append(id)
		index_of.append(int(_rows[id]))
		_add("%s placed %s" % [mode, id])
		_add("%s placed ALL" % mode)
		if the_day.corridor.depth(map.world_to_tile(plan.placed_at())) == 0:
			_add("%s on-route %s" % [mode, id])
			_add("%s on-route ALL" % mode)
	var stream := PackedInt32Array()
	stream.resize(_row_names.size())
	var screen := PackedInt32Array()
	screen.resize(_row_names.size())
	var most_stream := 0
	var most_screen := 0
	var cells := 0
	var radius := Tuning.EVENT_STREAM_RADIUS
	var half := Tuning.VIEW_HALF_EXTENT
	var tree := the_day.tree()
	for cell in tree.cells():
		var her := tree.cell_centre(cell)
		var in_stream := 0
		var on_screen := 0
		for k in placed.size():
			var d := placed[k].placed_at() - her
			if absf(d.x) > radius or absf(d.y) > radius:
				continue
			if d.length() <= radius:
				in_stream += 1
				stream[index_of[k]] += 1
			if absf(d.x) <= half.x and absf(d.y) <= half.y:
				on_screen += 1
				screen[index_of[k]] += 1
		most_stream = maxi(most_stream, in_stream)
		most_screen = maxi(most_screen, on_screen)
		_add("%s stream-sum ALL" % mode, in_stream)
		_add("%s screen-sum ALL" % mode, on_screen)
		cells += 1
	_add("%s cells" % mode, cells)
	_add("%s stream-most" % mode, most_stream)
	_add("%s screen-most" % mode, most_screen)
	for k in _row_names.size():
		if stream[k] > 0:
			_add("%s stream-sum %s" % [mode, _row_names[k]], stream[k])
		if screen[k] > 0:
			_add("%s screen-sum %s" % [mode, _row_names[k]], screen[k])
		if stream[k] > 0 or screen[k] > 0:
			_add("%s cells-of %s" % [mode, _row_names[k]], cells)
	return by_id

## Every placed plan with a wall's role, by how many tiles it stands from the nearest junction box a route crosses
## or the home street ends at (the boxes the rule asks).
func _count_the_walls(mode: String, the_day: PlacementProbeDay, plans: Array[EventPlan]) -> void:
	var map := the_day.map
	var boxes: Array[Rect2i] = []
	var home := the_day.corridor.street_it_starts_in()
	for junction in the_day.corridor.route_junctions():
		var rect := CityMap.junction_box_rect(junction)
		var crossed := home != null and (home.a == junction or home.b == junction)
		for tile in map.rect_tiles(rect):
			if the_day.corridor.carries_a_route(tile):
				crossed = true
				break
		if crossed:
			boxes.append(rect)
	if boxes.is_empty():
		return
	for plan in plans:
		if not plan.is_placed() or plan.role() != GameEnums.BlockerRole.WALL:
			continue
		var at := map.world_to_tile(plan.placed_at())
		var nearest := 1000000
		for rect in boxes:
			var dx := maxi(maxi(rect.position.x - at.x, at.x - (rect.end.x - 1)), 0)
			var dy := maxi(maxi(rect.position.y - at.y, at.y - (rect.end.y - 1)), 0)
			nearest = mini(nearest, maxi(dx, dy))
		var band := "in-the-box" if nearest == 0 else ("1-2" if nearest <= 2 else ("3-4" if nearest <= 4
				else ("5-6" if nearest <= 6 else ("7-8" if nearest <= 8 else ("9-14" if nearest <= 14
				else ("15-22" if nearest <= 22 else "23+"))))))
		_add("%s walls-by-distance %s" % [mode, band])
		if plan.row_id() == "leaf_blower" or plan.row_id() == "ice_cream_van":
			_add("%s walls-by-distance-row %s %s" % [mode, plan.row_id(), band])

## The lines of every box asked: with everything standing, with nothing, and what alone decides one that has none.
func _count_the_lines(mode: String, the_day: PlacementProbeDay, all: Array[EventPlan],
		seals: Array[EventPlan], standing: Array[EventPlan]) -> void:
	var ground := RouteLineGround.new(the_day.map, the_day.corridor)
	var pieces: Array = ground.call("_route_pieces")
	var none: Array[EventPlan] = []
	for index in pieces.size():
		var piece: Object = pieces[index]
		var is_asked: bool = piece.get("is_asked")
		var lines: Array = piece.get("lines")
		_add("%s pieces" % mode)
		if not is_asked:
			continue
		var held: Object = ground.call("_standing_among", all, index, piece, null)
		var found: int = ground.call("_ways_among", piece, held)
		if found == -1:
			_add("%s line-cut-pieces" % mode)
			continue
		var held_none: Object = ground.call("_standing_among", none, index, piece, null)
		var own: int = ground.call("_ways_among", piece, held_none)
		var everything := (1 << lines.size()) - 1
		_add("%s lines" % mode, lines.size())
		_add("%s no-way" % mode, _bits(everything & ~found))
		_add("%s no-way-by the-citys-own-ground" % mode, _bits(everything & ~own & ~found) if own != -1 else 0)
		var missing := everything & ~found & own if own != -1 else 0
		if missing == 0:
			continue
		var near: Array[EventPlan] = []
		near.assign((held.get("plans") as Array))
		var restored := 0
		for plan in near:
			var without: Array[EventPlan] = all.duplicate()
			without.erase(plan)
			var again_held: Object = ground.call("_standing_among", without, index, piece, null)
			var again: int = ground.call("_ways_among", piece, again_held)
			if again == -1:
				continue
			var gives := missing & again & ~restored
			if gives != 0:
				var kind := "judged-or-spoiler"
				if plan.is_a_mast():
					kind = "mast"
				elif seals.has(plan):
					kind = "seal"
				elif standing.has(plan):
					kind = "wall-plan"
				_add("%s no-way-by %s" % [mode, kind], _bits(gives))
				restored |= gives
		_add("%s no-way-by several-rows" % mode, _bits(missing & ~restored))
	# The rows the rule would refuse among what stands: each placed plan asked of each piece it touches.
	for plan in all:
		if not plan.counts_against_the_line():
			continue
		var around: Array[EventPlan] = all.duplicate()
		around.erase(plan)
		for index in ground.pieces_touched_by(plan):
			if not ground.keeps_the_ways_across(index, plan, around):
				_add("%s rows-the-rule-refuses ALL" % mode)
				_add("%s rows-the-rule-refuses %s" % [mode, plan.row_id()])
				break

static func _bits(mask: int) -> int:
	var count := 0
	while mask != 0:
		count += mask & 1
		mask >>= 1
	return count
