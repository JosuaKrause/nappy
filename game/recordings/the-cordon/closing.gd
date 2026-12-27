extends RefCounted
## The closing of day 12's park, asked of the old game: a real `City` of the run is started on day 12, the park's people
## are stood, some more people of the events are put into the park, a few plans beside it, and the old `ParkCordon` is
## ticked by hand until everybody it wanted out is out. `crates/the-cordon/src/old_game.rs` reads `<seed>-<variant>.answers`
## beside `city-<seed>.json` and `<seed>-12-ground.json`, in this form, one case a file:
##   case <seed> <variant> <sizes> <delta> <park x> <park y>
##   day <tiles>                                   what the day keeps shut, as the cordon is handed it
##   pl <row> <at x> <at y>                        a plan of the day beside the park
##   pp <n> <at x> <at y> <who> <child> <coat r g b a> <pose>    one of the park's people, in the city's order
##   gu <n> <after> <in>                           when one may get up
##   s <her x> <her y>                             a step begins, with what the world holds before it
##   pe <n> <row> <at x> <at y> <phase> <way>      a person of the events (phase 0 there, 1 leaving, 2 gone)
##   ns <from> <by> <to>                           the way-finder's step, and so on: every question it was asked
##   nw <from> <n> <points> <distance> <at> <m> <left> <heading> <travelled> <stopped> <toward> <unwalked>
##   np <from> <to> <avoid> <inner> <near> <points>
##   nt <route> <kept>
##   a <rule> <at x> <at y> <yes>                  where an officer may stand or be seen
##   lv <n> <speed> <way>                          a person of the events sent off down the way out
##   pa <n> <row> <at x> <at y> <phase> <way>      what that made of them
##   rt <n>                                        a person of the events taken away
## and then what the cordon is after the step, one line for each thing, written only when it has changed:
##   T <elapsed> <deadline> <closed at>
##   G <gap stretches>  |  lg <at>  |  ex <way out>  |  S <n> <a> <b> <outward> <needed> <tiles>
##   tp <taped stretches>
##   o <n> <job> <phase> <at> <stands> <heading> <next> <taped> <holding> <straight> <pace>
##   f <n> <stood at> <stands at> <heading> <moving> <way of eight> <covered> <arm> <breathes> <weight> <looks> <blinks>
##   P <n> <place> <falls for> <fallen> <from>     a pole
##   R <n> <which> <shown> <from> <end> <out> <sunk> <lies> <crossed> <runs> <across>    a ribbon of a taper
##   h <n> <at> <up> <gone> <way of eight> <covered>    one of the park's people walking out
##   N <text>                                      a line of the run's log
##   X <reason>                                    she is shut in
## A number that is not whole is written as its own bits.

const Lines := preload("../park-people/lines.gd")
const GroundFile := preload("../finding-the-way/ground_file.gd")

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const SMALL_SEEDS: Array[int] = [4242, 4245, 4247]
const LARGE_SEEDS: Array[int] = [4242, 4245, 4247, 4244, 10, 44, 90, 17]
const VARIANTS: Array[String] = ["stays", "out", "edge", "far"]
const SMALL_STEP := 0.4
const LARGE_STEP := 1.0 / 60.0
const DAY := 12
## How long the cordon is ticked at most, and after it has closed.
const PATIENCE := 90.0
const AFTER := 40.0


