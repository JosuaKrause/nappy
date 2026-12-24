# The bike keeps its street, before and now

Why: "the placement shouldn't jump around because she chose a different direction" (inbox #2481 in cozy-puffin).

`the-bike-keeps-its-street-before-and-now.webp`: the same walk twice, `main` on the left and this change on the right, at
the game's own size, 50 ms a frame. She comes down the left sidewalk, his mark goes up, and she turns and runs over the crossing into the
next street. **What to compare is the sidewalk he then rides up**: before, the one she has just run to; now, the one he was
announced on. His mark moves off to the left with that sidewalk and no longer stays under her.

**It is staged**: `recipe.json` puts her on an empty street of day 5 and has the director send him after 2.2 s of
walking, by its own rules. It proves where he comes and how it looks, not how often.

Recorded with `tools/record.sh --recipe recipe.json` and cut with ffmpeg to 720 by 440 px of the picture, 3.1 s from the
second second. Source: 0418779b02a0b7daf1c17350f98b08de895315a6 on the right, `main` at
7cac8c393742fbf9e17665e8c8175f96495f0077 on the left.
