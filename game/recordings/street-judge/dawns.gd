extends "res://game/recordings/dawn/played_run.gd"
## **What the street's judge is asked in the dawns of one run, with every answer, in the order asked.** The run is the
## dawn recorder's; this puts a judge, a builder and a dawn that say what they are asked in the place of the game's.
## `game/crates/street-judge/tests/old_game/dawns.rs` reads the lines and gives the same.
##
## One file is one dawn, `judge-<seed>-<day>.jsonl`, each line a list whose first word says what it is:
##
## - `ground`: what the ground is made of, `Today`'s steps with their inputs, and what they came to;
## - `corridor`: the corridor of the day's routes; `judge`: the settings of one judge; `quiet`: what it keeps quiet;
## - `row`, `plan`: a row or a plan the lines after it name by its place in the order written;
## - `among`: the plans the next questions are asked among, as what differs from the list before (so many kept at the
##   head, so many at the end, those between), with how many the day had placed itself;
## - `build`: a row at a tile, and the plan it got; `room`, `lines`: a question to a judge, and its answer;
## - `offers`: the ground of a row, summed up.
##
## The small set leaves out most questions: each rule keeps its first refusals of each row, and one in so many of the rest.

const Listening := preload("listening.gd")

## Of the small set: so many questions of a kind are kept, and one in so many after that.
const FIRST_OF_A_KIND := 2
const ONE_IN := 211


## The rows of plans, each written once and named by its place.
class Rows extends RefCounted:
	var inner: RefCounted
	var known := {}
	var write := Callable()

	func fail(why: String) -> void:
		inner.call("fail", why)

	func place_of(file: RefCounted, plan: EventPlan, day: int) -> int:
		if not known.has(plan._declared):
			var fields: Array[String] = inner.call("written", file, plan, day)
			known[plan._declared] = known.size()
			write.call("[\"row\",{%s}]" % ",".join(fields))
		return known[plan._declared]

	## As `row_form.gd` answers a plan's row, but only where it stands among the rows written.
	func written(file: RefCounted, plan: EventPlan, day: int) -> Array[String]:
		return ["\"at\":%d" % place_of(file, plan, day)] as Array[String]


var is_small := false
var _own_folder := ""
var _judged_days: Array[int] = []
var _out: FileAccess
var _lines_file: DawnFile
var _row_book: Rows
var _known := {}
var _last: Array[int] = []
var _judges := 0
var _kinds := {}
var _asked := 0
## The questions asked, whether written or not.
var asked_in_all := 0


func open_judged(tree: SceneTree, folder: String, seed_value: int, asked: Dictionary, days: Array[int], small: bool) -> void:
	is_small = small
	_own_folder = folder
	_judged_days = days
	open(tree, folder, seed_value, asked, [-1] as Array[int], "all")
	if not faults.is_empty():
		return
	var events := _simulation.events()
	var planner: DayPlanner = _planner_with_our_dawn().new(events.world)
	planner.set("on_start", _on_planning_starts)
	planner.set("on_planned", _on_planned)
	planner.set("dawn_of", _dawn_of)
	events._planner = planner


## The game's planner with the one line that makes the dawn handed to us: its text is read and not copied.
func _planner_with_our_dawn() -> GDScript:
	var text := FileAccess.get_file_as_string("res://src/events/simulation/day_planner.gd")
	var from := text.find("\nfunc _plan_a_day(")
	var end := text.find("\n## ", from)
	var body := text.substr(from, end - from)
	var made := "var dawn := DawnContext.new("
	if from < 0 or end < 0 or body.count(made) != 1:
		faults.append("the day planner makes its dawn in another way than dawns.gd knows")
	var script := GDScript.new()
	script.source_code = "extends DayPlanner\nvar on_start := Callable()\nvar on_planned := Callable()\nvar dawn_of := Callable()\n" \
			+ "\nfunc plan(spec: DaySpec, rng: RandomNumberGenerator, consumed: Array[String]) -> Plan:\n" \
			+ "\ton_start.call()\n\tvar made := super(spec, rng, consumed)\n\ton_planned.call(made, rng.seed)\n\treturn made\n" \
			+ body.replace(made, "var dawn: DawnContext = dawn_of.call(") + "\n"
	if script.reload() != OK:
		faults.append("the day planner's text does not stand by itself")
	return script