## The way-finder of the old game, writing down every question it is asked from outside.
class RecNavigator extends Navigator:
	var written: Callable
	var depth := 0

	func _init(map: WorldMap) -> void:
		super._init(map)

	## Overrides Navigator.step.
	func step(from: Vector2, delta: Vector2, mover: Mover) -> Vector2:
		depth += 1
		var found := super.step(from, delta, mover)
		depth -= 1
		if depth == 0:
			written.call("ns %s %s %s" % [Text.v(from), Text.v(delta), Text.v(found)])
		return found

	## Overrides Navigator.walk.
	func walk(from: Vector2, points: PackedVector2Array, distance: float, mover: Mover) -> Navigator.Walked:
		var given := points.duplicate()
		depth += 1
		var found := super.walk(from, points, distance, mover)
		depth -= 1
		if depth == 0:
			written.call("nw %s %s %s %s %s %s %s %d %s %s" % [Text.v(from), Text.way(given), Text.f(distance),
					Text.v(found.at), Text.way(found.points), Text.v(found.heading), Text.f(found.travelled),
					int(found.stopped), Text.v(found.toward), Text.f(found.left)])
		return found

	## Overrides Navigator.path.
	func path(from: Vector2, to: Vector2, mover: Mover, avoid := Rect2i(), near := 0.0) -> PackedVector2Array:
		depth += 1
		var found := super.path(from, to, mover, avoid, near)
		depth -= 1
		if depth == 0:
			written.call("np %s %s %s %s %s %s" % [Text.v(from), Text.v(to), Text.r(avoid), Text.r(Rect2i()),
					Text.f(near), Text.way(found)])
		return found

	## Overrides Navigator.path_round.
	func path_round(from: Vector2, to: Vector2, mover: Mover, avoid: Rect2i, inner: Rect2i,
			slack: float) -> PackedVector2Array:
		depth += 1
		var found := super.path_round(from, to, mover, avoid, inner, slack)
		depth -= 1
		if depth == 0:
			written.call("np %s %s %s %s %s %s" % [Text.v(from), Text.v(to), Text.r(avoid),
					Text.r(Rect2i() if inner == avoid else inner), Text.f(0.0), Text.way(found)])
		return found

	## Overrides Navigator.trim.
	func trim(route: PackedVector2Array, mover: Mover) -> PackedVector2Array:
		depth += 1
		var found := super.trim(route, mover)
		depth -= 1
		if depth == 0:
			written.call("nt %s %s" % [Text.way(route), Text.way(found)])
		return found


## Where a thing may start, writing down every rule it is asked.
class RecSiting extends SpawnSiting:
	var written: Callable
	var depth := 0

	func _init(map: CityMap, navigator: Navigator, view: Callable) -> void:
		super._init(map, navigator, view)

	## Overrides SpawnSiting.allows.
	func allows(rule: SpawnSiting.Rule, asked: SpawnSiting.Ask, at: Vector2) -> bool:
		depth += 1
		var found := super.allows(rule, asked, at)
		depth -= 1
		if depth == 0:
			written.call("a %d %s %d" % [int(rule), Text.v(at), int(found)])
		return found


## How things are written.
class Text:
	static func f(value: float) -> String:
		return Lines.f64(value)

	static func v(at: Vector2) -> String:
		return "%s %s" % [Lines.f32(at.x), Lines.f32(at.y)]

	static func way(points: PackedVector2Array) -> String:
		var words := PackedStringArray([str(points.size())])
		for point in points:
			words.append(v(point))
		return " ".join(words)

	static func r(rect: Rect2i) -> String:
		return "%d %d %d %d" % [rect.position.x, rect.position.y, rect.size.x, rect.size.y]


var _out: FileAccess
var _last: Dictionary[String, String] = {}


func record(folder: String, large: bool, root: Node) -> void:
	# A figure drawn between two ticks would be asked for its hand where the clock of the frame stands, which no two runs
	# share: with no interpolation it is drawn at the tick.
	(Engine.get_main_loop() as SceneTree).physics_interpolation = false
	for seed_value: int in LARGE_SEEDS if large else SMALL_SEEDS:
		var variants: Array[String] = []
		if large:
			variants.assign(VARIANTS)
		elif seed_value == 4242:
			variants.assign(["stays"])
		elif seed_value == 4245:
			variants.assign(["far", "edge"])
		else:
			variants.assign(["out"])
		for variant in variants:
			await _case(folder, seed_value, variant, LARGE_STEP if large else SMALL_STEP, root)


func _write(line: String) -> void:
	_out.store_line(line)


## A line of what a thing is now, written only where it is another than the last of that thing.
func _is(key: String, line: String) -> void:
	if _last.get(key, "") != line:
		_last[key] = line
		_out.store_line(line)


