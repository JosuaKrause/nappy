extends RefCounted
## The row of a plan as `ROW_FORM` says it: the catalogue's row of its id, at a heat and with the notice of a day, and
## what was changed in the copy. **The row is made again from that and compared with the plan's own**, both as they
## stand at the plan's place (`EventDef.on_the_street_at()`), field by field; a difference is a fault of the form, and
## `fault()` says where it lies.

## Fields that hold what was worked out on the first ask and nothing of the row: they are left out of the comparison.
const _WORKED_OUT: Array[String] = ["_draft", "_on_streets", "_as_vehicles", "_cost_cache", "_line_to_avoid",
	"_line_reach", "_off_its_tile_by", "_shuts_its_sidewalk"]

var _catalogue: EventCatalogue
var _faults: Array[String] = []


## `catalogue` is the run's own, which the day planned its rows from.
func _init(catalogue: EventCatalogue) -> void:
	_catalogue = catalogue


## Why a row was not made again, one line for each, or empty.
func fault() -> Array[String]:
	return _faults


## Records `why` as a fault.
func fail(why: String) -> void:
	_faults.append(why)


## The fields of `ROW_FORM` for `plan`'s row on `day`, written by `file` (`city_file.gd`'s writers).
func written(file: RefCounted, plan: EventPlan, day: int) -> Array[String]:
	var declared: EventDef = plan._declared
	var at := plan.placed_at()
	var base := _catalogue.by_id(declared.id())
	if base == null:
		fail("day %d: no row '%s' in the catalogue" % [day, declared.id()])
		return []
	var levels: Array[int] = [0]
	if base.answers_to_heat():
		for level in range(1, Tuning.RESISTANCE_GOAL + 1):
			levels.append(level)
	var first_difference := ""
	for level in levels:
		var hot := _catalogue.heated(base, level) if level > 0 else base
		for of_the_day: bool in [false, true]:
			var start := hot.for_day(day) if of_the_day else hot
			if of_the_day and start == hot:
				continue
			var change := _change(start, declared)
			var made := _remade(start, change)
			var difference := _difference(made.on_the_street_at(at), declared.on_the_street_at(at), declared.id())
			if difference == "":
				return _fields(file, declared.id(), level, of_the_day, change)
			if first_difference == "":
				first_difference = difference
	fail("day %d: the row '%s' at %s is not made again by the form, first at %s" % [day, declared.id(), at,
			first_difference])
	return []


## What differs between the row `start` and the plan's `declared`, as far as the form names it.
func _change(start: EventDef, declared: EventDef) -> Dictionary:
	var from := start.body()
	var to := declared.body()
	var change := {
		"lane": declared.sidewalk_lane(),
		"leaves_nothing": _difference(declared._aftermath, Aftermath.none(), "") == ""
				and _difference(start._aftermath, Aftermath.none(), "") != "",
		"guard_sides": declared.look().guard_sides(),
		"point": null,
		"as_wide_as": null,
		"spans_the_road": false,
		"vehicle": null,
		"heap": null,
	}
	# A fallen front's heap is the only body named after the wall that fell, which the seals choose.
	if to._loops_as != from._loops_as and to._loops_as != &"":
		change["heap"] = to._loops_as
	var shape := to.ground_shape()
	var reshaped := shape != null and not shape.is_rect() and not shape.is_segment() \
			and _difference(shape, from.ground_shape(), "") != ""
	if reshaped:
		change["point"] = shape.rounding_radius()
	elif to._fills_as != &"" and to._fills_as == from._fills_as \
			and (_difference(to._shape, from._shape, "") != "" or _difference(to._shape_up, from._shape_up, "") != ""):
		change["as_wide_as"] = to._shape.rect_half_extents().y * 2.0
	change["spans_the_road"] = to.spans() == BodySpec.Span.ROAD and from.spans() != BodySpec.Span.ROAD
	if from.vehicles().size() > 1 and to.vehicles() != from.vehicles() and to.vehicles().size() == 1:
		change["vehicle"] = to.vehicles()[0]
	return change