## Overrides the recorder's: of its files only the city's is the judge's.
func _store(file_name: String, text: String) -> void:
	if file_name.begins_with("city-"):
		super(file_name, text)


func play(day: int) -> void:
	_out = null
	if _judged_days.has(day):
		_out = FileAccess.open(_own_folder.path_join("judge-%d-%d.jsonl" % [_seed, day]), FileAccess.WRITE)
		_row_book = Rows.new()
		_row_book.inner = _rows
		_row_book.write = _line
		_lines_file = DawnFile.new(_row_book)
		_known = {}
		_last = []
		_judges = 0
		_kinds = {}
	await super(day)
	if _out != null:
		_out.close()
		print("[judge] seed %d day %d: %d questions so far, %d ms" % [_seed, day, asked_in_all, Listening.Judge.took / 1000])


func _line(text: String) -> void:
	_out.store_string(text + "\n")


# --------------------------------------------------------------- what the dawn is made of ---

func _dawn_of(rows: EventCatalogue, spec: DaySpec, day_seed: int, map: CityMap, walk: RouteSource, calm: CalmAreas,
		builder: PlanBuilder, ground_of: Callable) -> DawnContext:
	if _out == null:
		return DawnContext.new(rows, spec, day_seed, map, walk, calm, builder, ground_of)
	var f := _lines_file
	var arcs := CityState.new()
	arcs.restore(_run.attempt_spend().block_arcs().snapshot())
	var closures: Array[String] = []
	for closure in _streets.closures():
		if closure is not ParkClosure:
			closures.append("[%s,%s]" % [f._text(str(RoadClosure.Kind.find_key(closure.kind()))), f._street(closure.street_key())])
	var pits: Array[Vector2i] = []
	for road: RoadDugUp in _city._roads_dug_up(_streets.closures()):
		pits.append_array(road.tiles())
	_line("[\"ground\",{%s}]" % ",".join([
		f._named("arcs", JSON.stringify(arcs.snapshot())),
		f._named("spent", f._list(_run.calendar().settled_this_act(), f._cell)),
		f._named("fenced", f._cell(map._fenced_park_state)),
		f._named("fenced_act", str(map._fenced_park_state_act)),
		f._named("act", str(map._act_for_the_next_repaint)),
		f._named("closures", "[%s]" % ",".join(closures)),
		f._named("dug_up", f._list(pits, f._cell)),
		f._named("held", f._pairs(f._held_streets(map), f._street, f._whole)),
		f._named("soft", f._list(map.soft_sealed_tiles().keys(), f._cell)),
		f._named("closure_pits", f._list(map._closure_tree_pits.keys(), f._cell)),
		f._named("seal_pits", f._list(map._seal_tree_pits.keys(), f._cell)),
		f._named("tiles", str(map.tile_types().hex_encode().hash())),
		f._named("closed", f._list(map.closed_tile_set().keys(), f._cell)),
	]))
	var corridor := walk.corridor()
	var home := corridor.street_it_starts_in()
	_line("[\"corridor\",{%s}]" % ",".join([
		f._named("node_depth", f._text(corridor._node_depth.hex_encode())),
		f._named("segment_depth", f._pairs(corridor._segment_depth, f._street, f._whole)),
		f._named("gaps", f._list(corridor._gaps.keys(), f._street)),
		f._named("junctions", f._list(corridor.route_junctions(), f._cell)),
		f._named("home_street", f._segment(home) if home != null else "null"),
	]))
	var dawn := Listening.Dawn.new(rows, spec, day_seed, map, walk, calm, Listening.Builder.over(builder, _on_built), ground_of)
	dawn.on_made = _on_a_judge
	return dawn


