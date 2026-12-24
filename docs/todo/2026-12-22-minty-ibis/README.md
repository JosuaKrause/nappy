priority: now

# minty-ibis — A park is laid out, not strewn · filed 2026-12-22

**The player's words** (the playtest file is `docs/playtests/2026-12-22-round-heron.md`, inbox #2672 in round-heron), direct quotes, in the order said: "so a note on the parks. park benches and playgrounds should go next to paths..."; "right now everything is just randomly placed"; after pictures of a park laid out two ways, "what happened to parks with hedges and fountains and stuff?"; and of four parks and two long ones, "parks look good. long parks look good, too. ponds are fine, too".

**Read as** (the assistant's reading, not the player's words):
- A park is laid out as somebody would lay it out: the paths first, and everything else, the benches, the playground, the trees and the people, where it has a reason to stand by them.
- The hedges that were agreed are in it, and fountains and other things that make one park differ from another; they do not come long after.
- The last words answer three questions asked with the pictures (all four kinds? a pond? does one of the long parks feel like a park?): all four kinds are built (a fountain garden with a hedge and four ways in; a pond garden with a hedge, two ways in and a playground; an open park with a playground and a wide lawn; a paved quiet square with a statue and trees in rows), some parks have a pond, and both long shapes are parks of the city, one block wide and two deep as much as two wide and one deep.

