# busy-koala — The crowd's cars have wheels with five muted spokes that roll · 2026-12-14

The crowd's half of the item "The muted wheels with spokes are in the game" of the entry busy-koala; the police car's half stays open in that item, since its pictures were in an open pull request (#2267) while this was built.

**The player's words**, direct quote: "Proper spokes would be worth it. Let me take some pictures" (inbox #2242 in dappled-kestrel); "if you draw the spokes they need to be turning. also make them a bit muted so they don't pop out as much", "what is that extra gap above the wheels?" and, of the new ones, "the new wheels look good" (inbox #2264 in sandy-heron). Read as a yes to the wheels as shown on the pull request of the trial (#2253), at the gray called muted (`73767e`).

**Built.**
- The crowd car's five bodies, five trims and eight long shadows rendered again with the arch closed over the tire, and its wheels in three pictures from the side and in the diagonals, one from the front and from behind. They are the trial's pictures: the same script run again gives every picture of the trial byte for byte, and these parts with them.
- `RollingWheels` (`src/visuals/rolling_wheels.gd`): the wheels' picture by the step of 8 pixels of road, the bob read where the last step began, and one number for a redraw key that holds both. It knows nothing of the crowd, so that the police car takes it with nothing copied. Evidence: `docs/evidence/busy-koala-wheels-in-the-game-2026-12-14/`.

**What it does where the brief asked.**
- *At a stop* no road is covered, so the wheels stand and the bob has settled.
- *Below 60 pixels a second* the wheels still step once in 8 pixels, and the body settles by quarter pixels between two steps.
- *In a turn* a car is drawn again on every tick for its heading, and its wheels step by the road it covers, 7.5 times a second.
- *Coming into view* a car is drawn on the first frame inside the box the screen shows, at the step it is on, since the road is counted off screen too.

**Which cars.** Only `CarLook` draws the crowd car's pictures, so every car of the crowd has the wheels: driving, waiting at a light, a gate or a crossing, and stopped in a junction after hitting another car. The crowd parks no car. Drawn on their own and unchanged, with plain wheels: the two crashed cars of a closed street, the burnt-out car that seals one, the car accident, the police car, the vans, the trucks and the lorry.

**The limit.** The wheels roll forward while the game draws at least 30 frames a second, one for each tick. Below that a car at more than about 120 pixels a second, or a slower one at fewer than 15 frames, can take two steps in one frame, which look like one step back: its wheels flicker or seem to roll backward for a moment. Nothing is done about it.

**Cost.** Nobody moves: position, speed, heading and coat of every agent, tick by tick over nine city days, are the same before and after. The numbers are in the evidence's README.

**Rejected.**
- The bob read at the car's live place beside the steps: the key then changes between two steps as well, and a car is drawn again 13 times a second at 60 pixels a second, 22 at 130 and 28 at 185 in place of 7.5, 16 and 23.
- Wheels with spokes only in the PNG bake, with a fall back to one picture in the SVG bake: a second path in the code for a build nobody plays. The SVG wheels have the spokes and the steps too.
- The step inside `CarLook`: the police car would have copied it.

**Picks, open to the player's overturn.** The gray as shown and not the more muted one; the bob on the wheels' steps, up to 0.35 of a pixel from one drawing to the next.
