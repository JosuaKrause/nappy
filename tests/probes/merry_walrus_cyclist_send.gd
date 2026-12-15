extends RefCounted
## Measurement probe for merry-walrus, the ask that sends the cyclist: `Navigator.keeps_a_leg()`
## answers what the badge check's old question did, `trim(route).size() >= 2`, over every route the
## ask makes and over random routes. Not a suite: it prints rather than asserting, so it lives
## under `tests/probes/` and runs only by name:
##
##     tools/test.sh probes/merry_walrus_cyclist_send.gd      (prints MW lines)
##
## **What it asks**, on generated cities with a day's closures laid down (`SEEDS` cities, days
## `DAYS`): (1) the route down her line the cyclist is created on, from every second tile she may
## stand on, in each of eight directions (`PendingWarning.down_her_line()` and
## `route_down_her_line()`, the two calls the badge check makes of each spot), and (2) a random
## route of a random length from a random walkable tile in a random direction, which meets solids
## the first kind seldom does. Each is answered by the old question and by `keeps_a_leg()`; any
## difference is a failed check, and the counts say that both answers occur.

const SEEDS := [4242, 67, 1234]
const DAYS := [5, 11]
const RANDOM_ROUTES := 20000

func run(t: TestRunner) -> void:
	var cyclist := Shipped.rows().by_id("cyclist")
	var mover := EventInstance.mover_for(cyclist)
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	var asked := 0
	var kept := 0
	var differing := 0
	for seed_value: int in SEEDS:
		for day: int in DAYS:
			var map := CityGenerator.generate(seed_value, Lattices.game())
			var state := CityState.new()
			state.begin_day(map.plans_by_block(), day)
			map.repaint(state)
			var navigator := Navigator.new(map)
			var she_walks := Mover.on_foot(Tuning.PLAYER_BODY_RADIUS)
			var size := map.size_in_tiles()
			var walkable: Array[Vector2i] = []
			for y in range(0, size.y, 2):
				for x in range(0, size.x, 2):
					if map.passable(Vector2i(x, y), she_walks):
						walkable.append(Vector2i(x, y))
			var routes: Array[PackedVector2Array] = []
			for tile in walkable:
				var her := map.tile_to_world(tile)
				for way in 8:
					var direction := Vector2.from_angle(float(way) * TAU / 8.0)
					var place := PendingWarning.down_her_line(map, cyclist, her, direction)
					if place != Vector2.INF:
						routes.append(PendingWarning.route_down_her_line(map, place, her, direction))
			for i in RANDOM_ROUTES:
				var from := map.tile_to_world(walkable[rng.randi_range(0, walkable.size() - 1)]) \
						+ Vector2(rng.randf_range(-8.0, 8.0), rng.randf_range(-8.0, 8.0))
				var to := from + Vector2.from_angle(rng.randf_range(0.0, TAU)) \
						* rng.randf_range(0.0, 400.0)
				routes.append(PackedVector2Array([from, to]))
			for route in routes:
				var old := navigator.trim(route, mover).size() >= 2
				var now := navigator.keeps_a_leg(route, mover)
				asked += 1
				kept += int(old)
				if old != now:
					differing += 1
					print("MW DIFFERENT seed %d day %d route %s: trim keeps %s, keeps_a_leg %s"
							% [seed_value, day, route, old, now])
	print("MW %d routes asked, %d kept a leg, %d refused, %d answered differently"
			% [asked, kept, asked - kept, differing])
	t.check(kept > 0 and asked - kept > 0, "both answers occur (%d kept of %d)" % [kept, asked])
	t.check(differing == 0, "keeps_a_leg() answers as trim() keeping two points on every route (%d differ)"
			% differing)
