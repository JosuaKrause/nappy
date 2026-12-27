extends RefCounted
## Lets events of the old game live on open ground, with her standing, passing and walking into each, and writes down what
## each was. `ask.gd` beside it asks for it.
##
## A few more live on a corner of the game's streets, with walls, a sidewalk and a crossing round them: `map` lines draw
## it, one letter a tile as the new game's drawn maps have them, and each such life begins with `street`. There her place
## is written whenever it changes (`h`), with whether the old game saw a clear line to her, and one is saved and made anew (`k`).
##
## One line begins a life: `event` or `street`, the row, what she does. Then for each step `o` and what the abilities that are not the
## core's have made of it by the end of the turn of the one named, where that is something else than before; and at every tenth
## step, and where the phase changes, `s` with everything asked.

const STEP := 1.0 / 60.0
const STEPS := 400
## Where they stand. On open ground of the old game everything lies across; the new game's bare map has streets, so each
## stands where it lies across there too and has the picture of the same number.
const HERE := Vector2(976.0, 752.0)
const ELSEWHERE := {"protest": Vector2(816.0, 816.0), "firefight": Vector2(816.0, 816.0),
	"roadblock": Vector2(400.0, 400.0),
	"closing_roadblock": Vector2(400.0, 400.0), "burnt_shell": Vector2(400.0, 400.0), "barricade": Vector2(400.0, 400.0),
	"fallen_tree": Vector2(400.0, 400.0), "car_accident": Vector2(400.0, 400.0), "checkpoint_gate": Vector2(688.0, 400.0),
	"burnt_out_car": Vector2(752.0, 400.0), "delivery_van": Vector2(496.0, 720.0), "repair_van": Vector2(496.0, 720.0)}
## One of each sort: a body that stands, a zone, a stretch, a figure who waits, one who walks, one who holds her, a flock,
## a thing with a beat and one with no body.
const SMALL := ["construction", "protest", "market_stall", "alley_robbery", "cyclist", "chatting_mother", "pigeon_flock",
	"loudspeaker", "alley_mouse", "homeless_yeller", "burst_water_main"]

## Notes what has become of the event by the end of a turn, in between the old abilities.
class Listener extends EventBehaviour:
	var of: EventInstance
	var note: Callable
	var whose: String
	func _init(event: EventInstance, to: Callable, turn_of: String) -> void:
		of = event
		note = to
		whose = turn_of
	func step(_delta: float) -> void:
		note.call(whose)
	func step_leaving(_delta: float) -> void:
		note.call(whose)

var _lines := PackedStringArray()
var _last := ""
var _step := 0


## Every line of the `small` or the `large` set.
func record(which: String) -> PackedStringArray:
	for def: EventDef in Shipped.rows().all():
		# A car goes by the street, the crowd and her steps at once: the recordings of what drives hold it.
		if def.drives() or def.investigates() or (which == "small" and not SMALL.has(def.id())):
			continue
		for what: String in ["stands", "passes", "touches"]:
			if which == "small" and def.is_a_flock() and what != "touches":
				continue
			_live(def, what)
	_live_on_the_streets()
	for look: EventDef.Look in [EventDef.Look.FIRE_ENGINE, EventDef.Look.POLICE_CAR, EventDef.Look.RIOT_VAN,
			EventDef.Look.UNMARKED_VAN]:
		for heading: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2(-0.6, 0.8)]:
			var door := VehicleDoor.of(look, heading)
			for of: int in [1, 2, 3]:
				for place: int in of:
					_lines.append("door %d %s %d %d %s %s" % [look, _v(heading), place, of, _v(door.stands_at(9.0, place, of)),
							_f(door.stands_proud())])
	return _lines


