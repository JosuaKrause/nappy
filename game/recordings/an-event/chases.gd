extends RefCounted
## Lets the old game's events that chase, grab, investigate, flock or guard a barrier live on drawn maps, with her
## walking and running a path round each, and writes down what each was and every answer it was given. `ask_chases.gd`
## beside it asks for it.
##
## One line begins a life: `life`, its name and the map. `e` names an event of it: its number, its row, its place, its
## facing, whether it has a route and how fast it leaves. Then, step by step:
## - `h` her place, speed, whether she runs and whether a door holds her;
## - `t` a word the manager's part says to an event;
## - `a` one question of the ground, the way-finder, the way round or the crowd and its answer;
## - `o` what an ability of another module made of an event in its turn, `b` how far it asked the man to walk back and
##   `g` what it began on the barrier;
## - `s` everything asked of an event, where that is something else than before;
## - `n` what was written in the run's log, `k` what was saved as it left the world and came back.

const Lives := preload("res://game/recordings/an-event/lives.gd")

const STEP := 1.0 / 60.0
const TILE := float(Tuning.TILE_SIZE)


## The lines of the life under way and the step it is at.
class Tape extends RefCounted:
	var lines := PackedStringArray()
	var step := -1
	## Above 0 inside a question, so that what the way-finder asks of itself is not written.
	var depth := 0
	var asked := {}

	func answer(question: String, said: String) -> void:
		if depth > 0:
			return
		var key := "%d %s" % [step, question]
		if asked.get(key, null) == said:
			return
		asked[key] = said
		lines.append("a %s = %s" % [key, said])


static func f(x: float) -> String:
	return Lives._f(x)


static func v(at: Vector2) -> String:
	return Lives._v(at)


static func points(all: PackedVector2Array) -> String:
	var said := str(all.size())
	for at in all:
		said += " " + v(at)
	return said


static func bit(yes: bool) -> String:
	return "1" if yes else "0"


## The old way-finder, telling the tape what it was asked and what it answered.
class TapeNavigator extends Navigator:
	var tape: Tape

	## Overrides Navigator.clear_line.
	func clear_line(from: Vector2, to: Vector2, mover: Mover, own_tiles := {}) -> bool:
		tape.depth += 1
		var clear := super(from, to, mover, own_tiles)
		tape.depth -= 1
		tape.answer("clear %s %s" % [Lives._v(from), Lives._v(to)], "1" if clear else "0")
		return clear

	## Overrides Navigator.step.
	func step(from: Vector2, delta: Vector2, mover: Mover) -> Vector2:
		tape.depth += 1
		var moved := super(from, delta, mover)
		tape.depth -= 1
		tape.answer("step %s %s" % [Lives._v(from), Lives._v(delta)], Lives._v(from + moved))
		return moved

	## Overrides Navigator.walk.
	func walk(from: Vector2, along: PackedVector2Array, distance: float, mover: Mover) -> Navigator.Walked:
		# Written before it walks: the walk takes the points it reaches off the list it is handed.
		var question := "walk %s %s %d" % [Lives._v(from), Lives._f(distance), along.size()]
		for at in along:
			question += " " + Lives._v(at)
		tape.depth += 1
		var walked := super(from, along, distance, mover)
		tape.depth -= 1
		var said := "%s %s %s %s %s %s %d" % [Lives._v(walked.at), Lives._v(walked.heading),
				Lives._f(walked.travelled), "1" if walked.stopped else "0", Lives._v(walked.toward),
				Lives._f(walked.left), walked.points.size()]
		for at in walked.points:
			said += " " + Lives._v(at)
		tape.answer(question, said)
		return walked

	## Overrides Navigator.path.
	func path(from: Vector2, to: Vector2, mover: Mover, avoid := Rect2i(), near := 0.0) -> PackedVector2Array:
		tape.depth += 1
		var found := super(from, to, mover, avoid, near)
		tape.depth -= 1
		var said := str(found.size())
		for at in found:
			said += " " + Lives._v(at)
		tape.answer("path %s %s" % [Lives._v(from), Lives._v(to)], said)
		return found

	## Overrides Navigator.way_out.
	func way_out(from: Vector2, her: Vector2, beyond: float, mover: Mover,
			avoid := Rect2i()) -> PackedVector2Array:
		tape.depth += 1
		var found := super(from, her, beyond, mover, avoid)
		tape.depth -= 1
		var said := str(found.size())
		for at in found:
			said += " " + Lives._v(at)
		tape.answer("out %s %s %s %d %d %d %d" % [Lives._v(from), Lives._v(her), Lives._f(beyond),
				avoid.position.x, avoid.position.y, avoid.size.x, avoid.size.y], said)
		return found

	## Overrides Navigator.way_to.
	func way_to(mover: Mover, sight: Mover) -> ChaseWay:
		var round := TapeChaseWay.new(self, mover, sight)
		round.tape = tape
		return round


