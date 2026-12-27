extends "res://game/recordings/street-judge/dawns.gd"
## **What the draws of a day's units ask and are answered, in the dawns of one run.** The run is the dawn recorder's, played
## with every step of the resistance touched, so its dawns are those of the recorder's sets and their files stand beside
## what is written here: the city, the routes, the day's plan, the places and what each unit drew. The judge and the
## builder that say what they are asked are those of `street-judge/`.
## `game/crates/dawn-draws/tests/old_game/asked.rs` reads the lines.
##
## `asked-<seed>-<day>.jsonl` is one dawn whose units are drawn as the walk starts, and `walked-<seed>-<day>.jsonl` one
## whose units are drawn on a walk: ahead of their turn, a few steps at a time, round what her walk lays. Each line is a
## list whose first word says what it is:
##
## - `day`: where she starts, the weights of the ground, the piles of sacks, the places open before a
##   unit draws, and the bodies that stand besides, by their places in the day's plans;
## - `row`: a row the units draw, whether it is a wall by its cost, its own ground: how many tiles in turn are not and are,
##   over the city's tiles row by row;
## - `fill`: the marbles of a view's bag on a kind of ground;
## - `unit`: a unit begins a draw: its bag's seed, what the unit weighs each marble of its fill, and each that came up, with
##   whether it was taken; written once the draw is over;
## - `build`: a row at a tile, where its stream stands, and the plan it got; `room`: a plan judged, among which plans (how
##   many, and a sum of what they are), and the verdict;
## - `reach`, `circle`: where she can get to once every unit has drawn;
## - of a walk alone, what is done, in order: `near`, `drew`, `worked`, `again`, `ready`, `beat`, `back`.

## Of the small set: how many units of a dawn are drawn, in the order they draw.
const FIRST_UNITS := 90
## The tiles the reach is asked about: one in so many of the city's.
const REACH_EVERY := 97
const CIRCLE := 420.0
## A walk: how far she goes between two looks, how near a unit is drawn at once, one at a time, and worked ahead of.
const STRIDE := 230.0
const AT_ONCE := 260.0
const IN_TURN := 520.0
const AHEAD := 900.0
const LOOKS := 26


class Bag extends ViewBag:
	var inner: ViewBag
	var weights: Array[String] = []
	var came: Array[String] = []

	func _init() -> void:
		super({}, 0)

	## Overrides ViewBag.come_up.
	func come_up(scale: Callable) -> String:
		if weights.is_empty():
			var last := ""
			var times := 0
			for marble: String in inner._fill:
				var bytes := PackedFloat64Array([1.0 if marble == EMPTY else float(scale.call(marble))]).to_byte_array()
				bytes.reverse()
				var weight := bytes.hex_encode()
				if weight != last and times > 0:
					weights.append("[\"%s\",%d]" % [last, times])
					times = 0
				last = weight
				times += 1
			weights.append("[\"%s\",%d]" % [last, times])
		var marble := inner.come_up(scale)
		came.append("\"%s\"" % marble)
		return marble

	## Overrides ViewBag.take.
	func take() -> void:
		came.append("true")
		inner.take()

	## Overrides ViewBag.refuse.
	func refuse() -> void:
		came.append("false")
		inner.refuse()


class Listened extends UnitBags:
	var inner: UnitBags
	var on_bag := Callable()

	## Overrides UnitBags.bag_for.
	func bag_for(unit: PlacementUnit) -> ViewBag:
		var bag := Bag.new()
		bag.inner = inner.bag_for(unit)
		on_bag.call(unit, bag)
		return bag


## The days written, by the word their file begins with.
var _drawn_days: Array[int] = []
var _walked_days: Array[int] = []
var _written: FileAccess
var _units: Array[PlacementUnit] = []
var _bags: Array = []
var _fills := {}
var _draws_plan: DayPlanner.Plan
var _is_drawing := false


func open_drawn(tree: SceneTree, folder: String, seed_value: int, asked: Dictionary, drawn: Array[int],
		walked: Array[int], small: bool) -> void:
	_drawn_days = drawn
	_walked_days = walked
	open_judged(tree, folder, seed_value, asked, [] as Array[int], small)


## Overrides the recorder's: its files are in its own set.
func _store(_file_name: String, _text: String) -> void:
	pass


func play(day: int) -> void:
	var word := "asked" if _drawn_days.has(day) else ("walked" if _walked_days.has(day) else "")
	_written = null
	_draws_plan = null
	_is_drawing = false
	if word != "":
		_written = FileAccess.open(_own_folder.path_join("%s-%d-%d.jsonl" % [word, _seed, day]), FileAccess.WRITE)
		_lines_file = DawnFile.new(_rows)
	await super(day)
	_end_the_file()


