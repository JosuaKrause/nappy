extends RefCounted
## **How often the walk home's thought is the house alone**, and what the arrow costs (`WayHome`), over whole days of
## generated cities. Printed, not asserted; not a suite, run by name, the days given as `seed:day` pairs:
##
##     AZURE_OWL_DAYS="2:4,11:4" tools/test.sh probes/azure_owl_way_home.gd     (prints WAY_HOME lines)
##
## Each day is booted as the game boots it and the way made ready at its start. What a line says:
##
## - **made ready**: the work at the day's start, in ms.
## - **ticks**: the thought's work a tick, in ms, until there was an arrow or for `MOST_TICKS`, asked every eight tiles
##   of a walk home across the city with the units drawn as she comes near them, and then once after every other unit
##   of the day was drawn between two ticks, which no walk does.
## - **house alone**, every unit of the day drawn: of the ground home can be walked to from over what the day shuts
##   (`DayReach.shut()`), every other tile each way whose middle she can stand on, how much an arrow would not go up
##   on, for the calm ground, the other ground off the carriageway and the road. In brackets how much of that has no
##   way home but by the road or through a gap she does not fit; on the rest something is in her lane too near for an
##   arrow to go up.
## - **wrong**: of the tiles with an arrow, those whose next tile is a road's, a barrier's or one that leaves her no
##   room, which is worked out here from the map and the reach.
##
## How she fares when she follows it is `azure_owl_walked_with_the_stroller.gd`'s to say.

const Boot := preload("res://tests/booted_main.gd")
const MapCache := preload("res://tests/city_map_cache.gd")
const Seat := preload("res://tests/seat.gd")
const MOST_TICKS := 90

var _map: CityMap
var _reach: DayReach
var _way: WayHome
var _room: HerRoom

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	for pair in OS.get_environment("AZURE_OWL_DAYS").split(",", false):
		var words := pair.split(":")
		await _one(t, int(words[0]), int(words[1]))

func _one(t: TestRunner, seed_value: int, day: int) -> void:
	var seat := Seat.new(t, Callable())
	var booted: Boot.Booted = await seat.boot(t, "user://zz_way_home.json",
			["--seed", str(seed_value), "--day", str(day), "--invincible"], null, true, MapCache.source())
	await Boot.press_title(t, booted.main, "Tap")
	await PhysicsTicks.pass_ticks(t, 2)
	var city := Boot.city(booted.main)
	_map = city.map()
	var events: EventManager = city.find_children("*", "EventManager", true, false)[0]
	_reach = events.walk_events().reach()
	var space := city.get_world_2d()
	_room = HerRoom.new(func() -> PhysicsDirectSpaceState2D: return space.direct_space_state)
	_way = _a_way(_room)
	var label := "WAY_HOME seed %d day %d" % [seed_value, day]
	var began := Time.get_ticks_usec()
	_way.get_ready()
	print("%s made ready in %.1f ms" % [label, (Time.get_ticks_usec() - began) / 1000.0])
	_walk_toward_her_home(label, events)
	var size := _map.tile_to_world(_map.size_in_tiles())
	var at := Vector2.ZERO
	while at.y < size.y:
		at.x = 0.0
		while at.x < size.x:
			events.draw_the_ground_round(at, 500.0)
			at.x += 600.0
		at.y += 600.0
	_say_the_ticks("%s ticks, every unit drawn at once" % label, _ticks_from(_far_corner()))
	_count_the_ground(label)
	_way = null
	_room = null
	_reach = null
	_map = null
	booted.free_all()
	seat.end()

func _a_way(room: HerRoom) -> WayHome:
	var way := WayHome.new(_map, func() -> DayReach: return _reach, ShutStreets.new(_map), room)
	way.begin_walk()
	return way

## A tile of open ground far from her home with a walk to it, which crosses much of the city.
func _far_corner() -> Vector2i:
	var foot := _led_home()
	var best := _map.home_tile()
	for segment in _map.street_segments():
		var tile := segment.tile_rect().position
		if foot.steps_from(tile) > foot.steps_from(best) and not _reach.is_shut(tile):
			best = tile
	return best