class TapeChaseWay extends ChaseWay:
	var tape: Tape

	## Overrides ChaseWay.tiles_from.
	func tiles_from(from: Vector2) -> int:
		var tiles := super(from)
		tape.answer("tiles %s" % Lives._v(from), str(tiles))
		return tiles

	## Overrides ChaseWay.tiles_straight_from.
	func tiles_straight_from(from: Vector2) -> int:
		var tiles := super(from)
		tape.answer("straight %s" % Lives._v(from), str(tiles))
		return tiles

	## Overrides ChaseWay.way_from.
	func way_from(from: Vector2) -> PackedVector2Array:
		var found := super(from)
		var said := str(found.size())
		for at in found:
			said += " " + Lives._v(at)
		tape.answer("way %s" % Lives._v(from), said)
		return found

	## Overrides ChaseWay.toward.
	func toward(from: Vector2, her_at: Vector2, straight: Vector2) -> Vector2:
		var along := super(from, her_at, straight)
		tape.answer("toward %s %s %s" % [Lives._v(from), Lives._v(her_at), Lives._v(straight)], Lives._v(along))
		return along


class TapeTrace extends RunTrace:
	var tape: Tape

	## Overrides RunTrace.note.
	func note(kind: String, text: String) -> void:
		if kind == "taken":
			tape.lines.append("n %d %s" % [tape.step, text])


## Notes what has become of the event by the end of the turn of an ability of another module.
class Listener extends EventBehaviour:
	var of: EventInstance
	var note: Callable
	var whose: String

	func _init(event: EventInstance, to: Callable, turn_of: String) -> void:
		of = event
		note = to
		whose = turn_of

	func step(_delta: float) -> void:
		note.call(of, whose)

	func step_leaving(_delta: float) -> void:
		note.call(of, whose)


## One life under way.
var _tape: Tape
var _map: CityMap
var _where: WhereSheIs
var _navigator: TapeNavigator
var _trace: TapeTrace
var _events: Array[EventInstance] = []
var _rows: Array[EventDef] = []
var _specs := PackedStringArray()
var _said := {}
## The walkers of the crowd, each where it starts and how it goes, in tiles and px a second.
var _walkers: Array = []
var _taken: Array[int] = []
var _set := "large"


## Every line of the `small` or the `large` set.
func record(which: String) -> PackedStringArray:
	_set = which
	var all := PackedStringArray()
	var up := Lattices.up()
	var across := Lattices.across()
	var open_size := Vector2i(60, 60)
	var streets_size := Vector2i(up.period() + up.width(), across.period() + across.width())
	var open := _draw_open(open_size)
	var streets := _draw_streets(streets_size)
	var letters := {GameEnums.TileType.BUILDING: "#", GameEnums.TileType.SIDEWALK: ".",
			GameEnums.TileType.ROAD: "=", GameEnums.TileType.CROSSING: "x"}
	for drawn: Array in [["open", open, open_size], ["streets", streets, streets_size]]:
		var map: CityMap = drawn[1]
		var size: Vector2i = drawn[2]
		for y in size.y:
			var row := ""
			for x in size.x:
				var letter: String = letters[map.tile_at(Vector2i(x, y))]
				row += letter
			all.append("map %s %s" % [drawn[0], row])
	for life: Dictionary in _lives():
		if which == "small" and not life.get("small", false):
			continue
		var map := streets if life.map == "streets" else open
		all.append_array(_live(life, map))
	return all


func _draw_open(size: Vector2i) -> CityMap:
	var map := CityMap.new(Lattices.game(), size)
	for y in size.y:
		for x in size.x:
			map.set_tile(Vector2i(x, y), GameEnums.TileType.SIDEWALK)
	return map


## A corner of the game's streets, as `lives.gd` draws it.
func _draw_streets(size: Vector2i) -> CityMap:
	var up := Lattices.up()
	var across := Lattices.across()
	var map := CityMap.new(Lattices.game(), size)
	for y in size.y:
		for x in size.x:
			var ox := up.offset_at(x)
			var oy := across.offset_at(y)
			var kind := GameEnums.TileType.BUILDING
			if oy >= 0:
				kind = GameEnums.TileType.ROAD if across.is_road(oy) else GameEnums.TileType.SIDEWALK
				if ox >= 0 and across.is_road(oy) and not up.is_road(ox):
					kind = GameEnums.TileType.CROSSING
			elif ox >= 0:
				kind = GameEnums.TileType.ROAD if up.is_road(ox) else GameEnums.TileType.SIDEWALK
			map.set_tile(Vector2i(x, y), kind)
	return map


# ------------------------------------------------------------------------------------------- the lives ---

