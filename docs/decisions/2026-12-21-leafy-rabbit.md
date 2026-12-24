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
