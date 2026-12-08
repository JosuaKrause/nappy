# Critique of Fable's design (fluffy-wombat, the glow line has no moment on a crossing walk), by the Opus planner

I read `design-fable.md` whole and its `probe-fable/` files (the per-instance sorts, the dawn's slot prints, the
count-key sweeps, the seed 28 and seed 63 runs and sheets) against the code at `15a22b815` and my own probe outputs.

## 1. Where Fable is right and my plan changes

**The cause of the spent thought is the count key, not a misjudged lesson man. My plan's section 2.B is wrong.**
Fable's `ZZSORT` prints give each man shouting by instance. On seed 63, route's line, the man sorted *not that way*
is instance 1203798815699, standing at tile (112, 98), 352 px from her way and 10 px from the street straight on,
which his field reaches at 20 a second. Lesson (6)'s man is another instance, 1196316181538, placed by the dawn at
(98, 118). He sorts *between* and then *keep away* and gets no thought. The 28 runs of the 14 seeds in
`sorts-14-seeds-his-thought-spent-earlier.txt` show the same thing: the *not that way* man and the lesson's man are
different instances on every seed but two. The two are seeds 67 and 1079, where one pacing man is first *not that
way* and later *keep away* (on 67 he is a stray, not the lesson's man; he walked toward her route after the thought
was said). My flip count (`flips-1-150.txt`, 33 of 300 walks, 13 of them said) was keyed by **row**, so it joined
two different things of one row into one "flip". It does not show a false thought, and **my fix (*not that way* waits
while the route ahead comes within reach) would change almost none of the 42**: on seed 63 the route ahead never comes
within his 210 px (the route runs at x 3152 to 3296, he paces at x 3600), so he stays *not that way*, correctly, and
the lesson's man stays silent. My stills caption for seed 63 ("about the very man the route walks her to") names the
wrong man; the cloud's man is the off-route one.

So I withdraw my build and take Fable's **A**: `SeenThingWatcher.counted_as()` counts a *not that way* thought under
`walk_wide/not_that_way/<row>`, once a run, and the passing cases keep `walk_wide/<row>`. I checked that it cannot
give one man two thoughts: `SeenThings` marks a thing spoken for by its instance (`_spent[thing.id()]`,
`seen_things.gd:111`), and a spoken-for thing is offered no more this walk, so the key change only frees the row for
**another** thing of it.

**The numbers to use are Fable's**: 29 seeds with no lesson (6) man (calm rule 22, the route's-line rule 7, from the
dawn's own refusals), not my 31 (mine counted seeds with no man-shouting thought on the route's line, which also
counts a man who stands but is not sighted). And 42 goes to 30, measured, against my predicted 31, which was a
coincidence of a wrong mechanism.

**Fable's reading of what 42 of 450 measures is right and belongs in the record**: it is a share of seeds for a
player who crosses within the 2 s before the cross text, not a share of players.

## 2. Where Fable is wrong or short, with evidence

- **Section 1's in-play seed 28 does not show the probe's crossing walk**, which Fable says itself. In its run log the
  "sidewalk is blocked" thought (`cross_street`, show 1) goes up **before** the dog walker's cross thought (11.85 s
  against 12.93 s in its `ZZTHOUGHT` lines). The probe's walks have it after (8.5 to 11 s, after the dog walker's at
  4.4 to 5.0 s). What it proves is only that the man shouting is not stood and no line comes, which seed 8 shows too
  (my run log and still).
- **Section 8, the side finding, names the wrong thing as the cause.** On my verbose seed 8 crossing walk, the
  "sidewalk is blocked" thought goes up at 8.5 s while the probe's `VAN` line has a van 216 px ahead asking for it,
  and the market stall is first sighted at 9.6 s, 360 px away. So on the probe's walks the thought is not, or not
  always, about lesson (2)'s stall. On seed 28 in play it is about the stall only because the replay crossed early.
  Before the 372 are called a defect, the probe has to say which body asks on each walk (section 4, d).
- **Section 3.C says the later days "cannot be measured"** because days 3 and on have no tutorial route for the probe
  to walk. A probe can walk a later day the way `grassy_beaver_dog_walkers.gd` walks day 1, to the day's first area
  along its route tree. That is the entry's way 1. The run-log line is a different instrument: it reads played runs,
  so its number depends on someone playing.
