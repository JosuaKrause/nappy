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

A street is shut when neither sidewalk can be walked from one end to the other with today's closures, soft seals
and standing bodies (`WayToRoute.is_on_a_shut_street()`); the road does not count, since a soft seal leaves it
open. Off a street (a junction box, an alley, open ground) the way counts as going on. The watcher reports the shut
case as the thought's `about` (`BackToRouteWatcher.SHUT_WAY`), which `HintWords` picks the line by, and the run log
names it. The cloud's picture, its arrow, its moment and "I should find a park." once the arrow is off are
unchanged.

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

## Picks, open to the player's overturn

- The words are the orchestrator's example, kept as they were; the builder found no reason to change them. They name
  no place and no direction, as cozy-swan's reasons ask. Walking the shown street backwards says them too.
- "A way that goes on" is read as a street that can be walked through, not as a route to the walk's own park, so the
  two cities above say the new line.

Rejected: a second sweep of the whole city from its parks with the shown way left out, as the game's measure of
shut. It agrees with the street test on every open street, calls a sealed street she can leave by another arm open,
and costs a second sweep at dawn.

## What the player asked of it

- "the "this doesn't look right" message comes up on valid paths. on valid paths (during the tutorial) the message should be a bit different. doesn't look right implies that it's wrong to go that way but really in this case it's just not going the way that was shown at the beginning" (mossy-lark). Met: A way that goes on says the new line. `test_hint_words`, `test_hint_watchers`, `test_way_to_route`.
- "not so sure about "...the park must be on the left/right" how would she know this? wouldn't "this is blocked, let me try a different way"" (speckled-pelican). Met: Neither line names a direction or a place; the shut street's line keeps "a different way".
- "the thought bubbles during the tutorial are confusing. if I go the wrong way it shows me the zebra crossing instead of the turn around." (mossy-hare). Met: Unchanged: the turn-around arrow, as in the evidence picture.
- "the barrier / wrong way bubble should have a reversing arrow *in the direction* the player should return to." (jolly-llama). Met: Unchanged: in the evidence picture it points back toward the shown way.
- "it basically tells the player they are going the wrong way even though they are still on the correct path." (of the blockade's bubble, speckled-elk). Met: Nothing goes up earlier or anywhere new; `test_wrong_way_on_the_walk` holds that the shown walk asks nothing.
- "if a bubble shows when the player is doing the right thing we potentially tell them to correct in the wrong direction" (dappled-hawk). Met: The moment is unchanged; a good way is no longer called wrong.
- "the thoughts don't read as thoughts. they read like a conversation." (dappled-otter). Met: First person, to herself.
- "use text *only* as verbalization of the thoughts" (striped-hare). Met: The line is her thought and explains no cue.
- "for *every possible* thought bubble think about what it would teach the player and how it would do that." (velvet-kestrel). Met: The wrong way's lesson in `docs/EVENTS.md` is updated: leaving the shown way is no fault where the way goes on.
