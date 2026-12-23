# sandy-penguin — Seven fronts for the public buildings, no two alike in a city · 2026-12-23

Step N of the entry's plan (`docs/todo/2026-12-14-sandy-penguin/plan.md`, section 13): the pictures of plaid-toad (the carved stone) and pebbly-sparrow (the stone fronts) go on the public buildings of the game.

**The player's words**, direct quotes: "move what we have already in the game so we don't constantly get old versions of things in mockups" (inbox #2706 in spry-marten); "I love the new portico variants" (inbox #2646 in dappled-toad); "Eagles outward -- looks good" (inbox #2636); the horns make sense above a window and "it does *not* make sense above the main entrance" (inbox #2649 in crisp-panda); "regarding masonry it typically goes only one floor (proportionally)" (inbox #2650 in crisp-panda); "If there were crenellations then they should go around the whole roof" (inbox #2624 in silver-goose).

**Built.** `PublicFront` says what of stone one public building wears, from its look, its roll and its size: one of seven looks, the portico as before, the three carved sets, the three entrances. `City` deals the looks (`PublicFront.dealt()`), `Building` asks it for each part, `HouseFront` lays them in the plan's order, and `BuildingFire` burns heavy stone in its own loops. `docs/CITY.md`, "A public building wears one of seven fronts", has the rules. `--spawn public[:n]` stands her at one.

**Two public buildings stand in 21 of 22 cities asked, three in the other** (`tests/probes/public_fronts.gd`). So the looks are dealt over the city and not rolled by each house: the two never look alike, and over many cities each look comes up about as often. More public buildings, so that one city shows all seven, were not made: a front is a picture, and how many public buildings a city has is the generator's.

**Measured**, against the same tree with the portico as the only look: the draws of a frame and the start of a day are the same within the noise (`docs/evidence/sandy-penguin-public-buildings-in-the-game-2026-12-23/`). No page of pictures is held that was not held before: the stone and its fire were on the fronts' two pages already.

**Picks, open to the player's overturn.**
- The big building over two blocks keeps its plain portico, by which it is known.
- One in five of the fronts with an entrance is brick from the ground; one in five of the others with three floors has stone on two.
- Boards are not nailed over a window in heavy stone or beside a corner's: they are wider than the opening and would lie on the stone. Such a window is broken instead.
- An entrance needs two floors, and the notched edge a roof that ends at one height all round; elsewhere another look is dealt.

**Rejected.** A roll by each building alone: with two in a city, one city in seven would have shown the same front twice.
