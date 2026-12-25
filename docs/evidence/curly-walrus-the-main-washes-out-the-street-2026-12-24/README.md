# The burst water main in a hole it washed out

For the queue entry curly-walrus. The player: "Let's start from the pipe excavation model and put a break in the pipe. Let's water come out
from there. Pool a little bit in the hole (the water won't fill up the hole fully. It will wash out the hole instead) the walls will wash
out a bit and the asphalt will cave in." Then: "the hole probably wouldn't stretch the while street like in the excavation and instead of
construction equipment there would only be a safety barrier" (inbox #2800). Nothing in the game changes here.

**Claim.** `first-still-street-across.webp` is one moment of the model on a street running across: the old main bared and broken, its water
falling back into the hole, the road and the sidewalk's edge caved in, and a row of barricades on either side from house wall to house wall.

**Limits.** A first still, three times as large as on the screen. The street under it is painted flat in the street's colors, not the
running game's, and she is not in it. The street running up, the moving water and the pictures in the game are not made yet.

- `washout.py` has what stands still, `spill.py` the water at each moment of a loop, `render.py` makes the pictures.
- `pieces.py`, `street.py` and `works.py` are the closed road's files of these names, unchanged: its barricades, its pieces of road.
- News photographs of streets washed out in San Francisco and Philadelphia were looked at and not kept: plates of asphalt with their paint
  still on them tilt into a dark hole, with cracks round it and brown mud on the road.

Made on main at df21072497ead6a4707c5e51221652aed4573dbf, from the root of the repository, with Blender 5.2 as `blender`:

```bash
here=docs/evidence/curly-walrus-the-main-washes-out-the-street-2026-12-24
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/render.py -- --out DIR --card --samples 12 --only washout_across --at 0
```
