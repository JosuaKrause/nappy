# bouncy-rabbit — The AC cages match the house's other bars and stay within their window · 2026-12-22

**What the player asked** (inbox #2658 in silky-bison), direct quote: "the ac cages I'm not a super fan of. the one where the ac is at the top let's skip that (and the white one; it's suddenly a completely new color). the bellied one looks okay but the bars should match other bars style (or other windows should have the same style of bars). the diamond cage one works but the cage sticks out to the side the same problem the original cage had". It is about the five cages of plaid-lynx.

**And of the first mend** (inbox #2676), direct quote: "now the ACs just look flat. my only ask is to make the cage closer to the AC so that it doesn't stick out. maybe make the AC smaller if it doesn't fit but the cage doesn't go outside the boundary of the window in 3d. how it looks like projected is independent of that". Read as: seen from straight in front, machine and cage lie within the window; how far they stand out toward the street, and where that lands on the slanted picture, is free.

**And of the third try** (inbox #2676), direct quote: "your 3d ac models show me what the problem is. you're correcting for perspective in the mesh one which obviously makes it look wrong from that perspective. the left one has no horizontal bar on top of the ac which makes it look like a flat bar in 2d and the same with the bulging one. -- the horizontal bars help make out the shape when drawn from up front so if they're missing or distorted to show the wrong shape the shape doesn't read how it should". Read as: each cage is modelled as the real thing is, regular on every face, with nothing bent for the game's camera, and has level bars where its shape turns.

**And of the fourth try**, direct quote: "for the ac cages it looks like you're modeling while looking at the 2d picture. that will give uniform spacing on the 2d picture which is *not* what we want. there is still no horizontal bar on top of the first ac. there is no support horizontal bar for the mesh one and the bulged one spaces the horizontal bars for 2d instead of just spacing them how it would make sense in 3d". Read as: the models are made first and alone, in real lengths, by one rule for the level bars of all three, and the game's pictures are rendered from them after the player's yes, and taken as they come.

**And of the models made anew**: "AC looks good" (inbox #2693), and of few level bars or many, "let's do the fewer cross bars" (inbox #2695).

**What was built.**

- **Two cages are gone**, the machine at the window's head (`_top`) and the white one (`_white`): four pictures, their rows and their shares.
- **The three left are in the bars of the house's other ground floor windows**: gray, two pixels wide, six apart. The box at the foot and the bellied bars stand where the bars of those windows' `grille()` stand, in its color and thickness. The mesh has a frame of the same bars, where they stand.
- **No cage shows beside its window's opening**, columns 19 to 44 of the 64 px bay; before, the box reached 17 to 46, the mesh from 17, the bellied bars 17 to 46. `tests/test_city_kit.gd` holds it, and fails on the pictures there were.
- **Machine and cage stand out toward the street**, the machine 41 cm and the cage 49, where the opening is 104 wide; the first ones stood out 18 and 38. One sees the machine's top, lit, and the cage's, and their shade falls on the wall and the sill.
- **The models are in real lengths, with as few level bars as their photographs have**, placed along the upright bar. The box: one at the head, one half way down the flat part, one where that meets the box's top, one half way over the machine, one at the front upper edge and one at the foot. The belly: four, evenly spaced along the bent bar at 48 cm, the last at its foot. The mesh: its frame's edges and one bar holding up the screen at half the window's height, with diamonds of 10 by 15 cm, the same on every face.
- **The game's pictures are the models as they come**: no bar moved, thickened or left out for the picture. A level bar is about a pixel thick, so some are faint at the game's size and the third of the bellied bars, before the machine, is all but gone; the mesh's diamonds are a checker of pixels there and the machine behind them is hard to make out (`bars.py` in the evidence folder counts the bars).
- **The machine is a little smaller and the cage close round it**: 78 cm wide for 80 (62 for 72 behind the mesh) and 51 high for 68, a few centimeters off the bars.

**Which side changes to match** was open in the player's words ("or other windows should have the same style of bars"). The cages change, since every barred room would need a second picture otherwise (the entry's proposal).

**Picks open to the player's overturn.**

- **The wire of the mesh is black in the gray frame.** The entry proposed gray for both. In gray the diamonds are lost before the glass by day, which is as bright, and are weak before a lit room; the player said that the diamonds work. Rendered both ways on the fourth try's coarser diamonds (`fourth/mesh-wire.png`), the gray wire a little thicker and with a darker machine behind it, to give it its best chance. Tried and not taken: a lighter gray, a darker gray, diamonds of eight pixels.
- **The box at the foot is mended too**, which the player did not name: it had both faults.
- **The bellied bars belly out toward the street alone** and do not swing out to the sides at the foot: the cage may not go past the window's sides.
- **The machines of the upper floors are as they were**, 18 cm out and with no cage; the player's words are about the caged ones, and the review item asks.
- **The bellied cage has lost its two iron hearts.** Whether they should go was an open question to the player, and the entry proposed it: they were faint on dark glass and belonged to the thin black bars.
- **The shares** of the two that went fall to the three by their weights (`CoolingMachines`): 0.43, 0.43 and 0.14, for 0.35, 0.35 and 0.12.
- **How many level bars there are.** The player picked few (inbox #2695); a set with a bar every 21 cm on all three, far too many beside the photographs, is kept in `every-21-cm/` of the evidence folder for the player to compare. With 13 cm the cages were ladders that hid the machine.
- **The cage stands out 49 cm**, 3 cm farther than in the fourth try, and the machine with it.

**Turned down by the player: the flat ones, the third try and the fourth.** The first mend took "sticks out" for the picture and pressed the cage to the wall, 5.8 out, for its foot and shade to stay small; the machine then looked flat. The third stood out 46 cm, with thin level bars that nobody saw and with diamonds stretched for the camera on the mesh's top. The fourth had bars on every edge of the boxes and five round the belly, but each was set by the rows it fills in the game's picture, and a bar across the box's front was left out for how it looked there. All are kept in the evidence folder (`before/`, `flat/`, `third/`, `fourth/`), and the two cages that are gone in `docs/evidence/archive/rejected-graphics/cooling-machine-cages-2026-12-22/`.

**As it was:** the machine through the wall with its black grille, the bare windows of the upper floors. The black grille stands on the first floor over gray bars; nobody asked for it to change, and the review item names it.

**The fire** (sunny-beaver): a caged window stays an exception, for another reason than before. No cage is wider than the burnt frame, but its foot hangs lower: counted as `measure.py` of the fire's record counts, a barred window's loops leave 38 px of the box in sight, 52 of the mesh and 35 of the bellied bars, where it is 16 at most of the other barred windows. So a house that burns lays its burnt window under the fire there, as the plan said.

**Verified.** `cages.py` rendered the family's twelve pictures; the six caged windows are installed, the bare windows and the machines through the wall are what they were. `places.json` is as it was: no ground point and no opening depends on a cage, and `tests/test_city_kit.gd` holds the table to the pictures. No capture of the game: no house draws these pictures until step N of sandy-penguin's plan.