func _say(text: String) -> void:
	if _written != null:
		_written.store_string(text + "\n")


func _end_the_file() -> void:
	if _written == null:
		return
	_say_the_bags()
	_written.close()
	_written = null


# --------------------------------------------------------------- what the dawn is made of ---

func _dawn_of(rows: EventCatalogue, spec: DaySpec, day_seed: int, map: CityMap, walk: RouteSource, calm: CalmAreas,
		builder: PlanBuilder, ground_of: Callable) -> DawnContext:
	if _written == null:
		return DawnContext.new(rows, spec, day_seed, map, walk, calm, builder, ground_of)
	var dawn := Listening.Dawn.new(rows, spec, day_seed, map, walk, calm, Listening.Builder.over(builder, _on_built), ground_of)
	dawn.on_made = func(judge: Listening.Judge, _dawn: DawnContext, _is_the_days: bool) -> void:
		judge.on_asked = _on_room
		judge.on_lines = func(_of: Variant, _plan: EventPlan, _around: Array[EventPlan], _kept: bool) -> void: pass
		judge.on_quiet = func(_of: Variant, _ground: Array[Rect2]) -> void: pass
	return dawn


func _on_planned(plan: DayPlanner.Plan, day_seed: int) -> void:
	super(plan, day_seed)
	if _written == null:
		return
	_draws_plan = plan
	_units = plan.unit_draw().units().all()
	_bags.clear()
	_fills.clear()
	_say_the_day(plan)
	var bags := Listened.new()
	bags.inner = plan.unit_draw()._bags
	bags.on_bag = _on_a_bag
	plan.unit_draw()._bags = bags
	_is_drawing = true
	if _walked_days.has(_day):
		_walk(plan)
		_end_the_file()


func _say_the_day(plan: DayPlanner.Plan) -> void:
	var f := _lines_file
	var ground := plan.ground()
	var weights := ground.weights()
	var all := plan.locations().all()
	var open: Array[int] = []
	for location in plan.locations().open_locations():
		open.append(all.find(location))
	var judge: RuledLocationGround = plan.unit_draw()._drawing._ground
	var standing: Array[int] = []
	for body in judge._standing:
		standing.append(plan.placements().find(body))
	if standing.has(-1):
		faults.append("seed %d day %d: a body that stands is none of the day's plans" % [_seed, _day])
	_say("[\"day\",{%s}]" % ",".join([
		f._named("she_starts_at", f._place(_map.stepping_out_position())),
		f._named("weights", str([weights.precinct(), weights.on_the_routes(), weights.rim(), weights.gap(), weights.deep()])),
		f._named("piles", f._list(GarbageSacks.alley_pile_tiles(_map, _day), f._cell)),
		f._named("open", str(open)),
		f._named("standing", str(standing)),
	]))
	var rows: Dictionary = plan.unit_draw()._drawing._rows
	for id: String in rows:
		var row: EventDef = rows[id]
		var role := EventScheduler.role_for(row, _day)
		var turns: Array[int] = []
		var is_own := false
		var times := 0
		for y in _map._size.y:
			for x in _map._size.x:
				var own := ground.offers_for_role_at(row, role, Vector2i(x, y))
				if own != is_own:
					turns.append(times)
					times = 0
					is_own = own
				times += 1
		turns.append(times)
		_say("[\"row\",\"%s\",%s,%s]" % [id, f._yes(ground.is_a_wall_by_cost(row)), str(turns)])


# ----------------------------------------------------------------------- questions ---

## A unit begins a draw. Of a small set the file ends with the first units.
func _on_a_bag(unit: PlacementUnit, bag: Bag) -> void:
	if _written == null:
		return
	if is_small and _drawn_days.has(_day) and _bags.size() >= FIRST_UNITS:
		_end_the_file()
		return
	var of := "\"%s\",\"%s\"" % [PlacementView.View.find_key(unit.view()), PlacementGround.Kind.find_key(unit.kind())]
	if not _fills.has(of):
		_fills[of] = true
		var marbles: Array[String] = []
		for marble: String in bag.inner._fill:
			marbles.append("[\"%s\",%d]" % [marble, bag.inner._fill[marble]])
		_say("[\"fill\",%s,[%s]]" % [of, ",".join(marbles)])
	_bags.append([_units.find(unit), of, bag.inner._rng.seed, bag])


