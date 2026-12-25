# The burst water main in a hole it washed out

For the queue entry curly-walrus. The player: "Let's start from the pipe excavation model and put a break in the pipe. Let's water come out
from there. Pool a little bit in the hole (the water won't fill up the hole fully. It will wash out the hole instead) the walls will wash
out a bit and the asphalt will cave in." Then: "the hole probably wouldn't stretch the while street like in the excavation and instead of
construction equipment there would only be a safety barrier" (inbox #2800). Nothing in the game changes here.

Of the first still: "Why is the street wet? Why is the fountain coming from somewhere not the pipe? Breaks would happen where two segments
meet" and "What is an that random dirt on the street?" (the same note).

**Claim.** `second-still-street-across.webp` is one moment of the model on a street running across: the old main has come apart at the joint of
two of its lengths, the water shoots out of that gap and falls back into the hole, and a little of it stands on the bottom and runs off along
the main. The road and the sidewalk's edge have caved in; the street round the hole is dry and clean. A row of barricades stands on either side
from house wall to house wall. `still-street-up.webp` is the same on a street running up, and has no crack along the main any more: the open joint alone is
the break.

**Limits.** Stills, enlarged. The street under them is painted flat in the street's colors, not the running game's, and she is not in it. The
moving water and the pictures in the game are not made yet. `first-still-street-across.webp` is the picture the player's words above are about.

- `washout.py` has what stands still, `spill.py` the water at each moment of a loop, `render.py` makes the pictures.
- `pieces.py`, `street.py` and `works.py` are the closed road's files of these names, unchanged: its barricades, its pieces of road.
- News photographs of streets washed out in San Francisco and Philadelphia were looked at and not kept: plates of asphalt with their paint
  still on them tilt into a dark hole, with cracks round it and brown mud on the road.

Made on main at 4951ae0409e609d6fdc9eb5d3b176a2293132bac, from the root of the repository, with Blender 5.2 as `blender`:

```bash
here=docs/evidence/curly-walrus-the-main-washes-out-the-street-2026-12-24
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/render.py -- --out DIR --card --samples 8 --at 0
```