## Each life: its `name`, its `map`, the `row` that stands at the start (a row's spec) and its place `at` in tiles, her
## `walk` (from which step on, the tile she makes for and how: "at" stands her there, "walk" and "run" walk her toward
## it), the `words` (step, event, word), the `steps` it lasts, the step it is `saved` at (`saved_man`: the man let
## out) and the crowd's `walkers`.
func _lives() -> Array[Dictionary]:
	var lives: Array[Dictionary] = []
	var here := Vector2(30.5, 23.5)
	var w := float(Lattices.up().width())
	var d := float(Lattices.across().width())

	# ---- on open ground ----
	lives.append({"name": "dog_stands", "row": "charging_dog", "walk": [[0, here + Vector2(0, 5), "at"]]})
	lives.append({"name": "dog_walked_into", "row": "charging_dog", "small": true,
			"walk": [[0, here + Vector2(8, 0.2), "at"], [1, here, "walk"]]})
	lives.append({"name": "dog_walked_from", "row": "charging_dog", "saved": 150,
			"walk": [[0, here + Vector2(5, 0), "at"], [30, here + Vector2(30, 0), "walk"]]})
	lives.append({"name": "dog_shaken", "row": "charging_dog", "small": true, "saved": 90, "steps": 420,
			"walk": [[0, here + Vector2(6, 0), "at"], [40, here + Vector2(28, 1), "run"]]})
	lives.append({"name": "dog_run_and_walk", "row": "charging_dog",
			"walk": [[0, here + Vector2(6, 0), "at"], [50, here + Vector2(28, 0), "run"],
					[120, here + Vector2(8, 0), "at"], [121, here + Vector2(28, 0), "walk"]]})
	lives.append({"name": "lesson", "row": "lesson:charging_dog", "walk": [[0, here + Vector2(0, -6), "at"]]})
	lives.append({"name": "lesson_run", "row": "lesson:charging_dog", "steps": 420,
			"walk": [[0, here + Vector2(0, -6), "at"], [60, here + Vector2(0, -22), "run"]]})
	lives.append({"name": "robber_left", "row": "alley_robbery", "small": true, "saved": 110, "steps": 420,
			"walk": [[0, here + Vector2(6, 0), "at"], [60, here + Vector2(9, 0), "walk"],
					[130, here + Vector2(4, 0), "walk"], [330, here + Vector2(12, 0), "run"]]})
	lives.append({"name": "robber_stood_by", "row": "alley_robbery", "walk": [[0, here + Vector2(0, 4), "at"]]})
	lives.append({"name": "robber_walked_into", "row": "alley_robbery",
			"walk": [[0, here + Vector2(9, 0), "at"], [5, here, "walk"]]})
	for giver: String in ["robber_giving_chase", "policeman_giving_chase", "guardsman_giving_chase",
			"van_guard_giving_chase"]:
		lives.append({"name": giver, "row": giver,
				"walk": [[0, here + Vector2(8, 1), "at"], [40, here + Vector2(20, 2), "walk"]]})
	lives.append({"name": "giver_shaken", "row": "policeman_giving_chase", "saved": 100, "steps": 420,
			"walk": [[0, here + Vector2(8, 0), "at"], [20, here + Vector2(28, 0), "run"]]})
	lives.append({"name": "door_guard", "row": "door_guard", "saved": 40,
			"walk": [[0, here + Vector2(4, 0), "at"]]})
	lives.append({"name": "door_guard_run", "row": "door_guard", "steps": 420,
			"walk": [[0, here + Vector2(5, 0), "at"], [30, here + Vector2(28, 0), "run"]]})
	lives.append({"name": "set_on_far", "row": "task_guard", "small": true, "saved": 200, "steps": 420,
			"walk": [[0, here + Vector2(10, 0), "at"], [100, here + Vector2(20, 3), "walk"]],
			"words": [[10, 0, "notice", -1.0, false]]})
	lives.append({"name": "set_on_near", "row": "task_guard",
			"walk": [[0, here + Vector2(1, 0), "at"], [90, here + Vector2(5, 0), "walk"]],
			"words": [[10, 0, "notice", 1.0, true]]})
	lives.append({"name": "set_on_warning", "row": "task_guard",
			"walk": [[0, here + Vector2(5, 0), "at"]], "words": [[40, 0, "notice", 1.0, false]]})
	lives.append({"name": "sent", "row": "task_guard_sent",
			"walk": [[0, here + Vector2(8, 0), "at"], [40, here + Vector2(25, 0), "walk"]]})
	lives.append({"name": "mark_guard", "row": "mark_guard",
			"walk": [[0, here + Vector2(8, 0), "at"], [30, here + Vector2(5, 0), "walk"]]})
	lives.append({"name": "given_up", "row": "charging_dog",
			"walk": [[0, here + Vector2(6, 0), "at"]], "words": [[60, 0, "give_up"]]})
	lives.append({"name": "forgets_her_run", "row": "policeman_giving_chase",
			"walk": [[0, here + Vector2(8, 0), "at"], [10, here + Vector2(28, 0), "run"]],
			"words": [[60, 0, "forget"], [90, 0, "forget"]]})
	lives.append({"name": "held_at_a_door", "row": "guardsman_giving_chase",
			"walk": [[0, here + Vector2(4, 0), "at"]], "held": [20, 120]})

	for barrier: String in ["roadblock", "closing_roadblock"]:
		lives.append({"name": barrier + "_back", "row": barrier, "steps": 600, "small": barrier == "roadblock",
				"walk": [[0, here + Vector2(12, 1), "at"], [1, here + Vector2(4, 1), "walk"],
						[200, here + Vector2(12, 1), "walk"], [330, here + Vector2(4, 1), "walk"]]})
		lives.append({"name": barrier + "_run", "row": barrier, "steps": 900, "saved": 600,
				"walk": [[0, here + Vector2(9, -1), "at"], [1, here + Vector2(5, -1), "walk"],
						[140, here + Vector2(30, -1), "run"]]})
		lives.append({"name": barrier + "_chasing_saved", "row": barrier, "steps": 500, "saved": 200,
				"walk": [[0, here + Vector2(-9, 1), "at"], [1, here + Vector2(-5, 1), "walk"],
						[190, here + Vector2(-20, 1), "walk"]]})

	for flock: String in ["pigeon_flock", "squirrels"]:
		lives.append({"name": flock + "_stands", "row": flock, "walk": [[0, here + Vector2(2, 0.6), "at"]]})
		lives.append({"name": flock + "_passes", "row": flock, "saved": 90,
				"walk": [[0, here + Vector2(-8, 1.4), "at"], [1, here + Vector2(20, 1.4), "walk"]]})
		lives.append({"name": flock + "_put_up", "row": flock, "steps": 600, "small": flock == "squirrels", "saved": 200,
				"walk": [[0, here + Vector2(-6, 0.1), "at"], [1, here + Vector2(20, 0.1), "walk"]]})
		lives.append({"name": flock + "_far", "row": flock, "walk": [[0, here + Vector2(20, 0), "at"]]})

	# ---- the vans and the car that stop for her and let men out ----
	for van: Array in [["abduction", 8], ["abduction", 14], ["escape_van", 14]]:
		var van_name := "%s_%d" % [van[0], van[1]]
		lives.append({"name": van_name, "row": van[0], "route": true, "day": van[1], "steps": 600,
				"small": van_name == "abduction_8", "walk": [[0, here + Vector2(6, 1.5), "at"]],
				"walkers": [[here + Vector2(5, 4), Vector2(8, 10)], [here + Vector2(9, -2), Vector2(-20, 0)]]})
		lives.append({"name": van_name + "_she_runs", "row": van[0], "route": true, "day": van[1], "steps": 700,
				"saved_man": 150, "walk": [[0, here + Vector2(6, 2), "at"], [110, here + Vector2(30, 2), "run"]],
				"walkers": [[here + Vector2(3, 5), Vector2(0, 40)]]})
	lives.append({"name": "van_nobody", "row": "abduction", "route": true, "day": 8, "steps": 500,
			"walk": [[0, here + Vector2(6, 1.5), "at"]], "walkers": []})
	lives.append({"name": "van_walks_off", "row": "abduction", "route": true, "day": 8, "steps": 700,
			"saved_man": 90, "walk": [[0, here + Vector2(6, 1.5), "at"]],
			"walkers": [[here + Vector2(4, 3), Vector2(150, 0)]]})
	lives.append({"name": "van_takes", "row": "abduction", "route": true, "day": 8, "steps": 700,
			"saved_man": 200, "walk": [[0, here + Vector2(6, 1.5), "at"]],
			"walkers": [[here + Vector2(4.5, 2), Vector2(0, 12)]]})
	for day: int in [10, 9]:
		var patrol_name := "patrol_%d" % day
		lives.append({"name": patrol_name + "_stops", "row": "hot:police_patrol:3", "route": true, "day": day,
				"steps": 800, "saved_man": 160,
				"walk": [[0, here + Vector2(5, 1.5), "at"]]})
		lives.append({"name": patrol_name + "_she_walks", "row": "hot:police_patrol:3", "route": true, "day": day,
				"steps": 900, "walk": [[0, here + Vector2(5, 2), "at"], [90, here + Vector2(15, 4), "walk"]]})
	lives.append({"name": "raid_stops", "row": "hot:night_raid:4", "route": true, "day": 12, "steps": 800,
			"walk": [[0, here + Vector2(5, 1.5), "at"]]})
	lives.append({"name": "hunt_stops_two", "row": "hot:police_patrol:4", "route": true, "day": 12, "steps": 800,
			"saved_man": 130, "walk": [[0, here + Vector2(5, 1.5), "at"]]})

	# ---- on the streets: corners, walls and sidewalks ----
	var s: Array[Dictionary] = []
	# Round the corner of a house: the chaser on the street across, her on the street up.
	s.append({"name": "dog_corner", "row": "charging_dog", "at": Vector2(w + 3.5, d - 1.5), "steps": 500,
			"walk": [[0, Vector2(w - 0.5, d - 1.5), "at"], [1, Vector2(w - 1.0, d + 8.5), "walk"]]})
	s.append({"name": "dog_corner_runs", "row": "charging_dog", "at": Vector2(w + 4.5, d - 1.5), "steps": 500,
			"saved": 100, "walk": [[0, Vector2(w, d - 1.5), "at"], [20, Vector2(w - 1.5, d - 0.5), "run"],
					[60, Vector2(w - 1.5, d + 14.5), "run"]]})
	s.append({"name": "robber_corner", "row": "alley_robbery", "at": Vector2(w + 1.5, d - 0.5), "steps": 600,
			"small": true, "walk": [[0, Vector2(w - 0.5, d - 0.5), "at"], [30, Vector2(w - 0.5, d + 1.5), "walk"],
					[220, Vector2(w - 0.5, d + 4.5), "walk"], [400, Vector2(w - 0.5, d - 0.5), "walk"]]})
	s.append({"name": "robber_behind_him", "row": "alley_robbery", "at": Vector2(w + 0.5, d + 3.5), "steps": 600,
			"saved": 250, "walk": [[0, Vector2(w - 0.5, d + 3.5), "at"], [200, Vector2(w - 0.5, d + 8.5), "walk"]]})
	for corner: Array in [[-1.0, 1.0], [1.5, 2.5], [2.5, 5.5], [0.5, 9.5]]:
		var off: float = corner[0]
		var down: float = corner[1]
		s.append({"name": "guard_round_%d" % int(down), "row": "policeman_giving_chase",
				"at": Vector2(w + 2.5 + off, d - 0.5), "steps": 600, "small": down == 2.5,
				"walk": [[0, Vector2(w - 0.5, d + down), "at"]]})
		s.append({"name": "guard_round_%d_walks" % int(down), "row": "robber_giving_chase",
				"at": Vector2(w + 2.5 + off, d - 0.5), "steps": 600, "saved": 60,
				"walk": [[0, Vector2(w - 0.5, d + down), "at"], [40, Vector2(w - 0.5, d + down + 8), "walk"]]})
	s.append({"name": "set_on_round", "row": "task_guard", "at": Vector2(w + 8.5, d - 0.5), "steps": 900,
			"saved": 300, "walk": [[0, Vector2(w - 0.5, d + 8.5), "at"]], "words": [[10, 0, "notice", -1.0, false]]})
	s.append({"name": "door_guard_corner", "row": "door_guard", "at": Vector2(w + 1.5, d - 0.5), "steps": 400,
			"walk": [[0, Vector2(w - 0.5, d + 2.5), "at"]]})
	s.append({"name": "dog_road", "row": "charging_dog", "at": Vector2(w + 6.5, 0.5), "steps": 400,
			"walk": [[0, Vector2(w + 1.5, d - 0.5), "at"], [30, Vector2(w + 1.5, d - 2.5), "walk"],
					[90, Vector2(w - 0.5, d - 2.5), "walk"]]})
	s.append({"name": "roadblock_street", "row": "roadblock", "at": Vector2(w + 6.5, d * 0.5), "steps": 900,
			"saved": 500, "walk": [[0, Vector2(w + 0.5, d - 0.5), "at"], [1, Vector2(w + 3.5, d - 0.5), "walk"],
					[200, Vector2(w - 0.5, d - 0.5), "run"], [260, Vector2(w - 0.5, d + 16.5), "run"]]})
	s.append({"name": "roadblock_street_back", "row": "closing_roadblock", "at": Vector2(w + 6.5, d * 0.5),
			"steps": 600, "walk": [[0, Vector2(w - 0.5, d - 0.5), "at"], [1, Vector2(w + 3.5, d - 0.5), "walk"],
					[150, Vector2(w - 0.5, d - 0.5), "walk"], [200, Vector2(w - 0.5, d + 3.5), "walk"]]})
	s.append({"name": "pigeons_street", "row": "pigeon_flock", "at": Vector2(w + 3.5, d - 0.5), "steps": 500,
			"saved": 130, "walk": [[0, Vector2(w - 1.5, d - 0.5), "at"], [1, Vector2(w + 12, d - 0.5), "walk"]]})
	s.append({"name": "squirrels_street", "row": "squirrels", "at": Vector2(w + 3.5, d - 0.5), "steps": 600,
			"saved": 160, "walk": [[0, Vector2(w - 1.5, d - 0.5), "at"], [1, Vector2(w + 12, d - 0.5), "walk"]]})
	s.append({"name": "van_street", "row": "abduction", "at": Vector2(w + 3.5, 1.5), "route": true, "day": 8,
			"steps": 800, "saved_man": 120, "walk": [[0, Vector2(w + 8.5, d - 0.5), "at"]],
			"walkers": [[Vector2(w + 5.5, d - 0.5), Vector2(0, 0)]]})
	s.append({"name": "patrol_street", "row": "hot:police_patrol:3", "at": Vector2(w + 3.5, 1.5), "route": true,
			"day": 10, "steps": 900,
			"walk": [[0, Vector2(w + 8.5, d - 0.5), "at"], [200, Vector2(w + 16.5, d - 0.5), "walk"]]})
	for life in s:
		life["map"] = "streets"
		lives.append(life)
	for life in lives:
		if not life.has("map"):
			life["map"] = "open"
			life["at"] = here
	return lives


