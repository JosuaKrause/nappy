# Amendment to the tutorial's thoughts, section 5.4: when the glow is taught (the Opus planner)

Amends `docs/todo/2026-12-06-sunny-tapir/plan.md` (the joint plan) before build 3 ("what is shown at
once") is briefed. Design only. The measurement is `glow-ticks-opus.txt` beside this file, a rerun of
`tests/probes/curly_puffin_sight.gd` with a per-tick rim line (its header says the two scratch edits).
Fork 14.2 (the thing drawn wearing its glow inside the cloud) is not assumed either way.

Names as in the plan: the **rim** or **glow** is the halo drawn round a thing while it charges the
baby's meter; the **glow line** is the teaching line's sentence about it (the plan's 5.4); her
**words** are the thought's line on the HUD.

## 1. What build 2 changed, and why a strong rim can only come after the failure

| On the route's line, day 1, six seeds | Measured |
|---|---|
| The dog walker's thought ("That's loud. Let's cross at the crosswalk.") | up 4.4 s (4400, 4431, 71808) or 5.0 s (5152, 71717, 5165); down 8.4 or 9.0 s |
| His rim, drawn at all | 6.1 to 8.0 s or 6.7 to 8.6 s, on every seed: from 100 px before him (she on the street before the junction box) to 94 px past him |
| His rim's strength | 0.20 of full, the floor (`ExcitementHalo.MIN_MAGNITUDE`), every tick; net 0.0 |
| The bar while that rim is drawn | climbs from 0.0 to 17.4 in 1.4 s as she walks past him at 5 px |
| The man shouting's rim, drawn at all | 3.4 to 4.5 s on every seed, from 16.1 to 18.4 s, while his thought stands (up 16.1 to 17.4 s) |
| His rim at half strength | 71717, 5165, 4431 only, from 19.8, 19.7 and 21.1 s, once he is behind her and her distance is growing |

**Why.** A rim's strength reads the source's net, `ExcitementSource.net_landed()`: what it landed on
her over the last 5 s (`ExcitementSource.WINDOW`, `Tuning.EXPECTED_IMPACT_HORIZON`) less its share of
the decay over the same window, which `Baby.decay_in_window()` counts at the nominal walking rate (6 a
second, so 30 points a window) even while the bar sits at zero. A pass shorter than about three seconds
never outlands that, so its rim stays at the floor; a rim reaches half strength (a net of 3.75) only
after she has been inside a field for three seconds or more, which is when she is leaving it. **A
rule keyed to a strong rim is a rule that speaks after the failure, by construction**, which is the
lesson inbox #2045 in teal-gecko says is no lesson, and it is met on half the seeds.

## 2. The rule (replaces 5.4's "When")

The teaching line says the glow line **the first time a rim is drawn, at any strength, on a thing
that is wholly in view and that this run has already had a thought to avoid about** (the cases
*cross*, *between*, *keep away*, *not that way*), whether that thought still stands or not.

- **Any strength, because a drawn rim is already true.** A rim is drawn only while its thing charges
  her above 1.0 a second (`ExcitementHalo.CONTRIBUTION_FLOOR`), so "that glow is noise reaching her"
  is true from its first tick. Nothing new is drawn and nothing is drawn ahead of time: the rim keeps
  to PLAYTEST-112 2, and the line only names what is on screen.
- **Only a thing taught as one to avoid.** A harmless thing's rim (the food cart's on day 2, at its
  floor for 0.7 s, "We can squeeze past this one.") would have the line say noise where her words
  said fine; a crowd body and a thing with no thought have no thought to tie the line to.
- **Against her words about the same thing**: the line waits until those words have stood
  `WORDS_READ_SECONDS` (2.0, new, `HudLines`), then takes the line from them; the cloud stays. The
  plan's "at once" would cut "Let's cross at the crosswalk." after 1.7 s; waiting for the words to end
  would miss the rim on most seeds (his words end at 8.4 or 9.0 s, his rim at 8.0 or 8.6 s).
- **With no thought standing**, it goes up at once. **Behind a thought about another thing** it waits,
  and if that rim goes out first it waits for the next rim that qualifies (as 5.4).
- **Stands** `GLOW_LINE_SECONDS` (3.0) whatever the rim and the thought then do; a thought that asks
  a move (ranks 1 to 5 of 5.1) takes the line from it (as 5.4).
- **Once a run**, counted in the hint ledger so a lost attempt gives it back and a retried day
  teaches again (as 3.4 does for the thoughts); not said once the control lessons are learned (as 5.4).

## 3. What it says

Two drafts, picked by the case of the thought about the lit thing:

- *cross*: **"That glow is noise reaching her. That's why we cross."** (`Texts.GLOW_LINE_CROSS`)
- any other case to avoid: **"That glow is noise reaching her."** (`Texts.GLOW_LINE`)

Inbox #2041 in dappled-hawk asks for both halves: the halo is a source of noise, and it is the
reason to cross. The second half is said only where crossing is the answer; under *between* it would
contradict "Let's pass between them."

## 4. When it is said, on every seed of day 1

| Walk | Seeds | The line | Stands to |
|---|---|---|---|
| The route's line (she walks into the dog walker) | 4400, 4431, 71808 | 6.4 s, at the dog walker (rim from 6.1 s, his words up since 4.4 s) | 9.4 s |
| The route's line | 5152, 71717, 5165 | 7.0 s (rim from 6.7 s, words since 5.0 s) | 10.0 s |
| She crosses clear of his 105 px reach, so his rim never draws (not measured: build 3 measures it) | all six | at the man shouting, whose rim is drawn on every seed: 18.1 s (4400), 18.8 (5152), 18.5 (71717), 19.4 (4431), 18.5 (5165), 18.6 (71808), from the later of his rim's first tick and his words plus 2.0 s (times read off the route's line; build 3 measures the crossing walk's own) | 3 s later |

On the route's line it comes in the walk's emptiest stretch: nothing else is told between the dog
walker and the leaf blower (10.9 s on 5152 and 71717, 12.6 s on 4431) or the man shouting (16.1 s).
On the crossing walk the glow at the dog walker is never seen, and the first glow she does see, at
the man shouting, is named while his thought asks her to time him. **Day 2 cannot host it**: its
thing to avoid on the route, the crash, never charges her there, and its one drawn rim on the route
is the harmless food cart's. A run that has not heard it by day 2 hears it at the first qualifying
rim there.

## 5. What it costs in alert fatigue

No moment is added: the line replaces the dog walker's words after 2.0 s instead of the man
shouting's after up to 1.4 s, and is still one line of text at a time (5.1). Day 1 on the line is
then the walking line, the stall's words, the dog walker's words, the glow line, the leaf blower's
words (three seeds), the man shouting's words and the park's: the same count as the signed plan on
the three seeds that had the line, one more than the signed plan on the other three. The plan's line
fell at 19.7 to 21.1 s between the man shouting's words and the park's thought (21 to 23 s); this one
falls at 6.4 to 10.0 s with nothing beside it. The cost is the dog walker's words shortened from up to
four seconds to two; the cloud keeps the thing and its sound lines, and the line repeats the move.

## 6. A finding for its own item, which build 3 does not touch

**The rim reads nothing while the bar climbs 17 points.** Walking into the dog walker from a calm
bar takes the bar from 0.0 to 17.4 while his rim stays at the floor with a net of 0.0, because the
window's decay is counted at its nominal rate while the bar sits at zero (`Baby._record_decay()` says
so on purpose: "the clamp is an edge of the bar, not a fact about what walking gave back"). The
`net_landed()` docstring says the nets sum to the bar's own rise, which is then false, and PLAYTEST-112
2 asks the rim to show the amount actually received over a window. Counting only the decay the bar
actually took would light his rim on a failed pass. **Pick: file it as its own queue item**, with the
halo's measurement and the cues skill, not in build 3. The glow line above holds either way; with the
fix, a failed pass also shows a strong rim, which only confirms the line.

