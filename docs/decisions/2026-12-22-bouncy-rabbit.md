# bouncy-rabbit — The AC cages match the house's other bars and stay within their window · 2026-12-22

**What the player asked** (inbox #2658 in silky-bison), direct quote: "the ac cages I'm not a super fan of. the one where the ac is at the top let's skip that (and the white one; it's suddenly a completely new color). the bellied one looks okay but the bars should match other bars style (or other windows should have the same style of bars). the diamond cage one works but the cage sticks out to the side the same problem the original cage had". It is about the five cages of plaid-lynx.

**And of the first mend** (inbox #2676), direct quote: "now the ACs just look flat. my only ask is to make the cage closer to the AC so that it doesn't stick out. maybe make the AC smaller if it doesn't fit but the cage doesn't go outside the boundary of the window in 3d. how it looks like projected is independent of that". Read as: seen from straight in front, machine and cage lie within the window; how far they stand out toward the street, and where that lands on the slanted picture, is free.

**And of the third try** (inbox #2676), direct quote: "your 3d ac models show me what the problem is. you're correcting for perspective in the mesh one which obviously makes it look wrong from that perspective. the left one has no horizontal bar on top of the ac which makes it look like a flat bar in 2d and the same with the bulging one. -- the horizontal bars help make out the shape when drawn from up front so if they're missing or distorted to show the wrong shape the shape doesn't read how it should". Read as: each cage is modelled as the real thing is, regular on every face, with nothing bent for the game's camera, and has level bars where its shape turns.

**What was built.**

- **Two cages are gone**, the machine at the window's head (`_top`) and the white one (`_white`): four pictures, their rows and their shares.
- **The three left are in the bars of the house's other ground floor windows**: gray, two pixels wide, six apart. The box at the foot and the bellied bars are the model's own `grille()` for those windows with another profile, so they cannot come apart. The mesh has a frame of the same bars, where they stand.
- **No cage shows beside its window's opening**, columns 19 to 44 of the 64 px bay; before, the box reached 17 to 46, the mesh from 17, the bellied bars 17 to 46. `tests/test_city_kit.gd` holds it, and fails on the pictures there were.
- **Machine and cage stand out toward the street**, the machine 9.5 and the cage 11.5, where the opening is 26 wide; the first ones stood out 4.4 and 9.6. One sees the machine's top, lit, and the cage's, and their shade falls on the wall and the sill from column 4, as the first ones' did from 5.
- **Level bars show the shape.** The box and the mesh's box have one on every edge, as thick as the upright bars; the belly has one at its foot, one where it is fullest and three thin ones up to where it is flat, each as far out as the bars are there. The third try had one at the box's front upper edge and one at the top's back edge already, but thin, set under the corner and in the same gray, so that neither was seen.
- **The mesh has the same diamond on every face**, measured on the face; before, those on the box's top were stretched so that they looked as high from the game's camera as those of its front. Its wires run on round the edges.
- **No level bar is moved off its bars** to fill a row of the picture: the box's depth and height are chosen so that its edges fill rows, and the belly's level bars are moved along the upright ones, by half a row at most.
- **The machine is a little smaller and the cage close round it**: 19.6 wide for 20 (15.6 for 18 behind the mesh) and 13.2 high for 17, a few centimeters off the bars.

**Which side changes to match** was open in the player's words ("or other windows should have the same style of bars"). The cages change, since every barred room would need a second picture otherwise (the entry's proposal).

**Picks open to the player's overturn.**

- **The wire of the mesh is black in the gray frame.** The entry proposed gray for both. In gray the diamonds are lost before the glass by day, which is as bright, and are weak before a lit room; the player said that the diamonds work. Rendered both ways (`mesh-wire.png`), the gray wire a little thicker and with a darker machine behind it, to give it its best chance. Tried and not taken: a lighter gray, a darker gray, diamonds of eight pixels.
- **The box at the foot is mended too**, which the player did not name: it had both faults.
- **The bellied bars belly out toward the street alone** and do not swing out to the sides at the foot: the cage may not go past the window's sides.
- **The machines of the upper floors are as they were**, 4.4 out and with no cage; the player's words are about the caged ones, and the review item asks.
- **The bellied cage has lost its two iron hearts.** Whether they should go was an open question to the player, and the entry proposed it: they were faint on dark glass and belonged to the thin black bars.
- **The shares** of the two that went fall to the three by their weights (`CoolingMachines`): 0.43, 0.43 and 0.14, for 0.35, 0.35 and 0.12.

- **How many level bars the belly has**, and that the box has none halfway down its front. With one there, the rows of the front were as far apart as those of the top, and the box looked like one flat grid.
- **What the game's size still hides**: the bar where the box's top meets the flat bars, and the belly's thin ones, are gray on the machine's white top and hard to see. The belly is the one that reads least from the front, since its bars may not swing out to the sides.

**Turned down by the player: the flat ones and the third try.** The first mend took "sticks out" for the picture and pressed the cage to the wall, 5.8 out, for its foot and shade to stay small; the machine then looked flat. The third stood out as far as now, with the level bars and the diamonds above. All are kept in the evidence folder (`before/`, `flat/`, `third/`), and the two cages that are gone in `docs/evidence/archive/rejected-graphics/cooling-machine-cages-2026-12-22/`.

**As it was:** the machine through the wall with its black grille, the bare windows of the upper floors. The black grille stands on the first floor over gray bars; nobody asked for it to change, and the review item names it.

**The fire** (sunny-beaver): a caged window stays an exception, for another reason than before. No cage is wider than the burnt frame, but its foot hangs lower: counted as `measure.py` of the fire's record counts, a barred window's loops leave 59 px of the box in sight, 46 of the mesh and 29 of the bellied bars, where it is 16 at most of the other barred windows. So a house that burns lays its burnt window under the fire there, as the plan said.

**Verified.** `cages.py` rendered the family's twelve pictures; `places.py` made the installed `places.json`, byte for byte. No capture of the game: no house draws these pictures until step N of sandy-penguin's plan.
