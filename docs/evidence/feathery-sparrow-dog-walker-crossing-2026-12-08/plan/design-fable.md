# Dog walker after the stall: the Fable planner's design

The question: what day 1's market stall (lesson (2), on the sidewalk across from her line), the dog walker
(lesson (3), sent down her line's sidewalk toward her) and the man shouting (who paces the last street's
sidewalk) do, so that no thought undoes the one before and each teaches its lesson. The entry is
feathery-sparrow, the dog walker no longer lands her at the market stall (PR #2072, branch
`game-dog-walker-after-stall`).

**Decision: change it, and not by 2a.** The lesson order and each lesson's thing stay (gentle-owl #1253). The
guard (the plan's 2b) stays as built. 2a (he is sent two tiles past the stall) is dropped: it trades the stall
fault for a thought she cannot act on. In its place he is sent as she steps onto the stall's street (seven
tiles short of its end), and four sorting rules are corrected. Nothing here overturns the player's words; nothing goes to the board.

Every number below is mine, on `tests/probes/dotted_hare_glow_cross.gd`, day 1, bare, seeds 1 to 30 unless
said; outputs and the two patches are in `fable-probes/` beside this file (`queue.log` lists the runs).
29 of the 30 walks raise his *cross*; seed 27 is *keep away* in every variant.

## What the measurements say

**1. The probe's crossing walker crosses the wrong street.** On main his thought ("That's loud. Let's cross at
the crosswalk.") goes up at 4.4 to 5.0 s, while she is 219 px short of the corner his street begins at and he
is round that corner. The thought is sorted against *his* street, whose crosswalk lies straight ahead of her;
the probe's walker instead crosses the street she is on, back to the crosswalk behind her, onto the stall's
sidewalk. The table's 372 (thought back over the street) and 432 (stall asks first) measure that walk. A
walker who crosses his street (new probe mode `HIS`, my name) meets no stall ask and no thought back on 29
of 29, on main's send and on every other.

**2. What fails is time, on main and on 2a alike.** New probe setting `GLOW_REACT` (my name): she walks on
along her line for that many seconds after his thought goes up, as a player who reads it does, then crosses
his street at its crosswalk. `REACHPEAK` (new line) is his loudest on her from the thought to her landing;
the walking decay is 6.0 a second (`Tuning.EXCITEMENT_DECAY_WALKING`). Reading for 1.0 s:

| He is sent when | Where she is when his thought goes up | Walks with his noise over the decay | Loudest |
|---|---|---|---|
| she leaves her door (main) | 219 px short of the corner, crosswalk straight ahead | 29 of 29 (he is at the corner first) | 30.4 |
| two tiles past the stall (2a) | already turned onto his street, he 136 to 187 px straight ahead, stripes behind her | 29 of 29 | 33.0 |
| at the stall's middle | at the corner tile | 29 of 29 | 33.0 |
| seven tiles short of the end of the stall's street, with rule A below | 96 to 128 px short of the corner, crosswalk straight ahead | 4 of 29; seeds 31 to 150: 3 of 119 | 0.0 on all the others |

2a passes only a walker who reacts in the tick the thought goes up (0 of 29, loudest 1.1); one who reads
for half a second has his noise on her at 0.6 to 0.7 s (`fable-probes/r1/`). That is the cues skill's reading
"she cannot act on it in the time it gives".
All 7 walks that still fail on the last row have a *not that way* thought about a thing beyond a seal (cafe
tables 4, leaf blower 3) standing about a second right before his, which pushes his thought out of the band:
the plan's step 3(b) removes them.

**3. Four sorting faults, each with its cause.**

- **His thought waits until she turns at him.** A thing counts as ahead only within about 72 degrees of her
  facing (`SeenThings.AHEAD_COSINE`, 0.3). As she nears the corner he is abeam, so the thought goes up only
  after she has turned onto his sidewalk. A send six tiles short fails the reading walker on 17 of 29 without
  rule A and on 4 with it.
