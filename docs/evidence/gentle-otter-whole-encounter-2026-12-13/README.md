# gentle-otter: the whole encounter, read over generated cities, and the mutations the drawn-lane case catches

**What this is.** The figures of the measurement that `tests/test_pursuer_on_foot.gd` once held as a worst
under the whole meter by a margin and a least over the officer's stop alone, now read by
`tests/probes/gentle_otter_whole_encounter.gd`, which no suite runs; and the mutation run that shows the suite's
new case, `_test_the_whole_encounter_from_calm_costs_what_its_lane_gives`, fails when the officer's stop cost, the chase or the stop's trigger distance is broken. The figures are one reading of one build, a measurement and not a guarantee: they say
what a heated patrol's whole encounter landed on her over the routes of the cities named, and nothing about a
city or a route it did not read.

**Where.** Source revision `9cb5cc05d08616f191d184856f4cb02621a07927`, the commit that holds the probe and the
suite's case (the pull request that carries it keeps it reachable under `refs/pull/2172/head`,
whose head also holds these files).

**How.** Headless through `tools/test.sh` in an agent worktree, one run at a time:

| What | Command | File here |
|---|---|---|
| The probe | `tools/test.sh probes/gentle_otter_whole_encounter.gd` | `encounters.txt`: the `GENTLE_OTTER_ENCOUNTER` lines, cities 4242, 90210, 314159, 7, 31337, 555, 77 and 1301 (the first six real patrol routes of each day-8 map, her at three places beside each), then pooled |
| The mutations | `uv run python tools/mutation-run.py --worktree <a detached worktree at the source revision> --jobs <jobs> --results <results>` | `mutations.json`: the four jobs (a file, the text, its replacement), the suite named, the failing cases and checks, and the suite's clean baseline |

**What the figures say.** 80 encounters finished, the least 56.1 and the worst 77.5 against a meter of
`Tuning.METER_MAX`. 38 did not finish, which is an encounter that ended its forty seconds of play with no man out and
done, counted by kind (the probe's header says what each is): 29 had the car created already inside its notice
distance of her, which then drove on without stopping (the probe's places, a fraction of a 426px route, not play's);
1 drove on from further off (a route created inside a junction box); 8 stood where they were, 191 to 227px away and
34 to 35px short of a box's entry line, because she stood within 56px of the zebra on the box's far side and the car
holds there as at a red light, outside its notice distance; none had a man out and not done. Three groups of cities
land the same least and worst, since the street lattice is the same in every city. The drawn lane of the suite's
case lands the geometry's cost, which the case holds to the rounding of floats.

**What was kept and why.** The lines the probe prints and nothing else of the run (the runner's own output is left
out); the mutation jobs and verdicts, which are small and say how each was read.

**Limits.** The figures move with the patrol row and its heat, the man's row, his stop and his notice, the car's
driving, `Tuning.METER_MAX`, the street layout and the generator (the probe's header lists them). The mutations
are the four the record names, each broken in `src/` in a detached worktree and reverted; they say the case fails
on these four and nothing about another.

**Footprint.** 3 files (this README, `encounters.txt`, `mutations.json`), each far under 1 MB.
