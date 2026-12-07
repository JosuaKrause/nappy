# Critique of the Opus planner's amendment (`plan-opus.md`), by the Fable planner

Read whole, with `glow-ticks-opus.txt`, against the code, build 2's probe output
(`docs/evidence/sunny-tapir-sight-two-2026-12-07/probe-output.txt`) and a second rerun of
`tests/probes/curly_puffin_sight.gd` in a scratch checkout (removed): `zz_glow_critique_fable_out.txt`
beside this file. Its `RIM2` lines add, to each tick a rim is drawn, the thing's instance id, whether its
drawn box is wholly in view, and what the rim's strength would be if the net were the bar's own rise over
the window (the bar now less the bar five seconds ago, shared by what each source landed); the two prints
are `zz_glow_critique_fable.patch.txt`.

Names: the **rim** or **glow** is the halo a thing wears while its noise charges the baby's meter; the
**glow line** is the one sentence that says what it means; a **thought to avoid** is a thought whose cloud
carries the sound lines; the **route's line** is the walk the probes take; the **crossing walk** is the
walk of a player who crosses when the dog walker's thought asks, which no probe walks yet.

## 1. Where the two plans already agree

The same measurement and the same reading of it: the route's line walks into the dog walker, the bar
climbs to 17.4 and his rim stays at its floor; a trigger on a strong rim speaks after the harm. The same
core rule: the line is raised by any drawn rim on a thing a thought to avoid has named, after her words
about it have stood 2.0 s, standing 3.0 s, on day 1. The same drop of the signed "rim at half strength
with no thought standing". The same finding filed apart (the halo's net from a calm bar).

## 2. Where it is right and I change my plan

1. **The second half for the cross case.** "That's why we cross." after the glow sentence answers the
   other half of inbox #2041 in dappled-hawk at the one thing where crossing is the answer, and saying it
   under *between* would contradict that thought. I take two texts by case. I also take "That glow" over
   my "A glow means": the line is said while the rim is on screen, and pointing at it is the lesson.
2. **A lost attempt gives the line back.** A retried day says every thought again, so the legend goes
   with them. I held "once a run, never back". I keep one objection to the mechanism (3.5).
3. **A third walk in build 3's probe**, passing the man shouting on the far side, and reporting any
   thought that wants the line during its three seconds. My plan had only seed 4400's own far pass.
4. **Its cost reading of the route's line is right**: there the line falls at 6.4 to 10.0 s, the walk's
   emptiest stretch.

## 3. Where it is wrong, with the evidence

1. **Both plans let a far leaf blower spend the line on the crossing walk, on two seeds of six.** A
   *not that way* thought is a thought to avoid, and its thing can wear a floor rim as she passes the
   mouth of its street. Seed 5152: the leaf blower whose thought goes up at 10.9 s (build 2's
   `walk_wide/not_that_way/leaf_blower`) is the one whose rim is drawn 13.2 to 13.7 s, 176 to 182 px from
   her, at 1.2 a second (`RIM2 ... leaf_blower #1512013045710`; its `SEEN` line has it nearest at 176 px,
   the first blower never comes nearer than 240 px). Seed 71717: thought at 10.9 s, rim 11.5 to 13.8 s,
   112 px at nearest, 6.4 a second. On the route's line the dog walker has already spent the line; on the
   crossing walk he has not, so the line would be said at 13.2 s and 12.9 s at a blower across a
   junction, with 0.6 and 0.9 s of floor rim under it, and never at the man shouting. The Opus table's
   "all six" at the man shouting, and my "six of six", are then four of six. **Fix for both:** only the
   cases whose thing she passes on her way raise the line: cross, between and keep away, which is what
   `SeenCase.ends_behind_her()` already answers. By its own definition a *not that way* thing does not
   reach her route.
2. **"Whether that thought still stands or not" buys a flicker and costs the halo a view.** With no
   cloud standing, the rule needs "wholly in view" to know the thing is on screen, so `ExcitementHalo`,
   which holds no `VisibleView` today, has to be handed one. What it buys on day 1 is the crossing
   walker's brush with the dog walker: his rim is first drawn 100 px from her and the far sidewalk's
   centre line is 128 px across, so the most it can be is a moment of floor rim seen from the lane
   nearest the road, with his cloud already down, and the once-a-run line is said over it for three seconds. Not
   measured; the rule invites it. With the thought required to stand, the thing passed the sight rule
   when the thought went up, and no view test is needed anywhere.
3. **The view test also moves a time in its own table.** On seed 4431 the man shouting's box is not
   wholly in view until 19.9 s (`RIM2 ... homeless_yeller #2780974558349`: `whole false` from 18.4 to
   19.8 s; his thought went up at 17.4 s by the half-second fallback). Under the Opus rule the line is at
   19.9 s there, not 19.4 s.
4. **Its cost section counts only the walk that ignores the thought.** "The line replaces the dog
   walker's words ... instead of the man shouting's" is true of the route's line. On the crossing walk,
   the walk the game asks for, it replaces the man shouting's words, as its own section 4 says. And
   there its rule is late on two seeds: his thought is obsolete at 18.5 s (5152) and 17.9 s (71808) and
   down at 19.6 and 19.0 s (build 2's `OBSOLETE` and `DOWN` lines), so words plus 2.0 s lands at 18.8
   and 18.6 s, on 71808 as the cloud's fade begins, with 1.2 and 0.8 s of rim left (it ends at 20.0 and
   19.4 s). Letting an obsolete thought release its words at once gives 18.5 and 17.9 s and 1.6 s of rim
   on both. That needs one bus signal, `thought_obsolete`, which `HintWatch` can say where it already
   writes the run log's "obsolete after N s".
