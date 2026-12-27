extends "res://game/recordings/facts/city_file.gd"
## Each result of a dawn as one line of JSON, in the forms of `game/crates/facts/src/record/forms.rs`: the city by
## `city_file.gd`, whose writers of places, tiles and streets every result here is written with.

## The row of a plan as `ROW_FORM` makes it again (`row_form.gd`).
var _rows: RefCounted


## `rows` answers a plan's row (`row_form.gd`).
func _init(rows: RefCounted = null) -> void:
	_rows = rows


## The city of `seed_value` on the game's own sizes, whatever the seed: the cities no run is played on are those of
## `tests/test_generator.gd`, not those `made()` gives a seed for the other questions.
func on_the_games_sizes(seed_value: int) -> CityMap:
	return CityGenerator.generate(seed_value, StreetLattice.new(CitySizes.read({})))


## The whole file of `result` for the run `seed_value` on `day`, `fields` in the form's order.
func file(result: String, seed_value: int, day: int, fields: Array[String]) -> String:
	return "{\"form\":1,\"result\":\"%s\",\"seed\":%d,\"day\":%d,\"value\":{%s}}" % [result, seed_value, day,
		",".join(fields)]


# ------------------------------------------------------------------- results ---

## `TODAY_FORM`: the ground of `map` as it stands now.
func today(map: CityMap) -> Array[String]:
	return [
		_named("tiles", _text(map.tile_types().hex_encode())),
		_named("calm_blocks", _list(map.calm_blocks_now(), _cell)),
		_named("playgrounds", _list(map.playground_rects(), _cells)),
		_named("shut_calm", _list(map.shut_calm(), _cell)),
		_named("fenced_park", _cell(map.fenced_park_block()) if map.fenced_park_block() != Vector2i(-1, -1)
				else "null"),
		_named("fenced_park_act", _whole(map.fenced_park_act())),
		_named("shut_tiles", _list(map._shut_tiles.keys(), _cell)),
		_named("fenced_tiles", _list(map._fenced_tiles.keys(), _cell)),
		_named("closed_tiles", _list(map.closed_tile_set().keys(), _cell)),
		_named("soft_sealed_tiles", _list(map.soft_sealed_tiles().keys(), _cell)),
		_named("held", _pairs(_held_streets(map), _street, _whole)),
		_named("closure_tree_pits", _list(map._closure_tree_pits.keys(), _cell)),
		_named("seal_tree_pits", _list(map._seal_tree_pits.keys(), _cell)),
	]


## `LESSON_WALK_FORM`.
func lesson_walk(route: TutorialRoute) -> Array[String]:
	var bend: TutorialRoute.Bend = route.bend()
	return [
		_named("doorstep_street", _street(route.doorstep_street().key())),
		_named("junctions", _list(route.junctions(), _cell)),
		_named("lesson_streets", _list(route.lesson_streets(), _segment)),
		_named("lessons", _pairs(route._layout._streets, _lesson, _whole)),
		_named("sides", _list(route._line(), _whole)),
		_named("left_open", _list(route.left_open_units(), _cells)),
		_named("also_open", _list(route._also_open, _segment)),
		_named("park_block", _cell(route.park_block())),
		_named("park_rect", _cells(route._park_rect)),
		_named("park_street", _segment(route._park_street) if route._park_street != null else "null"),
		_named("remembered_park", _cells(route.remembered_park())),
		_named("units", _list(route._route_units(), _unit)),
		_named("slots", _list(route.lesson_slots(), _slot)),
		_named("bend", _bend(bend) if bend != null else "null"),
		_named("side_street_mouths", _list(route.side_street_mouths(), _mouth)),
		_named("alley_mouths", _list(route.alley_mouths(), _alley_mouth)),
		_named("named_mouths", _named_mouths(route.named_mouths())),
		_named("kept_ground", _list(route.kept_ground().keys(), _cell)),
	]


