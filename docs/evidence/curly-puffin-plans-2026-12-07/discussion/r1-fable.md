# Discussion, round 1: the Fable planner

Answers `critique-of-fable-by-opus.md` point by point, then proposes the joint plan one line per
difference. "Mine" is `design.md`, "theirs" is `plan-opus.md`; neither is edited. Probe figures are
from the three outputs beside the plans; every figure below was read again for this round.

## A. Their points against my design

| Their point | Answer | What I now hold |
|---|---|---|
| 1.1 The vans taught as harmless | **Concede.** | The sight walk has the delivery van "177 px ahead, 16 px off her line (her side)" at 10.3 s, nearest 48 px at 11.9 s, on seeds 4400, 4431 and 71808, and 209 px ahead, 112 px off her line on the other three. My harmless test would say "We can walk past it" of a van standing on the sidewalk straight ahead of her. A van is never named harmless: it shuts a sidewalk, and its lesson is the crossing (`docs/EVENTS.md`, "The lessons on the tutorial route"). |
| 1.2 The food cart taught as to avoid | **Concede** (my critique already did, 2.5). | Pick B2.1 (loud is a peak above zero) goes. The cart's net is 0.0 on all six seeds and day 2's bar peaks at 1.7. |
| 1.3 The crash is never named | **Concede.** | It is all six seeds, not one: the cart is first seen at 3.5 to 4.1 s, the crash at 6.3 or 6.9 s and nearest at 6.8 or 7.4 s. Pick B2.10 goes; noise outranks harmless. |
| 1.4 "Let's cross the street" for the man shouting | **Concede the line, hold against theirs.** | Seed 4400, 119 px across from him: top rate 14.3 a second, landed 32.7, net 2.7. Crossing lessens, it does not end; "cross" is not his line. But "pass while he walks away" is not it either (C5). |
| 1.5 A leaving bubble keeps an untrue arrow | **Concede**, with one limit (C9). | 64 px of carriageway is 0.7 s; my frozen arrow would point into the buildings on the far sidewalk. An arrow comes off the tick it is untrue. |
| 1.6 Later days name things off her way | **Concede.** | The every-day rule needs the same "does it reach the way she walks" test as the tutorial (C1). |
| 1.7 The halo line does not name noise | **Concede.** | The line names noise (inbox #2041 in dappled-hawk). Both are drafts. |
| 1.8 Two lines over day 1's first seconds | **Concede** (my critique already did, 2.10). | One line of text at a time, the thought winning, the teaching line paused. Pick B3.2 goes. |
| 1.9 `direction()` as a switch for words | **Concede.** | The case rides on the bus as its own value; `direction()` keeps its one meaning. |
| 1.10 The dog walker's "cross" is corrected by use-the-crosswalk | **Concede the words; the fault is the lead, for both plans** (C12). | "Let's cross at the crosswalk." With 177 px and 1.4 s, neither line can be acted on. |

## B. What I hold from my critique of theirs

1. **"Pass while he walks away" is geometry against her.** He paces at 30 px/s
   (`event_catalogue.gd:853`), she walks at 92: overtaking is 62 px/s, meeting is 122 px/s, so the
   line keeps her in his 210 px about twice as long. What the probe shows deciding his cost is the
   beat of his shout (`pulsing_every(5.0)`, `:847`): passing 16 to 17 px from him on five seeds
   his net is 0.0, 0.0, 13.6, 18.1 and 19.9.
2. **The halo line at any rim lit 0.5 s is said of the wrong things.** The food cart's rim is picked
   0.7 s on all six seeds at the floor strength (alpha 0.15 of 0.75), just after the plan calls it
   harmless; an off-route leaf blower's is day 1's first rim on seeds 4431 and 71808.
3. **A true arrow stays.** For turn back and wrong way the bubble is obsolete because she walks the
   arrow's way. Taking the arrow off then makes `HintWords.line_for()` swap "Wrong way. The way to
   the park is ..." for its no-arrow line (`src/ui/hint_words.gd`, the `BACK_TO_ROUTE` branch)
   while she is doing as told.
4. **The chalk mark, the guard hut and the park in view keep going up at sight.** Their section 3
   silences the first two while she heads at them, and lets its own harmless bubble stand "since
   it asks nothing". One rule for a thought that asks nothing.
5. **On a tutorial day only things on the route's ground or her own sidewalk are named.** Leaf
   blowers off her route light a rim on five of six day 1 seeds (0.6 to 2.5 s, up to 11.4 a second
   at 137 px); a "reaches her way" test alone would name them between the lessons.

Their section 5 already withdraws their per-lesson table for a general rule, which was my first
difference (my 3.1); I withdraw my adoption of the table (my 2.5) in turn.

## C. The joint plan, one line per difference

1. **Avoid or harmless: by whether its noise reaches the way she walks.** A thing is *to avoid*
   when its field's rate, at the top of its beat, at the nearest point of the sidewalk she walks
   ahead is above the walking decay (`Tuning.EXCITEMENT_DECAY_WALKING`, 6.0; the field's own curve,
   `Field.falloff()`, `src/field.gd:59`). The way is the route's line on a tutorial day and her
   own sidewalk to the next junction box otherwise. *Their merged rule, with a different measure:*
   `EventDef.walk_through_cost()` (`event_def.gd:1791`) prices "walking straight through the
   middle", not her line, and the caret's projection gave the man shouting 0.0 of 40 on seeds 4400
   and 71717, where his net reached 2.7 and 13.6. It sorts the seven as the lessons mean: stall 0
   at 128 px (its field ends at 64); cart under the decay at the lane's middle (the catalogue's own
   comment); dog walker and man shouting on her sidewalk; crash on the way straight on.
