# The tutorial's thoughts: the joint plan

One plan from two (`design.md`, the Fable planner's; `plan-opus.md`, the Opus planner's), their two
critiques and three rounds of discussion, all kept in `docs/evidence/curly-puffin-plans-2026-12-07/`
(`discussion/r1-fable.md` to `discussion/r3-opus.md`). It
answers the queue entries **striped-llama, the thought bubbles never show while she already does
what they ask** and **sunny-tapir, the tutorial teaches that a halo is noise, and what is shown is
ranked so it never floods**, and holds the answer to **quiet-bison, the thought goes up when an obstacle comes into view** (section 3). It is a design: no code is written here. Every pick is open to the
player's overturn and carries a recommendation (section 12). After three rounds
(`discussion/r3-opus.md` is the last) the two planners agree on all of it (section 13); section
14 is what only the player can decide.

Names used throughout: the **cloud** is the thought bubble over the mother; her **words** are the
same thought as a line on the HUD; the **teaching line** is the HUD's own line for controls and
lessons ("Tap to walk, ..."); the **rim** or **glow** is the halo drawn round a thing while it
charges the baby's meter; the **sound lines** are the three amber lines the cloud can hold beside
its picture; the **exclamation mark** is the danger mark over her.

---

## 1. The player's words

- inbox #2040 in dappled-hawk: "I like the additional words in addition to the thought bubbles.
  but they also might become confusing ... we need to also judge (to some degree) which
  information is more important at any point. we want to avoid alert fatigue." It also asks to
  "not shower the player with too much information".
- inbox #2041 in dappled-hawk: "at the very least I would expect the game to tell me that those are
  sources of noise and they are the reason I should cross the street. the player needs to *learn*
  that a halo means that it's a source of noise".
- inbox #2042 and #2043 in dappled-hawk: no bubble while she already does what it asks; and, added
  to the second, "it shouldn't abruptly go away but after like a second obsolete bubbles can go
  away".
- inbox #2045 in teal-gecko: "triggering a bubble at orange is way too late. the bubble / the
  routing decision should happen when seeing an obstacle. the tutorial should teach which obstacles
  to avoid and which ones are harmless. if the tutorial is reactive in showing thoughts instead of
  proactive it's not really helpful because the player needs to experience the failure to learn at
  which point it's the same as no tutorial".
