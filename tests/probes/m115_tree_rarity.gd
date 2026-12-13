extends RefCounted
## How much of the city carries street trees, over a seed sweep: the measurement
## `StreetTrees.STREET_TREE_RUNS` is set from and the one the quarter-of-ordinary-streets ceiling is
## read off. Prints, per city, the ordinary streets, the tree-lined ones (a street with at least one
## pit on it), the share, whether it is over a quarter, and the runs and pits; then a summary line
## per sweep. The two sweeps are the thirty cities the figure was first read over and the
## twenty-four `tests/test_blocks.gd` once held the ceiling over.
##
## **It is a measurement, not a test**: a share over generated cities has no expected result to fail
## on, only a cap one city's noise can cross, so nothing runs it in a suite (the rule that keeps trees
## rare, runs laid whole on ordinary streets in front of housing or shops and at most
## `STREET_TREE_RUNS` of them, is `tests/test_blocks.gd` on drawn cities). It reads generated cities
## because a measurement must come from a city the generator can produce.
##
## **Its figures are stale when any of these changes**: `StreetTrees` (`STREET_TREE_RUNS`, the run
## length bounds, `STREET_TREE_PLANT_CHANCE`, `STREET_TREE_PIT_SPACING`, what a run may take), the city
## generator (the lattice, the street kinds, the purposes of the blocks and the dead ends and big
## buildings that take streets out) or `Tuning.CITY_BLOCKS`. Run it again and put the figures in a new
## folder under `docs/evidence/` (the last one is `docs/evidence/gentle-otter-city-measurements-2026-12-13/`).
##
## Run: tools/test.sh probes/m115_tree_rarity.gd   (prints M115 lines)

const QUARTER := 0.25
## The seeds the figure was first read over, and the seeds the ceiling was held over.
const SWEEPS: Array[Dictionary] = [
	{"name": "first", "base": 505050, "step": 13, "count": 30},
	{"name": "suite", "base": 90210, "step": 7, "count": 24},
]

func run(t: TestRunner) -> void:
	for sweep in SWEEPS:
		_read(sweep)
	t.check(true, "measured")

func _read(sweep: Dictionary) -> void:
	var count: int = sweep.count
	var total_ordinary := 0
	var total_lined := 0
	var total_runs := 0
	var total_pits := 0
	var worst := 0.0
	var short_runs := 0
	var over := 0
	var bare := 0
	for i in count:
		var map := CityGenerator.generate(int(sweep.base) + i * int(sweep.step))
		var ordinary := 0
		for segment in map.street_network().segments():
			if not map.has_street(segment.key()):
				continue
			if StreetTrees._street_kind_of(map, segment) != GameEnums.StreetKind.ORDINARY:
				continue
			ordinary += 1
		var lined := StreetTrees.segment_keys_with_trees(map).size()
		var runs := StreetTrees.runs(map)
		var pits := StreetTrees.planted(map).size()
		var share := float(lined) / float(maxi(1, ordinary))
		if runs.size() < StreetTrees.STREET_TREE_RUNS:
			short_runs += 1
		if share > QUARTER:
			over += 1
		if lined == 0:
			bare += 1
		total_ordinary += ordinary
		total_lined += lined
		total_runs += runs.size()
		total_pits += pits
		worst = maxf(worst, share)
		print("M115 %s seed %d: %d ordinary streets, %d tree-lined (%.1f%%), %d runs, %d pits"
				% [sweep.name, map.city_seed(), ordinary, lined, 100.0 * share, runs.size(), pits])
	print("M115 %s SUMMARY: mean tree-lined share %.3f (worst city %.3f), %d cities over a quarter, %d with no tree, mean %.1f runs, mean %.1f pits, %d cities short of the run count"
			% [sweep.name, float(total_lined) / float(total_ordinary), worst, over, bare,
			float(total_runs) / count, float(total_pits) / count, short_runs])
