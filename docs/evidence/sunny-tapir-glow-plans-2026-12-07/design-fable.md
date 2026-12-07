# Amendment to the tutorial's plan, section 5.4 (the glow's line): the Fable planner's design

Amends `docs/todo/2026-12-06-sunny-tapir/plan.md`, section 5.4 and what hangs on it (the facts of 2 and
6.1, pick 14, the build-3 rows of 8 to 11). Everything else in section 5 stands. It does not depend on
fork 14.2 (the glow drawn in the cloud): whichever way the player answers, this is built the same.

Names: the **rim** or **glow** is the halo a thing wears while its noise charges the baby's meter; the
**glow's line** is the one sentence on the HUD's teaching line that says what a rim means; a **thought to
avoid** is a thought whose cloud carries the three sound lines (the cases cross, between, keep away, not
that way); the **route's line** is the walk the probes take, along the tutorial route.

## 1. The facts, measured again

A rim timeline of day 1 on the six seeds, bare, from `tests/probes/curly_puffin_sight.gd` with two print
lines added in a scratch checkout (now removed): `zz_glow_timeline_fable_out.txt` beside this file (`RIM`
is every tick a rim is drawn, `HER` her tile and the bar each half second), the two prints in
`zz_glow_timeline_fable.patch.txt`. The thoughts' up, obsolete and down times are build 2's
(`docs/evidence/sunny-tapir-sight-two-2026-12-07/probe-output.txt`).

1. **The route's line does not cross away from the dog walker.** She walks into him: his rim is drawn from
   6.1 or 6.7 s, 100 px ahead of her, he is 5 px from her at 7.2 or 7.8 s, and the bar climbs from 0 to
   17.4 by 7.9 or 8.5 s. His thought (up at 4.4 or 5.0 s) goes obsolete at 7.3 or 7.9 s because he is
   behind her, not because she crossed.
2. **His rim stays at its floor although the bar climbs 17 points, because of how the halo nets.** A rim's
   strength reads the source's landed points less its share of the decay of the last five seconds
   (`ExcitementSource.net_landed()`), and `Baby._record_decay()` records the nominal walking decay (6 a
   second, 29.5 to 30.6 points in the window) while the bar is empty too. So from a calm bar a source must
   land more than about 30 points in five seconds before its rim leaves the floor (`MIN_MAGNITUDE`, 0.2 of
   the full alpha): the dog walker lands 28.4. This is the cause of "never reaches half strength", not her
   route. **A finding of its own, not build 3's** (section 6).
3. **A walk that does what his thought asks sees no rim on him, or a floor rim for a moment.** His rim
   is first drawn 100 px from her; the far sidewalk's centre line is 128 px across. Not walked by any probe.
4. **The man shouting's rim is drawn on every seed, on either sidewalk, 3.4 to 4.5 s** (16.1 to 18.4 s
   until 19.4 to 22.8 s; seed 4400 passes him 119 px across, the others at 16 px): his field reaches 210 px,
   so no route to the park avoids it. It is first drawn within a second of his thought going up (16.1 to
   17.4 s) and is still drawn 0.7 to 1.6 s after he is nearest.
5. **At the moment any line could be said, the rim is at its floor on all six seeds** (net 0.0 at both
   things). Half strength comes only on three seeds, 1.2 to 1.7 s later, as he falls behind.
6. Day 2 has no rim to teach on: the food cart's is 0.7 s and its thought is a harmless one; the leaf
   blowers' are off her route.