# ----------------------------------------------------------------------------------------------- one life ---

func _row(spec: String, day: int) -> EventDef:
	var rows := Shipped.rows()
	var parts := spec.split(":")
	match parts[0]:
		"lesson":
			return rows.lesson_of(rows.by_id(parts[1]))
		"mark_guard":
			return rows.mark_guard()
		"door_guard":
			return rows.door_guard()
		"task_guard":
			return rows.task_guard()
		"task_guard_sent":
			return rows.task_guard_sent()
		"escape_van":
			return rows.escape_van()
		"hot":
			return rows.heated(rows.by_id(parts[1]), int(parts[2]))
		"man":
			var vehicle := _row(":".join(parts.slice(1, -1)), day)
			return rows.man_out_of(vehicle, DaySpec.for_day(int(parts[-1])))
	return rows.by_id(spec)


func _live(life: Dictionary, map: CityMap) -> PackedStringArray:
	_tape = Tape.new()
	_map = map
	_where = WhereSheIs.new()
	_navigator = TapeNavigator.new(map)
	_navigator.tape = _tape
	_trace = TapeTrace.new()
	_trace.tape = _tape
	_events = []
	_rows = []
	_specs = PackedStringArray()
	_said = {}
	_walkers = life.get("walkers", [])
	_taken = []
	_tape.lines.append("life %s %s" % [life.name, life.map])
	var walk: Array = life.walk
	var first: Vector2 = walk[0][1]
	var her := first * TILE
	var words: Array = life.get("words", [])
	var held: Array = life.get("held", [-1, -1])
	var day: int = life.get("day", 10)
	var tile: Vector2 = life.at
	var at := tile * TILE
	_tell(her, Vector2.ZERO, false, false)
	var route := PackedVector2Array()
	if life.get("route", false):
		route = PackedVector2Array([at, at + Vector2(900.0, 0.0)])
	var row: String = life.row
	_put_down(row, day, at, route, Vector2.RIGHT)
	var told := ""
	var steps: int = life.get("steps", 300)
	for n in steps:
		if _events.all(func(one: EventInstance) -> bool: return one.is_gone()):
			break
		_tape.step = n
		if n == life.get("saved", -1):
			_save_and_come_back(0)
		if n == life.get("saved_man", -1) and _events.size() > 1:
			_save_and_come_back(1)
		var before := her
		var running := false
		for leg: Array in walk:
			var from_step: int = leg[0]
			if n >= from_step:
				var goal_tile: Vector2 = leg[1]
				var goal := goal_tile * TILE
				var how: String = leg[2]
				running = how == "run"
				if how == "at":
					her = goal
				else:
					var speed := Tuning.RUN_SPEED if running else Tuning.WALK_SPEED
					her = before.move_toward(goal, speed * STEP)
		var going := Vector2.ZERO if n == 0 or her.distance_to(before) > 8.0 else (her - before) / STEP
		var door_from: int = held[0]
		var door_until: int = held[1]
		var at_a_door: bool = n >= door_from and n < door_until
		_tell(her, going, running, at_a_door)
		var hers := "%s %s %d %d" % [v(her), v(going), int(running), int(at_a_door)]
		if hers != told:
			_tape.lines.append("h %d %s" % [n, hers])
			told = hers
		for word: Array in words:
			var when: int = word[0]
			if when == n:
				_say(word, her)
		var count := _events.size()
		for i in count:
			_step(i, her, going)
		_let_men_out(day)
	for event in _events:
		if is_instance_valid(event):
			event.free()
	return _tape.lines


