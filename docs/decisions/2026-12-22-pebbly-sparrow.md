# pebbly-sparrow — Stone below and brick above, and entrances with a window, are made as parts of the house fronts · 2026-12-22


**What the player asked** (inbox #2631 in grassy-walrus, of new reference photos), direct quotes in their order: "some more ornaments and wall features. one solution to the portico problem: keep the ground floor or first two floors masonry and then switch to brick above. I like that face above the entrance as well. also it shows an entrance that combines a window with a portico", "actually two different solutions to the window above door", "and masonry windows in front of brick walls", "the masonry on the lower floors is a variant not amust". "The portico problem" is the bare wall over a public building's portico of columns (inbox #2616 in merry-alpaca).

**What was built.** Fourteen parts, each whole and burnt, as pictures of the house fronts' family in `art/illustrated/house-fronts/`, modelled by `stone.py` on the fronts' own wall, light and camera: the smooth stone of the lower floors, its round foot, the corner stones, a cornice or a balustrade where the brick begins, three entrances that belong to the window over them (the window in a broken round pediment with a vase, the frame with columns on a low portico, the woman's head over an arch with a balcony), three surrounds of windows (round, pointed, and a garland under a small cornice) and two reliefs for a bay without a window (the horns of plenty, the winged figure in its circle). `CityKit` (`src/city/city_kit.gd`) says where each stands and `tests/test_city_kit.gd` holds it to the models' numbers and the pixels.

**While such a building burns**, its stone stays whole: 88 pictures of fire in `art/illustrated/front-fire/`, made by `doorways.py` and `fire.py` beside `stone.py`. One set of window loops without a frame, plain and behind bars, serves every surround and the window over an entrance, and each entrance's doorway has its hall burning behind a door with one leaf gone (`KitFire`, `src/city/kit_fire.gd`). They cost 0.4 MB of files and about 2.5 MB of picture memory. The plain window's own loops lay their burnt lintel and sill over the heavy stone, and laying the stone again over them cut the flames at its gable. The plain windows' loops are untouched.

Each is one variant among others, and a public building may keep the portico and brick from the ground. The four fronts, the sheet beside the photos and how deep each part is are in `docs/evidence/pebbly-sparrow-stone-fronts-2026-12-22/`.

**Nothing in the game lays these parts.** The step N of sandy-penguin's plan builds the houses, and that step's row and section 13 ("The stone of a public building") say what it lays and in which order.

**The builder's picks, open to the player's overturn:**

- The stone and the entrances are made for public buildings first. The parts fit any house, and no rule lays them on one.
- A window over an entrance is the family's own window, laid half a bay off the grid, and a surround is a picture laid over a window, so every room stands in each.
- The entrances need two floors; a building of one floor keeps the portico.
- The window under a garland is only for a floor with smooth stone over it, since the garland rises over its floor's line.
- No surround stands beside corner stones.
- The winged figure's circle and the face are modelled taller than round and than life, so that the camera does not press them flat.
- No lamp is in an entrance, so none has a dark picture for the city without power.
- The woman's hair and the bracket behind her are darker than the stone, so that she reads as a woman at the game's size. With all of her in one tone she read as a pale mask; with her hair in the stone's own tone she reads, but less.

**Still open, asked of the player with the sheets** (the review item pebbly-sparrow): which of the four mixes stay, and which of the two heads.
