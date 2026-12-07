# Critique of the Opus plan, by the Fable planner

Read: `plan-opus.md` whole (it has no probe output of its own). Checked against the code in the
worktree `design-noise-bubbles`, the records, the playtests and my three probes
(`zz_hint_walk_out.txt`, `zz_noise_walk_out.txt`, `zz_sight_walk_out.txt`, beside this file).
"The plan" below is the Opus plan; "mine" is `design.md`. Nothing here edits `design.md`.

## 1. Where the plan is wrong

**1.1 The food cart is not a thing that "never glows" (section 2).** The plan says "the food cart
charges less than the walking decay on a careful pass, so its net is zero and no rim is drawn".
A rim is picked on the rate, not the net: `ExcitementHalo._select_sources()` takes every source
whose `contribution_at()` is above `CONTRIBUTION_FLOOR` (1.0 a second;
`src/ui/excitement_halo.gd:44` and `:76`), and a net of zero is drawn at the floor strength, not
at nothing (`_magnitude_for()` clamps to `MIN_MAGNITUDE` 0.2, `:94` and `:110`). Measured, day 2:
the cart charges 10.0 a second and its rim is picked for 0.7 s on all six seeds, from 30 to 34 px,
at the floor strength (alpha 0.15 of 0.75; `zz_noise_walk_out.txt`, the `ROW food_cart` lines). So the plan's "No glow means no cost" does
not hold for one of its own two harmless things, and its halo lesson (section 6: the first halo
"visible ... for 0.5 s") can be said at the cart, the first rim of day 2 on every seed: "Just a food cart. We can squeeze past." followed
by "A glow means it's too loud for her. Move away." about the same cart.

**1.2 Both of the plan's "harmless" things are noise sources, and no quiet thing is ever taught.**
The stall's field peaks at 14 and the cart's at 10 (`src/events/data/event_catalogue.gd:1383` and
`:1700`). The only quiet things on the two walks, the vans, are taught as "blocks". On a measured
walk about 25 of the 30 or so things that come into view are quiet rows with a peak of zero
(scaffolding, skips, moving vans, construction; `zz_sight_walk_out.txt`). inbox #2045 asks the
tutorial to teach "which obstacles to avoid and which ones are harmless"; the plan teaches "a loud
thing is fine when it is far", which is a different lesson, and never says of anything "this kind
is harmless".

**1.3 The stall's cloud and its words disagree.** The plan shows the stall with no sign and the
words "Loud stall, but across the street. We're fine." The sign's one meaning is *this is noise*
(speckled-egret P11); a loud stall drawn without it says, with the words unread, that a stall is
not noise. The player's lesson (2) is "a noise she can pass wide" (gentle-owl #1253), not "a
stall is fine".

**1.4 The yeller's line names the wrong move, and is said whether or not it is true.** "He's loud.
Let's pass while he walks away." He paces at 30 px/s and she walks at 92: passing while he walks
away is overtaking him at 62 px/s, against 122 px/s when he comes toward her, so she is inside his
210 px reach about twice as long. What does move his cost on the measured walks is his yell: passing
16 to 17 px from him on five seeds his net is 0.0, 0.0, 13.6, 18.1 and 19.9, and 2.7 on the sixth
at 119 px (`zz_noise_walk_out.txt`, the `ROW homeless_yeller` lines). `docs/EVENTS.md`, "The lessons on the tutorial route", says of lesson
(6) "whether timing it costs less than walking past untimed is not measured". And the line is fixed
per lesson, so it is said at first sight even while he walks toward her; `HintWords`' own rule is
"A line is true whenever it is said, as the arrow is".

**1.5 The yeller's rates are not his, and he is not "the likeliest place for the halo lesson".**
The plan cites "18.6 to 29.4/s at 94 to 147 px (record M205-3)". The record says that of the
readout's whole `incoming` line on the released web page, not of him: his field peaks at 20 a
second inside 45 px (`FieldSpec.of(20.0, 45.0, 210.0)`, `src/events/data/event_catalogue.gd:847`),
so 29.4 at 94 px cannot be his alone. Measured on the tutorial walk with the real `Baby`: his top
rate is 8.9 to 20.0 a second, and his rim stays at its floor strength (net 0.0, alpha 0.15) on two
of six seeds. Under the plan's own trigger (any rim lit 0.5 s) the first rim of day 1 among the
rows the probe followed is his on one seed of six. On the three seeds that meet the dog walker it
is the dog walker's (picked at 8.5 to 8.7 s for 1.7 s, about 0.8 s before he reaches her), and on
two it is an off-route leaf blower's (picked at 11.2 s for 0.6 s on seed 71808, at 16.0 s for 2.4 s
on seed 4431, both at the floor strength, about 182 px away; whether the plan's "wholly in her
view" holds for them is not measured). So "A glow means..." is most often first said of the
faintest rim the game draws, and on two seeds of a thing the tutorial never names.

