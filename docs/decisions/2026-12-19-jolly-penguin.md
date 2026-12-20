# jolly-penguin — The people of the parks each have a small motion of their own · 2026-12-19

Step 1 of the entry (the park's people) is built. The entry stays open: the other kinds who stand in one place are its item.

## What the player asked

"a note on prop NPCs (eg kids in the park, guy sitting on a bench, etc.) all of them should have some motion or animation. even if it's just a blink or something. it looks weird if there is no motion at all" (inbox #2418 in speckled-marmot). Of the people modelled for it, shown as clips: "love the new person concepts" (inbox #2435 in bouncy-llama), read as the yes that lets them into the game.

## What was built

Who sits, stands and plays in a park is drawn from the parts modelled in `docs/evidence/jolly-penguin-the-parks-people-move-2026-12-19/`: a coat the game tints, the hands and legs, and a head placed on them. `ParkPersonClock` says which picture each shows: a blink, a breath, a turn of the head, the weight on another leg or another way of sitting, and a child digs or smooths a heap of sand. Each wait is drawn between two ends from a seed of the city and the place, so no two of a kind move in step. The clock is told the time and never where she is; no hand goes over the elbow and nothing flashes, so no motion can be read as a warning.

A figure is drawn anew only when something of it changes and the drawn view shows it. Place, kind, number and coat are equal to main's in thirty cities. On day 12 a child walks out on its feet.

## Measured

A view with 18 people, the last 20 seconds of three runs each, one desktop computer: 40 redraws of scenery a second against 5; the process step 1.22 ms against 1.18, drawing 0.41 ms against 0.39, the renderer 6.12 ms against 6.13, the draw calls equal. The differences are no larger than between two runs of one side. The pictures sit on two pages read once at startup; all pages together go from 24.55 to 25.41 MB. No phone was measured: the review item jolly-penguin asks for two records on the page main publishes, one in the large park and one on a street with no park in view. Their difference, less what the street's own crowd costs, is a rough figure; the released page has no people in its parks, so it is nothing to compare with.

## Picked by the builder, open to overturn

- The bench is 30 px long like the one before it, not the 48 px of the modelled scene: people keep 32 px clear for it, and a longer one would have moved somebody.
- Who stands or plays faces south, east or west, never away; who sits faces south.
- Who somebody is is dealt in each park after the places are found: whoever is nearest somebody is dealt before them, and each takes the model whose nearest bearer is farthest away. So the person of their kind nearest to anybody is never their own double (none of 691 in thirty cities), and everybody is there once before anybody is there twice. A double further off stays possible: with two children modelled, a third looks like one of the others, which 42 of 100 playgrounds have, as near as 38 px; grown-ups who look alike are at least 118 px apart. Dealing them in the order they were placed was set aside, since places are random and two alike stood side by side in 11 of 29 parks.
- A grown-up who gets up on day 12 is the crowd's walker in their own coat, with the walker's dark hair whoever sat there. Walks of the four people would be new renders.

## Set aside

A second whole picture for every pose, as the crowd's walkers have: a blink would then need every pose again. The head is a picture of its own instead, so a blink, a turn of the head and a breath change one part.

The working is in `docs/evidence/jolly-penguin-park-people-in-the-game-2026-12-19/`.
