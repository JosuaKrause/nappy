# rosy-swan: how many planned routes go through a park, before and after

**Why it is here.** The entry rosy-swan (no route the game plans goes through a park, inbox #2390 in jolly-otter) asked for a count
first: how many routes the day's tree and the escape plan hold a cell of a park they are not going to, with a used
park that could not be taken off the routes told apart from a park she has not used, beside the tutorial's walks and the
escape's two chains. Then the rule, and what the days keep. These files are what the probe printed on `main`
and on the branch; the decision record is `docs/decisions/2026-12-19-rosy-swan.md`.

**What it proves, and its limits.** Every figure is from a headless probe over generated cities, no played day and no picture. The
used parks are those an act would have used by the day, one a day since the act began, as `tests/test_spent_park.gd`
plays them, not the parks a player chose; a used park `ClosurePlanner.calm_to_shut()` refused (so one that stays open)
stood on 24 of the 338 city-days. The escape is asked on the map as the generator lays it, with no day painted. "Equal"
between main and the branch means the same fingerprint of the tree's routes cell by cell, its cells and the parks off it,
which says nothing of a placement the tree does not decide.

**Where.** `main` before: `cbd303d60e88338c9255c8af4d1f070d379f11bf`. The branch after: `203c4c20468d4c8c9e5eb07e4ef6c7caf5dcfe0a`
(`refs/pull/2467/head` holds the pull request's head, which merges main's newer commits; the figures of the probe on that merge
are the same as these). The probe is `tests/probes/rosy_swan_park_routes.gd`; the other three are the checked-in
`route_fingerprint.gd`, `placement_fingerprint.gd` and `cordon_placement_fingerprint.gd`.

**How.** One Godot run at a time, headless, from the branch with the three source files
(`src/routes/route_tree.gd`, `src/routes/closure_planner.gd`, `src/finale/finale_planner.gd`) taken from `main` for
the "main" files:

    tools/test.sh probes/rosy_swan_park_routes.gd                              # 26 cities, days 2 to 14, the game's streets
    ROSY_LATTICE=seven_six_10 tools/test.sh probes/rosy_swan_park_routes.gd    # blocks of 10, streets of 7 up and 6 across
    ROSY_ESCAPE_ONLY=1 ROSY_SEEDS=<82 seeds> tools/test.sh probes/rosy_swan_park_routes.gd

The 82 seeds of the escape are the 26 cities, the 48 of `route_fingerprint.gd` (31013 in steps of 7907) and the
eight of `placement_fingerprint.gd`'s escape. The files keep the probe's summary lines and its lines for a route, a cell or a
chain that holds a park; the per-day fingerprint lines it printed are kept as the differences between the two runs.

| File | What it is |
|---|---|
| `main-game-streets.txt`, `branch-game-streets.txt` | 26 cities, days 2 to 14 (338 city-days), the game's streets |
| `main-blocks-of-10.txt`, `branch-blocks-of-10.txt` | the same on blocks of 10 with streets of 7 and 6 |
| `main-escape-82-cities.txt`, `branch-escape-82-cities.txt` | the escape's 164 chains: parks crossed that are none of their stops, stops met out of order, the other chain's parks |
| `fingerprints-main-vs-branch.txt` | every line of the three fingerprint probes and of this one that differs between main and the branch |

**Footprint:** 8 files, under 10 KB.