func _live(def: EventDef, what: String) -> void:
	_last = ""
	_step = 0
	var where := WhereSheIs.new()
	var here: Vector2 = ELSEWHERE.get(def.id(), HERE)
	var event := EventInstance.new()
	var route := PackedVector2Array([here, here + Vector2(900.0, 0.0)]) if def.moves() else PackedVector2Array()
	event.setup(def, here, route, Vector2.RIGHT, EventSurroundings.new().reading(Shipped.rows()).hearing(where))
	event._ready()
	var flock := event._composed.flock()
	_lines.append("event %s %s %s %s %s" % [def.id(), what, _v(here), _f(event.departure_speed()), _f(flock.bird_outer() if flock else 0.0)])
	_listen(event)
	var from := {"stands": Vector2(70.0, 20.0), "passes": Vector2(-250.0, 45.0), "touches": Vector2(-200.0, 3.0)}
	var going := Vector2.ZERO if what == "stands" else Vector2.RIGHT * Tuning.WALK_SPEED
	var her: Vector2 = here + from[what]
	var phase := -1
	for n in STEPS:
		if event.is_gone():
			break
		her += going * STEP
		where.tell(her, Vector2.INF, VisibleView.around(her, null), false, true, false, null, going)
		event.source().set_her_motion(going, 0.0, 1.0)
		_step = n + 1
		event.step(STEP)
		if event.is_on_its_way_out():
			# What ran out by its own clock turned on its way out after every turn.
			_note("EventBegun", event)
		if n == 30 and event._composed.hold():
			event.start_chat()
		var push := event.meet_her(her) if what == "touches" else Vector2.ZERO
		if push != Vector2.ZERO:
			_lines.append("p " + _v(push))
		if n % 10 == 0 or phase != event._phase:
			phase = event._phase
			_lines.append("s %d %s" % [n, _state(event, her)])
	event.free()


## The lives on a street. Each: the row, what it is called here, the tile it stands on, and where she is from which step
## on, in tiles, walked between two of them where the third word says so.
func _live_on_the_streets() -> void:
	var lattice := Lattices.game()
	var up := Lattices.up()
	var across := Lattices.across()
	var w := up.width()
	var size := Vector2i(up.period() + w, across.period() + across.width())
	var map := CityMap.new(lattice, size)
	for y in size.y:
		var row := ""
		for x in size.x:
			var ox := up.offset_at(x)
			var oy := across.offset_at(y)
			var letter := "#"
			if oy >= 0:
				letter = "=" if across.is_road(oy) else "."
				if ox >= 0 and across.is_road(oy) and not up.is_road(ox):
					letter = "x"
			elif ox >= 0:
				letter = "=" if up.is_road(ox) else "."
			row += letter
			var kind: GameEnums.TileType = {"#": GameEnums.TileType.BUILDING, ".": GameEnums.TileType.SIDEWALK,
					"=": GameEnums.TileType.ROAD, "x": GameEnums.TileType.CROSSING}[letter]
			map.set_tile(Vector2i(x, y), kind)
		_lines.append("map " + row)
	var d := across.width()
	# A noise round the corner of a house, until she has walked out of its shadow and up to it.
	_on_a_street(map, "protest", "wall", Vector2i(w + 4, d - 1),
			[[0, Vector2(w - 1, d + 5), false], [60, Vector2(w - 1, d - 1), true], [200, Vector2(w + 2, d - 1), true]])
	# A robber who has seen her and is then left behind the corner: the clock of his notice waits.
	_on_a_street(map, "alley_robbery", "corner", Vector2i(w + 2, d - 1),
			[[0, Vector2(w, d - 1), false], [20, Vector2(w - 1, d + 1), false], [200, Vector2(w, d - 1), false]])
	# He walks into her where she stands a little to the house side of his line, and steps toward the road as far as
	# the ground lets him: on a sidewalk, and on the paint of a crossing.
	_on_a_street(map, "homeless_yeller", "sidewalk", Vector2i(w + 2, d - 2), [[0, Vector2(w + 3.5, d - 1.65), false]])
	_on_a_street(map, "homeless_yeller", "crossing", Vector2i(w - 1, 3), [[0, Vector2(w + 0.4, 3.35), false]])
	# Out of the world in the middle of her talk with it, and back.
	_on_a_street(map, "chatting_mother", "saved", Vector2i(w + 4, d - 2),
			[[0, Vector2(w + 4, d - 1), false]], 90)


