# Critique of the Opus plan, by the Fable planner

Read whole: `plan-opus.md`, `probe-opus/summary.txt`, `perfect-forward.txt`, `peak-summary.txt`,
`prototype.patch.txt`, and the raw files through my own readers. To check it I rebuilt the prototype's
arithmetic outside `src/` (`probe-fable/gentle_tapir_peak.gd`, output `probe-fable/peak-raw.txt`,
`probe-fable/analyze-peak.js`, `probe-fable/peak-analysis.txt`; run in a detached checkout, since
removed). At the rig's own conditions it reproduces `peak-summary.txt`'s P3 column exactly (tops 51.4,
49.6, 50.5, 39.2, 42.0, 43.7, 42.8, 42.1, 42.2, the same first ambers), so the figures below are the
Opus mechanism's, varied only in what the rig holds fixed: the bar she starts with and the ground's
decay.

We agree on the cue (the amber caret, hollow through his hand), on what is rejected (the mark over
her head, the doubled red caret, a longer hand, a changed catch), on no caret from the stop on, and on
the diagnosis: the stop, netted as the caret nets today, never reaches amber.

## Where Opus is right, and what I change in my plan

1. **No stop is projected while she is held at a door** (`WhereSheIs.is_held_at_a_door()`):
   `EventOfficer` waits outside a hold, and my rule missed it. Adopted.
2. **`perfect-forward.txt` is the better proof of the diagnosis**: even the landing that really
   happened, read forward, reaches 40 before the stop in 3 of 9. Mine showed it only for the
   projection. Adopted as the reason.
3. **The fifteen extra officer walks** (three distances of away, running away, toward, standing,
   running across) are a better set than my six. Adopted, plus my asleep walk.
4. **Its number follows the rim's top more closely than my flat 40**: 3.4 points apart on average
   over the nine walks against my 7.5 (4.0 against 6.2 from a bar of 30). Conceded: if the caret's
   number is what is judged, Opus's is closer.
5. **A fear of mine about it is refuted by my own probe**: I expected its caret to fail from a bar
   that is not calm. It does not: the peaks are identical from a bar of 0, 30 and 60, because his
   projected approach lands faster than the walking decay at every sample.
6. **My plan has a limit I did not measure, found here**: on ground that gives back faster, from a
   bar that is not calm, my amber caret is followed by a rim under 30 (table below, last column).
   My "amber, rim never 30: 0" holds on the rig's ordinary ground only. I keep the rule and state
   the limit; see "What remains disagreed".

## Where it is wrong, with evidence

