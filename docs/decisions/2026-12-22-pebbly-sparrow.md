# pebbly-sparrow — Stone below and brick above, and entrances with a window, are made as parts of the house fronts · 2026-12-22


**What the player asked** (inbox #2631 in grassy-walrus, of new reference photos), direct quotes in their order: "some more ornaments and wall features. one solution to the portico problem: keep the ground floor or first two floors masonry and then switch to brick above. I like that face above the entrance as well. also it shows an entrance that combines a window with a portico", "actually two different solutions to the window above door", "and masonry windows in front of brick walls", "the masonry on the lower floors is a variant not amust". "The portico problem" is the bare wall over a public building's portico of columns (inbox #2616 in merry-alpaca).

**What they said of the pictures** (inbox #2646 and #2648 in dappled-toad), direct quotes: "I love the new portico variants. is there any choice for me to make somewhere? btw the medal and the horn are much smaller in real life. but the big versions are cool, too", and of the three heads over the door "regarding woman 1 is out 2 looks natural like the actual stone 3 looks like someone actually put the color on which is not something that would happen so I'd say 2". So the four fronts A to D stay, the two reliefs are there small and big, and head 2 is installed.

**What was built.** Sixteen parts, each whole and burnt, as pictures of the house fronts' family in `art/illustrated/house-fronts/`, modelled by `stone.py` on the fronts' own wall, light and camera: the smooth stone of the lower floors, its round foot, the corner stones, a cornice or a balustrade where the brick begins, three entrances that belong to the window over them (the window in a broken round pediment with a vase, the frame with columns on a low portico, the woman's head over an arch with a balcony), three surrounds of windows (round, pointed, and a garland under a small cornice) and two reliefs for a bay without a window (the horns of plenty, the winged figure in its circle), and the same two at the size they have in the photos. `CityKit` (`src/city/city_kit.gd`) says where each stands and `tests/test_city_kit.gd` holds it to the models' numbers and the pixels.

**While such a building burns**, its stone stays whole: 88 pictures of fire in `art/illustrated/front-fire/`, made by `doorways.py` and `fire.py` beside `stone.py`. One set of window loops without a frame, plain and behind bars, serves every surround and the window over an entrance, and each entrance's doorway has its hall burning behind a door with one leaf gone (`KitFire`, `src/city/kit_fire.gd`). They cost 0.4 MB of files and about 2.5 MB of picture memory. The plain window's own loops lay their burnt lintel and sill over the heavy stone, and laying the stone again over them cut the flames at its gable. The plain windows' loops are untouched.

Each is one variant among others, and a public building may keep the portico and brick from the ground. The four fronts, the sheet beside the photos, how deep each part is and how the small reliefs were measured are in `docs/evidence/pebbly-sparrow-stone-fronts-2026-12-22/`.

**Nothing in the game lays these parts.** The step N of sandy-penguin's plan builds the houses, and that step's row and section 13 ("The stone of a public building") say what it lays and in which order.

**The builder's picks, open to the player's overturn:**

- The stone and the entrances are made for public buildings first. The parts fit any house, and no rule lays them on one.
- A window over an entrance is the family's own window, laid half a bay off the grid, and a surround is a picture laid over a window, so every room stands in each.
- The entrances need two floors; a building of one floor keeps the portico.
- The window under a garland is only for a floor with smooth stone over it, since the garland rises over its floor's line.
- No surround stands beside corner stones.
- The winged figure's circle and the face are modelled taller than round and than life, so that the camera does not press them flat.
- No lamp is in an entrance, so none has a dark picture for the city without power.
- The small ring is 22 px wide where the photos give 20, and the small horns' panel 22 by 13 where they give 14 by 9: smaller, the two horns look like one bow.
- A building has small reliefs or a big one, never both. Of ten public buildings about three have the small figure, three the small horns, one a big relief. With stone on the ground floor alone the horns stand on the brick over it, on the band over a window of the first brick floor, since the stone's cornice fills the place over the ground floor's windows. None stand under a tall window, whose balcony comes down over that place, and no balustrade runs under one either.
- One in five of the buildings with stone has it on two floors, and only one of three floors.

**Turned down by the player:** the head whose hair is darker than the stone (3), the builder's pick, since it looks as if somebody had put color on it, which nobody would do; and the first head (1), which read as a pale mask. Read as holding for every carving: stone has one color, and what is dark on it is shade and dirt, never paint. The small reliefs keep to it.

**How far up the stone goes**, the player (inbox #2650): "regarding masonry it typically goes only one floor (proportionally) although both versions look okay. it's a way to make a building look glamorous while not exploding its budget. only the first (few) floors are typically looked at by pedestrians so it's not worth extending the facade up too much." So smooth stone on the ground floor is the rule, and two floors, as on building A of the sheets, are the rare one.

**Where the reliefs stand**, the player of the sheet with the small ones (inbox #2649): "yes between horizontal buildings for the medal makes sense the horn makes sense above a window. it does *not* make sense above the main entrance". So the winged figure stands between two windows and the horns, small and big, over a window; the horns over a portico's door, which the sheet had shown on brick, are turned down, and the kit has a place for them over windows alone.

**Asked of the player with the sheets** (the review item pebbly-sparrow): whether the small reliefs read at the game's size.
