# Critique of the Fable design, by the Opus planner

This critiques the Fable planner's `design.md` (its section 10 is the plan in one place) against the code, its own
probe outputs (`zz_sight_walk_out.txt`, `zz_noise_walk_out.txt`), the player's words and the recorded decisions.
Seeds are the probes' six: 4400, 5152, 71717, 4431, 5165, 71808. Every code name the design cites exists as cited:

- `EventManager.doors_in_sight()` (event_manager.gd:543)
- `TutorialRoute.kept_ground()` (:140) and `runs_over()` (:481)
- `EventInstance.peak()` (:1707)
- `solid_reach()`
- `CityMap.is_barred_at()` (:375)
- `EntityHalo.FADE_IN_SECONDS` (0.3, entity_halo.gd:94)
- `NearestCrossing.SEARCH_TILES` (10)
- `BackToRouteWatcher._walks_the_way_of()` (:170)

Its quote of speckled-elk #1811 is exact. The disagreements are about design and about what the probes show, not
about names.

---

## 1. Where the Fable design is wrong

### 1.1 It teaches the two crossing lessons as "harmless" on half the seeds, and says a false thing to the player who meets them as designed

Section 10.1 (day 1, 12.3 s) and 10.2 (day 2, 12.3 s) show the delivery van and the repair crew's van as **harmless**:
"That one is quiet. We can walk past it." This is wrong on three counts.