func _tell(her: Vector2, going: Vector2, running: bool, held: bool) -> void:
	_where.tell(her, Vector2.INF, VisibleView.around(her, null), running, true, held, null, going)


## An event set down and listened to, as the event of the next number.
func _put_down(spec: String, day: int, at: Vector2, route: PackedVector2Array, facing: Vector2) -> EventInstance:
	var def := _row(spec, day)
	var event := _made(def, at, route, facing)
	var i := _events.size()
	_events.append(event)
	_rows.append(def)
	_specs.append(spec)
	_tape.lines.append("e %d %d %s %s %s %d %s" % [_tape.step, i, spec, v(at), v(facing), route.size(),
			f(event.departure_speed())])
	_listen(event)
	_state(i, _where.at())
	return event


func _made(def: EventDef, at: Vector2, route: PackedVector2Array, facing: Vector2) -> EventInstance:
	var surroundings := EventSurroundings.new().reading(Shipped.rows()).hearing(_where).on(_map)
	surroundings.moving_by(_navigator).tracing_to(_trace)
	surroundings.passers_by().use(_nearest_walker, _the_walker_at, _take_the_walker)
	var event := EventInstance.new()
	event.setup(def, at, route, facing, surroundings)
	event._ready()
	return event


## Puts a listener behind each ability of another module.
func _listen(event: EventInstance) -> void:
	var turns: Array[EventBehaviour] = []
	for ability in event._composed._ticking:
		turns.append(ability)
		# What walks a route in its own turn here leaves that to the walk right after it in the new game. A car is
		# noted once its whole step is over instead, since it drives in more places than a turn of its own.
		if not _rows[_events.find(event)].drives() \
				and (ability is EventRouteWalk or ability is EventNoticeRun or ability is EventSetOffRun):
			turns.append(Listener.new(event, _note, "EventRouteWalk"))
	event._composed._ticking = turns


