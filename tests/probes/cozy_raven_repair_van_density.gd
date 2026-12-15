extends RefCounted
## Measurement probe for cozy-raven's repair van (the record's evidence folder,
## docs/evidence/cozy-raven-repair-van-2026-12-02/): **the four density measurements** the balance
## skill asks of a row that enters a bag, and **how often each crew is drawn**. Not a suite: it
## prints rather than asserting, so it lives under `tests/probes/`, where the runner never discovers
## it, and runs only by name:
##
##     tools/test.sh probes/cozy_raven_repair_van_density.gd
##
## Each day is planned and walked as `cozy_raven_food_cart_density.gd` plans and walks it (`GameDawn`
## on the day's route tree, the city open, every route of every branch walked cell by cell, her
## place at a cell its middle). Per day, summed over the seeds,
## `VAN day placed per-city live-max screen-max screen-mean routes met-per-route met-share
## on-route sewer cable power`: the vans the day places in the whole city (placed per day), the most
## inside `Tuning.EVENT_STREAM_RADIUS` of her at any cell, the most with their picture's box in her
## view (`Tuning.VIEW_HALF_EXTENT` about her) at any cell and the mean over every cell walked, the
## routes walked, the distinct vans a route meets (a van whose tile lies in one of the route's own
## cells, `ReachabilityGrid.CELL` tiles square, so one sidewalk: the sidewalk she walks) and the share
## of routes that meet one, the vans standing on a tile a route runs along (`Corridor.carries_a_route()`),
## and each crew's count: the picture a live van is drawn in, read off the tile its body stands on by
## the look itself (`LookSpec.variant_at()`, which `EventInstance` holds the answer of).
##
## **For a wall, "met" and "on-route" are zero by construction**: `RowGround` offers a wall no
## ground on a cell a route runs along, so the two columns check that guarantee rather than measure
## anything. Where the vans do stand is the placement rows' to say (`placement_rows.gd`, by the view
## of the street a van stands on): a street her routes use counts there whichever sidewalk it is on,
## so its count of vans "on her route" is the vans on the far sidewalk of her routes' streets.

const ROW := "repair_van"
const SEEDS := 18
const DAYS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14]
const BASE_SEED := 772041
## Every picture's canvas, anchored at its bottom middle: the side pictures 48x40 and the end ones
## 34x50 (`art/events/repair_van_*.svg`), together.
const PICTURE := Rect2(-24.0, -50.0, 48.0, 50.0)

func run(t: TestRunner) -> void:
	print("\n== cozy-raven repair van: %d seeds x days %s, every route of the day walked ==" % [SEEDS, DAYS])
	var row := Shipped.rows().by_id(ROW)
	for day in DAYS:
		var c := {"placed": 0, "live_max": 0, "screen_max": 0, "screen_sum": 0, "cells": 0,
				"routes": 0, "met": 0, "meeting": 0, "on_route": 0, "crews": [0, 0, 0]}
		for i in SEEDS:
			_measure(CityGenerator.generate(BASE_SEED + i * 31, Lattices.game()), day, row, c)
		var crews: Array = c["crews"]
		print("VAN %d %d %.2f %d %d %.3f %d %.3f %.3f %d %d %d %d" % [day, int(c["placed"]),
				float(c["placed"]) / SEEDS, int(c["live_max"]), int(c["screen_max"]),
				float(c["screen_sum"]) / maxf(float(c["cells"]), 1.0), int(c["routes"]),
				float(c["met"]) / maxf(float(c["routes"]), 1.0),
				float(c["meeting"]) / maxf(float(c["routes"]), 1.0), int(c["on_route"]),
				int(crews[0]), int(crews[1]), int(crews[2])])
	t.check(true, "zz_cozy_raven_repair_van_density probe ran")

func _measure(map: CityMap, day: int, row: EventDef, c: Dictionary) -> void:
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	map.repaint(state)
	var tree := RouteTree.for_day(map, day, null)
	var corridor := Corridor.of(tree)
	var plan_rng := RandomNumberGenerator.new()
	plan_rng.seed = hash("olive-badger:plan:%d:%d" % [map.city_seed(), day])
	var vans: Array[Vector2] = []
	var tiles: Array[Vector2i] = []
	var crews: Array = c["crews"]
	for plan: EventPlan in GameDawn.of(DaySpec.for_day(day), plan_rng, map).on(tree).plan().placements():
		if plan.row_id() != ROW:
			continue
		var stands := BodyStance.of_plan(map, plan).center()
		vans.append(stands)
		tiles.append(map.world_to_tile(plan.placed_at()))
		if corridor.carries_a_route(map.world_to_tile(plan.placed_at())):
			c["on_route"] = int(c["on_route"]) + 1
		var crew := row.look().variant_at(WorldMap.tile_of(stands))
		crews[crew] = int(crews[crew]) + 1
	c["placed"] = int(c["placed"]) + vans.size()
	for branch in tree.branches():
		for route in branch.routes:
			var met := {}
			for cell: Vector2i in route:
				var origin: Vector2i = cell * ReachabilityGrid.CELL
				var at := map.tile_to_world(origin + Vector2i.ONE)
				var view := Rect2(at - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
				var live := 0
				var shown := 0
				for i in vans.size():
					if vans[i].distance_to(at) <= Tuning.EVENT_STREAM_RADIUS:
						live += 1
					if view.intersects(Rect2(vans[i] + PICTURE.position, PICTURE.size)):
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
