# The muted wheels with spokes are in the game on the crowd's cars and the police car

**What the player gets:** the wheels with five muted spokes that turn, and no gap over them, on the crowd's cars and then on the police car, in place of their plain dark wheels. Read as: the player's "the new wheels look good" (inbox #2264 in sandy-heron) is a yes to the wheels as shown, with the spokes muted as shown (`73767e`) and not the more muted gray, which was the other choice; the two boxes for them were not ticked, so this is the filer's reading, open to the player's overturn.

**What has to be rendered again:** the crowd car's five bodies and five trims, since the arch is cut out of them, its wheels and its long shadows; then the police car's bodies, wheels and shadows from the closed model. The record busy-koala lists them and the sizes.

**What changes in the code:** the wheels' picture follows the step, and a car of the crowd is drawn again once in 8 pixels of road in place of every quarter pixel of its bob (`CarLook.BOB_STEPS_PER_PX`). For the police car the rule in `EventLook` changes for the car alone: its `BOB_STEPS_PER_PX`, an eighth of a pixel, serves every event that bobs, the people on foot among them, and left as it is the wheels' steps would come on top of 18.5 drawings a second. Below 60 pixels a second, where a braking car settles its bob, today's key stays beside it. The crowd's cars first, the police car after.

**What stays plain** until each gets its own: every vehicle drawn apart from these, the crashed and burnt-out cars among them, and the modelled delivery van and fire truck until they are rendered with the same wheel.

**What is judged:** a street at the size on screen with fast cars, the police car and slow ones, before and after, and the frame cost of the cars' drawing (**crowd-traffic**, **cues** and **verify** are read first).
