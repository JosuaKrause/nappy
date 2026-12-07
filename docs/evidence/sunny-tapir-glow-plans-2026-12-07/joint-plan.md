# The glow's line: the joint amendment to the tutorial's plan

Amends `docs/todo/2026-12-06-sunny-tapir/plan.md` before build 3 ("what is shown at once") is briefed.
One plan from two (`design-fable.md`, `plan-opus.md`), their two critiques and the rounds in
`discussion/` (`r1-fable.md`, `r1-opus.md`, `r2-opus.md`). Both planners sign it: the Fable planner
drafted it, and the Opus planner's signature is `discussion/r2-opus.md`, whose three amendments are
written in. Design only. It does not depend on
fork 14.2 (the thing drawn wearing its glow inside the cloud): build 3 is the same whichever way the
player answers.

Names: the **rim** or **glow** is the halo a thing wears while its noise charges the baby's meter; the
**glow's line** is the sentence on the HUD's teaching line that says what a rim means; her **words** are a
thought's line on the HUD; a thought is **obsolete** when she has done what it asks or its thing is behind
her, and it then has at most a second left; the **route's line** is the walk the probes take along the
tutorial route, which walks into the dog walker; the **crossing walk** is the walk of a player who crosses
when the dog walker's thought asks, which no probe walks yet.

The measurements: `zz_glow_timeline_fable_out.txt`, `zz_glow_critique_fable_out.txt` and
`glow-ticks-opus.txt` beside this file (reruns of `tests/probes/curly_puffin_sight.gd` with a line for every
tick a rim is drawn; each file's patch or header says the scratch edits), and build 2's
`docs/evidence/sunny-tapir-sight-two-2026-12-07/probe-output.txt` for the thoughts' times.

---

## 1. The facts the amendment rests on (they replace section 2's rim bullet)

Replace the bullet of section 2 that begins "A rim is drawn for any source charging above 1.0 a second"
with:

- A rim is drawn for any source charging above 1.0 a second where she stands
  (`ExcitementHalo.CONTRIBUTION_FLOOR`), at a floor strength (`MIN_MAGNITUDE`, 0.2 of full) while its net
  is zero. Its strength reads what the source has landed over the last five seconds less its share of the
  decay of those seconds (`ExcitementSource.net_landed()`), so a strong rim is a record of a cost already
  paid: half strength needs a net of about 3.75 points.
- On the route's line she walks into the dog walker. His rim is drawn from 6.1 or 6.7 s, 100 px ahead of
  her, until 8.0 or 8.6 s; he is 5 px from her at 7.2 or 7.8 s and the bar climbs from 0 to 17.4. His rim
  stays at its floor throughout, because the decay of the window is counted at its nominal rate while the
  bar is empty (section 4 of this amendment).
- A walk that crosses as his thought asks is outside his field once on the far sidewalk (his rate there
  is 0.0 on all six seeds); whether his rim is drawn while she is on the crosswalk is not measured. Build
  3's probe measures it.
- The man shouting's rim is drawn on every seed, on either sidewalk, for 3.4 to 4.5 s (from 16.1 to
  18.4 s), no later than 1.0 s after his thought goes up (16.1 to 17.4 s; exactly 1.0 s on seed 4431):
  his field reaches 210 px, so no
  sidewalk of his street avoids it. It reaches half strength on three seeds only (71717, 5165, 4431), from
  19.7 to 21.1 s, as he falls behind her.
- A leaf blower down a street she does not take can wear a floor rim while its *not that way* thought
  stands: 13.2 to 13.7 s at 176 to 182 px on seed 5152, 11.5 to 13.8 s on seed 71717.
- Day 2 has no rim on her route that lasts a second: the food cart's is 0.7 s and its thought is harmless.

---

## 2. Section 5.4, replaced whole

### 5.4 The glow's line

The teaching line says, once a run and not once the control lessons are learned (both lines are drafts):

- **"A glow means its noise is reaching her. That's why we cross."** when the thought is a *cross*;
- **"A glow means its noise is reaching her."** when it is a *between* or a *keep away*.

**When.** The first time all three hold:

1. a thought whose case is *cross*, *between* or *keep away* is up and its fade has not begun;
2. the thing that thought is about has a rim drawn, at any strength;
3. that thought's words have stood `WORDS_FIRST_SECONDS` (2.0) since they last went up, or the thought has
   become obsolete, whichever is first.

