# downy-bison — The fire of day 3 burns where she goes · 2026-12-29

The fire of day 3 is the house that burns on the street she takes that day, with the fire truck that comes to it.

**The player's words:** "I cannot find the fire in day 3" (inbox #3108 in breezy-llama), and after being told where the fire is
put, "the fire should override existing blockages (unless it's buildings in the way)" (inbox #3114 in breezy-llama). From before:
"the fire should come first and be on your way guaranteed (a dynamic event dependent on the route you chose that day)"
(PLAYTEST-117), "the fire needs to spawn on the current path the player is on" (PLAYTEST-119), "only once the event has actually
taken place does it become fixed" (PLAYTEST-120).

## Why it was not met

The rule was the old game's, carried over as it was: after 18 s of walking a house on the day's marked routes was chosen, at least
1,160 px ahead, which is some 20 s of walking. The nearest park is about 20 s from the door, so by then she was in the park, off
those routes, or turned off before the house. Of the looks that laid nothing 74% found her off the routes, 20% no house on the
route ahead, 6% only houses too near, and under 1% something the day had put there. So the note's second half is built and right,
and is the smaller part of the cure.

## What it does now

- After the same 18 s, on any street away from home, the nearest house is lit that she is about to come to, while all of its fire
  is still outside her picture (`BurningFront`, `game/crates/the-event-manager/src/sent_to_her/burning_front.rs`).
- What the day had put where it burns, or on the road of its street, is gone from the day. What is in her picture stays, and the
  next house is asked. No house burns behind a park while the baby is awake, since that is where she is going.
- **It is met once a third of the burning wall is in her picture, or its place on the street with 32 px of the ground floor over
  it**, which is all she sees of a high house from the far side of its street. In that moment its scar, its block and "it has
  burned in this run" are written and its engine is called: one answer for all of them. Until then it may burn at the next house
  she comes to, but it is never put out while any of it is in her picture.

`docs/EVENTS.md`, "A set piece happens where she is going", has the rule.

## The numbers

100 cities (1 to 100), ten walks in each: out to the nearest park by either sidewalk, along the marked way, zigzag, in and out of
the park, standing about, to the farthest park; 25 s in the park; home.

| of 1,000 walks | the old rule | now |
|---|---|---|
| some of the fire, its smoke included, comes into her picture | 207 | 845 |
| she meets it: a third of the wall in her picture, or its place and the ground floor over it | not counted | 828 |
| the engine comes to one she met | not counted | 828 |
| home and a park can be reached round it as she meets it | not counted | 828 |
| streets with a house that may burn, in the middle city and the least | 19 and 7 | 105 and 101 |

In 26 walks a fire of which she had seen an edge burned elsewhere after; 17 walks saw no more than such an edge, in all of them
the fire's place with at most 27 px of the ground floor over it. The other 155 saw nothing of it: houses show their fronts to the
south alone, so a walk that keeps to the far lane of the far sidewalk, or turns the last corner before a house, passes none.
Nothing is made to appear in her picture to close that.

## What was turned down

- **A house chosen on her marked route**, only nearer than before, or also from beside the route: over 24 cities the best of eight such
  rules brought the fire into her picture in 141 of 240 walks, since she still turned off before it.
- **A fire that counts as met with a sliver of it in her picture** (16 px of the wall, or its foot). With that 849 of the 1,000 walks
  met it, but in 12 no engine came: she had seen the top of the wall from the street behind and turned off, and the run's one fire was
  used up.
- **A third of the wall and nothing else.** With that 798 of the 1,000 walks met it, each with its engine. In 30 more she stood in
  its street with the ground floor burning before her and the rest of a high wall over the edge of her picture: no engine came, and
  the fire could burn elsewhere after.
- **A house across the street whose foot alone she would see, as a second choice.** It is no fire she can be said to have met.
- **A search for a way round before it is lit**: the player wants no such check while she walks (inbox #1173 in gray-dolphin).

## Open to the player

- **No fire behind a road closure.** This is against the letter of "existing blockages (unless it's buildings in the way)". The reason:
  she cannot walk into a street that a closure shuts, so a fire there is on nobody's way, and a day 3 has one such street. To
  have it, the closure would have to go as well, and with it the way the day was closed.
- **The three streets kept open for the engine no longer decide where the fire is.** They are the player's own ask: "just rig the
  placement so you choose potential burning house locations first and make sure there are 3 consequtive open street segments. do
  that before placing the barriers for the day" (inbox #2814 in spotted-otter). They are still picked and kept open, but a fire that is
  where she goes stands on one of them only by chance, and what lies on the road of its own street is cleared instead. The
  engine came to every fire that was met.
- **What made room does not come back** when the fire is put elsewhere before she sees it.
- **It may burn off the marked routes.** "The current path the player is on" is read as the way she walks. Read as the marked routes
  it is most of why the fire was not met.
- **A third of the wall, or the place with 32 px of the ground floor over it,** is our pick for "she has seen it burn".

## Which recordings it moves

Of the three third days of the old game in `game/recordings/whole-days`, `11-day-03` differs from step 1078 on, the step in which the
fire is lit on her way: the events, what is told, the engine's warning, the cars and the people that make way for it and who
of them bumps into her when, the picture and the log. `differs.tsv` there names each with its step. She, the camera, the baby
and the day are the same to the end, and all of it is before that step. On `4242-day-03` and `run-day-03` she passes no house
whose wall she would see, so nothing is lit for her and both are the same as in the old game to the last step. None of the short
walks that every check plays is a third day.

The pictures are in `docs/evidence/downy-bison-the-fire-is-met-2026-12-29/`.
