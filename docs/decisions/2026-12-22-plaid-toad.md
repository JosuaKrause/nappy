# plaid-toad — The public buildings carry carved stone, in three sets · 2026-12-22

plaid-toad's work, pull request #2626.

**The player's words**, direct quotes. On the picture of a public building in the running game: "Houses, public building the portico creates a big gap. Maybe we can improve that. For the public building can we also add the gargoyles / faces / credelations from the references?" (inbox #2616 in merry-alpaca), and then: "You could use ornaments above the portico as well" (inbox #2616 in merry-alpaca). "Credelations" is read as crenellations, the notched top edge of a wall. After the first sheets: "Love all three new porticos plus buildings. One thing is do the door ornaments need a base plate?" (inbox #2624 in silver-goose), "If there were crenellations then they should go around the whole roof" (inbox #2624 in silver-goose), and, told that the ornaments do not need it and that both ways come side by side: "Let's look at a version without base plates" (inbox #2624 in silver-goose). Shown both ways, and the crouched eagles: "the versions without the base plate actually look good. also the eagle statue needs to be either facing forward or consistently facing outward meaning the right side needs to be mirrored" (inbox #2631). Of the two sheets with the eagles turned outward, `eagles-outward-3.png` and `notched-all-round-3.png`: "Eagles outward -- looks good -- same for the gargoyles." (inbox #2636). "Same for the gargoyles" is read as a yes to them too; the crouched eagles stand where two carved beasts called the gargoyles stood before.

**Built.** 33 pictures in the fronts' family (`art/illustrated/house-fronts/`), rendered by `tools/render-models.sh house-fronts`, and their lines in `CityKit`: `over_the_portico()`, `on_the_ledge()`, `gargoyle()`, `pier()`, `round_the_roof()`, `Strip.NOTCHED` and `NOTCHES_OVER_THE_ROOF`. `tests/test_city_kit.gd` holds them to the models' numbers and to their pixels, that they leave room for a sheet, a window and each other, that the crouched eagles look outward on every front, and that nothing of the back's teeth stands farther than a roof may reach. No house draws them: the step that lays the fronts does (sandy-penguin's plan, section 13).

**Three sets, so that public buildings differ**, all three with the player's yes:
- **A**: an ox skull between garlands and wheels over the portico, two giant helmeted heads on piers beside it. After `facade-art-deco-heads-01.jpg`.
- **B**: an eagle with spread wings over the portico, a branch of laurel under each wing; the notched edge round the roof; and on it eagles crouched on carved bases, the gargoyles. After `rooftop-eagle-parapet-01.jpg` (a stone eagle crouched on a parapet's corner, its wings folded, its head bent forward) and `facade-art-deco-parapet-carvings-01.jpg` (another at the foot of the giant heads' pier, and a parapet of raised blocks with sloped covers and carved panels between them, which the notches follow: a groove, a step, a sloped cover, a boss in each gap).
- **C**: a lion between two wreaths with shields, lions on the ledge. After `facade-terracotta-cornice-01.jpg`.

**The notches end where a roof ends.** The player chose how far a roof reaches over the sidewalk behind it, 16 px, "that keeps the dog still visible / recognizable" (inbox #2520 in golden-lemur; the record fluffy-otter, where 24 px is rejected). The back's teeth stand 8 px over the roof's last row, so a roof with notches ends 8 px earlier: its teeth end at 16 px over a sidewalk, and at the lot's end over an alley, a courtyard, a square or a park. Between two teeth one sees the ground behind.

**No base plate.** The reliefs lie straight on the bricks, with a peg, a ribbon or a small ledge of their own. On yellow, red and brown brick none falls apart; the eagle on yellow stands out least. The versions on a flat framed panel are deleted; what they looked like is in `plate-or-brick-2.png` of the evidence folder.

**The crouched eagles look outward**, with the player's yes, away from the building's middle: to the west on its west half, to the east on its east half (`CityKit.gargoyle()`, asked with the eagle's place and the building's width). The eastern one is the model turned round and rendered under the same light, not the western picture flipped: 575 of its 2720 pixels differ from the flipped one, by 48 of 255 at most.

**Decided here, open to overturning:**
- **A crouched eagle that stands alone looks outward too**, by the half it is on: the eye has the building's end to go by, and one rule holds for every front. On the very middle there is no outward, and it would look to the west, as the eagle over the portico does; the places the plan gives the eagles never fall there.
- **The eagle over the portico keeps its head turned to the west**: it is a relief that faces the street with its breast and both wings, its head in profile as on a coat of arms, and it stands in the middle, where neither side is outward. "The eagle statue" is read as the crouched one, the only one there are two of.
- **The eagle over the portico stays beside the crouched ones**: they read as one family, the same stone, feathers and beak in another posture.
- **A crouched eagle is turned to its side and a little to the street**, so that its head and beak stand clear of its body, as in the photograph.
- **Everything is the portico's stone**, with no color of its own. The heads are about twice as wide as a walker's, cut in flat faces and hollow eyed, so that none is a person at a window.
- **The wall over the portico is filled by a relief**, not by windows: the portico's gable rises 17 px over its floor, where a window's sill is.
- **The stone is lit from the street, as a front is, and its shade on the roof falls to the south-west**, as every other thing's there does (`RoofSilhouettes.FALL`).
- **A corner of the back is a whole tile**, a side and the back in one, so that their shades do not lie on each other twice.
- **A side's teeth stand every 16 px of the screen**, not at the front's true distance, where they would hide the gaps between them.
- **A pier ends on a bracket over the ground floor**, and what stands at the ledge ends 17 px under the wall's head at most, so a sheet keeps its place between two windows, on a house of one floor too.
- **No picture for the power being out**: stone sheds no light.
- **The burnt looks are the same shapes in black**; of the notched edge one tooth is gone in one of its two pictures.
- **`places_carved.json` is a file of its own** beside `places.json`, since another script writes it.

**What it takes.** The page is 1177 by 1006 px, 4.7 MB as the graphics card holds it and 0.75 MB as a file, against 1014 by 1064, 4.3 MB and 0.6 MB. A front of five bays and three floors, the widest on a block of ten tiles, is 32 pictures without the carvings and 39, 35 and 37 with A, B and C; one of seven bays, on the widest block the game can be given, 46 and 53, 50 and 53. Round the roof the notches are laid in the place of the edge drawn there now, a picture for a picture.

**Rejected:**
- **A large arched window over the portico**, the second of the two ways the player was offered: their second note asks for ornaments there. It is not drawn.
- **Heads seen straight on**: from the game's camera the helmet hid the face, so they lean back.
- **Winged gargoyles hanging under the ledge**, one on every line: at the game's size they read as bats or arrowheads. And **a crouched beast with a snout**, which followed no photograph.
- **A flat framed panel under each relief**, the base plate: the player's pick is without.
- **All the crouched eagles turned to the west**: the player asked for outward.
- **Crouched eagles that face forward**, the other way the player named: seen straight from the front one is a lump from the game's camera, its beak lost before its breast.
- **Teeth that stand 24 px over the sidewalk behind**, on a roof that ends at 16.
- **One sun to the south-east for the stone and the shade it throws**: the shade ran up the screen, against that of every vent beside it.
