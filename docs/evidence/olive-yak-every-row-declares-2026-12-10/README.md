# Every row declares its thought: the measurement, the crash, the burst, the mutations

**Claim.** Declaring a thought on every row changes day 2's walks only where the declarations say, and day 2's loud crash in the route's mouth keeps its "not that way" thought on exactly the walks it had: 419 of 450, before and after.

## The probe

`tests/probes/dotted_hare_glow_cross.gd` (restored from the commit before the glow line went, with the glow code taken out; its header says what it prints), `GLOW_DAY=2 GLOW_MODES=LINE`, the three seed ranges of the #2076 gates run apart (seeds 1 to 150, 1000 to 1149, 1150 to 1299), one Godot at a time, bare (the probe's crowd off). `gates/before-*` is main at dafb8e629 (the probe's `_Pictures.of` override on its old signature), `gates/after-*` this branch. Counted by `recount.js` of `docs/evidence/olive-yak-not-that-way-open-2026-12-09/`:

    node recount.js 2 LINE gates/after-d2-line-1-150.txt.gz gates/after-d2-line-1000-1149.txt.gz gates/after-d2-line-1150-1299.txt.gz

| | before | after |
|---|---|---|
| walks | 450 | 450 |
| walks with a *not that way* thought (`ntw`) | 419 | 419 |
| day 2's crash (`crashNtw`) | 419 | 419 |
| thoughts pointing back over the street she crossed (`back`) | 0 | 0 |
| frames holding two texts (`twoTexts`) | 0 | 0 |

## The differences

22 of 450 walks' `SHOWS` lines differ, and no other walk's `SHOWS`, `PICTURES`, `NOTTHATWAY`, `TEXT` or `SAID` line differs (compared with the things' instance ids left out). All 22 are what the declarations say:

- 16 walks lose the cafe tables' *fine, with room* and 4 lose the market stall's: both are loud things to avoid, and only a harmless row may be told as fine with room (the food cart still is).
- 2 walks (seed 63 is one) hear the pigeon flock's *keep away* where they heard *cross*: the flock does not declare *crossed for*.

The other planned changes (the loose dog, the schoolchildren and the street chase never *cross*; no *between* for a row that is not timed; the burning building's *fine, quiet* gone) do not occur on day 2's walks of these seeds, so they show only in the tests. Day 1 is not measured (its baseline run was stopped to free the machine): its effects follow the same rules and are tested, not counted.

## The burst

`bursts/after-d2s1/`: day 2 seed 1 as the game plays it, windowed, `--player-view --no-save`, with the replayed walk of the #2076 burst (`command.txt`), burst at 6.8 s: `sheet-every-third-frame.jpg` (12 of the burst's 36 frames), `burst.json`, `cues.txt` (the run log's thought and crossing lines). The food cart's *fine, with room* thought is up at 5.7 s ("We can squeeze past this one."), and the crash's cloud (the crash's picture beside three sound lines) goes up at 6.9 s with "That's loud. Let's not go that way." as in the #2076 evidence's `after-d2s1`. Source: branch `game-olive-yak-row-thought`, the commit that adds this folder.

## The mutations

Each made, run with `tools/test.sh test_seen_things.gd test_events_catalogue.gd`, and undone:

| Mutation | Result |
|---|---|
| night_raid declares `.timed()` | 1 check fails ("in reach is keep away and never between") |
| pigeon_flock's declaration removed | 7 fail (every row declares its thought, row fairness, the fixture) |
| the neighbor declared harmless and quiet | 4 fail |
| the charging dog (it pursues) declares a thing to avoid | 7 fail ("has a warning of its own and raises no thought") |
| the crash seal declares none | 2 fail (it is a thing to avoid, and *not that way*) |
| the loose dog gains `.crossed_for()` | 1 fails (keep away, never cross) |
| `may_be_crossed_for()` dropped from the sorting | 3 fail |
| `may_be_timed()` dropped from the sorting | 6 fail |
| `may_be_called_fine_across()` dropped from the sorting | 1 fails |
| `is_to_avoid()` dropped from the loud branch | 1 fails |