func _on_a_street(map: CityMap, row: String, what: String, tile: Vector2i, walk: Array, saved_at := -1) -> void:
	_last = ""
	_step = 0
	var def: EventDef = Shipped.rows().by_id(row)
	var where := WhereSheIs.new()
	var here := map.tile_to_world(tile)
	var route := PackedVector2Array([here, here + Vector2(900.0, 0.0)]) if def.moves() else PackedVector2Array()
	var surroundings := EventSurroundings.new().reading(Shipped.rows()).hearing(where).on(map)
	surroundings.moving_by(Navigator.new(map))
	var event := _made(def, here, route, surroundings)
	_lines.append("street %s %s %s %s %s %d" % [row, what, _v(event.position), _f(event.departure_speed()), _f(0.0),
			int(def.moves())])
	var her := Vector2.ZERO
	var phase := -1
	var told := ""
	for n in 240:
		if event.is_gone():
			break
		if n == saved_at:
			var saved := event.save()
			var held := saved.state_of("EventHold")
			_lines.append("k %d %s %s %s %d %s" % [n, _f(saved.age()), _f(saved.travelled()), _f(saved.noticed_at()),
					int(held["has_chatted"]), _f(held["seconds_left"])])
			event.free()
			event = _made(def, here, route, surroundings)
			event.restore(saved)
		var before := her
		for leg in walk.size():
			if n >= walk[leg][0]:
				var tile_at: Vector2 = walk[leg][1]
				var at := map.tile_to_world(Vector2i(tile_at)) + tile_at.posmod(1.0) * float(Tuning.TILE_SIZE)
				her = at
				if walk[leg][2]:
					her = before.move_toward(at, Tuning.WALK_SPEED * STEP)
		var going := Vector2.ZERO if n == 0 or her.distance_to(before) > 4.0 else (her - before) / STEP
		where.tell(her, Vector2.INF, VisibleView.around(her, null), false, true, false, null, going)
		event.source().set_her_motion(going, 0.0, 1.0)
		var hers := "%s %s %d" % [_v(her), _v(going), int(event._clear_line_to(her))]
		if hers != told:
			_lines.append("h %d %s" % [n, hers])
			told = hers
		_step = n + 1
		event.step(STEP)
		if event.is_on_its_way_out():
			_note("EventBegun", event)
		if n == 30 and event._composed.hold():
			event.start_chat()
		var push := event.meet_her(her)
		if push != Vector2.ZERO:
			_lines.append("p " + _v(push))
		if n % 10 == 0 or n == saved_at or phase != event._phase:
			phase = event._phase
			_lines.append("s %d %s" % [n, _state(event, her)])
	event.free()


## An event set down and listened to.
func _made(def: EventDef, here: Vector2, route: PackedVector2Array, surroundings: EventSurroundings) -> EventInstance:
	var event := EventInstance.new()
	event.setup(def, here, route, Vector2.RIGHT, surroundings)
	event._ready()
	_listen(event)
	return event


## Puts a listener behind each ability whose turn is not the core's.
func _listen(event: EventInstance) -> void:
	var turns: Array[EventBehaviour] = []
	for ability in event._composed._ticking:
		turns.append(ability)
		var script: Script = ability.get_script()
		var whose := String(script.get_global_name())
		if ability is EventNoticeRun or ability is EventSetOffRun:
			# The old one walks its route in its own turn, the new one leaves that to the walk right after it.
			turns.append(Listener.new(event, _note.bind(event), "EventRouteWalk"))
		elif not (ability is EventSeenWarning or ability is EventHold or ability is EventUnreachable or ability is EventBump
				or ability is EventTrail):
			turns.append(Listener.new(event, _note.bind(event), whose))
	event._composed._ticking = turns
	if event._composed.flock():
		_note("EventFlock", event)


func _note(whose: String, event: EventInstance) -> void:
	var now := "%s %s %s %d" % [_v(event.position), _v(event._heading), _f(event._path_travelled), event._phase]
	for bird in event.birds():
		now += " %s %s" % [_v(bird.at()), _v(bird.heading() * bird.speed)]
	if now != _last:
		_lines.append("o %d %s %s" % [_step, whose, now])
		_last = now


func _state(event: EventInstance, her: Vector2) -> String:
	var source := event.source()
	var solid := event.solid_box() if event.is_solid() else Rect2()
	var words: Array[String] = [_v(event.position), _v(event._heading), str(event._phase), _bits([event.is_waiting(),
			event.is_telegraphing(), event.is_past_its_warning(), event.is_standing_for_its_notice(), event.is_solid(),
			event.is_lethal_at(her), source.will_be_lethal(her), event.field_reaches(her), event.is_chatting()]),
			_f(event.age()), _f(event.path_travelled()), _f(event.gait_phase()), _f(event.covered_in_the_last_tick()),
			_v(event.travel_velocity()), _v(event.caret_velocity()), _v(event.solid_axis()),
			_v(solid.position), _v(solid.size), _v(event.drawn_rect().position), _v(event.drawn_rect().size),
			_f(event.current_intensity()), _f(source.contribution_at(her)), _f(event.loudest_at(her)),
			_f(source.expected_impact_at(her)), str(event.picture_variant())]
	return " ".join(words)


static func _bits(all: Array[bool]) -> String:
	var said := ""
	for one in all:
		said += "1" if one else "0"
	return said


static func _f(x: float) -> String:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_double(0, x)
	bytes.reverse()
	return bytes.hex_encode()


static func _v(at: Vector2) -> String:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_float(0, at.y)
	bytes.encode_float(4, at.x)
	bytes.reverse()
	return bytes.hex_encode()
