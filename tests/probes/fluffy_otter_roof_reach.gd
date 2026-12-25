extends "res://tests/probes/roofs_over_cases.gd"
## Evidence rig for fluffy-otter, a roof that reaches a little over the sidewalk behind its building
## (`Building.reach_over_the_sidewalk()`): the census of `roofs_over_cases.gd` asked of the reach alone,
## how much of every kind of thing's picture a roof's reach is drawn over (`census.txt`). "Feet inside a
## lot" reads as feet on ground the reach is drawn over, and "north of its south edge" as north of the lot.
## `rows` is the same asked of every row of the catalogue by its picture's size, `pictures` takes the shots of
## the day it is run on (`_shots()`) before and after, and `clip` films her walking along an edge.
##
##   ROOFS_MODE=census ROOFS_OUT=<dir> godot --headless --path . \
##       res://tests/probes/fluffy_otter_roof_reach.tscn -- \
##       --no-save --no-title --no-telemetry --invincible --seed <seed> --day <day>

## The strips the roofs reach over, one for each run of columns side by side.
##
## Overrides roofs_over_cases._lots_of.
func _lots_of(city: City) -> Array[Rect2]:
	var strips: Array[Rect2] = []
	for building in city.buildings():
		var north := building.position.y - (building.get("_footprint") as Vector2).y
		for col in building.columns():
			var reach: float = building.call("_reach", col)
			if reach > 0.0:
				var span := building.column_span(col)
				var strip := Rect2(span.x, north - reach, span.y - span.x, reach)
				if not strips.is_empty() and is_equal_approx(strips[-1].end.x, strip.position.x) \
						and is_equal_approx(strips[-1].position.y, strip.position.y):
					strips[-1] = strips[-1].merge(strip)
				else:
					strips.append(strip)
	return strips

## For every row of the catalogue, how many px of its picture's height the reach is drawn over: `placed` with
## its feet on the middle of the lane along the buildings of a street running across the screen, and for one that moves `at the edge`, as near the building behind as its
## body comes (`rows.txt`). A row that is only ever placed off that lane does not reach its line.
##
## Overrides roofs_over_cases._list_the_rows.
func _list_the_rows() -> void:
	var lane := Lattices.game().across().frontage_tile_px() * 0.5
	for row in CatalogueRows.every():
		var line := "%-22s %-6s" % [row.id(), "danger" if row.ends_the_day() or row.drives() else ""]
		for vertical: bool in [false, true]:
			var box := EventFootprints.drawn_box_of(row, vertical)
			if not box.has_area():
				continue
			line += " | %s %dx%d px: placed %s" % ["down the screen" if vertical else "across it",
					int(box.size.x), int(box.size.y), _covered(box, lane)]
			if row.moves() or row.pursues():
				line += ", at the edge %s" % _covered(box, EventInstance.mover_for(row).body_reach())
		_report.append(line)
		print("ROOFS_ROWS ", line)
	_write("rows.txt", _report)

## How much of the height of the picture `box`, drawn round feet `up` px north of a lot, its roof covers.
func _covered(box: Rect2, up: float) -> String:
	var covered := clampf(box.end.y - up + Lattices.game().sizes().roof_reach(), 0.0, box.size.y)
	return "%d px (%d%%)" % [int(covered), roundi(covered / box.size.y * 100.0)]

# ---------------------------------------------------------------- pictures ---

## One picture taken twice, with the roofs ending at their lots and reaching: `name`, the middle of the edge it
## is about (`edge`, a point on a lot's north edge), how big a piece of the world it shows, how far along the
## edge she stands (`INF` for a street without her) and what is posed there, each `[what, px along the edge,
## px its feet are north of the lot]`: a row of the catalogue, or `walker` for one of the street's own people.
class Shot extends RefCounted:
	var name: String
	var edge: Vector2
	var size: Vector2
	var her: float
	var posed: Array

	func _init(called: String, at: Vector2, shows: Vector2, she := INF, others: Array = []) -> void:
		name = called
		edge = at
		size = shows
		her = she
		posed = others

## As near a lot as her body comes, in px: her radius less what a building's body leaves of its north edge.
const AT_THE_EDGE := Tuning.PLAYER_BODY_RADIUS - Building.NORTH_EDGE_INSET + 0.05
## Physics ticks a place is given to stream in, and what is posed there to appear.
const STREAMING_TICKS := 90
const POSING_TICKS := 30
const CLIP_TICKS := 210
const CLIP_EVERY := 5
const CLIP_SIZE := Vector2(240.0, 104.0)