- Earlier words this plan holds to: a bubble shows "only ... a few times for each new lesson"
  (curly-moose #819); "making the player rely on things that won't exist after the tutorial
  doesn't teach anything" (merry-wombat #1841); timing the man shouting is a lesson of its own
  (gentle-owl #1253); day 2 is still a tutorial day with the loud crash among its lessons
  (cozy-squirrel #1954, minty-dolphin #834); the cloud and the words tell the same thought (inbox
  #1976 in dotted-heron).

---

## 2. The facts

Measured by three probes beside this file (`zz_hint_walk`, `zz_noise_walk`, `zz_sight_walk`,
each a `.gd.txt` and its `_out.txt`, in the evidence folder), walking days 1 and 2 along the route's line on seeds 4400, 5152,
71717, 4431, 5165 and 71808, with the real baby, no crowd and no cars.

**Sight.** The view is 640 by 360 px (`Tuning.VIEW_HALF_EXTENT`), she walks at 92 px/s. A thing is
first in view 132 to 396 px ahead for the things of the lessons. Twenty-five to thirty-seven things
come into view on a walk; nineteen to twenty-five of them are quiet (a field peak of zero).

| Thing | First in view | Beside it | What it does to the meter |
|---|---|---|---|
| Market stall, far sidewalk of day 1's first street | 1.2 to 2.1 s, 338 to 361 px ahead, wholly in view on every seed | 4.9 to 5.8 s, 128 px across | nothing: its field ends at 64 px (`event_catalogue.gd:1383`) |
| Dog walker, sent toward her down her own sidewalk (met on every seed) | 6.4 to 7.1 s, 132 to 221 px ahead (wholly in view on three seeds, 1.1 s before he is beside her; by the half-second fallback on three, 2.4 s before) | 8.2 to 8.8 s, 3 px | 33 a second at the far lane of her sidewalk; his rim is at half strength or more on all six seeds for 0.4 s, from 8.6 or 9.2 s, 53 px from her, at a net of 7.9; reach 105 px (`:901`) |
| Delivery van (day 1), repair van (day 2), silent | 10.4 s, 168 px on seeds 4400, 4431, 71808 (day 2: 10.3 s, 177 px); 10.7 s, 195 px on the others | 11.9 s or 14.2 s | nothing; on the first three seeds it stands on the sidewalk straight ahead of her and leaves 26 px of room (day 2: 24 px), under her own width of 28 px; on the others her way has already turned across and the van is 112 px from it |
| The man shouting, pacing day 1's last street | 16.1 to 17.5 s, 150 to 238 px ahead (wholly in view on five seeds, by the fallback on one) | 17.8 to 21.3 s, 16 px (119 px on seed 4400) | top rate 8.9 to 20.0 a second; net 0.0, 0.0, 13.6, 18.1, 19.9 at the same 16 px pass, 2.7 from 119 px across; field 20/45/210 px beating every 5 s (`:847`) |
| Food cart, at the curb of her sidewalk on day 2 | 3.5 to 4.0 s, 345 to 371 px ahead | 8.4 to 9.3 s, 16 px | 10 a second for 0.7 s; net 0.0 on all six seeds; rim at its floor strength |
| The loud crash, in the mouth straight on at day 2's bend | 5.5 to 6.1 s, 396 px ahead, by the half-second fallback on every seed (it is never wholly in view) | never nearer than 279 px, at 6.8 to 7.4 s | nothing on the route: its field ends 96 px from it (`:2837`) |
| Leaf blowers off her route (day 1, five seeds) | 9.0 to 16.7 s | 112 to 176 px | 1.2 to 11.4 a second; rim lit 0.6 to 2.5 s |

**What the game does today.**

- The loud-thing bubble waits for the amber caret, which needs a projected cost of 40 points
  (`Tuning.EXPECTED_IMPACT_POINTS`). On the twelve walks the highest was 12.4 for a lesson. It
  showed once in six hint walks.
- Use-the-crosswalk goes up 0.9 s into the walk on a carriageway tile on four of six walks while
  she is headed onto the stripes, and stands four seconds onto the far sidewalk.
- Cross-the-street goes up for a scaffold in an alley 48 px off her line (day 1, seed 5152, 7.8 to
  11.8 s), because `EventManager.bodies_on()` (`event_manager.gd:530`) reaches out by the body's
  solid reach, and it covers the dog walker's whole pass. On day 2 it goes up at 7.2 to 7.8 s on
  all three hint-walk seeds, about a second before the food cart.
- A rim is drawn for any source charging above 1.0 a second (`ExcitementHalo.CONTRIBUTION_FLOOR`,
  `src/ui/excitement_halo.gd:44`), at a floor strength while its net is zero (`MIN_MAGNITUDE`,
  `:94`). The man shouting's rim stays at that floor on two of six seeds. A rim at half strength
  or more (a net of about 3.7 points) is lit on day 1 by the dog walker's on all six seeds, for
  0.4 s from 8.6 or 9.2 s (a net of 7.9), at 53 px from her and 0.4 s after his nearest approach, so
  he is already behind her when it first reaches half strength, and by the man shouting's on three
  of the six, for 0.9 to 1.8 s as he falls behind her (from 19.7 s on seeds 71717 and 5165, from
  21.1 s on seed 4431). The glow is first lit at the dog walker, as he passes.
- The exclamation mark wins over every bubble (`src/player/hints/hint_watch.gd:8`).
- A lost attempt gives the day's bubble shows back (`HintLedger.photograph()` and `give_back()`,
  `src/run/hint_ledger.gd`).

**The man shouting across his beat** (172 arrivals over 86 s on an empty street; his field beats
between 0.25 and 1.0 of its 20 a second every 5 s, and he paces 256 px at 30 px/s, turning at each
end). Timing a pass pays when she meets him and not when she overtakes him. Meeting him on his side
(16 px) costs 0.3 points at the trough of his beat against a mean of 11.2 untimed (21.7 at the top);
on the far side (119 px) it costs minus 5.7 at the trough against a mean of 2.5 (10.4 at the top).
Overtaking him on his side costs 21 to 22 at every phase of the beat, since she is inside his reach
6.8 s, longer than a beat. Whether she can choose the phase she meets him at is not measured.

The measurement is `tests/probes/curly_puffin_sight.gd` and its evidence folder
`docs/evidence/curly-puffin-sight-and-beat-2026-12-06/`; a spread row such as the stall is wholly in
view on every seed, and the dog walker is met on every seed (the director's siting depends on the view
being told where she is each tick; a probe that does not tell it meets him on three of six). The
focus explains the meeting rate and not the rim: with the focus not told, his rim still reaches half
strength on three seeds of three (0.3 s, 70 px from her, a net of 4.7), so the old figure of a rim
never at half strength, net at most 1.4, is reproduced by neither mode.

**Not measured:** a player who arrives on the near side of the van's street; the walks with cars on;
every bubble's up, obsolete and down ticks (build 1's).

---

## 3. The rule at sight

### 3.1 The moment

**A thought about a thing goes up the first time the thing is in view ahead of her.** In view is the
whole of its drawn box inside the view (`VisibleView.sees_all()`, the test a warning is already
held to); a row that has been partly in view for 0.5 s without ever being wholly so counts too.
Ahead is within `AHEAD_COSINE` (0.3) of her facing. Never the amber caret, never a rim, never a
cost (inbox #2045 in teal-gecko).

**No thought about a thing goes up on a day before her first step of that day**; a thing already in
view then counts as first seen at that step. Until she has walked, the walking line is the one
thing she needs to read.

### 3.2 The way she walks

Everything is judged against **her way**: the sidewalk she walks for the next ten tiles. On a
tutorial day that is the route's line; on any other day it is her own sidewalk continued straight
on through junction boxes. One rule serves every day (merry-wombat #1841).

### 3.3 What a thing is

A thing **reaches her way** when its field's rate, at the top of its beat, is above the walking
decay (`Tuning.EXCITEMENT_DECAY_WALKING`, 6.0 a second) everywhere across her sidewalk where it
comes nearest: the rate is read at the middle of the lane of her sidewalk furthest from the thing,
the lane a careful pass walks. Under the decay there, walking past nets recovery, which is the
catalogue's own reason the food cart is no wall: 10 a second beside it, 4.7 at the far lane's
middle, 32 px off (`Field.falloff()`, `src/field.gd:59`).

| Case | When | Cloud | Her words (drafts) | Comes down early when |
|---|---|---|---|---|
| **Cross** (to avoid) | it reaches her way, and the far sidewalk is past its reach and open, with a crosswalk within ten tiles | the thing, with the sound lines | "That's loud. Let's cross at the crosswalk." | she is on the stripes or the carriageway headed across, or on the far sidewalk, or it is behind her |
| **Between** (to avoid) | it reaches her way and the far sidewalk too, its field beats, and she meets it (it is not going the way she walks) | the thing, with the sound lines | "Loud in bursts. Let's pass between them." | it is behind her |
| **Keep away** (to avoid) | it reaches her way, none of the above (a thing whose field beats that she would overtake is one) | the thing, with the sound lines | "That's loud. Let's keep our distance." (`Texts.THOUGHT_LOUD`, as built) | it is behind her |
| **Not that way** (to avoid) | it is loud, stands on the street ahead, and her way turns off before its noise reaches her (so only where a route is known; with none her way runs straight on and the thing is one of the three above) | the thing, with the sound lines | "That's loud. Let's not go that way." | never: it stands its time |
| **Fine, far** (harmless) | it is loud, stands on the street she walks, and does not reach her way | the thing alone | "Loud, but across the street. We're fine." | never |
| **Fine, room** (harmless) | it stands on her own sidewalk, leaves her room, and does not reach her way | the thing alone | "We can squeeze past this one." | never |
| **Fine, quiet** (harmless) | it has no field, stands on her own sidewalk and leaves her room | the thing alone | "That one is quiet. We can walk past it." | never |
| **It shuts her sidewalk** | a solid body on the sidewalk straight ahead leaves her no room (3.5) | the crosswalk's stripes with the blue arrow, as built | "The sidewalk is blocked. Let's cross the street." (as built) | 4.2 |

- **Between** is the orchestrator's pick, open to the player's overturn: timing him is the player's
  lesson (gentle-owl #1253), and meeting him at the trough costs 0.3 against a mean of 11.2 on his
  side and minus 5.7 against 2.5 on the far side, while overtaking him costs 21 to 22 at every phase
  (section 2). Whether she can time a meeting is not measured.
- **Leaves her room**: the widest gap between its solid body and an edge of her sidewalk is at
  least her own width (twice `Tuning.PLAYER_BODY_RADIUS`, 28 px).
- **Nothing else is named**: a quiet thing off her sidewalk (it is no obstacle), a loud thing on
  another street that does not reach her way, a checkpoint's hut, post or boom (the hut has its own
  thought), anything that chases her, a thing with no picture, the crowd.
- **The sound lines mean one thing: this will reach her, keep off.** A harmless thing is the
  picture alone, as the guard hut's cloud already is, so the cloud and the words tell the same
  thought (inbox #1976 in dotted-heron).

The seven things of days 1 and 2 sort as their lessons mean: the stall *fine, far*; the dog walker
*cross* (105 px against 128 px across); the vans *it shuts her sidewalk* where they stand straight ahead on her way and nothing where her way
has already crossed; the man shouting *between* when she meets him and *keep away* when she would
overtake him (10.3 to 16.2 a second at the far sidewalk's far lane); the crash *not that way*; the food cart *fine,
room*.

### 3.4 How often

- A thought about a thing counts in the run's ledger under its hint and the thing's row
  (`walk_wide/dog_walker`): **once a run**. A lost attempt gives it back, as the ledger does for
  every hint, so a retried day teaches again.
- *Fine, quiet* counts under its case, not its row, three a run (`Tuning.HINT_SHOWS_PER_LESSON`):
  scaffolds, skips and vans are one lesson.
- That is "a few times for each new lesson" (curly-moose #819).
- A harmless thought does not go up within `REST_SECONDS` (2.0) of another thought coming down.

### 3.5 Cross the street

Asked when a solid body that leaves her no room stands on the sidewalk straight ahead of her, in
view, within ten tiles, the look running on through a junction box; the far sidewalk is open and a
crosswalk lies within ten tiles. Not for a body beside her sidewalk, in an alley or at the curb
with room left. This removes both false bubbles of section 2 and puts the vans' thought 1.6 s
before the box on the seeds where they stand ahead (10.3 s against 11.9 s). Behind a thought to
avoid on her own sidewalk it waits (5.1).

---

## 4. No bubble while she already does it, and how a bubble leaves

### 4.1 The rules (every day, every bubble)

1. **Not asked while she already does it.** Each watcher owns its test (4.2) and does not ask
   while it holds.
2. **Obsolete, then a second, then gone.** When a standing bubble's test starts to hold, its time
   left becomes at most `OBSOLETE_SECONDS` (1.0). If the test stops holding before the fade
   begins, the bubble has its time back.
3. **Every bubble ends in a fade.** The last `FADE_SECONDS` (0.4) of any bubble's time, timed out
   or obsolete, the cloud and her words fade together. Nothing is asked of a fading bubble.
4. **An arrow is true or it is not there** (inbox #1830 in jolly-llama). An arrow that becomes
   untrue comes off that tick, and the bubble becomes obsolete. An arrow she is following is true
   and stays to the end.
5. **Unchanged:** a bubble stands `SHOW_SECONDS` (4.0); a higher thought replaces a lower one at
   once; the exclamation mark hides the bubble at once; a bubble down before
   `COUNTED_AFTER_SECONDS` (1.0) gives its show back.

### 4.2 Each hint's test

| Hint | Not asked, and obsolete, when | Arrow untrue when |
|---|---|---|
| Use the crosswalk | she is off the carriageway, or on it headed onto the stripes (stripes within `TOWARD_STRIPES_TILES`, 4, along her facing) | - |
| Cross the street | she is on the carriageway or the stripes, or is stepping toward the carriageway the arrow's way | she is on the far sidewalk, or the way across has changed |
| Turn back | as built: she walks away from the barrier | - |
| Wrong way | as built: she has walked the arrow's way `WALKED_BACK_PIXELS` (8) | the way to the route has changed |
| A thing to avoid | the case's own test (3.3) | - |
| A harmless thing, the park in view, the chalk mark, the guard hut | never: a thought that asks no move stands its time | - |
| The way to the park at the start | she has left her doorstep (5.3) | - |

---

## 5. What is shown at once

### 5.1 The order

| Rank | Channel | Rule |
|---|---|---|
| 1 | The world's own marks: the exclamation mark, carets, rims, screen-edge badges, the home and task arrows, meters | never held back for a thought or a line; the exclamation mark hides the cloud |
| 2 | A thought, one at a time, in the order below, with her words | a higher one replaces a lower one; one that loses goes up when the column frees, if its thing is still ahead and its test does not hold |
| 3 | The teaching line | covered while a thought's words stand |

**One line of text at a time** (inbox #2040 in dappled-hawk): her words and the teaching line share
one place, and `HudLines` says which stands.

**The thoughts, highest first:**

1. turn back; 2. wrong way: she is against a barrier or off the route;
3. use the crosswalk: cars end the day;
4. a thing to avoid on her own sidewalk: the meter, closing at walking pace or faster;
5. cross the street: a detour;
6. a thing to avoid elsewhere, *not that way* included;
7. a harmless thing;
8. the way to the park; 9. the chalk mark; 10. the guard hut.

A new channel takes its place in this order before it is built.

### 5.2 The teaching line and a thought

- A teaching line that is up when a thought's words go up is covered; its clock keeps running, and
  it shows again if time is left.
- A teaching line asked for while a thought stands waits to start: the pause lesson, and the
  glow's line except where 5.4 lets it take the line.
- The run lesson, which a chaser's warning raises, takes the line from a thought's words: it is an
  instruction about danger.

### 5.3 Day 1's start thought

The way-to-the-park thought at the start ("A park will get her to sleep.") goes up only if she is
still on her doorstep `ON_THE_DOORSTEP_SECONDS` (8.0) into having control, counted by its own
watcher: the walking line's seven seconds and a beat. Walking the route's way shows nothing (inbox
#2043 in dappled-hawk); walking any other way is the wrong-way bubble's, as built.

### 5.4 The glow's line

The teaching line says **"The glow shows what's too loud for her."** (draft), once a run and not
once the control lessons are learned.

- **When:** the first time a rim is lit at half its strength or more (`CLEAR_SHARE` 0.5, a net of
  about 3.7 points) on a thing wholly in view, while no thought stands **or the standing thought is
  about that very thing**. In the second case the line takes the line from her words and the cloud
  stays: the cloud, the rim and the line then name one thing. A strong rim is lit while she is
  close to its thing, which is when that thing's thought stands, so a line that waited behind it
  would never be said.
- **How long:** once up it stands `GLOW_LINE_SECONDS` (3.0), whatever the rim and the thought then
  do: on the measured walks a strong rim lasts one to two seconds. A thought that asks a move
  (ranks 1 to 5 of 5.1) takes the line from the glow's line, which ends there, as the run lesson
  takes it from a thought: the cloud and the words never differ for a move (inbox #1976 in
  dotted-heron). Any other thought shows its cloud at once and its words when the line ends.
- **Behind a thought about another thing it waits**, and if the rim goes out first it waits for the
  next.
- A rim at its floor never raises it, so it is not said of the food cart, the dog walker's first
  second, or a far leaf blower.

On the route's line this is said on all six seeds, at the dog walker, as he passes: his rim reaches
half strength 0.4 s after his nearest approach, for 0.4 s, while his own thought stands (it stands
until 1 s after he is behind her), and the line takes the line from his words while the cloud stays.
The glow is therefore taught after the meeting, not as a warning before it. It is
once a run, so the man shouting's rim at half strength, on three seeds of six, does not say it again.
Fork 14.2 is the way to teach the glow at first sight, before a rim is lit.

---

## 6. Days 1 and 2, in order

Times are the measured first sights on the route's line; which thought holds the column is this
plan's reasoning, to be confirmed by build 2's probe.

### 6.1 Day 1

| When | What she meets | Shown | Stands | Taught as |
|---|---|---|---|---|
| 0.0 s | dawn, after the opening shot | the walking line, 7 s; the start thought only after 8 s on the doorstep | - | - |
| 1.2 to 2.1 s | market stall across the street | the stall alone; "Loud, but across the street. We're fine." The walking line is covered and returns at 5.8 s for its last second | 4 s | harmless |
| 6 to 17 s | scaffolds, skips, moving vans, cafe tables off her sidewalk | nothing | - | - |
| 6.4 to 7.1 s | dog walker, 132 to 221 px down her sidewalk | the dog walker with the sound lines; "That's loud. Let's cross at the crosswalk." | until 1 s after he is behind her | to avoid |
| 8.6 or 9.2 s | his rim at half strength, as he passes: he is 53 px from her and 0.4 s past his nearest approach, for 0.4 s | the glow's line takes the line from his thought's words; the cloud stays | 3 s | - |
| 9 to 17 s | a leaf blower on the street straight ahead, where her route turns off it (day 1 on 5152, 71717 and 4431; day 2 on 4431): at first sight its noise reaches her route's line at 0.0 to 5.6 /s, under the walking decay of 6 /s, and the street it stands on is the one straight on | the blower with the sound lines; "That's loud. Let's not go that way." (*not that way*, 3.3) | 4 s | to avoid |
| 10.1 to 10.4 s (4400, 4431, 71808) | delivery van on her stretch, leaving 26 px of the 28 she needs; the far side is open and a crosswalk is near | nothing: she stands on the junction's corner square, whose `pavement_inward` is zero, which cross-the-street counts as already crossing (rule 4.1, build 1's pick) | - | - |
| 10.4 to 10.7 s (5152, 71717, 5165) | the same van, first seen once she stands on that corner square | nothing: she is doing it | - | - |
| - | the crossing with cars | use-the-crosswalk only if she steps onto the carriageway away from the stripes; a closing car's exclamation mark hides any bubble | as 4.2 | - |
| 16.1 to 17.5 s | the man shouting | him with the sound lines; "Loud in bursts. Let's pass between them." when she meets him, "That's loud. Let's keep our distance." when she would overtake him | until 1 s after he is behind her | to avoid |
| 20 to 24 s | the park in view | the way-to-the-park thought, as built | 4 s | - |

### 6.2 Day 2

| When | What she meets | Shown | Stands | Taught as |
|---|---|---|---|---|
| 0.0 s | dawn | nothing: no walking line, no start thought on a route walked again | - | - |
| 3.5 to 4.0 s | food cart at the curb of her sidewalk | the cart alone; "We can squeeze past this one." | until the crash cuts it, about 2.8 s | harmless |
| 5.5 to 6.1 s | the loud crash straight on at the bend, first sighted by the half-second fallback | the crash with the sound lines; "That's loud. Let's not go that way." | 4 s, across the turn | to avoid |
| 10.3 s or 10.7 s, by the seed | repair van | nothing, as day 1's van: it is first seen from the junction's corner square | - | - |
| - | day 1's park, spoiled | nothing new (section 14) | - | - |
| - | the dead end on the spur; the new park | turn back, and the way to the park, as built | as built | - |

---

## 7. Decisions kept, and sentences overturned

**Kept:** the cloud holds a picture and at most one sign, no words (speckled-egret P1, P2); a
picture is the thing as the street draws it; the exclamation mark wins her column; a rim is drawn
only for a cost being charged now (PLAYTEST-112 2) and this plan draws none ahead of time; turn
back waits for the press, since said at first sight of a barrier it tells her she is going wrong
while she is still right (speckled-elk #1811), and inbox #2045 is about noise and harmless
obstacles, so it does not reach this bubble; the wrong-way bubble every time (gentle-owl #1253);
no aid that exists only in the tutorial (merry-wombat #1841).

**Overturned, each sentence named:**

| Sentence | Where | By |
|---|---|---|
| "a bubble whose arrow stops being true comes down at once" | `docs/EVENTS.md`, the thought bubble's row; cues skill | inbox #2043, the addition: the arrow comes off at once, the bubble a second later |
| "on the junction box's corner square where every crosswalk begins, on the stripes and on the road the arrow is still true and the bubble stays up" | `docs/EVENTS.md`, the same row; speckled-egret's pick from dappled-newt | inbox #2043 |
| the walk-wide bubble's amber trigger ("a noise to walk wide of", "beside the thing under the amber caret"); the watcher's own sentence that it and the caret never disagree | `docs/EVENTS.md`; cues skill; `walk_wide_watcher.gd`; record grassy-beaver-quiet-egret | inbox #2045 |
| "a body of any kind" closes her sidewalk; `LOOK_AHEAD_TILES` 4 | `docs/EVENTS.md`; `cross_street_watcher.gd` | inbox #2045, and the false bubbles of section 2 |
| "Existing cues only, and the bubbles' counts stay three a run" | sandy-hawk, pick 7 | inbox #2045: day 2 gains the crash's and the cart's thoughts |
| her words stand "in a second label above the teaching line" | `docs/EVENTS.md`; cues skill; record amber-yak-coral-panda (a pick) | inbox #2040 |
| the man shouting gets no bubble | the orchestrator's sketch under gentle-owl #1253 | inbox #2041 names him |

---

## 8. Classes and layers

Layers as `tools/layer_map.py` lists them. A dependency points down only.

| Piece | Layer | What it is |
|---|---|---|
| `HerWay` (new, `src/player/hints/`) | simulation | The sidewalk she walks for the next ten tiles: built from the map, her place and facing, and the walk's route when there is one. Answers the least distance from the way to a point, whether a tile is on it, and which street it runs along. Made once a look and handed on. |
| `FarSidewalk` (new, drawn out of `CrossStreetWatcher`) | simulation | Her stretch of sidewalk, the stretch across, the way across, and whether crossing is an answer (open, a crosswalk within ten tiles). |
| `SeenCase` (new) | simulation | The cases of 3.3 and each one's id, as `HintKind` is for hints. |
| `SeenThings` (new) | simulation | Looks every `LOOK_EVERY_SECONDS` (0.1): asks `EventManager.rows_in_sight()`, sorts each row into its case against `HerWay` and `FarSidewalk`, and answers "the nearest thing ahead in these cases, not yet spent". Offers nothing before her first step of the walk. The one place a thing's case is decided. |
| `SeenThingWatcher` (new; replaces `WalkWideWatcher`) | simulation | One class, three instances by configuration: to avoid on her own sidewalk, to avoid elsewhere (both hint `walk_wide`), harmless (hint `walk_past`, new). Subject is the thing's silhouette. |
| `HintWatcher` | simulation | Gains `is_obsolete(frame)` (false by default), `about()` (the case's id, empty by default), `thing()` (the id of what it is about, zero by default), `counted_as()` (the ledger's id, the hint's by default) and `shows_a_run()`. `is_over()` means only "the arrow is no longer true". |
| `HintWatch` | simulation | The obsolete second, its cancelling, the fade's start, the arrow off, the rest before a harmless thought; counts under `counted_as()`. |
| `ThoughtBubble` | simulation | `fade_to(share)`; `put_up()` resets it. |
| `EventManager` | simulation | `rows_in_sight()`, beside `doors_in_sight()`; `bodies_on()` no longer reaches out by the solid reach for the sidewalk test (or its caller asks for bodies whose centre is on the stretch). |
| `EventInstance` | simulation | `loudest_at(point)`: its field's rate at a point at the top of its beat, through `Field.falloff()`; `beats()`: whether its field pulses. An event is asked through its one interface. |
| `EventBus` | model | `thought_put_up(hint, direction, about, thing)`; `thought_leaving(seconds)`; `clear_rim_lit(lit, thing)`. `thing` is the id of the node the event and its noise source both stand on, zero for a thought about no thing; the builder confirms `ExcitementSource`'s body is that node. |
| `HintSigns`, `HintPictures` | simulation | The sound lines by case (to avoid), none for harmless. |
| `HintWords` | view | `line_for(hint, direction, about)`; `every_line()` lists the new lines. Never reads a case from a direction. |
| `HudLines` (new, `src/ui/`) | view | The one place that says which of her words and the teaching line stands (5.1, 5.2), and holds the glow's line until its moment, comparing the lit rim's thing with the standing thought's (5.4). |
| `HUD` | view | Hands both labels through `HudLines`; fades her words on `thought_leaving`. `_stack_the_thought()` goes. |
| `ExcitementHalo` | view | Emits `clear_rim_lit` with the thing when whether a rim at `CLEAR_SHARE` is lit in view changes. |
| `Texts` | data | The new lines of 3.3 and 5.4. |
| `Tuning` | autoload | Nothing new: every new number is a constant of the class that uses it. |

---

## 9. Tests

Each suite tests its one module with fakes (writing-tests).

- `tests/test_her_way.gd`, `tests/test_far_sidewalk.gd` (new): the way on a hand-drawn route and
  with none; through a junction box; the way across; crossing as an answer.
- `tests/test_seen_things.gd` (new), with a fake event manager and view: each case of 3.3 from a
  row's field and place; the decay at the far lane of her sidewalk as the line between to avoid and harmless; nothing offered before her first step, and a thing in view then first seen at that step; first sight by the
  whole box, and the half-second fallback; nothing named of the kinds 3.3 excludes; a spent thing
  is not offered.
- `tests/test_hint_watchers.gd`: each hint's test of 4.2, as "not asked" and as obsolete;
  cross-the-street for a no-room body straight ahead through a box, not for a body in an alley or
  at the curb with room; the three seen-thing instances.
- `tests/test_hint_watch.gd`: the obsolete second; its cancelling before the fade and not after;
  the fade's signal; an untrue arrow off at once and a true one kept; the order of 5.1; the rest
  before a harmless thought; counting under `counted_as()`; the bus's `about`.
- `tests/test_thought_bubble.gd`: the fade, and `put_up()` resetting it.
- `tests/test_hint_words.gd`, `tests/test_hint_signs.gd`, `tests/test_texts_catalogue.gd`: a line
  and a sign for every case.
- `tests/test_hud_lines.gd` (new): one line at a time; the covered line's clock; the waiting
  line; the run lesson taking the line; the glow's line once a run, taking the line from her words when the
  rim's thing is the thought's, waiting behind a thought about another, standing its three seconds
  when the rim goes out or a thought that asks no move goes up, ending at once for one that asks a
  move.
- `tests/test_hud.gd`: the labels through `HudLines`; her words fading; every new line fits and
  is warmed.
- `tests/test_halo.gd`: `clear_rim_lit` at the share, not at the floor.
- `tests/test_event_manager.gd`: `rows_in_sight()`; the sidewalk test without the reach.

---

## 10. Headless checks, and what a person judges

**Headless, by the builder** (`tools/test.sh probes/<name>.gd`, one Godot at a time):

- **Build 0's probe** (`tests/probes/curly_puffin_sight.gd`, its output in the evidence folder
  `docs/evidence/curly-puffin-sight-and-beat-2026-12-06/`): for each seed, day and thing, the first
  tick wholly in view, her distance to it and to the nearest crosswalk, its rate at her way and the
  case it sorts into. Build 2's probe adds every bubble's up, obsolete and down ticks, the
  near-side arrival at the vans' street, and the walks with cars on.
- **After build 1:** no use-the-crosswalk bubble on a walk along the line; no bubble standing on
  the far sidewalk longer than its second.
- **After build 2:** section 6's tables reproduced on the six seeds, the differences reported; no
  cross-the-street bubble for the alley's scaffold or the food cart; the crash named on all six.
- **After build 3:** never two lines of text in one frame; the glow's line on the seeds with a
  rim at half strength and on no other.
- The run log says each thought's hint, row and case, and "obsolete after N s". A GoatCounter
  event for whether she crossed after a thought to avoid is not built unless the player asks for
  it.

**By a person playing:** whether a thought at first sight is read in time; whether a bare picture
reads as harmless; the second and the fade; whether day 1's five thoughts in half a minute are too
many; the crash's thought across the turn; every line's words; whether the glow's line lands.
First pictures come back early in each build's pull request: a still of each new cloud at its
first sight, and a burst of one obsolete second.

---

## 11. The builds, in order, with their files

Strictly one after another: builds 1 to 3 share `hint_watch.gd`, `hud.gd`, `event_bus.gd` and
`docs/EVENTS.md`.

0. **Measure** (no game change). The probe of section 10, and three passes of the man shouting
   (his side meeting him, his side overtaking him, the far side) across the beat of his shout.
   Files: `tests/probes/curly_puffin_sight.gd`, the evidence folder
   `docs/evidence/curly-puffin-sight-and-beat-2026-12-06/`.
1. **striped-llama: not while she does it, the obsolete second, the fade** (section 4).
   Files: `src/player/hints/hint_watcher.gd`, `hint_watch.gd`, `thought_bubble.gd`,
   `use_zebra_watcher.gd`, `cross_street_watcher.gd`, `turn_back_watcher.gd`,
   `back_to_route_watcher.gd`, `src/autoload/event_bus.gd`, `src/ui/hud.gd`; their suites;
   `docs/EVENTS.md`, `docs/TELEMETRY.md`, the cues skill.
2. **sunny-tapir, the things in sight** (section 3).
   Files: new `her_way.gd`, `far_sidewalk.gd`, `seen_case.gd`, `seen_things.gd`,
   `seen_thing_watcher.gd`; `walk_wide_watcher.gd` deleted; `cross_street_watcher.gd`,
   `hint_kind.gd`, `hint_signs.gd`, `hint_pictures.gd`, `hint_watch.gd`, `hint_watcher.gd`;
   `src/events/simulation/event_manager.gd`, `event_instance.gd`; `src/simulation_builder.gd`;
   `src/autoload/event_bus.gd`; `src/ui/hint_words.gd`, `hud.gd`, `texts.gd`; suites;
   `docs/EVENTS.md`, the cues skill.
3. **sunny-tapir, what is shown at once** (section 5).
   Files: new `src/ui/hud_lines.gd`; `src/ui/hud.gd`, `excitement_halo.gd`, `texts.gd`;
   `src/autoload/event_bus.gd`; `src/player/hints/way_to_park_watcher.gd`; suites;
   `docs/EVENTS.md` ("What is shown at once"), the cues skill.

The dog walker's earlier send (section 14) is a build of its own, built on both planners' recommendation and open to the player's overturn: the hold on his send is the orchestrator's design and not the player's words, so the build-first rule applies (inbox #1831 in dotted-raven).

---

## 12. The picks, each open to the player's overturn

1. First sight is the whole drawn box in view, with a half-second fallback for a row never wholly
   in view. *Instead of* any part in view: a sliver at the edge matches no picture.
2. To avoid is "above the walking decay at the far lane of her sidewalk". *Instead of* any noise
   that reaches her, the rate beside the thing, or a table of lessons.
3. The sound lines stand beside a thing to avoid only; harmless is the picture alone.
4. The cases and their lines (3.3); every line is a draft.
5. Once a run for a hint and row; *fine, quiet* three a run for the case.
6. A harmless thought waits two seconds after another thought.
7. Cross-the-street only for a body that leaves no room, from first sight, through a box.
8. The obsolete second is 1.0 s, cancelled if she stops doing it before the fade; the fade is
   0.4 s, for every bubble.
9. An untrue arrow comes off at once; a followed arrow stays.
10. A thought that asks no move stands its four seconds.
11. The order of 5.1.
12. One line of text; her words cover the teaching line, whose clock runs on; the run lesson takes
    the line.
13. The start thought after eight seconds on the doorstep.
14. The glow's line: on the teaching line, once a run, at a rim of half strength; it takes the
    line from the words of the thought about that thing, and stands three seconds unless a thought
    that asks a move takes the line.
15. A tutorial day uses the route's line as her way and is otherwise the same rule as every day.
16. No thought about a thing before her first step of the day.
17. The *between* case, for a thing whose field beats that she meets, and *keep away* for one she
    would overtake: the orchestrator's pick, with build 0's figures as the reason (3.3).

---

## 13. Still disagreed

Nothing. The six points of the draft are settled in `discussion/r2-opus.md` and
`discussion/r3-fable.md`: the test for "to avoid" is read at the far lane of her sidewalk (3.3);
a loud thing that is fine is the picture alone (3.3); her words cover the teaching line and no
thought about a thing comes before her first step (3.1, 5.2); a thing to avoid on her own sidewalk
ranks above cross-the-street and one elsewhere below it (5.1); the quiet things count by the case
(3.4); *not that way*, the three watcher instances and the covered line's clock stand as written.

Round 3 added the glow line's three seconds (5.4; a strong rim lasts 0.4 to 1.8 seconds on the
measured walks) and kept the vans' thought at the van's first sight (6.1). The Opus planner signs both in `discussion/r3-opus.md`, with
the amendment now in 5.4 that a thought asking a move takes the line from the glow's line, and
adds its picks on forks 14.2 and 14.4. Both planners stand behind the whole plan.

---

## 14. For the player

Five forks. None blocks builds 0 to 3, which are built on the recommendation.

### 14.1 Send the dog walker earlier?

- **What it is.** The dog walker is the man with the barking dog whom day 1 sends toward her down
  her own sidewalk on its second street. On every measured walk (all 24 seeds) he is first in view
  132 to 221 px away, mid-block, and reaches her 1.1 to 2.4 s later (1.1 s where he is wholly in view
  at once, 2.4 s where only the half-second fallback sights him); the nearest crosswalk is 49 to
  89 px from her when he appears, within a second's walk, and the crosswalk is behind her by the
  time he reaches her.
- **What it collides with.** Inbox #2045 asks that the routing decision come when the obstacle is
  seen, never after the failure. No thought can give her a move in 1.1 to 2.4 s that outlasts the walk to a crosswalk she passes within a second. How he is sent today is a
  recorded design (record grassy-beaver-golden-puffin): he is held back and sent just out of sight
  as she nears his street.
- **Yes costs** a change to the director that sends him, so that he is in view from the junction
  box where the crosswalk is, and a new measurement of that lesson across the seeds. A build of its
  own.
- **No costs** nothing to build: his thought still goes up at sight and names him as noise, with
  "Let's cross at the crosswalk." said when she can no longer do it. She learns by walking into
  him, which is what #2045 names as no tutorial.
- **Still needed on the measured lead.** His lead is 1.1 s on the seeds where he is wholly in view at
  once and 2.4 s where only the fallback sights him, and the crosswalk is within a second of her on
  every seed, so the lead does not give her time to read the thought and cross at it. The
  recommendation stays.
- **Recommended by both planners: yes.**

### 14.2 Draw the thing wearing its glow inside the cloud?

- **What it is.** The cloud of a thing to avoid would show the thing with its rim drawn round it,
  beside the sound lines, so the glow is taught at first sight.
- **What it collides with.** A rim is drawn only for a cost being charged now (PLAYTEST-112 2), and
  the cues skill says nothing else gets a halo by analogy. Against that: inbox #2041 asks that the
  player learn the halo means noise, and on the measured walks a rim strong enough to notice is lit
  on the dog walker's, 53 px from her and after he has already reached her, for 0.4 s on all six
  seeds, and on the man shouting's, after she has already passed him, for 0.9 to 1.8 s on three of six; a player who crosses as told may
  never see one.
- **Yes costs** a widened rule for where a rim may appear (in the cloud, as a picture of the cue),
  and a drawn rim on each cloud picture. The glow's line of 5.4 is built either way.
- **No costs** the certainty: the glow is then taught only by the line of 5.4, on the walks where a
  strong rim happens to light.
- **Recommended by both planners: yes**, as its own small build after build 3.

### 14.3 A sign for "harmless"?

- **What it is.** A harmless thing's cloud is the picture alone; a thing to avoid has the sound
  lines. With her words unread, harmless is told only by the sound lines being absent.
- **What it collides with.** The cloud and the words should tell the same thought (inbox #1976 in
  dotted-heron). A new sign is a new word in a vocabulary kept short (cues skill). A crossed-out
  obstacle, from the player's earlier list of bubbles, would read as "blocked", which is
  cross-the-street's meaning.
- **A tick costs** one new sign, drawn and explained, on every harmless cloud.
- **None costs** the risk that a bare picture reads as a question; play would show it.
- **Recommended by both planners: none for now**, and the tick only if play shows the bare picture
  is not read.

### 14.4 Put a quiet thing on the tutorial's sidewalk?

- **What it is.** Inbox #2045 asks the tutorial to teach which obstacles are harmless. Days 1 and 2
  teach two: the stall across the street and the food cart. Both make noise. Neither day puts a
  silent thing (a scaffold, a skip) on her own sidewalk with room to pass, so "That one is quiet.
  We can walk past it." is first said on a later day, or by chance.
- **What it collides with.** The lessons and their order are the player's (gentle-owl #1253,
  minty-dolphin #834); a seventh thing on day 1 also adds to what is shown in its half minute
  (inbox #2040).
- **Yes costs** a change to the lessons' layout and one more thought on that day.
- **No costs** nothing to build; the lesson waits for day 3 or later.
- **Recommended by both planners: no for day 1, yes for day 2**, where the walk has three thoughts
  against day 1's five.

### 14.5 A thought for day 2's spoiled park?

- **What it is.** On day 2 the park she reached on day 1 has loud things standing in it. Today that
  is shown by those things, their rims and the meter. A cloud of the park's tree with the sound
  lines was proposed once and set aside (record minty-badger).
- **What it collides with.** The record sandy-hawk kept day 2's park to the existing cues; under
  this plan each loud thing in the park already gets its own thought at sight if it reaches her
  way, which may be enough.
- **Yes costs** one more picture and case, and one more thought on day 2.
- **No costs** nothing; the things in the park speak for themselves.
- **Recommended by both planners: no.** The Fable planner adds: look again after build 2's
  pictures of day 2.
