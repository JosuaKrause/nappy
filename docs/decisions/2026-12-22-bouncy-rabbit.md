# bouncy-rabbit — The AC cages match the house's other bars and stay within their window · 2026-12-22

**What the player asked** (inbox #2658 in silky-bison), direct quote: "the ac cages I'm not a super fan of. the one where the ac is at the top let's skip that (and the white one; it's suddenly a completely new color). the bellied one looks okay but the bars should match other bars style (or other windows should have the same style of bars). the diamond cage one works but the cage sticks out to the side the same problem the original cage had". It is about the five cages of plaid-lynx.

**What was built.**

- **Two cages are gone**, the machine at the window's head (`_top`) and the white one (`_white`): four pictures, their rows and their shares.
- **The three left are in the bars of the house's other ground floor windows**: gray, two pixels wide, six apart. The box at the foot and the bellied bars are the model's own `grille()` for those windows with another profile, so they cannot come apart. The mesh has a frame of the same bars, where they stand.
- **No cage shows beside its window's opening**, columns 19 to 44 of the 64 px bay; before, the box reached 17 to 46, the mesh from 17, the bellied bars 17 to 46. `tests/test_city_kit.gd` holds it, and fails on the pictures there were.
- **The box is nearer the wall**, 5.8 for 9.6, so its shade begins in column 11 (before 5), beside column 12 at a barred window, and is a soft edge and no second box.

**Which side changes to match** was open in the player's words ("or other windows should have the same style of bars"). The cages change, since every barred room would need a second picture otherwise (the entry's proposal).

**Picks open to the player's overturn.**

- **The wire of the mesh is black in the gray frame.** The entry proposed gray for both. In gray the diamonds are lost before the glass by day, which is as bright, and are weak before a lit room; the player said that the diamonds work. Rendered both ways (`mesh-wire.png`), the gray wire a little thicker and with a darker machine behind it, to give it its best chance. Tried and not taken: a lighter gray, a darker gray, diamonds of eight pixels.
- **The box at the foot is mended too**, which the player did not name: it had both faults.
- **The bellied bars go straight down** and do not swing out to the sides at the foot, which the entry would have allowed: slanted, two-pixel bars would not stand where the other windows' stand.
- **The bellied cage has lost its two iron hearts.** Whether they should go was an open question to the player, and the entry proposed it: they were faint on dark glass and belonged to the thin black bars.
- **The shares** of the two that went fall to the three by their weights (`CoolingMachines`): 0.43, 0.43 and 0.14, for 0.35, 0.35 and 0.12.

**Rejected on the way:** a box 6.6 out of the wall, whose bars shaded the machine to the gray of the bars.

**As it was:** the machine through the wall with its black grille, the bare windows of the upper floors. The black grille stands on the first floor over gray bars; nobody asked for it to change, and the review item names it.

**The fire** (sunny-beaver): a caged window needs no burnt window laid under the fire any more, and sandy-penguin's plan no longer lists it among the exceptions. Counted as `measure.py` of the fire's record counts, a barred window's loops leave at most 7 px of each cage in sight, as of nearly every other barred window; before it was 72 of the box, 49 of the mesh and 30 of the bellied bars. A house that has burnt lays its burnt window, as before.

**Verified.** `cages.py` rendered the family's twelve pictures; `places.py` made the installed `places.json`, byte for byte. No capture of the game: no house draws these pictures until step N of sandy-penguin's plan.
