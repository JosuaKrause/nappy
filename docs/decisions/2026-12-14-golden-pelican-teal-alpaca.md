# golden-pelican — The police car at its real size · 2026-12-24

Step J of golden-pelican's plan, its first part, pull request #2757: the patrol car and the raid's car, which is the same car. The fire engine, the unmarked van and the army truck are the next part. The player, of pictures that still had the old sizes in them: "why is it the small cars?" (inbox #2752 in calm-gecko) and "why do you keep adding small things?" (the same note). Of the clips of the car as it stops for her: "good" (inbox #2752 in calm-gecko).

**Built.**
- **The car is 85.5 by 41.8 px on the ground** (`VehicleFootprint`), 42 by 24 before, and everything asks that by the way it heads: touch, strike, collision, what the crowd goes round, the junction it does not stop in, its corners, the ground line, where its man gets out.
- **Its nose stands 8 px before a junction's line**, as the crowd's cars do; the small one stood 34 short.
- **Its lamps go in one run**, the player's choice A (inbox #2698).
- **Its noise is priced from its middle**, as every vehicle's at real size is, so `docs/COSTS.md` does not move.
- **It goes past her at the curb** (`EventCarBerth`). A car this wide touches her at the very edge on its lane's line, and stood there for as long as she did. It keeps over toward the middle inside its lane, as the crowd's cars do and by the same rule (`LaneBerth`), and goes by at 30 px/s where she could step into its side. With her stroller out over the road in its way it waits.
- **The raid's car paces on its lane's line**. It ran down the middle of the tile beside the curb. It drives back in the same lane, so it keeps over on the same side both ways.
- **A car a staged scene places drives in the right-hand lane.** It took its way by a coin flip; the director always gave an ordinary day's the right lane. The fire engine and the unmarked van keep the draw until their own size is installed: asked of every car, the rule refused other ways to the escape's vans, and the escape's plan, its roadblocks and explosions, came out different for the same seed.

**Beside main** (`tests/probes/gentle_otter_whole_encounter.gd`, 144 encounters over eight cities, her standing still): all 144 play out on both. One costs her 59.7 to 69.2 points of the meter where it cost 58.5 to 67.1. How often it comes was not measured: no number of its row that decides it moved. The first review measured it: nine patrols on both over ten cities and days 4 to 13, in view 1.50 s on average before one is level with her, 1.61 s on main.

**An old save** holds nothing of a car's size: a day is planned again from its seed when it is loaded. Read in the code, not played. **The barrier of day 12** (silver-elk) is put up by policemen who come on foot, so the car's size changes nothing there.

**Picks, open to the player's overturn.** That the car passes her at the edge at all is the same pick as for the crowd's cars (golden-pelican-tiny-llama). That the width is 41.8: the drawn body with its mirrors is 44.

**Rejected.** Turning the raid's car round by way of its nose: its beat is one line driven back and forth, and it turns on the spot, 85 px long, as it did when it was small. A half turn in the street like the crowd's cars' would need a beat that is a loop. A step of an event's car that brings it onto her heading in a corner is still refused while her middle is on the road, though its way would miss her.