Then the line takes the line of text from her words and the cloud stays: the cloud, the rim and the line
name one thing.

- **Any strength, because a rim's strength is what has already landed.** A line that waited for a strong
  rim would speak after the cost, and never to a player who walks well. A drawn rim already means what
  the line says: the thing charges her above 1.0 a second where she stands.
- **Only a thing she passes on her way.** Those three cases are the ones `SeenCase.ends_behind_her()`
  answers. A *not that way* thing does not reach her route by its own definition, so its rim is a brush
  in passing; a harmless thing's thought says it is fine; a thing no standing thought names has no cloud
  to tie the line to. None of them raises the line.
- **Her words first.** The line never takes the place of words that still ask something of her and have
  not stood two seconds. Obsolete words ask nothing more, so they are released at once.
- **How long:** once up it stands `GLOW_LINE_SECONDS` (3.0), whatever the rim and the thought then do. A
  newly put up thought that asks a move (ranks 1 to 5 of 5.1) takes the line from it and ends it, as the
  run lesson takes it from a thought; any other new thought shows its cloud at once and its words when
  the line ends. When the line ends and the thought it covered still stands, her words show again.
- **Counted in the run's hint ledger** (`HintLedger`, under an id of its own, `glow_line`, with a limit of
  one): recorded when the line goes up, refunded when it stood less than 1.0 s, given back by a lost
  attempt as every thought is, and saved with the run, so a run picked up from its save does not say it
  again.

**Where it lands on day 1** (times from the route's line; the crossing walk's are predicted from the same
timeline, not measured, and build 3's probe measures its own; if the dog walker's rim is drawn while she
is on the crosswalk, the line is said there, with the cross text, and not at the man shouting):

| Walk | Said at | About | Her words stood | Rim drawn under the line |
|---|---|---|---|---|
| The route's line, all six seeds | 6.4 s (4400, 4431, 71808) or 7.0 s | the dog walker, 76 px ahead, 0.8 s before he is beside her; the cross text | 2.0 s | 1.7 s |
| The crossing walk: 4400, 71717, 5165, 4431 | 18.1, 18.5, 18.5, 19.4 s | the man shouting, 70 to 180 px away, 0.6 to 1.9 s before he is nearest | 2.0 s | 1.9, 2.2, 2.2, 3.0 s |
| The crossing walk: 5152, 71808 (his thought is obsolete at 18.5 and 17.9 s) | 18.5, 17.9 s | the man shouting, 18 px, just passed | 1.7, 1.3 s | 1.6, 1.6 s |

On day 2 it is not said on the route (the food cart's thought is harmless, the crash's is *not that way*).
A run that has not heard it hears it on the first later day whose thought of the three cases stands
while its thing wears a rim. Fork 14.2 would add the glow to the cloud at first sight; this line is built
the same either way.

---

## 3. The other sections it touches

**5.2**, second bullet: unchanged ("the glow's line except where 5.4 lets it take the line").

**6.1**: the man shouting's row keeps its cloud "until 1 s after he is behind her". The row "19.7 to
21.1 s (71717, 5165, 4431) | the man shouting's rim at half strength ..." is replaced by two rows:

| When | What she meets | Shown | Stands | Taught as |
|---|---|---|---|---|
| 6.4 or 7.0 s, where she has walked on toward the dog walker | his rim, drawn from 6.1 or 6.7 s | the glow's line with "That's why we cross." takes the line from his words; the cloud stays | 3 s | - |
| 17.9 to 19.4 s, where she crossed (predicted) | the man shouting's rim, drawn from 16.1 to 18.4 s | the glow's line takes the line from his words once they have stood 2 s, or once his thought is obsolete; the cloud stays | 3 s | - |

**6.2**: add under the table: "The glow's line is not said on day 2's route."

**8**, rows changed:

| Piece | What changes |
|---|---|
| `EventBus` | `rim_drawn(thing: int, drawn: bool)` in place of `clear_rim_lit(lit, thing)`; `thought_obsolete()`. |
| `ExcitementHalo` | Says `rim_drawn` when a source's rim is first told a strength above zero and when it is told zero, with the instance id of the source's body, the id `thought_put_up` carries. No view test, no `CLEAR_SHARE`. |
| `HintWatch` | Says `thought_obsolete` once when a standing bubble's test starts to hold (4.1, rule 2), where it writes the run log's "obsolete after N s". |
| `HudLines` | Also holds, for the standing thought, its case, its thing, how long its words have stood, whether it is obsolete and whether its fade has begun, and the things with a rim drawn; decides the glow's line from those and the ledger it is handed. |
| `HUD` | Hands `HudLines` the run's `HintLedger` (`_run.hints()`, from the `RunState` it is already handed by `use_run()`); the builder confirms `HintWatch` counts in the same one. |
| `Texts` | `GLOW_LESSON`, `GLOW_LESSON_CROSS`. |

**9**, the glow's part of `tests/test_hud_lines.gd` and `tests/test_halo.gd`, replaced:

- `tests/test_hud_lines.gd`, with a real `HintLedger`: the line goes up for a drawn rim on the standing
  thought's thing once its words have stood 2.0 s; earlier when the thought is obsolete; not before
  either; not once the fade has begun; not for a rim on another thing; not for a *not that way* or a
  harmless thought; not with no thought; the cross text for a *cross* and the other for *between* and
  *keep away*; once a run; again after `give_back()`; refunded when ended before 1.0 s; it stands 3.0 s
  when the rim goes out or the thought comes down; a new thought that asks a move ends it; her words
  return when it ends and their thought stands.
- `tests/test_halo.gd`: `rim_drawn` when a source is first told above zero and when told zero, with its
  body's id, at the floor strength too; never twice for one change.
- `tests/test_hint_watch.gd`: `thought_obsolete` once when the test starts to hold.
- `tests/test_hud.gd`, `tests/test_texts_catalogue.gd`: both lines fit the teaching line and are warmed.

**10**, "After build 3", replaced: never two lines of text in one frame. The probe is
`tests/probes/sunny_tapir_sight_two.gd` with the real `HudLines` and the halo's own selection
(`ExcitementHalo._select_sources()`), days 1 and 2 on the six seeds, bare and with the crowd, and on day
1 three walks a seed: the route's line, the crossing walk (she crosses at the junction's crosswalk when
the dog walker's thought goes up, walks the far sidewalk of his street and rejoins the line), and a pass
of the man shouting on the far side.

- **Held:** the glow's line on six seeds of six on each day-1 walk (on the crossing walk, at the dog
  walker or at the man shouting); its thing never one of a *not that way* or a harmless thought; at least
  1.0 s of drawn rim under it.
- **Reported:** when it goes up, about which thing and case, with which text; how long her words had
  stood and whether the two seconds or the obsolete thought released them; the seconds of drawn rim
  under it and the rim's strength at its first frame; on the crossing walk, the seconds the dog walker's
  rim is drawn at all; any thought that wants the line during its three seconds; the gap between the
  line's end and the park's thought; the longest unbroken stretch of text on each walk.

**10**, "By a person playing", the glow's clause replaced: whether a rim at its floor is found under the
line on a clean pass, judged on stills of the line's first frame at the dog walker and at the man
shouting, **taken once the halo's net is fixed** (section 4); whether two seconds of the man shouting's
words are read.