## `ROUTES_FORM`: the tree as it is grown, with its corridor.
func routes(tree: RouteTree) -> Array[String]:
	var branches: Array[String] = []
	for branch in tree.branches():
		var ways: Array[String] = []
		for way in branch.routes:
			ways.append(_list(way, _cell))
		branches.append("{%s,%s}" % [_named("area", _cell(branch.area)),
			_named("routes", "[%s]" % ",".join(ways))])
	var colours: Array[String] = []
	for node: Variant in tree._colours:
		var set_of: Dictionary = tree._colours[node]
		colours.append("[%s,%s]" % [str(node), _list(set_of.keys(), _whole)])
	var home := tree.street_it_starts_in()
	var adopted: Array[String] = []
	for way in tree._adopted:
		adopted.append(_list(way, _cell))
	var corridor := tree.corridor()
	var corridor_home := corridor.street_it_starts_in()
	return [
		_named("branches", "[%s]" % ",".join(branches)),
		_named("parents", _pairs(tree._parent, _whole, _whole)),
		_named("branches_of_node", "[%s]" % ",".join(colours)),
		_named("home_nodes", _list(tree._home.keys(), _whole)),
		_named("home_street", _segment(home) if home != null else "null"),
		_named("streets", _list(tree.streets_on_the_walk(), _segment)),
		_named("adopted", "[%s]" % ",".join(adopted)),
		_named("end_tiles", _list(tree.end_tiles().keys(), _cell)),
		_named("corridor", "{%s}" % ",".join([
			_named("node_depth", _text(corridor._node_depth.hex_encode())),
			_named("segment_depth", _pairs(corridor._segment_depth, _street, _whole)),
			_named("gaps", _list(corridor._gaps.keys(), _street)),
			_named("junctions", _list(corridor.route_junctions(), _cell)),
			_named("home_street", _segment(corridor_home) if corridor_home != null else "null"),
		])),
	]


## `REGION_PLAN_FORM`, the rows as they stand on `day`.
func region_plan(plan: RegionPlan, day: int) -> Array[String]:
	var gates := plan.gate_states()
	return [
		_named("walls", _list(plan.wall_segments(), _segment)),
		_named("doors", _list(plan.door_segments(), _segment)),
		_named("walled_alleys", _list(plan.walled_alleys(), _cells)),
		_named("wall_plans", _plans(plan.wall_plans(), gates, day)),
		_named("door_plans", _plans(plan.door_plans(), gates, day)),
		_named("gates", _list(gates, _gate)),
		_named("lights_down", _list(plan.lights_taken_down(), _place)),
	]


## `FIRES_FORM`.
func fires(of: FireStreets) -> Array[String]:
	return [
		_named("may_burn", _list(of._burn.keys(), _street)),
		_named("kept_open", _list(of._open.keys(), _street)),
	]


## `CLOSURES_FORM`.
func closures(of: Array[RoadClosure]) -> Array[String]:
	return [_named("closures", _list(of, _closure))]


## `DAY_PLAN_FORM`: the plan of `day`, `region` the day's region plan.
func day_plan(plan: DayPlanner.Plan, region: RegionPlan, day: int) -> Array[String]:
	var gates := region.gate_states()
	var calm := plan.calm()
	var rects: Array[String] = []
	for block in calm.blocks():
		rects.append(_cells(calm.rect_of(block)))
	return [
		_named("plans", _plans(plan.placements(), gates, day)),
		_named("gates", _list(gates, _gate)),
		_named("doors", _list(Array(plan.doors()), _place)),
		_named("belongs_to_a_day", _yes(plan.belongs_to_a_day())),
		_named("calm_blocks", _list(calm.blocks(), _cell)),
		_named("calm_rects", "[%s]" % ",".join(rects)),
		_named("used", _list(calm.used(), _cell)),
		_named("besides", _cell(calm.besides())),
		_named("spoiled", _list(plan.spoiled(), _cells)),
	]


## `RUN_FORM`: the run as its save has it.
func run(of: RunState) -> Array[String]:
	return [_named("data", _text(JSON.stringify(of.run_parts().run_data())))]


## `HOUSE_DOORS_FORM` and `UPPER_WINDOWS_FORM`: the places along the houses' fronts, under `name`.
func front_places(name: String, of: FrontPlaces) -> Array[String]:
	return [_named(name, _list(of._feet, _place))]


