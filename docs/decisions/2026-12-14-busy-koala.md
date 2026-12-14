# busy-koala — The modelled cars' wheels: muted spokes that turn, and no gap over them · 2026-12-14

The item "The modelled cars' wheels get real spokes" of the entry busy-koala. Nothing is in the game.

**The player's words**, direct quote: "Proper spokes would be worth it. Let me take some pictures", after "The white line in the wheel is only to show the turning? If that's the only reason then no need to do it."; and of the photos of toys, "use those as guidance not as blueprint." (inbox #2242 in dappled-kestrel). Of the bright spokes shown to them, still and turning, direct quote: "if you draw the spokes they need to be turning. also make them a bit muted so they don't pop out as much"; and of the same pictures: "what is that extra gap above the wheels?" (the inbox note #2264). Shown the turning wheels, they ticked "Yes" to "Do they roll forward to your eye?" on the page of the new models (pull request #2231, 2026-12-14). Read as: spokes that stand still on a driving car are out, the turning has to look like rolling forward, and the gap is to go.

**Built.** One wheel for both cars: five muted spokes over dark gaps and a dim rim, in a tire of today's size. It has three pictures, each rolled on by a third of the way from spoke to spoke, and takes a step once in 8 pixels of road, which is when the car is drawn again. The wheel arch comes down to the tire. Evidence: `docs/evidence/busy-koala-wheels-with-spokes-2026-12-14/`.

**What it showed.**
- **Wheels turned by the true road cannot work in this game.** Five spokes look the same every 6 pixels of road, and a car's picture is drawn again at most 30 times a second on every screen. So the police car's flickered, and the crowd's, at 130 to 185 pixels a second, ran backward or stood still.
- **A step of a third always reads as forward**, whatever the speed, since the next spoke is nearer ahead than behind. The steps a second are 7.5 at 60 pixels a second (a car in a turn), 9.2 at 74 (the police car), 16.2 at 130 and 23.1 at 185; the wheel turns at a quarter of a real one's speed.
- **It costs next to no more drawing, and half of it on the police car.** The game already draws a car of the crowd again 8 times in the 64 pixels of one bob: 7.5 times a second at 60, 16.2 at 130 and 21.9 at 185. The police car, an event, is drawn again 18.5 times a second at its 74, since events read their bob to an eighth of a pixel and the crowd to a quarter. The crowd's drawings come three close together and then a wait, on which the wheels would limp, so they are spread evenly and the bob is drawn on them as well. The bob gets coarser by it: up to 0.35 of a pixel from one drawing to the next. In a turn a car is drawn again on every tick already, for its heading, and the wheels step by the road there too.
- **The gap was the tire's own top**, 1.2 pixels out of the body's side and seen from above, and the arch's clearance over it. The tire goes in to the side of the body, the arch comes down, and the body stands 0.88 of a pixel higher. A small dark bump on the far edge of the hood and the trunk goes too, which was the far side's arch. The lifted body still uncovers black and not the road.
- The delivery van and the fire truck have the same gap and take the same step and the same wheels.
- The crowd's cars' wheels are 11 pictures for 5 and 22 KiB for 12, the police car's 20 for 8 and 35 KiB for 16, or 11 and 20 KiB with the western ones mirrored, before the atlas packs them.

**What has to be rendered again when it goes into the game.** The crowd car's five bodies and five trims, since the arch is cut out of them, its wheels, and its long shadows; the police car's bodies, wheels and shadows from the closed model. In the code, the wheels' picture by the step, and a car drawn again once in 8 pixels of road in place of every quarter pixel of its bob (`CarLook.BOB_STEPS_PER_PX`). For the police car the rule in `EventLook` has to change for the car alone: its `BOB_STEPS_PER_PX`, an eighth of a pixel, serves every event that bobs, the people on foot among them, and left as it is the wheels' steps would come on top of 18.5 drawings a second. Below 60 pixels a second, where a braking car settles its bob, today's key has to stay beside it.

**Rejected.**
- Spokes that stand still, by the player.
- The light gray the spokes had, which they found to pop out.
- A spoke gray near the tire's own: it hardly shows at the size on screen, and with it the turning.
- A blur for the fast cars: a speckled disc that looks no more like rolling, for three more pictures a view.
- Steps on today's uneven drawings: free, but at 60 pixels a second a wait of 233 ms after every fourth step.
- A lip of paint over the tire to hide the gap: it lit up as a bump on the hood in the diagonals.
- Ten spokes, the toy taxi's: a gray disc with a cross in it. Five double spokes, the toy police car's: a smudge in the diagonals. A steel wheel with a hubcap, as on the real police car in `docs/reference/street-corner-crosswalk-01.jpg`: specks in the diagonals, and no spokes.

**Open to the player:** the strength of the gray, muted (the pick) or more muted.

**Picks, open to the player's overturn.** The same wheel on both cars; three pictures, and a step in 8 pixels of road; the arch closed by moving the tire in and not by a thicker tire.

**What would still have plain wheels** until each gets its own: every vehicle that is drawn, the crashed and burnt-out cars among them, and the modelled delivery van and fire truck until they are rendered with these.

**Not tried.** A run of the game, dusk and the blackout, four pictures of a finer step, a larger wheel.