func _case(folder: String, seed_value: int, variant: String, delta: float, root: Node) -> void:
	var writer := GroundFile.new()
	var map := writer.made(seed_value)
	writer.keep(map, seed_value, folder)
	var run := RunCity.started_run(seed_value)
	for i in DAY - 1:
		run.calendar().finish_day(GameEnums.DayResult.WON)
	var library := AtlasLibrary.new()
	var city := RunCity.new_city(CITY_SCENE)
	root.add_child(city)
	RunCity.build(city, run, map, null, false, library)
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), DAY)
	var chance := RandomNumberGenerator.new()
	chance.seed = seed_value * 100 + DAY
	city.start_day(state, DAY, chance, DaySpec.for_day(DAY))
	city.people_the_parks([], [])
	var park := CityGenerator.swing_park(map)
	var rect := ClosurePlanner.calm_area_rect(map, park)
	var area := map.tile_rect_to_world(rect)
	var ground_path := folder.path_join("%d-%d-ground.json" % [seed_value, DAY])
	if not FileAccess.file_exists(ground_path):
		var ground := writer.ground(city, writer.made(seed_value), state, run.calendar(), Vector2i(-1, -1), 0, [])
		var file := FileAccess.open(ground_path, FileAccess.WRITE)
		file.store_string(ground)
		file.close()

	_out = FileAccess.open(folder.path_join("%d-%s.answers" % [seed_value, variant]), FileAccess.WRITE)
	_last.clear()
	var events := RunCity.events(city)
	_write("case %d %s %s %s %d %d" % [seed_value, variant, writer.sizes_of(seed_value), Text.f(delta), park.x,
			park.y])
	var shut := map.closed_tile_set().duplicate()
	shut.merge(map.obstructed_tiles())
	var tiles := PackedStringArray()
	for tile: Vector2i in shut:
		tiles.append("%d,%d" % [tile.x, tile.y])
	_write("day %s" % " ".join(tiles))

	# A few plans beside the park, two sides of it, which the last gap has to stand clear of.
	var rows := RunCity.rows_on(map.lattice())
	var around: Array[Vector2] = [Vector2(area.get_center().x, area.position.y - 48.0),
			Vector2(area.end.x + 48.0, area.get_center().y), Vector2(area.get_center().x, area.end.y + 48.0),
			Vector2(area.position.x - 48.0, area.get_center().y)]
	var plan_rows: Array[String] = ["burst_water_main", "car_accident"]
	for k in 2:
		var row := rows.by_id(plan_rows[k])
		var at := around[chance.randi_range(0, 3)] \
				+ Vector2(chance.randf_range(-40.0, 40.0), chance.randf_range(-40.0, 40.0))
		events.walk_events().add(EventPlan.new(row, at))
		_write("pl %s %s" % [row.id(), Text.v(at)])

	# The people of the events in the park: two to be walked out, one more sent off at once.
	var persons: Array[EventInstance] = []
	var spots: Array[Vector2] = [Vector2(0.25, 0.3), Vector2(0.55, 0.9), Vector2(0.92, 0.5)]
	for k in 3:
		persons.append(events.spawn_extra(rows.by_id("busker"), area.position + area.size * spots[k]))

	var people := city.park_people_within(area)
	for n in people.size():
		var figure := people[n]
		var clock: ParkPersonClock = figure.get("_clock")
		var coat := figure.coat()
		_write("pp %d %s %s %d %s %s %s %s %s" % [n, Text.v(figure.position), figure.look().who(),
				int(figure.look().is_a_child()), Lines.f32(coat.r), Lines.f32(coat.g), Lines.f32(coat.b),
				Lines.f32(coat.a), clock.pose()])
	for n in people.size():
		for k in people.size():
			var after := k * ParkCordon.PARK_PEOPLE_STAGGER
			# Who does not swing gets up when asked to: written only where it is otherwise.
			if people[n].gets_up_in(after) != after:
				_write("gu %d %s %s" % [n, Text.f(after), Text.f(people[n].gets_up_in(after))])

	var navigator := RecNavigator.new(map)
	navigator.written = _write
	var view := VisibleView.new()
	var siting := RecSiting.new(map, navigator, func() -> VisibleView: return view)
	siting.written = _write
	var cordon := ParkCordon.new(rows, map, navigator, events, city, library, park, siting, shut.duplicate())
	cordon.use_trace(RunTrace.new(func(_kind: String, text: String) -> void: _write("N %s" % text)))
	var bus: Node = (load("res://src/autoload/event_bus.gd") as GDScript).new()
	cordon.use_bus(bus)
	bus.connect("hard_fail_triggered", func(reason: String) -> void: _write("X %s" % reason))

	var centre := area.get_center()
	var her := centre + Vector2(6.0, 10.0)
	if variant == "far":
		her = centre + Vector2(area.size.x * 0.5 + 220.0, 0.0)
	elif variant == "edge":
		var needed: Array[ParkCordon.Stretch] = []
		for stretch: ParkCordon.Stretch in cordon._stretches:
			if stretch.needed:
				needed.append(stretch)
		var at := needed[chance.randi_range(0, needed.size() - 1)]
		her = (at.a + at.b) * 0.5 - Vector2(at.outward) * 20.0

	var elapsed := 0.0
	var since_seen := -1.0
	var closed_for := 0.0
	var is_out := false
	while elapsed < PATIENCE and closed_for < AFTER:
		view.look(Rect2(her - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0), null)
		if variant == "out" and since_seen >= 1.0:
			var outward := Vector2(cordon.gap[0].outward)
			var inside := cordon.last_gap - outward * 24.0
			is_out = is_out or her.distance_to(inside) <= 2.0
			her = her.move_toward(cordon.last_gap + outward * 160.0 if is_out else inside, Tuning.WALK_SPEED * delta)
		_write("s %s" % Text.v(her))
		events.world.where_she_is().tell(her)
		var before: Array[bool] = []
		for n in persons.size():
			_write_the_person("pe", n, persons[n])
			before.append(_is_out(persons[n]))
		var was_leaving: Array[EventInstance] = cordon._leaving.duplicate()
		cordon.tick(delta, her)
		for n in persons.size():
			var live := persons[n]
			if cordon._leaving.has(live) and not was_leaving.has(live):
				var speed := ParkCordon.PARK_CLOSING_LEAVE_SPEED if live.departure_speed() <= 0.0 else 0.0
				_write("lv %d %s %s" % [n, Text.f(speed), Text.way(cordon._way_out_from(live.global_position))])
				_write_the_person("pa", n, live)
			elif before[n] and not _is_out(live):
				_write("rt %d" % n)
		_state(cordon, delta, people)
		elapsed += delta
		if cordon.is_closed():
			closed_for += delta
		if since_seen >= 0.0:
			since_seen += delta
		else:
			for officer in cordon._officers:
				if officer.phase != ParkCordon.Officer.Phase.GONE and cordon._seen(officer.at):
					since_seen = 0.0
		# People of the events walk on their own between the cordon's steps.
		for live in persons:
			if _is_out(live):
				live.step(delta)
		if cordon.is_closed() and _nothing_walks(cordon):
			closed_for = AFTER
	_out.close()
	cordon.clear()
	bus.free()
	root.remove_child(city)
	city.free()
	await (Engine.get_main_loop() as SceneTree).process_frame


