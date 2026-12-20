# spotted-moose — The main road's traffic lights are the modelled ones, 72 px high · 2026-12-20

Step 3 of the plan (`docs/todo/2026-12-19-spotted-moose/plan.md`, section 1.2), from "I want to see everything we planned in game" (inbox #2451 in bouncy-finch). A picture and its shadow; no rule, no ground and no body changes.

## What was built

- **`TrafficLight` draws `signal_<way>_<state>`** of `art/illustrated/street-fixtures/`, 72 px high where the old head was 42, laid by the picture's foot (`TrafficLight.FEET`) on the place the head always had. The lamp is in the picture, so nothing paints one over it; the lights for people on foot (step 6) are built the same way.
- **The long shadow of its own shape** (`signal_<way>`, its ground point 56, 4) in place of the oval. With `--polygon-shadows` it is an oval, as every shadow is there.
- **Who sees the color:** traffic going up the screen, and the player, see the head of the near corner face on; the two for the street across are edge on, their lamp a spot at the visor; the one for traffic coming down shows its back and no lamp. As before.
- **The old art is out of the game**, with nothing left to draw it.

## What it hides

The box is 16 by 27 px, 45 to 72 px above the foot (10 by 20, 22 to 42 before). It is in front of her upper body while her feet are up to about 47 px up the screen of the post and within about 16 px to either side.

**It stands in front of cars too.** The light that stops eastbound traffic on the side street stands 16 px down the screen from that road, so its box lies over the road's middle: over the middle of a car in the far lane, and for a moment over the amber caret of a car in the near lane and the lower tip of the doubled red one. Before, the box covered that car's hood and left the caret clear. It is kept because the car passes it in a moment and her own exclamation mark is drawn on top; the review item asks the player to look at it.

## Evidence

`docs/evidence/spotted-moose-traffic-lights-at-real-size-2026-12-20/`: one junction in its four phases, by day, at dusk and in the blackout, before and after.
