# The traffic lights that stood inside the army's rows, before and after

**Why.** The record gray-goose: no traffic light stands inside a roadblock.

**What it shows.** `before-and-after.webp`, day 13 of the run with seed 4242, the three places where a light stood inside the army's row. In each pair the left picture has the light in the row and the right one has the region wall two tiles farther from the junction, the light standing before it. From the top, the walls whose bodies stood at (4848, 120), (4848, 3324) and (5168, 6900).

**Where.** Before: `2f15e7daa6ae48c77e11759a5e2a5c36028532fd`. After: `16b2396076059fddc7fa9c2d377b7f85965464f3`, a commit of this pull request's branch.

**How.** `shots.gd`, copied to `tests/probes/shots.gd`, run windowed:

```bash
AT="a,4968,120;b,4968,3324;c,5288,6900" SEED=4242 SHOTS=DIR \
    godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tests.tscn -- probes/shots.gd
```

Each frame was cropped to the box (0, 0, 640, 620) and the pairs put side by side.

**Limits.** The street trees, litter, crowd, other events and the HUD are taken off, so the pictures show where the rows and the lights stand and nothing about how the street plays. The guards stand as the day places them.
