# jolly-wombat — The man who shouts is an old man who rants, and the leaf blower has no leaves · 2026-12-25

Both men were models already (the record curly-walrus-pebbly-marten). This is what the player said of them, and what was built on it.

## What the player said of it

- 2026-09-07: "look at the size of the yeller on the left that's the scale we need." (PLAYTEST-32): met as before, he is as tall as the crowd's men and the old drawing; the sheet lays the two under each other.
- "the yeller walks around, too, no?" (PLAYTEST-56): met as before, he walks his round and rants while he walks (`in-game-upper.webp`, 30 px a second).
- 2026-12-24: "I like the old take with a hooded bearded gray haired old man ranting about." · "right now they look young but with gray hair and flailing their arms around instead of ranting" (inbox #2809 in grassy-pelican). Built: a new model after the old drawing, tall and thin, hooded, a short gray beard, one long dark coat. He rants with his mouth, his head and one hand; the other stays at his coat, and no arm goes over his head in a swing. `docs/evidence/curly-walrus-the-old-man-who-rants-2026-12-24/old-drawing-before-and-new.png`.
- 2026-12-24: "I think just remove the leaves and then it looks good" (inbox #2809 in grassy-pelican). Built: no leaves on the ground and none in the air; the man, his machine and its sweep are as they were (`tests/test_leaf_blower_look.gd`).

## Built

- **The old man has two gaits**: `walk`, 32 pictures in which he mutters, and `rant`, 64 over two walks. Both begin and end in one stance, so either follows the other at the end of a walk.
- **He rants while his noise is loud** (`Rant`): a rant begins at the end of a walk in the rising part of his beat, so its two walks lie about the top. His pace (30 px/s), beat, noise, reach and size on the ground are as they were. Nothing new ticks: what he does is worked out as he is drawn.
- **A walk covers 30 px and not 34.9**, short flat steps at the same pace, one walk a second.
- **The leaves took what was only theirs with them**: the ground kept clear ahead of him (`GroundAheadRule`), his turning about for it, `CityFixtures.standing_in()`, the leaves' node and pictures. He faces the way the traffic beside him goes, as a parked car does, and to the right on a corner or in a park. `test_observers`' recorded day is the same line for line; the 15 men and 6 other things the rule had put on another tile over 42 planned days (the record curly-walrus-pebbly-marten) are expected back where they were, which was not measured again.
- **Files:** 1.28 MB of pictures for the old man; before him 0.93 MB for the man and 0.34 MB for the leaves.

## Tried and left

- **The first new model**: small and round, a blue hood, a white beard to his belly. It read as a garden gnome.
- **A cord round the coat and more gray at the brow**: a monk.
- **The hand in one place for every side he is seen from**: from the side it lay before his face, from the front it sank to his chest. It now stands beside his head from each side (`BESIDE` in `old_man.py`).
- **A halt in his walk now and then**: it would lengthen the time he takes for a side of the block. The rant stops and starts, his walk does not.

## Proposed, not asked for

The coat hanging open, its patches and frayed hem, the muttering between the rants, the finger after the fist, and that he does not halt are the builder's, open to the player's overturn. The player named a hood, a beard, gray hair, old age and ranting.
