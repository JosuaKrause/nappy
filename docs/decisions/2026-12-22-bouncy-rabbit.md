# bouncy-rabbit — The AC cages match the house's other bars and stay within their window · 2026-12-22

**What the player asked** (inbox #2658 in silky-bison), direct quote: "the ac cages I'm not a super fan of. the one where the ac is at the top let's skip that (and the white one; it's suddenly a completely new color). the bellied one looks okay but the bars should match other bars style (or other windows should have the same style of bars). the diamond cage one works but the cage sticks out to the side the same problem the original cage had". It is about the five cages of plaid-lynx.

**And of the first mend** (inbox #2676), direct quote: "now the ACs just look flat. my only ask is to make the cage closer to the AC so that it doesn't stick out. maybe make the AC smaller if it doesn't fit but the cage doesn't go outside the boundary of the window in 3d. how it looks like projected is independent of that". Read as: seen from straight in front, machine and cage lie within the window; how far they stand out toward the street, and where that lands on the slanted picture, is free.

**What was built.**

- **Two cages are gone**, the machine at the window's head (`_top`) and the white one (`_white`): four pictures, their rows and their shares.
- **The three left are in the bars of the house's other ground floor windows**: gray, two pixels wide, six apart. The box at the foot and the bellied bars are the model's own `grille()` for those windows with another profile, so they cannot come apart. The mesh has a frame of the same bars, where they stand.
- **No cage shows beside its window's opening**, columns 19 to 44 of the 64 px bay; before, the box reached 17 to 46, the mesh from 17, the bellied bars 17 to 46. `tests/test_city_kit.gd` holds it, and fails on the pictures there were.
- **Machine and cage stand out toward the street**, the machine 9.5 and the cage 11.5, where the opening is 26 wide; the first ones stood out 4.4 and 9.6. One sees the machine's top, lit, and the cage's, and their shade falls on the wall and the sill from column 4, as the first ones' did from 5.
- **The machine is a little smaller and the cage close round it**: 19.6 wide for 20 (15.6 for 18 behind the mesh) and 13.2 high for 17, a few centimeters off the bars.

**Which side changes to match** was open in the player's words ("or other windows should have the same style of bars"). The cages change, since every barred room would need a second picture otherwise (the entry's proposal).

**Picks open to the player's overturn.**

- **The wire of the mesh is black in the gray frame.** The entry proposed gray for both. In gray the diamonds are lost before the glass by day, which is as bright, and are weak before a lit room; the player said that the diamonds work. Rendered both ways (`mesh-wire.png`), the gray wire a little thicker and with a darker machine behind it, to give it its best chance. Tried and not taken: a lighter gray, a darker gray, diamonds of eight pixels.
- **The box at the foot is mended too**, which the player did not name: it had both faults.
- **The bellied bars belly out toward the street alone** and do not swing out to the sides at the foot: the cage may not go past the window's sides.
- **The machines of the upper floors are as they were**, 4.4 out and with no cage; the player's words are about the caged ones, and the review item asks.
- **The bellied cage has lost its two iron hearts.** Whether they should go was an open question to the player, and the entry proposed it: they were faint on dark glass and belonged to the thin black bars.
- **The shares** of the two that went fall to the three by their weights (`CoolingMachines`): 0.43, 0.43 and 0.14, for 0.35, 0.35 and 0.12.

**Turned down by the player: the flat ones.** The first mend took "sticks out" for the picture and pressed the cage to the wall, 5.8 out, for its foot and shade to stay small; the machine then looked flat. The sheet has them beside the others.

**As it was:** the machine through the wall with its black grille, the bare windows of the upper floors. The black grille stands on the first floor over gray bars; nobody asked for it to change, and the review item names it.

**The fire** (sunny-beaver): a caged window stays an exception, for another reason than before. No cage is wider than the burnt frame, but its foot hangs lower: counted as `measure.py` of the fire's record counts, a barred window's loops leave 35 px of the box in sight and 28 of the mesh and of the bellied bars, where it is 16 at most of the other barred windows. So a house that burns lays its burnt window under the fire there, as the plan said.

**Verified.** `cages.py` rendered the family's twelve pictures; `places.py` made the installed `places.json`, byte for byte. No capture of the game: no house draws these pictures until step N of sandy-penguin's plan.
