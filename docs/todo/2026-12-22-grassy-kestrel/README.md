priority: now

# grassy-kestrel — The tutorial's thoughts come only for what she sees ahead on her own side · filed 2026-12-22

**The player's words** (the playtest file is `docs/playtests/2026-12-22-plush-magpie.md`, inbox #2578 in plush-magpie), after playing day 1, the tutorial, on `main`. Direct quote: "okay, I just played the tutorial on main and it doesn't make sense. there was a stall on the other side of the street and I got a thought bubble. this violates the rule we established earlier that 1) the obstacle should come on her side so she actually has to take an action and 2) the thought should only come if she has to take an action. next, there was a dog thought bubble which didn't make any sense since the dog walker came from above and I was walking horizontally 1) she wouldn't be able to see the dog at all 2) it is not relevant at that point nor actionable since the dog walker isn't actually on the path at this point (since she hasn't turned yet) 3) the warning should appear when the player can actually see the dog walker *and* it is in the direction the player wants to take."

**And of two things after that** (the playtest file is `docs/playtests/2026-12-22-tiny-pelican.md`, inbox #2587 in tiny-pelican). Asked whether the thoughts that only say something is harmless should go too, direct quote: "we don't need thoughts that tell you something is harmless. that's the opposite what we want to teach." And of the dog walker, while this was not yet in `main`, direct quote: "I got the dog thought again without having the walker visible".

**And of a thought that comes late** (inbox #2593 in tiny-pelican), after the assistant reported that the dog walker's thought came too late on the branch: a player who starts to cross half a second after it still meets his noise in 13 of 24 cities, and in all 24 after 0.8 seconds or more. Direct quote: "a late warning is better than a confusing or incorrect warning".

**Read as** (the assistant's reading, not the player's words):
- A thought about a thing comes only when she can see it, it is ahead of her on the street she walks and on her side of it, and she has to do something about it. The far sidewalk, a street she has not turned into and what is outside the picture bring none.
- No thought calls a thing harmless, on any day. *Fine, quiet* ("I can get past that moving van on this side.") and *fine, with room* (the food cart's, "That food cart is sizzling, but I can get by.") go. A thought always means that she has to do something.
- The lesson's obstacle stands on the side she comes by, so that she has to act.
- The dog walker's thought comes once she has turned into his street and sees him coming her way, with as much time left to act as that allows.
- A thought is never shown earlier at the price of being wrong or unclear. That one comes late does not keep this out of the game; making it come earlier is worth doing only where the thought stays right.
- The lessons and their order stay the player's (gentle-owl #1253).

**The finding** (the assistant's, measured on `main` over 24 cities and three walks each: along the route's line, keeping to her door's side, and on the opposite sidewalk):
- The market stall of the first lesson is placed across the street from the route's line in every city. Whoever keeps to her door's side has it across the street in 13 of 24, and its thought ("That seller is calling out, but not on my side.") asks nothing of her.
- The dog walker's thought comes in 24 of 24 while she is still on the stall's street and he is round the corner, partly in the picture. It never comes after she has turned.
- "The sidewalk is blocked" comes 11 px from the van, past its crosswalk, in 24 of 24 on the van's side; "I'm not going that way" goes up about a stall straight ahead on her own sidewalk in 9 of 24.

**Items.**
1. [each-lesson-stands-on-the-side-she-comes-by.md](each-lesson-stands-on-the-side-she-comes-by.md)
2. [a-thought-names-only-what-is-ahead-on-her-side.md](a-thought-names-only-what-is-ahead-on-her-side.md)
3. [the-dog-walker-is-seen-before-his-thought.md](the-dog-walker-is-seen-before-his-thought.md)

**That no thought calls a thing harmless replaces the player's earlier words:** "the tutorial should teach which obstacles to avoid and which ones are harmless" (inbox #2045 in teal-gecko). Its second half is answered by "we don't need thoughts that tell you something is harmless. that's the opposite what we want to teach" (inbox #2587 in tiny-pelican); which obstacles to avoid is still taught.

**What it replaces:**
- The record sunny-tapir: "The day-1 dog walker comes into view from the junction, where the crosswalk is", in view while she is still short of the box before his street. He is seen once she has turned.
- The "ahead" rule of the record feathery-sparrow: "A thing on the sidewalk the route's line leads along, more than a tile on, counts as ahead of her before she has turned to face it".
- The thoughts *not that way* ("I'm not going that way.") and *fine, far* ("but not on my side"), which go, on every day. Neither is in the player's words: the planners designed them. Three records rest on them:
  - olive-yak-tawny-walrus, "Not that way only where that way is open", which shaped the first after the player's "if it doesn't or teaches a wrong lesson, the thought bubble should not appear or it should be altered to make sense" (inbox #2066 in velvet-kestrel);
  - fluffy-wombat, which gave it a count of its own;
  - dappled-ferret, which says "The tutorial already teaches two harmless things, the market stall (*fine, far*) and the food cart (*fine, with room*)" and closed the wish for a quiet thing on day 2 on that. Both harmless lessons go: the stall's with its thought and its place across the street, the food cart's with its thought.
- The stall across the street as the first noise lesson, "noise passed wide". The assistant proposed it, and the player built on that list: "what was your initial #2?", "we should do that before we teach crossing" and "I liked both progressions" (gentle-owl #1253). The lesson and its place in the order stay; the stall comes to her side, so she passes it wide by crossing.

**Open to the player's overturn, the order:** "yes, tutorial updates come after city scale" (inbox #2356 in woolly-elk) puts the tutorial's updates behind sandy-penguin (the city at people's scale). This is built before it, on the new streets of golden-pelican, since the player found the fault by playing now; that is the assistant's pick. The distances are measured again when the scale changes.

**Beside it:**
- silky-plover (the tutorial route does not rely on switching sides) asks for the same sides, and this covers most of it.
- feathery-sparrow (his thought gives a player who follows the line time to act) has steps about the same dog walker, and its plan's table still has the four thoughts that go.

**It is being built** on the branch `fix-the-tutorials-thoughts-come-when-she-can-act`. Its pull request also brings the review items up to date that ask about these thoughts: sunny-tapir, feathery-sparrow, olive-yak and grassy-beaver-calm-newt.

**The band `now`**: a note from playing, and the player named no band (olive-koala 11).
