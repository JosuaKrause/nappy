extends RefCounted
## The walk home's arrow followed by her with the stroller, in the running game: her own body and her pram's, moved by
## the keys, among the day's own bodies, with every thought of the game asked. Printed, not asserted; not a suite, run
## by name, the days given as `seed:day` pairs:
##
##     AZURE_OWL_DAYS="101:1,2:4" tools/test.sh probes/azure_owl_walked_with_the_stroller.gd     (prints WALKED lines)
##
## `AZURE_OWL_PLACES` are places to start from in place of the ones the probe picks, each `seed:day:x:y:way` with a way
## of `l`, `r`, `u` or `d`; `AZURE_OWL_WALKS` how many before a barrier it picks on a day (20) and
## `AZURE_OWL_OTHERS` how many of each other kind (20); `AZURE_OWL_LAG` how long she takes to answer an arrow, in
## seconds (0.3).
##
## **The kinds of start.** *before a barrier*: a sidewalk tile six tiles before a barrier that shuts its street, walking
## toward it. *calm*: any calm ground. *street*: any sidewalk. The baby falls asleep at once, and as a thought ends the
## walk is begun again where she stands, so that she is led on for `SECONDS`.
##
## **How she walks**: the way the arrow says, `AZURE_OWL_LAG` after it says it; with the house alone or another thought
## up, on as she went. Passers-by shove her aside as they brush past: more than `SHOVED` px off the line she goes along
## she steers back to it.
##
## **What is counted.** Each is a failing of the arrow but *home*:
## - *crosswalk*: "I shouldn't walk in the road" goes up while the arrow stands or within `JUST_NOW` of it.
## - *turn back*: the same of "I'd better turn back".
## - *held*: the arrow says a way she goes and cannot, for `HELD` or longer, though she lines herself up with the middle
##   of her lane. A checkpoint that holds her for her papers is none.
## - *on the road*: walks on which the arrow stood while she was on the carriageway off a crosswalk.
## - *flicker*: the house alone gives way to an arrow, or an arrow to the house alone, in under a second, but for
## - *shut*: an arrow that stood for less than that and went because the walk it went up for has been shut since, by a
##   unit that drew as she came near or by what came to stand in a street. It has become wrong, so it is no failing.
## - *home*: she came to her door.
## And how long the cloud stood with an arrow and with the house alone, in all.

const Boot := preload("res://tests/booted_main.gd")
const MapCache := preload("res://tests/city_map_cache.gd")
const Seat := preload("res://tests/seat.gd")
const BUS := preload("res://src/autoload/event_bus.gd")
const SECONDS := 14.0
const JUST_NOW := 0.6
const HELD := 0.6
## How long she is held before she lines herself up.
const HELD_AT_FIRST := 0.1
const SHOVED := 6.0
const READ := 0.95
const BEFORE := 6
const WAYS := {"l": Vector2i.LEFT, "r": Vector2i.RIGHT, "u": Vector2i.UP, "d": Vector2i.DOWN}
const KEYS := {Vector2i.LEFT: "move_left", Vector2i.RIGHT: "move_right", Vector2i.UP: "move_up", Vector2i.DOWN: "move_down"}
const COUNTED: Array[String] = ["crosswalk", "turn back", "held", "on the road", "flicker", "shut", "home"]

## A ledger every hint always has a show left in.
class _Endless extends HintLedger:
	## Overrides HintLedger.has_shows_left.
	func has_shows_left(_id: StringName, _shows: int) -> bool:
		return true

## One start: where, which way she walks, and what kind it is.
class _Start extends RefCounted:
	var tile := Vector2i.ZERO
	var way := Vector2i.ZERO
	var kind := ""

	func _init(at: Vector2i, goes: Vector2i, of_kind: String) -> void:
		tile = at
		way = goes
		kind = of_kind