## `start` with every part of `change` put in, `start` itself where there is none.
func _remade(start: EventDef, change: Dictionary) -> EventDef:
	var lane: int = change["lane"]
	var leaves_nothing: bool = change["leaves_nothing"]
	var sides: Array[int] = change["guard_sides"]
	var body := start.body()
	# Built only where the name differs, so that the catalogue's own row is answered as it is.
	if change["heap"] != null:
		var heap: StringName = change["heap"]
		var lattice := start.lattice()
		body = BodySpec.filling_a_street(heap, lattice.across().width_px(), lattice.up().width_px()).walked_round().parked()
	if change["point"] != null:
		var radius: float = change["point"]
		body = body.reshaped(GroundShape.point(radius))
	if change["as_wide_as"] != null:
		var px: float = change["as_wide_as"]
		body = body.as_wide_as(px)
	if change["spans_the_road"]:
		body = body.spanning(BodySpec.Span.ROAD)
	if change["vehicle"] != null:
		var vehicle: StringName = change["vehicle"]
		body = body.as_the_vehicle(vehicle)
	if lane == start.sidewalk_lane() and not leaves_nothing and sides == start.look().guard_sides() \
			and body == start.body():
		return start
	var draft := start.redraft()
	if lane != start.sidewalk_lane():
		draft.in_the_lane(lane as EventDef.Pavement)
	if leaves_nothing:
		draft.aftermath(Aftermath.none())
	if sides != start.look().guard_sides():
		draft.look(start.look().guarded_on(sides))
	if body != start.body():
		draft.body(body)
	return draft.build()


func _fields(file: RefCounted, id: String, level: int, of_the_day: bool, change: Dictionary) -> Array[String]:
	var lane: int = change["lane"]
	var leaves_nothing: bool = change["leaves_nothing"]
	var sides: Array[int] = change["guard_sides"]
	var spans: bool = change["spans_the_road"]
	var body: Array[String] = [
		file.call("_named", "point", file.call("_bits", change["point"]) if change["point"] != null else "null"),
		file.call("_named", "as_wide_as",
				file.call("_bits", change["as_wide_as"]) if change["as_wide_as"] != null else "null"),
		file.call("_named", "spans_the_road", file.call("_yes", spans)),
		file.call("_named", "vehicle",
				file.call("_text", str(change["vehicle"])) if change["vehicle"] != null else "null"),
		file.call("_named", "heap",
				file.call("_text", str(change["heap"])) if change["heap"] != null else "null"),
	]
	return [
		file.call("_named", "id", file.call("_text", id)),
		file.call("_named", "level", file.call("_whole", level)),
		file.call("_named", "notice_of_the_day", file.call("_yes", of_the_day)),
		file.call("_named", "lane", file.call("_text", str(EventDef.Pavement.find_key(lane)))),
		file.call("_named", "leaves_nothing", file.call("_yes", leaves_nothing)),
		file.call("_named", "guard_sides", file.call("_list", sides, Callable(file, "_whole"))),
		file.call("_named", "body", "{%s}" % ",".join(body)),
	]


## The first way `one` differs from `other`, as the path to it from `at`, or `""`.
func _difference(one: Variant, other: Variant, at: String) -> String:
	if typeof(one) != typeof(other):
		return "%s: %s against %s" % [at, one, other]
	match typeof(one):
		TYPE_OBJECT:
			if one == other:
				return ""
			if one == null or other == null:
				return "%s: %s against %s" % [at, one, other]
			var first: Object = one
			var second: Object = other
			for property: Dictionary in first.get_property_list():
				var usage: int = property["usage"]
				var name: String = property["name"]
				if usage & PROPERTY_USAGE_SCRIPT_VARIABLE == 0 or _WORKED_OUT.has(name):
					continue
				var found := _difference(first.get(name), second.get(name), "%s.%s" % [at, name])
				if found != "":
					return found
		TYPE_ARRAY:
			var first_list: Array = one
			var second_list: Array = other
			if first_list.size() != second_list.size():
				return "%s: %d entries against %d" % [at, first_list.size(), second_list.size()]
			for index in first_list.size():
				var found := _difference(first_list[index], second_list[index], "%s[%d]" % [at, index])
				if found != "":
					return found
		TYPE_DICTIONARY:
			var first_record: Dictionary = one
			var second_record: Dictionary = other
			if first_record.keys() != second_record.keys():
				return "%s: the keys %s against %s" % [at, first_record.keys(), second_record.keys()]
			for key: Variant in first_record:
				var found := _difference(first_record[key], second_record[key], "%s[%s]" % [at, key])
				if found != "":
					return found
		_:
			if one != other:
				return "%s: %s against %s" % [at, one, other]
	return ""
