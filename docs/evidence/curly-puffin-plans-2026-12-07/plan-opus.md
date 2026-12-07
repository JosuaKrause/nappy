# The tutorial's thoughts: what shows, when, how and why (the Opus plan)

The Opus planner wrote this plan independently of the Fable plan, as the brief asks. It covers days 1 and 2 of the
tutorial. It answers queue entry **sunny-tapir** ("the tutorial teaches that a halo is noise, and what is shown is
ranked so it never floods") and queue entry **striped-llama** ("each bubble goes away about a second after it is
obsolete, and never goes up while she already does what it asks"). It also answers inbox #2045 in dappled-hawk
("the tutorial thinks ahead: a bubble when an obstacle comes into view"), which this plan treats as the governing
note.

It is design only: no code, no pull request. Every pick the player's words leave open is marked **Pick** with the
alternative it beats, and each is open to the player's overturn. **Overturns** names every recorded sentence this
plan changes. Section 12 lists what only the player can settle.

---

## 0. The player's words, and how they are read

- inbox #2045 in dappled-hawk: "triggering a bubble at orange is way too late. the bubble / the routing decision should
  happen when seeing an obstacle. the tutorial should teach which obstacles to avoid and which ones are harmless. if
  the tutorial is reactive in showing thoughts instead of proactive it's not really helpful because the player needs to
  experience the failure to learn at which point it's the same as no tutorial".
  **Read as:** the bubble about an obstacle goes up on the tick the obstacle first comes into her view. That is
  before any cost, and before the junction where she can still choose another way. The trigger is never the amber
  caret (the "orange" mark over a source, which only appears once she is projected to pay 40 points). Each obstacle
  is taught as one of two kinds: **to avoid** (noise that will reach her on her way) or **harmless** (a thing that
  cannot wake her from where she walks).
- inbox #2041 in dappled-hawk: "at the very least I would expect the game to tell me that those are sources of noise
  and they are the reason I should cross the street. the player needs to *learn* that a halo means that it's a source
  of noise".
  **Read as:** the man shouting (the homeless yeller, pacing day 1's last lesson street) and the dog walker (the
  walker with the barking dog the director sends at her on day 1's second street) get a bubble that says, in picture
  and words, that they are noise and what to do about it. Separately, the meaning of the halo is said in words: the
  halo is the thin rim drawn around a thing while it is winding the baby up.
- inbox #2040 in dappled-hawk: "I like the additional words in addition to the thought bubbles. but they also might
  become confusing ... we need to also judge (to some degree) which information is more important at any point. we
  want to avoid alert fatigue."
  **Read as:** every bubble keeps its words (the line under it on the HUD). What is shown at once is ranked, and
  what loses waits rather than stacking.
- inbox #2042 and #2043 in dappled-hawk: no bubble while she already does what it asks. On the second note's
  addition, "it shouldn't abruptly go away but after like a second obsolete bubbles can go away".
  **Read as:** no bubble goes up while she is already doing what it asks. A bubble that becomes obsolete goes
  about one second after it becomes obsolete, never at once.

**Recorded decisions this plan keeps** (each searched with tools/decisions.sh: bubble, hint, halo, caret, teach,
tutorial, lesson):

- The bubble is a cloud, a picture and at most one sign, with no words, "!", caret or ring inside it (cues; P1 and P2
  of speckled-egret). Its picture is the thing as the street draws it (speckled-elk #1811, cozy-finch-fluffy-beaver).
- An arrow is true or it is not there (inbox #1830 in jolly-llama).
- The exclamation mark over her wins her column, and the bubble waits (cues).
- The halo is drawn only for the cost being charged right now, never for what merely exists (PLAYTEST-112 2), and
  is traced from the thing, never sized to its reach (M89). This plan draws no halo ahead of time.
- A bubble shows "only ... a few times for each new lesson. we don't want to clutter everything with constant thought
  bubbles", and the guard hut's "can be walked through" is the player's own example of a bubble about a harmless thing
  (curly-moose #819). "A hint to avoid an obstacle" is in the player's own list of what bubbles are for (curly-moose
  #819).
- Day 1's progression: (1) the park, (2) a noise she can pass wide, (3) one with less room, (4) crossing with no cars,
  (5) crossing with cars, (6) timing the yeller (gentle-owl #1253; minty-dolphin #834). Day 2 is a tutorial day with
  more lessons, the loud car accident among them (cozy-squirrel #1954; minty-dolphin #834).
- No aid that exists only in the tutorial (merry-wombat #1841). Section 9 says how this plan meets it.
- No opening shot after day 1 (cozy-squirrel #1954).

---

## 1. The one principle, and why it teaches the route decision

The game's only verb is where she walks. The decision about an obstacle is made at the last junction box before it,
where a crosswalk or another street is still open to her. Once she is on the obstacle's stretch of sidewalk, the
choices are walking into it, turning back, or stepping into the road. So:

**A thought about an obstacle goes up the first tick the whole of that obstacle is in her view.** On the tutorial's
geometry that tick comes before she reaches the junction box where the choice is made. A thought about a sidewalk
she cannot walk goes up the first tick she stands in that box with the obstacle in view, which is where its arrow
is true.

The visible world is 640x360 px: zoom 2 over the 1280x720 viewport, so `Tuning.VIEW_HALF_EXTENT` is 320x180 px. The
camera leads her by up to 46 px along her facing. A tile is 32 px and she walks at 92 px/s. So a thing standing
ahead of her comes wholly into view:

- **on a street that runs across the screen:** about 10 to 11 tiles ahead, roughly 3.5 to 4 s of walking before
  she reaches it;
- **on a street that runs up the screen:** about 6 to 7 tiles ahead, roughly 2 to 2.5 s;
- **on a portrait phone:** the two are swapped, and in the joystick scheme the two covered corners take a little
  off each.

That is the whole lead the player has, which is why the moment is first sight and not a fixed number of tiles.
"Wholly in view" is `VisibleView.sees_all()` of the thing's drawn box, the test a warning she has to see is already
held to.

**Pick:** wholly in view, rather than any part of it in view (`sees_any()`). Any part would put up a bubble whose
picture matches a sliver at the screen's edge, and it can fire on a thing behind a covered corner.

---

## 2. Avoid or harmless: the two kinds, and how each is shown

| Kind | What it means for her route | The bubble (cloud, picture, sign) | Her words on the HUD |
|---|---|---|---|
| **To avoid: noise** | Its noise will reach the way she walks. Cross, time it, or take another way. | The thing as the street draws it, with the **three amber sound lines** beside it (the sign that already means *this is noise, keep off*) | One line per lesson (section 4), naming it as noise and saying the move |
| **Harmless** | It cannot wake her from where she walks: quiet, or loud but out of reach across the street | The thing as the street draws it, with **no sign**, as the guard hut's bubble ("We can walk through the guard hut.") already is | One line per lesson, saying why it is fine |
| **It blocks** (the two parked vans) | Quiet, so harmless to the baby, but it takes her sidewalk | The existing cross-the-street bubble: the crosswalk's stripes with the slim blue arrow laid on them | The existing "The sidewalk is blocked. Let's cross the street." |

**How the harmless ones are shown, and why that is enough.** Two channels work with the sound off, as cues asks
(inbox #1976 in dotted-heron):

- **The shape:** a picture with the sound lines against a picture without them, each in the same paper-white cloud.
- **The words:** they say "fine" in plain terms.

In the world, a harmless thing also never glows while she passes it:

- the market stall's field ends at the carriageway's centre line (64 px), so it charges nothing across the street;
- the food cart charges less than the walking decay on a careful pass, so its net is zero and no rim is drawn.

The halo lesson (section 6) therefore stays true. No glow means no cost.

**Pick:** no sign for harmless, rather than a new "fine" sign (for example a tick in the outline's ink). The hut
already set "a how-to or a fine thing is the picture alone". A new sign is a new symbol in the bubble's row, which is
a design decision (cues). If play shows the bare picture reads as a question, the tick is the fallback.

**Pick:** the vans are taught by the cross-the-street bubble at the junction box, not by a first-sight bubble of
their own. One obstacle gets one bubble. Its message is the move, and from the box the move's arrow is true.
Section 4 gives the moment.

**Pick:** the noise bubble's picture is the source with the sound lines, and the words carry the move ("Let's cross
at the crosswalk"). The alternative is the crosswalk glyph with its arrow for a noise on her sidewalk. That glyph
would tell her the move but not that the thing is noise, which is what inbox #2041 asks to be told. The sunny-tapir
item left this open: "whether the cross-the-street lesson is taught for a noise as it is for a solid body".

---

## 3. When a bubble is not shown, how long it stands, and what takes it down

These rules hold for every bubble on every day. The first three are striped-llama's ask, and they apply to the new
bubbles too.

- **Not shown while she already does what it asks.** Each hint has its own test (table below). The watcher does not
  ask while its test holds.
- **Obsolete means down about a second later.** When a standing bubble's test starts to hold, it comes down
  `OBSOLETE_GRACE` = 1.0 s later, unless the test stops holding again within that second.
- **An arrow is true or it is not there.** An arrow that stops being true is taken off at once. The cloud and its
  picture stand out the second.
  **Pick:** the striped-llama item leaves the arrow's behaviour in that second to the design. The alternative,
  arrow and cloud going together a second later, draws an untrue arrow for a second.
- **Standing time:** `SHOW_SECONDS` stays 4 s, and a higher hint still replaces a lower one at once.
- **The show given back:** as built, a bubble taken down before it has stood 1 s gives its show back.

| Hint | Already doing it (not asked, and obsolete when it starts to hold) |
|---|---|
| Use the crosswalk | She stands on the stripes (a CROSSING tile) or on a sidewalk. A step onto the road off the stripes still shows it. |
| Cross the street | She has stepped off the closed sidewalk or out of the junction box onto the stripes or the road, toward the far side. Not asked again for a street she has just crossed. |
| Noise in sight (new) | She is on the far sidewalk from it and out of its outer reach, or she has passed it: it is behind her along her heading and further than its inner radius. |
| Harmless in sight (new) | She has passed it. Otherwise it stands its 4 s, since it asks nothing. |
| Walk wide (later days, section 9) | The amber caret on its source is gone, or she is out of its reach. |
| Way to the park, at the start | She is walking the route's first step (read from the route, not from her facing). |
| Way to the park, the park in view | She is inside the park. |
| Chalk mark, guard hut | She is heading at the mark or the door, within a quarter turn of it. |
| Turn back, wrong way | As built: she walks away, or the arrow's way is walked. The arrow comes off at once and the cloud a second later. |

**How often each may repeat:**

- A thing seen is taught **once per walk**: the first time each lesson's thing is wholly in view.
- **A retried walk teaches it again:** `begin_walk()` re-arms every watcher, as the day is already taught again on a
  retry.
- **Not counted in `HintLedger`.** The day's lesson layout caps it at four bubbles a walk at most, so these hints
  answer `every_time()` true.
- That is "a few times for each new lesson" (curly-moose #819): over the two days the noise lesson shows three
  times, harmless twice and the blocked sidewalk twice.
- The second dog walker on day 1's walk home is the same lesson, so it gets no second bubble.

---

## 4. Day 1, in order

Day 1's layout (`TutorialLessons.layout_for(FIRST)`):

- the market stall on street 0's far sidewalk;
- the dog walker sent onto street 1;
- the delivery van on street 2's far sidewalk, from the box she arrives by;
- the crossing with cars at street 2's far junction;
- the yeller pacing street 3's line sidewalk, his beat reaching that junction's box;
- then the park street.

"The line" is the sidewalk the tutorial route has her walk on each street.

| # | What she meets | Kind | Shown | Moment and why | Down | Repeats |
|---|---|---|---|---|---|---|
| 0 | Dawn, after the opening shot | - | The teaching line "Tap to walk, ..." (7 s), and nothing else | The control lesson comes first: she cannot act on anything without it. The way-to-park start bubble ("A park will get her to sleep.", the park tree) goes up only if she has not set off along the route's first step when the walking line ends. If she walks the right way, it is not shown (#2043). If she walks the wrong way, the wrong-way bubble answers, as built. | As section 3 | Once a walk |
| 1 | **Market stall**, far sidewalk of street 0 | Harmless | The stall's picture, no sign; "Loud stall, but across the street. We're fine." | First sight: from street 0's start or the bend, about 6 to 11 tiles ahead. It teaches before anything costs that noise across the street does not reach her, which is lesson (2), "a noise she can pass wide". | 4 s, or 1 s after she has passed it | Once a walk |
| 2 | **Dog walker**, sent toward her down street 1's line sidewalk | Avoid | The dog walker's picture with the sound lines; "A barking dog. Let's cross at the crosswalk." | First sight. It is sent as she nears street 1's corner (grassy-beaver-golden-puffin), so the expected first sight is while she stands at or just past street 1's arrival box, where the crosswalk is. Build 1 measures it. It closes at 124 px/s, so the lead is short, and that is why this bubble outranks cross the street. Not asked if she is already on the far sidewalk: its 105 px reach falls short of the 128 px across. | 1 s after she is on the far sidewalk or has passed it | Once a walk (the walk-home walker gets none) |
| - | *If she walks on into the dog walker* | - | Its halo lights within about 105 px. That is the halo lesson's moment if it has not been said (section 6). | - | - | - |
| 3 | **Delivery van**, silent, takes the sidewalk straight ahead of street 2's arrival box | Blocks | The cross-the-street bubble: the stripes with the slim blue arrow across street 2, from the van's side to the open side; "The sidewalk is blocked. Let's cross the street." | **New:** the first tick she stands in street 2's arrival box with the van wholly in view and the closed sidewalk straight ahead. That is the decision, one step before she would walk onto the closed sidewalk. As built, it shows one to four tiles onto that sidewalk, and that ask stays as the backstop. No cars yet: the car-free start lets them in past this crosswalk. | 1 s after she is on the stripes or the road toward the open side | Once for the box; the backstop as built |
| 4 | **Crossing with cars**, street 2's far junction | - | The use-the-crosswalk bubble if she steps onto the road off the stripes, as built. A car closing on her raises the "!", which hides any bubble. | As built (the 10-tile crossing gate) | 1 s after she is on the stripes | Ledger, as built |
| 5 | **Yeller**, pacing street 3's line sidewalk | Avoid | The yeller's picture with the sound lines; "He's loud. Let's pass while he walks away." | First sight, which is while she walks street 2 toward the junction, since his beat reaches its box. So the bubble goes up before the crossing in (4), where the choice to time him is made. If (4)'s bubble or the "!" holds the column, his waits, armed while he is in view and ahead. His halo lights as she nears him: he charges 18.6 to 29.4/s at 94 to 147 px (record M205-3), so he is the likeliest place for the halo lesson. | 1 s after she has passed him | Once a walk |
| 6 | **The park comes into view** on the park street | - | The way-to-park bubble, as built | As built | 1 s after she is in the park | As built |

**Why timing words for the yeller, and crossing words for the dog walker.** The yeller's field reaches 210 px, which
is past the 128 px across a street. Crossing lessens his cost but does not end it, and timing him is the player's
lesson (6) (gentle-owl #1253). The dog walker's 105 px ends short of the far sidewalk, so crossing ends it, which is
the player's "they are the reason I should cross the street" (inbox #2041). Both lines are drafts.

---

## 5. Day 2, in order

Day 2's layout (`TutorialLessons.layout_for(SECOND)`, record merry-lark-mossy-plover):

- the loud car accident sealing the mouth straight on at the bend;
- the food cart on street 1's line sidewalk;
- the repair van on street 2's far sidewalk, from the box she arrives by;
- day 1's park spoiled, in sight of the route;
- the dead end on the spur;
- the new park.

There are cars from the first frame and no opening shot.

| # | What she meets | Kind | Shown | Moment and why | Down | Repeats |
|---|---|---|---|---|---|---|
| 0 | Dawn | - | Nothing. No start bubble on a walked-again route, as built, and no control lesson on day 2. | - | - | - |
| 1 | **The loud crash**, the seal in the mouth straight on at the bend | Avoid | The crash's picture with the sound lines; "A loud crash. Let's not go that way." | First sight, about 10 tiles before the bend (sandy-hawk computes it in view from there). The route turns at the bend, so the bubble arrives while the turn is still a choice. This is the player's lesson: "a blockage can be loud: keep off it, do not go and look" (minty-dolphin #834). | 1 s after she has turned onto street 1 | Once a walk |
| 2 | **Food cart**, at the kerb of street 1's line sidewalk | Harmless | The cart's picture, no sign; "Just a food cart. We can squeeze past." | First sight, as she turns onto street 1. It teaches the design's lesson that "a thing on her sidewalk is not always a wall" before she reaches it. | 4 s, or 1 s after she has passed it | Once a walk |
| 3 | **Repair van**, silent, takes the sidewalk straight ahead of street 2's arrival box | Blocks | Cross the street with its arrow, as day 1's van | The first tick in street 2's arrival box with the van in view, as day 1. The cars are driving, so a closing car's "!" hides the bubble. | 1 s after she is on the stripes or the road | Once for the box; the backstop as built |
| 4 | **Day 1's park, spoiled** | - | Nothing new. What day 2's design gives it stays: things standing in it, the halo, the caret and the meter. The walk-wide bubble, as section 9 leaves it, may still fire if she heads at a spoiler. | sandy-hawk's pick 7 ("existing cues only") is kept. The spoiled-park bubble set aside in minty-badger comes back only as a question (section 12), never inside this plan. | - | - |
| 5 | **Dead end on the spur** | - | The turn-back bubble, as built | As built | As built | As built |
| 6 | **The new park comes into view** | - | The way-to-park bubble, as built | As built | As built | As built |

---

## 6. Teaching that a halo means noise

The halo can only be explained while one is lit. A line about glows said before any glow is a control list, which
the HUD's own teaching rules already refuse ("teaching a move before it is ever correct"). A halo lighting is also
not a failure: the halo shows from the first point a source charges her (`ExcitementHalo.CONTRIBUTION_FLOOR`,
1.0/s), long before the meter matters. So the first halo is a safe moment, and the lesson is taught proactively
against the cost that follows.

- **What:** the teaching line, the game's own voice and not hers, says "A glow means it's too loud for her. Move
  away." (draft).
  **Pick:** the teaching line rather than her thought line. A glow is something the screen draws, not something she
  sees in the street. Her thought line speaks in the fiction, and the teaching line is where the game explains its
  controls.
- **When:** the first time on any day that a halo has been visible on a source wholly in her view for 0.5 s. On the
  tutorial that is most likely the yeller (lesson 6) or the dog walker if she walks on into it.
- **Never on an unlit screen:** if a thought holds the column when the halo lights, the halo line waits behind it
  (section 7). It is said only while a halo is still lit in her view. If the glow goes out first, it waits for the
  next one.
- **How often:** once per run, the shape of the pause and run lessons ("a cue that comes back is a cue that gets read
  once and then ignored", `HUD`). It is not said when the control lessons are already learned (`_lessons_learned`).
  **Pick:** once per run rather than once per tutorial day.
- **Why both channels:** the halo itself is the picture, on the thing, and the words are the second channel. Together
  with the noise bubbles' sound lines, the player meets one picture of noise (the bubble's sign) and one picture of
  its cost (the rim). The words name the second.

---

## 7. Ranking what is shown at once

This answers inbox #2040. The order runs from the item that wins down to the one that waits.

| Rank | Channel | What it says | When it collides |
|---|---|---|---|
| 1 | The **"!"** over her | The clock on you has started (the danger contract) | Wins her column: the bubble and its line wait, as built |
| 2 | **Doubled red caret**, **screen-edge badge** | This ends your day; something fast is coming | **Never held back**: they are the fairness contract |
| 3 | **Thought bubble with its line** | The decision now | One at a time, by the watchers' order below; a higher one replaces a lower one |
| 4 | **Teaching line** (control lessons, the halo lesson) | How to play and how to read the screen | **Waits** behind a thought line, its remaining seconds paused, and resumes when the thought comes down |
| - | **Amber caret**, **halo**, **home arrow**, **task arrow**, meters, clock, header | Claims about the world now | **Never held back**: holding one makes the screen false, and none of them asks to be read |

**What is held back is text and bubbles, never world cues.** Alert fatigue comes from messages that ask to be read.
A caret or a rim is the world's state, and hiding it would teach the player that the world lies.

**One line of text at a time.** The thought line and the teaching line share the teaching line's place, and only
one stands.

**Overturns:** amber-yak's pick (open to overturn, not the player's words) that the thought stands "in a second label
above the teaching line". The rule is now one line at a time, the thought winning.

**The bubble order** (the watchers' list in SimulationBuilder), highest first, and why:

1. **Turn back** and 2. **wrong way**: as built; she is against a barrier or off the route.
3. **Use the crosswalk**: about cars, so about the day ending.
4. **Noise in sight** (new): the meter, closing at walking pace.
5. **Cross the street**: a detour, nothing lost by waiting a second.
6. **Harmless in sight** (new): information.
7. **Walk wide**: the reminder on later days.
8. **The way to the park**, 9. **the chalk mark**, 10. **the guard hut**: as built.

A hint that loses stays armed while its thing is still in view and its test does not hold, and goes up when the
column frees.

**Pick:** this order. It is one order across hints, ranked by what the player stands to lose: the day, the meter,
time, nothing. The investigation's seed 5152 lost the dog walker's lesson because cross the street outranked
walk wide.

**Pick:** walk wide does not ask about a thing already taught in sight on this walk.

---

## 8. Layout

- **The thought line takes the teaching line's place** when it stands, and the teaching line is hidden meanwhile.
  The stacking (`HUD._stack_the_thought()`) goes.
- Each label keeps its size: 26 for the thought, so its longest line fits between the controls' corners, and 38 for
  the teaching line.
- Every new thought line fits the thought box on one line. `HintWords.every_line()` lists them, so the HUD warms
  their glyphs and `tests/test_hud.gd` holds the fit, as for the existing lines.
- No new picture is drawn:
  - the new bubbles reuse the subject's silhouette (`EventInstance.silhouette()`), as walk wide does;
  - the noise sign is the existing `hint_sign_noise`;
  - harmless carries none.

---

## 9. Later days, and merry-wombat #1841 ("no aid that exists only in the tutorial")

The in-sight bubbles are driven by the tutorial's lesson table, so the table exists only on days 1 and 2. What they
teach is how to read what every day shows:

- the thing as the street draws it;
- the sound-lines sign, which the walk-wide bubble keeps on later days;
- the glow, which every day draws.

The player's reason against amber (inbox #2045: a bubble at orange arrives after the failure) holds on every day,
not only in the tutorial.

**Pick (the last build):** the walk-wide bubble on every other day moves from the amber caret to **noise in sight on
her way**: a live event wholly in view, ahead of her, whose outer reach covers the sidewalk she walks ahead of her.
It stays rationed by the run's `HintLedger` (3 shows), so on most runs it is spent by day 4. The alternative is
the amber trigger kept on days 3 and later, which leaves the player's "way too late" standing there.

One watcher serves both modes, configured by whether the walk has a tutorial route (designing-classes: a mode is a
configuration). Crowd bodies are not asked.

---

## 10. Classes, layers and tests

Layers are as `tools/layer_map.py` lists them.

| Piece | Layer | What changes |
|---|---|---|
| `TutorialLessons` (src/events/data) | data | Each `Layout` gains its **sightings**: a `Sighting` value (row id, teaching `NOISE`, `HARMLESS` or `BLOCKS`, its line as a `Texts` constant, and its lesson street or named mouth). Day 1: stall `HARMLESS`, dog walker `NOISE`, delivery van `BLOCKS`, yeller `NOISE`. Day 2: crash `NOISE`, food cart `HARMLESS`, repair van `BLOCKS`. The lesson's teaching is data, not a branch on a row's id (designing-classes). |
| `Texts` (src/ui/texts.gd) | data | The five new thought lines and the halo line, drafts in her voice and the game's. |
| `TutorialRoute` (src/routes) | model | `sightings()`, each with its **decision box**: the junction box she comes onto that street by, or the bend's box for a named mouth. Derived once when the route is built and handed on (derived-state rule). |
| `HintKind` | simulation | `NOISE_IN_SIGHT`, `HARMLESS_IN_SIGHT`. |
| `InSightWatcher` (new, src/player/hints) | simulation | One class, configured with the teaching it asks for, so there are two instances at their ranks. It is handed the event manager and the visible view. At `begin_walk()` it takes the route's sightings. It asks on the first tick a sighting's thing is wholly in view and its already-doing test does not hold. `subject()` is the thing's silhouette, `every_time()` is true, and the new `is_obsolete()` holds the test of section 3. On a walk with no route, the noise instance asks the later-days rule of section 9 instead, taking over walk wide's kind (the last build). |
| `EventManager` | simulation | One query, the live events wholly in a view (`VisibleView.sees_all()` of each one's drawn box), so a watcher never filters the raw list of plans itself (designing-classes: an event is asked through one interface). It asks each for `row_id()` and `silhouette()`, which exist. |
| `HintWatcher`, `HintWatch` | simulation | `HintWatcher.is_obsolete(frame)`, false by default, apart from `is_over()`, which now means only "the arrow is no longer true". `HintWatch` takes an untrue arrow off at once by rebuilding the sign with no direction, and takes the bubble down `OBSOLETE_GRACE` (1.0 s) after `is_obsolete()` starts to hold. The 1 s give-back rule is unchanged. The order of the watchers list changes (section 7). |
| The eight existing watchers | simulation | Each gets its section 3 test, as both a "do not ask" and `is_obsolete()`. `CrossStreetWatcher` also asks, on a tutorial walk, in a `BLOCKS` sighting's decision box: arrow from the closed side across that street. |
| `HintSigns`, `HintPictures` | simulation | The noise sign for `NOISE_IN_SIGHT`, none for `HARMLESS_IN_SIGHT`; the picture is the subject, as walk wide's is. |
| `EventBus` | model | `thought_put_up(hint, direction, about)`: `about` is the subject's row id for the in-sight hints, `&""` otherwise. `halos_lit(lit: bool)` is emitted on a change of whether any halo is visible on a source wholly in view. |
| `ExcitementHalo` (src/ui) | view | Emits `halos_lit` on the bus as above; it already decides which rims are drawn. |
| `HintWords` (src/ui) | view | `line_for(hint, direction, about)`: the in-sight hints take their line from the sighting's line in `TutorialLessons` (view reading data, downward). `every_line()` includes them. |
| `HudLines` (new, src/ui) | view | The one place that says which of the thought line and the teaching line stands. It holds each request and the teaching line's remaining seconds, and answers which shows. `HUD` hands both labels through it and says the halo lesson from `halos_lit`, once per run. |

**Tests**, each suite testing its one module with fakes (writing-tests):

- `tests/test_in_sight_watcher.gd` (new), with a fake event manager and view:
  - it asks on first sight and not before;
  - once per walk, and again after `begin_walk()`;
  - not asked when on the far sidewalk out of reach;
  - obsolete once passed or crossed;
  - harmless stands its time.
- `tests/test_hint_watch.gd`:
  - the bubble comes down 1.0 s after `is_obsolete()`, not before;
  - the grace is cancelled when the test stops holding;
  - an untrue arrow is off at once and the cloud stays;
  - the new order, with noise in sight replacing cross the street;
  - the bus's `about`.
- The watchers' own suites, one case each for the section 3 test, ask and obsolete. Cross the street also gets the
  decision-box ask and its arrow.
- `tests/test_tutorial_lessons.gd` and `tests/test_tutorial_route.gd`:
  - each layout's sightings;
  - each sighting's decision box on a hand-drawn route.
- `tests/test_hint_words.gd`: every sighting has a line, and only in-sight hints read `about`.
- `tests/test_hud.gd`:
  - one line at a time;
  - the teaching line paused behind a thought and resumed with its remaining time;
  - the halo lesson once per run, only while lit, waiting behind a thought;
  - every new line fits on one line and is warmed.

**Headless check by a builder:** the probe `zz_hint_walk.gd`, copied into `tests/probes/` as the investigation's
evidence README says, and extended. It walks days 1 and 2 on seeds 4400, 5152, 71717 and more. For each sighting it
logs:

- the tick its thing is first wholly in view;
- her distance to the thing and to its decision box at that tick;
- the bubble's up, obsolete and down ticks;
- whether a halo lit, and on what.

The run log's cue lines ("thought bubble: noise_in_sight (show n)") carry the subject's row id.

**What a person judges by playing:**

- whether each bubble reads at first sight;
- whether five to six bubbles over day 1's minute feel like too many;
- whether the bare picture reads as harmless;
- the words;
- the second of grace;
- whether the halo line lands.

Captures for the pull requests: one still of each new bubble at its first sight, and a burst of one bubble's
obsolete second.

---

## 11. The builds in order, with the files each touches

1. **Measure first** (no game change). Extend the probe, then report:
   - each sighting's first-sight tick and distances;
   - the dog walker's first sight against street 1's arrival box;
   - whether the yeller's and the dog walker's halos light.

   **The fork this can raise:** if the dog walker first comes into view well past its arrival box, sending it earlier
   is a change to `EventDirector` and is reported, not built here.
   Files: `tests/probes/zz_hint_walk.gd`, and an evidence folder under `docs/evidence/`.
2. **Obsolete bubbles go after a second, and none goes up while she already does it** (striped-llama).
   Files: `src/player/hints/hint_watcher.gd`, `hint_watch.gd`, and every watcher (`use_zebra_watcher.gd`,
   `cross_street_watcher.gd`, `walk_wide_watcher.gd`, `way_to_park_watcher.gd`, `chalk_mark_watcher.gd`,
   `walk_through_hut_watcher.gd`, `turn_back_watcher.gd`, `back_to_route_watcher.gd`); their suites;
   `docs/EVENTS.md` (the thought-bubble row); `.claude/skills/cues/SKILL.md` (the sentence on an untrue arrow).
3. **The lesson's things in sight** (sunny-tapir, the teaching half).
   Files: `src/events/data/tutorial_lessons.gd`, `src/routes/tutorial_route.gd`, `src/ui/texts.gd`,
   `src/player/hints/hint_kind.gd`, `hint_signs.gd`, `hint_pictures.gd`, a new `in_sight_watcher.gd`,
   `src/events/simulation/event_manager.gd` (the in-view query), `src/simulation_builder.gd` (the list and its
   order), `src/autoload/event_bus.gd` (`about`), `src/ui/hint_words.gd`, `src/ui/hud.gd` (passing `about`);
   suites; `docs/EVENTS.md` (the bubble row and the tutorial lessons); the cues skill (the sound lines also beside a
   noise in sight; harmless shown as the picture alone).
4. **The vans' bubble at the decision box.**
   Files: `src/player/hints/cross_street_watcher.gd`, its suite, `docs/EVENTS.md`.
5. **One line at a time, and the halo lesson** (sunny-tapir, the ranking half).
   Files: a new `src/ui/hud_lines.gd`, `src/ui/hud.gd`, `scenes/ui/hud.tscn` (if the thought label's anchor moves),
   `src/ui/excitement_halo.gd`, `src/autoload/event_bus.gd`, `src/ui/texts.gd`; `tests/test_hud.gd`, a new
   `tests/test_hud_lines.gd`; the cues skill (the HUD element and its proposal); `docs/EVENTS.md`.
6. **Walk wide on every day at noise in sight on her way** (section 9).
   Files: `src/player/hints/in_sight_watcher.gd` and `walk_wide_watcher.gd` (merged or retired: code nothing reaches
   is deleted), `src/simulation_builder.gd`, suites, `docs/EVENTS.md`, the cues skill.

Builds 2 to 5 each come back early with their first pictures, as playtest-feedback asks of a mechanism the player
did not name.

---

## 12. Every pick, with the recommendation; and what only the player can settle

Picks built on the recommendation and open to the player's overturn (inbox #1831 in dotted-raven):

1. First sight is the whole thing in view, not a sliver.
2. Harmless is the picture with no sign, as the guard hut is; the fallback is a tick sign.
3. The vans keep cross the street, raised at the decision box, not a first-sight bubble of their own.
4. A noise bubble shows the source with sound lines, and the words carry the move.
5. One line per lesson, all drafts:
   - stall: "Loud stall, but across the street. We're fine."
   - dog walker: "A barking dog. Let's cross at the crosswalk."
   - yeller: "He's loud. Let's pass while he walks away."
   - crash: "A loud crash. Let's not go that way."
   - food cart: "Just a food cart. We can squeeze past."
6. A thing seen is taught once per walk, again on a retry, outside the ledger; the walk-home dog walker gets none.
7. The halo lesson is on the teaching line, once per run, only while a halo is lit, and not when the control lessons
   are learned. Line: "A glow means it's too loud for her. Move away."
8. One line of text at a time, the thought winning, the teaching line paused.
9. The bubble order in section 7, ranked by what she stands to lose.
10. An untrue arrow comes off at once, and the cloud stands out the grace second.
11. Day 1's start bubble goes up only if she has not set off when the walking line ends.
12. Walk wide on later days moves to noise in sight on her way, still rationed.
13. World cues (carets, halos, arrows, meters) are never held back.
14. Walk wide does not repeat a thing already taught in sight.
15. Day 2's spoilers at the old park get no new bubble.

**Questions only the player can settle** (none blocks a build):

- **The spoiled park's own bubble** (minty-badger: the park tree with the sound lines). It is set aside, and per
  playtest-feedback it comes back as a question, not a plan. Worth asking if day 2's players walk into the spoiled
  park.
- **Sound lines drawn in the world** on the yeller's yell and the dog's bark (queue entry spry-osprey, "sound lines:
  arcs off a source on a pulse", blocked on the player's "whether we want this, and how"). It would teach noise with
  a cue every day shows, the strongest answer to merry-wombat #1841. It stays that entry's question.
- **The yeller on lesson (5)'s crossing**: already the player's choice on the board (record
  grassy-beaver-golden-puffin). This plan works with either answer.

**Overturns**, each sentence named:

- `docs/EVENTS.md`, the thought-bubble row: "a bubble whose arrow stops being true comes down at once". The arrow
  comes off at once; the cloud goes a second later (striped-llama's reading of inbox #2043).
- `docs/EVENTS.md`, the same row: "on the junction box's corner square where every crosswalk begins, on the stripes
  and on the road the arrow is still true and the bubble stays up". It is obsolete there, and down a second later.
- `docs/EVENTS.md` and the cues skill: "Her thought on the HUD ... in a second label above the teaching line". One
  line at a time (amber-yak's pick, not the player's words).
- The cues skill and `docs/EVENTS.md`: the sound lines only "beside the thing under the amber caret". They are also
  beside a noise in sight.
- sandy-hawk pick 7, "the bubbles' counts stay three a run": day 2 gains the crash's and the food cart's in-sight
  bubbles, outside the ledger. It was a design pick open to overturn, and the new notes ask for it.
- The orchestrator's sketch in gentle-owl #1253, which gave the yeller no bubble. It was a sketch, not the player's
  words, and inbox #2041 names him.
- The walk-wide watcher's amber trigger on every day (build 6). It was a design pick (speckled-egret P11), and
  inbox #2045 overturns it.
