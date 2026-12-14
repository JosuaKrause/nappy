# busy-koala — The modelled cars' wheels with five spokes, shown still and turning · 2026-12-14

The item "The modelled cars' wheels get real spokes" of the entry busy-koala. Nothing is in the game.

**The player's words**, direct quote: "Proper spokes would be worth it. Let me take some pictures", after "The white line in the wheel is only to show the turning? If that's the only reason then no need to do it."; and of the photos of toys, "use those as guidance not as blueprint." (inbox #2242 in dappled-kestrel). Read as: the wheel that the crowd's cars and the police car share gets real spokes, and whether it then turns is open.

**Built.** One wheel for both cars: five thick light spokes over dark gaps and a dim rim, in a tire of today's size whose inside is three quarters of it where today's hub is half. Shown beside today's hub in eight directions, on a street, and in clips with the spokes still (A) and with the wheels turning by the ground covered (B). Evidence: `docs/evidence/busy-koala-wheels-with-spokes-2026-12-14/`.

**What it showed.**
- Five spokes are what the size carries. The inside of the tire is 7 pixels across, so a spoke has to be a pixel wide.
- Whole pixels decide it. From the side the upright spoke is moved onto one column of pixels, by a tenth of a pixel on the crowd's cars and by half of one on the police car; in the diagonals each wheel is held at the angle, of twelve tried on the crowd's car, where its spokes stand out most.
- Turning, the wheel looks the same again every 6 pixels of road, and the game draws a car's picture again on its tick, 30 times a second on every screen, with only the car's place moved in between. So at the police car's 74 pixels a second the spokes jump four tenths of that way each time and flicker; on every crowd car on a straight street (130 to 185) they run backward or all but stand still, since they seem to go backward from 90 and to stand at 181; at the 60 of a car in a turn every second picture is skipped. The clips of B show this: the cars move 60 times a second and the wheels step 30 times.
- For wheels that read as turning on the police car and in a turn, every moving car would have to be drawn again at every picture on the screen, which the crowd gave up for its cost (`src/crowd/crowd_agent.gd`, the comment above `_ready()`). At 60 pictures a second the crowd's cars on a straight street would flicker even then.
- Still, it costs what today's wheels do. Turning, the crowd's cars' wheels are 20 pictures for 5 and 43 KiB for 12, the police car's 38 for 8 and 70 KiB for 16, or 20 and 38 KiB with the western ones mirrored, before the atlas packs them; and a crowd car on a straight street would be drawn again up to 30 times a second, where its bob asks for 16 to 23.

**Rejected.**
- Ten spokes, the toy taxi's: a gray disc with a cross in it, and turning it would seem to run backward from 45 pixels a second, so on the police car too.
- Five double spokes, the toy police car's: a paler five from the side and a smudge in the diagonals.
- A steel wheel with a hubcap, which the real police car in `docs/reference/street-corner-crosswalk-01.jpg` has: crisp from the side, specks in the diagonals, and no spokes.
- A rim as light as the spokes, which closes up with them in the diagonals, and no rim, which leaves a white star on the tire.

**Picks, open to the player's overturn.** Five spokes; the same wheel on both cars; a light gray that is dimmer than the brightest tried, which looked like snowflakes on the street; the wheels still, since turning ones would flicker on the police car and run backward or stand on the crowd's.

**What would still have plain wheels** until each gets its own: the modelled delivery van and every vehicle that is drawn, the crashed and burnt-out cars among them.

**Not tried.** A run of the game, dusk and the blackout, a blurred wheel for a car at speed, a larger wheel.