## What `ROOFS_MODE=pictures` takes of the city of seed 4242, by the day it is run on.
func _shots(city: City) -> Array[Shot]:
	var along := Vector2(4110.0, 240.0)
	match int(_word_after("--day")):
		1:
			return [Shot.new("her-and-pedestrians", along, Vector2(240.0, 104.0), 0.0,
							[["walker", -78.0, 10.0], ["walker", -48.0, 18.0], ["walker", 66.0, 10.0], ["walker", 96.0, 30.0]]),
					Shot.new("dog", along, Vector2(200.0, 104.0), -50.0, [["charging_dog", 34.0, 10.0]]),
					Shot.new("cat-and-loose-dog", along, Vector2(200.0, 104.0), 0.0,
							[["cat_dash", -60.0, 10.0], ["loose_dog", 66.0, 10.0]]),
					Shot.new("flock", along, Vector2(240.0, 140.0), -80.0, [["pigeon_flock", 30.0, 18.0]])]
		2:
			return _ends_of_a_reach(city)
		9:
			return [Shot.new("sack", Vector2(1040.0, 240.0), Vector2(160.0, 104.0), -44.0),
					Shot.new("sack-pile", Vector2(1552.0, 240.0), Vector2(160.0, 104.0), -56.0),
					Shot.new("roadblock", Vector2(2416.0, 800.0), Vector2(200.0, 160.0), -60.0),
					Shot.new("market-stall", Vector2(6544.0, 240.0), Vector2(160.0, 104.0), -56.0),
					Shot.new("scaffolding", Vector2(5328.0, 1360.0), Vector2(200.0, 130.0), -60.0)]
	return [Shot.new("night-street", along, Vector2(280.0, 120.0), 0.0,
			[["walker", -78.0, 10.0], ["walker", 70.0, 18.0]])]

## Where a reach ends or meets something else, the first of each in the city: at an alley's mouth, beside a
## building that stands across the sidewalk, over the wall that shuts a street's near end, and none over the
## one with the road behind it, an alley and a courtyard.
func _ends_of_a_reach(city: City) -> Array[Shot]:
	var map := city.map()
	var found := {}
	for building in city.buildings():
		var north := building.position.y - (building.get("_footprint") as Vector2).y
		if north < 200.0:
			continue
		var kinds := PackedStringArray()
		var turns := building.position.x
		for x in range(building.lot_rect().position.x, building.lot_rect().end.x):
			var tile := Vector2i(x, building.lot_rect().position.y - 1)
			var kind := str(GameEnums.TileType.find_key(map.tile_at(tile)))
			if kinds.is_empty() or kinds[-1] != kind:
				kinds.append(kind)
				if kinds.size() == 2:
					turns = map.grid().start_of(tile).x
		var called := "behind-" + "-".join(kinds).to_lower()
		if kinds.size() == 1 and kinds[0] == "SIDEWALK" and building.lot_rect().size.y == 2:
			called = "wall-at-the-near-end"
		elif called == "behind-sidewalk":
			turns = building.position.x + (building.get("_footprint") as Vector2).x * 0.5
			called = "corner" if map.tile_at(Vector2i(building.lot_rect().end.x, building.lot_rect().position.y)) \
					== GameEnums.TileType.ALLEY else ""
		if called != "" and not found.has(called):
			found[called] = Shot.new(called, Vector2(turns, north), Vector2(300.0, 160.0))
	var all: Array[Shot] = []
	all.assign(found.values())
	return all

func _word_after(flag: String) -> String:
	var words := OS.get_cmdline_user_args()
	var at := words.find(flag)
	return words[at + 1] if at >= 0 else ""

var _reaches := {}
var _started := false

## `ROOFS_MODE=pictures`, every shot twice, and `ROOFS_MODE=clip`, a walk.
##
## Overrides roofs_over_cases._take_the_stills.
func _take_the_stills(city: City, player: Stroller) -> void:
	if _started or _frames < BOOT_FRAMES:
		return
	_started = true
	for building in city.buildings():
		_reaches[building] = (building.get("_roof_reach") as Array[float]).duplicate()
	if _mode == "clip":
		await _film_a_walk(player)
	else:
		for shot in _shots(city):
			await _take(shot, city, player)
	get_tree().quit(0)

