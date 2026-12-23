# The patrol car's scene checks that the car stops

**Seen:** on `main` the police car in `scene-recipes/patrol-car-stops.json` never stops for her on the scripted walk, so no guardsman gets out. The scene's `observations` list is empty, so it passes and nobody is told. The review item gentle-tapir asks the player to run this scene.

**Pull request #2615** (her pace of 1.35 times, the entry coral-rabbit) changes the scene's walk, and with it the car stops and the guardsman chases her. It adds no check.

**What it takes:** observations in the scene that fail when the car does not stop or nobody is let out, written on the walk the scene has once #2615 is in.

**What is judged:** the scene passes as it plays, and fails with the walk or the car's stop changed so that no guardsman gets out.