## 7. What build 3 builds, changed from the plan's sections 8 to 11

- **`src/ui/excitement_halo.gd`**: emits `EventBus.rim_lit(lit, thing)` when a source enters or leaves
  the drawn set (`_select_sources()`) and its thing's drawn box is wholly in view
  (`VisibleView.sees_all()`), in place of the plan's `clear_rim_lit` at `CLEAR_SHARE`, which goes
  unless something else reads it. `thing` is the id `thought_put_up` carries (8, `EventBus`).
- **`src/ui/hud_lines.gd`** (new, as planned): keeps the things that had a thought to avoid this run,
  from `thought_put_up`'s `about` (the case, asked of `SeenCase` whether it is to avoid; the builder
  confirms the layer in `tools/layer_map.py`), and the rule of section 2 with `WORDS_READ_SECONDS` 2.0
  and `GLOW_LINE_SECONDS` 3.0.
- **`src/ui/texts.gd`**: `GLOW_LINE_CROSS`, `GLOW_LINE`, in place of 5.4's one line.
- **The ledger**: the line counts once a run where the thoughts count, so a lost attempt gives it back
  (`HintLedger.photograph()`, `give_back()`); the builder puts the count where the view can ask it.
- **Tests**: `tests/test_hud_lines.gd` (the line at a floor-strength rim on a thing to avoid; never for
  a harmless thing's rim, a crowd body or a thing never thought about; waiting until her words about it
  have stood 2.0 s; at once with no thought; behind a thought about another thing, and on to the next
  rim; the cross text and the other; once a run, and again after a lost attempt);
  `tests/test_halo.gd` (`rim_lit` at the drawn set, at the floor, and only for a thing wholly in view).
