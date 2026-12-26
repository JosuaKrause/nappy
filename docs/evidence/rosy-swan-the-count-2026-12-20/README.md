# rosy-swan: how many planned routes go through a park, before and after

**Why it is here.** The entry rosy-swan (no route the game plans goes through a park, inbox #2390 in jolly-otter) asked for a count
first: how many routes the day's tree and the escape plan hold a cell of a park they are not going to, with a used
park that could not be taken off the routes told apart from a park she has not used, beside the tutorial's walks and the
escape's two chains. Then the rule, and what the days keep: how often the last night's way to the power station's door falls
back on a street beside a park or on the main road, and which trees, closures, seals and placements differ from `main`'s. These files
are what the probes printed on `main` and on the branch; the decision record is `docs/decisions/2026-12-19-rosy-swan.md`.

**What it proves, and its limits.** Every figure is from a headless probe over generated cities, no played day and no picture. The
used parks are those an act would have used by the day, one a day since the act began, as `tests/test_spent_park.gd`
plays them, not the parks a player chose. "Equal" between main and the branch means the same fingerprint. That the door is
reached on every last night, and that the main road is never needed, are measurements of these cities and no guarantee.

**Where.** `main`: `40040b72b0e9f4358693f7b3309807704cbad030`. The branch: `766543bad4dd13b228a2a7c6078f7bf5345d309f`
(`refs/pull/2467/head` holds the pull request's head, which merges main's newer commits). The two files of 82 cities are older: `main` at
`cbd303d60e88338c9255c8af4d1f070d379f11bf` and the branch at `203c4c20468d4c8c9e5eb07e4ef6c7caf5dcfe0a`; both
commits of the branch grow the chains alike, and differ in the planner only in which courtyard mouths are kept clear of a seal.

**How.** One Godot run at a time, headless, in a checkout of each commit, with the branch's
`tests/probes/rosy_swan_park_routes.gd` copied into main's:

    P=probes/rosy_swan_park_routes.gd
    tools/test.sh $P                                  # 26 cities, days 2 to 14, the game's streets
    ROSY_LATTICE=seven_six_10 tools/test.sh $P        # the same on blocks of 10, streets of 7 up and 6 across
    ROSY_FROM=810001 ROSY_STEP=37 ROSY_CITIES=600 ROSY_UNUSED=1 ROSY_FIRST_DAY=14 ROSY_NO_ESCAPE=1 tools/test.sh $P
    ROSY_FROM=910003 ROSY_STEP=41 ROSY_CITIES=300 ROSY_FIRST_DAY=14 ROSY_NO_ESCAPE=1 tools/test.sh $P
    ROSY_LATTICE=seven_six_10 ROSY_FROM=810001 ROSY_STEP=37 ROSY_CITIES=300 ROSY_UNUSED=1 ROSY_FIRST_DAY=14 ROSY_NO_ESCAPE=1 tools/test.sh $P
    ROSY_FROM=720007 ROSY_STEP=53 ROSY_CITIES=400 ROSY_ESCAPE_ONLY=1 tools/test.sh $P

The checked-in `route_fingerprint.gd`, `placement_fingerprint.gd` and `cordon_placement_fingerprint.gd` were run from copies with
other constants: `FIRST_SEED` 640007 and `SEED_STEP` 4513; `ESCAPE_SEEDS` 4243, 640007, 644520 and 649033, no
`BUILDING_SEEDS`, `DAY_SEEDS` 640007 to 662572 in steps of 4513 and `DAYS` 1 to 14; `SEEDS_FROM` 301 and `SEEDS_TO` 340.

The files keep the probe's summary lines and its lines for a route, a cell, a chain or a fallback; of the fingerprint lines they keep the
differences between the two runs.

| File (each as `main-` and `branch-`) | What it is |
|---|---|
| `game-streets.txt`, `blocks-of-10.txt` | 26 cities, days 2 to 14 (338 city-days), on the game's streets and on blocks of 10 with streets of 7 and 6 |
| `last-night-600-cities.txt` | the last night with no park used: the steps the trunk and the way to the door take, the doors on a park's street |
| `last-night-used-parks-300-cities.txt` | the same with the parks an act would have used |
| `last-night-blocks-of-10-300-cities.txt` | the same with no park used, on blocks of 10 with streets of 7 and 6 |
| `escape-400-cities.txt` | the escape's chains on the blocks as day 1 and as the last day find them: parks crossed that are none of their stops, stops met out of order, the other chain's parks, chains cut short |
| `escape-82-cities.txt` | the count's 164 chains, on the map as generated |

`fingerprints-main-vs-branch.txt` holds every line that differs between the two in the three fingerprint probes and in the probe's
trees.

**Footprint:** 16 files, under 60 KB.
