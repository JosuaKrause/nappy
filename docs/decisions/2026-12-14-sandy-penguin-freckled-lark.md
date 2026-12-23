# sandy-penguin — Seven fronts for the public buildings, no two alike in a city · 2026-12-23

Step N of the entry's plan (`docs/todo/2026-12-14-sandy-penguin/plan.md`, section 13): the pictures of plaid-toad (the carved stone) and pebbly-sparrow (the stone fronts) go on the public buildings of the game.

**The player's words**, direct quotes: "move what we have already in the game so we don't constantly get old versions of things in mockups" (inbox #2706 in spry-marten); "I love the new portico variants" (inbox #2646 in dappled-toad); "Eagles outward -- looks good" (inbox #2636); the horns make sense above a window and "it does *not* make sense above the main entrance" (inbox #2649 in crisp-panda); "regarding masonry it typically goes only one floor (proportionally)" (inbox #2650 in crisp-panda); "If there were crenellations then they should go around the whole roof" (inbox #2624 in silver-goose).

**Built.** `PublicFront` says what of stone one public building wears, from its look, its roll and its size: one of seven fronts, the portico as before under any of the three reliefs, the three carved sets, the three entrances. `City` deals the looks (`PublicFront.dealt()`), `Building` asks it for each part, `HouseFront` lays them in the plan's order, and `BuildingFire` burns heavy stone in its own loops. `docs/CITY.md`, "A public building wears one of seven fronts", has the rules. `--spawn public[:n]` stands her at one.

**Two public buildings stand in 21 of 22 cities asked, three in the other** (`tests/probes/public_fronts.gd`). So the looks are dealt over the city and not rolled by each house, and **two are alike by what one sees from the street**, the carving over the portico or the entrance: a set's eagles, heads and lions stand on the ledge of the third floor, over the top of the screen for whoever stands at the door, so a portico alone under an eagle and the eagles' set are one front there. The two never look alike, and over many cities each of the seven comes up about as often. More public buildings, so that one city shows all seven, were not made: a front is a picture, and how many public buildings a city has is the generator's.

**Measured**, against the same tree with the portico as the only look: the draws of a frame and the start of a day are the same within the noise (`docs/evidence/sandy-penguin-public-buildings-in-the-game-2026-12-23/`). No page of pictures is held that was not held before: the stone and its fire were on the fronts' two pages already.

**Picks, open to the player's overturn.**
- **Over a road behind it the teeth of the notched edge stand 8 px past the lot**, where any other roof ends with it. This changes the record plaid-toad, which had them end at the lot's end: then the gaps between them lay inside the lot, where no ground is drawn, and were black. Over a sidewalk they end at the 16 px the player chose. Of the public buildings of 160 cities two have a road behind them, each the wall that shuts a street, and none a park, a square or an alley; the rest have a sidewalk or a building.
- One in five of the fronts with an entrance is brick from the ground; one in five of the others with three floors has stone on two.
- Boards are not nailed over a window in heavy stone or beside a corner's: they are wider than the opening and would lie on the stone. Such a window is broken instead.
- An entrance needs two floors, and the notched edge a roof that ends at one height all round; elsewhere another look is dealt.

**Rejected.**
- A roll by each building alone: with two in a city, one city in seven would have shown the same front twice.
- A deal by the look alone, with the relief of a portico alone rolled by the house: in 8 of 234 cities it was the one of the city's other public building.
- The roof's own cells drawn between the teeth where no sidewalk lies behind: no black, and no notch to see either.