**Their word on the middles** (the playtest file is `docs/playtests/2026-12-23-pebbly-hawk.md`, inbox #2735 in pebbly-hawk), of pictures of parks before and with a middle, flower beds, trash cans and lamps, direct quotes, in the order said: of a large park, "I prefer the right one (with flower beds and lamps, too)"; of the small parks, "small parks look good, too, honestly all variations can go in"; and then, "well the small parks only if there is still a reason in the game for them to show up".

**Read as** (the assistant's reading, not the player's words): the middles are approved, the fountain, the statue, the round bed and none, with the beds, bins and lamps. The last quote narrows the one before it and counts: once no calm zone is one block (the entry tiny-finch), a park of one block exists only where the game still has a reason for one. Until tiny-finch's sizes come, today's parks of one block get the middles too (the orchestrating session's reading, open to correction).

**Context.** A park is laid out by `ParkLayout` (`src/city/park_layout.gd`): its ways in, the open place, the paths and the playground beside one, which is steps 1 to 4 of the rule. It takes ways in handed to it, straight paths and a larger sand, and nothing hands it any yet. `ParkFurniture` (`src/city/park_furniture.gd`) stands the benches by the paths, from all four sides, and the trees in groups off them, and `ParkPeople` seats people on the benches or stands them beside a path (the record minty-ibis, and the one after it on benches, trees and people).

**The design** is two files. [plan.md](plan.md) has the rule, what was measured, the bodies, the code and its steps. [plan-2.md](plan-2.md) adds the hedges, the fountain, the pond and the order, and holds where the two differ.

**Their questions for the player.** plan-2's three (section 5) are answered by the last words above: all four kinds, a pond, and both long shapes, so its pick against the park one block wide does not stand. What was measured of that park stays for the build to hold: its lawn inside the hedge is 8 tiles wide, and her middle cannot be on 26% of that ground (plan-2, sections 2 and 5).

**Open, not answered:** plan.md's two (section 6). Whether a park's paths are laid its way A (paths that swing, trees in groups) or B (straight paths, trees in rows): built as A for the gardens and B for the quiet square, the filer's pick. And whether the runs in progress end once when the playgrounds move: they end, as "Proposed" below has it.

**Which item builds each thing they said yes to.**
- Which of the four a park is, and so what it is given (its hedge and ways in, what stands in its middle, what its corners are for), is rolled from the city's seed and handed to the layout: [what-a-park-is-given.md](what-a-park-is-given.md). The hedge and its ways in are feathery-hawk's steps.
- The fountain garden: the fountain in its middle, the benches round it and the beds are [benches-trees-and-people.md](benches-trees-and-people.md); its paths are laid by `ParkLayout` (the record minty-ibis).
- The pond garden: the pond is [a-pond-in-some-parks.md](a-pond-in-some-parks.md); its playground is laid by `ParkLayout` and its trees in groups are the benches item's.
- The open park with a wide lawn: the playground is laid by `ParkLayout`, the open lawn and the lamps along the paths the benches item's.
- The paved quiet square: [quiet-squares-and-woods.md](quiet-squares-and-woods.md).
- The two long shapes: tiny-finch's steps make parks of those sizes, `ParkLayout` lays them, and what playground each is handed is [what-a-park-is-given.md](what-a-park-is-given.md)'s.

By the order of building (plan-2, section 3), the open park looks as pictured once the bodies item is in (in today's sizes), the fountain garden once large parks and hedges are switched on, the paved quiet square after its own item and the pond garden once the pond is in.

**What other entries hold, and what this one brings forward.**
- spotted-moose (where the new things of the streets and the parks stand), steps 19a to 19e: one owner of a park's things (19a); park lamps, bins and gateposts (19b); benches and the park's people on them (19c); flower beds and the playground's slide, seesaw and sandbox, which need a sand larger than 3 by 3 tiles (19d); where the parks' trees stand (19e). They are built here, once, all but the gateposts, which go with the hedge. 19a waits there for the hedges; here it does not. Its 1 to 3 benches a park is 3 in a small park and 6 to 12 in one of four blocks here.
- feathery-hawk (some parks have hedges and only a few ways in) holds the hedge, its ways in, the route's rule and her thought at a closed side. The parks here are laid with the ways in handed to them, which `CityMap.calm_edge()` answers (its `ways_in()`). Its steps 3 and 5 with the gateposts, its steps 4 and 7, and its step 8 (large parks and hedges switched on together) stay its own and follow in the order of plan-2, section 3. The pictures of the hedge and the gatepost, which its step 6 draws into the game, are in the game's art (`ParkThings`, `src/city/park_things.gd`; the record minty-ibis-lilac-dolphin).
- tiny-finch (no calm zone is one block) holds the sizes of the calm zones and of the city; what fills the corners of a large park is here.
- The record dappled-gecko (a bench along a path that runs north and south) holds the bench from four sides and who sits on it, which are in the game's art; they stand beside the paths (`ParkFurniture`).
- plush-badger (people who stand or sit have a body, and benches too): its parks' half is the bodies item here. Whichever is built second takes over the first one's bodies and makes no second ones.
- freckled-magpie (which trees stand where) holds the kinds of the parks' trees, all six, the fir at the edges; the trees stand here by those kinds, and its rule for a way into a park holds at a hedge's way in.
- spotted-stork (bins that fill and overflow): the parks' bins are among them, and are drawn from the streets' bin.
- velvet-magpie (what a thing blocks is taken from its model): the bodies here take their size from the pictures then in the game.
- The people of the parks move (the record jolly-penguin; "all of them should have some motion or animation", inbox #2418 in speckled-marmot), and whoever sits or stands in a laid-out park does too.
- sandy-penguin, step M4 (the family of pictures for the trees and the parks' things): those of the parks are installed (the record minty-ibis-lilac-dolphin). The street trees of spotted-moose's step 18 are other models (a linden, an acacia and the street's birch) and are not.
- The fountain and the statue of the paved squares are built, and block at their footing: "fountain and statue should block at their footing" (inbox #447 in minty-hedgehog; the record speckled-lemur). A fountain in a grass park does the same.

**The order** is plan-2's, section 3, whose pictures and paths are done: what a park is given; the benches, trees and people; the bodies; then feathery-hawk's steps and tiny-finch's sizes, up to large parks and hedges switched on together; then the quiet squares and woods; the pond last.

**Proposed, not asked for:** every number of the two plans and the way the rule works (paths first, cutting the lawn into corners that each get a use); that what a park is given is rolled from the city's seed; A's paths for the gardens and B's for the quiet square; that a pond stops her; that woods and quiet squares are laid by the same rule; that every park's sand moves, so the save's format goes up and runs in progress are dropped, once with the paths and once with the large parks and hedges (the plainer alternative holds the first items back and drops them once); that the hedge's pieces are modelled again 32 px deep, the depth of a park's tile, in place of 24.

**Items.**
1. [what-a-park-is-given.md](what-a-park-is-given.md)
2. [benches-trees-and-people.md](benches-trees-and-people.md)
3. [the-parks-bodies.md](the-parks-bodies.md)
4. [quiet-squares-and-woods.md](quiet-squares-and-woods.md)
5. [a-pond-in-some-parks.md](a-pond-in-some-parks.md)
