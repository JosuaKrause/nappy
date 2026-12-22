# sandy-penguin — The public buildings carry carved stone, in three sets · 2026-12-22

On the picture of a public building in the running game the player wrote: "Houses, public building the portico creates a big gap. Maybe we can improve that. For the public building can we also add the gargoyles / faces / credelations from the references?" (inbox #2616), and then: "You could use ornaments above the portico as well" (inbox #2616). After the first sheets: "Love all three new porticos plus buildings. One thing is do the door ornaments need a base plate?" and "If there were crenellations then they should go around the whole roof" (inbox #2616). "Credelations" is read as crenellations, the notched top edge of a wall.

**Built.** 37 pictures in the fronts' family (`art/illustrated/house-fronts/`), rendered by `tools/render-models.sh house-fronts`, and their lines in `CityKit`: `over_the_portico()`, `on_the_ledge()`, `pier()`, `round_the_roof()` and `Strip.NOTCHED`. `tests/test_city_kit.gd` holds them to the models' numbers and to their pixels, and that they leave room for a sheet, a window and each other. No house draws them: the step that lays the fronts does (the plan, section 13).

**Three sets, so that public buildings differ:**
- **A**: an ox skull between garlands and wheels over the portico, two giant helmeted heads on piers beside it. After `facade-art-deco-heads-01.jpg`.
- **B**: an eagle between upright panels of leaves, the notched edge, gargoyles on it. The eagle is after `facade-art-deco-parapet-carvings-01.jpg` and `rooftop-eagle-parapet-01.jpg`.
- **C**: a lion between two wreaths with shields, lions on the ledge. After `facade-terracotta-cornice-01.jpg`.

**The notched edge and the gargoyles are in no photograph found** among the `facade-`, `entrance-`, `courtyard-`, `stone-tower-` and `rooftop-` ones looked at, so their shapes are the builder's.

**Decided here, open to overturning:**
- **Everything is the portico's stone**, with no color of its own. The heads are about twice as wide as a walker's, cut in flat faces and hollow eyed, so that none is a person at a window.
- **The wall over the portico is filled by a relief**, not by windows: the portico's gable rises 17 px over its floor, where a window's sill is.
- **Each relief is there twice, on a framed plate and straight on the bricks**, until the player picks. The builder's pick is without: on yellow, red and brown brick none falls apart, the eagle on yellow standing out least. The way not picked is deleted.
- **The back's notches stand 9 px over the roof's last row**, so that whoever walks behind passes behind them, and a side's teeth stand every 16 px of the screen, not at the front's true distance, where they would hide the gaps between them.
- **A pier ends on a bracket over the ground floor**, and what stands at the ledge ends 17 px under the wall's head at most, so a sheet keeps its place between two windows, on a house of one floor too.
- **No picture for the power being out**: stone sheds no light.
- **The burnt looks are the same shapes in black**; of the notched edge one tooth is gone in one of its two pictures.
- **`places_carved.json` is a file of its own** beside `places.json`, since another script writes it.

**What it takes.** The page is 1074 by 1130 px, 4.9 MB as the graphics card holds it and 0.78 MB as a file, against 1014 by 1064, 4.3 MB and 0.6 MB. A front of five bays and three floors, the widest on a block of ten tiles, is 32 pictures today and 39, 35 and 37 with A, B and C; one of seven bays, on the widest block the game can be given, 46 and 53, 50 and 53. Round the roof the notches are laid in the place of the edge drawn there now, a picture for a picture, and two more for the corners.

**Rejected:**
- **A large arched window over the portico**: the player's second note asks for ornaments there.
- **Heads seen straight on**: from the game's camera the helmet hid the face, so they lean back.
- **Gargoyles with wings hanging under the ledge**, one on every line: at the game's size they read as bats or arrowheads. They crouch on the ledge, are larger and fewer, and have a snout, shoulders and a bracket that takes most of their shade.
