# The crowd's car is rendered in its three parts and drawn in the game

**What the player gets:** every car of the crowd, driving and parked, is the one from Blender, in the six paints and all eight directions, and it moves as today's does.

**The pictures.** The model of the trial (`docs/evidence/rosy-dolphin-blender-car-2026-12-13/`) is rendered for each of the five views in three parts on today's canvases and ground rows: the body in white with its darker steps, so that the game's paint multiplies onto it as onto today's; the trim (glass, lamps, bumpers, the light strip) as it is; and the wheels, which stay on the road while the other two ride the bob. Put together at rest in one paint, the three give the picture the player saw. Where the body lifts a pixel off the wheels, no hole shows.

**Where they go.** Each part is the registered PNG of the SVG it takes the place of (a new folder, `art/illustrated/svg-transfer/crowd/`, beside the other families'; **illustrated-png**), so the drawing code and the SVGs stay, and a bake with `--svg` still draws today's car.

**What is checked in the game:** cars in all directions and through a turn, in every paint, at a light, beside the crowd, the marks and the halo that trace a car's outline, at night and in the blackout; before and after from the same scene. The event vehicles (the police car, the delivery van, the others) keep their drawings, so a street where both stand is shown, for the player to judge whether they belong together.

**What the rules say afterwards.** **illustrated-png** and `docs/GRAPHICS.md` say that nothing is converted for now and that Claude Code cannot make a PNG; both name the rendered car as it then is, and how a picture rendered from a model is made and kept.