var _t: TestRunner
var _map: CityMap
var _events: EventManager
var _her: Stroller
var _watch: HintWatch
var _sleeps := false
var _lag := 0.3
## The day's label, and the counts by kind of start.
var _label := ""
var _counts := {}
# What stands over her now, as the watch tells it, and since when.
var _clock := 0.0
var _up := &""
var _arrow := Vector2i.ZERO
var _since := 0.0
var _arrow_last := -10.0
var _said: Array[String] = []
var _found := {}
var _home: WayHome
## The walk home the arrow that stands went up for, as far as it had to be right.
var _went_up_for: Array[Vector2i] = []

func run(t: TestRunner) -> void:
	_t = t
	if OS.get_environment("AZURE_OWL_LAG") != "":
		_lag = float(OS.get_environment("AZURE_OWL_LAG"))
	await PhysicsTicks.settle(t)
	for place in OS.get_environment("AZURE_OWL_PLACES").split(",", false):
		var words := place.split(":")
		await _a_day(int(words[0]), int(words[1]),
				[_Start.new(Vector2i(int(words[2]), int(words[3])), WAYS[words[4]], "given")])
	for pair in OS.get_environment("AZURE_OWL_DAYS").split(",", false):
		var words := pair.split(":")
		await _a_day(int(words[0]), int(words[1]), [])

func _a_day(seed_value: int, day: int, starts: Array[_Start]) -> void:
	var seat := Seat.new(_t, Callable())
	var booted: Boot.Booted = await seat.boot(_t, "user://zz_walked.json",
			["--seed", str(seed_value), "--day", str(day), "--invincible", "--day-length", "100000"], null, true, MapCache.source())
	await Boot.press_title(_t, booted.main, "Tap")
	await PhysicsTicks.pass_ticks(_t, 2)
	await Boot.wait_out_her_door(_t, booted.main)
	await PhysicsTicks.pass_ticks(_t, 30)
	var city := Boot.city(booted.main)
	_map = city.map()
	_events = city.find_children("*", "EventManager", true, false)[0]
	_her = Boot.player(booted.main)
	(city.find_children("*", "HintWatch", true, false)[0] as HintWatch).set_physics_process(false)
	_label = "WALKED seed %d day %d" % [seed_value, day]
	_counts = {}
	_stand_the_watch()
	if starts.is_empty():
		starts = _picked(seed_value * 100 + day)
	for start in starts:
		await _a_walk(start)
	for kind: String in _counts:
		print("%s %s: %s" % [_label, kind, _counts[kind]])
	_watch.free()
	_home = null
	_map = null
	_events = null
	_her = null
	booted.free_all()
	seat.end()

func _stand_the_watch() -> void:
	var builder := SimulationBuilder.new(Shipped.rows())
	builder._the_baby_sleeps = func() -> bool: return _sleeps
	var bus := BUS.new()
	bus.thought_put_up.connect(_on_up)
	bus.thought_taken_down.connect(_on_down)
	_watch = HintWatch.new()
	_watch.add_child(bus)
	_watch.use_bus(bus)
	var watchers := builder._hint_watchers(_map, _events)
	for watcher in watchers:
		if watcher is HeadHomeWatcher:
			_home = (watcher as HeadHomeWatcher)._home
	_watch.setup(_Endless.new(), watchers, WalkThoughtsBySeed._Pictures.new(),
			WalkThoughtsBySeed._Signs.new(), WalkThoughtsBySeed._Bubble.new())
	_t.add_child(_watch)
	_watch.use_player(_her)
	_watch.begin_walk(null)
	_watch.get_ready()

# ------------------------------------------------------------------ where she starts ---