- **The thought count is reported for 150 seeds of each walk.** Fable already asks the builder for all 450. I add the
  per-row split of the added thoughts (Fable gives it for 1 to 150: 7 lesson men, 5 leaf blowers, 2 reverse order),
  so the review can see that the gain is mostly the lesson.

## 3. The coordinator's questions

**(a) The two fixes.** They are one symptom seen twice, and Fable saw its cause. Mine read the row-keyed pattern as a
misjudged sort. The per-instance prints show the sort was right (the man off the route is on the street straight on,
which the route turns away from), and the count key spent the lesson's thought. **Only Fable's belongs.** What each
costs in thoughts said:

- Fable's adds at most one thought a walk: +5 on 150 route's-line walks and +9 on 150 crossing walks, 7 of the 14
  being lesson (6)'s man, who is owed his thought by the lesson.
- Mine removes a *not that way* thought only where the same instance later comes within the route's reach (67 and
  1079 in Fable's sample). That is too rare to build, and when the man walked toward her route after the thought, the
  thought was true when said.

No order question is left: one build.

**(b) The unplaced man shouting (29 of 450).** Both of us leave it to the player, as one more cost on the open review
item `docs/review/2026-10-24-grassy-beaver-calm-newt.md` (the day 1 lessons run, which already holds the choice
between the man shouting on lesson (5)'s crossing and the man shouting on almost no day). The context to add there,
in the item's own words, with nothing to re-ask:

- On 29 of 450 game seeds (1 to 150 and 1000 to 1299), lesson (6)'s man shouting is not placed: the rule that nothing
  makes noise onto a park she has not used refuses his tiles on 22, and the rule that keeps her line free of cost at
  the junction on 7. On those days the walk to the park has no timing lesson.
- For a player who crosses when the dog walker's thought says so, those are most of the days with no glow line on
  day 1 ("A glow means its noise is reaching her."). The line then waits for a later day's passing thought with a
  rim, and the later-days number, once measured, goes beside it.
- The measured alternatives stay those of the record grassy-beaver-golden-puffin. Nothing new is asked.

**(c) The run-log line for the glow line.** It is a sound entry under the telemetry rules: it answers a question open
in the queue (this entry's later days), it is not derivable from the seed, it rolls nothing, and it reuses the `cue`
kind. **Not in A's pull request**, for three reasons. A is verified by the probe, not by the log. No view-layer class
holds a `RunTrace` today (`src/ui` has none; `HintWatch` is simulation and is `equip()`ped with one), so who
writes it is a **designing-classes** question. And one item per commit keeps the review of the count key clean. My
pick: a second item of this entry, where `HudLines` reports the line on `EventBus` (it already hears the bus) and the
run log's writer notes it, rather than a `RunTrace` handed into the view. Fable's fork 3 picks the trace. That stays
disagreed in the form, agreed that it is wanted.

**(d) The side finding** (the "sidewalk is blocked" thought 3 to 6 s after the dog walker's on 372 of 450 crossing
walks). **Real as a measurement, not yet shown to be a defect**, and not this build. On the probe's walk the asking
body is not established (a van on seed 8, the stall only in the diverged seed 28 replay). If it is lesson (4)'s
delivery van, whose sidewalk the crossing walker now walks toward, then the thought is that lesson's own move and
correct. If it is lesson (2)'s stall, the cross thought sends her into a wall. **An entry: yes**, filed as an
investigation ("after crossing for the dog walker, the sidewalk-is-blocked thought follows on most crossing walks:
which body, and does it send her back"), with the probe printing the asking body's row per walk. Proposed, not asked
for. Fable's sheet goes with it only as the in-play case of the stall, labeled as a replay that left the probe's path.

## 4. What remains disagreed

1. **C's writer**: a `RunTrace` in `HudLines` (Fable) or a bus signal written by the run log's side (mine), and
   whether C ships with A (Fable) or as its own item (mine).
2. **The side finding's wording**: Fable names the market stall, and I ask for the body to be measured first.

Everything else in Fable's design (A, its tests, its numbers, B to the review item, the forks 1, 2 and 4, section 7's
list of what would overturn the player's words) I sign.