2. **The cases, each with its line, carried on the bus as a value** (theirs, section 5): noise that
   crossing escapes (the far sidewalk is past its reach: the dog walker, 105 px against 128);
   noise that crossing does not escape (the man shouting: 7.0 to 14.3 a second from across); noise
   on a way she need not take (the crash); harmless because far (the stall); harmless because it
   leaves room and charges under the decay (the cart). **Agreed-already** in substance.
3. **The sound lines stand beside a thing to avoid only.** I concede my 1.3 and 3.4: the sign keeps
   one meaning, "this will reach her", and the stall's words carry "loud, but across the street".
4. **A thing that shuts her sidewalk: cross the street, from first sight.** Asked when a body that
   leaves her no room stands on the sidewalk straight ahead, in view, up to ten tiles and through a
   junction box (seeds 4400, 4431, 71808: 1.6 s before the box); their junction-box moment is its
   latest case. Not asked when her line has already crossed. The alley's scaffold no longer
   triggers it. **Agreed-already** for the fix and the look; the moment is this line.
5. **The man shouting's words wait for one measurement**: his cost on the near side meeting him,
   the near side overtaking him and the far side, by the beat of his shout. Draft until then: "He's
   loud. Let's pass between his shouts." The player's lesson is timing (gentle-owl #1253); what
   there is to time is the shout. Whether a player can see the shout coming is part of the
   measurement.
6. **A quiet thing across the street is not named.** It is no obstacle (inbox #2045). Harmless
   names a loud thing on her street that does not reach her way, or a thing on her own sidewalk
   that leaves room. I withdraw "That one is quiet. We can walk past it." for the vans.
7. **Order of thoughts:** turn back, wrong way, use the crosswalk, noise, cross the street, the way
   to the park, the chalk mark, the guard hut, harmless. Theirs but for harmless, which I keep last:
   it asks nothing, and the park in view is the goal. A thought that loses stays armed while its
   thing is ahead and its test does not hold (theirs).
8. **Counting:** in the ledger under the hint and the row, `Tuning.HINT_SHOWS_PER_LESSON` (3) a
   run; harmless counted by its case, not its row. Neither my once a run nor their once a walk
   outside the ledger: a retried day teaches again, a fourth retry does not, and it is "a few
   times for each new lesson" (curly-moose #819) on every day.
9. **The obsolete second:** `is_obsolete()` starts it (theirs); it is cancelled if the test stops
   holding before the fade (theirs); its last 0.4 s is a fade of cloud and line, as is every
   bubble's (mine, **agreed-already**); an arrow comes off the tick it is untrue (theirs), and a
   true arrow stays to the end (B3).
10. **One line of text at a time**, the thought winning, the teaching line's seconds paused,
    decided by `HudLines` (theirs, **agreed-already**).
11. **Day 1's start thought** goes up only if she is still on her doorstep eight seconds into
    having control, counted by its watcher: the walking line's seven and a beat, with no read of
    the HUD's clock (my 1.14). Walking the wrong way is the wrong-way bubble's, as built.
12. **The dog walker: a fork for the player.** Both critiques find the lead (177 px, 1.4 s) leaves
    no move. Proposal: he is sent so that he is in view from the box where the crosswalk is; that
    changes the director's hold (record grassy-beaver-golden-puffin), so it is the player's. Until
    answered the thought still goes up at sight and names him as noise. **Agreed-already.**
13. **The crash** is noise on a way she need not take and replaces the cart's harmless thought. It
    is ahead for half a second, so its thought stands about a second and a half. A person judges
    whether that reads; neither plan can lengthen it without moving the crash.
14. **The glow's line:** on the teaching line, once a run, only while a rim is lit (theirs), and
    only a rim at half strength or more (mine, B2), naming noise (theirs). The thing drawn wearing
    its rim in the cloud (my fork F1) goes to the player beside it. **Agreed-already** for F1.
15. **First sight** is the whole drawn box in view (`VisibleView.sees_all()`, theirs) and ahead;
    the measuring build checks the stall, a spread row, is ever wholly in view.
16. **Every day from the first build**, not a sixth build: one rule, with the tutorial day's
    narrowing of B5. Their section 5 and my 3.1 agree.
17. **A measuring build first** (theirs), now with a fixed list: an arrival on the near side of
    street 2's box; cars and crowd on, for what the exclamation mark pushes out; the three passes
    of C5; C15's check. My probes walked the line with neither.
18. **Whether the lessons land** (their 4.7): a run-log line per thought with its case and row. A
    GoatCounter event is the player's to ask for.
19. **A lesson that does not stand** (their 4.5): the general rule teaches whichever loud thing she
    meets; nothing more is built for it.
20. **Still open in both:** a bare picture as "harmless" with the words unread (their 4.8, my
    4.5); day 2's spoiled park; the walk home.