## `FALLS_FORM`: the walls that can fall into each street, in the order they were added.
func falls(of: FallPlaces) -> Array[String]:
	return [_named("streets", _pairs(of._by_street, _street, func(here: Array) -> String: return _list(here, _wall_fall)))]


## `FALLEN_FORM`: the walls that lie in the streets today, in the order they fell.
func fallen(of: Array[WallFall]) -> Array[String]:
	return [_named("walls", _list(of, _wall_fall))]


## `LOCATIONS_FORM`: the day's locations as dawn left them, before a unit draws, with what a draw is handed beside them.
## `plans` are the day's plans, the list a location's and a draw's plans are named by, by their places in it.
func locations(of: Array[Location], draw: UnitDraw, plans: Array[EventPlan], day_seed: int) -> Array[String]:
	var found: Array[String] = []
	for location in of:
		found.append(_location(location, plans))
	var among: Array[int] = []
	for plan in draw._dawn:
		among.append(_place_among(plan, plans))
	return [
		_named("day_seed", _whole(day_seed)),
		_named("locations", "[%s]" % ",".join(found)),
		_named("judged_among", _list(among, _whole)),
		_named("rows", _list(draw._drawing._rows.keys(), _text)),
	]


## The row of a plan and all else a plan is (`PLAN_FORM`), for a unit's rows, none of which has a gate.
func unit_row(plan: EventPlan, day: int) -> String:
	return _placement(plan, [] as Array[GateState], day)


## `DRAWN_UNIT_FORM`: one unit and what its draw placed. `rows` are the rows written by `unit_row()` as the draw ended,
## `holds` which of them each of its locations got.
func drawn_unit(unit: PlacementUnit, units: DayUnits, all: Array[Location], rows: Array[String],
		holds: Array[String]) -> String:
	var places: Array[int] = []
	for location in unit.locations():
		places.append(all.find(location))
	var order := units.all()
	var touching: Array[int] = []
	for other in units.touching(unit):
		touching.append(order.find(other))
	return "{%s}" % ",".join([
		_named("name", _text(unit.name())),
		_named("kind", _text(str(PlacementGround.Kind.find_key(unit.kind())))),
		_named("tiles", _cells(unit.tiles())),
		_named("rank", _whole(unit._ranking())),
		_named("view", _text(str(PlacementView.View.find_key(unit.view())))),
		_named("locations", _list(places, _whole)),
		_named("touching", _list(touching, _whole)),
		_named("rows", "[%s]" % ",".join(rows)),
		_named("holds", "[%s]" % ",".join(holds)),
	])


## `DRAWS_FORM`: every unit's draw, `units` written by `drawn_unit()` in the day's order, `order` the places of the
## units as they drew, and the ground the walk's reach holds shut before the first draw and after the last.
func draws(units: Array[String], order: Array[int], shut_by_dawn: Array, shut: Array) -> Array[String]:
	return [
		_named("units", "[%s]" % ",".join(units)),
		_named("order", _list(order, _whole)),
		_named("shut_by_dawn", _list(shut_by_dawn, _cell)),
		_named("shut", _list(shut, _cell)),
	]


## `TAGS_FORM`: the places the run's tags may take, and the walls' cells they were chosen from.
func tags(cells: Array[Vector2i], door: Vector2i, places: GraffitiPlaces) -> Array[String]:
	var found: Array[String] = []
	for index in places.size():
		var look := places.look(index)
		found.append("{%s}" % ",".join([
			_named("tile", _cell(places._tiles[index])),
			_named("sign", _text(str(GraffitiLook.Sign.find_key(look.which_sign())))),
			_named("pair", _whole(look.pair())),
			_named("shift", _bits(look.shift())),
		]))
	return [
		_named("cells", _list(cells, _cell)),
		_named("door", _cell(door)),
		_named("places", "[%s]" % ",".join(found)),
	]