func _picked(seed_value: int) -> Array[_Start]:
	var most := _told("AZURE_OWL_WALKS")
	var others := _told("AZURE_OWL_OTHERS")
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var barriers: Array[_Start] = []
	var streets := ShutStreets.new(_map)
	for street in _map.street_segments():
		var ground := street.tile_rect()
		var rows := streets.barred_rows(ground.position)
		var along := Vector2i.RIGHT if street.horizontal else Vector2i.DOWN
		for row in rows:
			for way: Vector2i in [along, -along]:
				for tile in _map.rect_tiles(row):
					if rows.any(func(other: Rect2i) -> bool: return other.has_point(tile - way)):
						continue
					if _is_a_start(tile - way * BEFORE, GameEnums.TileType.SIDEWALK):
						barriers.append(_Start.new(tile - way * BEFORE, way, "before a barrier"))
	var starts: Array[_Start] = []
	while starts.size() < most and not barriers.is_empty():
		starts.append(barriers.pop_at(rng.randi_range(0, barriers.size() - 1)))
	for kind: String in ["calm", "street"]:
		var found := 0
		var tries := 0
		while found < others and tries < 100000:
			tries += 1
			var tile := Vector2i(rng.randi_range(2, _map.size_in_tiles().x - 3), rng.randi_range(2, _map.size_in_tiles().y - 3))
			if kind == "calm" and not Tile.is_calm(_map.tile_at(tile)):
				continue
			if not _is_a_start(tile, _map.tile_at(tile) if kind == "calm" else GameEnums.TileType.SIDEWALK):
				continue
			found += 1
			var way := _map.street_runs_along(tile)
			if way == Vector2i.ZERO:
				way = [Vector2i.LEFT, Vector2i.UP][rng.randi_range(0, 1)]
			starts.append(_Start.new(tile, way if rng.randf() < 0.5 else -way, kind))
	return starts

func _told(name: String) -> int:
	return int(OS.get_environment(name)) if OS.get_environment(name) != "" else 20

func _is_a_start(tile: Vector2i, type: GameEnums.TileType) -> bool:
	return _map.tile_at(tile) == type and _map.passable(tile, Mover.on_foot())

# -------------------------------------------------------------------------- the walk ---

func _a_walk(start: _Start) -> void:
	_let_go()
	_sleeps = false
	_her.global_position = _map.tile_to_world(start.tile)
	_events.draw_the_ground_round(_her.global_position, 900.0)
	# She already walks the way she goes as the baby falls asleep.
	_steer(start.way)
	await PhysicsTicks.pass_ticks(_t, 8)
	_her.global_position = _map.tile_to_world(start.tile)
	_watch.begin_walk(null)
	_clock = 0.0
	_up = &""
	_arrow = Vector2i.ZERO
	_since = 0.0
	_arrow_last = -10.0
	_said = []
	_found = {"house": 0.0, "arrow": 0.0}
	var walk := {"goes": start.way, "to_go": start.way, "due": 0.0, "held": 0.0, "lines_up": false,
			"line": _her.global_position, "at": _her.global_position}
	await PhysicsTicks.pass_ticks_faster(_t, PhysicsTicks.ticks_for(SECONDS), PhysicsTicks.FASTER,
			func(_ran: int) -> bool: return _a_tick(walk))
	_let_go()
	var counts: Dictionary = _counts.get_or_add(start.kind, {"walks": 0, "house": 0.0, "arrow": 0.0})
	counts["walks"] += 1
	for what: String in ["house", "arrow"]:
		counts[what] = snappedf(float(counts[what]) + float(_found[what]), 0.1)
	var failed := false
	for what in COUNTED:
		counts[what] = int(counts.get(what, 0)) + (1 if _found.has(what) else 0)
		failed = failed or (not what in ["home", "shut"] and _found.has(what))
	if failed or start.kind == "given":
		print("%s %s from %s %s: %s | %s" % [_label, start.kind, start.tile, start.way, _found, " ".join(_said)])

