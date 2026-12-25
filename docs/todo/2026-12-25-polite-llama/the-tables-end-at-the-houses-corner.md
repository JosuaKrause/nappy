# The tables end at most flush with their house's corner

**What the player gets:** a restaurant at a corner stays on its own house's side of it. Nothing of it stands on, or is drawn over, the sidewalk of the crossing street.

## Why it happens today

Read from the code; the sums are arithmetic, not a count over cities.

- The restaurant's tables are the row `cafe_tables` (`src/events/data/event_catalogue.gd:992`), whose body fills its sidewalk (line 995): a `SidewalkFilling` (`src/events/data/sidewalk_filling.gd:137`), 158 px long along a street running across and 89 px along one running up.
- Whether a tile near a junction takes it is asked by `RowGround._keeps_the_corner_open()` (`src/events/model/row_ground.gd:390`). The question is not whether the body stops at the corner but whether she can still pass on the crossing street's sidewalk: the distance from the tile's middle to the junction box, plus that sidewalk's width, less half the body's length, is at least her width (28 px, `SidewalkStance.HER_WIDTH`). So a body may reach onto the crossing sidewalk by that sidewalk's width less 28: 52 px from a street running across (the sidewalk it reaches onto is 80 px), 44 px from one running up (72 px). The corner tile itself is refused (`EventDef.takes_no_corner()`).
- The tiles' middles are 16, 48, 80 px from the box. On a street running across the first is refused (16 + 80 - 79 = 17) and the second taken, where the tables reach 31 px onto the crossing sidewalk. On a street running up the first is taken (16 + 72 - 44 = 44), where they reach 28 px onto it.
- The rule is the parked vehicles', and the record curly-walrus-gentle-lemur chose it for the tables: "The corner beside a junction stays open: the restaurant's tables and the dug-up sidewalk are refused the tile from which they would shut the crossing street's sidewalk too, by the rule the parked vehicles have (`RowGround`)." The player's words ask more of the tables. `docs/EVENTS.md` describes the rule as it is and changes with the build.

## The two replays

Seed 1608736915, day 3, on the build of 8f0c94dd7, the player's own screenshots.

- **She stands at tile (73, 109).** The tables are on the upper sidewalk of a street running across, and their ground reaches about 32 px past the house's corner onto the sidewalk of the street running up, as the sums say. [The picture](../../evidence/gentle-sparrow-four-screenshots-2026-12-25/restaurant-across.webp).
- **She stands at tile (50, 77).** The tables are on the left sidewalk of a street running up, below a street running across. Worked out from the screenshot and the 79 px the debug text gives as the distance to them, not measured in a run: their middle is on the second tile from the corner, so their ground ends about 4 px inside the house's line. What passes the corner here is the drawing: the planter stands about 22 px higher than its ground and is drawn up the screen to the edge of the house's roof, which is 16 px past the house's line, over the crossing street's sidewalk. A rule on the ground alone leaves this picture as it is. [The picture](../../evidence/gentle-sparrow-four-screenshots-2026-12-25/restaurant-up.webp).

**Read as** (the assistant's reading, open to the player's overturn): what is seen counts, so neither the ground nor the drawing of a restaurant passes its house's corner into the crossing street, and the crossing sidewalk includes the strip the roof hides. On a street running up below a crossing, which line the drawn planter may reach, the house's line on the ground or the roof's drawn edge 16 px beyond it, their words do not say further than that they sent a planter level with the roof's edge as sticking out. The pick is the house's line on the ground, shown to them as pictures.

## What holds

- A place is checked before it is accepted and never moved afterwards: a tile that would take the tables past the corner is refused.
- Every day stays winnable. How many restaurants a day holds, and how many are shut streets' pairs (`cafe_pair`), is counted before and after. A seal puts its pair at the street's middle and steps along only where the middle holds something (`SealPlanner._seal_along_tile()`, which asks no corner rule), so the seals are counted too; a mouth of the tutorial's route keeps them out of the junction's box (`_body_in_a_mouth()`).
- The parked vehicles keep their rule; nothing is said of them.

## The other fillings are counted

For the market stall, the dumpster, the dug-up sidewalk and the scaffolding, over cities and days, on both kinds of street: how many reach past a corner, on the ground and as drawn. Their lengths across and up are 106 and 34 px for the stall, 154 and 106 for the dumpster, 137 and 105 for the dug-up sidewalk, 103 and 96 for the scaffolding. The corner question is asked only of a body whose half length along a street running across is over 60 px (`RowGround._can_reach_a_corner()`), so of the stall and the scaffolding only the corner tile itself is refused, and from the tile beside it they reach 37 and 36 px past the corner on a street running across. The dumpster and the scaffolding are put down by seals alone. The stall's new place at the curb is the entry sunny-koala's.

**Checks:** over generated cities and days, neither the ground nor the drawing of a restaurant passes its house's corner; the two replays pictured before and after and shown to the player; the recorded day of `test_observers`, with every difference explained. **city**, **events** and **balance** govern the files.

## What the player said of it

- 2026-12-25: "restaurants shouldn't stick out into the orthogonal road. they should at most be flush. neither direction currently." (inbox #2847 in gentle-sparrow). Open: this item.
- 2026-12-23: "so for new things to convert almost all of the stree blockers (market stall, restaurant, dumpster, etc.) that come up in the tutorial don't read as blocking the sidewalk. we need to properly model them and size them like we did with the van and construction" (inbox #2736 in amber-marten). Met: the tables are a model as wide as the sidewalk.
- 2026-12-23: "restaurant looks good" (inbox #2752 in calm-gecko). The model is approved, its guests' and waiter's movements among it.
- 2026-12-23: "this is a general rule. use the full sidewalk and include the part under the roof in the measurement" (inbox #2752 in calm-gecko). Met, and it holds here: the crossing street's sidewalk includes the strip under the roof.
- 2026-12-24: "New: all five sidewalk blockers in the running game -- all good. except the food stand looks low detail now." (inbox #2763 in spry-hedgehog). Met: the tables are approved as they are in the game.
- 2026-11-01: "if it's people or dogs it's fine. if it's a restaurant or car they should avoid" (inbox #905 in freckled-moose). Met: the crowd walks round it.
- 2026-10-24: "yes, slice the cafe tables" (curly-moose #827). Met in the drawing it was said of, which the model replaced.
- *Playtest 68:* "I will complain if I notice issues from restaurants etc but for now they look good and nothing stands out." (PLAYTEST-68).
- *Playtest 64:* "in the horizontal restaurant, the right person looks in the wrong direction. in the vertical version they are looking sideways" (PLAYTEST-64). Met.
- *Playtest 56:* "cafe sitters should have an idle animation, too." (PLAYTEST-56). Met.
- *Playtest 49:* "a definite bug is that inside fully blocked streets (eg tree) restaurants etc can still spawn which is silly" (PLAYTEST-49 5). Met for closed streets.
- *Playtest 25:* "restaurants should only increase your excitement when you're actually close" (PLAYTEST-25 9). Met: its noise reaches 64 px.
- *Playtest 7:* "restaurants don't have people so it's not immediately clear why they would be a problem for the baby" · "walking in a restaurant correctly gets excitement up" (PLAYTEST-07 11, PLAYTEST-07 19). Met.
- *Playtest 5:* "Also the same with a restaurant — I never saw one." (PLAYTEST-05 6). Met.
