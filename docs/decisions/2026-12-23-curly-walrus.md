# curly-walrus — Her building's lobby stands behind her street door · 2026-12-24

**What the player said** (inbox #2763 in spry-hedgehog, on the clips of her coming out of her door), direct quote: "so the entrance the player is walking out of doesn't make sense. what model is used for the lobby? (we could actually just use the real escape lobby)."

**What was wrong.** `HomeDoor` of `docs/evidence/azure-lynx-all-the-fronts-2026-12-19/houses.py` is a house's front door and took over that door's hall: coats, an umbrella stand, the post of a staircase in the middle of the way, checkered tiles. She lives in an apartment building, and the escape shows its lobby.

**What was built.** The lobby as one Blender model with the layout of the escape's plan (`_build_lobby()` in `src/interior/interior_map.gd`), `lobby.py` in `docs/evidence/her-lobby-behind-the-door-2026-12-23/`: 15 columns of 32 units, 100 units deep, which is the two tiles of floor the escape's screen shows; the brown double door, the elevator, the lamps and the windows on the street's wall, the three open passages across from it. The eight pictures of her door (`her_door_{shut,open,sealed,sealed_open}{,_dark}`) have it behind them, on the same canvas and ground point, so nothing under `src/` changed. The ordinary houses' doors keep their halls. The escape draws its lobby as before; its own step takes the model over.

**The room is seen by the game's own camera**, as the step before it is. The first try looked into it from the front, with an eye of its own like the rooms behind the windows, and showed the passage opposite, cream walls and two lamps. The player on it (inbox #2763 in spry-hedgehog), direct quote: "the perspective doesn't match at all. she is walking on the background wall". She comes into view at the top of the opening and walks down the screen, a pixel of ground for a pixel of screen, so all that shows there has to be floor. The lobby's floor runs on from the sill at the street's scale for 64 rows, the opening is 47 high, and so the far wall, the lamps and the passage lie over the lintel and are not seen. `clip.py` marks her feet and the stroller's wheels in the pictures of the walk on that floor, and `her_door.py` stops when anything but floor shows through the open door.

**Choices of the builder, open to overturn:**

- **What says lobby is on the floor**: square tiles of gray stone and a dark green runner in the light of the lamps, with quiet bands across it at even steps and a fringe that ends before the sill, tiles between. Rejected: bare stone in the escape's courses, which read as a stone wall in the door; a mat alone, which left most of it so; a red runner, which merged with her red shirt; and a runner striped along its length, which read as a curtain hanging in the door.
- **The escape takes this floor over when its lobby is modelled**, so that both are one room. Until then the two differ: the player asked for "the real escape lobby" (inbox #2763 in spry-hedgehog), and the escape draws its floor as bare gray stone in staggered courses with no runner (`art/interior/hallway_floor.svg`). The layout is the escape's, the tiles and the runner are not. The review item of this name asks the player.
- **The seal shows on the open door too**: the halves of the cut strips hang from the frame, and the notice has come off its leaf along one side. On the pictures before, the turned leaves showed the paper by its edge, a column of pixels.
- **No plant and nothing else at the sides**: between the open leaves there is room for the stroller and little more.
- **Two round lamps beside the basement's passage** in the model. The escape never shows that wall; they light the floor.
- **With the power out the stone, the plaster and the runner have colors of their own**, since the pipeline tints a room without a lamp blue and turned the gray floor blue.

**What is not done:** the escape's room itself, its night, its barricade and the notice on its dead elevator.
