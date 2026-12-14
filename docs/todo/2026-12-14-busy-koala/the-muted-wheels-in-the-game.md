# The muted wheels with spokes are in the game on the police car

**What the player gets:** the wheels with five muted spokes that turn, and no gap over them, on the police car, in place of its plain dark wheels, as the crowd's cars have them. Read as: the player's "the new wheels look good" (inbox #2264 in sandy-heron) is a yes to the wheels as shown, with the spokes muted as shown (`73767e`) and not the more muted gray, which was the other choice; the two boxes for them were not ticked, so this is the filer's reading, open to the player's overturn.

**What has to be rendered again:** the police car's bodies, its wheels in their three steps and its shadows, from the closed model. The record busy-koala lists them and the sizes; the wheels' script renders the bodies and the wheels (`docs/evidence/busy-koala-wheels-with-spokes-2026-12-14/wheels.py`), and `car_shadows.py` in `docs/evidence/busy-koala-wheels-in-the-game-2026-12-14/` shows how a closed car's shadow is stood on the ground.

**What changes in the code:** the police car takes the step from `RollingWheels` (`src/visuals/rolling_wheels.gd`), as the crowd's cars do, with nothing copied: `picture()` names the wheels by the ground `EventLook` already counts (the second and third pictures are the first's name with `_1` and `_2`), `lift()` is its bob, and `drawing()` is its term of the redraw key. The rule in `EventLook` changes for the car alone: its `BOB_STEPS_PER_PX`, an eighth of a pixel, serves every event that bobs, the people on foot among them, and left as it is the wheels' steps would come on top of 18.5 drawings a second.

**What stays plain** until each gets its own: every vehicle that is drawn, the crashed and burnt-out cars among them, and the modelled delivery van and fire truck until they are rendered with the same wheel.

**What is judged:** the police car driving on a street at the size on screen among the crowd's cars, before and after, and how often it is drawn again.
