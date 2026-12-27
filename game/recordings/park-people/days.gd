extends RefCounted
## Who is in which park and what each does, asked of the old game: a real `City` is built, a day dawns in it, the park's
## people are stood, and they are stepped by hand under a view that shows all of the city, one park or none, asked when
## they may get up, and some of them sent away. `crates/park-people/src/old_game.rs` reads `days-<seed>.answers`, beside
## the city's own `city-<seed>.json`, in the form of `lines.gd` and:
##   case <seed> <day> <sizes>
##   fenced <x> <y> <act> | block <x> <y> | spoiled <x> <y> <w> <h> | kept <x> <y> <w> <h>     the day, as it is handed on
##   p <at x> <at y> <r> <g> <b> <a> <kind> <who> <way> <play> <roll> <together>             one person, in their order
##   seat <x> <y>                                a seat somebody came to
##   on <x> <y> <w> <h> : <numbers>              those on these tiles
##   t <delta> <x> <y> <w> <h>                   a step, under this view
##   s <number> <pose> <look> <up> <gone> <next> : <lines>   a person who has changed since it was last written; the
##                                               lines are those of the last moment they were in view
##   m <x> <y> <w> <h>                           a moment: what is in this view is drawn
##   w <number> <after> <in>                     in how many seconds they may get up
##   take <number> <pose> <who> <child>          they get up and go

const Lines := preload("lines.gd")
const CityFile := preload("../facts/city_file.gd")

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const SMALL_SEEDS: Array[int] = [4242, 4244, 4247]
const LARGE_SEEDS: Array[int] = [4242, 4243, 4244, 4245, 4246, 4247, 7, 90]
const DAYS: Array[int] = [1, 5, 9, 14]
## The days on which a park stands behind its fence, on which calm ground is spoiled, and on which the dawn keeps
## ground in the parks.
const FENCED_DAYS: Array[int] = [5, 14]
const SPOILED_DAYS: Array[int] = [9, 14]
const KEPT_DAYS: Array[int] = [5, 9, 14]
## The day each city's people are stepped on in the small set; the large one steps every day.
const STEPPED: Dictionary[int, int] = {4242: 5, 4244: 9, 4247: 1}
const EVERYWHERE := Rect2(-100000.0, -100000.0, 200000.0, 200000.0)
const NOWHERE := Rect2(-90000.0, -90000.0, 10.0, 10.0)


## A screen with no viewport behind it, whose box is moved by hand.
class MovedView extends DrawnView:
	var shown := EVERYWHERE

	## Overrides DrawnView.has_screen.
	func has_screen() -> bool:
		return true

	## Overrides DrawnView.box.
	func box() -> Rect2:
		return shown


var _lines := Lines.new()
var _city: City
var _view: MovedView
var _people: Array[ParkFigure] = []
var _last: Array[String] = []
var _drawn: Array[String] = []


func record(folder: String, large: bool, root: Node) -> void:
	for seed_value in LARGE_SEEDS if large else SMALL_SEEDS:
		_lines.open(folder.path_join("days-%d.answers" % seed_value))
		var days: Array[int] = []
		if large:
			days.assign(range(1, 15))
		else:
			days.assign(DAYS)
		for day in days:
			_one_case(folder, seed_value, day, large or STEPPED.get(seed_value, 0) == day, root)
		_lines.out.close()


func _one_case(folder: String, seed_value: int, day: int, stepped: bool, root: Node) -> void:
	var writer := CityFile.new()
	var map := writer.made(seed_value)
	writer.keep(map, seed_value, folder)
	var run := RunCity.started_run(seed_value)
	_lines.library = Lines.Sinks.NamingLibrary.new()
	_city = RunCity.new_city(CITY_SCENE)
	root.add_child(_city)
	_city.draw_scenery_through(_lines.sinks.scenery())
	_view = MovedView.new()
	_city.use_the_drawn_view(_view)
	RunCity.build(_city, run, map, null, false, _lines.library)

	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	var out := _lines.out
	out.store_line("case %d %d %s" % [seed_value, day, writer.sizes_of(seed_value)])
	var chance := RandomNumberGenerator.new()
	chance.seed = seed_value * 100 + day
	var parks: Array[Vector2i] = []
	for block: Vector2i in map.blocks_with_plans():
		if state.purpose_of(map.plans_by_block(), block) == GameEnums.BlockPurpose.PARK \
				and map.layout_of(block) != null and map.layout_of(block).has_open_ground():
			parks.append(block)
	var act := Tuning.act_for_day(day)
	if day in FENCED_DAYS and not parks.is_empty():
		var fenced := parks[chance.randi_range(0, parks.size() - 1)]
		map.set_fenced_park_state(fenced, act, act)
		out.store_line("fenced %d %d %d" % [fenced.x, fenced.y, act])
	_city.start_day(state, day, chance, DaySpec.for_day(day))
	out.store_line("block %d %d" % [map.fenced_park_block().x, map.fenced_park_block().y])

	var spoiled: Array[Rect2i] = []
	if day in SPOILED_DAYS and parks.size() > 1:
		var ground := map.layout_of(parks[chance.randi_range(0, parks.size() - 1)]).open_ground()
		spoiled.append(Rect2i(ground.position + Vector2i(1, 1), Vector2i(2, 2)))
		out.store_line("spoiled %d %d %d %d" % [spoiled[0].position.x, spoiled[0].position.y, 2, 2])
	var kept: Array[Rect2] = []
	if day in KEPT_DAYS:
		for block in parks:
			var lawn := map.tile_rect_to_world(map.layout_of(block).open_ground())
			for _animal in 6:
				var at := lawn.position + Vector2(chance.randf(), chance.randf()) * lawn.size
				kept.append(Rect2(at.round(), Vector2(chance.randi_range(20, 90), chance.randi_range(16, 60))))
		for rect in kept:
			out.store_line("kept %s %s %s %s" % [Lines.f32(rect.position.x), Lines.f32(rect.position.y),
					Lines.f32(rect.size.x), Lines.f32(rect.size.y)])
	_city.people_the_parks(spoiled, kept)

	_people = _city.park_people_within(EVERYWHERE)
	_write_the_people(map, state, parks, spoiled, kept)
	for block in parks:
		var open := map.layout_of(block).open_ground()
		for cells: Rect2i in [open, Rect2i(open.position, open.size / 2), open.grow(-3)]:
			var found: Array[int] = []
			for figure in _city.park_people_within(map.tile_rect_to_world(cells)):
				found.append(_people.find(figure))
			out.store_line("on %d %d %d %d : %s" % [cells.position.x, cells.position.y, cells.size.x, cells.size.y,
					Lines.numbers(found)])
	if stepped:
		_step_them(map, parks, chance)
	root.remove_child(_city)
	_city.free()


