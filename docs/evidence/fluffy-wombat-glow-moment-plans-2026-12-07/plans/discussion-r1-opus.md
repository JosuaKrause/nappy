# Round 1, the Opus planner on the joint plan (`plan.md`)

Read whole and checked against the code at origin/main (`15a22b815`, fetched today) and the planners' probe files.
**Not signed, for one sentence**: the edit below. Everything else in the plan I agree with, and I sign once that edit
is in.

## The seven points of section 10

1. **The count key alone; the route-ahead rule rejected.** Agreed. `probe-fable/critique-opus-flips-per-thing.txt`
   tallies 176 *not that way* sorts in the 66 walks, 0 with the route ahead's rate above 6.0, and 0 held in the opus
   run. 30 of my 33 row-keyed flips are another thing of the row. `SeenThingWatcher.counted_as()` at origin/main is
   the function the branch goes into, after the *fine, quiet* branch (`seen_thing_watcher.gd:67-73`).
   `HintWatch` refunds the id it counted at the show (`_counted`, `hint_watch.gd:249, 320, 332`), and
   `HintLedger.shown_under()` trims the `walk_wide/` prefix, so the `plan` line lists
   `not_that_way/<row>` as section 3 says.
2. **`STAND_SECONDS` is a floor, not a pause; no pause added.** Agreed. Its comment (`hint_watch.gd:45-49`) and
   `_must_wait_for_the_standing()` (`:229-230`) hold a standing bubble for 1 s against a thought that does not
   pre-empt. `REST_SECONDS` (`:55-59`) applies only where `rests_after_another()` holds, a thought that asks no
   move, which a passing thought is not. The pick's reason (at sight, 150 to 250 px ahead at 92 px a second) holds.
   Not blocking: the 22 of 382 walks and the 6, 11 and 5 split have no output file in `probe-fable/`. The
   builder's repeat for the 450 is the number of record, as section 6 already says.
3. **The run-log line is its own entry, the bus way.** Agreed. `EventBus.rim_drawn` exists
   (`event_bus.gd:293`), and `TelemetryObserver` already connects to bus signals (`telemetry_observer.gd:278-284`),
   so the bus way needs no trace in `src/ui`.
4. **The "sidewalk is blocked" entry names no thing; its first step is the probe naming the asker.** Agreed as
   written.
5. **Day 2 required, fresh ledger and state, limit stated; the flip count keyed by thing.** Agreed. The probe's
   `_day` already chooses the walk (`route_for(... FIRST if _day == 1 else ... SECOND)`, probe line 278), so
   `GLOW_DAY` only sets it. Committing the probe's two additions before the `src/` change, with "before" run on
   main's code, is right.
6. **The review item's wording: not agreed as written; the edit is below.**
7. **Both new entries at `next`.** Agreed. `tools/new-name.sh --priority next todo "<title>"` matches its usage.

## The edit

In `probe-fable/slots-28-seeds-with-no-man-shouting-thought.txt` the seven seeds the free-line rule refuses are 34,
77, 85, 1035, 1125 and 1150, where it refuses 14 of his 16 tiles and the park rule 2, and **1047, where each refuses
8**. "Most of them on 7" is untrue of 1047, and this sentence goes to the player. The 29 check out: 21 park-rule seeds
in that file, plus seed 84 (no lesson man stands there, and a stray man's *not that way* thought kept it out of that
file), make 22, plus the 7.

Section 7.5, first bullet. Replace

> the rule that nothing makes noise onto a park she has not used refuses his tiles on 22, and the rule that keeps
> her line free at the junction most of them on 7.

with

> the rule that nothing makes noise onto a park she has not used refuses all his tiles on 22; on the other 7 the
> rule that keeps her line free at the junction refuses most or half of them and the park rule the rest.

And section 10, point 6. Replace `with "most of them on 7" for the free-line rule, since on those seeds the park rule
refuses the remaining tiles` with `with the free-line rule refusing most or half of his tiles on its 7 seeds and the
park rule the rest`.

## Still disagreed

Nothing. **Applied** (at the coordinator's word, as a fact correction Fable's signature stands under): the edit above is in `plan.md`, sections 7.5 and 10 point 6, and the Opus line is signed.
