# Critique of the Fable plan (design-fable.md) by the Opus planner

Read whole, with `probe-fable/` (README, patch, analyze.js, the four analyses), against the code
at 13a344d53, the record M93 (`2026-09-09-M93-the-caret-is-chosen-by-expected-impact.md`) and my
own probe (`probe/run-days-1-8-11.txt`).

## Where Fable is right and my plan changes

1. **Its rule C, not my whole-rate rule B.** C nets a source's gain above its present rate
   against its share of the stepped decay, shared over everything projected to land:
   `G_i (1 − T/L)`. Mine (B) is `F_i (1 − T/L)`. Since `G_i = F_i − r_i·5`, **the two are equal for
   every thing not yet landing on her** (r_i = 0), which is every caret that warns ahead. They
   differ only on a thing already on her, where B also counts what the rim already shows.
   Both probes found the same difference in play: Fable's B adds one thing for 0.2 s over 22 walks.
   My amber-tick counts (day 8: 200 as built, 239 for B) include that, and no thing gained or lost a
   caret under B either.
2. **My argument against "gain above the present" does not reach C.** I measured a different
   construction (V2 in my probe: the bar's extra rise over a baseline with the present rates held,
   shared over the gains). Its false ambers came from a falling bar, where V2 equals the gross. C
   shares the decay over all that lands: on a bar at 50 with a flock of 35 arriving, C reads 5, the
   same as the rim-to-be. I withdraw the section of my plan that rejected the gain on V2's numbers.
3. **The still case goes with B.** M93 records the rule that **a stationary thing never earns a
   caret** ("held still, a café does nothing to her — which is the halo's job from the moment she is
   in its field"). M93 is the orchestrator's design and not the player's words, but it is the rule the
   amber caret is built on, and the cues skill's split depends on it (the caret marks what is
   coming, the halo marks what is costing her now). Under B, a still mother beside a still thing at
   8 a second or more goes amber (idle decay is 0). That reverses M93 and would go to the board
   before a build. Under C both are still, the gain is 0 and nothing changes. I take C, and my
   plan's measure 3 (counting new ambers while she stands still) drops to a check that standing
   still adds none.
4. **I overcited PLAYTEST-37 5.** "The halo's own quantity turned forward" is the playtest file's
   analysis prose, not the player's words. The player's sentence there is "carets shouldn't be
   chosen by source value but by expected impact value". PLAYTEST-115 7 alone carries the plan, and
   C serves it: for a thing ahead the caret is the rim five seconds on.
5. **The present incoming comes from the baby (`R`, `Baby.last_frame_incoming()`), and a thing she
   is leaving adds a negative change.** This is better than my version, which gave a source that does
   not project a landing of zero. My version dropped what a leaving thing still lands from the bar's
   path, and left out her own running and alley noise.
6. **Fable's failing test.** The empty-bar pass in `tests/test_event_carets.gd`, which fails on
   today's code, is the entry's own test; I adopt it in place of my `test_danger.gd` case.
7. **The honest case against the change**, which Fable states, is right: mean agreement with the rim
   on busy days does not improve. On day 8 the mean difference is 20.7 as built and 22.7 stepped. My
   car-accident rows show the same (as built +37.5, stepped +42.3 on day 8 seed 4400). The change rests
   on the caret and the rim sharing one arithmetic (PLAYTEST-115 7), not on average agreement.

## Where Fable is wrong or short, with evidence

1. **Two copies of the bar's clamp rule.** `ProjectedBar` steps `min(decay·dt, bar + in·dt)`
   itself, and a test in `test_meters.gd` holds it "within a point" of `Baby`'s recorded window. A
   rule that two classes must agree on is written once: one static step on `ProjectedBar` (world
   layer, which `Baby` may depend on), which `Baby._update_excitement()` calls for
   `_record_decay()` (the same value bit for bit, so bouncy-walrus's two cases still pass) and
   `ProjectedBar` calls per sample. The test then asserts equality on one frame, not tolerance over five
   seconds. This is the **designing-classes** rule: derived state is derived by one object.
2. **`Baby.last_frame_incoming()`'s doc is false, and the plan reads that number.** The doc says
   "before decay and sensitivity", but `_update_excitement()` assigns `_last_incoming = incoming`
   after `incoming *= sensitivity`. Fable's `R` needs it after sensitivity, which is what the code
   gives. The build fixes the doc in the same change; Fable's section 4 only adds the halo as a
   reader.
3. **A thing that is not projecting, finished or leaving, holds its present rate in `R` for the whole
   five seconds.** That slightly overstates the bar's path while such a thing fades. It is small, and
   it only ever raises `L` and `T` together. Accept it and say so in the doc, or subtract the present
   rate of each source whose `_projects()` is false. I accept it, named.
4. **Fork 3 calls the M93 sentence "the entry's".** It is M93's own text (quoted above). The fork's
   conclusion stands.

## The coordinator's three points

**(a) The second gap: a flock, patrol or charging dog already on her, with a full red rim and no
caret.** Under C its steady part is by design: once the thing lands on her, the gain above its
present rate is near zero and the cue passes to the halo, as M93 says. **I leave that part, and the
record says why.** The probes show the handoff working where the projection is right. On day 8 seed
5152 the flock's caret is up from 9.5 s, and its rim is full red from 12.9 s. On day 8 seed 4431 the
caret comes 3.2 s ahead as built and 4.5 s ahead stepped. What is left after the handoff is the
projection under-reading things that turn toward her. The flock on 71717 is full red for 102 ticks
(day 8) and 208 ticks (day 11) with every rule's projection 38 to 40 low on average. The man shouting
on day 8 seed 5152 lands 41 against 18.5 at most. The charging dog on day 8 seed 4431 lands 40
against 3.4 as built. **I file that** with (b); it is not a decay question.

**(b) Is the projection's geometry the larger error, and where does it go?** Yes, by size. Stepping
moves a caret by 0 to 14 points. The geometry is off by +35 to +51 on the car accidents (each amber
followed by a rim of 0.0, both probes) and by −17 to −40 on things that converge on her. **It goes to
a separate entry**, with two items:

- the straight-line projection marks wrecks that her route turns away from;
- things that flush or turn toward her land more than projected.

Neither shares this entry's files: those are `event_excitement.gd`'s `_projected_field()` for flocks,
`EventInstance.caret_velocity()` for chargers, and the pulse mean. Neither shares its measure, and
bundling them would leave the entry's failing test without a clean before and after. One caution
for that entry: an amber caret followed by no rim is not by itself an error. The caret is
conditional on her going straight, and the rig's route turns at corners. Whether a wreck's caret
reads as a warning or as noise is a question for a walk, not for the arithmetic.

**(c) Whole landing or gain above the present, and the still case.** Agreed now: **C**, the gain
above the present rate with the stepped decay shared over all that lands, and a still thing beside a
still mother never goes amber (M93). My B is withdrawn.

## What remains disagreed

1. **One clamp rule called from both `Baby` and `ProjectedBar`** (mine), against a second copy held
   by a tolerance test (Fable's).
2. **The fallback "close the entry with the measurement"** (Fable section 1). I would not offer it:
   the failing empty-bar test is a real, if small, disagreement with PLAYTEST-115 7, and the build is
   small. Weak; I will sign either if this is the last difference.
3. **The `last_frame_incoming()` doc** is fixed in this build. I expect no disagreement here; it is
   an omission.