- ***Keep away* straight after *cross*** (2a with the guard: 4 of 30; the record's table 31 of 450). She has
  crossed; the obeyed thought is given back, so he is offered again; he is sorted against the route's line and
  not the sidewalk she stands on; the guard finds a seal's leaf blower loud on the far stretch, so *cross* is
  refused and the case is *keep away*. The record feathery-sparrow names another cause and is corrected.
- **"The sidewalk is blocked. Let's cross the street." before his thought** (2a with the guard: 15 of 30;
  the table 224 of 450). `CrossStreetWatcher` looks ten tiles straight on through the junction box; a seal's
  scaffolding or moving van 290 to 318 px on, past the corner the route turns at, asks for a crossing away
  from her route.
- **The man shouting's thought depends on where in his beat he stands.** "Loud in bursts. Let's pass between
  them." (*between*) needs his street to have a far side at the point he stands and him not walking her way.
  At the junction end of his beat, or walking away, he is "That's loud. Let's keep our distance." instead:
  20 *between* and 6 *keep away* on the line walk, 6 and 20 for a walker who crossed at the dog walker.

## The change (PR #2072 goes on; one pull request, with step 3(b) merged before its gate run)

1. **The send.** `EventDirector._send_the_lessons_dog_walker()` sends him, going to the park, once she is
   within `LESSON_WALKER_SEND_TILES` (7; a director constant beside `LESSON_WALKER_HEAD_START`) of the end
   of the street before his, counted along the route's line. `TutorialRoute` answers the count (a method
   such as `tiles_short_of(lesson, tile)`, -1 off the line); 2a's `_steps_past_the_noise_slot()` and
   `NOISE_REACH_TILES` go. He is still created at the edge of her view, as today. The builder measures 6, 7
   and 8 at 450 seeds and keeps the one with the fewest walks over the decay.
2. **Rule A, ahead on her line** (`SeenThings._is_ahead()`): on a tutorial day a thing standing on the
   sidewalk her route's line leads to, more than a tile on along it, is ahead of her before she has turned
   toward it.
3. **Rule S, sorted where she stands** (`SeenThings._sort()`): while she stands on the sidewalk across from
   the route's line, a thing is sorted against that sidewalk. This is the plan's step 3(a) in general form,
   brought forward. The sidewalk's middle is `FarSidewalk`'s to answer, not arithmetic in `SeenThings`.
4. **Rule F, the look ends where her way turns** (`CrossStreetWatcher`): on a tutorial day a body past the
   corner the route's line turns at asks nothing, unless the line itself crosses there (the experiment has
   no such exception; nothing asks there today). The watcher is handed
   the `RouteLine` `SeenThings` already holds; how far a way runs before its first turn is `HerWay`'s method.
5. **Rule Y, a pacer is sorted by its beat** (`SeenThings._case_of()`, with `EventInstance.paces_a_beat()`
   forwarding `EventDef.paces_a_beat()`): a thing that paces a beat and beats, loud on her way and not
   answered by crossing, is *between* wherever in its beat it stands and whichever way it walks.
6. **The probe** gains the `HIS` walker, `GLOW_REACT`, `REACHPEAK` and `DOGTHOUGHT` (where she, he and the
   nearest stall are when his thought goes up): `fable-probes/probe-his-street-walker.patch`. The experiments
   behind 1 to 5, env-gated, are `fable-probes/experiments-all.patch`: evidence, not the code to ship.
7. **Docs:** docs/EVENTS.md ("What each thought teaches": the dog walker's and the man shouting's lines; the
   two dog walkers of lesson (3)'s street), the record feathery-sparrow (2a rejected with these numbers, the
   corrected cause), the entry closed.

## Tests, each with its mutation

- `tests/test_event_director.gd`: he is not sent while she is more than the send tiles short, and is sent at
  them. Mutation: the gate from her front step.
