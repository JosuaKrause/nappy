# polite-llama — A restaurant's tables end at most flush with their house's corner · 2026-12-25

Entry: "A restaurant's tables end at most flush with their house's corner", its one item "The tables end at most flush with their house's corner". The entry is closed by this record.

## What the player said of it

The item's section, whole, with how each sentence is met, and first what they said of the built thing.

- "New: restaurants end at their house's corner -- good" (inbox #2874 in plush-hedgehog): said of two pictures of the two places, before and now, under the question "right like this, or closer to the corner?". The place on both kinds of street stays as built, the tables a little below the corner on a street running up included.
- "restaurants shouldn't stick out into the orthogonal road. they should at most be flush. neither direction currently." (inbox #2847 in gentle-sparrow): a tile is refused where the tables' ground or their drawing would pass the house's corner, on a street running across and on one running up, and so is a seal's site. Counted over cities and days below; the player's two places are pictured in `docs/evidence/polite-llama-tables-at-the-corner-2026-12-25/`.
- "so for new things to convert almost all of the stree blockers (market stall, restaurant, dumpster, etc.) that come up in the tutorial don't read as blocking the sidewalk. we need to properly model them and size them like we did with the van and construction" (inbox #2736 in amber-marten): met before this work, the tables are a model as wide as the sidewalk, and nothing of it is resized here.
- "restaurant looks good" (inbox #2752 in calm-gecko): the model is unchanged.
- "this is a general rule. use the full sidewalk and include the part under the roof in the measurement" (inbox #2752 in calm-gecko): the crossing street's sidewalk is measured to the house's line, the strip under the roof included, and no filling is made shorter or pushed toward the curb.
- "New: all five sidewalk blockers in the running game -- all good. except the food stand looks low detail now." (inbox #2763 in spry-hedgehog): met before this work for the four that keep to their house; the stall is not touched, and its detail is another entry's.
- "if it's people or dogs it's fine. if it's a restaurant or car they should avoid" (inbox #905 in freckled-moose): the crowd's way round the tables is unchanged.
- "yes, slice the cafe tables" (curly-moose #827): met in the drawing it was said of, which the model replaced.
- "I will complain if I notice issues from restaurants etc but for now they look good and nothing stands out." (PLAYTEST-68): the report this answers.
- "in the horizontal restaurant, the right person looks in the wrong direction. in the vertical version they are looking sideways" (PLAYTEST-64): met before this work, and no picture is changed.
- "cafe sitters should have an idle animation, too." (PLAYTEST-56): met before this work, unchanged.
- "a definite bug is that inside fully blocked streets (eg tree) restaurants etc can still spawn which is silly" (PLAYTEST-49 5): met for closed streets before this work, unchanged.
- "restaurants should only increase your excitement when you're actually close" (PLAYTEST-25 9): its noise is unchanged.
- "restaurants don't have people so it's not immediately clear why they would be a problem for the baby" · "walking in a restaurant correctly gets excitement up" (PLAYTEST-07 11, PLAYTEST-07 19): unchanged.
- "Also the same with a restaurant — I never saw one." (PLAYTEST-05 6): the days hold about as many restaurants as before, counted below.

## What is built

- **`SidewalkFilling` keeps how far each filling is drawn** past the middle of its ground (`drawn_to()`: to either side on a street running across; up and down the screen on one running up), from the solid pixels of its pictures, and which fillings keep to their house (`keeping_to_its_house()`: all but the market stall). `reach_along_its_street()` is the further of the drawing and the ground, toward each end. `test_sidewalk_filling.gd` reads the pictures and holds the numbers to them.
- **The rule** is `RowGround.ends_at_its_corners()`: from the body's middle to the junction box there is at least its reach that way. `RowGround` asks it of a tile, and `SealPlanner` of a place before it builds a body there: along a street (`_would_pass_a_corner()`), so a seal steps to a site that keeps to the corner, and at a mouth of the tutorial's route (`_body_in_a_mouth()`), which takes its body further in. A dumpster moved to a window asks nothing of its own: the seals keep a moved body's ground her radius from both junction boxes, which is more than the dumpster draws past its ground, and `test_sidewalk_filling.gd` holds that.
- **One corner rule for each thing**: the parked vehicles' rule (`RowGround._keeps_the_corner_open()`, she can still pass on the crossing sidewalk) is not asked of what keeps to its house. It refuses such a thing only where its ground reaches past the box by more than the crossing sidewalk less her 28px, and a sidewalk is at least 64px, so the flush rule refuses every one of those places already.

## The choices

Open to the player's overturn, except where the restaurant's tables stand, which they approved (above).

- **What is seen counts**, ground and drawing, the item's reading of "stick out".
- **On a street running up, the planter's top stays at the house's line on the ground** and not at the roof's drawn edge, 16px beyond it, so that nobody comes out from behind the roof right into it. With tiles of 32px the two lines refuse the same tiles for the restaurant: the second tile from the corner puts the planter's top a px past the roof's edge, which is what the player saw and reported. The looser line would change nothing for the tables.
- **The soft edge of a picture, half opaque or less, is not counted**, nor its long shadow. With the edge counted the restaurant on a street running across would lose a third tile from the corner for one half-transparent px.
- **The market stall is only counted**: it gets a new place in another entry (sunny-koala).
- **The other three keep to their house too**, read as costing little: a day on average loses about one in a hundred of a kind or less. Some days lose more than one in ten of a kind, listed below; a stricter reading of "a day would lose more than one in ten" would leave those kinds as they were, which is one `keeping_to_its_house()` each.

## The measurement

`tests/probes/polite_llama_fillings_at_corners.gd`, 20 cities by days 1 to 14 (280 city-days), main at `34021799b` beside the branch from it, each day planned as the game plans it (`PlacementProbeDay`, the tutorial's route included).

**Past a corner.** None of the restaurant, dumpster, dug-up sidewalk or scaffolding on the branch. On main, of the bodies the days hold (single ones and seals):

| | on a street running across | up, below a crossing | up, above a crossing | what of it, furthest px |
|---|---|---|---|---|
| restaurant, single (3758) | 447 | 477 (226 on the ground) | 277 | ground 31, drawn 49 |
| restaurant, seal (6894) | 21 | 0 | 0 | ground 31 |
| dug-up, single (815) | 135 | 79 | 107 | ground 36, drawn 61 |
| dug-up, seal (6550) | 22 | 74 (drawing only, but for a few with 4px of ground) | 4 | ground 21 |
| dumpster, seal (4598) | 8 | 37 (drawing only) | 0 | ground 29 |
| scaffolding, seal (2565) | 2 | 95 (drawing only) | 0 | drawn 86 |
| market stall, single (1864), not held to the rule | 590 | 187 | 85 | drawn 46 |

**The market stall still passes the corner**, nearly every second single one (872 of 1867 on the branch). The seals' stalls pass it at a few more places than on main, since a picture with no site that keeps to the corner gives its street to another, often the market pair: the review counted 30 past a corner on main and 39 on the branch, the furthest 37px on a street running across (16 cities by days 1, 5, 9 and 13, and 8 cities of day 2). A single stall reaches furthest on a street running up, below a crossing: 46px as drawn (the table above). So at a few places a restaurant or a dug-up sidewalk that passed the corner is now a stall that passes it. The entry sunny-koala, the stall's new place, holds the rule as part of what it builds.

**How many the days hold**, main and branch, and the days that lose more than one in ten of the kind:

| | main | branch | days with fewer | days losing over a tenth |
|---|---|---|---|---|
| restaurant | 10652 | 10567 | 58 | 1 (16 to 14) |
| dumpster | 4598 | 4584 | 10 | 1 (9 to 8) |
| dug-up sidewalk | 7365 | 7289 | 54 | 8 (worst 13 to 11) |
| scaffolding | 2565 | 2557 | 8 | 2 (worst 5 to 4) |
| market stall (not held to the rule) | 10453 | 10525 | 0 | 0 |
| everything the days hold | 110693 | 110582 | 80 | 0 |

**The loss is not spread evenly**, which the whole count hides, since most of each kind stand in seals, whose number does not change. By the review's count (16 cities), day 1 loses 29 of 345 single restaurants and days 5, 9 and 13 together 3 of 562; of the single dug-up sidewalks 15 of 156 are lost. No city loses more than 6 restaurants on day 1.

**The cost of the seals' plan.** Asked of a body once it was built, the rule made day 1's seal plan slower (587ms beside main's 544ms, the mean of 8 cities). Asked of the place before a body is built, it is no dearer than main (522ms beside 591ms, the same 8 cities; day 9, 354ms beside 389ms), on a loaded PC, where the spread between two runs is as large as the difference.

The sealed streets are the same number on every one of the 280 city-days (35056 in all), and so are the seals' bodies (69128): where a filling's picture has no site that keeps to the corner, the seal takes another picture, the market pair among them.

**Days 1 and 2.** What the walk's lessons stand on the route (the moving van, the delivery van, the man who shouts, the food cart, the repair van and the crash) fills no sidewalk and is untouched. The restaurants, dumpsters and dug-up sidewalks round it that stood past a corner move as on every day.

## The recorded walk of day 10

`test_route_rig`'s walk of day 10 on run seed 2 is recorded anew: the rule moves her goal, and nothing on her way. Read off the walk with main beside it, the things the day stands are 382 on both and differ in two restaurants alone, which passed their corner: one at (4504, 4944) stands at (4504, 4912) and one at (6936, 6496) at (6936, 6592), both thousands of px from her. The neighbor's start is drawn over the sidewalk tiles nothing stands on (`NeighborStarts.offered()`), so two restaurants on other tiles make another list: 830 tiles to draw among where main has 828, and the same draw starts the neighbor at another tile. She walks toward him, re-planning as he moves, and one re-plan steps her back, so she is 27px behind from the 28th sample on.

## What was rejected

- **The parked vehicles' rule** (leave her the crossing sidewalk to walk), which the tables had: it lets them reach 52px onto it.
- **Moving the body after it is placed**, or shortening it: a place is checked before it is accepted, and a filling is never made shorter to fit.
