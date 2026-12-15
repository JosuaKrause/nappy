extends RefCounted
## Probe for the review fix of the golden-pelican plan (not a suite, prints only): **how often a
## parked vehicle stands within its real-size half-length of a junction box, how far the corner
## shift would move it along its sidewalk, and whether that move would cross any spacing line a
## day's placement reads.** The corner shift (plan 4.2) moves a parked vehicle's body along its
## sidewalk, away from the box, by what its footprint would reach into the box: shift = half-length
## - distance from its middle to the box's edge. Lengths as seen at 1.9 are the plan's table 4.1
## (across / up); the riot van and the moving van, measured only at their installs, take the
## longest van measured (the repair van's 89.3 / 57.4).
##
## For every other placed plan it compares the gap the scheduler reads (`EventPlan.gap_to()`, from
## where each body stands by the lattice, `body_at()`) with the vehicle's body point where it is
## and moved by its shift, against the lines `StreetInvalidation.room_around()` reads: nothing
## inside `EventScheduler.EVENT_SPACING_ANY`; nothing inside a field kept clear; and the same row
## inside `EVENT_SPACING_SAME`, where the scheduler prefers the roomiest spot, so any change of that
## gap may change a choice. A line crossed, or a same-row gap under it that moves, is printed as
## `CROSS`; otherwise the vehicle prints `none`.
##
## **And where the shifted body and its field stand** (`OVER`): whether the vehicle's real-size
## footprint, moved by its shift, overlaps another placed body (today's solid disc,
## `EventPlan.obstructs_within()`, round its `body_at()`) that the unshifted footprint did not, and
## whether its field (`EventPlan.field_reach()`), moved with it, comes within
## `Tuning.CHECKPOINT_EVENT_GAP` of a region door's body (a plan `is_door()`) where it did not.
##
## Days planned as `tests/probes/placement_fingerprint.gd` plans them (`DayDirector.start()`'s
## city and events half), on today's main: the tiles are today's choices, the lengths real size.
## Run from a scratch export of main:
##     mkdir -p DIR/tests/probes_fix && cp corner_shift.gd DIR/tests/probes_fix/
##     (cd DIR && tools/test.sh probes_fix/corner_shift.gd | grep '^CS')

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const SEEDS: Array[int] = [4242, 77, 1, 23, 9001, 31337]
const DAYS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14]
## Width as seen at 1.9 (how deep it stands across its sidewalk): [across, up]; the riot van and
## the moving van take the widest van measured.
const WIDTHS := {
	"delivery_van": [32.3, 50.2],
	"ice_cream_van": [31.8, 49.4],
	"repair_van": [32.3, 50.2],
	"night_raid": [32.3, 50.2],
	"moving_van": [32.3, 50.2],
}
## Length as seen at 1.9: [on a street running across, on a street running up].
const LENGTHS := {
	"delivery_van": [85.9, 55.2],
	"ice_cream_van": [85.1, 54.7],
	"repair_van": [89.3, 57.4],
	"night_raid": [89.3, 57.4],
	"moving_van": [89.3, 57.4],
}

var _vans := 0
var _shifted := 0
var _crossed := 0
var _over := 0

func run(t: TestRunner) -> void:
	for seed_value in SEEDS:
		for day in DAYS:
			_a_day(t, seed_value, day)
	print("CS_TOTAL parked vehicles %d | shifted %d | spacing lines crossed %d | new overlaps or door gaps entered %d"
			% [_vans, _shifted, _crossed, _over])
	t.check(_vans > 0, "there were parked vehicles (%d)" % _vans)

func _a_day(t: TestRunner, seed_value: int, day: int) -> void:
	var spec := DaySpec.for_day(day)
	var run := RunCity.started_run(seed_value)
	var city: City = RunCity.new_city(CITY_SCENE)
	run.header().set_day(day)
	t.add_child(city)
	RunCity.build(city, run, CityGenerator.generate(seed_value))
	run.attempt_spend().block_arcs().begin_day(city.map().plans_by_block(), day)
	city.start_day(run.attempt_spend().block_arcs(), day, run.calendar().day_rng(day,
			"closures"), spec)
	var consumed: Array[String] = []
	RunCity.events(city).start_day(spec, run.calendar().day_rng(day), consumed,
			city.map().doorstep_world_position())
	_measure("seed %d day %d" % [seed_value, day], city.map(), RunCity.events(city).plans())
	city.free()