func _is_out(live: EventInstance) -> bool:
	return is_instance_valid(live) and not live.is_queued_for_deletion() and not live.is_gone()


func _nothing_walks(cordon: ParkCordon) -> bool:
	for officer in cordon._officers:
		if officer.phase != ParkCordon.Officer.Phase.GONE:
			return false
	for person in cordon._people:
		if not person.gone:
			return false
	return true


func _write_the_person(tag: String, n: int, live: EventInstance) -> void:
	if not _is_out(live):
		_person(tag, n, "- 00000000 00000000 2 0")
		return
	_person(tag, n, "%s %s %d %s" % [live.row().id(), Text.v(live.global_position), int(live.is_on_its_way_out()),
			Text.way(live.way_left())])


## A person as they stand before a step (`pe`), written where it is otherwise than the last written of them, or as
## being sent off has made of them (`pa`), which is what they are from then on.
func _person(tag: String, n: int, now: String) -> void:
	var key := "pe %d" % n
	if tag == "pa":
		_last[key] = now
		_write("pa %d %s" % [n, now])
	elif _last.get(key, "") != now:
		_last[key] = now
		_write("pe %d %s" % [n, now])


## What the cordon is after a step, and what its figures, poles and ribbons make of the frame that follows.
func _state(cordon: ParkCordon, delta: float, people: Array[ParkFigure]) -> void:
	_is("T", "T %s %s %s" % [Text.f(cordon._elapsed), Text.f(cordon._deadline), Text.f(cordon._closed_at)])
	var gap := PackedStringArray()
	for stretch in cordon.gap:
		gap.append(str(cordon._stretches.find(stretch)))
	_is("G", "G %s" % " ".join(gap))
	_is("lg", "lg %s" % Text.v(cordon.last_gap))
	_is("ex", "ex %s" % Text.way(cordon._exit))
	var taped := PackedStringArray()
	for s in cordon._stretches.size():
		var stretch := cordon._stretches[s]
		var tiles := PackedStringArray()
		for tile in stretch.tiles:
			tiles.append("%d,%d" % [tile.x, tile.y])
		_is("S %d" % s, "S %d %s %s %d,%d %d %s" % [s, Text.v(stretch.a), Text.v(stretch.b), stretch.outward.x,
				stretch.outward.y, int(stretch.needed), " ".join(tiles)])
		if stretch.taped:
			taped.append(str(s))
	_is("tp", "tp %s" % " ".join(taped))
	var poles: Array[CordonPole] = cordon._poles._standing
	for n in poles.size():
		var pole := poles[n]
		if pole._is_falling():
			pole._process(delta)
		var falling := pole._is_falling()
		_is("P %d" % n, "P %d %s %s %s %s" % [n, Text.v(pole.position), Text.f(pole._falls_for if falling else 0.0),
				Text.f(pole._fallen if falling else 0.0), Text.v(pole._from if falling else Vector2.ZERO)])
	for n in cordon._officers.size():
		var officer := cordon._officers[n]
		_is("o %d" % n, "o %d %d %d %s %s %s %d %d %d %d %s" % [n, int(officer.job), int(officer.phase),
				Text.v(officer.at), Text.v(officer.trail.stands_at()), Text.v(officer.heading), officer.next,
				officer.taped_upto, int(officer.holding), int(officer.straight), Text.f(officer.tape_speed)])
		var figure := officer.node
		if figure == null or not is_instance_valid(figure) or officer.phase == ParkCordon.Officer.Phase.GONE:
			continue
		figure._process(delta)
		var motion: StandingMotion = figure._motion
		_is("f %d" % n, "f %d %s %s %s %d %d %s %d %d %d %d %d" % [n, Text.v(figure._stood_at),
				Text.v(figure._stands_at), Text.v(figure._heading), int(figure._moving), figure._sector,
				Text.f(figure._step.at_the_tick()), figure._arm.state() if figure._arm else -1,
				int(motion.breathes_out()), int(motion.weight()), int(motion.look()), int(motion.eyes_shut())])
		if officer.stringer == null:
			continue
		var ribbons: Array[CordonRibbon] = [officer.stringer._loose, officer.stringer._pulled]
		for which in 2:
			var ribbon := ribbons[which]
			ribbon._process(delta)
			var shown := ribbon.visible
			var from := Vector2.ZERO
			var end := Vector2.ZERO
			if shown:
				from = ribbon._from.position
				end = ribbon._end()
			_is("R %d %d" % [n, which], "R %d %d %d %s %s %s %s %d %d %d %d" % [n, which, int(shown), Text.v(from),
					Text.v(end), Text.f(ribbon._out), Text.f(ribbon._sunk), int(ribbon._lies), int(ribbon._is_crossed),
					int(ribbon._runs), int(ribbon._is_across)])
	for n in cordon._people.size():
		var person := cordon._people[n]
		var way := -1
		var covered := 0.0
		if person.node and is_instance_valid(person.node):
			way = person.node._sector
			covered = person.node._travelled
		var number := people.find(person.figure)
		_is("h %d" % number, "h %d %s %d %d %d %s" % [number, Text.v(person.at), int(person.node != null),
				int(person.gone), way, Text.f(covered)])