func _on_a_judge(judge: Listening.Judge, dawn: DawnContext, is_the_days: bool) -> void:
	judge.number = _judges
	_judges += 1
	judge.on_asked = _on_room
	judge.on_lines = _on_lines
	judge.on_quiet = func(of: Listening.Judge, ground: Array[Rect2]) -> void:
		_line("[\"quiet\",%d,%s]" % [of.number, _lines_file._list(ground, _lines_file._area)])
	var f := _lines_file
	var alone: Array[Rect2] = []
	if is_the_days:
		alone = dawn._leave_alone()
	var spec := dawn.spec()
	_line("[\"judge\",{%s}]" % ",".join([
		f._named("leave_alone", f._list(alone, f._area)),
		f._named("doors", f._list(Array(dawn.doors()), f._place)),
		f._named("one_notice", f._yes(is_the_days and spec.notices_one_at_a_time())),
		f._named("main_open", f._yes(not is_the_days or not spec.seals_off_the_main_road())),
		f._named("kept_open", f._list(dawn._fire_streets._open.keys() if is_the_days else [], f._street)),
		f._named("may_burn", f._list(dawn._fire_streets._burn.keys() if is_the_days else [], f._street)),
		f._named("drawn", f._yes(is_the_days)),
		f._named("rules", f._list(judge._rules, _class_of)),
	]))


func _class_of(rule: StreetRule) -> String:
	var script: Script = rule.get_script()
	return "\"%s\"" % script.get_global_name()


# ----------------------------------------------------------------------- questions ---

## Whether a question of this kind is written: all of a large set, a few of a small one.
func _takes(kind: String) -> bool:
	_asked += 1
	var had: int = _kinds.get(kind, 0)
	_kinds[kind] = had + 1
	return not is_small or had < FIRST_OF_A_KIND or had % ONE_IN == 0


## The place of `plan` among the plans written, it written first where it is not or has changed since.
func _place_of(plan: EventPlan) -> int:
	var key := [plan.get_instance_id(), plan.line_version(), plan.role()]
	if not _known.has(key):
		var written := _lines_file._placement(plan, _streets.region_plan().gate_states(), _day)
		_known[key] = _known.size()
		_line("[\"plan\",%s,%s]" % [written, _boxes(plan)])
	return _known[key]


func _among(around: Array[EventPlan], placed: int, but: EventPlan = null) -> void:
	var now: Array[int] = []
	for plan in around:
		if plan != but:
			now.append(_place_of(plan))
	var head := 0
	while head < now.size() and head < _last.size() and now[head] == _last[head]:
		head += 1
	var end := 0
	while end < now.size() - head and end < _last.size() - head and now[now.size() - 1 - end] == _last[_last.size() - 1 - end]:
		end += 1
	if head == now.size() and head == _last.size():
		return
	_line("[\"among\",%d,%d,%s,%d]" % [head, end, str(now.slice(head, now.size() - end)), placed])
	_last = now


## The boxes of the plan's picture: the vehicle's or null, the reach of its people, its people.
func _boxes(plan: EventPlan) -> String:
	var pictures := _simulation.events().world.plan_builder().drawn_boxes()
	var vehicle := pictures.vehicle_of(plan, _map)
	return "[%s,%s,%s]" % [_box(vehicle) if vehicle != null else "null", _lines_file._area(pictures.people_reach(plan, _map)),
		_lines_file._list(pictures.people_of(plan, _map), _box)]


func _box(drawn: DrawnBoxes.Drawn) -> String:
	return "[%s,%s,%s]" % [_lines_file._area(drawn.box()), _lines_file._bits(drawn.sorts_at()), _lines_file._bits(drawn._may_be_covered)]


func _candidate(plan: EventPlan) -> String:
	var f := _lines_file
	return "%d,%s,%s,%s" % [_row_book.place_of(f, plan, _day), f._place(plan.placed_at()), f._list(Array(plan.walks()), f._place),
		f._place(plan.faces())]


