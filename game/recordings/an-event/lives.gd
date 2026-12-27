extends RefCounted
## Lets events of the old game live on open ground, with her standing, passing and walking into each, and writes down what
## each was. `ask.gd` beside it asks for it.
##
## One line begins a life: `event`, the row, what she does. Then for each step `o` and what the abilities that are not the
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
	var note := func(whose: String) -> void:
		var now := "%s %s %s %d" % [_v(event.position), _v(event._heading), _f(event._path_travelled), event._phase]
		for bird in event.birds():
			now += " %s %s" % [_v(bird.at()), _v(bird.heading() * bird.speed)]
		if now != _last:
			_lines.append("o %d %s %s" % [_step, whose, now])
			_last = now
	var turns: Array[EventBehaviour] = []
	for ability in event._composed._ticking:
		turns.append(ability)
		var script: Script = ability.get_script()
		var whose := String(script.get_global_name())
		if ability is EventNoticeRun or ability is EventSetOffRun:
			# The old one walks its route in its own turn, the new one leaves that to the walk right after it.
			turns.append(Listener.new(event, note, "EventRouteWalk"))
		elif not (ability is EventSeenWarning or ability is EventHold or ability is EventUnreachable or ability is EventBump
				or ability is EventTrail):
			turns.append(Listener.new(event, note, whose))
	event._composed._ticking = turns
	if flock:
		note.call("EventFlock")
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
			note.call("EventBegun")
		if n == 30 and event._composed.hold():
			event.start_chat()
		var push := event.meet_her(her) if what == "touches" else Vector2.ZERO
		if push != Vector2.ZERO:
			_lines.append("p " + _v(push))
		if n % 10 == 0 or phase != event._phase:
			phase = event._phase
			_lines.append("s %d %s" % [n, _state(event, her)])
	event.free()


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
