# sandy-penguin — The houses of the game wear the modelled fronts, a bay and a floor being two tiles · 2026-12-22

Step N of the entry's plan (`docs/todo/2026-12-14-sandy-penguin/plan.md`, sections 3.3 and 13), pull request #2638. It closes silky-koala (one to three floors) and polite-moose (windows on the ground floor, and posters between them), whose records say what each came to.

**The player's words**, direct quotes: "Car rule and bigger city let's build but also start switching over to the new graphics otherwise it will be hard to judge" (inbox #2611 in quiet-quail); of the fronts, "All yes, I might add some comments later but they can go in as is for now" (inbox #2608 in dappled-stork); of the first pictures of the game, "The windows in the mockups (or in game?) are all the same. We need more variation" (inbox #2616 in merry-alpaca); of the varied ones, "Variations look fine", and that cooling machines are likely in the same line (inbox #2619 in merry-alpaca).

**Built.**
- `FrontGrid` counts a bay and a floor as two tiles. A front is put together from the kit's parts in the order they cover each other (`HouseFront` over `CityKit`); `Building` says what each bay has. Fronts of tile-wide bays and their 56 pictures are gone.
- Her building has three floors, her door in its middle bay, six steps and a front yard on each side. The yards keep the bodies they had.
- Every window of a house is dealt its own look, so no two beside or over each other are alike, but for cooling machines, which stand over each other. Bricks are yellow, red and brown by house, hers brown.
- With the power out every window, door and shop is dark, hers too, a lit window keeping its kind. In the late days windows break, houses and shops are boarded, shops are shut, with the kit's pictures.
- The burning house burns in the new openings, from `KitFire`; 88 pictures of the old fire are gone.

**Two defects it showed.** The fire was drawn from the row's own feet, half a tile out on the sidewalk, so whoever walked along the wall passed behind the burning shop and was cut in half; it is drawn at the wall now (`FireLook.OnTheFront`), and that was so with the old fire at its doors. And a city that draws no building printed errors for her door's picture, so the city holds the fronts' page itself.

**Measured**, seed 4242, `main` at 63ff4db96 beside this:
MEASURES

**Checks that went, and what holds each behavior now.** The replays of a front's random streams and of the old rolls (`tests/test_ground_floor.gd`) were a copy of the code: a house built again on its lot is the same house, and the rules the rolls serve are asked of the front drawn (escapes apart, none on her block, everything in the open, no two windows alike). The recorded roofs of two houses (`tests/test_city_buildings.gd`) were output kept: the rule beside them stays, that a roof's things stand on its interior. The torn sheets' composing and the four counts of `FrontGrid` nothing in the game asked went with their code. The fire of `clip-2.webp` window by window (`tests/test_building_fire.gd`) was a front of tile-wide bays; its rules are held one by one. Day 8's arrow may stand on the front behind the shell where no ground at the door can be reached, and the run log says so: the way in lies there, and one tested city meets it.

**Picks, open to the player's overturn.**
- Half of the ground floor's windows made way for posters, and two rows of them on the last days (polite-moose has the figures).
- The three brick colors, darkened so that people and danger marks read before them.
- Tall windows on 45% of the houses; cooling machines in 25% of the columns of windows, on 75% of their floors; a column keeps its kind of room half the time.
- With the power out the lamp's and the kitchen's window show the plant, the books' the cat, the blind's the curtains, since those rooms have no dark picture of their own.
- Where a fire escape hangs in a house's first bay the rain pipe there is left out.

**Tried and rejected.** One window style for a house, as the old fronts had: the player's words above. The dark of a power cut as a tint over the lit pictures: a lit room stays lit under a tint. The fire's smaller pictures stretched to the new windows.

**Left to entries of their own:** more kinds of rooms (silky-badger), cages (plaid-lynx), carvings (plaid-toad), stone below brick (pebbly-sparrow), and the escape's hallways, which still belong to a taller house (azure-bison).
