# Every row declares its thought: the measurement, the crash, the burst, the mutations

**Claim.** Declaring a thought on every row changes day 1's and day 2's walks only where the declarations say, and day 2's loud crash in the route's mouth keeps its "not that way" thought on exactly the walks it had: 419 of 450, before and after.

## The probe

`tests/probes/walk_thoughts_by_seed.gd` (the per-seed thought walk: `tests/probes/dotted_hare_glow_cross.gd` as it stood before the glow line went, with the glow code taken out and the file and class renamed for what it measures; its header says what it prints; the environment flags are renamed too, `WALK_DAY`, `WALK_SEEDS`, `WALK_MODES`, `WALK_ASIDE`, `WALK_REACT`, `WALK_CROWD`, `WALK_VERBOSE`, `WALK_STAND`, and the earlier evidence folders ran the old file under its old flag names at their own commits). It stays because it is the only instrument that walks the tutorial route per seed with the real watchers and prints each walk's thoughts, so every change to how things are sorted into cases is measured by it, this one and the #2076 gates alike; the glow line it was written for is gone, and a measurement that needs it no longer exists except through these gates, `WALK_DAY=2 WALK_MODES=LINE`, the three seed ranges of the #2076 gates run apart (seeds 1 to 150, 1000 to 1149, 1150 to 1299), one Godot at a time, bare (the probe's crowd off). `gates/before-*` is main at dafb8e629 (the probe's `_Pictures.of` override on its old signature), `gates/after-*` this branch. Counted by `recount.js` of `docs/evidence/olive-yak-not-that-way-open-2026-12-09/`:

    node recount.js 2 LINE gates/after-d2-line-1-150.txt.gz gates/after-d2-line-1000-1149.txt.gz gates/after-d2-line-1150-1299.txt.gz

| | before | after |
|---|---|---|
| walks | 450 | 450 |
| walks with a *not that way* thought (`ntw`) | 419 | 419 |
| day 2's crash (`crashNtw`) | 419 | 419 |
| thoughts pointing back over the street she crossed (`back`) | 0 | 0 |
| frames holding two texts (`twoTexts`) | 0 | 0 |

## The differences

22 of 450 walks' `SHOWS` lines differ, and no other walk's `SHOWS`, `PICTURES`, `NOTTHATWAY`, `TEXT` or `SAID` line differs (compared with the things' instance ids left out). All 22 are what the declarations say, and their knock-on:

- 16 walks lose the cafe tables' *fine, with room* and 4 lose the market stall's: both are loud things to avoid, and only a harmless row may be told as fine with room (the food cart still is).
- 2 walks (seed 63 is one) hear the pigeon flock's *keep away* where they heard *cross*: the flock does not declare *crossed for*.
- 8 walks (seeds 1001, 1051, 1077, 1082, 1163, 1165, 1249, 1292) hear the way to the park up to 4.1 s earlier (28.4 s to 24.3 s on seed 1163; 27.1 to 24.3, 26.6 to 23.5 on the others): the dropped *fine, with room* no longer holds the HUD, the same knock-on as on day 1.

The other planned changes (the loose dog, the schoolchildren and the street chase never *cross*; no *between* for a row that is not timed; the burning building's *fine, quiet* gone) do not occur on day 2's walks of these seeds, so they show only in the tests.

## Day 1

Same probe and seeds (1 to 150, 1000 to 1299, each range apart, one Godot at a time, bare), `WALK_DAY=1`, the mid place (the middle of her sidewalk) and the instant reader, for the three walkers of the #2076 gates: `LINE` (the line all the way), `CROSSING` (crosses when the dog walker's thought goes up) and `HIS` (walks his street's far side). `gates/before-d1-mid-instant-<line|xh>-<range>.txt.gz` is main at dafb8e629, `gates/after-…` this branch (`xh` is CROSSING and HIS together); `gates/day1-tally.txt` holds `tally.js`'s and `recount.js`'s output for every walker. Counted with `recount.js` and `tally.js` of the #2076 folder: **every number is identical before and after, for all three walkers** and equals the #2076 table's mid column (0 *not that way* walks; the stall's "we're fine" 430, standing 3.8 s or more 423; his *cross* 445 and *keep away* on 27, 1129, 1133, 1266, 1279; back over the street she crossed 0; stall first asker 0; two texts 0; a sidewalk-is-blocked thought before his 0).

The walks that change, by walker (450 each): LINE 14, CROSSING 27, HIS 26 (the three share seeds). Every changed walk is a declaration at work, and no other thought, picture, *not that way* or text line of any walk differs (compared with the things' instance ids left out):

- the cafe tables' *fine, with room* is gone (LINE 10 walks, CROSSING 22, HIS 21) and the market stall's (LINE 2, CROSSING 3, HIS 2): loud things to avoid are not harmless;
- the pigeon flock's *cross* is *keep away* (LINE 3, CROSSING 3, HIS 4): it does not declare *crossed for*.

A thought that comes after a lost one comes earlier, which is the only other change and is not a finding: the harmless thought no longer holds the HUD, so on LINE the dog walker's *keep away* goes up at 9.4 s where it went up at 9.9 or 10.0 s (seeds 27, 1266, 1279), and the way to the park goes up at 21.7 s or 22.5 s where it went up at 25 s or 25.7 s (seeds 61, 1180, 1275, 1279); on seed 115 it is said, at 23.1 s, where the cafe tables' thought had stood to the end of the walk. Nothing is gained but that, and the pigeon walks change the case; on seed 1253 the pigeons' thought also comes 0.7 s earlier (LINE 11.3 s to 10.6 s, CROSSING 14.2 s to 13.5 s), the *keep away* watcher asking sooner than the *cross* one.

**Limits.** Only the mid place and the instant reader were run on day 1: the wall and curb places and the 1.0 s reader of the #2076 gates were not (each is another 18 runs of a quarter of an hour on the machine the other builders' gates share). The change is a deletion of thoughts and a case change on rows, none of which depends on where she stands or when she reacts, and a changed case or a lost thought on the other places would be the same declarations; this is a reading, not a count.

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