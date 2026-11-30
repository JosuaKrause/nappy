extends RefCounted
## `NearbyPlans`: the placed plans a route could be within reach of, chosen from the day's plans
## for the stretch of ground the routes asked of it lie in. Checked against asking every plan, over
## plans of every row of the catalogue, stationary and on a route, scattered over one field, and
## routes sent across it: a route's answer holds every plan the whole list gives a reason to refuse
## it for, from the sent row's spacing and from a field a plan keeps clear. The plans are built by
## hand as the day's are (`EventPlan`), data with no city and no day behind them.

const FIELD := 5000.0
const ROUTES := 400

func run(t: TestRunner) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var plans := _scattered(rng)
	var sent := Shipped.rows().by_id("military_convoy").as_sent_ahead()
	var fresh := NearbyPlans.new(plans, EventScheduler.EVENT_SPACING_ANY)
	var kept := 0
	var matched := 0
	var missed := 0
	var fewer := 0
	var routes: Array[PackedVector2Array] = []
	for i in ROUTES:
		routes.append(_route(rng))
	var close := 0
	for plan in plans:
		# A route that starts nearer a plan than the sent row's spacing and farther than the plan's
		# own field reaches: only the spacing makes the plan matter to it.
		if plan.field_reach() >= EventScheduler.EVENT_SPACING_ANY - 2.0:
			continue
		for k in 6:
			var start := plan.body_at() + Vector2.from_angle(rng.randf() * TAU) \
					* rng.randf_range(plan.field_reach() + 1.0, EventScheduler.EVENT_SPACING_ANY - 1.0)
			routes.append(PackedVector2Array([start, start + Vector2(rng.randf_range(-300.0, 300.0), 0.0)]))
			close += 1
	for path in routes:
		# A new one for each route asks it cold; the one that is kept is widened by every route it is
		# asked, the stretch the director's sweep lies in growing leg by leg.
		var alone := NearbyPlans.new(plans, EventScheduler.EVENT_SPACING_ANY)
		for nearby: NearbyPlans in [alone, fresh]:
			var near := nearby.near(path)
			var route := EventPlan.new(sent, path[0], path)
			for plan in plans:
				var matters := plan.distance_from(path[0]) < EventScheduler.EVENT_SPACING_ANY \
						or (plan.keeps_its_field_clear() and route.gap_to(plan) < plan.field_reach())
				if matters:
					matched += 1
					if not near.has(plan):
						missed += 1
			if near.size() < plans.size():
				fewer += 1
			kept += 1
	t.check(missed == 0, "every plan a route is refused for is one of the plans near it (%d missed)" % missed)
	t.check(close > 10, "with routes that start nearer a plan than the spacing and farther than its field (%d)" % close)
	t.check(matched > 20, "and the routes were near plans to be refused for (%d)" % matched)
	t.check(fewer > kept / 2, "while most are asked of fewer plans than the day holds (%d of %d)"
			% [fewer, kept])

## A plan of each row of the catalogue at a place of the field, and a plan on a route of each row
## across it, with the plans of the seed's draw.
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