**1. The design's arithmetic is not the arithmetic that was measured, and each of the two fails
something.** The design says the caret is the peak of "its own arrival above what lands now (the
same gain the net counts today)" less its share of each sample's decay. The prototype
(`prototype.patch.txt`, the probe's `running += arriving2 - back2`) sums everything that arrives,
with nothing taken off for what lands now.

- *Built as the text says* (arrival above his present rate, the sample's decay against it): amber
  before the stop in **3 of the 9** walks, for 7, 1 and 2 ticks, tops 34.5 to 45.3. "8 of 9" is not
  a result of the design as written.
- *Built as the prototype sums*: the caret stays up on a thing already landing on her with nothing
  about to change, which the caret's rule excludes (`EventLook._wants_a_mark()`'s docstring and the
  cues skill's `references/halo-and-projection.md`: such a thing "has no gain and no caret, and its
  rim reports it"). Opus's own `raw-all0.txt` shows it: **53 ticks in 2 flock walks and 45 ticks in
  3 wreck walks** have the peak at 40 or more where today's net is under 40, for example
  `flock|off0` at 6.85 s (gain 0, already charged 23.5 a second, peak 46.8) and `wreck|x0` at
  6.70 s (gain 0, 15.7 a second, peak 64.1). `peak-summary.txt` compares only the first caret and
  the caret-before-rim counts, which cannot see a caret that stays.

So "the peak changes no other row" is true of when a caret first goes up and false of how long it
stays, under the one arithmetic that gives 8 of 9.

**2. "8 of 9" is a property of the rig's 6 points a second, not of the mechanism.** His stop alone
raises the bar by 35.3 to 35.6 on an ordinary street, so the last 4 to 5 points to the line come
from his projected approach, and six of the nine tops sit at 39.2 to 43.7. The decay is her walking
decay times the ground's multiplier (`Baby.decay_rate()`; `City`: 0.02 on a main road, 1.5 in a
precinct, 2.0 on calm ground). The nine walks from a calm bar:

| Ground (decay) | Opus: amber before the stop | The bar's rise over his stop | Top rim; walks at 40 | Full-red rim with no Opus caret | Mine: amber in 9; rim then under 30, calm bar / bar of 30 |
|---|---|---|---|---|---|
| main road (0.12/s) | 9 of 9 | +41.1 to +41.4 | 46.4 to 82.3; 9 | 0 | 0 / 0 |
| ordinary street (6/s) | 8 of 9 | +35.3 to +35.6 | 37.4 to 59.4; 7 | 0 | 0 / 0 |
| precinct (9/s) | **3 of 9** | +32.5 to +32.9 | 34.1 to 48.4; 4 | **1** (`ahead80|side144`: rim 42.0, top 37.3) | 0 / 3 (27.7, 27.9, 28.8) |
| calm ground (12/s) | **0 of 9** | +29.9 to +30.3 | 30.8 to 37.6; 0 | 0 | 0 / 9 (21.5 to 27.5) |

On calm ground, where the game tells her to walk, he lands 30 points in a second with no caret in
any walk, and in a precinct the entry's own failing case comes back once. From a bar of 60 on an
ordinary street his stop takes the bar to the cap in 4 of the 9 walks, and the walk Opus leaves
without a caret (`ahead80|side48`) goes from 58.5 to 93.9. The plan measures none of this: its rig
holds one decay and a calm bar.

**3. The global half is not measured where it changes things, and the plan leaves that decision to
the build.** The 179 walks are one source at a time from a calm bar, with the peak worked out in the
probe, not through the proposed per-sample `set_expected_horizon()`. Sharing each sample's decay by
that sample's arrivals changes every caret in a frame with two sources even at the horizon's end, so
"the peak is never under today's net" is not established, and the lilac-hare record's "no caret is
ever lost" would have to be shown again. The tutorial rig's 22 walks are the gate and are not run;
"if it shows a new amber followed by a rim under 30 the build falls back to stop-only" hands the
builder a fork between two designs, and stop-only inherits point 1.

**4. Pure pursuit is a course model, and the record's reopen line is not met.** The catch time
`(r0 − reach)(s + u·cosθ)/(s² − u²)` is the length of his curved course turned into seconds: the
entry says the build "does not add a course model", and the record tall-otter says none is built
before the board is asked. The 56.9 the plan cites as meeting the record's reopen line is the stop
missing from the projection, not a course error, and the entry was written with that number in
hand. It is also not exact on open ground: at his first tick it says 1.37 to 4.08 s where he stops
her at 1.20 to 3.75 s, late by 0.07 to 0.43 s in the nine walks (standing: within 0.04 s).

**5. Smaller.** "No stop when she is as fast as him" leaves out a runner coming at him, whom he does
stop (my `run|toward`: stopped at 1.00 s, rim 34.3). The plan does not say her sensitivity scales
his series (point d). It touches `baby.gd`, `excitement_halo.gd`, the source's told horizon and its
callers, against two files.

## The four weighings

**(a) The two mechanisms.**
- *Which changes less elsewhere*: mine changes nothing for any source without a stop, by
  construction (the larger of today's net and 0). Opus changes what every caret reads in every
  frame, and under the arithmetic that works keeps carets up on things she is already inside.
- *Which matches the rim better*: Opus, as a number (3.4 against 7.5), and it follows the rim down
  on fast ground where mine does not. As a warning before the hit, mine: 9 of 9 on every ground,
  against 9, 8, 3 and 0.
- *The 179 straight walks*: mine, identical by construction outside the officer. Opus, measured
  identical for first carets, and 98 further amber ticks in 5 flock and wreck walks under the
  prototype's sum.
- *The tutorial rig's 22 walks*: mine, identical by construction (no row there has a stop). Opus,
  not measured.

**(b) The catch-time test.** Pure pursuit and the closing rate both count her movement, which is
PLAYTEST-115 7's reading; her held still does not, and would be stated to the player as a reading.
Pure pursuit is the most exact about when and is the one that needs the board (point 4). The closing
rate needs no board: it is the test the mark over her head already makes, over 5 s. It says only
whether, which is all my mechanism asks; Opus's needs a when, because it writes the stop into the
series. Opus's own fallback (her held still, never while she is as fast as him) also counts her
movement and needs no board; I would sign either that or the closing rate.

**(c) "No course model".** My plan does not break it: it holds the present closing rate, as the
projection holds present velocities. Opus's pick breaks its letter; its fallback does not.

**(d) Asleep, and after the stop.** We end in the same place. Asleep, mine reads 22 and shows no
caret, and the rim tops at 22.2 (measured). Opus's arithmetic gives no caret too if her sensitivity
scales his series, which the plan should say. After the stop neither shows a caret. Opus empties his
projection from the stop on, which takes what is left of the stop out of what other carets share for
that second; mine leaves his field's projection as built. Either is fine.

## What remains disagreed

1. **Is he careted whenever he is about to stop her, or only where the arithmetic reaches 40?**
   Mine is the first: his stop is a catch, the one catch in the game with no cue of its own, and it
   is counted whole. Its price is an amber caret followed by a rim under 30 on fast ground from a
   raised bar, while the bar itself jumps 30. Opus is the second: truer to "the halo roughly matches
   it", at the price of no warning on calm ground and in most precinct walks. This is the real fork,
   and neither side overturns the player's words; it does not block.
2. **The peak for every caret.** I would not build it in this entry: no agreed arithmetic, no run
   of the tutorial rig, no measure in a frame with two sources, and nothing but this man asking for
   it. It is worth an entry of its own as the planners' proposal.
3. **The catch test**, only if the joint plan keeps a mechanism that needs a time.
