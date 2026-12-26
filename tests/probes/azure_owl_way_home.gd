extends RefCounted
## The walk home's arrow (`WayHome`) over whole days of generated cities. Printed, not asserted; not a suite, run by
## name, the days given as `seed:day` pairs:
##
##     AZURE_OWL_DAYS="2:4,11:4" tools/test.sh probes/azure_owl_way_home.gd     (prints WAY_HOME lines)
##
## Each day is booted as the game boots it, the way made ready at its start, then every unit of the day drawn, as if
## she had walked everywhere, and the way asked. What a line says:
##
## - **alone**: of the ground home can be walked to from over what the day shuts (`DayReach.shut()`), every third tile
##   each way, the share with no arrow; and of the ground inside a body's or a catch's painted disc on which nothing
##   stands, from which she can step to such ground, the share with none.
## - **shut streets**: of the streets shut to her that home can be walked to from round every one of them, how many the
##   arrow leads through, from the lane beside either end of the street.
## - **followed**: the arrow followed tile by tile from `PLACES` random places of that ground. *home*: it came to her
##   door, a body on her lane that is no barrier passed as if it were not there. *into a barrier*: it ran her straight into a body or a closed tile at which the turn-back thought would send
##   her back. *through though a way round*: it led her past such a body by the road although home can be walked to
##   from there round every street shut to her; *through, the only way*: the same where it cannot.
## - **made ready**: the work at the day's start, in ms.
## - **ticks**: the thought's work a tick, in ms, until there was an arrow, asked every eight tiles of a walk home across
##   the city with the units drawn as she comes near them, and then once after every other unit of the day was drawn
##   between two ticks, which no walk does.
##
## The barriers and the ground round them are worked out here from the map alone, never asked of `WayHome`.

const Boot := preload("res://tests/booted_main.gd")
const MapCache := preload("res://tests/city_map_cache.gd")
const Seat := preload("res://tests/seat.gd")
const PLACES := 96
const MOST_TICKS := 400
const _STEPS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

var _map: CityMap
var _reach: DayReach
var _way: WayHome
var _streets: ShutStreets
## The rows across a street shut to her that a barrier of it stands on, and the bodies those barriers are, tile -> true.
var _barred_rows := {}
var _barriers := {}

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
	_streets = ShutStreets.new(_map)
	_way = WayHome.new(_map, func() -> DayReach: return _reach, ShutStreets.new(_map))
	_way.begin_walk()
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
	_find_the_barriers()
	_say_the_ticks("%s ticks, every unit drawn at once" % label, _ticks_from(_far_corner()))
	_count_the_ground(label)
	_enter_the_shut_streets(label)
	_follow_it(label, seed_value * 100 + day)
	_way = null
	_reach = null
	_streets = null
	_map = null
	booted.free_all()
	seat.end()

## A tile of open ground far from her home with a walk to it, which crosses much of the city.
func _far_corner() -> Vector2i:
	var foot := _led_home(_reach.shut())
	var best := _map.home_tile()
	for segment in _map.street_segments():
		var tile := segment.tile_rect().position
		if foot.steps_from(tile) > foot.steps_from(best) and not _reach.is_shut(tile):
			best = tile
	return best

## Her walk home from there, the units ahead of her drawn at every stop as they are when she comes near them, and the
## thought asked at each.
func _walk_toward_her_home(label: String, events: EventManager) -> void:
	var at := _far_corner()
	var walk := _led_home(_reach.shut()).walk_from(at, Vector2i.UP)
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
		step = _way.toward(tile, Vector2.ZERO)
		ticks.append((Time.get_ticks_usec() - began) / 1000.0)
	return ticks

func _say_the_ticks(what: String, ticks: Array[float]) -> void:
	var sorted := ticks.duplicate()
	sorted.sort()
	print("%s: %d, median %.2f ms, one in twenty over %.2f, most %.2f" % [what, ticks.size(), sorted[sorted.size() / 2],
			sorted[sorted.size() * 19 / 20], sorted.back()])

## The arrow from `tile`, waited for while the way is worked out anew.
func _arrow(tile: Vector2i, standing := Vector2i.ZERO) -> Vector2i:
	for i in 120:
		var step := _way.toward(tile, Vector2.ZERO, standing)
		if step != Vector2i.ZERO:
			return step
		_way.carry_on()
	return Vector2i.ZERO

func _count_the_ground(label: String) -> void:
	var foot := _led_home(_reach.shut())
	var asked := 0
	var alone := 0
	var in_discs := 0
	var alone_in_discs := 0
	var on_foot := Mover.on_foot()
	var first: Array[Vector2i] = []
	for y in range(0, _map.size_in_tiles().y, 3):
		for x in range(0, _map.size_in_tiles().x, 3):
			var tile := Vector2i(x, y)
			if not _map.passable(tile, on_foot) or _map.home_tile_rect().has_point(tile):
				continue
			if _reach.is_shut(tile):
				if _steps_out(tile, foot) < 0:
					continue
				in_discs += 1
				if _arrow(tile) == Vector2i.ZERO:
					alone_in_discs += 1
			elif foot.steps_from(tile) > 0:
				asked += 1
				if _arrow(tile) == Vector2i.ZERO:
					alone += 1
					first.append(tile)
	print("%s alone: %d of %d (%.1f%%), in discs %d of %d %s" % [label, alone, asked, 100.0 * alone / maxi(1, asked),
			alone_in_discs, in_discs, first.slice(0, 4)])

