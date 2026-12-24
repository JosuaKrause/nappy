# leafy-rabbit — Off the way shown, she says she has left it · 2026-12-24

## What was asked

"the "this doesn't look right" message comes up on valid paths. on valid paths (during the tutorial) the message
should be a bit different. doesn't look right implies that it's wrong to go that way but really in this case it's
just not going the way that was shown at the beginning" (inbox #2494 in mossy-lark).

## What was built

The wrong-way thought of the tutorial days (the park tree and the blue U-turn arrow) has two lines while its arrow
is up, chosen as the cloud goes up:

- on a way that goes on, the route walked backwards included: "This isn't the way I planned. I'll go back to it."
  (`Texts.THOUGHT_OFF_THE_PLAN`);
- off the route on a street that is shut: "This doesn't look right. I'll try a different way."
  (`Texts.THOUGHT_WRONG_WAY`, the line the record cozy-swan built).

**A street is shut when both its sidewalks are blocked**, by the player's own words for a dead end: neither can be
walked from one end to the other with today's closures, soft seals and standing bodies. The road between them decides
nothing, free or blocked: a soft seal leaves it open and the street is shut, and the two cars of the car accident stand
on it with both sidewalks open and the street is not. Beside a car accident she therefore thinks the new line. Off a
street (a junction box, an alley, open ground) the way counts as going on.

One object says it, `ShutStreets`, and is handed to both thoughts that ask: the wrong way's watcher, for its words, and
the turn-back thought (`TurnBackWatcher`: does the thing she is pressed against shut its street; `WayBack`: which street
its arrow may lead back along). The shut case travels as the wrong-way thought's `about`
(`BackToRouteWatcher.SHUT_WAY`), which `HintWords` picks the line by, and the run log names it. The cloud's picture, its
arrow, its moment and "I should find a park." once the arrow is off are unchanged.

## Measured

Ten generated cities (seeds 1 to 10), with a probe that walked off the shown way at each corner and was not kept.
The cloud does not only go up on ways that go on, so the old line stays.

- With the day's closures and seals: from the streets of the first block that are open, a park is reached going on
  without coming back over the shown way. The side streets past the first block are sealed at their mouths, and a
  few streets of the first block are sealed or barred; on those the sidewalks lead nowhere but back.
- With the whole day built, events included, on day 1 and day 2: every street at a corner of the walk that the game
  calls open leads to calm ground on its sidewalks. Every street it calls shut is one the day sealed or closed; some
  of them she can still walk out of by the end she came in by, on to another street, and they count as shut.
- On two of the ten cities (seeds 8 and 10) the open ways of the first block reach another park on the sidewalks,
  and the park of the walk only by going back or crossing mid-street. They count as ways that go on: she can settle
  the baby there.

## The turn-back thought changes with it

It had a reading of its own: a street was shut wherever a hard seal stood on it, or two soft seals on one row across the
street. Measured in the running game on ten cities, days 1 to 14 (34720 streets, a street counted once a day): her body
walked down each sidewalk between what stands there, against what each reading says. The new reading agrees with her
body on all 33934 streets without a district door. The old one was wrong on 1958: it called 1625 shut where both
sidewalks are open, and 333 open where both are blocked, a soft seal whose two bodies stand on different rows. The first
kind is the car accident: it is the one hard seal whose bodies leave the sidewalks free, and it stood on all 65 such
streets of the four mornings whose rows were read. The 786 streets with a district door are open in both. On one day in
each of the ten cities she was sent into the hut on each sidewalk of all 133 of them, from both ends, and was let out and
walked on every time.

What the player meets, a city and day on average, of 261 things that raise the thought when she is pressed against them:

- **about 12 car accidents no longer raise it** (none on day 1, 21 on day 2, 6 to 19 a day after). She is stopped by
  a car on the road and can walk past on either sidewalk, at the crash's price in noise. It said "The way is blocked."
- **2 or 3 more seals raise it** (7 or 8 on day 1), those whose two bodies stand on different rows.
- The arrow no longer leads back into the streets of the second kind, and may lead back along those of the first.

Where two ordinary things of a day, a café and a van say, happen to block both sidewalks (97 streets in all, less than
one a city and day), the street is shut for her words and for the arrow, and pressing against them still raises no
turn-back thought, as before: the thought belongs to closures, walls and seals.