func _write_the_people(map: CityMap, state: CityState, parks: Array[Vector2i], spoiled: Array[Rect2i],
		kept: Array[Rect2]) -> void:
	# Who they are as they are placed, which the figures hold no part of but for the clock.
	var placed: Array[ParkPeople.Placed] = []
	for block in parks:
		var layout := map.layout_of(block)
		if block == map.fenced_park_block() or spoiled.any(func(ground: Rect2i) -> bool:
				return ground.intersects(layout.open_ground())):
			continue
		placed.append_array(ParkPeople.placed(map, block, layout, kept))
	assert(placed.size() == _people.size(), "the city stood other people than were placed")
	assert(state != null)
	for number in _people.size():
		var figure := _people[number]
		var at := figure.position
		var coat := figure.coat()
		var play: StringName = figure.look().get("_play")
		assert(at == placed[number].at(), "the city stood them in another order than they were placed")
		_lines.out.store_line("p %s %s %s %s %s %s %d %s %s %s %d %d" % [Lines.f32(at.x), Lines.f32(at.y),
				Lines.f32(coat.r), Lines.f32(coat.g), Lines.f32(coat.b), Lines.f32(coat.a), figure.look().kind(),
				figure.look().who(), figure.look().way(), play, placed[number].roll(), placed[number].together()])
		if figure.look().kind() in [ParkPeople.Pose.SITTING, ParkPeople.Pose.CHILD_SWINGING]:
			_lines.out.store_line("seat %s %s" % [Lines.f32(at.x), Lines.f32(at.y)])


func _step_them(map: CityMap, parks: Array[Vector2i], chance: RandomNumberGenerator) -> void:
	_last = []
	_drawn = []
	for figure in _people:
		figure.residence().set_resident(true)
		# The shadow the figure made is changed for one that remembers what it is cast.
		var had: GroundShadow = figure.get("_shadow")
		figure.remove_child(had)
		had.free()
		var shadow := _lines.shadow()
		figure.add_child(shadow)
		figure.set("_shadow", shadow)
		figure.call("_cast")
		_last.append("")
		_drawn.append("")
	var views: Array[Rect2] = [EVERYWHERE, NOWHERE]
	for block in parks:
		var lawn := map.tile_rect_to_world(map.layout_of(block).open_ground())
		views.append(Rect2(lawn.position, lawn.size * 0.5))
		views.append(lawn)
	_moment(EVERYWHERE)
	for step in 260:
		if step == 120:
			for number in _people.size():
				var after := chance.randf_range(0.0, 6.0)
				_lines.out.store_line("w %d %s %s" % [number, Lines.f64(after),
						Lines.f64(_people[number].gets_up_in(after))])
			for number in _people.size():
				if number % 3 == 0:
					var figure := _people[number]
					var clock: ParkPersonClock = figure.get("_clock")
					var now: float = figure.get("_now")
					clock.run_to(now)
					_lines.out.store_line("take %d %s %s %d" % [number, clock.pose(), figure.look().who(),
							int(figure.look().is_a_child())])
					figure.step_away()
		var delta := chance.randf_range(0.01, 0.6)
		var view := views[0]
		if step > 40 and step % 80 > 40:
			view = views[1 + (step / 20) % (views.size() - 1)]
		_view.shown = view
		_lines.out.store_line("t %s %s" % [Lines.f64(delta), _rect(view)])
		for figure in _people:
			if figure.is_processing():
				figure._process(delta)
		if step % 6 == 5 or step >= 120 and step < 126:
			_moment(view)


## Draws what is in `view`, and writes down every person whose state or lines are not what was last written.
func _moment(view: Rect2) -> void:
	_view.shown = view
	for number in _people.size():
		var figure := _people[number]
		var clock: ParkPersonClock = figure.get("_clock")
		if _view.shows(figure, ParkPersonLook.REACH):
			figure._draw()
			var found := _lines.shadow_lines(figure.get("_shadow") as Lines.RecordingGroundShadow)
			found.append_array(_lines.laid_lines(figure.coat()))
			_drawn[number] = Lines.numbers(found)
		var written := "%s %s %d %d %s : %s" % [clock.pose(), clock.look(), int(clock.breathes_in()),
				int(figure.is_gone()), Lines.f64(clock.next_change()), _drawn[number]]
		if written != _last[number]:
			_lines.out.store_line("s %d %s" % [number, written])
			_last[number] = written
	_lines.out.store_line("m %s" % _rect(view))


func _rect(rect: Rect2) -> String:
	return "%s %s %s %s" % [Lines.f32(rect.position.x), Lines.f32(rect.position.y), Lines.f32(rect.size.x),
			Lines.f32(rect.size.y)]
