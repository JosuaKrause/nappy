extends RefCounted
## Planning probe (the Fable planner's, resistance graffiti): how many parked delivery trucks a
## day's dawn places and how many distinct ones a route passes in view, days 7 to 14, and what
## share of routes then passes a sprayed one under a share-of-trucks rule.
##
## A measurement, not a test; the dawn is planned as `cozy_raven_repair_van_density.gd` plans it.
##   cp <this file> tests/probes/ && tools/test.sh probes/graffiti_plan_trucks.gd
## Prints TRUCKS lines.

const ROW := "delivery_van"
const SEEDS := [4242, 90210, 7, 31337, 555, 1234, 98765, 2024, 4248, 90215]
const DAYS: Array[int] = [7, 8, 9, 10, 11, 12, 13, 14]
const PICTURE := Rect2(-24.0, -50.0, 48.0, 50.0)
const SHARES := [0.25, 0.34, 0.5, 0.75, 1.0]

func run(t: TestRunner) -> void:
	for day in DAYS:
		var placed := 0
		var routes := 0
		var seen_sum := 0
		var none := 0
		var sprayed_routes := {}
		for share: float in SHARES:
			sprayed_routes[share] = 0
		for seed_value: int in SEEDS:
			var map := CityGenerator.generate(seed_value)
			var state := CityState.new()
			state.begin_day(map.plans_by_block(), day)
			map.repaint(state)
			var tree := RouteTree.for_day(map, day, null)
			var plan_rng := RandomNumberGenerator.new()
			plan_rng.seed = hash("olive-badger:plan:%d:%d" % [map.city_seed(), day])
			var vans: Array[Vector2] = []
			var rolls: Array[float] = []
			for plan: EventPlan in GameDawn.of(DaySpec.for_day(day), plan_rng, map).on(tree).plan().placements():
				if plan.row_id() != ROW:
					continue
				var stands := BodyStance.of_plan(map, plan).center()
				vans.append(stands)
				var tile := map.world_to_tile(stands)
				rolls.append(float(posmod(hash("%d:truck:%d:%d" % [seed_value, tile.x, tile.y]), 1000003)) / 1000003.0)
			placed += vans.size()
			for branch in tree.branches():
				for route in branch.routes:
					var seen := {}
					for cell: Vector2i in route:
						var origin: Vector2i = cell * ReachabilityGrid.CELL
						var at := map.tile_to_world(origin + Vector2i.ONE)
						var view := Rect2(at - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
						for i in vans.size():
							if view.intersects(Rect2(vans[i] + PICTURE.position, PICTURE.size)):
								seen[i] = true
					routes += 1
					seen_sum += seen.size()
					none += 1 if seen.is_empty() else 0
					for share: float in SHARES:
						for i: int in seen:
							if rolls[i] < share:
								sprayed_routes[share] = int(sprayed_routes[share]) + 1
								break
		var line := "TRUCKS day %2d  placed per city %5.1f  routes %3d  trucks in view per route %4.2f  routes with none %5.1f%%  routes passing a sprayed one at share" % [
				day, float(placed) / SEEDS.size(), routes, float(seen_sum) / maxi(1, routes),
				100.0 * none / maxi(1, routes)]
		for share: float in SHARES:
			line += "  %.2f: %4.1f%%" % [share, 100.0 * int(sprayed_routes[share]) / maxi(1, routes)]
		print(line)
	t.check(true, "graffiti_plan_trucks probe ran")
