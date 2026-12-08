# Round 1, Opus: critique of design-fable.md, and where plan-opus.md is wrong in its light

Read whole: `design-fable.md`, `fable-probes/` (the experiments patch, the probe patch, the queue scripts, every output). Every number below is counted from those committed outputs, or from `probe-opus/`, with `probe-opus/tally.js` and a REACHPEAK count (walks whose `REACHPEAK` line is above the walking decay, 6.0 a second). I ran no new probe.

## The root point: which test is the lesson's

**Fable is right, and my gates measured the wrong walker.** The cues rule asks that she can act on a thought in the time it gives, and that the next thought does not undo it (inbox #2066 in velvet-kestrel). A player reads the cloud and the HUD line, then acts. My table's crossing walker turns in the very tick the thought goes up. Fable's outputs (EXP_2A=2 is 2a, the build my plan ships):

| Walker crosses his street | instant (react 0) | after 1.0 s walking on (react 1) |
|---|---|---|
| main's send | (not run) | 29 of 29 over the decay, loudest 30.4 (`main-send-react1`) |
| 2a | 0 of 29, loudest 1.1 (`c-y1-react0`) | **29 of 29, loudest 33.0** (`c-y1-react1`) |
| Fable's pick (EXP_2A=-3, rule A) | 0 of 29, loudest 0.0 (`pick-reach-3-react0`) | 3 of 119, seeds 82, 120 and 134 (`pick-reach-3-react1`, seeds 31 to 150) |

Under 2a his thought goes up once she has already turned onto his street: tile (99, 90), with him 136 to 187 px ahead and the stripes behind her (`DOGTHOUGHT` lines). A second of reading at her 92 px/s, with his 32 px/s closing, puts her inside his 105 px reach before she acts. So **2a fails "she can act on it in the time it gives"**, and my plan with it. I withdraw 2a.

**What the 372 and 432 measure.** The thought is sorted against his street, and the crosswalk it means is the one across his street at the corner, straight ahead of her on main. The probe's CROSSING walker crosses the street she is on, at the crosswalk behind her, onto the stall's sidewalk. So those numbers measure a reading the thought does not mean. **I hold that the reading is still a gate, though.** The words name no street, and Fable keeps them that way (fork 1, no arrow). A player walking along street 0 who is told "Let's cross at the crosswalk" can as well take the street she is on. So the lesson's test is **both walkers (HIS and CROSSING), each with a reading delay**, plus LINE for the player who does not obey. Fable's pick is measured for CROSSING only at react 0 (`pick-reach-3-react0`: stall asks 0, back 0). CROSSING at react 1 is not run at all, and no walker is run at 450 seeds.

## Where design-fable.md is wrong or misses

1. **Rule F, as experimented, silences lesson (4).** `_as_far_as_her_way_goes_on()` in `experiments-all.patch` stops at the first piece of the route line running less than 0.9 along her axis. `RouteLine._lay()` adds no corner where the line goes on straight. So where the line changes side at the junction after street 1 (lesson (4)'s junction), one piece joins the last step of street 1's west sidewalk (centre x 99.0, y 97.5 in tiles) to the first step of street 2's east sidewalk (x 103.0, y 104.5). Its cosine is 7/√65 = 0.868, under 0.9. The cut lands there, so the delivery van shutting the sidewalk straight on (`SHUTS_HER_SIDEWALK` on street 2, far sidewalk from the arrival box) asks nothing of a player who walks straight on. Rule F exists to keep that case. The probe cannot see this, since the van's thought is 0 of 30 in every variant (Fable says so too). The design's prose concedes the missing exception. **The fix:** cut only where the line turns onto a crossing street (`CrossStreetWatcher.ALONG_COSINE`, 0.7), as in my (d). Add a test: a body shutting the sidewalk straight on, where the line changes side and goes on, asks. Mutation: the 0.9 cut.
2. **The give-back is the cause's necessary link, not a cause to correct.** My E1 (2a plus `HintWatch._end_early()` no longer calling `show_given_back()`, nothing else) takes *keep away* straight after *cross* from 4 of 30 to 0 of 30 (`probe-opus/E1-seeds-1-30.txt`), with no sorting rule touched. Fable's chain is also true: he is sorted against the line, and a seal's leaf blower trips the guard. That chain explains why the re-offer comes out as *keep away* and not *fine, far*. Rule S makes the re-offer harmless only so long as a re-offered loud thing from across is not said at all. Today it would sort *fine, far*, and only the 2 s rest of a harmless thought and him falling behind her keep it unsaid (0 of 90). **Keep both**: rule S for where she stands, and the obeyed thought kept spent for any obeyed thing (one line, its test in `tests/test_hint_watch.gd`). Fable's fork 4 pick is the one point I hold against.
3. **The 7 reading-walker failures wait on step 3(b)**, which adds an ordering dependency on another step's PR. A narrower cure inside this PR: a thought that asks a move (*cross*, *keep away*, *between*) replaces a standing *not that way* (which asks none) at once (`HintWatcher.pre_empts()`), as the turn-back and crosswalk thoughts already do. Measure it beside "3(b) first". Either is fine to me; I pick the one that measures fewer.
4. **The gate's scope:** Fable's table mixes seeds 1 to 30, 31 to 150 and "0 of 90". The gate run must be the full 450 seeds (1 to 150 and 1000 to 1299) × LINE, CROSSING and HIS × react 0 and 1.0, with the send tiles 6, 7 and 8. It must also keep my table's rows: back 0, stall asks 0, *keep away* straight after *cross* 0, sidewalk-is-blocked before his ≤ 5, the stall's *fine, far* 428, two texts 0.
5. **Rule A ties "ahead" to route days.** That is the footing `HerWay` already stands on, since its route line exists only on a route day, so it is not a tutorial-only aid. Its test should also check that a thing round a corner on a day with no route is still not ahead (Fable lists it; keep it).
6. **Rule Y and lesson (6) are a real gap in my plan, which only counted the man shouting's cases.** I accept rule Y: *between* on 20 of 26 line walks and 6 of 26 after a crossing is a lesson that depends on where in his beat he stands. Step 4's declaration (`.timed()`) later takes it over, as Fable says.

## Where plan-opus.md is wrong, in Fable's light

- **2a and every gate built on the instant walker:** withdrawn. My "his noise on her at the stripes 0 of 441" is the instant walker's, and says nothing of a reader.
- **My diagnosis 1** called the guard-alone silent stall "the overlap the plan named, cured by 2a". It is a walker crossing the street the thought does not mean, and his timing is what a reader fails on.
- **(e), a *not that way* thought resting after another,** cured the crowding 2a created at the bend (LINE walks, 49 to 0). Under Fable's send his thought comes before the corner, so (e) may not be needed. Keep it only if LINE walks with a *not that way* under 0.5 s after his thought exceed main's 3 in the gate run.
- **(d) is Fable's rule F**, with the side-change exception Fable's experiment lacks. Where it gets the line is the same pick in both plans (handed `SeenThings`' `RouteLine`).

## Joint plan, one line per difference

1. The send: Fable's (within `LESSON_WALKER_SEND_TILES` of the end of the street before his, 6, 7 or 8 measured), with rule A. 2a dropped. **Conceded.**
2. Rule F: Fable's, cutting only at a turn onto a crossing street (0.7), with the lesson (4) test. **Held.**
3. The obeyed thought stays spent (`HintWatch._end_early()`), beside rule S. **Held**, non-blocking.
4. Rule S (step 3(a) brought forward). **Accepted.**
5. Rule Y. **Accepted.**
6. (e): kept only if the gate run shows the LINE crowding. **Conditional.**
7. The 7 failures behind a *not that way*: a move-asking thought pre-empts *not that way*, measured against 3(b) merged first; the fewer wins.
8. The gate: 450 seeds × three walkers × react 0 and 1.0. HIS and CROSSING at react 1.0: at most 5 walks with his noise over the decay, each named. Plus my table's rows.
9. Probe: Fable's HIS, GLOW_REACT, REACHPEAK and DOGTHOUGHT, plus my DOGWALKERSUMMARY counts.

Nothing in either plan overturns the player's words, and nothing goes to the board.
