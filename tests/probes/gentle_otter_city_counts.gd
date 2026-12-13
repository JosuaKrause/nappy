extends RefCounted
## How many dead ends and big buildings a generated city gets: the figures the two floors of
## `tests/test_generator.gd` (a city averages at least `CityGenerator.MIN_CUL_DE_SACS` dead ends and
## `MIN_BIG_BUILDINGS` big buildings) stood on. Over `CITIES` cities (the seeds of that suite, 1000 +
## 7919 a city) it prints each city's dead ends and big buildings (the power station counted, as the
## roll counts it), the least and the most, the cities under each minimum, and the means.
##
## **It is a measurement, not a test**: a mean over generated cities has no expected result to fail
## on, and a city may lawfully get fewer than the roll's minimum when the reachability gate refuses a
## candidate. The rule the floors stood in for, that each placement makes as many as it rolled and no
## more or fewer than the lattice has room for, is `tests/test_generator.gd` on a drawn lattice. It
## reads generated cities because a measurement must come from a city the generator can produce.
##
## **Its figures are stale when any of these changes**: the placements (`CityGenerator._place_dead_ends()`,
## `_dead_end_candidates()`, `_place_big_buildings()`, `_big_building_candidates()`,
## `_the_calm_survives()`, the power station's rules), their rolls (`MIN_CUL_DE_SACS`,
## `Tuning.MAX_CUL_DE_SACS`, `MIN_BIG_BUILDINGS`, `MAX_BIG_BUILDINGS`), the ground they ask about (the
## street kinds, the calm zones and where they stand, the tutorial ground, the reference route tree) or
## the seed-to-city path (`CityGenerator.generate()`'s retries). Run it again and put the figures in a
## new folder under `docs/evidence/` (the last one is
## `docs/evidence/gentle-otter-city-measurements-2026-12-13/`).
##
## Run: tools/test.sh probes/gentle_otter_city_counts.gd   (prints OTTER_CITY lines)

const CITIES := 64

func run(t: TestRunner) -> void:
	var dead_total := 0
	var big_total := 0
	var dead_least := 1000
	var dead_most := 0
	var big_least := 1000
	var big_most := 0
	var dead_short := 0
	var big_short := 0
	for i in CITIES:
		var seed_value := 1000 + i * 7919
		var map := CityGenerator.generate(seed_value)
		var dead_ends := 0
		var built_over := map.streets_built_over()
		for key: Vector3i in built_over:
			if built_over[key] != map.street_network().by_key(key).tile_rect():
				dead_ends += 1
		var big := map.big_building_pairs().size()
		dead_total += dead_ends
		big_total += big
		dead_least = mini(dead_least, dead_ends)
		dead_most = maxi(dead_most, dead_ends)
		big_least = mini(big_least, big)
		big_most = maxi(big_most, big)
		if dead_ends < CityGenerator.MIN_CUL_DE_SACS:
			dead_short += 1
		if big < CityGenerator.MIN_BIG_BUILDINGS:
			big_short += 1
		print("OTTER_CITY seed %d: %d dead ends, %d big buildings" % [seed_value, dead_ends, big])
	print("OTTER_CITY SUMMARY over %d cities: dead ends mean %.2f (least %d, most %d, %d cities under %d); big buildings mean %.2f (least %d, most %d, %d cities under %d)"
			% [CITIES, float(dead_total) / CITIES, dead_least, dead_most, dead_short,
			CityGenerator.MIN_CUL_DE_SACS, float(big_total) / CITIES, big_least, big_most,
			big_short, CityGenerator.MIN_BIG_BUILDINGS])
	t.check(true, "measured")
