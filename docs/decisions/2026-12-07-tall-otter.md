# tall-otter — The caret's projection stays a straight line · 2026-12-07

## The player's words

- The caret is the net gain she very likely gets if she keeps doing what she is doing, and the halo, once she does, roughly matches it (PLAYTEST-115 7). Nothing else of the player's is cited: the entry was the planners' proposal.

## What the entry said, and that the planners proposed it

The build of lilac-hare, the caret reads what will land from a calm bar, measured the caret against the rim on 22 walks of the tutorial rig's route (days 1, 5, 8 and 11) and filed this entry as the planners' proposal, not the player's ask: the caret reads 10 to 40 points low on the things that turn toward her or stay with her, 35 to 51 high on the wreck, and 5 of the 8 rims that reached full red had no caret first. The plainer alternative it named is to leave the projection as it is, a straight line at the present velocity.

## The decision

**No course model is built and nothing under `src/` changes.** The disagreement comes from two faults of the measuring rig: its route turns inside the caret's 5 s, and its probes never retire a finished thing, so that thing's ledger (`ExcitementSource.landed()`, what it landed on her in the last 5 s) never drains. The build corrects the documents that state the old finding, fixes the probes, puts the straight-walk probe in the tree, walks one more man on it (the policeman a patrol car lets out) and closes the entry with this record.

## Her turns, not the things' courses

