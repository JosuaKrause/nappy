# Round 1, Fable: on `plan-opus.md`

Read whole, with its outputs under `probe-opus/`. Numbers below are from committed outputs: Opus's (`probe-opus/`) or mine (`fable-probes/`), named each time. No new probe was run; none is needed.

## What we agree on, and what I take from Opus

- **The cause and the count.** His drawing at the far end clears her view by 0.15 px on the line and is refused off it on 222 of 450 layouts. Opus's 3 px run (`C1-shift3-line-*`: 217 sent at 7.9 s, 5 at 8.1 s) and my 4 px run (`base-lat4-line-*`: the same 217 and 5) agree to the walk.
- **The reach: two tiles past the far end.** Opus's `runA` shows the ground there is his, open and out of sight at two tiles on every layout (every `VIEWDIAG2` line at the mark reads `4:o/g/s`). With that measured I **withdraw my route method**: the director takes the point two tiles past the far end from Opus's constant `LESSON_WALKER_PAST_THE_END`, and the search's own ground test guards it. No change under `src/routes`, no route test.
- **The camera's lead.** I wrote about 31 px for the windowed game from the smoothing speed; Opus measured it: 28 px on every retry of `viewdiag-game-5152.txt`, against the probe's 34. I take 28. Mine adds the third: the headless game leads by 46 px (`senddiag-game-headless-5152.txt`: her x 2205.7, the view's centre 2159.8).
- **The names** `GLOW_ASIDE`, `DOGSENTSUMMARY` and gate 11's wording (sent within 0.3 s of the mark).

## Where Opus's plan is wrong or misses something

1. **The half-tile step toward her is left in, and it moves his thought with her place on the other 228 layouts.** Opus's pick changes nothing where the far end is out of sight, so there his start stays on a 16 px grid measured from the far end while the view's edge moves with her. His thought after the send, on the 218 up-the-screen walks sent at the mark:

   | her place | half-tile step (the branch, and Opus's pick) | 4 px step |
   |---|---|---|
   | the line | 1.2 s (`runA`, 217) | 1.2 s (`exp-b1-s4-lat0-*`, 14 of 14) |
   | 3 px to the curb side | 1.3 s (Opus's own `C1` and `C2`, 217) | |
   | 4 px to the wall side | 1.6 s (`base-lat4-line-*`, 217) | |
   | 9 px to the wall side | 1.4 s (`exp-b1-s16-lat9-*`, 14 of 14) | |
   | 18 px either side | | 1.2 s (`exp-b1-s4-lat18-his-*`, 216 of 224; `exp-b1-s4-lat-18-*`, 14 of 14) |

   That 0.4 s is the plan's own tuning: his thought within 0.3 s of the stall's coming down is 206 walks on the line, and 87 of the up-the-screen walks at 4 px on the branch's step (`base-lat4-line-*`, the `SHOWS` lines), 206 again at 18 px with the 4 px step. Opus's `C2` does not show it, because its shift puts the up-the-screen walks 3 px to the curb side, where it costs 0.1 s. On the 222 down-the-screen walks Opus's quarter tile is 0.2 s late (`C2`: 2.1 s on 220 against 1.9 s); the 4 px step is 1.9 s at 4 px and 2.0 s at 18 px.
2. **"Limits unchanged" does not hold off the line, and 8 px was never run.** The named seeds change column with her place. On the line: *keep away* on 27, 1133, 1266 and the reader over on the eight. At 3 px (`C2`): *keep away* on 27, 1129, 1133, 1266, 1279 and the reader over on six. At 18 px (`exp-b1-s4-lat18-his-*`): *keep away* on 27 only, and the reader over on eleven (the eight, and 44, 1133, 1266). The sum is 11, 11 and 12; the reader's limit of 8 fails at 18 px with nothing worse. Gates 2 and 4 have to be read together off the line.
3. **The probe's shift moves the wrong way on half the layouts.** `EXP_PATHSHIFT` adds to y on the whole walk: toward his street on the 222, toward the curb on the 228 (which is why `C1` reads 1.3 s there), and along her heading on every street that runs up or down the screen. A whole-walk shift also moves the point she lands on from her first crossing; at 18 px that delayed the stall's thought here (output deleted, so this is for the builder to check, not a number). And the corner she steps across his street from must move with her: left on the line at 18 px to the curb, the reader is over on 14 of 14 up-the-screen walks (`corner-not-moved/exp-b1-s4-lat-18-seeds-1-30.txt`), an artifact.
4. **8 px is inside her room, not its edge.** She has 18 px either side. The view test only gets harder toward his street, so the wall side bounds the send; 8 px bounds nothing. Gate 12's half tile is also 8 px's: at 18 px he is created 20 px past the far end.
5. **On the line itself the windowed game is not safe either.** The margin Opus prints moves between 9.5 and 10.0 px from tick to tick (`viewdiag-game-5152.txt`, `game-beyond8-5165.txt`), more than the 0.15 px. So it is not only which side of the line she is on.
6. **The walk home is left to a suite that cannot see it.** Fork 5 rests on `tests/test_tutorial_dog_walkers.gd`, which walks the line to the pixel: the walker that hid this defect. See "Still unmeasured".
7. **The camera suite as written.** (a) Correcting `FollowCamera` in the same step as the send means no gate that moves can be put down to one or the other. (b) The rig is also walked by `tests/test_wrong_way_on_the_walk.gd`, `tests/test_remembered_park.gd` and six probes; the plan names none. (c) "Within 1 px after the settle" on a start from rest and a quarter turn tests only the steady walk again; and it has no walk up or down the screen, where the lead is foreshortened, the direction this defect was decided in. (d) What the 6 px can move is small: with the pick his thought is at 7.5 to 7.6 s in Opus's windowed runs (lead 28 px) and 7.5 s in my headless runs (lead 46 px), 18 px of lead for at most 0.1 s.

## Settling the differences

**The step and the reach.** One search, the function that exists: `furthest_out_of_sight_along()` from two tiles past the far end toward her, at a 4 px step given at this call only; where that point is not his ground, from the far end as today. That needs no `first_out_of_sight_past()` and no route method: two constants and one call. I hold the 4 px toward her (point 1). If Opus wants its outward search kept, I accept it with the run toward her at 4 px after it: the places are the same. Gate for it, new: **his thought's delay after the send is the same at 0 and 18 px within 0.1 s on each kind of layout** (1.2 s; 1.9 to 2.0 s).

**The probe.**
- *`GLOW_ASIDE`*: px toward lesson (3)'s street (never a screen direction), on lesson (2)'s street only, from the point after her landing, the corner she steps from included. Read at **0 and 18 px**. The game's own place (3 px) is read on the six game-run seeds only, to compare with the runs. The curb side is run on seeds 1 to 30 and reported: I withdraw my 450-seed curb run, since the view only clears further there.
- *The camera suite*: I concede it belongs in this build; my design left the model unchecked. Three conditions. It is its own commit before the send, with seeds 1 to 30 run before and after it alone, so that what the camera moves is known before the send moves anything. It holds the rig to the windowed game's place (the smoothed camera, 28 px), walks up and down the screen as well, and states its bound through the start and the turn apart from the steady 1 px. And the two other suites on the rig stay green.
- *`DOGSENT`* carries both sets: Opus's (how far past the far end, the clearance) and mine (tries refused, and which test refused: the view or the room test).

**The gates.**
- At 0 px: every gate of the signed plan, limits unchanged, three walkers, instant and a second (Opus's full set; I had fewer walkers). Day 2 once.
- At 18 px, the same runs, with: gate 1's zeros; *cross* at least 440 (449 measured); **his thought not *cross* or the one-second reader over: at most 12 walks for each crossing walker, each named** (12 measured on his street: 27, the eight, 44, 1133, 1266); the stall's thought 3.8 s on at least 400 (406 of 429 measured); gate 3b reported (206 / 107 / 116 measured); gates 5, 6 and 7 at their limits, unmeasured there.
- Gate 11 at both places, with **refused by the view: 0**; the ten late seeds are the same ten on the line, at 3 px under Opus's pick and at 18 px under mine, the room test's where read (27, 1108, 1129, 1266, 1279: `diag-*`).
- Gate 12: past the far end on no walk at 0 px; at 18 px by at most 24 px.
- Gate 13, the camera suite, under the conditions above.
- The twelve game runs, windowed, each with its `ahead dog_walker` line: on 5152, 71717 and 5165 he is sent with her on the mark's tile, *cross* at about 7.5 s, never *keep away*.

## Still unmeasured, and what the builder gates

- **The walk home's dog walker.** He is created at his street's other end by the same test, and the far end's 82 px of drawing then points at her on the up-the-screen layouts. If her row home is the sidewalk next to that end, the clearance computes to the same 0.15 px on up to 228 layouts; not measured by either of us. Gate: the diagnostic line printed for the walk home on the suite's 24 seeds at 0 and at 18 px toward his street on the street she comes home along. Refused by the view on none: the rig's aside covers that street and the suite holds it. Refused on any: stop and report to the orchestrator with the line; the mirrored search is two lines, but where she then meets him going home is not designed here.
- **A runner.** The probe has none and the suite cannot tell a late send from one on time for her. Gate: the director's unit case at the running margin (about 13 px against 9.6 walking, computed from `VisibleView.margin_after()` at 168 px/s) is sent from past the far end.
- **A walker stepping toward the wall at the mark** (her camera leads down the screen by up to 32 px): the same unit case with the view 32 px further down; two tiles covers it, one would not.
- **The windowed game**: Opus's three runs with the quarter tile are the only ones; the twelve runs above gate the build.
- **Seeds 44 and 1133 at 18 px**: sent on time, another thought holds his back 0.5 s; 44 does it on the branch too (`base-lat18-his-seed-44.txt`). Named, left to step 3.
- **The CROSSING and instant walkers off the line**: in the 18 px runs above.