## `DRESSING_FORM`: the ground the day's garbage keeps off, and what lies on the city once it is put out.
func dressing(kept_free: Array[Rect2], kept_open: Array[Rect2], sacks: Array, litter: Array[Litter.Placed],
		tags_standing: int) -> Array[String]:
	var found: Array[String] = []
	for placed: GarbageSacks.Placed in sacks:
		found.append("{%s}" % ",".join([
			_named("picture", _text(str(placed.picture()))),
			_named("at", _place(placed.at())),
			_named("tile", _cell(placed.site().tile())),
			_named("stops_her", _yes(placed.stops_her())),
		]))
	var loose: Array[String] = []
	for piece in litter:
		loose.append("[%s,%s]" % [_text(str(Litter.TEXTURES[piece.texture_index])), _place(piece.position)])
	return [
		_named("kept_free", _list(kept_free, _area)),
		_named("kept_open", _list(kept_open, _area)),
		_named("sacks", "[%s]" % ",".join(found)),
		_named("litter", "[%s]" % ",".join(loose)),
		_named("tags_standing", _whole(tags_standing)),
	]


# --------------------------------------------------------------------- pieces ---

## `FALL_FORM`.
func _wall_fall(fall: WallFall) -> String:
	return "{%s}" % ",".join([
		_named("lot", _cells(fall.lot_of_the_house())),
		_named("side", _text(str(WallFall.Wall.find_key(fall.side())))),
		_named("middle", _place(fall.middle())),
		_named("floors", _whole(fall.floors())),
		_named("bricks", _whole(fall.bricks())),
	])


## `LOCATION_FORM`.
func _location(location: Location, plans: Array[EventPlan]) -> String:
	var segment := location.segment()
	return "{%s}" % ",".join([
		_named("kind", _text(str(Location.Kind.find_key(location.kind())))),
		_named("street", _segment(segment) if segment != null else "null"),
		_named("section", _whole(location._section)),
		_named("tiles", _cells(location.tiles())),
		_named("whole", _cells(location._whole)),
		_named("center", _place(location.centre())),
		_named("view", _text(str(PlacementView.View.find_key(location.view())))),
		_named("available", _yes(location.is_available())),
		_named("plan", _whole(_place_among(location._plan, plans)) if location._plan != null else "null"),
	])


## The place of `plan` in the day's plans; the recording stops where it is none of them.
func _place_among(plan: EventPlan, plans: Array[EventPlan]) -> int:
	var at := plans.find(plan)
	if at < 0:
		_rows.call("fail", "a plan dawn put on the ground is not among the day's plans: %s" % plan.row_id())
	return at

## What `map` holds streets for, without what is held under a park fence's key: its third number is 2 or 3, which is
## no street's, so nothing it is held for is ever found.
func _held_streets(map: CityMap) -> Dictionary:
	var found := {}
	for key: Vector3i in map.held_streets()._reasons:
		if key.z <= 1:
			found[key] = map.held_streets()._reasons[key]
	return found

func _segment(segment: StreetNetwork.Segment) -> String:
	return _street(segment.key())


func _lesson(value: int) -> String:
	return _text(str(TutorialLessons.Lesson.find_key(value)))


func _unit(unit: TutorialRoute._Unit) -> String:
	return "{%s}" % ",".join([
		_named("rect", _cells(unit._rect)),
		_named("step", _cell(unit._step)),
		_named("starts_after", _whole(unit._start)),
		_named("is_street", _yes(unit._is_street)),
	])


func _slot(slot: TutorialLessons.Slot) -> String:
	return "{%s}" % ",".join([
		_named("row_id", _text(slot.row_id())),
		_named("street", _whole(slot.street())),
		_named("sidewalk", _text(str(TutorialLessons.Sidewalk.find_key(slot.sidewalk())))),
		_named("from", _text(str(TutorialLessons.From.find_key(slot._from)))),
	])


func _bend(bend: TutorialRoute.Bend) -> String:
	return "{%s}" % ",".join([
		_named("came_by", _cell(bend.came_by())),
		_named("way_on", _cell(bend.way_on())),
		_named("corners", _list(bend._corners, _cells)),
		_named("ahead", _list(bend.sidewalks_ahead(), _cells)),
		_named("ground", _list(bend._ground, _cells)),
		_named("beyond", _list(bend._beyond, _cells)),
	])