The decomposition (the Opus planner's: `docs/evidence/tall-otter-caret-geometry-2026-12-07/probe-opus/analysis.txt`). Mean absolute difference between the projected landing and what landed, in points over 5 s, before the decay, over the ticks before the thing is on her:

| Row | Ticks | As built | Her real course | Its real course and rate | Both real |
|---|---|---|---|---|---|
| car accident | 390 | 58.9 | 0.0 | 58.9 | 0.0 |
| loudspeaker | 266 | 25.7 | 0.9 | 27.3 | 2.0 |
| leaf blower | 615 | 17.0 | 1.5 | 16.8 | 1.3 |
| pigeon flock | 482 | 24.8 | 8.0 | 24.7 | 5.8 |
| man shouting | 2004 | 11.5 | 6.1 | 10.7 | 3.0 |
| charging dog | 131 | 13.1 | 1.9 | 12.3 | 1.1 |
| police patrol | 56 | 10.9 | 7.1 | 9.8 | 4.8 |
| loose dog | 85 | 10.9 | 9.2 | 5.7 | 5.8 |
| cat dash | 67 | 10.8 | 7.4 | 2.9 | 0.1 |

Five seconds of walking is 460 px against a block's 256; her real course is within 16 px of her straight line on 1,491 of 13,553 measured lines. Where it is, the man shouting reads 6.2 as built against 4.4 with his course and the loose dog 8.4 against 6.5. These figures read no ledger and no rim, so the fault below does not touch them.

## The rig kept the finished

The game's tick (`EventManager._tick_the_events()`) runs `EventManager.step_the_repeats()` first: it retires every finished instance (`EventStreaming.retire_finished()`) and brings back what repeats. Three probes tick the events by hand with `step_what_is_ahead()` and `step_the_encounters()` only, and then net each rim from `landed()` summed over every source. A finished instance's clock has stopped, so its ledger stays at its last value: it sits in the total the decay is shared over and raises every live rim.

The same 22 walks both ways (the planners' runs, kept in `probe-fable/` and `probe-opus/` of the evidence folder; the build did not repeat them):

| | finished kept | retired as the game does |
|---|---|---|
| thing-ticks with a rim of 5 or more from a thing that landed nothing in the last 5 s | 4470 (none on day 1) | 0 |
| thing-ticks at a full-red rim | 470 (293 from finished things) | 139 |
| things whose rim reaches full red; of them with no amber caret first | 8; 5 | 5; 2 |
| things that go amber on days 1, 5, 8, 11; amber ticks on days 5, 8, 11 | 0, 11, 13, 1; 164, 206, 22 | the same |
| the caret's net on every tick where a thing lands | | identical |
| day 1, every figure | | identical |
| a live rim on days 5, 8, 11 | higher by 1.3, 2.2, 2.3 on average, by up to 20.2 | |

The 5 are all pigeon flocks; 3 had the amber caret 3.4 to 4.5 s before full red; in the other 2 she turned toward the flock inside its 150 px notice radius, 183 and 191 px off her line of 5 s before. The 25 things that go amber are 19 wrecks, 3 flocks, 2 leaf blowers and 1 loudspeaker.

## Where she keeps her line

The straight-walk probe (`tests/probes/tall_otter_follow.gd`; `tools/test.sh probes/tall_otter_follow.gd`, `ZZ_PATROL=1` adds the patrol car) walks her on a straight line at 92 px/s from a calm bar past or into one real `EventInstance` at a time, 179 walks, and reads the caret from the source as the game draws it (`set_expected_horizon()`, then `expected_impact_at()`); its own figure of the net, kept beside it, differs by more than 0.05 on no tick (`ZFCHECK|mismatches|0`). Output: `built/follow-summary.txt` and `built/follow-walks.txt` of the evidence folder.

| Group | Walks | Top rim | Top caret net | Rim reaches 40 | Caret first | Mean absolute difference, projected landing to what landed |
|---|---|---|---|---|---|---|
| `yeller`, the man shouting pacing his beat | 136 | 31.3 | 23.9 | 0 (9 reach 30) | none owed | 8.2 |
| `loosedog`, the loose dog running her sidewalk | 12 | 26.1 | 7.7 | 0 | none owed | 7.7 |
| `dogwaits`, the charging dog that waits | 4 | 12.5 | 13.1 | 0 | doubled red at 3.8, 3.9, 4.3 s; it catches her at 5.55, 6.10, 8.05 s | 4.2 |
| `dogsent`, the day-3 charging dog | 6 | 2.0 | 0.0 | 0 | doubled red from 0.1 s | none |
| `flock`, the pigeon flock | 5 | 45.0 | 52.9 | 1 | amber at 3.0 s, rim 40 at 8.2 s | 11.8 (all over: its rate) |
| `wreck`, the wreck that seals a street | 3 | 66.0 | 66.6 | 3 | amber at 2.6 s, rim 40 at 7.8 s | 2.4 |
| `patrol`, the patrol car | 4 | 18.5 | 4.3 | 0 | none owed | 0.4 |
| `officer`, the policeman a patrol car lets out | 9 | 59.4 | 7.6 | 7 | none, in all 7 | 56.9 (all under) |

For the rows walked, no rim reaches full red without a caret before it and no amber caret is followed by a rim under 30, **with the policeman as the exception**: that is the one result (A) below.

The rig's limits: open ground with no walls and no crowd, one thing at a time, a calm bar at the start, walking pace only, and the bar stepped by a copy of `Baby`'s rule (walking decay, awake) because one source needs no world. The policeman is set up without his patrol car.

## The wreck's caret is kept and nobody is asked

Walked into, the wreck's caret is amber 5.2 s before the rim is full red (2.6 s against 7.8 s), top net 66.6 against a top rim of 66.0. On the tutorial route all 19 wreck carets are followed by nothing landing because the route turns off the sealed street. The player's words answer whether it should show (PLAYTEST-115 7), so it is not put back to them; it reopens if the player says that mark was noise. The entry's second item, the car accident's caret off her route, goes with the entry: no played walk and no review item.

## What this corrects in earlier records

Neither record is rewritten; each carries a pointer to this one.

- **lilac-hare**, the caret reads what will land from a calm bar: its claim stands (the caret's net and day 1 are untouched). "5 of the 8" is 2 of 5; "the 470 full-red thing-ticks" are 139 and its sentence about them still holds; the signed difference to the rim 5 s on for a thing not yet on her, days 5, 8, 11, kept then retired: all things -7.2, -8.7, -11.8 then +17.2, +15.7, +9.1; the loose dog -23.7, -19.9, -10.7 then +0.7, +11.7, +6.9; the pigeon flock -16.8, -27.9, -32.0 then +4.1, +4.5, +23.0; the man shouting -2.5, -3.0, -9.8 then -0.5, +0.7, -4.5; the wreck unchanged at +48.5, +44.8, +51.3. Top rims on day 8: the charging dog 39.9 is 29.5, the patrol car 29.3 is 26.9. Its busy-day comparison of the built rule with the one before was not recomputed.
- **bouncy-walrus**, a rim shows the noise that landed: its claim, its day-1 figures, its stills and the calm-bar flock passes (57.3 and 42.2) hold; the day-8 rim nets of its summary can read high (the same two top rims), and its day-8 share of "21 pairs before and 46 after" was not recomputed; day 2 and the bare walks were not re-run.
- The rim figures of the four other evidence folders (`curly-puffin-sight-and-beat-2026-12-06/`, `sunny-tapir-sight-two-2026-12-07/`, `sunny-tapir-glow-plans-2026-12-07/`, `dotted-hare-glow-cross-plans-2026-12-07/`) carry a limit line with the verdict of their probe below, and are not re-measured.

## The projected rate reads high, on the careful side, and is not an entry

The projection undoes a warning's or a quiet wait's damping for the whole horizon (`EventInstance.caret_intensity_over_horizon()`, on purpose: without it a thing ridden at her through its warning reads at 15%). Both real against both real at the rate it really had, signed: the dog walker 6.4 against 0.6, the pigeon flock 5.7 against 0.9, the police patrol 4.8 against 0.3. On the straight rig the flock's projected landing is over what landed by 10.3, 13.5, 15.4 and 7.6 at 0, 30, 60 and 100 px off its middle; the nearest it comes to a caret nothing follows is 30 px off (caret 48.9, rim 37.0). It reopens if the straight-walk probe shows an amber caret followed by a rim under 30, or the player reports a caret nothing followed.

## The policeman a patrol car lets out: result (A)

He is the one pursuer whose catch does not end the day (`ends_the_day()` is false for `man_out_of(investigating_patrol(), day 8)`), so he never carries the doubled red caret. When he reaches her he stops her and his field lands 40 points (`EventCatalogue.OFFICER_STOP_EXCITEMENT`) over 1 s (`Tuning.OFFICER_STOP_SECONDS`). Nine walks, set up without a car, on open ground, with no warm-up: he stands with his raised hand for 1 s (`Tuning.WARNING_ALONE_MAX`), then chases; she walks straight on from the origin along +x for 16 s, and the game does not hold her in place through a stop, so she keeps walking. `built/officer-stops.txt` has each walk:

| He starts (ahead, side, px) | Hand up | Stops her at | Hand down before the stop | Rim reaches 40 at | Caret before it |
|---|---|---|---|---|---|
| 0, 48 | 0.05 to 0.95 s | 2.65 s | 1.70 s | 3.05 s | none |
| 0, 96 | 0.05 to 0.95 s | 3.15 s | 2.20 s | 3.45 s | none |
| 0, 144 | 0.05 to 0.95 s | 3.75 s | 2.80 s | 3.95 s | none |
| 80, 48 | 0.05 to 0.95 s | 1.20 s | 0.25 s | never (top 37.4) | none |
| 80, 96 | 0.05 to 0.95 s | 1.80 s | 0.85 s | 2.45 s | none |
| 80, 144 | 0.05 to 0.95 s | 2.50 s | 1.55 s | 2.95 s | none |
| 160, 48 | 0.05 to 0.95 s | 1.30 s | 0.35 s | never (top 38.6) | none |
| 160, 96 | 0.05 to 0.95 s | 1.55 s | 0.60 s | 2.35 s | none |
| 160, 144 | 0.05 to 0.95 s | 2.00 s | 1.05 s | 2.60 s | none |

He stops her in all nine. His rim reaches 40 in seven, and in none of the nine is any caret up over him (his top net is 7.6, 1.9 or 0.0, and no doubled red caret stands): **(A)**. He never raises the mark over her head or the doubled red caret, since his catch is a stop and does not end the day (the mark goes up only for a thing that does, `WarningBoard`); his only warning is the patrol car stopping to let him out and his raised hand, which is up for 1 s (phase `T`) and comes down 0.25 to 2.80 s before the stop. His stop is 40 points in 1 s from `EventInstance.current_intensity()` once `has_stopped_her()`, which no projection of his field contains. The new entry gentle-tapir, the policeman's stop lands with no caret before it, is filed as the plan's result (A) required; it is this build's finding, not the planners' and not the player's ask, and the band (now) is the orchestrator's. The question is how he is warned, not whether (PLAYTEST-115 7 answers whether), and it needs a design by two planners before a build. Closing tall-otter does not wait for it.

## Rejected, and what reopens it

- **A course model for the things** (it moves none of the 2 uncareted full-red rims, and every pursuer whose catch ends the day shows the doubled red caret first: the waiting charging dog's is up 1.75 to 3.75 s before it catches her on the straight rig, from 3.8 to 4.3 s).
- **Folding the man shouting's turn-around into his course** (a mean-zero error of 8.2 that changes no caret: his rim tops at 31.3 in 136 walks).
- **A suite test for the flock** (it would hold the row's balance numbers).
- **Smoothing her told velocity** (the staircase is the rig's route follower).

Reopened if the player reports a thing that followed her while she walked straight on and came with no caret, or the straight-walk probe shows a row's course error over 10 points mean; then the decomposition on a generated city is the instrument.

**Would go to the board before anyone designs it** (neither is picked): projecting her along her street or route, and counting what a thing already lands in its caret.

## The probes

- `tests/probes/curly_puffin_sight.gd` retires the finished first in its tick (`EventManager.step_the_repeats()`), and its header says why. Its output moved in three `GLOW` lines, all day 1 on census seeds 5295 and 71990 (bare): the man shouting's top net 22.7 is 20.3 and the cafe tables' 0.5 is 0.3 on 5295; on 71990 the man shouting's half-strength second (1.3 s from 18.2 s) is gone and its top net 7.8 is 0.0. The six seeds' day 1 and everything else are the same. The line stays either way (the plan's rule).
- `tests/probes/dotted_hare_glow_cross.gd`: its output is the same with the line (0 differing lines of 2382), so the line stays.
- `tests/probes/sunny_tapir_sight_two.gd` retires the finished first too, though its output differs (88 lines, all the man shouting's rim share at the glow line's first frame: 0.20, the halo's faintest, in all six crossing walks where it read 0.27 to 0.92, and in four of five far-side passes, 0.86 on seed 4400, where it read 0.56 to 1.00): a probe biased that a record quotes is worse than an output change. The evidence folder `sunny-tapir-glow-line-2026-12-07/` keeps the rerun output, the record sunny-tapir-downy-magpie states the true figures, and the review item sunny-tapir says the glow line can go up over a faint rim, for the player to judge in play.
- `tests/tutorial_walk_rig.gd` says in its header that it does not retire the finished and that a probe reading a ledger does it first in its own tick.
- No other probe was found that reads `landed()` on a hand-ticked world: `excitement_fingerprint.gd` and `misty_raven_cues_cost.gd` run the manager's own physics step, `m159_tick_sweep_events_cost.gd` calls `step_the_repeats()` itself, and `m174_pass.gd` steps single instances with no manager.
- Each probe was run twice before the edit: the two runs agree on every line but the atlas-bake banner and the runner's timing line, so any other difference is the edit's (`built/probe-output-check.txt`).

The evidence is `docs/evidence/tall-otter-caret-geometry-2026-12-07/`.