- **The probe** (build 3's, `tests/probes/`): days 1 and 2 on the six seeds, bare and with the crowd,
  and two more walks per seed: one that crosses at the junction box's crosswalk when the dog walker's
  thought goes up, and one that passes the man shouting on the far side. **Numbers to measure**: the
  glow line's up and down ticks, its thing, its case and its text; whether the dog walker's rim draws
  on the crossing walk; how long her words stood before the line took them; any thought that wants the
  line during its three seconds (5152's leaf blower, sighted at 6.4 s while the dog walker's thought
  stands, is one to watch); no frame with two lines of text.
- **Headless check after build 3** (replaces 10's): the glow line on all six seeds of day 1 on every
  walk, at the dog walker on the route's line; never twice in a run without a lost attempt; never two
  lines of text in one frame.
- **By a person playing**: whether a floor rim, 0.2 of full and pale, is seen when the line names it;
  whether "That's why we cross" lands at the moment of crossing.

**Sentences of the plan this replaces**: 5.4 whole ("When", the "A rim at its floor never raises it"
bullet and the closing paragraph); 6.1's row at 19.7 to 21.1 s (it becomes a row at 6.4 to 7.0 s, the
dog walker's rim, "the glow line takes the line from his words after two seconds; the cloud stays", 3
s); 8's `ExcitementHalo` and `EventBus` rows (`clear_rim_lit` at the share becomes `rim_lit` at the
drawn set); 9's `test_hud_lines` and `test_halo` bullets; 10's "After build 3" bullet; pick 14; 2's
sentence "The glow is first lit at the man shouting, as he falls behind her" (it reads "first lit at
half strength").

## 8. Forks, none blocking, with my pick

1. **The rim's strength that raises the line**: any drawn rim (**pick**), against half strength (the
   plan's: after the pass, three seeds of six) or a lower share (still after three seconds inside).
2. **Whose rim**: a thing taught to avoid this run (**pick**), against any event's rim (the food cart
   would be called noise right after "We can squeeze past this one").
3. **Against her words about the same thing**: wait until they have stood 2.0 s (**pick**), against at
   once (the plan's) or after they end (the rim is gone first on most seeds).
4. **The text**: two lines by case (**pick**), against one line for every case.
5. **A lost attempt gives the line back** (**pick**), against once ever.
6. **Day 1** (**pick**); day 2 has no rim on a thing to avoid on the route.
7. **The halo's net from a calm bar** (section 6): its own item (**pick**), against folding it into build 3.