func _note(event: EventInstance, whose: String) -> void:
	var i := _events.find(event)
	var now := "%s %s %s %d" % [v(event.position), v(event._heading), f(event._path_travelled), event._phase]
	var key := "o %d %s" % [i, whose]
	if _said.get(key, "") != now:
		_said[key] = now
		_tape.lines.append("o %d %d %s %s" % [_tape.step, i, whose, now])


# ---------------------------------------------------------------------------------------------- the crowd ---

func _walker_at(k: int) -> Vector2:
	var one: Array = _walkers[k]
	var from: Vector2 = one[0]
	var goes: Vector2 = one[1]
	return from * TILE + goes * STEP * float(maxi(_tape.step, 0))


## The nearest walker nobody has taken within `within` of `to`, inside `inside` where that has a size.
func _nearest(to: Vector2, within: float, inside: Rect2) -> int:
	var best := -1
	for k in _walkers.size():
		var at := _walker_at(k)
		if _taken.has(k) or at.distance_to(to) > within or (inside.has_area() and not inside.has_point(at)):
			continue
		if best < 0 or at.distance_to(to) < _walker_at(best).distance_to(to):
			best = k
	return best


func _nearest_walker(to: Vector2, within: float, inside: Rect2) -> Vector2:
	var k := _nearest(to, within, inside)
	var best := Vector2.INF if k < 0 else _walker_at(k)
	_tape.answer("near %s %s %s %s" % [v(to), f(within), v(inside.position), v(inside.size)], v(best))
	return best


