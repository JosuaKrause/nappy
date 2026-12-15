extends RefCounted
## Measurement probe for cozy-raven's food cart (the record's evidence folder,
## docs/evidence/cozy-raven-food-cart-2026-12-02/): **the four density measurements** the balance
## skill asks of a row that enters a bag, for a row the day places on the map. Not a suite: it prints
## rather than asserting, so it lives under `tests/probes/`, where the runner never discovers it, and
## runs only by name:
##
##     tools/test.sh probes/cozy_raven_food_cart_density.gd
##
## Each day is planned as `cozy_raven_schoolchildren_density.gd` plans it (`GameDawn` on the day's
## route tree, the city open), and every route of every branch of the tree is walked cell by cell as
## `tests/fixtures/poster_view.gd` walks it, her place at a cell its middle. Per day, summed over the
## seeds, `CART day placed per-city live-max screen-max screen-mean routes met-per-route met-share`:
## the carts the day places in the whole city (placed per day), the most carts inside
## `Tuning.EVENT_STREAM_RADIUS` of her at any cell, the most with their picture's box in her view
## (`Tuning.VIEW_HALF_EXTENT` about her, the camera's look-ahead left out) at any cell and the mean
## over every cell walked, then the routes walked, the distinct carts a route meets (a cart whose
## tile lies in one of the route's own cells: she walks the sidewalk it stands on) and the share of
## routes that meet at least one.

const SEEDS := 8
const DAYS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]
const BASE_SEED := 772041
## The pictures' canvas, 36x44, anchored at its bottom middle (`art/events/food_cart.svg`).
const PICTURE := Rect2(-18.0, -44.0, 36.0, 44.0)

func run(t: TestRunner) -> void:
	print("\n== cozy-raven food cart: %d seeds x days %s, every route of the day walked ==" % [SEEDS, DAYS])
	for day in DAYS:
		var c := {"placed": 0, "live_max": 0, "screen_max": 0, "screen_sum": 0, "cells": 0,
				"routes": 0, "met": 0, "meeting": 0}
		for i in SEEDS:
			_measure(CityGenerator.generate(BASE_SEED + i * 31, Lattices.game()), day, c)
		print("CART %d %d %.2f %d %d %.3f %d %.3f %.3f" % [day, int(c["placed"]),
				float(c["placed"]) / SEEDS, int(c["live_max"]), int(c["screen_max"]),
				float(c["screen_sum"]) / maxf(float(c["cells"]), 1.0), int(c["routes"]),
				float(c["met"]) / maxf(float(c["routes"]), 1.0),
				float(c["meeting"]) / maxf(float(c["routes"]), 1.0)])
	t.check(true, "zz_cozy_raven_food_cart_density probe ran")

func _measure(map: CityMap, day: int, c: Dictionary) -> void:
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	map.repaint(state)
	var tree := RouteTree.for_day(map, day, null)
	var plan_rng := RandomNumberGenerator.new()
	plan_rng.seed = hash("olive-badger:plan:%d:%d" % [map.city_seed(), day])
	var carts: Array[Vector2] = []
	var tiles: Array[Vector2i] = []
	for plan: EventPlan in GameDawn.of(DaySpec.for_day(day), plan_rng, map).on(tree).plan().placements():
		if plan.row_id() == "food_cart":
			carts.append(plan.placed_at())
			tiles.append(map.world_to_tile(plan.placed_at()))
	c["placed"] = int(c["placed"]) + carts.size()
	for branch in tree.branches():
		for route in branch.routes:
			var met := {}
			for cell: Vector2i in route:
				var origin: Vector2i = cell * ReachabilityGrid.CELL
				var at := map.tile_to_world(origin + Vector2i.ONE)
				var view := Rect2(at - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
				var live := 0
				var shown := 0
				for i in carts.size():
					if carts[i].distance_to(at) <= Tuning.EVENT_STREAM_RADIUS:
						live += 1
					if view.intersects(Rect2(carts[i] + PICTURE.position, PICTURE.size)):
						shown += 1
					var f := tiles[i] - origin
					if f.x >= 0 and f.y >= 0 and f.x < ReachabilityGrid.CELL and f.y < ReachabilityGrid.CELL:
						met[i] = true
				c["live_max"] = maxi(int(c["live_max"]), live)
				c["screen_max"] = maxi(int(c["screen_max"]), shown)
				c["screen_sum"] = int(c["screen_sum"]) + shown
				c["cells"] = int(c["cells"]) + 1
			c["routes"] = int(c["routes"]) + 1
			c["met"] = int(c["met"]) + met.size()
			c["meeting"] = int(c["meeting"]) + (1 if met.size() > 0 else 0)