- `tests/test_tutorial_route.gd`: the count along the line, and -1 off it.
- `tests/test_seen_things.gd`: a thing on the sidewalk the line turns onto, abeam of her facing, is offered,
  and is not with no route (mutation: drop rule A); across from a loud walker with another loud thing on the
  far stretch she is never told *keep away* of him (mutation: sort against the line); a pacer at the junction
  end of its beat, and one walking her way, are *between* (mutation: drop rule Y); a walker that does not pace
  and walks her way stays *keep away* (the suite's existing check).
- `tests/test_hint_watchers.gd`: a solid body past the corner the route turns at asks nothing, the same body
  with no route asks, one short of the corner asks (mutation: the ten tiles straight on).

## Measures and gates (450 seeds: 1 to 150 and 1000 to 1299; each before says which build it is of)

| Measure | Before | The pick, measured | Gate |
|---|---|---|---|
| Reading walker (1.0 s): walks with his noise over the decay | 29 of 29 (main's send and 2a) | 7 of 148, all behind a *not that way* | 0 once 3(b) is in; at most 5 |
| *Keep away* straight after his *cross* | 31 of 450 (2a with the guard) | 0 of 90 | 0 |
| Sidewalk-is-blocked before his thought | 224 of 450 (2a with the guard) | 0 of 90 | 0 |
| Stall asks first after the crossing; thought back over the street | 432; 372 (main) | 0; 0, also for the walker who takes the other crosswalk | 0; 0 |
| His *cross*; not *cross* | 445; 5 of 450 (2a with the guard) | 29; 1 of 30 | at least 440; each other seed named with its cause |
| The man shouting, of the walks that name him | *between* 20 of 26 on the line, 6 of 26 after a crossing | 26, 25 and 26 of the three walkers' walks, no *keep away* | *between* on all; the 5 *cross* and 2 *not that way* of 113 on seeds 31 to 150 explained first |
| The stall's "Loud, but across the street. We're fine." and its stand | 29 of 30, cut to about 3 s by his thought on main's send | 29 of 30, at least 3.8 s on 27 of 29 | shown as often, not cut by his |
| Thoughts on 30 line walks; frames with two texts | 139 (guard alone), 158 (2a with the guard); 0 | 140; 0 | not above the guard alone's; 0 |

`tests/probes/sunny_tapir_dog_walker.gd` (where he is created and first seen) is run again: his first whole
sight falls while she is 2 to 4.5 tiles short of the corner.

**The game's runs:** the twelve `tools/shot.sh` walks of `game-runs-fable.txt` (olive-yak's evidence
folder), their thought-bubble lines before and after. **The burst:** one burst from a second before his
thought to her landing across his street, before and after, one seed of each of the two layouts (seeds 1
and 2), the walk drawn from the `HIS` walker's trail. **What the player judges** (the review item): play day
1 at reading pace and obey every thought: does the dog walker's thought come while the crosswalk is still
ahead, is there time to take it, and do the stall, the dog walker, the van and the man shouting read as one
thing after another.

## What changes in the olive-yak plan

- **Step 2:** 2b as built. 2a is replaced by the send in 1 and rules A, S, F and Y. The plan's fallback (the
  stall's slot moves to the arrival box) is not taken: the fault measured here is where he is when his thought
  goes up, which the stall's place does not change.
- **Step 3:** 3(a) is rule S and lands here; 3(b) is unchanged and merges before this entry's gate run, since
  a *not that way* before his thought is what still breaks the reading walker.
- **Step 4:** unchanged; the man shouting's declaration may take rule Y over.
- **The plan's fork on the dog walker's thought naming no street** keeps its pick (no arrow), for a new
  reason: the other crosswalk now costs her nothing (measured above).

## Forks that do not block, with the pick

1. **An arrow or "ahead" in his thought's words.** Pick: neither; the crosswalk is straight ahead when the
   thought goes up, and the cloud keeps one sign.
2. **He stands until she has chosen** (a hold, so a player who stops is never met at the corner). Pick: no
   new behaviour; by his 32 px a second and 105 px reach she has about a second and a half of standing still
   before his noise is on the stripes (reckoned, not measured: the probe's walker never stands). It is the
   fallback if the player's run shows him at the corner first.
3. **Seed 27's kind:** a seal's leaf blower is loud on the far sidewalk of his street, so the guard turns his
   *cross* into *keep away*, which is true and asks nothing she can do. Pick: leave and count it (at most 5 of
   450 in the record's table);
   the alternative is seals keeping loud rows a reach away from the lesson streets.
4. **The obeyed thought is given back.** Pick: leave; with rule S no thought about him follows (0 of 90).
5. **Lesson (3) teaches a crossing before the van's lesson does.** Pick: keep; it is the player's own
   expectation (inbox #2041 in dappled-hawk) and the order is theirs (gentle-owl #1253).

## Found on the way, not this entry's

- On 4 of 30 seeds (8, 20, 24, 28) and 7 of 120 (31 to 150) no walk names or rims the man shouting.
