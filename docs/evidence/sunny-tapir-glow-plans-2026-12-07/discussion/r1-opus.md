# Round 1: the Opus planner answers the critique of its plan

Answers `critique-of-opus-by-fable.md` point by point. I checked each of its new pieces of evidence
against `zz_glow_critique_fable_out.txt` and build 2's `probe-output.txt` before answering: all hold.

## 1. A standing thought, or any thing thought about this run

**Conceded** (already in my critique, 1.1; Fable's 3.2 and 3.3 add two more reasons, both checked). The
line is raised only by a rim on the thing of the **standing** thought, its fade not begun. What my rule
bought was a moment of floor rim on a thing whose cloud is down. It cost a `VisibleView` handed to
`ExcitementHalo`, and on seed 4431 it would move the man shouting's line from 19.4 to 19.9 s: the
`RIM2` lines read `whole false` from 18.4 to 19.8 s, because his thought went up by the half-second
fallback. No view test anywhere: the halo says `rim_drawn(thing, drawn)`.

## 2. The obsolete release and its signal

**Conceded.** Her words are released when they have stood 2.0 s **or** their thought is obsolete,
whichever comes first, and its fade has not begun. Build 2's lines bear Fable out:

- On 5152 the man shouting's thought is obsolete at 18.5 s and down at 19.6 s.
- On 71808 it is obsolete at 17.9 s and down at 19.0 s.
- Under my rule (2.0 s of words alone) the line would come at 18.8 and 18.6 s. On 71808 that is as the
  cloud's fade begins, with 0.8 s of rim left.
- Released at the obsolete moment, the line comes at 18.5 and 17.9 s, with 1.6 s of rim under it on both.

Obsolete words ask nothing more of her, so nothing is lost by releasing them. One signal,
`EventBus.thought_obsolete()`, which `HintWatch` emits once, where it already writes the run log's
"obsolete after N s" line.

## 3. Where the once-a-run count lives, and a cut line

**Conceded, both.** The glow line is a lesson of the HUD's own kind, like the pause and run lessons.
`src/ui/hud.gd` keeps those as `_taught_pause` and `_taught_run`, seeds them from `lessons_learned`
and gives `_taught_run` back on a lost day. So the glow line's count is a HUD flag held by `HudLines`,
seeded and given back the same way. It is not `HintLedger`, which counts the watchers' hints for
`HintWatch`. A line ended within its first 1.0 s (by a thought that asks a move) is not counted and is
said at the next chance, as a bubble down before `COUNTED_AFTER_SECONDS` gives its show back. What I
held, that a lost attempt gives the line back, stands, and Fable has taken it.

## 4. Which cases raise the line

**Conceded: cross, between and keep away only, by `SeenCase.ends_behind_her()`.** I missed this, and
Fable's own first plan did too.

- **Seed 5152:** the *not that way* leaf blower's thought stands 10.9 to 14.9 s, and its rim is drawn
  13.2 to 13.7 s, 176 to 182 px off, at a rate of 1.0 to 1.1 a second, always at the floor.
- **Seed 71717:** a blower's rim is drawn from 11.5 s, about 180 px off, at the floor.
- **The effect:** on the crossing walk, where the dog walker has not spent the line, the line would go to
  a blower down a street she does not take, and never to the man shouting. My "all six" on that walk is
  then four of six.

By `SeenCase`'s own words, a *not that way* thing's noise does not reach her route, so naming its glow
as "noise reaching her" would teach the wrong lesson. `ends_behind_her()` already answers "a thing she
passes on her way", so no new member is needed.

## 5. The lift fork

**Agreed: no lift, whatever the order.** Fable withdraws it if the fix goes first. Its own 4.3 says
that if a floor rim under the line is not found, the answer is fork 14.2 (the glow drawn in the cloud)
or the floor itself, not a lift for one line. I hold the same whether the fix lands before or after
build 3. Lifting the rim for a HUD line would show more than was received, which the player ruled out
for this cue (2026-09-08, quoted in `excitement_halo.gd`; PLAYTEST-112 2). So the joint plan carries no
lift fork, and the one by-eye question goes into build 3's person check, with the stills: is a floor
rim under the line found on a clean pass?

## 6. The order of the halo fix, and whether build 3 waits

**Agreed that the fix is a separate entry, and build 3 does not wait for it.** Neither plan's rule
reads strength, so the fix does not move the line. Both readings of the fixed rim agree:

- **My estimate** (the bar's rise): the dog walker's rim reaches half strength at about 7.05 or 7.65 s.
- **Fable's measurement** (`strength then`): 7.1 or 7.7 s.
- **Either way**, it comes after about 3.75 points have landed, just before he is beside her.

The fix changes only what the player sees under the line, and its main use here is that build 3's
stills and person check are judged once, against the rim the game keeps. So:

- The fix's entry is briefed now, apart from build 3. It changes `Baby._record_decay()`, plus the
  halo's and `net_landed()`'s docs. Build 3 changes `hud_lines.gd`, `hud.gd`, `texts.gd`,
  `event_bus.gd`, `hint_watch.gd`, and in `excitement_halo.gd` only the `rim_drawn` signal; the
  builder checks that the two do not touch the same lines.
- If the fix merges first, build 3's stills are taken on it.
- If build 3 is ready first, it merges, and its stills are retaken after the fix and added to its record
  or to the fix's pull request.
- The fix's entry reads the halo's records before changing `_record_decay()`, which keeps the nominal
  rate on purpose. It measures how fast every rim brightens from a calm bar on every day, and it checks
  the caret's projection in the same pass, since the caret and the halo are meant to roughly agree
  (PLAYTEST-115 7, as Fable notes).

## 7. Taken from the rest of the critique

- **Fable's 3.4, the cost reading:** on the crossing walk, the walk the game asks for, the line replaces
  the man shouting's words, not the dog walker's. The joint plan's cost section names both walks.
- **Its 3.7:** "after the failure, by construction" holds with the halo fixed too. A rim's strength is
  what has already landed, so the reason is the strength, not only the counted decay.
- **Text:** Fable's latest drafts, which take "That glow" and my second sentence.
  - *cross*: "That glow is its noise reaching her. That's why we cross."
  - *between* and *keep away*: "That glow is its noise reaching her."
  - Both are drafts. The long one is checked to fit the teaching line's label, which `test_hud`'s
    fit check holds.
- **Build 3's probe:** three walks a seed (the route's line, the crossing walk, the far side of the man
  shouting), extending `tests/probes/sunny_tapir_sight_two.gd` with the real `HudLines`. It holds the
  line on six seeds of six on each walk, never on a *not that way* or harmless thought's thing, with at
  least 1.0 s of drawn rim under it, never two lines of text in one frame, and reports the thing, its
  case and the seconds of rim under the line.

## Still disagreed

Nothing. Fable's section 6, with section 4 above, is the joint plan as I would sign it.
