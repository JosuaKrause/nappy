# brisk-toad — The truck that backs into a yard at the mail truck's scale · 2026-12-21

The heavy truck that stands across a sidewalk with its tail in a building and beeps, from day 3 (`reversing_lorry`), made again at the scale of the people, pull request #2546. Nothing is in the game. It takes the place of the smaller model of pull request #2328, which is closed unmerged.

**The player's words**, direct quotes: "I'm okay with sizes like the mail truck", "a lot of the other ones look too small" and "I can review all new vehicles -- we don't have to match real world size exactly every time" (inbox #2512 in olive-hawk). Of how it stands: "the backing out lorry does not connect to the building making it hard to visually read" (PLAYTEST-07, row 15).

**Built.** A box truck with three axles, 176 by 56 px on the ground (7.04 by 2.24 m), 61.6 px over its mirrors and 82.2 px high (3.29 m), higher and longer than the mail truck and shorter than the fire truck. The smaller model's look is kept: the red cab over its engine, the ribbed gray-blue box, rear doors with lock bars, no writing, its reversing lights lit. Eight headings; the game shows two, east and west. Evidence: `docs/evidence/brisk-toad-backing-truck-real-size-2026-12-21/`.

**How it stands**, on a street running up the screen: 32 px in the wall, across the whole sidewalk of 80, and 64 on the road, which shuts its half of it. All three axles show.

**What it showed.** In a wall with no gate, as the game has it, it looks cut off at the roof's edge and reads as backing in only by that; of its reversing lights the low one on its side shows. **With an open yard gate in the wall it reads at once**, tail and lights inside the yard. The gate is a proposal and stands in no city.

**For the install.** Its own rule for where it stands, since the parked vehicles' rule puts 72 px of it in the wall; the rectangle in place of the circles of 28 and 46 px, or its bumper is harmless; what the traffic does at the half of the road it shuts; the sidewalk across the street free where it stands; the building drawn over its tail and the tail's shadow.

**Corrected with it:** four sentences of `docs/EVENTS.md` and `docs/GRAPHICS.md` said that the danger is behind the truck, in a gap to the wall, and that it backs along at 26 px a second. It stands, with its tail in the wall and no gap. The comment on `_reversing_lorry()` in `src/events/data/event_catalogue.gd` still says so and changes with the install.

**Picks, open to the player's overturn.** Its length and height. 160 px is the least that still reads as heavy, worked out and not rendered.