func _the_walker_at(at: Vector2, within: float) -> Vector2:
	var k := _nearest(at, within, Rect2())
	var best := Vector2.INF if k < 0 else _walker_at(k)
	_tape.answer("still %s %s" % [v(at), f(within)], v(best))
	return best


func _take_the_walker(at: Vector2, within: float) -> PasserBy:
	var k := _nearest(at, within, Rect2())
	var taken := Vector2.INF if k < 0 else _walker_at(k)
	_tape.answer("take %s" % v(at), v(taken))
	if k < 0:
		return null
	_taken.append(k)
	return PasserBy.standing_at(taken, Color(0.2, 0.4, 0.6, 1.0))


# ------------------------------------------------------------------------------------- the manager's part ---

func _say(word: Array, her: Vector2) -> void:
	var i: int = word[1]
	if i >= _events.size() or _events[i].is_gone():
		return
	var event := _events[i]
	var what: String = word[2]
	match what:
		"notice":
			var notice: float = word[3]
			var stand: bool = word[4]
			_tape.lines.append("t %d %d notice %s %s %d" % [_tape.step, i, v(her), f(notice), int(stand)])
			event.notice_her_at(her, notice, stand)
		"give_up":
			_tape.lines.append("t %d %d give_up" % [_tape.step, i])
			event.give_up_the_chase()
		"forget":
			_tape.lines.append("t %d %d forget" % [_tape.step, i])
			event.forget_her_run()


## What `EventsAhead.let_the_officers_out()` does: the man's row is handed to the vehicle and its owed men are put
## down at the first of their places.
func _let_men_out(day: int) -> void:
	for i in _events.size():
		var vehicle := _events[i]
		if vehicle.is_gone() or not vehicle.lets_men_out():
			continue
		var spec := "man:%s:%d" % [_specs[i], day]
		var def := _row(spec, day)
		_tape.lines.append("t %d %d lets_out_as %s" % [_tape.step, i, spec])
		vehicle.lets_out_as(def)
		var owed := vehicle.officers_owed()
		for k in owed:
			var places := vehicle.where_its_officer_may_get_out(def, k, owed)
			var man := _put_down(spec, day, places[0], PackedVector2Array(), Vector2.RIGHT)
			_tape.lines.append("t %d %d let_out %d" % [_tape.step, i, _events.size() - 1])
			vehicle.let_out(man)
			_state(_events.size() - 1, _where.at())
			_state(i, _where.at())