## The row a plan is of, by its id, or "" for a row that is not a parked vehicle.
static func _vehicle(plan: EventPlan) -> String:
	for id: String in LENGTHS:
		if plan.row_id().begins_with(id):
			return id
	return ""

func _measure(walk: String, map: CityMap, plans: Array[EventPlan]) -> void:
	for plan in plans:
		if not plan.is_placed():
			continue
		var id := _vehicle(plan)
		if id.is_empty():
			continue
		var center := BodyStance.of_plan(map, plan).center()
		var tile := map.world_to_tile(center)
		var along := map.street_runs_along(tile)
		if along == Vector2i.ZERO:
			print("CS %s | %s | tile %s | not on one street" % [walk, plan.row_id(), tile])
			continue
		_vans += 1
		var vertical := along == Vector2i.DOWN
		var half: float = (LENGTHS[id][1] if vertical else LENGTHS[id][0]) * 0.5
		# The nearer box edge along the street, in px from the middle, and the way away from it.
		var best := INF
		var away := 0
		for step: int in [-1, 1]:
			for n in range(0, 12):
				var probe := tile + along * step * n
				if map.junction_box_at(probe).x >= 0:
					var size := float(Tuning.TILE_SIZE)
					var c := center.y if vertical else center.x
					var edge := float((probe.y if vertical else probe.x)) * size \
							+ (size if step < 0 else 0.0)
					var distance := absf(c - edge)
					if distance < best:
						best = distance
						away = -step
					break
		if best == INF or best >= half:
			continue
		_shifted += 1
		var shift := half - best
		var move := (Vector2(0.0, away) if vertical else Vector2(away, 0.0)) * shift
		var from := plan.body_at()
		var to := from + move
		var crossed: Array[String] = []
		for other in plans:
			if other == plan or not other.is_placed():
				continue
			var before := other.distance_from(from)
			var after := other.distance_from(to)
			var lines: Array[float] = [EventScheduler.EVENT_SPACING_ANY]
			if other.keeps_its_field_clear():
				lines.append(other.field_reach())
			if plan.keeps_its_field_clear():
				lines.append(plan.field_reach())
			var why := ""
			for line in lines:
				if (before < line) != (after < line):
					why = "crosses %.0f" % line
			if why.is_empty() and other.is_the_same_row_as(plan) \
					and minf(before, after) < EventScheduler.EVENT_SPACING_SAME \
					and absf(after - before) > 0.01:
				why = "same row under %.0f" % EventScheduler.EVENT_SPACING_SAME
			if not why.is_empty():
				crossed.append("CROSS %s: %s, gap %.1f -> %.1f" % [other.row_id(), why, before,
						after])
		_crossed += crossed.size()
		var depth: float = (WIDTHS[id][1] if vertical else WIDTHS[id][0]) * 0.5
		var half_extent := Vector2(depth, half) if vertical else Vector2(half, depth)
		var before_box := Rect2(from - half_extent, half_extent * 2.0)
		var after_box := Rect2(to - half_extent, half_extent * 2.0)
		for other in plans:
			if other == plan or not other.is_placed():
				continue
			var at := other.body_at()
			if other.is_door():
				var limit := Tuning.CHECKPOINT_EVENT_GAP + plan.field_reach()
				if at.distance_to(to) < limit and at.distance_to(from) >= limit:
					crossed.append("OVER door %s: field enters its gap, %.1f -> %.1f against %.0f"
							% [other.row_id(), at.distance_to(from), at.distance_to(to), limit])
					_over += 1
			var radius := other.obstructs_within()
			if radius <= 0.0:
				continue
			if _box_meets_disc(after_box, at, radius) and not _box_meets_disc(before_box, at, radius):
				crossed.append("OVER %s: the moved footprint meets its body" % other.row_id())
				_over += 1
		print("CS %s | %s | tile %s | %s | half %.1f | to box %.1f | shift %.1f | %s"
				% [walk, plan.row_id(), tile, "up" if vertical else "across", half, best, shift,
				"none" if crossed.is_empty() else "; ".join(crossed)])

## Whether `box` and the disc of `radius` round `centre` overlap.
static func _box_meets_disc(box: Rect2, centre: Vector2, radius: float) -> bool:
	var nearest := Vector2(clampf(centre.x, box.position.x, box.end.x),
			clampf(centre.y, box.position.y, box.end.y))
	return nearest.distance_to(centre) < radius
