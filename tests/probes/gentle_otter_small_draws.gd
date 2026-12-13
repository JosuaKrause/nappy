extends RefCounted
## gentle-otter: two shares of small draws, read over many rolls: the share of rolls a three-to-one weighted
## draw gives the heavy location (`ScriptedPhase.place()`), and the share of routes the few plans
## `NearbyPlans.near()` holds are fewer than the day's plans. `tests/test_scripted_phase.gd` and
## `tests/test_nearby_plans.gd` once held them as a band (between 0.68 and 0.82 over 400 rolls) and as a
## majority (more than half of the routes asked).
## Prints `GENTLE_OTTER_SMALL scripted rolls R heavy H share S` and `GENTLE_OTTER_SMALL nearby routes R
## fewer F share S`.
##
## **It is a measurement, not a test**: a share over rolls lands near its expectation by chance, with no exact
## result to fail on, and a share of routes depends on the field and the plans scattered over it. The rules they
## stood in for are exact in the suites, on one roll with a second stream of the same seed giving the draw
## expected, and on two plans far apart. It reads no city: the plans and locations are made by hand, as the
## suites make them.
##
## **Its figures are stale when any of these changes**: how `ScriptedPhase.place()` draws (its roll and the
## order of the locations), how `NearbyPlans` chooses the few (`ROOM`, `PlanBoxes`, `EventPlan.field_reach()`),
## the catalogue's rows (their fields and routes make the plans' reach), or `EventScheduler.EVENT_SPACING_ANY`.
## Run it again and put the figures in a new folder under `docs/evidence/` (the last one is
## `docs/evidence/gentle-otter-events-measurements-2026-12-13/`).
## Run: tools/test.sh probes/gentle_otter_small_draws.gd   (prints GENTLE_OTTER_SMALL lines)

const ROLLS := 4000
const FIELD := 5000.0
const ROUTES := 400

## The day's locations, the open ones set by hand.
class _Locations extends DayLocations:
	var open: Array[Location] = []

	## Overrides DayLocations.open_locations.
	func open_locations() -> Array[Location]:
		var found: Array[Location] = []
		for location in open:
			if not location.is_taken():
				found.append(location)
		return found

	## Overrides DayLocations.assign_to.
	func assign_to(location: Location, plan: EventPlan) -> void:
		location.take(plan)

## The day's plan, kept as a list.
class _Events extends DayEvents:
	var rows: Array[EventPlan] = []

	## Overrides DayEvents.add.
	func add(row: EventPlan) -> void:
		rows.append(row)

	## Overrides DayEvents.placements.
	func placements() -> Array[EventPlan]:
		return rows.duplicate()

## A ground that takes every location.
class _Ground extends LocationGround:
	## Overrides LocationGround.offer.
	func offer(def: EventDef, location: Location, _among: Array[EventPlan]) -> EventPlan:
		return EventPlan.new(def, location.centre())

func run(t: TestRunner) -> void:
	_scripted()
	_nearby()
	t.check(true, "printed")

func _location(i: int) -> Location:
	var tiles := Rect2i(Vector2i(i * 10, 0), Vector2i(4, 4))
	return Location.new(null, 0, tiles, Vector2(i * 320.0 + 64.0, 64.0),
			PlacementView.View.OFF_THE_ROUTE, true, Location.Kind.OPEN)

func _scripted() -> void:
	var heavy_taken := 0
	for i in ROLLS:
		var locations := _Locations.new()
		var heavy := _location(0)
		var light := _location(1)
		locations.open = [heavy, light]
		var weights := {heavy: 3.0, light: 1.0}
		var phase := ScriptedPhase.new(locations, _Events.new(), _Ground.new(),
				func(_def: EventDef, location: Location) -> float: return weights[location])
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("scripted phase:%d" % i)
		phase.place(Shipped.rows().by_id("night_raid"), rng)
		if heavy.is_taken():
			heavy_taken += 1
	print("GENTLE_OTTER_SMALL scripted rolls %d heavy %d share %.3f" % [ROLLS, heavy_taken,
			float(heavy_taken) / float(ROLLS)])

func _nearby() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var plans := _scattered(rng)
	var fresh := NearbyPlans.new(plans, EventScheduler.EVENT_SPACING_ANY)
	var routes: Array[PackedVector2Array] = []
	for i in ROUTES:
		routes.append(_route(rng))
	var asked := 0
	var fewer := 0
	for path in routes:
		for nearby: NearbyPlans in [NearbyPlans.new(plans, EventScheduler.EVENT_SPACING_ANY), fresh]:
			asked += 1
			if nearby.near(path).size() < plans.size():
				fewer += 1
	print("GENTLE_OTTER_SMALL nearby plans %d routes %d fewer %d share %.3f" % [plans.size(), asked,
			fewer, float(fewer) / float(asked)])

## A plan of each row of the catalogue at a place of the field, and a plan on a route of each row
## across it.
func _scattered(rng: RandomNumberGenerator) -> Array[EventPlan]:
	var plans: Array[EventPlan] = []
	for def in CatalogueRows.every():
		for k in 3:
			var at := Vector2(rng.randf_range(0.0, FIELD), rng.randf_range(0.0, FIELD))
			if k == 2:
				var to := at + Vector2(rng.randf_range(-600.0, 600.0), rng.randf_range(-600.0, 600.0))
				plans.append(EventPlan.new(def, at, PackedVector2Array([at, to])))
			else:
				plans.append(EventPlan.new(def, at))
	return plans

## A route of two to four points, each leg along an axis or not, from a place of the field.
func _route(rng: RandomNumberGenerator) -> PackedVector2Array:
	var path := PackedVector2Array([Vector2(rng.randf_range(0.0, FIELD), rng.randf_range(0.0, FIELD))])
	for leg in rng.randi_range(1, 3):
		var last := path[path.size() - 1]
		if rng.randi() % 2 == 0:
			path.append(last + Vector2(rng.randf_range(-700.0, 700.0), 0.0))
		else:
			path.append(last + Vector2(rng.randf_range(-300.0, 300.0), rng.randf_range(-300.0, 300.0)))
	return path