- **The record says what these lessons are.** `docs/EVENTS.md`, "The lessons on the tutorial route": "(4) is the
  delivery van, silent, so the lesson is the crossing". Day 2's lesson (8) is "crossing where the cars drive"
  (`tutorial_lessons.gd`'s `Lesson` doc). The line is laid with "a change of side across lesson (4)'s street at
  its start, so the sidewalk she arrives toward is the one the van shuts" (record grassy-beaver-golden-puffin). The
  van exists to make her cross, and the design turns it into "walk past it".
- **Which message a player gets depends on the seed.** The sight walk has the van on her side on three seeds: "first
  seen 177 px ahead, 16 px off her line (her side) ... nearest 48 px" on 4400, 4431 and 71808, for both vans. On the
  other three it is across: "209 px ahead, 112 px off her line (clear)". So one lesson says "walk past it" on three
  cities and "the sidewalk is blocked, cross" on the other three. Section 10 tabulates seed 5152 only, which hides
  this.
- **It is false for the player the layout is built for.** Arriving in street 2's junction box on the near side, she
  stands on no sidewalk. The design's harmless test is "not on her own sidewalk", and `FarSidewalk.her_stretch()`
  is "empty off a sidewalk" (section 5.3). So the harmless thought goes up: "We can walk past it." She then walks
  straight on, onto the sidewalk the van shuts, and the cross-the-street bubble says the opposite. That is the
  shape inbox #2043 in dappled-hawk forbids: a bubble that sends her the wrong way, corrected by the next one.

### 1.2 It teaches the food cart, the one plainly harmless lesson, as "to avoid"

Section 10.2: the food cart is "**to avoid** (loud) ... 'That's loud. Let's keep our distance.', becoming the
crossing line if she walks along its sidewalk".

- **The record:** the cart's lesson is "a thing on her sidewalk is not always a wall: squeeze past on the building
  side" (sandy-hawk, day 2's progression, row 3; `docs/EVENTS.md`: "a pinch at the curb, not a wall, for her to
  squeeze past").
- **The catalogue:** "at the middle of the open lane, 32px from its centre, it charges under the walking decay, so a
  careful pass nets recovery" (`event_catalogue.gd`, `_food_cart()`'s doc).
- **The design's own probe:** on every seed, "food_cart ... top net 0.0 (rim alpha 0.15 of 0.75, colour 0.00)",
  rim picked 0.7 s, and day 2's bar peaks at 1.7 of 100.

Telling her to keep away from it, or to cross because of it, teaches the opposite of the lesson. It also spends the
player's "which ones are harmless" (inbox #2045) on nothing: on day 2 the design has no harmless lesson except the
repair van, which is wrong per 1.1.

The cause is pick B2.1: **loud is `peak() > 0`**, a fact about the row with no regard for whether its noise reaches
her line. The player's binary is about the route ("which obstacles to avoid and which ones are harmless"). A thing
whose noise cannot reach the way she walks is harmless to that way, whatever its peak.

### 1.3 It never names day 2's crash, which is the player's lesson, on any measured seed

Pick B2.10: the crash is "named only when the column is free in the half second it is ahead of her; the food cart's
thought holds it on the measured seed (10.2)". It is every seed, not one:

- the cart is first seen at 3.5 to 4.1 s on all six seeds;
- its four-second thought stands until 7.5 to 8.1 s;
- the crash is first seen at 6.3 or 6.9 s and is nearest at 6.8 or 7.4 s.

So the crash's whole window falls inside the cart's thought on every walk. The crash is the player's lesson: "yes,
let's keep things light on day 1. move it to day 2" (minty-dolphin #834), taught as "a blockage can be loud: keep off
it, do not go and look" (sandy-hawk row 2, "the player's"). The cart is the design's proposal (sandy-hawk row 3,
"proposed"). First come, first served drops a lesson the player asked for in favour of one they did not, which is
the narrowing playtest-feedback forbids without asking.

### 1.4 "Let's cross the street" for the man shouting is wrong on its own numbers, and drops lesson (6)

Section 10.1: the man shouting's words become "That's loud. Let's cross the street." once she walks along his
sidewalk.

- **His reach:** his field reaches 210 px (`FieldSpec.of(20.0, 45.0, 210.0)`, `event_catalogue.gd` near :846),
  past the 128 px across a street.
- **The design's probe:** on seed 4400, where her line stays across from him (nearest 119 px), he still charged a top
  rate of 14.3/s, landed 32.7 points and lit his rim for 3.8 s. The row line is `ROW homeless_yeller#72: nearest
  119 px ... top rate 14.3/s, top landed 32.7`. At gap 147 px on the crossing he charged 7.0 to 9.5/s against the
  6/s walking decay.

So crossing lessens his cost but does not end it. The player's lesson for him is "timing the yeller should be one
lesson, too" (gentle-owl #1253), and no line of the design ever says timing. My plan's line, "He's loud. Let's pass
while he walks away.", keeps lesson (6). The dog walker's 105 px does end short of the far sidewalk, so "cross" is
true for him alone.

### 1.5 A leaving bubble keeps an arrow that is no longer true

Section 4.2: "**Once leaving it leaves.** ... its picture, its sign and the direction it reported are kept as they
were: the sign is not made again while leaving".

The cross-the-street bubble becomes obsolete on her first step onto the carriageway, and stands a second more. A
street's carriageway is two tiles, about 0.7 s at 92 px/s, so within that second she can reach the far sidewalk.
There the frozen arrow points from her old side to her new one, into the building line.

The striped-llama item keeps exactly this: "what stays is that no arrow is ever drawn untrue, which is the point of
that rule" (inbox #1830 in jolly-llama, "An arrow is true or it is not there"). The design's reason, that an arrow
must "never turn round on the way out", is met by taking the arrow off once it stops being true. Turning it round
is not the only alternative.

### 1.6 On later days it names things off her way, against the reason it gives for the tutorial

Section 5.1: "On every other day a walk has no route and any thing in view ahead is named, once for its kind." The
design limits the tutorial to the route's ground because a thought about a thing on the next street "tells her she
is going wrong when she is not (speckled-elk #1811)". That reason does not stop at day 2.

Its own sight walk counts "thirty to thirty-five things" in view per walk, with loud ones "80 to 320 px to the side",
for example a leaf blower never nearer than 137 px. On day 3 each loud kind gets its at-sight thought ("That's loud.
Let's keep our distance.") wherever it stands. That is a correction against a way she is not walking, the #1811 and
#2043 shape. A later-days rule needs an "on her way" test: its outer reach covers the sidewalk she walks ahead, my
section 9.

### 1.7 The halo line does not say what the player asked to be taught

Section 6.3: "The glow shows what is upsetting her." The player: "the player needs to *learn* that a halo means that
it's a source of noise" and that those sources "are the reason I should cross the street" (inbox #2041). "Upsetting
her" names neither noise nor what to do. Mine, "A glow means it's too loud for her. Move away.", names both. Both are
drafts, but the content the line must carry is fixed by the note.

### 1.8 Two lines of text over day 1's first seconds

Pick B3.2 lets a "thought that names" stand with the teaching line. Section 10.1 shows the result at 0.0 to 1.8 s:

- the walking lesson ("Tap to walk, ...", 7 s);
- the park thought's words;
- the bubble, and then the stall's words over the walking lesson.

That is two lines plus a cloud while she learns to move, which is what inbox #2040 asks to avoid ("not shower the
player with too much information"). The design's reason, that "a thought held seven seconds has passed its thing",
assumes the teaching line wins. In my plan the thought wins and the teaching line waits with its time paused, so no
thought is lost. At dawn on day 1 the park's start thought waits for the walking line instead (my pick 11).

### 1.9 `direction()` used as a switch for words

Section 5.3: "`WalkWideWatcher.direction()` is `FarSidewalk.way_across()` where the thing is on her sidewalk",
so the bus's direction picks the "cross" line, while the cloud draws only the sound lines and no arrow. But
`HintWatcher.direction()` is documented as "The screen direction this hint's arrow points ... zero where the hint
has no arrow" (hint_watcher.gd). This gives a non-arrow hint a direction only so the HUD can choose words. It is a
second meaning on one method, and a hidden channel between the watcher and `HintWords`. If the words depend on the
case, the bus should say the case, not a fake arrow.

### 1.10 The dog walker's "cross the street" sends her into the road and gets corrected

Section 10.1 admits it: "On the road away from the stripes, use-the-crosswalk follows." So two bubbles come in a row,
the second correcting the first's advice. That is again the #2043 shape. "Let's cross at the crosswalk" says the
move the game wants in the first bubble.

---

## 2. Where the Fable design is better, and I adopt it

1. **Use the crosswalk is not asked on the road while she is headed onto the stripes** (`TOWARD_STRIPES_TILES` 4,
   section 4.3). My plan only stopped it on the stripes. This fixes the reproduced 0.9 s doorstep bubble on four of
   six walks, which mine did not.
2. **Cross the street answers only a body that leaves her no room, and only once it is in view, looking up to ten
   tiles** (section 5.1, pick B2.7). Its sight walk shows the false bubble on seed 5152 at 7.6 to 7.8 s: a
   scaffolding "on ALLEY, 48 px off her line", via `bodies_on()` reaching out by solid reach. That false bubble
   holds the column across the dog walker's 8.1 to 9.5 s. My plan missed it, and my ranking would not save the dog
   walker if the false bubble stood. Adopted whole.
3. **A short fade at the end of every bubble's time** (`FADE_SECONDS` 0.4, picks B1.2 and B1.3). It answers "it
   shouldn't abruptly go away" (inbox #2043, the addition) for timed-out bubbles too, where my plan only gave the
   obsolete second.
4. **Counting under the hint and the row together, once a run** (`walk_wide/homeless_yeller`, pick B2.4), for the
   later-days rule. It is cleaner than my "once per walk outside the ledger" and survives lost attempts the way the
   ledger already does.
5. **`EventManager.rows_in_sight()` beside `doors_in_sight()`**, and the look throttled to every 0.1 s
   (`LOOK_EVERY_SECONDS`). The name and pattern exist, and the throttle answers a cost my plan did not price.
6. **The measurements.** First sight is 170 to 340 px ahead, 1.4 to 4.5 s before she is beside the thing. My
   geometric 6 to 11 tiles was about right, but I was wrong that the man shouting is first seen while she walks
   street 2. He is first seen 174 to 231 px ahead as she turns at the junction (17.0 s on seed 5152), 1.4 to 4 s
   before she reaches him. I correct my section 4 to that.
7. **"A new channel takes a place in this order before it is built"** (section 6.1) as a rule in the cues skill and
   `docs/EVENTS.md`.
8. **F1, the thing drawn wearing its rim in the cloud**, as a question for the player. It is the only proactive way
   to teach the halo, since mine and theirs both wait for a lit rim. It widens the halo's exception, so it is the
   player's to allow. I would put it to the player beside my halo line, not instead of it.
9. **The probe's leak fix** (section 4.6), and committing the walk as an entry's probe.

---

## 3. Where the two differ, and why mine holds

| Point | Fable | Opus | Why Opus holds |
|---|---|---|---|
| What decides avoid or harmless | `peak() > 0`, whatever its reach | Whether its noise reaches the way she walks (the lesson's data; later days, its outer reach against her sidewalk ahead) | 1.1 and 1.2: the peak test calls the cart "avoid" and the vans "harmless", the reverse of the lessons, and splits one lesson by seed |
| The stall across the street | "That's loud. Let's keep our distance." | Harmless: "Loud stall, but across the street. We're fine." | Its probe: rate 0.0/s on all six seeds at 128 to 208 px. Telling her to keep away from what she is already away from is #2043's shape, which the design itself flags (F3). Mine teaches the same lesson (2), noise passed wide, as a fact |
| The vans | Harmless at sight, then cross the street if she walks its sidewalk | Cross the street at the junction box where she decides, its arrow true from there | The lesson is the crossing (EVENTS.md). One bubble, said at the decision, true for every arrival |
| Ranking among thoughts | "Asks a move" (rank 2) against "names" (rank 4), harmless last after a 2 s rest | By what she stands to lose: cars, noise, a blocked sidewalk, harmless | 1.3: under Fable's rule the cart blocks the crash on every seed; under mine noise outranks harmless, so the crash replaces the cart |
| Two lines of text | A naming thought and the teaching line stand together | One line at a time, the thought winning, the lesson paused | 1.8 and inbox #2040 |
| The yeller's words | Keep distance, then cross | Pass while he walks away | 1.4: 14.3/s from across on seed 4400; lesson (6) is timing |
| The halo line | "The glow shows what is upsetting her." | "A glow means it's too loud for her. Move away." | 1.7: inbox #2041 names noise |
| Untrue arrow while leaving | Kept | Taken off at once, cloud stays its second | 1.5: the striped-llama item and inbox #1830 |

---

## 4. What neither plan answers

1. **The dog walker gives 1.4 s, so no thought at sight lets her reach a crosswalk.** On every seed that met him:
   "first seen 177 px ahead, 0 px off her line (her side) ... nearest 4 px at t+1.4 s"; his rim lights at 102 to
   103 px, 0.6 s before he passes. He is sent "just out of sight down her own sidewalk, walking toward her"
   (`sent_ahead(SentAhead.at_once())`), closing at 124 px/s. Whatever the bubble says, the decision has passed when
   she reads it. That is what inbox #2045 calls a lesson that needs the failure first.
   - The fix is where he is sent: in view from street 1's arrival box, where the crosswalk is. That means the
     director (`EventDirector._send_the_lessons_dog_walker()`), which is the director hold's proposal
     (grassy-beaver-golden-puffin), not the player's words.
   - My plan made this a conditional fork after build 1. The measurement makes it a definite fork. Fable's design does
     not see it.
2. **The halo lesson may not land in the tutorial at all.** The yeller's rim never leaves its floor on seeds 5152
   and 71808 (alpha 0.15), and a player who crosses as told never meets the dog walker's rim. Both plans say the
   glow line at the first clear rim, whenever it comes. Only F1 teaches it in the tutorial for certain.
3. **Neither measured a player's path.** Both probes walk the route's line between cell centres. The case that
   matters most for the vans and the dog walker, a player arriving on the near side of street 2's box, is not walked
   by either. Build 1 must walk the arrival toward the shut sidewalk too.
4. **No crowd and no cars in the probes.** At lesson (5), with cars driving on day 1 and from the first frame on day
   2, the "!" over her takes the column. Neither plan has measured whether the yeller's thought, or day 2's repair
   van's, is pushed past its window by it.
5. **A lesson that does not stand.** The yeller is refused on 27 of 144 seeds, the van on 6 and the stall on 2
   (grassy-beaver-golden-puffin). Neither plan says what teaches timing, or the halo, on a day 1 without him.
6. **The two-day walk home.** Both silence repeats. Neither says whether the walk home, or the first walk of day 3,
   should test the lesson by showing nothing for a thing already taught. That is a question of whether the lessons
   landed, which needs a count.
7. **Whether the lessons land.** Neither proposes a run-log or GoatCounter measure of the player crossing after the
   noise thought, or squeezing past after the harmless one. inbox #2040's "judge which information is more
   important" is otherwise judged only by one person playing.
8. **Harmless with the sound off and the words unread** is told only by the absence of a sign. Both plans rely on
   that. Whether an absence reads as a channel is for a person to judge. If it does not, the tick sign is the
   fallback both mention.

---

## 5. What I would carry into the discussion as the merged rule

These are proposals for the discussion. They are not edits to plan-opus.md yet.

- **Avoid or harmless is decided by reach, generically, not by peak and not by a hand table.** A thing is "to
  avoid" when its noise reaches the sidewalk she walks ahead faster than her walk gives it back. That is the row's
  own walk-through cost along her line, which the game already prices (`walk_through_cost()`, `docs/COSTS.md`).
  It is "harmless" otherwise. A body that shuts her way is "blocks". This works on every day, which meets merry-wombat
  #1841. It classifies the stall, the cart, both vans, the dog walker, the yeller and the crash as the lessons
  intend, without a table, and keeps Fable's generality.
- **The words per case**:
  - noise that crossing escapes: "... Let's cross at the crosswalk.";
  - noise that crossing does not escape: "... Let's pass while it's away.";
  - noise in a way she need not take: "... Let's not go that way.";
  - harmless because far: "..., but it can't reach us.";
  - harmless because quiet or a pinch: "... We can squeeze past.".

  The case travels on the bus as its own value, not as a fake arrow.
- **Fable's at-sight cross the street, its no-room fix and its crosswalk heading test; my junction-box moment for the
  vans; my ranking (noise above harmless); one line at a time; arrows off at once with a 0.4 s fade on the cloud.**
- **The dog walker's send moved so that he is in view from the arrival box**, put to the player as a fork, since it
  changes the director's hold.