**11**, build 3's files: new `src/ui/hud_lines.gd`; `src/ui/hud.gd`, `excitement_halo.gd`, `texts.gd`;
`src/autoload/event_bus.gd`; `src/player/hints/hint_watch.gd`, `way_to_park_watcher.gd`; the suites of section 9 above; the probe; `docs/EVENTS.md` ("What is
shown at once"), the cues skill.

**12**, pick 14 replaced, three added:

14. The glow's line: on the teaching line, raised by any drawn rim on the thing of the standing thought,
    taking the line from that thought's words; three seconds unless a thought that asks a move takes the
    line. *Instead of* a rim at half strength, which speaks after the cost and never to a good walk.
19. Only a *cross*, a *between* or a *keep away* raises it. *Instead of* every thought to avoid: a *not
    that way* leaf blower would take it on two seeds of six.
20. Her words stand two seconds first, or until their thought is obsolete. *Instead of* one second
    (`HintWatch.STAND_SECONDS`), which leaves the man shouting's words one second in the whole run.
21. Two texts, the cross one with "That's why we cross."; counted in the hint ledger, given back by a
    lost attempt, refunded under one second.

**14.2**, two sentences corrected (the question on the board carries the same correction):

- In "What it collides with", for "on the measured walks a rim strong enough to notice is lit on the dog
  walker's, 53 px from her ... a player who crosses as told may never see one": "on the measured walks a
  rim reaches half strength only at the man shouting, on three seeds of six, after she has passed him;
  a player who crosses as told sees the dog walker's, if at all, only while on the crosswalk."
- In "No costs", for "the glow is then taught only by the line of 5.4, on the walks where a strong rim
  happens to light": "the glow is then taught only by the line of 5.4, said on every seed the first time
  a rim is drawn on a thing a thought has just named, where that rim may be faint."

The entry's item file (`what-is-shown-at-once.md`) says the signed rule in "What is built" and in its
headless check; it is rewritten to this section's.

---

## 4. The halo's net from a calm bar: an entry of its own, to file

**What it is.** `Baby._record_decay()` records the walking decay at its nominal rate (6 a second) every
frame, while the bar is empty too, and `ExcitementSource.net_landed()` subtracts a source's share of that
window (about 30 points) from what it landed. From a calm bar a source therefore reads a net of zero
until it has landed more than about 30 points in five seconds: the dog walker lifts the bar 17.4 points
and his rim never leaves its floor (`RIM ... dog_walker`: landed 28.4, decay 30.6, net 0.0, bar 17.4).
The halo's own doc says the nets sum to the bar's rise, and the rim is meant to show what was actually
received over the window (PLAYTEST-112 2). **The fix:** record the decay the bar actually took, after the
clamp at zero.

**How it is measured.** The `RIM2` lines of `zz_glow_critique_fable_out.txt` give, for every tick a rim is
drawn on day 1, its strength as built and what it would be with the net taken as the bar's own rise:

| Thing, on the route's line | Half strength, as built | Half strength, by the bar's rise | Top, by the bar's rise |
|---|---|---|---|
| The dog walker, all six seeds (rim from 6.1 or 6.7 s) | never | 7.1 or 7.7 s, 17 px before he is beside her | 1.0 |
| The man shouting: 4400, 71717, 5165, 71808 | never, 19.8 s, 19.7 s, never | 18.3, 18.6, 18.5, 18.4 s | 0.92, 1.0, 1.0, 0.55 |
| The man shouting: 4431 | 21.1 s | 20.3 s | 1.0 |
| The man shouting: 5152 (she meets him at the trough of his shout; the bar peaks at 2.2) | never | never | 0.37 |

The entry's own measurement is `tests/probes/curly_puffin_sight.gd` before and after, on the six seeds,
days 1 and 2, bare and with the crowd (each rim's seconds, top net and first tick at half strength
against the tick the bar has risen 3.75 points), and one busy later day for how fast every rim brightens
from a calm bar and how many crowd bodies then wear one. It reads the halo's records first, since the
nominal rate is kept on purpose ("the clamp is an edge of the bar, not a fact about what walking gave
back"), and checks the caret's projection in the same pass, since the caret and the halo are meant to
agree roughly (PLAYTEST-115 7). It is a fix of a few files with a test, not a design for two planners.

**Its files:** `src/player/baby.gd` (`_record_decay()` and its doc); `tests/test_meters.gd`, the baby's
meters, for the decay recorded as taken and the nets summing to the bar's rise from a calm bar;
`.claude/skills/cues/references/halo-and-projection.md`; `docs/EVENTS.md`, the entity halo's row, if it
says how the decay is counted. `src/ui/excitement_halo.gd` and `src/world/excitement_source.gd` are left
alone: their docs already say "the decay the bar took", which the fix makes true. `tests/test_halo.gd`
is left alone too: its rig answers `decay_in_window()` with a number of its own (`tests/halo_rig.gd`).

**Build 3 does not wait for it.** The line's rule, its suites and the probe's held numbers read "drawn",
which the fix never changes, and the two share no file under `src/` or `tests/` (build 3's are in section 3 above). The one file
both may edit is `docs/EVENTS.md`, in different rows. They can be built side by side. **One thing waits:** the by-eye
check of the rim under the line. Before the fix that rim is at its floor on all six seeds; after it, it
is at half strength or more for 1.0 of its 1.7 s under the line at the dog walker, and for 1.1 to 2.2 s
at the man shouting on five seeds. If build 3 merges first, its two stills are kept as before-the-fix
pictures and retaken with the fix's pull request; no question about a faint rim goes on the board
before then. The planners' pick for the order: the fix first, if it is ready.

The fix does not move the line. Fixed or not, half strength comes only after about 3.75 points have
landed (1.0 s after the dog walker's rim is first drawn, 1.6 to 2.3 s after the man shouting's), and
never on a pass that costs her nothing.

---

## 5. What it costs in alert fatigue

- One sentence, or two for a *cross*, for three seconds, once a run, on every seed where the signed plan
  had three of six. It takes the one line of text and never adds a second (inbox #2040 in dappled-hawk).
- **On the route's line** it falls at 6.4 to 10.0 s, the walk's emptiest stretch, and shortens the dog
  walker's words from up to four seconds to two; the line repeats his move.
- **On the crossing walk**, the walk the game asks for, it shortens the man shouting's words ("Loud in
  bursts. Let's pass between them.") to 2.0 s (1.7 and 1.3 s where he is already past), and his thought
  is once a run. His cloud stands throughout. The busiest stretch of day 1 is then 16 to 22 s: his
  words, the glow's line, then the park's thought (21.1 to 23.1 s), which goes up after the line has
  ended on every seed.
- No new mark on screen: the rim is the one already drawn, at the strength it already has.

---

## 6. The forks, none blocking, with the joint picks

| Fork | Joint pick | Instead of |
|---|---|---|
| What raises the line | any drawn rim on the thing of the standing thought | a rim at half strength (signed); any rim on any thing; a thing thought about earlier whose cloud is down (a flicker across the street, and a view test in the halo) |
| Which cases | *cross*, *between*, *keep away* | every thought to avoid |
| Against her words | 2.0 s, or the thought obsolete | at once (signed); 1.0 s; after the words end (the rim is gone first) |
| The words | "A glow means its noise is reaching her.", with "That's why we cross." for a *cross* | "That glow is its noise reaching her."; one text for every case |
| Where it is counted | the hint ledger, under `glow_line` | a flag in the HUD |
| A strong rim with no thought standing (signed 5.4) | dropped | kept as a second way in |
| Drawing the named rim at half strength while the line stands | not built, not asked | a fork for the player |
| The halo's net | its own entry; build 3 does not wait; the fix first if ready | folded into build 3 |

**The two points on which the round-1 concessions crossed**, settled here:

- **The count: the ledger.** `HintLedger` already has the three operations the rule needs
  (`record_show()` and `has_shows_left()`; `photograph()` and `give_back()` for a lost attempt on any day;
  `refund_show()` for a show she did not get to see), and it is saved with the run. A flag in the HUD,
  as `_taught_pause` and `_taught_run` are, loses three things. It is not saved, so every session that
  picks a run up from its save says the line again at the first rim that qualifies. Its give-back on a
  lost day is written for one fixed day (`Tuning.RUN_TAUGHT_DAY`), and the glow's line has no fixed day,
  so the flag would need the day it was said on kept beside it. And the refund would be a third piece of
  bookkeeping. The ledger costs no new hand-over: the HUD is already handed the run (`use_run()`), and
  the ledger sits in the model layer, below the view.
- **The words: "A glow means ...".** At the line's first frame the rim is at its floor on every seed at
  the dog walker, with the halo's net fixed too, so "That glow" points at something the player may not
  have found yet; "A glow means" is true as a rule whether or not this one is seen, and it explains the
  next one she notices. "Means" is also the player's own verb for the lesson (inbox #2041 in
  dappled-hawk). Both texts are drafts, open to the player as every line is (pick 4).

---

## 7. For the player

None. No pick here drops, narrows, parks or reinterprets what the player asked for: the rim is drawn
only for a cost being charged now and at the strength its net gives (PLAYTEST-112 2), nothing is drawn
ahead of time, the lesson is said on every seed without a failure first (inbox #2041 in dappled-hawk,
inbox #2045 in teal-gecko), and it takes the one line of text (inbox #2040 in dappled-hawk). Every pick
is built and open to the player's overturn by playing.

One open question on the board has its context corrected, not its question changed: fork 14.2 (the
glow drawn in the cloud), whose "what it collides with" and "no costs" sentences are the two of section
3 above.

---

## Still disagreed

Nothing.
