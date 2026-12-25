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
nothing: a soft seal leaves it open and the street is shut.

**And the car accident shuts its street by its noise**, its free sidewalks notwithstanding: the road "cannot be taken"
(PLAYTEST-01 12) and the noise "prevents the player from walking past it" (PLAYTEST-63). Beside one she thinks the old
line, and pressed against its cars she thinks of turning back. The seal says so itself, not its name: a row that is
solid in parts and loud (`EventDef.shuts_a_street_by_its_noise()`) has its street held for that reason beside the seal
(`HeldStreets.Why.NOISE`).

Off a street (a junction box, an alley, open ground) the way counts as going on.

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

## The turn-back thought, beside main's

It had a reading of its own: a street was shut wherever a hard seal stood on it, or two soft seals on one row across the
street. Both readings were asked of every street in the running game on ten cities, days 1 to 14 (34720 streets, a
street counted once a day), and compared with where her body gets through on the sidewalks between what stands there.

- **At a car accident nothing changes**: the thought goes up at all 1649 of them, as before. 1625 of their streets have
  both sidewalks free and are shut by the noise alone.
- **At a seal whose two bodies stand on different rows the thought is new.** Both sidewalks are blocked there and the old
  reading said open, on 333 streets. 345 more things raise the thought, 2 or 3 in a city on a day (7 or 8 on day 1),
  beside the 261 that did, and its arrow no longer leads back into such a street. No other place gains it, and none
  loses it.
- On every street without a district door and without an accident's noise the new reading agrees with her body. The 786
  streets with a district door are open in both. On one day in each of the ten cities she was sent into the hut on each
  sidewalk of all 133 of them, from both ends, and was let out and walked on every time.

Where two ordinary things of a day, a café and a van say, happen to block both sidewalks (97 streets in all, less than
one a city and day), the street is shut for her words and for the arrow, and pressing against them still raises no
turn-back thought, as before: the thought belongs to closures, walls and seals.

## Picks, open to the player's overturn

- The words are the orchestrator's example, kept as they were; the builder found no reason to change them. They name
  no place and no direction, as cozy-swan's reasons ask. Walking the shown street backwards says them too.
- "A way that goes on" is read as a street with a sidewalk that can be walked through, not as a route to the walk's own
  park, so the two cities above say the new line.
- Off the shown way beside a car accident she says the old line, "This doesn't look right", though its gap can be
  taken at a price (PLAYTEST-68). No accident stands on day 1, so on the tutorial days this is day 2's. The other
  way is the new line there, with the turn-back thought kept for whoever presses against the cars.

Rejected: a second sweep of the whole city from its parks with the shown way left out, as the game's measure of
shut. It agrees with the street test on every open street, calls a sealed street she can leave by another arm open,
and costs a second sweep at dawn. Also rejected: the road counted as a way through. More than half of the streets with
both sidewalks blocked (10124 of 16956) would count as open, against the player's words, and the turn-back thought
would go from most soft seals. Also rejected: the car accident's street counted as open because its sidewalks can be
walked, which took the turn-back thought off about 12 places in a city on a day and is against the player's two
sentences on it.

## What the player asked of it

- "the "this doesn't look right" message comes up on valid paths. on valid paths (during the tutorial) the message should be a bit different. doesn't look right implies that it's wrong to go that way but really in this case it's just not going the way that was shown at the beginning" (mossy-lark). Met: A way that goes on says the new line. `test_hint_words`, `test_hint_watchers`, `test_shut_streets`.
- "every time she tries to leave the tutorial route there is a thought bubble that guides her back to the tutorial route. she can choose to ignore it" (gentle-owl). Met: The cloud goes up as before, its arrow points back and her words say she goes back; nothing holds her, and "This isn't the way I planned" leaves the way she took a way she may take. `test_hint_watchers`.
- "whenever the player has a thought about going a certain (defined) way we should use the arrow." (jolly-otter). Met: Unchanged: the U-turn arrow stands beside the park tree under both lines, and with no true arrow the thought names no way ("I should find a park."). `test_hint_watchers`, `test_hint_words`.
- "they should turn around when there is a deadend / both sidewalks are blocked" (curly-moose #819). Met: That is what shut means, for the words and for the turn-back thought, the car accident's noise beside it. `test_shut_streets`.
- "doesn't have to be a full hard seal -- street can be open -- just both sidewalks need to be blocked -- no valid route goes off of the tutorial route past the first block" (gentle-owl). Met: The road is not counted; a side street with both sidewalks sealed says the old line. `test_shut_streets`.
- "block off all other roads with events that cause excitement overload — should still be possible to avoid them but it should be clear that that road cannot be taken — example of such events: road construction, fallen tree, car accident, etc." (PLAYTEST-01 12). Met: A car accident's street is shut to her thoughts by its noise: she is told to turn back there, and off the shown way she says it does not look right. `test_shut_streets`, `test_seals`, `test_held_streets`.
- "a car crash right now has a full bounding box even though there are gaps in the sprite. the bounding box should only be the crashed cars but it should emanate an excitement field that prevents the player from walking past it" (PLAYTEST-63). Met: The crash's bodies and field are unchanged, and the field is what shuts the street, though its sidewalks are free. `test_shut_streets`, `test_seals`.
- "Bodies sit, gap is a fair price" (PLAYTEST-68, of a crash's gap on either sidewalk, which costs a little over half the meter and not the day). Met: The price and the bodies are unchanged, and she can still take the gap; the thought says only that the street is not the way, and holds her nowhere.
- "not so sure about "...the park must be on the left/right" how would she know this? wouldn't "this is blocked, let me try a different way"" (speckled-pelican). Met: Neither line names a direction or a place; the shut street's line keeps "a different way".
- "the thought bubbles during the tutorial are confusing. if I go the wrong way it shows me the zebra crossing instead of the turn around." (mossy-hare). Met: Unchanged: the turn-around arrow, as in the evidence picture.
- "the barrier / wrong way bubble should have a reversing arrow *in the direction* the player should return to." (jolly-llama). Met: Unchanged: in the evidence picture it points back toward the shown way.
- "it basically tells the player they are going the wrong way even though they are still on the correct path." (of the blockade's bubble, speckled-elk). Met: Nothing goes up earlier or anywhere new; `test_wrong_way_on_the_walk` holds that the shown walk asks nothing.
- "if a bubble shows when the player is doing the right thing we potentially tell them to correct in the wrong direction" (dappled-hawk). Met: The moment is unchanged; a good way is no longer called wrong.
- "the thoughts don't read as thoughts. they read like a conversation." (dappled-otter). Met: First person, to herself.
- "use text *only* as verbalization of the thoughts" (striped-hare). Met: The line is her thought and explains no cue.
- "for *every possible* thought bubble think about what it would teach the player and how it would do that." (velvet-kestrel). Met: The wrong way's lesson in `docs/EVENTS.md` is updated: leaving the shown way is no fault where the way goes on.