func _say_the_bags() -> void:
	for drawn: Array in _bags:
		var bag: Bag = drawn[3]
		_say("[\"unit\",%d,%s,\"%d\",[%s],[%s]]" % [drawn[0], drawn[1], drawn[2], ",".join(bag.weights), ",".join(bag.came)])
	_bags.clear()


## A plan as one number: its row, its place, the way it faces, its role and its way.
func _sum_of(plan: EventPlan, role: int) -> int:
	var places := PackedVector2Array([plan.placed_at(), plan.faces()])
	places.append_array(plan.walks())
	return hash("%s %d %s" % [plan.row_id(), role, places.to_byte_array().hex_encode()])


func _sums_of(plans: Array[EventPlan]) -> String:
	var sums: Array[int] = []
	for plan in plans:
		sums.append(_sum_of(plan, plan.role()))
	return "%d,%d" % [plans.size(), hash(",".join(sums.map(func(sum: int) -> String: return str(sum))))]


func _on_room(_judge: Listening.Judge, plan: EventPlan, role: GameEnums.BlockerRole, tile: Vector2i,
		_placed: Array[EventPlan], around: Array[EventPlan], ask: RoomAsk) -> void:
	if _written == null or not _is_drawing:
		return
	_say("[\"room\",%d,%d,%s,%s,%s,%s,%d]" % [_sum_of(plan, role), role, _lines_file._cell(tile), _sums_of(around),
		_lines_file._bits(ask.room()), _lines_file._yes(ask.was_refused_by_the_ground_alone()), plan.role()])


func _on_built(def: EventDef, tile: Vector2i, within: Rect2i, passes: bool, rng: RandomNumberGenerator, first: int,
		made: EventPlan) -> void:
	if _written == null or not _is_drawing:
		return
	var f := _lines_file
	_say("[\"build\",\"%s\",%s,%s,%s,\"%d\",\"%d\",%s]" % [def.id(), f._cell(tile), f._cells(within), f._yes(passes),
		first, rng.state,
		"null" if made == null else "[%s,%s,%s]" % [f._place(made.placed_at()), f._list(Array(made.walks()), f._place), f._place(made.faces())]])


# ------------------------------------------------------------------------- the reach ---

## Overrides the recorder's: every unit has drawn and she stands at her door.
func _finish_the_draws() -> void:
	super()
	_is_drawing = false
	if _written == null:
		return
	var reach := _simulation.events()._walk_events.reach()
	var f := _lines_file
	var at := 0
	for y in _map._size.y:
		for x in _map._size.x:
			var tile := Vector2i(x, y)
			at += 1
			if at % REACH_EVERY != 0 or not _map.is_walkable(tile):
				continue
			var way := reach.way_from_home(tile)
			_say("[\"reach\",%s,%s,%d,%d]" % [f._cell(tile), f._yes(reach.reaches(tile)), way.size(), _sum_of_tiles(way)])
			if at % (REACH_EVERY * 12) != 0:
				continue
			var center := _map.tile_to_world(tile)
			var from: Array[Vector2i] = [tile]
			var found := reach.paths_within(_map, from, center, CIRCLE)
			var tiles: Array[Vector2i] = []
			tiles.assign(found.keys())
			_say("[\"circle\",%s,%d,%d,\"%s\"]" % [f._cell(tile), found.size(), _sum_of_tiles(tiles),
				PackedFloat64Array(found.values()).to_byte_array().hex_encode().md5_text()])


func _sum_of_tiles(tiles: Array[Vector2i]) -> int:
	var sum := 0
	for tile in tiles:
		sum = (sum * 31 + tile.x * 7 + tile.y * 1009) % 1000000007
	return sum


# -------------------------------------------------------------------------- the walk ---

