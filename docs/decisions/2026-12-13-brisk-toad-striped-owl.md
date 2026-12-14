# brisk-toad — The fire truck is improved after photos of real ones · 2026-12-14

The player, after handing over photos of fire trucks at work, seen from high above (`docs/reference/fire-trucks-from-above-01.jpg` and `-02.jpg`), direct quote from the inbox note #2266: "use the real firetrucks to improve the model if you find something that is missing or different than how you modeled it (in general it looked good already but there is always room to improve I guess)". Of the four tries of the ladder's railings (the record brisk-toad-bouncy-quail), direct quote: "I'm torn between the A and C ladder. D ladder looks bad". And direct quote: "those are nested ladders btw you can extend them multiple times. there are up to three ladders with railings that slide inside each other". Read as an improvement of the truck they said yes to, not another truck. This is pull request #PULL. Nothing is in the game.

**Built.** Nine things the real trucks have, each of which the script can leave out by itself: a basket over the tail, for which the ladder lies the other way round, its turntable behind the cab; the ladder as three sections that lie in one another; its rails white; two axles at the rear; amber, white and amber stripes; the gray mats and a white box on the cab's roof; two floodlights and a yellow roll of hose on the box; bright hubs; an amber band across the silver end. The white cab, the red bar of lights, the silver panel, the railings and the wooden ladder stay. Evidence: `docs/evidence/brisk-toad-fire-truck-real-2026-12-14/`, whose README has the table of what the real trucks have, what went in and why not; it also holds the one `fire_truck.py`, moved there from the folder of the railings.

**What it showed.**
- Heading east and west the picture is as large as it was, 60 by 39 pixels, and it stands where it stood in all eight directions.
- The ladder between the cab and the basket is 28 pixels long where it was 45. So six bars a side stand nearly as close as ten did on the longer one, and ten leave gaps of one pixel.
- Three ladders in one another are noise when all their bars are drawn. The rails of the inner two alone read, as two more lines beside the near rail, if each rises 0.6 pixels for 0.8 inward: then the far rails fall on one line of the picture, and the lattice there keeps its air.
- Rungs as light as the old ones put gray specks in the gaps of the near railing. Darker, they leave it alone.
- Less of the truck is red: 14 of 100 pixels for 19 heading east, 19 for 24 heading west. The second axle takes most of it.
- The lowest stripe covers the dark top of the wheels' arches, which the cut into body and wheels counts as wheels. So a check of the wheels' picture compares with a truck that has the same stripes.

**Rejected.** Silver shutters on the left side: they take the red of the one side that has it. Red lamps on the corners of the cab's roof: specks beside the red bar. Silver edges round the arches: less than a pixel. The first basket, a floor plate, a tub and a rail on posts: too fine, and a blur. The three stay in the script (`--also`), the basket's first shape does not.

**Picks, open to the player's overturn.** Each of the nine, the floodlights and the roll the least sure; the ladder turned round and shorter for the basket's sake; A, six bars, over C, ten, and over eight; the inner sections shown by their rails alone; the darker rungs; the wooden ladder kept where the real trucks have metal ones; the truck's length and its red kept.

**Not tried.** The ladder raised, dusk, a run of the game.