5. **The ledger is not where the count belongs.** "The builder puts the count where the view can ask
   it" leaves the design open. `HintLedger` counts watcher hints by id for `HintWatch`; the HUD already
   keeps its own once-a-run lessons and gives one back on a lost day (`_taught_pause`, `_taught_run` in
   `src/ui/hud.gd`). The glow line is a lesson of that kind: a HUD flag, given back the same way.
6. **A line cut at once is spent.** A thought that asks a move ends the glow line (both plans). Nothing
   in the Opus plan gives the line back when that happens within a fraction of a second. Mine: a line
   that stood less than 1.0 s is not counted, as a bubble's show is not (`COUNTED_AFTER_SECONDS`).
7. **"After the failure, by construction" is true for a deeper reason than the one given.** Section 1
   blames the 30 points of counted decay. Section 4 below shows it holds with that fixed.

## 4. If the halo's net is fixed first

Asked by the coordinator: with the defect fixed in its own entry before build 3, is the rim strong
exactly when noise reaches her, and does that move the line or remove the "lift the rim" fork?

**What the rim would read**, taking the net as the bar's own rise (the `strength then` figures), on the
route's line:

| Thing | Rim first drawn | Half strength, as built | Half strength, by the bar's rise | Top, by the bar's rise |
|---|---|---|---|---|
| The dog walker, all six seeds | 6.1 or 6.7 s, 100 px ahead | never (0.20 throughout) | 7.1 or 7.7 s, 17 px before he is beside her | 1.0 |
| The man shouting: 4400, 71717, 5165, 71808 | 16.1 to 16.9 s | never, 19.8, 19.7 s, never | 18.3, 18.6, 18.5, 18.4 s | 0.92, 1.0, 1.0, 0.55 |
| The man shouting: 4431 | 18.4 s | 21.1 s | 20.3 s | 1.0 |
| The man shouting: 5152 (she meets him at the trough of his shout) | 16.7 s | never | never | 0.37 |

1. **No: it is strong when the bar has risen, not when the noise arrives.** A drawn rim means the noise
   reaches her now; its strength is what that noise has already cost. Fixed, half strength comes 1.0 s
   after the dog walker's rim is first drawn and 1.6 to 2.3 s after the man shouting's, each time after
   about 3.75 points have landed. And on a walk that costs her nothing (she crosses; she meets him at the
   trough, seed 5152) it never comes, fixed or not. That is the rim doing its job (PLAYTEST-112 2), and it
   is why no strength can be the trigger.
2. **So the fix does not move the line.** The rule reads "drawn", never strength. A half-strength
   trigger on the fixed rim would speak at 7.1 or 7.7 s on the route's line, 0.7 s after the any-rim
   rule and a tenth of a second before he is beside her, on five seeds of six at the man shouting, and
   never for the player who walks well.
3. **It does remove my "lift" fork, and I withdraw it if the fix goes first.** Under the line the fixed
   rim is at half strength or more for 1.0 of its 1.7 s at the dog walker on all six seeds, and for 1.1
   to 2.2 s at the man shouting on five (first frame 0.23 to 0.50 instead of 0.20). Where she has paid
   anything the rim shows itself within a second. Where she has paid nothing it stays at its floor, and
   lifting it there would say more than was received, which is the thing the player ruled out for this
   cue. What is left is one by-eye question, whether a floor rim under the line is found on a clean
   pass; if it is not, the answer is fork 14.2 (the glow drawn in the cloud) or the floor itself, not a
   lift for one line.
4. **Order.** Build 3 does not need the fix, but its stills are judged once if the fix is in first, and
   twice if not. I would build the fix first. Its entry should check the caret's projection in the same
   pass, since the two are meant to agree roughly (PLAYTEST-115 7).

## 5. What remains disagreed

1. **Standing thought, or any thing thought about this run** (3.2, 3.3). Mine: standing, no view test.
2. **The obsolete release** (3.4). Mine: words stood 2.0 s or the thought obsolete, with the one signal.
3. **Where the once-a-run count lives** (3.5), and **the cut line not counted** (3.6).

Not disagreed, but new to both plans and to be written into the joint one: *not that way* raises no glow
line (3.1).

## 6. The joint plan, one line per difference, as I would write it

- Raised by: a drawn rim, any strength, on the thing of the **standing** thought whose case is cross,
  between or keep away.
- Released when: her words about it have stood 2.0 s, or that thought is obsolete, and its fade has not
  begun.
- Says: "That glow is its noise reaching her. That's why we cross." for cross; "That glow is its noise
  reaching her." otherwise (drafts; the long one has to fit the label).
- Stands 3.0 s; a new thought that asks a move ends it; cut before 1.0 s it is not counted; her words
  return if their thought still stands.
- Counted by the HUD, given back on a lost attempt, not said once the control lessons are learned.
- The halo says `rim_drawn(thing, drawn)` and nothing about the view; `HintWatch` says `thought_obsolete`.
- No lift of the rim. The halo's net is its own entry, built first if the orchestrator can order it so.
- Build 3's probe walks three walks a seed (the route's line, the crossing walk, the far side of the man
  shouting) and holds the line on six seeds of six on each, with the thing and the seconds of rim under it.
