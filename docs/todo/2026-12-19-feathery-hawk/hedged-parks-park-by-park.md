# Hedged parks, park by park

**What the player gets:** some parks she has to walk round to get into, so that which side she comes from matters: a park with a hedge and two ways in, a park with a hedge and four, and parks with no hedge, each kind where the plan says. How large parks are is the entry tiny-finch's.

**It covers:** the steps of [plan.md](plan.md), section 6: the hedge in the city's generator and its rules (3), a route ending at a way in with the side street on it (4), what stands inside a hedged park (5), the hedge, the gateposts and the paths modelled (6), her thought at a closed side (7), and the settings switched on (8).

**Constraints.** Every guarantee of `docs/CITY.md` holds with the hedges standing: at least two calm areas reachable, every route to a hedged park ends at a way in, and a way in is never the place a danger is stood so that she cannot get out. The hedge blocks exactly what it is drawn on. The sentence of the plan's section 2 is the route's rule, and the tests of that section hold it.

**The gaps lie beside the things of the streets.** A hydrant, a mailbox or another thing with a body stands in a **spot**, the third and fourth tile of a sidewalk from one of its ends, and a spot keeps a tile clear of every opening onto its side. A gap in the middle of a north or south side, the fifth and sixth tile of ten, lies directly beside both places a spot can take there, so whoever lays the gaps asks the owner of the city's fixed things (`CityFixtures`, whose spots `StreetSpots` sites) and hands it the gaps as openings (`StreetSpots.openings()`), which takes the spots from the ends they touch.

**A hedge stands before the park's paths are laid.** A park is laid out from its ways in (`ParkLayout`, `src/city/park_layout.gd`; the record minty-ibis): it takes the ways in as an argument, and a hedged park's are those that `CalmEdge` (`src/routes/calm_edge.gd`, the object that says where a calm area can be entered) reads off the walkable ground, each opening one `ParkLayout.Entrance` at its middle. The layout is handed them and `CalmEdge` never asks the layout. An open park's edge is one way in all round, for which nothing is handed over and the layout picks its sides. So the hedge stands, gaps and all, before the layout is made.

**It waits on** nothing the player has to answer. Of step 6 the pictures are done: the hedge a park's tile deep in two heights, its gatepost, their shadows, and the gravel of a way in are in the game's art (`ParkThings`, `src/city/park_things.gd`), and what is left of it is drawing them; step 8 waits for the bigger city's switch (the plan of sandy-penguin, its pull request G), since the parks' size and paths change with it. Step 3 also waits for the plan of tiny-finch, which says which park gets which hedge; step L is not built.

**What is judged:** by the player, in the game: that choosing the side to come from is a decision, and that a hedge reads as something she cannot push through.

## What the player said of it

- 2026-12-19: "Regarding the park, two questions, are the hedges blocking? That might give a twist to some parks because you can only enter in a few places." (inbox #2388 in jolly-otter). Open: the hedge blocks, and does not look like something she can push through.
- 2026-12-19: "we can even do four way entrances for the parks. it depends on each park -- there can be parks without hedge, too." · "the parks with an entrance need the side street be part of the route (only parks that can be entered from elsewhere don't need the street)" (inbox #2442 in plush-yak). Open.
- 2026-12-19, of the hedge in the first picture of her street: "the hedge inside doesn't look like it came from a sensible small park inside there." (inbox #2451 in bouncy-finch). A hedge has to have a park behind it that explains it: paths that lead to its ways in.
- 2026-12-22: "what happened to parks with hedges and fountains and stuff?" · "parks look good. long parks look good, too." (inbox #2672 in round-heron), of pictures with the modelled hedge in them. An approval of the model; open until the parks have it.

**Rules of theirs that hold for it**, in the README of the entry [curly-walrus](../2026-12-23-curly-walrus/README.md): every model.