**1.6 The dog walker is not first seen "at or just past street 1's arrival box".** Measured on the
three seeds that met him: first in view ahead at 7.9 to 8.1 s, 177 px down her own sidewalk, while
she walks along it; he reaches her at 9.3 to 9.5 s (`zz_sight_walk_out.txt`,
`zz_noise_walk_out.txt`). The plan's build 1 exists to measure this; it is measured. "Let's cross
at the crosswalk" is then said mid-block with 1.4 s in hand and the crosswalk behind her.

**1.7 The reorder treats a symptom, and the false bubble stays.** The plan puts noise above cross
the street because "seed 5152 lost the dog walker's lesson because cross the street outranked walk
wide". The cross-the-street bubble on that seed (7.8 s) is itself false: it answers a scaffold in
an alley, 48 px off her line, which she walks past at 9.5 s (`zz_sight_walk_out.txt`, day 1 seed
5152, t=7.6), because `EventManager.bodies_on()` reaches out by the body's solid reach
(`src/events/simulation/event_manager.gd:530`). The plan keeps that ask "as the backstop". On day
2 the same bubble goes up at 7.2 to 7.8 s on all three hint-walk seeds, about a second before she
is beside the food cart (the probe does not name the body that triggers it; on seed 4400 day 1
walks the same sidewalk with no such bubble, which points at the cart); in
the plan's order cross the street outranks harmless in sight, so "The sidewalk is blocked. Let's
cross the street." replaces "Just a food cart. We can squeeze past."

**1.8 The van's bubble at the decision box may never be seen by a player on the line.** The plan
raises cross the street "the first tick she stands in street 2's arrival box with the van wholly in
view". Measured, day 1 seed 5152: she is on that junction's stripes at 11.8 s
(`zz_hint_walk_out.txt`) and the delivery van is first in view ahead at 12.3 s, 209 px on and
112 px off her line, across the street (`zz_sight_walk_out.txt`). On her line she is already
crossing, so by the plan's own section 3 it is not asked, and lesson (4)'s obstacle gets nothing.
(My probe's "ahead" is a cosine of her velocity; in the box she may be facing across. The plan's
measuring build should settle it with `sees_all()`.)

**1.9 Day 2's order is the other way round.** The plan has the crash first and the cart "as she
turns onto street 1". Measured, seed 5152: the cart is first in view ahead at 4.1 s, 337 px on; the
crash at 6.9 s, 324 px on, and it is behind her heading by 7.4 s. The crash's bubble has half a
second of "ahead", and the plan takes it down "1 s after she has turned".

**1.10 merry-wombat #1841 is cited and then not met.** The words are "making the player rely on
things that won't exist after the tutorial doesn't teach anything". The plan's in-sight bubbles are
"driven by the tutorial's lesson table, so the table exists only on days 1 and 2", with a line
written for each lesson, and `CrossStreetWatcher` gains an ask that exists only "on a tutorial
walk". Section 9 answers with a sixth, last build that moves walk wide to sight on later days,
rationed to three shows and "spent by day 4"; until it lands, days 3 on keep the amber trigger the
player called "way too late", and no later day ever says a thing is harmless.

