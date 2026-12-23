# sandy-penguin — The houses of the game wear the modelled fronts, a bay and a floor being two tiles · 2026-12-22

Step N of the entry's plan (`docs/todo/2026-12-14-sandy-penguin/plan.md`, sections 3.3 and 13), pull request #2638. It closes silky-koala (one to three floors) and polite-moose (windows on the ground floor, and posters between them), whose records say what each came to.

**The player's words**, direct quotes: "Car rule and bigger city let's build but also start switching over to the new graphics otherwise it will be hard to judge" (inbox #2611 in quiet-quail); of the fronts, "All yes, I might add some comments later but they can go in as is for now" (inbox #2608 in dappled-stork); of the first pictures of the game, "The windows in the mockups (or in game?) are all the same. We need more variation" (inbox #2616 in merry-alpaca); of the varied ones, "Variations look fine", and that cooling machines are likely in the same line (inbox #2619 in merry-alpaca).

**Built.**
- `FrontGrid` counts a bay and a floor as two tiles. A front is put together from the kit's parts in the order they cover each other (`HouseFront` over `CityKit`); `Building` says what each bay has. Fronts of tile-wide bays and their 56 pictures are gone.
- Her building has three floors, her door in its middle bay, six steps and a front yard on each side. The yards keep the bodies they had.
- Every window of a house is dealt its own look, so no two beside or over each other are alike, but for cooling machines, which stand over each other. Bricks are yellow, red and brown by house, hers brown.
- With the power out every window, door and shop is dark, hers too, a lit window keeping its kind. In the late days windows break, houses and shops are boarded, shops are shut, with the kit's pictures.
- The burning house burns in the new openings, from `KitFire`; 88 pictures of the old fire are gone.
- Its smoke rises from the heads of what burns on the top floor, one column over each opening, before the wall and the ledge: "hmm, can it be that the smoke is hidden behind the wall or crenelations?" (inbox #2665 in silky-bison). It began on the ledge, with clear wall under it.
- A public building of two floors or more has one of the three carved reliefs over its portico (`Building._relief()`, the building's own roll), burnt with it, so that no wall over a portico is bare. The player of a picture with such a wall: "contains one portico with a blank wall above just confirming that this is not going into the game like this but we use whatever ornaments / windows / balconies we planned earlier" (inbox #2674).

**Two defects it showed.** The fire was drawn from the row's own feet, half a tile out on the sidewalk, so whoever walked along the wall passed behind the burning shop and was cut in half; it is drawn at the wall now (`FireLook.OnTheFront`), and that was so with the old fire at its doors. And a city that draws no building printed errors for her door's picture, so the city holds the fronts' page itself.

**Measured**, seed 4242, `main` at 63ff4db96 beside this:
- **Draw calls a frame**, walking for fifteen seconds, the mean of three runs: day 1 45 for 46, day 6 56 for 44, day 14 66 for 65. The most in one frame is 74 for 72.
- **The fire** (`docs/evidence/sandy-penguin-the-houses-in-the-game-2026-12-22/measures/`): on a front of ten tiles and three floors it blends 0.52 of a screen for 0.34, with 23 pictures for 30; on one of two floors 0.36 for 0.28, on one floor 0.18 for 0.27. On the widest front of the city, 29 tiles, it is 1.28 for 0.58, one screen drawn over once and a quarter. It is left as it is.
- **The start of a day**, headless, the least of three or four boots taken in turn on a busy machine: day 1 2.45 s for 2.33, day 6 2.60 for 2.57.
- **Pages in memory**: 13 held from the start for 11, 7.6 MiB more (the fronts 4.1 and the fire 5.1, the old page of buildings and the events' page 1.6 less).
- **Not measured:** a frame's time, since other work ran on the machine, and anything on a phone.

**Checks that went, and what holds each behavior now.** The replays of a front's random streams and of the old rolls (`tests/test_ground_floor.gd`) were a copy of the code: a house built again on its lot is the same house, and the rules the rolls serve are asked of the front drawn (escapes apart, none on her block, everything in the open, no two windows alike). The recorded roofs of two houses (`tests/test_city_buildings.gd`) were output kept: the rule beside them stays, that a roof's things stand on its interior. The torn sheets' composing and the four counts of `FrontGrid` nothing in the game asked went with their code. The fire of `clip-2.webp` window by window (`tests/test_building_fire.gd`) was a front of tile-wide bays; its rules are held one by one. Day 8's arrow may stand on the front behind the shell where no ground at the door can be reached, and the run log says so: the way in lies there, and one tested city meets it.

**Picks, open to the player's overturn.**
- The three brick colors, darkened so that people and danger marks read before them.
- Tall windows on 45% of the houses; cooling machines in 25% of the columns of windows, on 75% of their floors; a column keeps its kind of room half the time.
- With the power out the lamp's and the kitchen's window show the plant, the books' the cat, the blind's the curtains, since those rooms have no dark picture of their own.
- Where a fire escape hangs in a house's first bay the rain pipe there is left out.
- Only the smoke of the fire on the roof rises behind the front's edge: the assistant's reading of the words on the smoke, which do not say it. The windows' smoke is drawn behind the flames of the hole in the roof, so that they stay in sight.

**Turned down by the player: a ground floor where every other window makes way for a wall of posters.** It was built first and shown beside the way with every window kept, with the words "A means more posters, B means more windows. I'd go with A". Their answer, direct quote: "B all the windows stay and posters only go in the gaps", and then "but you can place posters on boarded up windows / doors" (inbox #2651 in crisp-panda). So no ground-floor window gives way on any house, of one floor or more; sheets hang in the gaps, on shops, and over the boards of a window or a house's door, in one row everywhere, never on bars: a boarded window's boards are before them (polite-moose).

**A house of one floor has a door, and a shop where its block sells.** The old fronts had neither under two floors, since a floor was one tile. With that rule kept, 91 of 485 fronts on a sidewalk stood without a way in over ten cities, 10 before; now two lots one tile wide do.

**Tried and rejected.** One window style for a house, as the old fronts had: the player's words above. The dark of a power cut as a tint over the lit pictures: a lit room stays lit under a tint. The fire's smaller pictures stretched to the new windows.

**Left to entries of their own:** more kinds of rooms (silky-badger), cages (plaid-lynx), stone below brick (pebbly-sparrow), and the escape's hallways, which still belong to a taller house (azure-bison). **Open in the plan's step N:** the rest of the carved stone on the public buildings, the heads, the eagles and the notched edge that go with a relief, and the entrances with a window over them.