func _step(i: int, her: Vector2, going: Vector2) -> void:
	var event := _events[i]
	if event.is_gone():
		return
	event.source().set_her_motion(going, 0.0, 1.0)
	var post := event._composed.barrier_post()
	var far := post != null and post.has_the_far_guard_left()
	var alone := event.is_only_its_barrier()
	var on_foot := event._composed.on_foot()
	var walks_back := on_foot != null and on_foot.walks_back() and event.is_on_its_way_out() \
			and not event._composed.departure().walks_a_way() and not event.is_facing_her_shut_off()
	var was := event.position
	var px := event._composed.departure().speed() * STEP if walks_back else 0.0
	var drives := _rows[i].drives() and not event.is_on_its_way_out()
	event.step(STEP)
	if drives:
		_note(event, "EventCarDriving")
	if walks_back and (event.position != was or event.is_gone()):
		_tape.lines.append("b %d %d %s" % [_tape.step, i, f(px)])
	if event.is_on_its_way_out() or event.is_gone() or event.has_parked():
		_note(event, "EventDeparture")
	if post != null and post.has_the_far_guard_left() and not far:
		_tape.lines.append("g %d %d far" % [_tape.step, i])
	if post != null and event.is_only_its_barrier() and not alone:
		_tape.lines.append("g %d %d barrier" % [_tape.step, i])
	_state(i, her)


func _state(i: int, her: Vector2) -> void:
	var event := _events[i]
	var source := event.source()
	var pursuit := event._composed.pursuit()
	var grab := event._composed.grab()
	var post := event._composed.barrier_post()
	var said := "%s %s %d %s %s %s %s %s %s %s" % [v(event.position), v(event._heading), int(event._phase),
			Lives._bits([event.is_waiting(), event.is_telegraphing(), event.is_past_its_warning(),
					event.is_standing_for_its_notice(), event.is_lethal_at(her), source.will_be_lethal(her),
					event.field_reaches(her), pursuit != null and pursuit.is_at_her(), event.has_stopped_her(),
					grab != null and grab.is_holding()]),
			f(event.path_travelled()), f(event.covered_in_the_last_tick()), v(event.travel_velocity()),
			f(event.loudest_at(her)), f(source.contribution_at(her)), v(event.body_position())]
	if grab != null and grab.is_holding():
		var one := grab.held()
		said += " held %s %s" % [v(one.place()), one.coat().to_html(true)]
	if post != null:
		var sides := post.sides_still_posted()
		said += " post %d %d" % [post.chaser_side(), sides.size()]
		for side in sides:
			said += " %d" % side
		var walks := post.where_the_far_guard_walks()
		if walks != Vector2.INF:
			said += " far %s %s %s" % [v(walks), v(post.which_way_the_far_guard_walks()),
					f(post.how_far_the_far_guard_has_walked())]
	if event.lets_men_out():
		said += " vehicle %d %d" % [event.officers_owed(), event._composed.investigation().its_officers().size()]
	var birds := event.birds()
	# The small set holds a flock at every sixth step alone, to stay small.
	if not birds.is_empty() and _set == "small" and _tape.step % 6 != 0:
		return
	if not birds.is_empty():
		said += " birds %d" % birds.size()
		for bird in birds:
			said += " %s %s %s %s %s" % [v(bird.at()), f(bird.lift()), v(bird.heading()),
					v(bird.heading() * bird.speed), f(bird.phase())]
	var key := "s %d" % i
	if _said.get(key, "") != said:
		_said[key] = said
		_tape.lines.append("s %d %d %s %s" % [_tape.step, i, f(event.age()), said])


## Saves the event, frees it and makes a new one, as streaming does.
func _save_and_come_back(i: int) -> void:
	var event := _events[i]
	if event.is_gone():
		return
	var saved := event.save()
	var words := "k %d %d %s %s %s" % [_tape.step, i, f(saved.age()), f(saved.travelled()), f(saved.noticed_at())]
	var held := saved.state_of("EventPursuit")
	if not held.is_empty():
		var lunge: bool = held["lunge_held"]
		var outrun: float = held["outrun_for"]
		var stuck: float = held["held_for"]
		words += " pursuit %d %s %s" % [int(lunge), f(outrun), f(stuck)]
	held = saved.state_of("EventOfficer")
	if not held.is_empty():
		var ago: float = held["stopped_ago"]
		var trail: PackedVector2Array = held["trail"]
		words += " officer %s %s" % [f(ago), points(trail)]
	held = saved.state_of("EventGrab")
	if not held.is_empty():
		var stage: int = held["stage"]
		var runs: float = held["runs_for"]
		var van: String = held["vehicle"]
		words += " grab %d %s %s" % [stage, f(runs), van]
	held = saved.state_of("EventInvestigation")
	if not held.is_empty():
		var owed: int = held["officers_owed"]
		var done: bool = held["investigated"]
		var left: bool = held["left_her_once"]
		words += " investigation %d %d %d" % [owed, int(done), int(left)]
	held = saved.state_of("EventBarrierPost")
	if not held.is_empty():
		var side: int = held["side"]
		words += " barrier %d" % side
	_tape.lines.append(words)
	var def := _rows[i]
	var route := event._path.duplicate()
	var facing: Vector2 = event._heading
	var at := event.position
	event.free()
	var again := _made(def, at, route, facing)
	_events[i] = again
	_listen(again)
	again.restore(saved)
	# Everything it is and does is written again, whether or not it is as it was.
	for key: String in _said.keys():
		if key == "s %d" % i or key.begins_with("o %d " % i):
			_said.erase(key)