## Walks from her door along the first way of the day's routes and draws the units as a walk does: at each look what is near is
## drawn at once, else the nearest wanted in turn, and those beyond are worked on, a few steps at a time. At every third
## look her walk lays something in the nearest unit still to draw, and gives every other of these back two looks later.
func _walk(plan: DayPlanner.Plan) -> void:
	var draw := plan.unit_draw()
	var units := draw.units()
	var locations := plan.locations()
	var all := locations.all()
	var f := _lines_file
	var rows: Array = (draw._drawing._rows as Dictionary).values()
	var laid: Array = []
	var looks := _looks()
	if looks.size() < LOOKS:
		faults.append("seed %d day %d: the walk is over after %d looks" % [_seed, _day, looks.size()])
	for look in looks.size():
		var at := looks[look]
		_say("[\"look\",%s]" % f._place(at))
		_say("[\"again\",%s]" % f._yes(draw.read_one_again()))
		var inside := units.undrawn_within(at, AT_ONCE)
		var wanted := units.undrawn_within(at, IN_TURN)
		var beyond := units.undrawn_within(at, AHEAD)
		for near: Array in [[AT_ONCE, inside], [IN_TURN, wanted], [AHEAD, beyond]]:
			var these: Array = near[1]
			_say("[\"near\",%s,%s]" % [f._bits(near[0]), str(these.map(_place_of_unit))])
		for unit in inside:
			_say_it_drew(plan, unit, draw.draw(unit))
		if inside.is_empty() and not wanted.is_empty():
			var next := draw.next_towards(wanted[0])
			_say("[\"ready\",%d,\"%s\"]" % [_place_of_unit(next), UnitDraw.Readiness.find_key(draw.readiness(next))])
			_say_it_drew(plan, next, draw.draw_one_towards(wanted[0]))
		if look >= 2 and look - 2 < laid.size() * 3 and look % 3 == 2 and (look / 3) % 2 == 0:
			var given: Array = laid[(look - 2) / 3]
			if given[0] != null:
				locations.give_back(given[0] as Location, given[1] as EventPlan)
				_say("[\"back\",%d]" % all.find(given[0]))
		if look % 3 == 0:
			laid.append(_lay_a_beat(draw, locations, beyond, rows, look))
		var left := [7 + (look * 37) % 90]
		var given_steps: int = left[0]
		var spent := func() -> bool:
			left[0] = int(left[0]) - 1
			return int(left[0]) <= 0
		for unit in units.undrawn_within(at, AHEAD):
			while int(left[0]) > 0 and not draw.is_worked_out(unit):
				if draw.work_ahead_towards(unit, spent):
					break
			if int(left[0]) <= 0:
				break
		var states: Array[String] = []
		for unit in beyond:
			states.append("[%d,\"%s\"]" % [_place_of_unit(unit), "DRAWN" if unit.is_drawn() else UnitDraw.Readiness.find_key(draw.readiness(unit))])
		_say("[\"worked\",%d,%d,[%s]]" % [given_steps, left[0], ",".join(states)])


## Where she looks, evenly along the longest way of the day's routes and back.
func _looks() -> Array[Vector2]:
	var looks: Array[Vector2] = []
	var at := _map.stepping_out_position()
	var turn := _map.tile_to_world(Vector2i(_map._size.x / 2, _map._size.y / 2))
	var far := _map.tile_to_world(Vector2i(_map._size.x - 1, _map._size.y - 1) if at.x + at.y < turn.x + turn.y else Vector2i.ZERO)
	for goal: Vector2 in [turn, far]:
		while looks.size() < LOOKS and at.distance_to(goal) > STRIDE:
			looks.append(at)
			at += (goal - at).normalized() * STRIDE
	while looks.size() < LOOKS:
		looks.append(at)
		at += Vector2.LEFT.rotated(looks.size()) * STRIDE
	return looks


func _place_of_unit(unit: PlacementUnit) -> int:
	return _units.find(unit)


func _say_it_drew(plan: DayPlanner.Plan, unit: PlacementUnit, placed: Array[EventPlan]) -> void:
	var sums: Array[int] = []
	for drawn in placed:
		sums.append(_sum_of(drawn, drawn.role()))
	var holds: Array[int] = []
	var rows := unit.drawn()
	for location in unit.locations():
		holds.append(rows.find(location._plan) if location._plan != null else -1)
	_say("[\"drew\",%d,%s,%s]" % [_place_of_unit(unit), str(sums), str(holds)])


## Lays a row of the day in the second nearest unit still to draw that has an open sidewalk or ground: `[location, plan]`.
func _lay_a_beat(draw: UnitDraw, locations: DayLocations, beyond: Array[PlacementUnit], rows: Array, look: int) -> Array:
	var skipped := look % 2
	for unit in beyond:
		if unit.is_drawn():
			continue
		for location in unit.locations():
			if not location.is_open() or location.kind() == Location.Kind.SECTION:
				continue
			if skipped > 0:
				skipped -= 1
				break
			var row: EventDef = rows[(look * 7) % rows.size()]
			var beat := EventPlan.new(row, location.centre())
			beat.give_role(EventScheduler.role_for(row, _day))
			_say("[\"beat\",%d,\"%s\",%s,%d,%s]" % [locations.all().find(location), row.id(), _lines_file._place(beat.placed_at()),
				beat.role(), "\"%s\"" % UnitDraw.Readiness.find_key(draw.readiness(unit))])
			locations.take_for_her_walk(location, beat)
			return [location, beat]
	_say("[\"beat\",-1]")
	return [null, null]
