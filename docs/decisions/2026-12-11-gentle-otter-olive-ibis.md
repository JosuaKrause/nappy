# gentle-otter — The tree cap and the dead-end and landmark floors become measurements, the tests hold the placements' rules · 2026-12-13

**Asked** (inbox #2130 in calm-magpie): a check that measures across generated cities is not a test but a measurement; the test holds the rule the measurement stood in for, on a mocked city with an exact expectation.

**Built.** Three checks left `tests/test_blocks.gd` and `tests/test_generator.gd`:

- **Tree rarity** (at most a quarter of ordinary streets tree-lined on each of 24 seeds, and "some seed has trees"): now `tests/probes/m115_tree_rarity.gd`, which reads the 30 cities it first read and the 24 the cap stood on. `test_blocks` holds, on a `CityMap.new()` filled in through the generator's own writers (plans, absent streets, main road): a full lattice gets at most `STREET_TREE_RUNS` runs, none sharing a street, every tree on a run; one street line left takes runs only there; two streets in a row are too few for a run (taken whole or not at all); streets with calm on both sides are never lined; the main road is never lined.
- **Dead-end and landmark floors** (a city averages at least `MIN_CUL_DE_SACS` and `MIN_BIG_BUILDINGS`): now the new probe `tests/probes/gentle_otter_city_counts.gd`. `test_generator` runs `_place_dead_ends()` and `_place_big_buildings()` on a drawn lattice over forty rolls, the count equal to the roll (a second rng with the same seed gives its first draw): dead ends from the minimum to `Tuning.MAX_CUL_DE_SACS`, landmarks from `MIN_BIG_BUILDINGS` to `MAX_BIG_BUILDINGS` with the power station one of them, and a lattice with three streets left gets three dead ends. The all-seed guarantees (at least one, at most the maximum) stay.

Figures are in `docs/evidence/gentle-otter-city-measurements-2026-12-13/`: tree-lined share 6.0% (worst 7.2%) and 5.8% (worst 7.0%), 6.08 dead ends a city (4 to 8), 1.50 landmarks (1 to 2).

**Checked to fail, then reverted:** dropping `has_street` in `StreetTrees._run_is_plantable()`, raising the run cap, dropping its ordinary-street check; rolling dead ends from 1; dropping the "- 1" for the power station.

**Rejected.** A `CityMap` subclass faking its answers: `CityMap.new()` is a usable map and the generator's writers fill it. Testing the roll through a new public seam: the placements take their rng, so a private call on a drawn lattice asks them alone (the suite's comment says why).

**Left open.** `MIN_BIG_BUILDINGS` is 1, the power station, so its floor alone is covered by the existing "every city has a landmark" check; the test holds that the count includes the station instead.
