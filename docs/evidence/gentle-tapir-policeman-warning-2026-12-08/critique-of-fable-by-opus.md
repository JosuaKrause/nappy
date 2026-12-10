# Critique of the Fable design by the Opus planner (policeman-warning, gentle-tapir)

Read whole: `design-fable.md`, `probe-fable/` (the probe, `analyze.js`, `officer-analysis.txt`).
My own evidence: `probe-opus/`.

**Short version: I move to Fable's mechanism and catch test.** They change less, match the rim well
enough, and keep to the entry. My peak-of-the-running-net change falls on my own data, read again
(below). What I add is a set of checks for the build, not a counter-plan.

## Where Fable is right and I change my plan

1. **The peak changes the caret elsewhere, and I measured it wrong.**
   - Fable: the peak "changes all 179 walks' carets". My plan said it changes no other row. That
     held only for each walk's first caret.
   - Re-read from my own `raw-all0.txt`, on the rows other than the policeman:
     - the peak differs from the net at the horizon's end by more than 0.05 on 15,377 of 53,618
       ticks (29%), by up to 64 points;
     - on 98 ticks it reaches 40 where today's net does not (the flock 53, the wreck 45).
   - My probe's peak also stepped the raw series and left out the "gain above what lands now" that
     today's net subtracts and my plan specified. So no figure of mine shows what the designed peak
     would read, the policeman's 8 of 9 included.
   - Fable's rule changes nothing outside a row whose catch is a stop (`stop_excitement() > 0`,
     today only the patrol car's man). **On (a), Fable's changes less, by construction.**
2. **The catch test: the gap closing at the present rate (Fable's B), not my pure pursuit.**
   - Closing rate (B):
     - his `caret_velocity()` less her told velocity, along the line between them, shutting the gap
       to his catch's 26 px within 5 s;
     - it is the test the mark over her head already uses for "closing", over the caret's horizon,
       and it holds present velocities as every projection does.
   - Pure pursuit (my pick): the closed form models his turning toward her, so it models his course.
     I argued it was only his catch time; on the entry's "no course model" that argument is thin.
   - **(c): B keeps to the entry and the tall-otter record; my pure pursuit bends it.**
   - Measured, the two agree where it matters:
     - B is up from 0.05 s on every tick in the nine walks, standing, and walking at him;
     - it is off while a tail chase is more than 5 s from the catch;
     - running straight away from him, it shows 0 ticks.
   - B's one blemish: 9 ticks (to 0.45 s) when she runs past him from beside him (`run|ahead0|side96`).
     That is all inside his raised hand, so the caret is hollow and flashing, and acceptable.
3. **(b) Her held still** (the doubled red caret's test, Fable's A) shows the caret for 29 ticks to a
   runner he never catches. My own variant 2 came within a hair of the same (top 40.0, then 39.3).
   - It reads PLAYTEST-115 7, "if she keeps doing what she is doing", as not including running.
   - That reading would have to be stated on the board.
   - Neither of us picks it.
   - **B and pure pursuit both read PLAYTEST-115 7 right, and neither needs the board.**
4. **The stop counted whole, as the larger of it and today's net, outside `projected_series()`.**
   - Writing the stop into the series and netting it as today never reaches 40. Fable got 10.2 to
     29.2; I got 0 to 33.8. We agree on why: the decay of the seconds after the stop is netted
     against it.
   - The whole stop is honest about what lands: as she walks on through the stop it lands 41.2 to
     42.0 on her (`probe-opus/perfect-forward.txt`).
   - Keeping it out of the series leaves every other source's share of the decay as it is.
5. **(d) Asleep and after the stop: we agree.**
   - Asleep, the whole is scaled by her sensitivity (`Baby.SLEEPING_SENSITIVITY`): 40 × 0.55 = 22,
     no caret, and the rim tops at 22.2. The caret and the rim agree.
   - Any sensitivity under 1 gives the same agreement automatically, since the rim is scaled too.
   - From `has_stopped_her()` on, the stop is out of his caret and the rim tells it. As built, no
     caret is up during or after the stop in tall-otter's nine walks.
   - My plan had to forbid a caret after the stop explicitly, because the peak would have raised one
     from the stop's held rate. Fable's design never meets that case.

## On matching the rim

- **The nine walks:**
  - Fable's caret reads a flat 40 against top rims of 37.4 to 59.4 (7.5 apart on average).
  - My variant 3 read 39.2 to 51.4 (3.4 apart), but on the wrong arithmetic (point 1), so I do not
    count that against Fable.
- **Both are "roughly" in PLAYTEST-115 7's sense:**
  - Fable is amber in all nine, and every rim there passes 30;
  - in the two walks whose rim stops under 40 (37.4, 38.6), a 40 caret is 1.4 to 2.6 over.
- **Fable's caret is up from the first tick, so its lead is longer** (1.15 to 3.70 s before the stop,
  against my 1.05 to 2.7).

## What the build must check (additions, not disagreements)

1. **The knife-edge.**
   - Amber needs the whole stop at or over `Tuning.EXPECTED_IMPACT_POINTS`, and today both are 40.
   - Fable's test 1 fails on a retune, and that is right: it holds a relationship (the stop is at the
     amber line), not a setting.
   - Add a line to `EventCatalogue.OFFICER_STOP_EXCITEMENT`'s docstring saying the caret depends on
     it, so whoever changes the number sees it.
2. **The early returns.** `expected_impact_at()` loses its zero-gross return, and
   `expected_gross_at()` answers 0 in three cases: when outranked (another source charging in this
   one's place), when out of reach, and when it never comes within its silent distance.
   - The catch hook has to decide each case itself: whether an outranked man still shows his stop,
     and whether `_may_mark()` still gates it.
   - Say in the code what each answer is, and test the outranked case if it can happen to him.
3. **The tutorial rig.** Fable's table has no tutorial row. Run the rig's 22 walks (days 1, 5, 8, 11,
   finished events retired, as tall-otter) before and after.
   - Expected identical unless a patrol car lets a man out on one of those days.
   - If one does, list his first caret, his stop and his rim.
4. **One man per car.** If any car can let out two men who stop her, each carries his own
   catch. Check `man_out_of()`'s callers; the hunting raid's men end the day and are not this
   rule's.

## What remains disagreed

Nothing on the mechanism. **The joint plan is Fable's design with the four checks above.** My plan's
peak, pure pursuit and per-sample horizon interface are withdrawn. A peak for every source, if it is
ever wanted, is its own entry, measured with the gain above now subtracted, and is not needed here.
