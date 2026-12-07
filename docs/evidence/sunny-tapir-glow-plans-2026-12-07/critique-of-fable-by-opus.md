# Critique of the Fable planner's design (amend-glow-line), by the Opus planner

Read whole against my `plan-opus.md`, Fable's `zz_glow_timeline_fable_out.txt` (the `RIM` and `HER` lines)
and patch, my `glow-ticks-opus.txt`, and build 2's `probe-output.txt`. The two plans agree on the core:
any drawn rim, not half strength; her words read 2.0 s first; day 1, not day 2; the halo's net from a calm
bar filed as its own entry. The figures match tick for tick (the dog walker's rim from 6.1 or 6.7 s at 100
px; the bar 0 to 17.4; the man shouting's rim on every seed, 3.4 to 4.5 s).

## 1. Where Fable is right and I change my plan

1. **The thought about the lit thing must be standing, its fade not begun** (Fable's condition 1). Mine let
   the line go up for any thing that had a thought to avoid this run, standing or not, and at once with no
   thought standing. Fable's is simpler and keeps the cloud, the rim and the line on one thing; my extra
   path adds no seed on the measured walks (the dog walker's rim ends at 8.0 or 8.6 s, his thought at 8.4 or
   9.0 s), and later days put up new thoughts to avoid. I drop my second way in (Fable's fork C).
2. **An obsolete thought lets the line in before 2.0 s** (condition 3). Words that no longer ask anything
   need not be protected; it is what puts the line on 5152 and 71808 at the man shouting (18.5 and 17.9 s),
   where his thought is obsolete before its words have stood 2.0 s. Taken.
3. **Her words return when the line ends and their thought still stands** (fork E), and **a line cut
   before 1.0 s is not counted** and is said at the next chance. Both missing from mine; both taken.
4. **No view test in the halo**: `rim_drawn(thing, drawn)` at the told alpha going above zero and back,
   with no `VisibleView` in `ExcitementHalo`. With condition 1 the thing was wholly in view at its first
   sight and its thought still holds, so my `sees_all()` check is not needed. Taken.
5. **`EventBus.thought_obsolete()` from `HintWatch`**, and the probe built on
   `tests/probes/sunny_tapir_sight_two.gd` with the real `HudLines` and the halo's own selection: more
   exact than my probe bullet. Taken, with Fable's held numbers (six of six on both walks, at least 1.0 s
   of drawn rim under the line, the longest unbroken stretch of text reported).
6. **"A glow means its noise is reaching her."** is a better first sentence than my "That glow is noise
   reaching her.": a legend of the cue in general, with "its" pointing at the thing in the cloud. Taken as
   the first sentence (but see 3.1).
7. **14.2's stale sentence** (a rim "53 px from her ... for 0.4 s on all six seeds") is amended with build 3's
   plan edits. Agreed.

## 2. Where Fable is wrong, with evidence

**The fork to lift the rim to at least half strength while the line stands** (Fable's section 4, the one
for the player). I would not build it and would not ask it, for three reasons:

- **It makes the rim say something the meter did not take.** The halo's transparency reads only what was
  received (the player's 2026-09-08 words, quoted in `excitement_halo.gd`: "the transparency shouldn't
  show distance ... only the actual received amount counts"), and PLAYTEST-112 2 asks the rim to show the
  amount actually received over a window. A rim held at half strength by a HUD line is a rim showing the
  tutorial, not the cost, and the cues skill keeps the halo to "the cost being charged right now". It is
  also an aid that exists only in the tutorial (merry-wombat #1841): after the line ends the same rim reads
  faint again.
- **The faintness it fixes is the accounting defect, not a fact of play.** See section 4: with the decay
  counted as the bar takes it, the rim is already about half strength at the line's first frame at the man
  shouting on four seeds, and rises to half within 0.65 s of the line at the dog walker.
- **Where the rim stays faint after the fix, faint is the truth.** On 5152 the bar at the man shouting
  peaks at 2.2 (she meets him near the trough of his beat, the timed pass the *between* case teaches); a rim
  lifted to half there would tell the player that good play cost her.

## 3. Still disagreed

1. **The second sentence for the *cross* case.** Fable leaves "cross" to the thought's words; I keep
   "That's why we cross." after Fable's first sentence when the lit thing's thought is *cross*. Inbox
   #2041 in dappled-hawk asks for both halves (the halo is noise, and it is the reason to cross), and on
   the route's line the line takes the line from "Let's cross at the crosswalk." at 6.4 or 7.0 s and those
   words never come back (his thought ends at 8.4 or 9.0 s, before the line's 9.4 or 10.0 s), so without
   it the reason to cross is never said beside a glow. Proposed joint text: *cross*: "A glow means its
   noise is reaching her. That's why we cross."; every other case to avoid: Fable's sentence alone.
2. **A lost attempt gives the line back.** Fable says once a run and does not say what a lost attempt does;
   mine counts it in the hint ledger, as every thought is, so a retried day teaches again. Likely agreed
   once stated.
3. **The lift fork** (section 2): I would remove it from the plan; at most it comes back if build 3's stills,
   taken after the halo fix, show the rim is not found under the line.

## 4. If the halo's accounting is fixed first

The fix: `Baby._record_decay()` records the decay the bar actually took (after the clamp at zero), not the
nominal rate, so a source's net from a calm bar is what it raised the bar by, as the `net_landed()` doc
says. With one source and the bar starting at zero, the net is then about the bar's own rise, and the
strength is `sqrt(bar / 15)`, floored at 0.2 (`ExcitementHalo._magnitude_for()`). From the two timelines
(an estimate; build 3's probe measures it):

| Where | At the line's first frame | Half strength (a net of 3.75) | Under the line's 3 s |
|---|---|---|---|
| Dog walker, route's line (line 6.4 or 7.0 s) | bar 0.0: the floor | about 7.05 or 7.65 s, 0.15 s before he is nearest | rises to full (bar 15) about 1.25 s after the line |
| Man shouting, 4400 (line 18.1 s, passing 119 px across) | bar about 3: 0.46 | about 18.2 s | to 0.92 (bar 12.6 at 19.5 s) |
| 71717, 5165 (line 18.5 s) | bar 3.8: 0.50 | 18.5 s | to full by 19.5 s |
| 4431 (line 19.4 s) | bar about 4: 0.50 | 19.4 s | to full by 21 s |
| 71808 (line 17.9 s) | bar about 3.5: 0.48 | about 18.0 s | to 0.59 (bar 5.3) |
| 5152 (line 18.5 s) | bar 1.8: 0.35 | never | peaks at 0.38 (bar 2.2) |

So, the coordinator's three questions:

- **Would the rim be strong exactly when noise reaches her?** It would be strong exactly while noise is
  *landing*: it opens at the floor when the rate at her passes 1.0 a second and brightens as the points
  land, so it is half strength as she reaches the dog walker and full as she passes him, instead of
  the floor throughout. It is still a record of the cost, not a warning ahead of it, which is what
  PLAYTEST-112 2 asks of it.
- **Does that change when the line is said?** No. Half strength still comes only once she is inside a
  field (0.15 s before nearest at the dog walker), so a trigger on strength still waits for the failure
  on the route's line and depends on the fix's order. The trigger stays *any drawn rim*, with the words'
  2.0 s; the fix only changes what the player sees under the line: a rim that grows while the line names
  it, which shows the line is true better than any lifted rim.
- **Is the lift fork needed?** No: at the dog walker the rim reaches half within 0.65 s of the line, at the
  man shouting it is about half at the first frame on four seeds and rises to 0.59 to 1.0, and where it stays
  faint (5152) the cost was small and faint is right.

**Order: the fix first, if it is ready; build 3 does not wait for it.** Build 3's person check (is the
rim found under the line) and its stills are then judged against the rim the game will keep, and no
question about lifting it reaches the board. The fix's own entry reads the halo's records first:
`_record_decay()` keeps the nominal rate on purpose ("the clamp is an edge of the bar, not a fact about
what walking gave back"), and the fix changes how fast every rim brightens from a calm bar on every day,
so the entry measures that and asks nothing of the glow line.
