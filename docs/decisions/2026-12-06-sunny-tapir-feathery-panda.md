# sunny-tapir — The glow line is said at the first drawn rim, on all six seeds · 2026-12-07

The glow's line is the sentence on the HUD's teaching line that says what a rim means. The joint plan of the tutorial's thoughts
(`docs/todo/2026-12-06-sunny-tapir/plan.md`, whose making the record `2026-12-06-curly-puffin` tells) said it once a run, the first time a rim is
lit at half strength or more on a thing wholly in view. This record is the amendment that replaced that rule before build 3 (what
is shown at once) was briefed. The two planners' plans, critiques and discussion are in
`docs/evidence/sunny-tapir-glow-plans-2026-12-07/` (its README says what each file is).

## The player's words

- The tutorial must tell the player that a halo marks a source of noise and that the noise is the reason to cross the street; the
  player must *learn* it (inbox #2041 in dappled-hawk).
- The thought and the routing decision come when an obstacle is seen, and a lesson that needs the failure first is no lesson
  (inbox #2045 in teal-gecko).
- Do not shower the player with information, and avoid alert fatigue, while keeping the words beside the thought bubbles (inbox #2040 in
  dappled-hawk). **Read as:** one line of text at a time, the planners' reading (plan pick 12).
- A deep red halo means the bar is rising (PLAYTEST-112 2), and what a rim shows is the amount actually received, not distance (PLAYTEST-38 3). That a rim is drawn only for a cost being charged now is the halo's own rule (the cues skill), not a citation of the player's words.

## What changed, and why: the measurement

Build 2's probe, rerun with a line for every tick a rim is drawn, showed that the plan's trigger speaks after the failure or never.

- On day 1's route line she walks into the dog walker. His rim is drawn from 6.1 or 6.7 s, 100 px ahead of her, and she is beside him at
  7.2 or 7.8 s; the bar climbs from 0 to 17.4, and his rim stays at its floor strength (0.2 of full) the whole time.
- The man shouting's rim is drawn on every seed for 3.4 to 4.5 s and reaches half strength on three seeds of six only, from 19.7 to
  21.1 s, as he falls behind her.
- So a line that waits for half strength is said on three seeds of six, after she has passed the thing; and the stronger the play, the
  fainter the glow, so a player who walks well never hears it.

**The cause of the dog walker's floor is not the route: it is the halo's accounting** (the entry bouncy-walrus). `Baby._record_decay()` records the
walking decay at its nominal rate while the bar is empty too, and a source's net subtracts its share of that window (about 30 points)
from what it landed, so from a calm bar a source must land more than about 30 points in five seconds before its rim leaves the floor.

**The rule built instead.** The line is said the first time all three hold: a thought whose case is *cross*, *between* or *keep away* is up and its
fade has not begun; the thing that thought is about has a rim drawn, at any strength; and that thought's words have stood two seconds, or
the thought has become obsolete. It takes the line of text from her words and the cloud stays; it stands three seconds, unless a thought that
asks a move takes the line; her words return when it ends. It reads `rim_drawn(thing, drawn)`, a new signal of `ExcitementHalo`, and
`thought_obsolete()`, a new signal of `HintWatch`. It is counted in the run's `HintLedger` under `glow_line`, one a run. Two texts (drafts):
"A glow means its noise is reaching her. That's why we cross." for a *cross*, and the first sentence alone for the others. On six seeds of
six, on every day-1 walk it is said at the dog walker (the route's line, 6.4 or 7.0 s) or at the man shouting (the crossing walk, 17.9 to
19.4 s, predicted).

## Both planners' picks

The Fable planner and the Opus planner arrived at the same core independently (any drawn rim; her words read two seconds first; day 1, not day 2;
the halo's accounting as an entry of its own), and settled the rest in two rounds, signing one plan with nothing disagreed.

- **What raises the line:** any drawn rim on the thing of the standing thought (the Fable planner's; the Opus planner dropped its second way in, any
  thing thought about earlier whose thought has come down, which added no seed and needed a view test in the halo).
- **Which cases:** *cross*, *between* and *keep away* (the Fable planner's); the Opus planner had *not that way* too, which would have said the line at a
  leaf blower down a street she does not take on two seeds of six, where the thing's noise is by definition not reaching her route.
- **Against her words:** two seconds, or until their thought is obsolete (both; obsolete words ask nothing, which also puts the line at the man shouting
  on the two seeds where his thought is obsolete first).
- **Where it is counted:** the hint ledger (the Opus planner's; the Fable planner conceded in round 1 and the Opus planner's own concession to a HUD flag
  was withdrawn in round 2). A flag in the HUD is not saved with the run, its give-back is written for one fixed day, and its refund would be a third piece
  of bookkeeping; the ledger has `record_show()`, `give_back()` and `refund_show()` already, and the HUD is already handed the run.
- **The words:** "A glow means its noise is reaching her." (the Fable planner's), with "That's why we cross." for a *cross* (the Opus planner's). At the
  line's first frame the rim is at its floor at the dog walker on every seed, even with the accounting fixed, so "That glow" would point at something the
  player may not have found; "means" is the player's own verb (inbox #2041 in dappled-hawk). Both texts are drafts open to the player.
- **The halo's accounting:** an entry of its own; build 3 does not wait for it; the fix first if it is ready. Only the by-eye check of the rim under the line waits.

## Rejected

- **Half strength as the trigger** (the signed plan's): it speaks after the cost and never to a good walk (above).
- **Lifting the rim** (the Fable planner's fork, conceded whole in round 1): drawing the named rim at no less than half strength while the line stands. A rim held up
  by a HUD line shows the tutorial and not the cost, an aid that exists only while the tutorial speaks (merry-wombat #1841), and on a clean pass it would tell
  her that good play cost her. If a floor rim under the line is not found by eye once the accounting is fixed, that is a new question, answered by the glow drawn
  in the cloud (fork 14.2 of the plan) or the floor itself.
- **A flag in the HUD** for the once-a-run count (above).
- **"That glow is noise reaching her."** (the Opus planner's text): at the first frame the rim may be at its floor and unseen.
- **The line for every thought to avoid**, *not that way* included (above).
- **The line after her words end**: the rim is gone first (his words end at 8.4 or 9.0 s, his rim at 8.0 or 8.6 s).
- **One second** (`HintWatch.STAND_SECONDS`) as the words' protected time: it leaves the man shouting's words one second in the whole run.

## What stays open

Fork 14.2 (the thing drawn wearing its glow inside the cloud) is on the board with its two sentences corrected: on the measured walks a rim reaches half strength
only at the man shouting, on three seeds of six, after she has passed him, and a player who crosses as told sees the dog walker's, if at all, only while on the
crosswalk. The line is built the same whichever way it is answered. The crossing walk's times are predicted from the route's line; build 3's probe measures them.
All texts are drafts, open to the player's overturn by playing.