func _mouth(mouth: Array) -> String:
	var segment: StreetNetwork.Segment = mouth[0]
	var opens_at_a: bool = mouth[1]
	return "{%s,%s}" % [_named("street", _segment(segment)), _named("opens_at_a", _yes(opens_at_a))]


func _alley_mouth(mouth: Array) -> String:
	var alley: Rect2i = mouth[0]
	var at_start: bool = mouth[1]
	return "{%s,%s}" % [_named("alley", _cells(alley)), _named("at_start", _yes(at_start))]


func _named_mouths(mouths: Dictionary) -> String:
	var found: Array[String] = []
	for key: Vector4i in mouths:
		var picture: String = mouths[key]
		found.append("{%s}" % ",".join([
			_named("street", _street(Vector3i(key.x, key.y, key.z))),
			_named("at_a", _yes(key.w != 0)),
			_named("picture", _text(picture)),
		]))
	return "[%s]" % ",".join(found)


func _gate(gate: GateState) -> String:
	return "{%s,%s,%s}" % [
		_named("position", _place(gate.ground_point())),
		_named("raised", _yes(gate.is_boom_up())),
		_named("holds_cars", _yes(gate.holds_cars())),
	]


func _plans(plans: Array[EventPlan], gates: Array[GateState], day: int) -> String:
	var found: Array[String] = []
	for plan in plans:
		found.append(_placement(plan, gates, day))
	return "[%s]" % ",".join(found)


## `PLAN_FORM`: `gates` the list `gate` is a place in.
func _placement(plan: EventPlan, gates: Array[GateState], day: int) -> String:
	var row: Array[String] = _rows.call("written", self, plan, day)
	var gate := "null"
	if plan.gate() != null:
		var at := gates.find(plan.gate())
		if at < 0:
			_rows.call("fail", "a plan's gate is not among the day's gates: %s" % plan.row_id())
		gate = str(at)
	return "{%s}" % ",".join([
		_named("row", "{%s}" % ",".join(row)),
		_named("position", _place(plan.placed_at())),
		_named("body_at", _place(plan.body_at())),
		_named("path", _list(Array(plan.walks()), _place)),
		_named("facing", _place(plan.faces())),
		_named("role", _text(str(GameEnums.BlockerRole.find_key(plan.role())))),
		_named("is_door", _yes(plan.is_door())),
		_named("in_the_wall", _yes(plan.is_in_the_wall())),
		_named("is_a_seal", _yes(plan._is_a_seal)),
		_named("permanent", _yes(plan._permanent)),
		_named("gate", gate),
		_named("mast_id", _text(plan.mast_id())),
		_named("silent_from_dawn", _yes(plan.is_silenced())),
		_named("repeat_every", _bits(plan._repeat_every)),
		_named("first_comes_in", _bits(plan.first_comes_in())),
		_named("at_her", _yes(plan.comes_where_she_stands())),
		_named("arrives_aged", _bits(plan.arrives_aged())),
		_named("stepped_on", _area(plan._stepped_on)),
		_named("stays_off", _area(plan._stays_off)),
		_named("comes_after_it", _bits(plan.comes_after_it())),
	])


func _closure(closure: RoadClosure) -> String:
	var park := closure as ParkClosure
	return "{%s}" % ",".join([
		_named("kind", _text(str(RoadClosure.Kind.find_key(closure.kind())))),
		_named("street", _street(closure.street_key()) if park == null else "null"),
		_named("fence", _fence(park) if park != null else "null"),
	])


func _fence(park: ParkClosure) -> String:
	var edge := park._segment as ParkClosure.Edge
	return "{%s}" % ",".join([
		_named("anchor", _cell(edge.a)),
		_named("area", _cells(park._area)),
		_named("strip", _cells(edge.run)),
		_named("outward", _cell(park.outward())),
		_named("from_along", _bits(park._from_along)),
		_named("to_along", _bits(park._to_along)),
		_named("joined_start", _yes(park.start_turns_a_corner())),
		_named("joined_end", _yes(park.end_turns_a_corner())),
	])
