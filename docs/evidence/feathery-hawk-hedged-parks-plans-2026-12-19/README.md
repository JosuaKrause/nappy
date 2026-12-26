# Parks with hedges and two ways in: the two plans, the critiques and the probes

**Why it is here.** The queue entry feathery-hawk (some parks have hedges and only a few ways in) was planned twice, apart,
by a Fable planner and an Opus planner, who then criticized each other's plan. The Fable planner merged the two into
one plan, and the Opus planner signed it with five changes. The player then answered the plan's question (inbox #2442 in plush-yak): hedges park by park, two ways in or four or none, the side street of a way in on the route, and
whether parks should be larger. The Fable planner wrote the amended plan, `docs/todo/2026-12-19-feathery-hawk/plan.md`,
which the Opus planner has not read; the review of its pull request is its second pair of eyes. This folder is the
evidence behind both: the two first plans, the critiques, the merged plan as it stood before the five changes, the Opus
planner's signature with their text, the probes whose numbers the first plan quotes, and in `amend/` the probes whose
numbers the amended plan quotes.

**What it proves, and its limits.** Every figure is from a headless probe, a script run on a scratch copy of main
outside the repository. None is from a played day, a suite of the repository or a drawn hedge (no hedge exists in the
game), and a probe is a measurement, not a test. The probes lay the hedge by hand on the posts record and grow the
day's route tree again to the gaps by their own code; the plan's section 7 says what that leaves unmeasured. Blocks of
10 are today's generator with its block size raised, on square tiles of 32 px, not the bigger city's lattice. The
probes did not change the repository.

**Where.** Every probe of `fable/`, `opus/` and `merged/` ran on main at `20e8d7ee2a0121db722c3cd2342053ced783cb4e`.
Every probe of `amend/` ran on the head of pull request #2431 (the queue's filing of the first plan),
`efca673f7f17bf6850e316617a08c00597c86041`, `refs/pull/2431/head`, with `amend/scratch.patch` applied, which changes three
files of the game for the probes alone (the city's blocks and the parks' option from the environment). The scripts
depend on the code of those revisions and are not expected to run on a later main.

**How a probe is run.** Copy the script under `tests/probes/` of a checkout of that revision and run it by path with
`tools/test.sh probes/<script>.gd`, one Godot run at a time, headless. The header of each script gives its command and
the environment variables it reads (`H_BLOCK` the block's side, `H_SEEDS` the number of cities; the probes of `amend/` read
`A_SEEDS` the number of cities, `A_CONFIGS` a list of `COLSxROWS:PARKS`, and the patch's `A_COLS`, `A_ROWS` and `A_PARKS`), and the scripts that
build on another name it: `h4_north_south.gd` needs `h1_ways_in.gd` and `h3_the_other_gap.gd` beside it, and
`h5_day_two_line.gd` needs `h1_ways_in.gd`. The `.out.txt` files are what each printed, kept whole.

## The files

| File | What it is |
|---|---|
| `design.md` | The Fable planner's first plan. |
| `plan-opus.md` | The Opus planner's first plan, made apart from the first. |
| `critique-fable.md` | The Fable planner's critique of `plan-opus.md`. |
| `critique-opus.md` | The Opus planner's critique of `design.md`. |
| `merged-plan.md` | The plan as the Fable planner merged it, before the five changes. The queue's plan, `docs/todo/2026-12-19-feathery-hawk/plan.md`, is the amended plan that stands in its place. |
| `sign-opus.md` | The Opus planner's signature: what it signs as written, and the five changes with their text. |
| `fable/` | The Fable planner's probes: `zz_hedged_parks.gd` (the hedge on the parks of 40 cities), `zz_hedged_kinds.gd` (which parks there are, over 200 cities) and `zz_hedged_route.gd` (a route led to the gap), each with its `.out.txt`. |
| `opus/` | The Opus planner's probes: `h1_ways_in.gd` (ways in compared, at blocks of 8 and 10), `h2_two_routes_and_escape.gd` (two routes and the escape's chains) and `h3_the_other_gap.gd` (the walk to the other gap), with the outputs of each run. |
| `merged/` | The two runs made for the merged plan: `h4_north_south.gd` (middle gaps on the north and south sides) and `h5_day_two_line.gd` (day 2's line and its park), with their outputs. |
| `amend/` | The probes of the amended plan, each with what it printed: `a1_city_census.gd` (what a city is made of, by its size and its parks), `a2_days.gd` (a city's days planned), `a3_kinds.gd` (the kinds on a city's days), `a4_built_city.gd` (the city scene built and its dawn placed) and `a5_kinds_census.gd` (which kinds a city has), `more_parks.out.txt` (the options with two and three long parks on top), `scratch.patch` (the three-file patch they run on) and `table.py` (turns an output into one row a measure, one column an option). The earlier probes `h1_ways_in.gd` and `h3_the_other_gap.gd` of `opus/` stand beside them when they run. |

**Left out.** The planners' task text and their progress notes, which name folders of the machine they were written on.
Every file was searched before it was committed, and no path of that machine, user name or session identifier remains in it.

**Footprint.** 39 files.
