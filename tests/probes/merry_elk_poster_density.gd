extends RefCounted
## merry-elk: how many posters she passes within view along the routes she actually walks, per day.
##
## For each seed and each day from `PosterWalls.FIRST_DAY` on it builds the city, runs the dawns,
## grows the day's route tree and walks every route of every branch cell by cell. At each cell
## the screen is the `Tuning.VIEW_HALF_EXTENT` box around it; the intact sheets inside it are the
## posters in view there. Reported per day, over all seeds:
##   city      sheets on all the walls (not route-based, for scale)
##   view      mean sheets in view over every route cell
##   empty     share of route cells with no sheet in view at all
##   route     mean distinct sheets a whole route passes in view
##   worst     fewest distinct sheets any route passes, over all seeds
##   bare      share of routes passing fewer than 3 sheets
##   underfoot sheets whose sidewalk tile is on the route: the ones a push could tear
##   minute    distinct sheets passed in view in a minute of walking, over all routes: the figure to hold one city
##             against another by, since their routes are not equally long
##   MERRY_ELK_SEED lines give each city's own figures on the first poster day and the last day: the
##   share of route cells with a sheet in view and the fewest sheets any one route passes (the figures
##   the density floors of `tests/test_posters.gd` once held), the sheets on the walls on the first
##   poster day and the last, and the share of sheets showing an older one beneath.
##
## **It is a measurement, not a test**: a density has no expected result to fail on, so nothing runs
## it in a suite (the rule it stood in for, where a sheet may stand and how many a wall takes, is
## `tests/test_posters.gd` on a mocked city). It reads generated cities because a measurement must
## come from a city the generator can produce.
##
## **Its figures are stale when any of these changes**: `PosterWalls`' dawn (`DAWN_SHARE_ON_ROUTES`,
## `DAWN_SHARE_OFF_ROUTES`, `ACT_MORNING_SHARE`, `KIND_WEIGHTS`, `KIND_FIRST_DAY`, `OVERPASTE_SHARE`,
## `_sheets_for()`, the cells the dawn leaves free of a first sheet: `Graffiti.keeps_bare()`, `PosterWalls.leave_bare()`), what counts as a front (`PosterWalls.is_a_front()`, `Building.
## sheet_places()`), the city generator (the lots and streets a wall stands on), the route
## tree a dawn weighs by (`RouteTree`, `Corridor`) or `Tuning.VIEW_HALF_EXTENT`. Run it again and put
## the figures in a new folder under `docs/evidence/` (the last one is
## `docs/evidence/polite-moose-poster-density-2026-12-22/`).
## Run: tools/test.sh probes/merry_elk_poster_density.gd   (prints MERRY_ELK lines)

const CITY_SCENE := preload("res://scenes/world/city.tscn")
## The eight cities the figures were first read over, then the two the density floors of
## `tests/test_posters.gd` stood on.
const SEEDS := [4242, 90210, 7, 31337, 555, 1234, 98765, 2024, 4248, 90215]
const BARE_BELOW := 3
const POSTER_VIEW := preload("res://tests/fixtures/poster_view.gd")
## The chance that one sheet underfoot is torn by accident on a walk. Not measured: an assumed
## figure, so the table reads as pursuits per walk for that guess; the before/after ratio is the
## finding and does not depend on it.
const ACCIDENT_SHARE := 0.10
const PURSUIT_PER_TEAR := 0.1

func run(t: TestRunner) -> void:
	var rows := {}
	for seed_value: int in SEEDS:
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var run := RunCity.started_run(seed_value)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, run, map)
		var state := CityState.new()
		for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
			state.begin_day(map.plans_by_block(), day)
			run.posters().photograph()
			city.start_day(state, day, run.calendar().day_rng(day, "closures"))
			if day < PosterWalls.FIRST_DAY:
				continue
			_measure(city, run, map, day, rows)
			if day == PosterWalls.FIRST_DAY or day == Tuning.RUN_LENGTH_DAYS:
				_print_the_city(city, run, map, seed_value, day)
		city.free()
	for day in range(PosterWalls.FIRST_DAY, Tuning.RUN_LENGTH_DAYS + 1):
		var r: Dictionary = rows[day]
		var routes: Array = r["route_counts"]
		var bare := 0
		var worst := 1 << 30
		var sum := 0.0
		for n: int in routes:
			bare += 1 if n < BARE_BELOW else 0
			worst = mini(worst, n)
			sum += n
		var under := 0.0
		for n: int in r["underfoot"]:
			under += n
		under /= maxi(1, (r["underfoot"] as Array).size())
		print("MERRY_ELK_TEARS day %2d  underfoot per route %5.1f  tears/walk %4.2f  pursuits/walk %5.3f"
				% [day, under, under * ACCIDENT_SHARE, under * ACCIDENT_SHARE * PURSUIT_PER_TEAR])
		print("MERRY_ELK day %2d  city %6.1f  view %5.2f  empty %5.1f%%  route %5.1f  worst %3d  bare %5.1f%%  minute %5.1f"
				% [day, float(r["city"]) / SEEDS.size(), float(r["view_sum"]) / maxi(1, int(r["cells"])),
				100.0 * float(r["empty"]) / maxi(1, int(r["cells"])), sum / maxi(1, routes.size()),
				worst, 100.0 * bare / maxi(1, routes.size()), sum / maxf(0.01, float(r["minutes"]))])
	t.check(rows.size() > 0, "measured")

## One city's own figures on `day`.
func _print_the_city(city: City, run: RunState, map: CityMap, seed_value: int, day: int) -> void:
	var w: Dictionary = POSTER_VIEW.walk(city, run, map)
	var sheets := 0
	var beneath := 0
	for tile: Vector2i in run.posters().cells():
		sheets += 1
		if int(run.posters().sheet_at(tile)["under"]) != PosterState.NONE:
			beneath += 1
	var routes: Array = w["routes"]
	print("MERRY_ELK_SEED seed %6d day %2d  view %5.1f%%  fewest %3d  sheets %4d  with one beneath %5.1f%%"
			% [seed_value, day, 100.0 * float(w["with_sheet"]) / maxi(1, int(w["cells"])),
			routes.min() if not routes.is_empty() else 0, sheets,
			100.0 * beneath / maxi(1, sheets)])

func _measure(city: City, run: RunState, map: CityMap, day: int, rows: Dictionary) -> void:
	if not rows.has(day):
		rows[day] = {"city": 0, "view_sum": 0, "cells": 0, "empty": 0, "route_counts": [],
				"underfoot": [], "minutes": 0.0}
	var r: Dictionary = rows[day]
	for tile: Vector2i in run.posters().cells():
		r["city"] = int(r["city"]) + (1 if run.posters().has_intact_sheet(tile) else 0)
	var w: Dictionary = POSTER_VIEW.walk(city, run, map)
	r["view_sum"] = int(r["view_sum"]) + int(w["view_sum"])
	r["cells"] = int(r["cells"]) + int(w["cells"])
	r["empty"] = int(r["empty"]) + int(w["cells"]) - int(w["with_sheet"])
	(r["route_counts"] as Array).append_array(w["routes"])
	(r["underfoot"] as Array).append_array(w["underfoot"])
	for minutes: float in w["minutes"]:
		r["minutes"] = float(r["minutes"]) + minutes