## How many tiles she walks from inside a painted disc to ground `foot` reaches, below zero for none within twelve.
func _steps_out(tile: Vector2i, foot: WayOnFoot) -> int:
	var seen := {tile: 0}
	var queue: Array[Vector2i] = [tile]
	var on_foot := Mover.on_foot()
	var head := 0
	while head < queue.size():
		var here := queue[head]
		head += 1
		if not _reach.is_shut(here) and foot.steps_from(here) >= 0:
			return seen[here]
		if int(seen[here]) >= 12:
			continue
		for step in _STEPS:
			if not seen.has(here + step) and _map.passable(here + step, on_foot):
				seen[here + step] = int(seen[here]) + 1
				queue.append(here + step)
	return -1

func _led_home(shut: Dictionary) -> WayOnFoot:
	var foot := WayOnFoot.new(_map)
	foot.lead_to(_map.rect_tiles(_map.home_tile_rect()), shut)
	return foot

## Whether the turn-back thought would send her back at a body or a closed tile on `tile`: a body's own tile, where it
## stands, is the one it is asked of.
func _is_a_barrier(tile: Vector2i) -> bool:
	return _map.is_closed(tile) or ((_map.is_obstructed(tile) or _map.soft_sealed_tiles().has(tile)) \
			and _streets.shuts_its_street(tile))

func _find_the_barriers() -> void:
	_barred_rows = {}
	_barriers = {}
	for segment in _map.street_segments():
		var ground := segment.tile_rect()
		if not _streets.is_shut(ground.position):
			continue
		var bodies: Array[Vector2i] = []
		for tile in _map.rect_tiles(ground):
			if not _is_a_barrier(tile):
				continue
			bodies.append(tile)
			var row := Rect2i(tile.x, ground.position.y, 1, ground.size.y) if segment.horizontal \
					else Rect2i(ground.position.x, tile.y, ground.size.x, 1)
			for across in _map.rect_tiles(row):
				_barred_rows[across] = true
		# The whole body a barrier's tile is of, which a seal's own tiles are one row of.
		while not bodies.is_empty():
			var tile: Vector2i = bodies.pop_back()
			if _barriers.has(tile):
				continue
			_barriers[tile] = true
			for step in _STEPS:
				if ground.has_point(tile + step) and _map.is_obstructed(tile + step) and _reach.is_shut(tile + step):
					bodies.append(tile + step)

## The ground home can be walked to from round every barrier's row as well.
func _clear_ground() -> WayOnFoot:
	var with_rows := _reach.shut()
	with_rows.merge(_barred_rows)
	return _led_home(with_rows)

func _enter_the_shut_streets(label: String) -> void:
	var clear := _clear_ground()
	var asked := 0
	var led_through: Array[String] = []
	for segment in _map.street_segments():
		var ground := segment.tile_rect()
		if not _streets.is_shut(ground.position):
			continue
		var is_led_through := ""
		var is_asked := false
		for tile in _map.rect_tiles(ground):
			if _barred_rows.has(tile) or not _map.passable(tile, Mover.on_foot()) or clear.steps_from(tile) <= 0:
				continue
			is_asked = true
			var step := Vector2i.ZERO
			var at := tile
			for i in 60:
				step = _arrow(at, step)
				if step == Vector2i.ZERO or is_led_through != "" or not ground.has_point(at):
					break
				var next := at + step
				if _barriers.has(next) or _barred_rows.has(next):
					is_led_through = "%s step %s" % [at, step]
				at = next
		asked += 1 if is_asked else 0
		if is_led_through != "":
			led_through.append(is_led_through)
	print("%s shut streets: %d, led through %d %s" % [label, asked, led_through.size(), led_through])

func _follow_it(label: String, seed_value: int) -> void:
	var shut := _reach.shut()
	var open := _led_home(shut)
	var clear := _clear_ground()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var counts := {"home": 0, "into a barrier": 0, "through though a way round": 0, "through, the only way": 0, "other": 0}
	var said: Array[String] = []
	var places := 0
	while places < PLACES:
		var tile := Vector2i(rng.randi_range(0, _map.size_in_tiles().x - 1), rng.randi_range(0, _map.size_in_tiles().y - 1))
		if shut.has(tile) or not _map.passable(tile, Mover.on_foot()) or open.steps_from(tile) <= 0:
			continue
		places += 1
		var from := tile
		var step := Vector2i.ZERO
		var end := "other"
		var went_through := false
		for i in 2500:
			# At her door the day is won as she comes to it; her own doorstep's body is still there on a day nobody walked.
			if _map.home_tile_rect().grow(2).has_point(tile):
				end = "home"
				break
			# On a body's own tiles, where she cannot stand, she goes on as she came.
			if _map.passable(tile, Mover.on_foot()) or step == Vector2i.ZERO:
				step = _arrow(tile, step)
			if step == Vector2i.ZERO:
				break
			var next := tile + step
			if _barriers.has(next):
				end = "into a barrier"
				break
			if _barred_rows.has(next) and not _barred_rows.has(tile):
				var kind := "through though a way round" if clear.steps_from(tile) > 0 and not went_through \
						else "through, the only way"
				counts[kind] += 1
				went_through = true
				if kind == "through though a way round":
					said.append("%s from %s" % [tile, from])
			elif not _barred_rows.has(next):
				went_through = false
			tile = next
		counts[end] += 1
		if end != "home":
			said.append("%s: %s from %s step %s" % [end, tile, from, step])
	print("%s followed: %s %s" % [label, counts, said.slice(0, 4)])
