# The pedestrian's and the car's shadows, rendered from their models

**What the player gets:** the walking pedestrian and the parked car, each with the oval shadows the game draws today and with one rendered from its model, on the same ground at the game's size and enlarged. They answer one question: do these read as shadows?

**What the game's shadows have to keep to**, so that what is shown could be used:
- **A shadow is a picture of its own**, apart from the figure's. The game draws every shadow on the ground under all figures (`GroundShadow`, `DrawLayer.Layer.SHADOWS`), and a car's body rises and falls over a shadow that stays.
- **One light for the whole street.** A building's own cast shadow (`docs/CITY.md`, `src/city/building.gd`) says where the light stands, and a thing's shadow falls the same way.
- **A shadow that falls to one side is not mirrored with its figure.** The west views of a figure are its east views mirrored; its shadow mirrored with it would fall toward the light, so all eight directions are rendered.
- The color and strength are today's shadow's (`Palette.SHADOW`), flat or soft at the edge, whichever reads better at the game's size.

**Shown as well, if it costs little:** a short shadow lying close under the figure beside a longer one that falls away from it, since on a street full of people the longer one may read as clutter.

**What the sheet says in words:** what it would cost to use. Today every standing thing's shadow is the one circle of the shadow page drawn into an oval, one under a person and one under each of a car's two wheel pairs; a rendered one is a picture for each thing in each direction and, for someone walking, in each frame.

*Proposed, not asked for:* that the two are shown on the trial's two things alone; that the shadow keeps today's color; and the short and long pair.