## Her walk home from there, the units ahead of her drawn at every stop as they are when she comes near them, and the
## thought asked at each.
func _walk_toward_her_home(label: String, events: EventManager) -> void:
	var walk := _led_home().walk_from(_far_corner(), Vector2i.UP)
	var ticks: Array[float] = []
	for i in range(0, walk.size(), 8):
		events.draw_the_ground_round(_map.tile_to_world(walk[i]), 1000.0)
		if _map.passable(walk[i], Mover.on_foot()) and not _map.home_tile_rect().has_point(walk[i]):
			ticks.append_array(_ticks_from(walk[i]))
	_say_the_ticks("%s ticks, drawn as she walks" % label, ticks)

func _ticks_from(tile: Vector2i) -> Array[float]:
	var ticks: Array[float] = []
	var step := Vector2i.ZERO
	while step == Vector2i.ZERO and ticks.size() < MOST_TICKS:
		var began := Time.get_ticks_usec()
		_way.carry_on()
		step = _way.toward(_map.tile_to_world(tile), Vector2.ZERO)
		ticks.append((Time.get_ticks_usec() - began) / 1000.0)
	return ticks

func _say_the_ticks(what: String, ticks: Array[float]) -> void:
	var sorted := ticks.duplicate()
	sorted.sort()
	print("%s: %d, median %.2f ms, one in twenty over %.2f, most %.2f" % [what, ticks.size(), sorted[sorted.size() / 2],
			sorted[sorted.size() * 19 / 20], sorted.back()])

func _led_home() -> WayOnFoot:
	var foot := WayOnFoot.new(_map)
	foot.lead_to(_map.rect_tiles(_map.home_tile_rect()), _reach.shut())
	return foot

## Whether she can stand at `at`, the pram one way or another before her.
func _stands_there(at: Vector2) -> bool:
	return [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].any(func(step: Vector2i) -> bool: return _room.is_clear(at, step, 0.0, at))

func _count_the_ground(label: String) -> void:
	var foot := _led_home()
	# Swept over the day as it is now, so that every answer is the settled one.
	_way = _a_way(_room)
	_way.get_ready()
	var ground := GroundHome.new(_map, ShutStreets.new(_map))
	ground.begin(_reach)
	while ground.is_behind():
		ground.catch_up()
	var by_foot := WayOnFoot.new(_map)
	by_foot.begin_leading_to(_map.rect_tiles(_map.home_tile_rect()), ground.laid_out())
	while not by_foot.carry_on(100000):
		pass
	var asked := {"calm": 0, "other": 0, "road": 0}
	var alone := {"calm": 0, "other": 0, "road": 0}
	var no_way := {"calm": 0, "other": 0, "road": 0}
	var wrong: Array[String] = []
	var streets := ShutStreets.new(_map)
	for y in range(0, _map.size_in_tiles().y, 2):
		for x in range(0, _map.size_in_tiles().x, 2):
			var tile := Vector2i(x, y)
			if not _map.passable(tile, Mover.on_foot()) or _map.home_tile_rect().has_point(tile) or foot.steps_from(tile) <= 0 \
					or not _stands_there(_map.tile_to_world(tile)):
				continue
			var type := _map.tile_at(tile)
			var kind := "calm" if Tile.is_calm(type) else "road" if type == GameEnums.TileType.ROAD else "other"
			asked[kind] += 1
			var step := _way.toward(_map.tile_to_world(tile), Vector2.ZERO)
			if step == Vector2i.ZERO:
				alone[kind] += 1
				if by_foot.steps_from(tile) < 0:
					no_way[kind] += 1
				continue
			var next := tile + step
			if _map.tile_at(next) == GameEnums.TileType.ROAD or not _reach.leaves_room(next) \
					or streets.barred_rows(next).any(func(row: Rect2i) -> bool: return row.has_point(next)):
				wrong.append("%s step %s" % [tile, step])
	print("%s house alone: calm %d of %d (%d no way), other ground %d of %d (%d no way), road %d of %d; wrong %d %s" % [label,
			alone["calm"], asked["calm"], no_way["calm"], alone["other"], asked["other"], no_way["other"], alone["road"],
			asked["road"], wrong.size(), wrong.slice(0, 4)])
