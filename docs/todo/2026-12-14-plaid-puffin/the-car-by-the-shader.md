# The car is drawn by height, with a shader

**The player's words** (the playtest file is `docs/playtests/2026-12-14-fluffy-finch.md`), on cutting the pictures into slices, direct quote: "if we split every layer out as own graphic it will be even more expensive. browser should have shaders available, no? or we could render the 2d sprites in a 3d env and use positioning and depth values to do the draw order. if none of this works we could split into layers *only* if it causes visual problems otherwise and then group together height values that would behave mostly the same" (inbox #2257 in fluffy-finch).

**Read as:** a shader, or else a 3D scene; layers only if neither works. The trial has both working and the shader needing no larger download, less script time and fewer pixels filled than 3D, so it is the shader. (The assistant's reading, not the player's words.)

**What the player gets.** A person behind a car is hidden by it up to where the car really ends, where today they stand on its hood or roof; and a pigeon or an arrow that is higher than a low roof is drawn over it. Who stands inside the car's own ground has no right order and still looks wrong.

**What it needs:** a picture of heights for each picture that is deep on the ground (the crowd's car has a model to take it from; a van has one once its model is in), drawn on every frame into a picture of the screen's size; and a material for everybody else that leaves out the pixels where that picture is higher. The record plaid-puffin names the classes and has the trial's own shaders in its evidence folder.

**After the entry's other item, and measured on a phone against it**, on a crowded street with a flock in view. If the phone cannot pay for the shader, the 3D scene is tried there, and only if neither will do is the car cut in two halves, which the trial found cheapest and a little wrong at the cut.
