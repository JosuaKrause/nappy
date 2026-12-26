# jolly-wombat — The man who shouts is an old man who rants, and the leaf blower blows air and no leaves · 2026-12-25

Both men were models already (the record curly-walrus-pebbly-marten). This is what the player said of them, and what was built on it.

## What the player said of it

- 2026-09-07: "look at the size of the yeller on the left that's the scale we need." (PLAYTEST-32): met as before, he has the size of the crowd's men. The old drawing is about 6 px taller, 43 px from head to shoe where he is 37 from the front and 38 from the side; the sheet lays the two under each other.
- "the yeller walks around, too, no?" (PLAYTEST-56): met as before, he walks his round and rants while he walks (`in-game-upper.webp`, 30 px a second).
- 2026-12-24: "I like the old take with a hooded bearded gray haired old man ranting about." · "right now they look young but with gray hair and flailing their arms around instead of ranting" (inbox #2809 in grassy-pelican). Built: a new model after the old drawing, tall and thin, hooded, a short gray beard, one long dark coat. He rants with his mouth, his head and one hand; the other stays at his coat, and no arm goes over his head in a swing. `docs/evidence/curly-walrus-the-old-man-who-rants-2026-12-24/old-drawing-before-and-new.png`.
- 2026-12-24: "I think just remove the leaves and then it looks good" (inbox #2809 in grassy-pelican). Built: no leaves on the ground and none in the air; the man, his machine and its sweep are as they were (`tests/test_leaf_blower_look.gd`).
- 2026-12-25, on the pictures of both: "old man looks good now. leaf blower we could add the air(?) coming out of the blower from before" (inbox #2825 in bouncy-bunny). The old man stays as he is. Built: the air out of the tube, alone, with no leaves (`docs/evidence/jolly-wombat-the-air-out-of-the-blower-2026-12-25/leaf-blower-four-ways.webp`).
- 2026-12-26: "New: the leaf blower without leaves, and the old man who rants -- i saw it in game. Looks good" (inbox #2879 in plush-hedgehog). An approval of both, seen in the running game: the air reads right and nothing is left to change.

## Built

- **The old man has two gaits**: `walk`, 32 pictures in which he mutters, and `rant`, 64 over two walks. Both begin and end in one stance, so either follows the other at the end of a walk.
- **He rants while his noise is loud** (`Rant`): a rant begins at the end of a walk in the rising part of his beat, so its two walks lie about the top. His pace (30 px/s), beat, noise, reach and size on the ground are as they were. Nothing new ticks: what he does is worked out as he is drawn. Once he has the note and walks off, silent, no rant begins (`EventInstance.into_its_beat()`).
- **A walk covers 30 px and not 34.9**, short flat steps at the same pace, one walk a second.
- **The leaves took what was only theirs with them**: the ground kept clear ahead of him (`GroundAheadRule`), his turning about for it, `CityFixtures.standing_in()`, the leaves' node and pictures. He faces the way the traffic beside him goes, as a parked car does; on a junction's corner away from the road, and in a park to the right. `test_observers`' recorded day is the same line for line. Over 42 planned days the rule had put 15 men and 6 other things on another tile and cost one market stall (5018 things for 5019; the record curly-walrus-pebbly-marten). With the rule gone that difference is expected to go too, so a day can hold one thing more. It was counted on an older main and not again.
- **Files:** 1.28 MB of pictures for the old man; before him 0.93 MB for the man and 0.34 MB for the leaves. The air is 160 pictures, 0.17 MB of files and 0.44 MB in memory.

## Tried and left

- **The first new model**: small and round, a blue hood, a white beard to his belly. It read as a garden gnome.
- **A cord round the coat and more gray at the brow**: a monk.
- **The hand in one place for every side he is seen from**: from the side it lay before his face, from the front it sank to his chest. It now stands beside his head from each side (`BESIDE` in `old_man.py`).
- **A halt in his walk now and then**: it would lengthen the time he takes for a side of the block. The rant stops and starts, his walk does not.

## Proposed, not asked for

The coat hanging open, its patches and frayed hem, the muttering between the rants, the finger after the fist, and that he does not halt are the builder's, open to the player's overturn. The player named a hood, a beard, gray hair, old age and ranting.

Of the air, too: that it is gone about 27 px from the tube, that it trails behind the sweep, and its color, the earlier dust's. The player asked for "the air(?) coming out of the blower".