**1.11 The chalk mark and the hut are silenced by a rule the plan does not apply to its own
bubbles.** Section 3: harmless in sight "stands its 4 s, since it asks nothing", but the chalk mark
and the hut are not asked while "she is heading at the mark or the door". A mark ahead on her way
is then never named, and the hut is the player's own example of a bubble about a harmless thing
(curly-moose #819), as the plan says itself.

**1.12 "The arrow comes off at once" removes true arrows and changes the words mid-second.** For
turn back and wrong way the plan's obsolete test is that she walks the arrow's way, which is when
the arrow is true. Taking it off then re-reports the thought with no direction, so the HUD swaps
"Wrong way. The way to the park is ..." for the line with no way while she is walking the right
way. That is the correction against her way (inbox #2043 in dappled-hawk).

**1.13 How an obsolete bubble goes is not designed.** The brief's amendment asks for "the delay and
how it goes (fade or not, per the cues skill)". The plan gives the second and nothing else: the
cloud and its line pop after it. It does not say what the thought line does in that second.

**1.14 The start bubble waits for "when the walking line ends" with no way to know it.** The
walking line's clock is the HUD's (`HUD._teach_left`, held back by `hold_the_walking_line()`
for the opening shot); `WayToParkWatcher` is in the simulation layer. The classes table names no
signal or owner for it.

## 2. Where the plan is better, and I would adopt it

1. **The sentence I missed.** The cues skill (`SKILL.md:245`) and `docs/EVENTS.md` (the thought
   bubble's row) say "a bubble whose arrow stops being true comes down at once". My design
   overturns it without naming it. I adopt the plan's split of `is_over()` (the arrow is no longer
   true) from a new `is_obsolete()`, and its rule for an arrow that is *untrue* (cross the street
   on the far sidewalk); 1.12 is where I would not follow it.
2. **The grace is cancelled if the test stops holding.** Better than mine, where a bubble that
   began to leave always leaves and is asked again as a new, counted show. I would allow it until
   the fade begins.
3. **`HudLines`, one class that says which line stands**, with its own suite. Mine leaves that
   inside `HUD`.
4. **The halo line is said only while a halo is lit**, waits behind a thought, and is carried on
   the bus. Mine says it for 7 s whether or not the rim is still there.
5. **The lesson's intent is data.** My rule (loud is a peak above zero) tells her to keep away
   from, or cross for, the food cart, whose lesson is that a thing on her sidewalk is not always a
   wall; and it lets the cart's thought hold the column while the crash goes by (my pick B2.10).
   The plan's table gets both right on the tutorial days.
6. **"Out of its outer reach" as the test**, not my geometry alone. The row's own reach against
   where she can walk tells "fine from here", "walk wide on this sidewalk" and "cross" apart, and
   would stop my crossing line for the cart.
7. **The stall's words.** "...across the street. We're fine." answers inbox #2043 better than my
   "Let's keep our distance" said to a player who is already keeping it.
8. **merry-wombat #1841 and cozy-squirrel #1954** as decisions to hold to; my design cites
   neither.
9. **`sees_all()` of the drawn box** for first sight, the test a warning is already held to
   (`src/world/visible_view.gd`); mine uses the body's centre. One risk to measure: a spread row
   such as the stall (`as_a_spread()`) or a long scaffold may be wholly in view late or never.
10. **One line at a time, with the thought always winning**, is simpler than my rule that a naming
    thought stands with the teaching line. I would adopt it if 1.14 is solved.

## 3. Where the two differ and mine holds

1. **A rule for every day, not a table for two.** Mine names any event thing at first sight on any
   day, once for its kind, and narrows to the route's ground on a tutorial day only because thirty
   things come into view on a walk. That is what "things that won't exist after the tutorial"
   (merry-wombat #1841) asks for. On days 1 and 2 the two plans name the same seven things; from
   day 3 mine keeps teaching and the plan's stops.
2. **Quiet things are taught as harmless.** Mine says "That one is quiet. We can walk past it." of
   a van across the street. The plan has no bubble for any quiet thing.
3. **Cross the street answers only a body that leaves her no room**, and from first sight. This
   removes the false bubble of 1.7; the plan keeps it.
4. **Sound lines beside every loud thing**, the stall included, with the words carrying "fine".
5. **The obsolete second ends in a fade** of cloud and line together (0.4 s), with one new bus
   signal so the HUD's line mirrors it. An arrow that is still true stays.
6. **The glow's lesson waits for a rim a player can find** (half strength, a net of about 4), not
   any rim lit for half a second (1.5).
7. **The park, the chalk mark and the hut keep going up at sight.**
8. **Once a run for each kind, in the ledger**, against once a walk outside it: the plan repeats
   all of a day's bubbles on every retry, and "a few times for each new lesson" (curly-moose #819)
   is then a count of retries.

## 4. What neither plan answers

1. **The dog walker's lead.** 177 px, mid-block, 1.4 s. Both plans say "cross"; neither has a move
   she can make in that time without stepping into the road, which the use-the-crosswalk bubble
   then scolds. Sending him earlier is a change to `EventDirector` that neither designs.
2. **What lowers the yeller's cost.** His net runs from 0 to 19.9 at the same distance by the
   phase of his yell. Nobody has measured a pass on the far sidewalk or a timed pass. Neither
   plan's line for him rests on a measurement.
3. **The halo is at its faintest whenever it is first there to be taught**, and on a day walked as
   taught it may never light. Mine raises drawing the rim in the cloud as a fork (F1); the plan
   does not raise it.
4. **How the walking lesson and the first thoughts are sequenced** without a watcher reading the
   HUD's clock (1.14). The stall comes into view at 1.8 s, inside the lesson's seven seconds, in
   both plans.
5. **A bare picture cannot say "harmless" with the words unread.** Both plans lean on the words.
   The player's earlier list of bubbles had "an obstacle crossed out" (the context of curly-moose
   #819); whether a sign belongs here is the player's.
6. **The off-route leaf blowers that do charge her on a tutorial day** (up to 11.4 a second on seed
   4431) get no thought in either plan.
7. **Day 2's spoiled park**, which both plans leave to the existing cues.

## 5. What I would take into the discussion

A lesson's intent as data for the tutorial's own rows (the plan), over a general rule at first
sight for every other thing on every day, once a kind (mine); the row's outer reach deciding
"fine", "walk wide" or "cross"; sound lines beside every loud thing; cross the street only for a
body that shuts her sidewalk; the obsolete second with a fade, cancelled if the ask is true again,
and an untrue arrow off at once; `HudLines`; the glow's line only while a clear rim is lit. And two
measurements before any words are settled: the yeller's cost by pass, and the dog walker's lead.