So the signed trigger (a rim at half strength) is said after the pass or never, and for a player who walks
well, never at all: the stronger the play, the fainter the glow. A trigger on strength is a lesson that
needs the failure first (inbox #2045 in teal-gecko).

## 2. The decision

**The glow's line is the legend of a cue, said the first time the cue is on screen on a thing the game has
just named as loud, at any strength.** Avoiding is taught by the thought at first sight (built); the line
only ties the rim to that noise (inbox #2041 in dappled-hawk). It needs a rim on screen, not a cost.

**When (replaces 5.4's "When").** Once a run, the first time all three hold:

1. a thought to avoid is up and its fade has not begun;
2. the thing it is about has a rim drawn, at any strength;
3. that thought's words have stood `WORDS_FIRST_SECONDS` (2.0), **or** the thought has become obsolete
   (she has done what it asks, or the thing is behind her), whichever is first: the line never takes the
   place of words that still ask something of her and have not been readable.

Then the line takes the line of text from her words and the cloud stays, as signed: the cloud, the rim and
the line name one thing. Nothing else raises it: no rim on a thing no standing thought names, no harmless
thought's thing (the food cart), no strength threshold. The signed second way in (a rim at half strength
while no thought stands) is dropped: it is the after-the-failure path, and it is what made `ExcitementHalo`
need the view.

**What it says.** "A glow means its noise is reaching her." (draft), in place of "The glow shows what's too
loud for her.": at the moment it is said the bar is not climbing on any seed, so "too loud" is untrue then,
while "reaching her" is exactly what a drawn rim means (the source charges above 1.0 a second where she
stands, `ExcitementHalo.CONTRIBUTION_FLOOR`). "Loud" and "cross" stay the thought's own words.

**How long (as signed, one addition).** `GLOW_LINE_SECONDS` (3.0), whatever the rim and the thought then
do; a newly put up thought that asks a move (ranks 1 to 5 of 5.1) takes the line and ends it. Added: when
the line ends and the thought it covered still stands, her words show again; a glow's line cut before it
stood 1.0 s is not counted and is said at the next chance.

**Where that lands on day 1** (from the timeline; the second walk is predicted, since no probe crosses):

| Walk | Said at | Thing | Her words stood | Rim drawn under the line | He is nearest |
|---|---|---|---|---|---|
| The route's line (she walks into the dog walker), all six seeds | 6.4 or 7.0 s | the dog walker, 76 px ahead | 2.0 s | 1.7 s, then its 0.8 s fade | 0.8 s later |
| She crosses as his thought asks: 4400, 71717, 5165, 4431 | 18.1, 18.5, 18.5, 19.4 s | the man shouting, 70 to 180 px away | 2.0 s | 1.9, 2.2, 2.2, 3.0 s | 0.6 to 1.9 s later |
| The same: 5152, 71808 (his thought is obsolete first, at 18.5 and 17.9 s) | 18.5, 17.9 s | the man shouting, 18 px, just passed | 1.7, 1.3 s | 1.6, 1.6 s | 0.1 s before |

Six seeds of six on either walk, against three of six and none. The way-to-the-park thought (21.1 to
23.1 s) goes up after the line has ended on every seed.

**Why day 1 and the man shouting, not day 2.** He is the one thing of both days whose rim no sidewalk of his street avoids
and whose thought stands while it is drawn; the note that asked for the lesson is about him and the dog
walker (inbox #2041 in dappled-hawk); day 2 has no rim that lasts a second on her route.

## 3. What it costs in alert fatigue

- One sentence for three seconds, once a run, on every seed instead of half. It takes the one line of
  text; it never adds a second (inbox #2040 in dappled-hawk).
- **The man shouting's words pay for it**: "Loud in bursts. Let's pass between them." is read for 2.0 s
  (1.3 and 1.7 s on the two seeds where he is already past) instead of until he is behind her, and his
  thought is once a run. The cloud stands throughout. This is the real cost; fork B is the dial.
- The busiest stretch of day 1 becomes 16 to 22 s: his words, the glow's line, then the park's thought
  with no line overlapping. A player who walked into the dog walker has the line at 6.4 to 7.0 s instead
  and nothing added at the man shouting.
- No new mark on screen. The rim is the one already drawn.

## 4. Forks that do not block, each with the pick

- **A. The trigger.** *Pick:* any drawn rim on the thing a standing thought to avoid is about. *Instead of*
  half strength (signed; after the pass on three seeds, never for a good walk), or the first rim on any
  thing (on seed 71808 that is a leaf blower 176 px away for 0.6 s that no thought has named).
- **B. Words first.** *Pick:* 2.0 s or the thought obsolete. *Instead of* 1.0 s (`HintWatch.STAND_SECONDS`):
  the line would then come before he is nearest on all six seeds (17.1 to 18.4 s) with 1.9 to 3.0 s of rim
  under it, but his words would be read for one second in the whole run.
- **C. The fallback for a strong rim with no thought standing.** *Pick:* dropped. Later days put up
  thoughts to avoid for other rows, each a new chance, so a run that misses the line on day 1 still gets it.
- **D. The sentence.** *Pick:* "A glow means its noise is reaching her." Every line is a draft (pick 4).
- **E. Her words return after the line** if their thought still stands. *Pick:* yes.

**One fork for the player, which build 3 does not wait for.** At the line's first frame the rim is at its
floor (0.15 alpha, pale) on every seed, so the line may point at a glow too faint to find. *Proposed:*
while the glow's line stands, the rim of its thing is drawn at no less than half strength, in the colour
its net gives; no rim is lit that is not already drawn. *It collides with* the player's rule that the
rim's transparency reads only what was received (the halo's 2026-09-08 words, quoted in
`excitement_halo.gd`), so it is asked, not built: build 3's pull request carries a still of the line's
first frame at the dog walker and at the man shouting, and the question goes on the board with those
pictures. *Yes costs* ten lines in `excitement_halo.gd` and one bus signal; *no costs* the risk above.
*Pick:* yes. If fork 14.2 is answered yes, the cloud shows the glow at full strength and this matters less.

## 5. What build 3 builds, where it differs from the signed sections 8 to 11

Files (section 11, build 3): `src/ui/hud_lines.gd` (new), `src/ui/hud.gd`, `src/ui/excitement_halo.gd`,
`src/ui/texts.gd`, `src/autoload/event_bus.gd`, `src/player/hints/hint_watch.gd`,
`src/player/hints/way_to_park_watcher.gd`; their suites; `docs/EVENTS.md`, the cues skill; the plan's own
sections 2, 5.4, 6.1, 9, 10 and pick 14, and the stale sentence in 14.2 (a rim "53 px from her ... for
0.4 s on all six seeds" is no longer measured).

- `EventBus.rim_drawn(thing: int, drawn: bool)` replaces the signed `clear_rim_lit(lit, thing)`:
  `ExcitementHalo` says it when a source's rim goes from told zero to told above zero, and back. `thing` is
  the instance id of the source's body, the same id `thought_put_up` carries. No view test and no
  `CLEAR_SHARE` in the halo.
- `EventBus.thought_obsolete()`: `HintWatch` says it once when a standing bubble's test starts to hold
  (rule 2 of 4.1), beside the run-log line it already writes.
- `HudLines` holds, for the standing thought, its case, its thing, how long its words have stood, whether
  it is obsolete and whether its fade has begun, and the set of things with a rim drawn; it decides the
  glow's line from those alone. Whether a case is one to avoid is `SeenCase.to_avoid()`'s answer.
- `Texts.GLOW_LESSON`; `HudLines.WORDS_FIRST_SECONDS` (2.0), `GLOW_LINE_SECONDS` (3.0).

Tests (section 9, the glow's part):

- `tests/test_hud_lines.gd`: the line goes up for a drawn rim on the standing thought-to-avoid's thing
  once its words have stood 2.0 s; earlier when the thought is obsolete; not before either; not once the
  fade has begun; not for a rim on another thing; not for a harmless thought's thing; not with no thought;
  once a run; a line cut before 1.0 s is said again; it stands 3.0 s when the rim goes out or the thought
  comes down; a new thought that asks a move ends it; her words return when it ends and the thought stands.
- `tests/test_halo.gd`: `rim_drawn` when a source is first told above zero and when told zero, with its
  body's id; never twice for one change.
- `tests/test_hint_watch.gd`: `thought_obsolete` once when the test starts to hold.
- `tests/test_hud.gd`, `tests/test_texts_catalogue.gd`: the new line fits and is warmed.

Numbers to measure (section 10, "after build 3"), by extending `tests/probes/sunny_tapir_sight_two.gd`
with the real `HudLines` and the halo's own selection (`ExcitementHalo._select_sources()`), days 1 and 2,
six seeds, bare and with the crowd:

- **Two walks of day 1**: the route's line, and a walk that crosses at the junction's crosswalk when the
  dog walker's thought goes up, walks the far sidewalk of his street and rejoins the line.
- Per walk: when the glow's line goes up, on which thing, how long her words had stood and whether the
  2.0 s or the obsolete thought let it; the seconds that thing's rim is drawn under the line and its
  strength at the first frame; how far the thing is and whether it is before or after nearest; on the
  crossing walk, the seconds the dog walker's rim is drawn at all.
- **Held:** the line on six seeds of six on both walks of day 1; at least 1.0 s of drawn rim under it;
  never for a harmless thought's thing; never two lines of text in one frame; the longest unbroken stretch
  of text on each walk, reported.
- **By a person:** whether the floor rim is found under the line (the two stills above); whether 2.0 s of
  the man shouting's words is read.

## 6. Found on the way, for the orchestrator to file

**The rim understates the first rise from a calm bar.** The halo's class doc says the nets sum to the
bar's own rise; with the decay window filled at the nominal rate while the bar is empty, the dog walker
lifts the bar 17.4 points and his rim never leaves its floor (the `RIM ... dog_walker` lines: landed 28.4,
decay 30.6, net 0.0, bar 17.4). Counting only the decay the bar actually took would make that rim solid
and the man shouting's read about 0.4 to 1.0 of full strength on the six seeds, going by the bar's rise. It changes what every rim shows on every day and
has its own records (the halo's net, PLAYTEST-112 2), so it is its own entry and nothing here waits for it.