func _ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _take(shot: Shot, city: City, player: Stroller) -> void:
	get_tree().paused = false
	var events: EventManager = (_main.get("_city_simulation") as WorldSimulation).events()
	var at := shot.edge - Vector2(0.0, AT_THE_EDGE)
	player.reset_at(at + Vector2(shot.her if shot.her != INF else 0.0, 0.0), Vector2.RIGHT)
	await _ticks(STREAMING_TICKS)
	var stood: Array[EventInstance] = []
	if not shot.posed.is_empty():
		for instance: EventInstance in events.instances().duplicate():
			if instance.global_position.distance_to(at) < 400.0:
				events.retire(instance)
		for one: Array in shot.posed:
			if one[0] != "walker":
				var from := shot.edge + Vector2(float(one[1]) + 230.0, -float(one[2]))
				var made := events.spawn_extra(Shipped.rows().by_id(str(one[0])), from,
						PackedVector2Array([from, from + Vector2(-400.0, 0.0)]))
				stood.append(made)
		await _ticks(POSING_TICKS)
	get_tree().paused = true
	player.reset_at(at + Vector2(shot.her if shot.her != INF else 0.0, 0.0), Vector2.RIGHT)
	player.visible = shot.her != INF
	_pose(shot, stood)
	if _word_after("--day") == "14":
		city.set_daylight(0.0)
	_hide_the_screens_layers()
	for child in player.get_children():
		if child is ThoughtBubble:
			(child as ThoughtBubble).hide()
	for reaching: bool in [true, false]:
		for building: Building in _reaches:
			var none: Array[float] = []
			building.reach_over_the_sidewalk(_reaches[building] if reaching else none)
		for i in 4:
			await DrawnFrame.wait(get_tree())
		_crop(Rect2(shot.edge - Vector2(shot.size.x * 0.5, shot.size.y * 0.62), shot.size)) \
				.save_png(_out.path_join("%s-%s.png" % [shot.name, "after" if reaching else "before"]))
	for building: Building in _reaches:
		building.reach_over_the_sidewalk(_reaches[building])
	print("ROOFS_SHOT ", shot.name, " she stands at ", player.global_position)

## The street's people and the rows put where the shot has them, nobody else near the edge.
func _pose(shot: Shot, stood: Array[EventInstance]) -> void:
	if shot.posed.is_empty():
		return
	var walkers: Array[CrowdAgent] = []
	for agent: CrowdAgent in (_main.call("_crowd_now") as Crowd).agents():
		if agent.is_car():
			continue
		if absf(agent.velocity().x) > 5.0 and walkers.size() < shot.posed.size():
			walkers.append(agent)
		if agent.global_position.distance_to(shot.edge) < 260.0:
			agent.global_position.y -= 2000.0
			agent.reset_physics_interpolation()
	for one: Array in shot.posed:
		var node: Node2D = walkers.pop_front() if one[0] == "walker" else stood.pop_front()
		node.global_position = shot.edge + Vector2(float(one[1]), -float(one[2]))
		node.reset_physics_interpolation()
		node.queue_redraw()

func _crop(world: Rect2) -> Image:
	var image := get_viewport().get_texture().get_image()
	var piece := image.get_region(Rect2i(get_viewport().get_canvas_transform() * world).intersection(
			Rect2i(Vector2i.ZERO, image.get_size())))
	return piece

## Her walking east along the edge and out past its corner, with the street's own people about, a picture
## every `CLIP_EVERY` ticks.
func _film_a_walk(player: Stroller) -> void:
	var edge := Vector2(4150.0, 240.0)
	player.reset_at(edge - Vector2(0.0, AT_THE_EDGE), Vector2.RIGHT)
	await _ticks(STREAMING_TICKS)
	_hide_the_screens_layers()
	Input.action_press("move_right")
	for tick in CLIP_TICKS:
		await get_tree().physics_frame
		if tick % CLIP_EVERY == 0:
			await DrawnFrame.wait(get_tree())
			_crop(Rect2(Vector2(player.global_position.x, edge.y) - Vector2(CLIP_SIZE.x * 0.5, CLIP_SIZE.y * 0.62),
					CLIP_SIZE)).save_png(_out.path_join("walk-%03d.png" % (tick / CLIP_EVERY)))
	Input.action_release("move_right")