func _on_room(judge: Listening.Judge, plan: EventPlan, role: GameEnums.BlockerRole, tile: Vector2i, placed: Array[EventPlan],
		around: Array[EventPlan], ask: RoomAsk) -> void:
	asked_in_all += 1
	var by := judge.refused_by
	if by == "" and ask.was_refused_by_the_ground_alone():
		by = "a beat on a route"
	if not _takes("%s %s %s" % [by, plan.row_id(), str(ask.room())]):
		return
	if around.slice(0, placed.size()) != placed:
		faults.append("seed %d day %d: a question whose list does not begin with what is placed" % [_seed, _day])
	_among(around, placed.size())
	var f := _lines_file
	var candidate := _candidate(plan)
	_line("[\"room\",%d,%s,%d,%s,%s,%s,\"%s\",%d,%s]" % [judge.number, candidate, role, f._cell(tile), f._bits(ask.room()),
		f._yes(ask.was_refused_by_the_ground_alone()), by, plan.role(), _boxes(plan) if by in ["", "InViewRule"] else "null"])


func _on_lines(judge: Listening.Judge, plan: EventPlan, around: Array[EventPlan], kept: bool) -> void:
	asked_in_all += 1
	if not _takes("lines %s %s" % [kept, plan.row_id()]):
		return
	_among(around, around.size(), plan)
	_line("[\"lines\",%d,%s,%d,%s]" % [judge.number, _candidate(plan), plan.role(), _lines_file._yes(kept)])


func _on_built(def: EventDef, tile: Vector2i, within: Rect2i, passes: bool, rng: RandomNumberGenerator, first: int,
		made: EventPlan) -> void:
	if _out == null or not _takes("build %s %s" % [def.id(), made != null]):
		return
	var f := _lines_file
	# A row that draws nothing may be handed a generator nobody seeded, another at each run: it is written as none.
	var draws := rng != null and rng.state != first
	var row := _row_book.place_of(f, made if made != null else EventPlan.new(def, _map.tile_to_world(tile)), _day)
	_line("[\"build\",%d,%s,%s,%s,\"%d\",\"%d\",\"%d\",%s]" % [row, f._cell(tile), f._cells(within), f._yes(passes),
		rng.seed if draws else 0, first if draws else 0, rng.state if draws else 0,
		"null" if made == null else "[%s,%s,%s]" % [f._place(made.placed_at()), f._list(Array(made.walks()), f._place), f._place(made.faces())]])


# ------------------------------------------------------------------------- the ground ---

func _on_planned(plan: DayPlanner.Plan, day_seed: int) -> void:
	super(plan, day_seed)
	if _out == null:
		return
	var ground := plan.ground()
	var rows := _simulation.events().world.rows()
	for kind: int in GameEnums.EventKind.values():
		for def in rows.of_kind(kind, _day, 0):
			var row := def.for_day(_day)
			var place := _row_book.place_of(_lines_file, EventPlan.new(row, _map.home_world_position()), _day)
			var sums: Array[String] = [_sum(ground.offers_for(row))]
			for role: int in GameEnums.BlockerRole.values():
				sums.append(_sum(ground.offers_for_role(row, role)))
			sums.append(_sum(ground.offers_for(row, EventDef.Pavement.AT_THE_FRONT)))
			var fronts := {}
			for tile in ground.fronts_short_of_road(row):
				fronts[tile] = 1
			sums.append(_sum(fronts))
			_line("[\"offers\",%d,%s,[%s]]" % [place, _lines_file._yes(ground.is_a_wall_by_cost(row)), ",".join(sums)])


## How many tiles, and a sum in which each tile, how often it is offered and its place in the order count.
func _sum(offers: Dictionary) -> String:
	var sum := 0
	for tile: Vector2i in offers:
		var times: int = offers[tile]
		sum = (sum * 31 + tile.x * 7 + tile.y * 1009 + times * 100003) % 1000000007
	return "[%d,%d]" % [offers.size(), sum]