## Picks, open to the player's overturn

- **The turn-back thought stays away at a car accident.** The player's words for the crash are that its cars alone are
  solid and its noise "prevents the player from walking past it" (PLAYTEST-63), and that "the car crash single
  pedestrian lane on each side is fine" (amber-lemur); by their words for a dead end its street is open. The
  alternative is the crash kept as a barrier of its own.
- The words are the orchestrator's example, kept as they were; the builder found no reason to change them. They name
  no place and no direction, as cozy-swan's reasons ask. Walking the shown street backwards says them too.
- "A way that goes on" is read as a street with a sidewalk that can be walked through, not as a route to the walk's own
  park, so the two cities above say the new line.

Rejected: a second sweep of the whole city from its parks with the shown way left out, as the game's measure of
shut. It agrees with the street test on every open street, calls a sealed street she can leave by another arm open,
and costs a second sweep at dawn. Also rejected: the road counted as a way through. More than half of the streets with
both sidewalks blocked (10124 of 16956) would count as open, against the player's words, and the turn-back thought
would go from most soft seals.

## What the player asked of it

- "the "this doesn't look right" message comes up on valid paths. on valid paths (during the tutorial) the message should be a bit different. doesn't look right implies that it's wrong to go that way but really in this case it's just not going the way that was shown at the beginning" (mossy-lark). Met: A way that goes on says the new line. `test_hint_words`, `test_hint_watchers`, `test_shut_streets`.
- "every time she tries to leave the tutorial route there is a thought bubble that guides her back to the tutorial route. she can choose to ignore it" (gentle-owl). Met: The cloud goes up as before, its arrow points back and her words say she goes back; nothing holds her, and "This isn't the way I planned" leaves the way she took a way she may take. `test_hint_watchers`.
- "whenever the player has a thought about going a certain (defined) way we should use the arrow." (jolly-otter). Met: Unchanged: the U-turn arrow stands beside the park tree under both lines, and with no true arrow the thought names no way ("I should find a park."). `test_hint_watchers`, `test_hint_words`.
- "they should turn around when there is a deadend / both sidewalks are blocked" (curly-moose #819). Met: That is what shut means, for the words and for the turn-back thought. `test_shut_streets`.
- "doesn't have to be a full hard seal -- street can be open -- just both sidewalks need to be blocked -- no valid route goes off of the tutorial route past the first block" (gentle-owl). Met: The road is not counted; a side street with both sidewalks sealed says the old line. `test_shut_streets`.
- "a car crash right now has a full bounding box even though there are gaps in the sprite. the bounding box should only be the crashed cars but it should emanate an excitement field that prevents the player from walking past it" (PLAYTEST-63). Met: The crash's field is unchanged; her thoughts no longer call its open sidewalks blocked. `test_shut_streets`.
- "not so sure about "...the park must be on the left/right" how would she know this? wouldn't "this is blocked, let me try a different way"" (speckled-pelican). Met: Neither line names a direction or a place; the shut street's line keeps "a different way".
- "the thought bubbles during the tutorial are confusing. if I go the wrong way it shows me the zebra crossing instead of the turn around." (mossy-hare). Met: Unchanged: the turn-around arrow, as in the evidence picture.
- "the barrier / wrong way bubble should have a reversing arrow *in the direction* the player should return to." (jolly-llama). Met: Unchanged: in the evidence picture it points back toward the shown way.
- "it basically tells the player they are going the wrong way even though they are still on the correct path." (of the blockade's bubble, speckled-elk). Met: Nothing goes up earlier or anywhere new; `test_wrong_way_on_the_walk` holds that the shown walk asks nothing.
- "if a bubble shows when the player is doing the right thing we potentially tell them to correct in the wrong direction" (dappled-hawk). Met: The moment is unchanged; a good way is no longer called wrong.
- "the thoughts don't read as thoughts. they read like a conversation." (dappled-otter). Met: First person, to herself.
- "use text *only* as verbalization of the thoughts" (striped-hare). Met: The line is her thought and explains no cue.
- "for *every possible* thought bubble think about what it would teach the player and how it would do that." (velvet-kestrel). Met: The wrong way's lesson in `docs/EVENTS.md` is updated: leaving the shown way is no fault where the way goes on.
