# brisk-toad — The truck that backs into a yard at the mail truck's scale · 2026-12-21

The heavy truck that stands across a sidewalk with its tail in a building and beeps, from day 3 (`reversing_lorry`), made again at the scale of the people, pull request #2546. Nothing is in the game. It takes the place of the smaller model of pull request #2328, which is closed unmerged.

**The player's words**, direct quotes: "I'm okay with sizes like the mail truck", "a lot of the other ones look too small" and "I can review all new vehicles -- we don't have to match real world size exactly every time" (inbox #2512 in olive-hawk). Of how it stands: "the backing out lorry does not connect to the building making it hard to visually read" (PLAYTEST-07, row 15).

**Built.** A box truck with three axles, 176 by 56 px on the ground (7.04 by 2.24 m), 61.6 px over its mirrors and 82.2 px high (3.29 m), higher and longer than the mail truck and shorter than the fire truck. The smaller model's look is kept: the red cab over its engine, the ribbed gray-blue box, rear doors with lock bars, no writing, its reversing lights lit. Eight headings; the game shows two, east and west. Evidence: `docs/evidence/brisk-toad-backing-truck-real-size-2026-12-21/`.

**How it stands**, on a street running up the screen: its nose at the curb, across the whole sidewalk of 80 px, with 96 px behind the wall's line. It shuts the sidewalk and leaves the road free. That is what the signed plans of golden-pelican (section 11) and curly-marmot have, the pick on the question the player answered in inbox #2395 in jolly-otter, and it keeps their word that "blocked paths will still be blocked the same way" (inbox #2336 in amber-lemur). Those plans had it 110 px long.

**What it showed.** In a plain wall, standing so deep, it does not read: a red cab with a stub of box and one wheel, cut off at the roof's edge, its rear axles and all its reversing lights but a sliver of the low one hidden. **In an open yard gate it reads at once**, tail, rear axles and two lit lights inside the yard. So the gate is the way proposed. It stands in no city.

**For the install.** Its nose stopped at the curb: on a sidewalk of 80 px the code's own rule for it (`AGAINST_THE_BUILDING` in `SidewalkStance`) puts its middle 20 px from the wall, which is 68 px in the wall, 80 on the sidewalk and 28 on the road. What kills has to reach round all of it that is on the sidewalk, since the plans' circle of 46 px counted from a point 48 from the curb leaves its bumper harmless. The building drawn over its tail and the tail's shadow, or the gate with its yard.

**Tried and set aside:** the truck standing 64 px into the road with 32 in the wall. All three axles showed, but it shuts a lane, which no plan has it do.

**Corrected with it:** three sentences of `docs/EVENTS.md` said that the danger is behind the truck, in a gap to the wall, and two of `docs/GRAPHICS.md` had it drive, at 26 px a second and among the vehicles that move, with the riot van. It stands, with its tail in the wall and no gap. The comment on `_reversing_lorry()` in `src/events/data/event_catalogue.gd` still tells of the gap and changes with the install.

**Picks, open to the player's overturn.** Its length and height; 160 px is the least that still reads as heavy, worked out and not rendered. The kind of truck. The lit white lamp low on each side, which today's drawing does not have. Rear doors with lock bars and not a tail lift. No red and white bars on its rear. No turning lamp on its roof. A truck's steel wheels with five round holes in place of the five muted spokes the player approved for the cars, one axle in front and two at the rear where today's three are spread evenly. And the marks today's drawing does not have: the visor, the hatch and the amber lamps on the cab, the mirrors, the grab rails, the grille, the steps, the air intake, the exhaust stack, the tanks and the batteries, the mudguards, the red reflectors and the blank plates.

**Rejected on the smaller model, and still.** Red and white bars on the rear: they read well, but today's drawing has none and they are the mark of the game's barriers. Three thick bars in the grille, which ran together into a plate. A paler disc in the wheels, which stood out more than the cars' spokes.

**Not tried.** A light that blinks with the beeper; how fast it is told apart while walking.