## One tick of her walk; true where it is over.
func _a_tick(walk: Dictionary) -> bool:
	var delta := Engine.time_scale / Engine.physics_ticks_per_second
	_clock += delta
	# Awake on the walk's first tick, asleep from the next; a thought that has ended is begun again.
	if _up == &"" and _sleeps and _clock - _since > 0.3:
		_sleeps = false
		_since = _clock
		_watch.begin_walk(null)
	elif not _sleeps:
		_sleeps = true
		_since = _clock
	var tile := _map.world_to_tile(_her.global_position)
	if _map.home_tile_rect().grow(1).has_point(tile):
		_found["home"] = true
		return true
	var moved := _her.global_position.distance_to(walk["at"] as Vector2)
	walk["at"] = _her.global_position
	if _up == &"head_home":
		_found["house" if _arrow == Vector2i.ZERO else "arrow"] += delta
	if _up == &"head_home" and _arrow != Vector2i.ZERO:
		_arrow_last = _clock
		if _map.tile_at(tile) == GameEnums.TileType.ROAD:
			_fail("on the road")
		if walk["to_go"] != _arrow:
			walk["to_go"] = _arrow
			walk["due"] = _clock + _lag
	if walk["goes"] != walk["to_go"] and _clock >= float(walk["due"]):
		walk["goes"] = walk["to_go"]
		walk["line"] = _her.global_position
		_steer(walk["goes"] as Vector2i)
	var is_held: bool = _up == &"head_home" and _arrow != Vector2i.ZERO and _arrow == walk["goes"] and moved < 1.0 \
			and not _her.is_detained()
	walk["held"] = float(walk["held"]) + delta if is_held else 0.0
	if float(walk["held"]) >= HELD:
		_fail("held")
	var way := walk["goes"] as Vector2i
	if float(walk["held"]) >= HELD_AT_FIRST:
		walk["line"] = _map.tile_to_world(tile)
	var off := (walk["line"] as Vector2) - _her.global_position
	off -= Vector2(way) * off.dot(way)
	var goes_back := off.length() > (1.0 if walk["lines_up"] else SHOVED)
	if goes_back:
		_steer(way)
		_step_aside(off)
	elif walk["lines_up"]:
		_steer(way)
	walk["lines_up"] = goes_back
	return false

func _on_up(id: StringName, direction: Vector2i, _about: StringName, _thing: int, _called: StringName) -> void:
	var tile := _map.world_to_tile(_her.global_position)
	if id != &"head_home" and id != _up and _clock - _arrow_last < JUST_NOW:
		if id == &"use_zebra":
			_fail("crosswalk")
		elif id == &"turn_back":
			_fail("turn back")
	if id == &"head_home" and _up == id and (direction == Vector2i.ZERO) != (_arrow == Vector2i.ZERO) and _clock - _since < READ:
		_fail("shut" if direction == Vector2i.ZERO and not _home._ground.is_open(_went_up_for) else "flicker")
	if id == &"head_home" and direction != Vector2i.ZERO and (_up != id or _arrow == Vector2i.ZERO):
		_went_up_for = _home._way.walk_from(tile, direction, WayHome.GOES_UP_RIGHT_FOR)
	if id != _up or (direction == Vector2i.ZERO) != (_arrow == Vector2i.ZERO):
		_since = _clock
	_up = id
	_arrow = direction
	_said.append("%.1f %s%s at %d,%d" % [_clock, id, "" if direction == Vector2i.ZERO else " %s" % WAYS.find_key(direction), tile.x, tile.y])

func _on_down() -> void:
	_up = &""
	_arrow = Vector2i.ZERO
	_since = _clock
	_said.append("%.1f -" % _clock)

func _fail(what: String) -> void:
	if not _found.has(what):
		_found[what] = true
		_said.append("[%s]" % what)

func _steer(way: Vector2i) -> void:
	_let_go()
	if KEYS.has(way):
		Input.action_press(KEYS[way] as String)

## A step to the side, back to the line she goes along, `off` from where she is.
func _step_aside(off: Vector2) -> void:
	var aside := Vector2i(off.sign()) if absf(off.x) < 0.01 or absf(off.y) < 0.01 else Vector2i.ZERO
	if KEYS.has(aside):
		Input.action_press(KEYS[aside] as String)

func _let_go() -> void:
	for way: Vector2i in KEYS:
		Input.action_release(KEYS[way] as String)
